// Settings > Theme & Background > RtLiveArea, inside Sony's Settings app.
//
// The recipe of HENkaku, Engram (badmanwazzy37, MIT) and, for this page, vita-bootanim (SKGleba): wait
// for system_settings_core, add our rows to the page's XML as it is loaded, answer for the keys under
// /CONFIG/RTLA instead of the registry, and give the words for our ids. All are hooks on imports of the
// Settings app, and everything that isn't ours goes straight through.
#include <psp2/appmgr.h>
#include <psp2/io/stat.h>
#include <psp2/io/fcntl.h>
#include <psp2/kernel/clib.h>
#include <psp2/kernel/modulemgr.h>
#include <psp2/kernel/sysmem.h>
#include <taihen.h>
#include "vita.h"

#define CATEGORY "/CONFIG/RTLA"
#define XML_MAX (128 * 1024)
#define RCO "vs0:app/NPXS10015/system_settings_plugin.rco"
#define RCO_COPY DIR "/settings.rco" // shorter than RCO
#define RCO_STAMP DIR "/settings.stamp"
#define RCO_ROOM (256 * 1024)

static SceUID hooks[10] = {-1, -1, -1, -1, -1, -1, -1, -1, -1, -1};
static tai_hook_ref_t refs[10];
enum { LOAD, XML, GET, SET, INFO, TEXT, PLUGIN, INIT, GET_STR, SET_STR };
static bool copy_ready;
static Config cfg;
static char *memory;
static bool ready;

static bool same(const char *a, const char *b) { return a && !sceClibStrcmp(a, b); }

static void read_config(void) {
	static char text[CONFIG_TEXT];
	config_defaults(&cfg);
	int n = read_file(CONFIG_PATH, text, sizeof text);
	if (n > 0) config_parse(&cfg, text, n);
	style_now = cfg.style;
}
static void save_config(void) {
	static char text[CONFIG_TEXT];
	int n = config_print(&cfg, text, sizeof text);
	write_file(CONFIG_PATH, text, n);
}

static int load_xml(void *out, const char *xml, int size, void *more) {
	const char *at = xml && size > 0 ? settings_place(xml, size) : 0;
	if (at && !memory) {
		SceUID id = sceKernelAllocMemBlock("rtlivearea", SCE_KERNEL_MEMBLOCK_TYPE_USER_RW, XML_MAX, NULL);
		void *base = 0;
		if (id >= 0 && sceKernelGetMemBlockBase(id, &base) >= 0) memory = base;
	}
	if (at && memory) {
		static char list[LAUNCHERS_MAX * 48];
		int n = read_file(LAUNCHERS_PATH, list, sizeof list);
		if (n > 0) launchers_load(list, n);
		static char own[2048];
		int own_len = read_file(FEEDS_PATH, own, sizeof own);
		own_load(own, own_len > 0 ? own_len : 0);
		int said = read_file(STATUS_PATH, pictures_said, sizeof pictures_said - 1);
		pictures_said[said > 0 ? said : 0] = 0;
		read_config();
		int head = (int)(at - xml);
		int rows = size < XML_MAX ? settings_rows(memory + head, XML_MAX - size) : 0;
		if (rows) {
			sceClibMemcpy(memory, xml, head);
			sceClibMemcpy(memory + head + rows, at, size - head);
			find_language();
			xml = memory;
			size += rows;
			log_line("Settings: page added, %d bytes\n", rows);
		}
	}
	return TAI_CONTINUE(int, refs[XML], out, xml, size, more);
}

