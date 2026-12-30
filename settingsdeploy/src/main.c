// Settings Deploy: hooks on imports of the Settings app, as HENkaku, VitaDeploy (SKGleba) and Tweaks Reborn
// (chazzarchibald-ops) do. Whatever isn't ours goes straight through.
#include <psp2/appmgr.h>
#include <psp2/io/fcntl.h>
#include <psp2/io/stat.h>
#include <psp2/kernel/clib.h>
#include <psp2/kernel/modulemgr.h>
#include <psp2/kernel/processmgr.h>
#include <psp2/kernel/sysmem.h>
#include <psp2/power.h>
#include <psp2/registrymgr.h>
#include <taihen.h>
#include "sd.h"
#include "helper.h" // helper/vd.c, built: HELPER_FILE[]

void *memset(void *d, int v, size_t n) { return sceClibMemset(d, v, n); }
void *memcpy(void *d, const void *s, size_t n) { return sceClibMemcpy(d, s, n); }
int vshSysconIduModeClear(void);
int sceSblPmMgrSetProductModeOffForUser(void);

static SceUID hooks[7] = {-1, -1, -1, -1, -1, -1, -1};
static tai_hook_ref_t refs[7];
enum { LOAD, XML, GET, SET, INFO, TEXT, INIT };
static char *memory;
static SceUID block = -1;
static int block_size;
static bool ready;

static bool same(const char *a, const char *b) { return a && !sceClibStrcmp(a, b); }
static void log_line(const char *what, int a, int b) {
	char s[128];
	SceUID f = sceIoOpen(DIR "/log.txt", SCE_O_WRONLY | SCE_O_CREAT | SCE_O_APPEND, 0666);
	if (f < 0) return;
	int n = sceClibSnprintf(s, sizeof s, "%s %d %08X\n", what, a, (unsigned)b);
	sceIoWrite(f, s, n);
	sceIoClose(f);
}

