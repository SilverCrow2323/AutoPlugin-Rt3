// Settings > Theme & Background > RtLiveArea, inside Sony's Settings app.
//
// The recipe of HENkaku, Engram (badmanwazzy37, MIT) and, for this page, vita-bootanim (SKGleba): wait
// for system_settings_core, add our rows to the page's XML as it is loaded, answer for the keys under
// /CONFIG/RTLA instead of the registry, and give the words for our ids. All are hooks on imports of the
// Settings app, and everything that isn't ours goes straight through.
#include <psp2/io/stat.h>
#include <psp2/io/fcntl.h>
#include <psp2/kernel/clib.h>
#include <psp2/kernel/modulemgr.h>
#include <psp2/kernel/sysmem.h>
#include <taihen.h>
#include "vita.h"

#define CATEGORY "/CONFIG/RTLA"
#define XML_MAX (128 * 1024)

static SceUID hooks[6] = {-1, -1, -1, -1, -1, -1};
static tai_hook_ref_t refs[6];
enum { LOAD, XML, GET, SET, INFO, TEXT };
static Config cfg;
static char *memory;
static bool ready;

static bool same(const char *a, const char *b) { return a && !sceClibStrcmp(a, b); }

static void read_config(void) {
	static char text[CONFIG_TEXT];
	config_defaults(&cfg);
	int n = read_file(CONFIG_PATH, text, sizeof text);
	if (n > 0) config_parse(&cfg, text, n);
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
		int head = (int)(at - xml);
		int rows = size < XML_MAX ? settings_rows(memory + head, XML_MAX - size) : 0;
		if (rows) {
			sceClibMemcpy(memory, xml, head);
			sceClibMemcpy(memory + head + rows, at, size - head);
			read_config();
			find_language();
			xml = memory;
			size += rows;
			log_line("Settings: page added, %d bytes\n", rows);
		}
	}
	return TAI_CONTINUE(int, refs[XML], out, xml, size, more);
}

static int get_int(const char *category, const char *name, int *value) {
	if (!same(category, CATEGORY)) return TAI_CONTINUE(int, refs[GET], category, name, value);
	int most, *field = name ? config_field(&cfg, name, &most) : 0;
	if (value) *value = same(name, "enabled") ? !exists(DISABLED_PATH) : same(name, "preset") ? config_which_preset(&cfg) : field ? *field : 0;
	return 0;
}
static int set_int(const char *category, const char *name, int value) {
	if (!same(category, CATEGORY)) return TAI_CONTINUE(int, refs[SET], category, name, value);
	if (same(name, "enabled")) {
		if (value) sceIoRemove(DISABLED_PATH);
		else write_file(DISABLED_PATH, "", 0);
		return 0;
	}
	read_config(); // the home screen or AutoPlugin may have written it since
	int most, *field = name ? config_field(&cfg, name, &most) : 0;
	if (same(name, "preset")) config_preset(&cfg, value);
	else if (field && value >= 0 && value <= most) *field = value;
	else return 0;
	save_config();
	return 0;
}
static int get_info(const char *category, void *info, int more) {
	if (!same(category, CATEGORY)) return TAI_CONTINUE(int, refs[INFO], category, info, more);
	if (info) ((int *)info)[2] = 0x00040000; // a number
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

static SceUID load_module(const char *path, SceSize args, void *argp, int flags, void *option, int *status) {
	SceUID id = TAI_CONTINUE(SceUID, refs[LOAD], path, args, argp, flags, option, status);
	if (ready || id < 0 || !path || !sceClibStrstr(path, "system_settings_core")) return id;
	ready = true;
	hooks[XML] = taiHookFunctionImport(&refs[XML], "SceSettings", 0x3D643CE8, 0x19FE55A8, load_xml);                 // ScePafMisc
	hooks[GET] = taiHookFunctionImport(&refs[GET], "SceSystemSettingsCore", 0xC436F916, 0x16DDF3DC, get_int);       // SceRegMgr
	hooks[SET] = taiHookFunctionImport(&refs[SET], "SceSystemSettingsCore", 0xC436F916, 0xD72EA399, set_int);
	hooks[INFO] = taiHookFunctionImport(&refs[INFO], "SceSystemSettingsCore", 0xC436F916, 0x58421DD1, get_info);
	hooks[TEXT] = taiHookFunctionImport(&refs[TEXT], "SceSystemSettingsCore", 0x4D9A9DD0, 0x19CEFDA7, get_text);     // ScePafToplevel
	log_line("Settings: hooks %08X %08X %08X %08X %08X\n", hooks[XML], hooks[GET], hooks[SET], hooks[INFO], hooks[TEXT]);
	return id;
}

void settings_start(void) {
	hooks[LOAD] = taiHookFunctionImport(&refs[LOAD], "SceSettings", 0xCAE9ACE6, 0x2DCC4AFA, load_module); // SceLibKernel
}
void settings_stop(void) {
	for (int i = 5; i >= 0; i--) if (hooks[i] >= 0) { taiHookRelease(hooks[i], refs[i]); hooks[i] = -1; }
}