// ---- icons ----
static bool app_gim(const char *id, uint8_t *out) {
	for (int i = 0; i < SYMBOLS; i++) if (same(id, SYMBOL[i].id)) return image_symbol(SYMBOL[i].glyph, SYMBOL[i].r, SYMBOL[i].g, SYMBOL[i].b, out);
	char path[64];
	sceClibStrncpy(path, ICONS_DIR "/", sizeof path);
	sceClibStrncpy(path + sizeof ICONS_DIR, id, ID_SIZE);
	sceClibStrncpy(path + sizeof ICONS_DIR + ID_SIZE - 1, ".gim", 5);
	return read_file(path, (char *)out, GIM_FILE) == GIM_FILE || image_symbol(G_BOX, 90, 100, 115, out); // never an empty one: Settings would show a white square, or stop
}
static void make_copy(void) {
	int block;
	uint8_t *in = take_memory("rtlivearea_rco", 4 * RCO_ROOM, &block);
	if (!in) return;
	int n = read_file(RCO, (char *)in, RCO_ROOM);
	if (n > 0 && n < RCO_ROOM) {
		static AppId all[SYMBOLS + APPS_MAX];
		int count = 0;
		for (; count < SYMBOLS; count++) sceClibMemcpy(all[count].id, SYMBOL[count].id, ID_SIZE);
		for (int i = 0; i < apps_count; i++) all[count++] = apps[i];
		uint32_t sum[2] = {2166136261u, name_hash(RLA_VERSION)}, was[2]; // the copy is made again when the original, the apps or their icons change
		for (int i = 0; i < n; i++) sum[0] = (sum[0] ^ in[i]) * 16777619u;
		for (int i = 0; i < apps_count; i++) {
			char path[64];
			sceClibStrncpy(path, ICONS_DIR "/", sizeof path);
			sceClibStrncpy(path + sizeof ICONS_DIR, apps[i].id, ID_SIZE);
			sceClibStrncpy(path + sizeof ICONS_DIR + ID_SIZE - 1, ".gim", 5);
			sum[1] = (sum[1] ^ name_hash(apps[i].id)) * 16777619u + exists(path);
		}
		if (exists(RCO_COPY) && read_file(RCO_STAMP, (char *)was, 8) == 8 && was[0] == sum[0] && was[1] == sum[1]) copy_ready = true;
		else {
			int size = rco_add(in, n, in + RCO_ROOM, 3 * RCO_ROOM, all, count, app_gim);
			log_line("Settings: icons, %d\n", size);
			if (size > 0) {
				sceIoRemove(RCO_STAMP);
				write_file(RCO_COPY, (char *)in + RCO_ROOM, size);
				SceIoStat s;
				if (sceIoGetstat(RCO_COPY, &s) >= 0 && s.st_size == size) { write_file(RCO_STAMP, (char *)sum, 8); copy_ready = true; }
			}
		}
	}
	sceKernelFreeMemBlock(block);
}
// Settings hands Paf the path of the file with its icons: ours goes in the same place (Tweaks Reborn)
static int load_plugin(char *param, void *a, int b, int c) {
	for (int o = 0; copy_ready && (uintptr_t)param >= 0x80000000u && (uintptr_t)param < 0xE0000000u && o + 8 <= 0x80; o += 4) {
		char *path = *(char **)(param + o);
		uint32_t len = *(uint32_t *)(param + o + 4);
		if ((uintptr_t)path < 0x80000000u || (uintptr_t)path >= 0xE0000000u || len != sizeof RCO - 1 || sceClibMemcmp(path, RCO, sizeof RCO)) continue;
		sceClibMemcpy(path, RCO_COPY, sizeof RCO_COPY);
		*(uint32_t *)(param + o + 4) = sizeof RCO_COPY - 1;
		apps_icons = true;
		break;
	}
	return TAI_CONTINUE(int, refs[PLUGIN], param, a, b, c);
}
static const char *after(const char *s, const char *start) { while (s && *start) if (*s++ != *start++) return 0; return s; }