// ---- what the entries do
enum { PATCHED, EXT2GRW, ABBY = 12 }; // cfgk/cfgk.h of VitaDeploy (SKGleba, MIT)
static int out[9];
static bool there_already(int r) { return r == (int)0x8002D013 || r == (int)0x800D2000; }
static int load_kernel(const char *file) { // a kernel module of ours, 0 for all right
	tai_module_args_t k;
	sceClibMemset(&k, 0, sizeof k);
	k.size = sizeof k;
	k.pid = KERNEL_PID;
	int r = taiLoadStartKernelModuleForUser(file, &k);
	log_line(file, 0, r);
	if (r >= 0 || there_already(r)) return 0;
	page_error = E_KERNEL;
	page_code = r;
	return -1;
}
static int one(int command) { // 0 for all right
	Ask ask = {HELPER_MAGIC, 2, {{PATCHED, 1}, {command, 0}}, out}; // PATCHED: it leaves the next app alone
	if (load_kernel(DIR "/cfgk_v05.skprx") < 0) return -1;
	SceIoStat s;
	if (sceIoGetstat(HELPER_PATH, &s) < 0 || s.st_size != sizeof HELPER_FILE) {
		SceUID f = sceIoOpen(HELPER_PATH, SCE_O_WRONLY | SCE_O_CREAT | SCE_O_TRUNC, 0666);
		if (f >= 0) { sceIoWrite(f, HELPER_FILE, sizeof HELPER_FILE); sceIoClose(f); }
	}
	sceClibMemset(out, 0, sizeof out);
	int r = sceKernelLoadStartModule(HELPER_PATH, sizeof ask, &ask, 0, NULL, NULL);
	log_line("helper", out[8], r);
	if (!out[8]) { page_error = E_KERNEL; page_code = r; return -1; }
	return out[1];
}
static int press(int what) {
	static const char *const DEV[5] = {"sdstor0:ext-lp-ign-entire", "sdstor0:uma-pp-act-a", "sdstor0:uma-lp-act-entire", "sdstor0:int-lp-ign-userext", "sdstor0:xmc-lp-ign-userext"};
	int r;
	log_line("button", what, 0);
	switch (what) {
	case DO_WHY: page_error = E_WHY; return -1;
	case DO_CREDITS: page_error = E_CREDITS; return -1;
	case DO_HENKAKU: return sceAppMgrLaunchAppByUri(0x20000, "http://jailbreak.psp2.dev/");
	case DO_REBOOT: return scePowerRequestColdReset();
	case DO_OFF: return scePowerRequestStandby();   // Sony's names: standby is off, suspend is standby
	case DO_SUSPEND: return scePowerRequestSuspend();
	case DO_SCREEN: return scePowerRequestDisplayOff();
	case DO_CLOSE: return sceAppMgrDestroyOtherApp();
	case DO_FILES:
		r = sceAppMgrLaunchAppByUri(0xFFFFF, "psgm:play?titleid=VITASHELL");
		if (r < 0) page_error = E_NO_SHELL;
		return r;
	case DO_QUICK: case DO_INSTALL: page_error = E_TEST; return -1;
	case DO_ENGINE:
		if (load_kernel(DIR "/engine.skprx") < 0) return -1;
		return 0;
	case DO_APPS: case DO_PLUGINS: {
		char wanted[320];
		int n = page_wanted(what == DO_APPS ? V_APPS : V_PLUGINS, wanted, sizeof wanted);
		if (!n) { page_error = E_NOTHING; return -1; }
		SceUID f = sceIoOpen(WANT_PATH, SCE_O_WRONLY | SCE_O_CREAT | SCE_O_TRUNC, 0666);
		if (f < 0) { page_code = f; return -1; }
		sceIoWrite(f, wanted, n);
		sceIoClose(f);
		r = sceAppMgrLaunchAppByUri(0xFFFFF, "psgm:play?titleid=RTAP00001");
		if (r < 0) { page_error = E_NO_APP; sceIoRemove(WANT_PATH); }
		return r;
	}
	case DO_CLEAN:
		if (format_device("sdstor0:int-lp-ign-updater", 6, false) < 0) return -1;
		return scePowerRequestColdReset();
	case DO_FORMAT: r = format_device(DEV[values[V_STORAGE] % 5], values[V_FS], values[V_STORAGE] < 3); log_line("format", values[V_STORAGE], r); if (r < 0) page_code = r; return r;
	case DO_GRW0: return one(EXT2GRW);
	case DO_BATTERY: return one(ABBY);
	case DO_IDU: return vshSysconIduModeClear();
	case DO_PRODUCT: return sceSblPmMgrSetProductModeOffForUser();
	case DO_AVLS: return load_kernel(DIR "/naavls.skprx");
	}
	return -1;
}

// ---- grey rows. Settings calls the sixth of a plugin's functions with each row that it has made
void _ZN3paf2ui10ButtonBase6EnableEb(void *button, bool quick);
void _ZN3paf2ui10ButtonBase7DisableEb(void *button, bool quick);
#define VIRTUAL(o, at) (*(uint32_t *)(uintptr_t)(*(uint32_t *)(o) + (at)))
static struct { char id[24]; void *button; } seen[32];
static int seen_count;
static void paint(int i, bool quick) {
	if (allowed(seen[i].id)) _ZN3paf2ui10ButtonBase6EnableEb(seen[i].button, quick);
	else _ZN3paf2ui10ButtonBase7DisableEb(seen[i].button, quick);
}
static void made(const char *id, void *o) {
	if (!o || row_switch(id) < 0) return;
	const char *type = ((const char *(*)(void *))(uintptr_t)VIRTUAL(o, 0x68))(o); // Widget::GetTypeName
	bool button = ((bool (*)(void *, const char *))(uintptr_t)VIRTUAL(o, 0x64))(o, "button_base"); // Widget::IsInherit
	log_line(id, button, 0);
	log_line(type ? type : "no type", 0, 0);
	if (!button) return;
	int i = 0;
	while (i < seen_count && !same(seen[i].id, id)) i++;
	if (i == 32) return;
	if (i == seen_count) { seen_count++; sceClibSnprintf(seen[i].id, sizeof seen[i].id, "%s", id); }
	seen[i].button = o;
	paint(i, true);
}
// Only the rows of the page where the switch is: the others may be gone, and are painted when their page is made
static void repaint(int value) {
	for (int i = 0; i < seen_count; i++) {
		const char *id = seen[i].id;
		bool first = same(id, "sdpl_b_henkaku") || same(id, "sdpl_l_fw") || same(id, "sdpl_l_apps") || same(id, "sdpl_l_plugs") || same(id, "sdpl_l_tools");
		if (value == V_ARMED ? first : row_switch(id) == value) paint(i, false);
	}
}

// ---- the page
// Room for the page and our rows, and no more: Settings has little memory, and other plugins that add a page to it
// take theirs from the same. 128 KB each were too many when two or three of them were on
static bool take(int want) {
	want = (want + 0xFFF) & ~0xFFF;
	if (memory && block_size >= want) return true;
	if (block >= 0) sceKernelFreeMemBlock(block);
	void *base = 0;
	memory = 0;
	block = sceKernelAllocMemBlock("settingsdeploy", SCE_KERNEL_MEMBLOCK_TYPE_USER_RW, want, NULL);
	if (block >= 0 && sceKernelGetMemBlockBase(block, &base) >= 0) { memory = base; block_size = want; }
	else log_line("no memory for the page", want, block);
	return memory != 0;
}
static int load_xml(void *o, const char *xml, int size, void *more) {
	const char *at = xml && size > 0 ? page_place(xml, size) : 0;
	if (at) {
		int v = 1;
		if (sceRegMgrGetKeyInt("/CONFIG/SYSTEM", "language", &v) >= 0) page_language = v;
		int head = (int)(at - xml), room = 10 * 1024, rows = take(size + room) ? page_rows(memory + head, room) : 0;
		log_line("page", size, rows);
		if (rows) {
			sceClibMemcpy(memory, xml, head);
			sceClibMemcpy(memory + head + rows, at, size - head);
			xml = memory;
			size += rows;
			// the second page goes at the end of the same memory: what comes after it is moved, from the last letter on
			int left = room - rows, more_rows = 0;
			char *end = (char *)page_power_place(memory, size);
			static char power[3 * 1024];
			if (end && (more_rows = page_power(power, sizeof power)) && more_rows <= left) {
				for (char *c = memory + size - 1; c >= end; c--) c[more_rows] = *c;
				sceClibMemcpy(end, power, more_rows);
				size += more_rows;
			}
		}
	}
	return TAI_CONTINUE(int, refs[XML], o, xml, size, more);
}
static int get_int(const char *category, const char *name, int *value) {
	if (!same(category, CATEGORY)) return TAI_CONTINUE(int, refs[GET], category, name, value);
	int *v = value_of(name);
	if (value) *value = v ? *v : 0;
	return 0;
}
static int set_int(const char *category, const char *name, int value) {
	if (!same(category, CATEGORY)) return TAI_CONTINUE(int, refs[SET], category, name, value);
	int *v = value_of(name);
	if (v && value >= 0 && value < 8) *v = value;
	if (v && v - values >= V_ARMED) repaint((int)(v - values));
	return 0;
}
static int get_info(const char *category, void *info, int more) {
	if (!same(category, CATEGORY)) return TAI_CONTINUE(int, refs[INFO], category, info, more);
	if (info) ((int *)info)[2] = 0x00040000; // a number
	return 0;
}
static const uint16_t *get_text(void *arg, const char **id) {
	const char *s = id && *id ? page_text(*id) : 0;
	if (!s) return TAI_CONTINUE(const uint16_t *, refs[TEXT], arg, id);
	static uint16_t ring[8][640];
	static int next;
	uint16_t *o = ring[next++ % 8];
	int n = 0;
	for (const uint8_t *p = (const uint8_t *)s; *p && n < 639;) { // ours: at most three bytes a letter
		if (*p < 0x80) o[n++] = *p++;
		else if (*p < 0xE0) { o[n++] = (uint16_t)((p[0] & 31) << 6 | (p[1] & 63)); p += 2; }
		else { o[n++] = (uint16_t)((p[0] & 15) << 12 | (p[1] & 63) << 6 | (p[2] & 63)); p += 3; }
	}
	o[n] = 0;
	return o;
}
static int (*their_button)(const char *id, int a, void *b);
static int on_button(const char *id, int a, void *b) {
	int what = press_of(id);
	if (what == DO_NOTHING) return their_button ? their_button(id, a, b) : 0;
	page_error = E_FAILED;
	page_code = 0;
	if (!allowed(id)) { page_error = E_ARM; return -1; } // also when it could not be painted grey
	return press(what);
}
static int (*their_made)(const char *id, void *widget);
static int on_made(const char *id, void *widget) {
	int r = their_made ? their_made(id, widget) : 0;
	made(id, widget);
	return r;
}
static int init_plugin(void *a, int b, uint32_t *calls) { // the seventh is for buttons (VitaDeploy)
	int r = TAI_CONTINUE(int, refs[INIT], a, b, calls);
	const char *plugin = a ? (const char *)(uintptr_t)((uint32_t *)a)[1] : 0;
	static uint32_t *table, first;
	if (same(plugin, "system_settings_plugin") && calls && calls[6] != (uint32_t)(uintptr_t)on_button && (calls != table || calls[6] == first)) {
		// The same table a second time, with another plugin's function in it, already leads to ours: it would go round for ever
		table = calls;
		first = calls[6];
		their_button = (int (*)(const char *, int, void *))(uintptr_t)calls[6];
		calls[6] = (uint32_t)(uintptr_t)on_button;
		their_made = (int (*)(const char *, void *))(uintptr_t)calls[5];
		calls[5] = (uint32_t)(uintptr_t)on_made;
	}
	return r;
}
static SceUID load_module(const char *path, SceSize args, void *argp, int flags, void *option, int *status) {
	SceUID id = TAI_CONTINUE(SceUID, refs[LOAD], path, args, argp, flags, option, status);
	if (ready || id < 0 || !path || !sceClibStrstr(path, "system_settings_core")) return id;
	ready = true;
	hooks[XML] = taiHookFunctionImport(&refs[XML], "SceSettings", 0x3D643CE8, 0x19FE55A8, load_xml);           // ScePafMisc
	hooks[GET] = taiHookFunctionImport(&refs[GET], "SceSystemSettingsCore", 0xC436F916, 0x16DDF3DC, get_int); // SceRegMgr
	hooks[SET] = taiHookFunctionImport(&refs[SET], "SceSystemSettingsCore", 0xC436F916, 0xD72EA399, set_int);
	hooks[INFO] = taiHookFunctionImport(&refs[INFO], "SceSystemSettingsCore", 0xC436F916, 0x58421DD1, get_info);
	hooks[TEXT] = taiHookFunctionImport(&refs[TEXT], "SceSystemSettingsCore", 0x4D9A9DD0, 0x19CEFDA7, get_text); // ScePafToplevel
	hooks[INIT] = taiHookFunctionImport(&refs[INIT], "SceSettings", 0x4D9A9DD0, 0xF5354FEF, init_plugin);
	return id;
}
int module_start(SceSize n, const void *arg) {
	(void)n; (void)arg;
	tai_module_info_t info;
	info.size = sizeof info;
	if (taiGetModuleInfo("SceSettings", &info) < 0) return SCE_KERNEL_START_NO_RESIDENT;
	sceIoMkdir(DIR, 0777);
	sceIoRemove(DIR "/log.txt");
	hooks[LOAD] = taiHookFunctionImport(&refs[LOAD], "SceSettings", 0xCAE9ACE6, 0x2DCC4AFA, load_module); // SceLibKernel
	return SCE_KERNEL_START_SUCCESS;
}
int _start(SceSize n, const void *arg) __attribute__((weak, alias("module_start")));
int module_stop(SceSize n, const void *arg) {
	(void)n; (void)arg;
	for (int i = 6; i >= 0; i--) if (hooks[i] >= 0) taiHookRelease(hooks[i], refs[i]);
	return SCE_KERNEL_STOP_SUCCESS;
}