static int get_int(const char *category, const char *name, int *value) {
	if (!same(category, CATEGORY)) return TAI_CONTINUE(int, refs[GET], category, name, value);
	int most, *field = name ? config_field(&cfg, name, &most) : 0;
	const char *hidden = after(name, "hide");
	if (same(name, "launcher")) {
		int at = 0;
		for (int i = 0; i < launchers_count; i++) if (same(launchers[i].id, cfg.launcher)) at = i;
		if (value) *value = at;
		return 0;
	}
	if (value) *value = hidden ? config_hidden(&cfg, hidden) : same(name, "enabled") ? !exists(DISABLED_PATH) : field ? *field : 0;
	return 0;
}
static int set_int(const char *category, const char *name, int value) {
	if (!same(category, CATEGORY)) return TAI_CONTINUE(int, refs[SET], category, name, value);
	if (same(name, "enabled")) {
		if (value) sceIoRemove(DISABLED_PATH);
		else write_file(DISABLED_PATH, "", 0);
		return 0;
	}
	if (same(name, "get_news") || same(name, "get_info")) { // if the app doesn't open now, it finds the file the next time
		if (value) { write_file(same(name, "get_news") ? WANT_PATH "news" : WANT_PATH "info", "", 0); sceAppMgrLaunchAppByUri(0xFFFFF, "psgm:play?titleid=RTAP00001"); }
		return 0;
	}
	const char *id = after(name, "open");
	if (id) {
		if (value && sceClibStrnlen(id, ID_SIZE) == ID_SIZE - 1) write_file(OPEN_PATH, id, ID_SIZE - 1); // the home screen opens it
		return 0;
	}
	read_config(); // the home screen or AutoPlugin may have written it since
	int most, *field = name ? config_field(&cfg, name, &most) : 0;
	id = after(name, "hide");
	if (id) config_hide(&cfg, id, value != 0);
	else if (same(name, "launcher")) { if (value < 0 || value >= launchers_count) return 0; sceClibMemcpy(cfg.launcher, launchers[value].id, ID_SIZE); }
	else if (field && value >= 0 && value <= most) { if (after(name, "feed")) sceIoRemove(NEWS_WHEN); *field = value; }
	else return 0;
	if (cfg.style == STYLE_APP && !cfg.launcher[0] && launchers_count) sceClibMemcpy(cfg.launcher, launchers[0].id, ID_SIZE); // what the list shows
	style_now = cfg.style;
	save_config();
	return 0;
}
// The sources typed with Sony's keyboard: strings of the registry (as VitaVPN's page has them)
static int own_place(const char *name) {
	const char *n = name ? after(name, "own") : 0;
	return n && n[0] > '0' && n[0] <= '0' + FEEDS_OWN && !n[1] ? n[0] - '1' : -1;
}
static int get_str(const char *category, const char *name, char *out, int size) {
	if (!same(category, CATEGORY)) return TAI_CONTINUE(int, refs[GET_STR], category, name, out, size);
	if (out && size > 0) { sceClibMemset(out, 0, size); own_value(own_place(name), out, size); }
	return 0;
}
static int set_str(const char *category, const char *name, const char *text, int size) {
	if (!same(category, CATEGORY)) return TAI_CONTINUE(int, refs[SET_STR], category, name, text, size);
	static char typed[OWN_TEXT], file[FEEDS_OWN * OWN_TEXT];
	int place = own_place(name);
	if (place < 0 || !text) return 0;
	int n = 0;
	while (n < (int)sizeof typed - 1 && (size <= 0 || n < size) && text[n]) { typed[n] = text[n]; n++; }
	typed[n] = 0;
	if (!own_set(place, typed)) { log_line("Settings: not an address, left as it was\n"); return 0; }
	n = own_print(file, sizeof file);
	write_file(FEEDS_PATH, file, n);
	sceIoRemove(NEWS_WHEN);
	return 0;
}
static int get_info(const char *category, void *info, int more) {
	if (!same(category, CATEGORY)) return TAI_CONTINUE(int, refs[INFO], category, info, more);
	if (info) ((int *)info)[2] = own_place(*(const char **)info) >= 0 ? 0x00030001 : 0x00040000; // a text, a number
	return 0;
}

static const uint16_t *get_text(void *arg, const char **id) {
	const char *text = id && *id ? text_for(*id) : 0;
	if (!text) return TAI_CONTINUE(const uint16_t *, refs[TEXT], arg, id);
	static uint16_t ring[8][320];
	static int next;
	uint16_t *out = ring[next++ % 8];
	out[utf8_to_16(text, sceClibStrnlen(text, 640), out, 319)] = 0;
	return out;
}

// Settings asks its page which rows to show, with the fourth of the calls handed over here (Sony's AppSettings has them in
// this order: transition, activate, deactivate, visible, ...). The rows of the styles that aren't in use are left out
static int (*their_visible)(const char *id, uint8_t *visible, void *a, void *b);
static bool in_memory(const void *p) { return (uintptr_t)p >= 0x80000000u && (uintptr_t)p < 0xE0000000u; }
static int on_visible(const char *id, uint8_t *visible, void *a, void *b) {
	if (in_memory(id) && !sceClibMemcmp(id, "rla_", 4) && visible) { *visible = row_belongs(id, cfg.style); return 0; }
	if (their_visible) return their_visible(id, visible, a, b);
	if (visible) *visible = 1;
	return 0;
}
static int init_plugin(void *a, int b, uint32_t *calls) {
	int r = TAI_CONTINUE(int, refs[INIT], a, b, calls);
	const char *plugin = a ? (const char *)(uintptr_t)((uint32_t *)a)[1] : 0;
	if (in_memory(plugin) && same(plugin, "theme_settings_plugin") && calls && calls[3] != (uint32_t)(uintptr_t)on_visible) {
		their_visible = (int (*)(const char *, uint8_t *, void *, void *))(uintptr_t)calls[3];
		log_line("Settings: rows by style, theirs %08X\n", (unsigned)calls[3]);
		calls[3] = (uint32_t)(uintptr_t)on_visible;
	}
	return r;
}

static SceUID load_module(const char *path, SceSize args, void *argp, int flags, void *option, int *status) {
	SceUID id = TAI_CONTINUE(SceUID, refs[LOAD], path, args, argp, flags, option, status);
	if (ready || id < 0 || !path || !sceClibStrstr(path, "system_settings_core")) return id;
	ready = true;
	hooks[XML] = taiHookFunctionImport(&refs[XML], "SceSettings", 0x3D643CE8, 0x19FE55A8, load_xml);                 // ScePafMisc
	hooks[GET] = taiHookFunctionImport(&refs[GET], "SceSystemSettingsCore", 0xC436F916, 0x16DDF3DC, get_int);       // SceRegMgr
	hooks[SET] = taiHookFunctionImport(&refs[SET], "SceSystemSettingsCore", 0xC436F916, 0xD72EA399, set_int);
	hooks[INFO] = taiHookFunctionImport(&refs[INFO], "SceSystemSettingsCore", 0xC436F916, 0x58421DD1, get_info);
	hooks[TEXT] = taiHookFunctionImport(&refs[TEXT], "SceSystemSettingsCore", 0x4D9A9DD0, 0x19CEFDA7, get_text);     // ScePafToplevel
	hooks[INIT] = taiHookFunctionImport(&refs[INIT], "SceSettings", 0x4D9A9DD0, 0xF5354FEF, init_plugin);
	hooks[GET_STR] = taiHookFunctionImport(&refs[GET_STR], "SceSystemSettingsCore", 0xC436F916, 0xE188382F, get_str);
	hooks[SET_STR] = taiHookFunctionImport(&refs[SET_STR], "SceSystemSettingsCore", 0xC436F916, 0x41D320C5, set_str);
	if (copy_ready) hooks[PLUGIN] = taiHookFunctionImport(&refs[PLUGIN], "SceSettings", 0x4D9A9DD0, 0xF702E40A, load_plugin);
	log_line("Settings: hooks %08X %08X %08X %08X %08X, keyboard %08X %08X\n", hooks[XML], hooks[GET], hooks[SET], hooks[INFO], hooks[TEXT], hooks[GET_STR], hooks[SET_STR]);
	return id;
}

void settings_start(void) {
	static char list[APPS_MAX * 48];
	int n = read_file(APPS_PATH, list, sizeof list);
	if (n > 0) apps_load(list, n);
	make_copy();
	hooks[LOAD] = taiHookFunctionImport(&refs[LOAD], "SceSettings", 0xCAE9ACE6, 0x2DCC4AFA, load_module); // SceLibKernel
}
void settings_stop(void) {
	for (int i = 9; i >= 0; i--) if (hooks[i] >= 0) { taiHookRelease(hooks[i], refs[i]); hooks[i] = -1; }
}
