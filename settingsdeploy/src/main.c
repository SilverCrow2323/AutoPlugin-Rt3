// SettingsDeploy: hooks on imports of the Settings app, as HENkaku, VitaDeploy (SKGleba) and Tweaks Reborn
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

#define XML_MAX (128 * 1024)
#define VD_UX0 "ux0:app/SKGD3PL0Y"
#define VD_VS0 "vs0:app/NPXS10000"
void *memset(void *d, int v, size_t n) { return sceClibMemset(d, v, n); }
void *memcpy(void *d, const void *s, size_t n) { return sceClibMemcpy(d, s, n); }
int vshSysconIduModeClear(void);
int sceSblPmMgrSetProductModeOffForUser(void);
int vshSblAimgrIsGenuineDolce(void);
extern int page_error, page_code;
enum { E_FAILED, E_ARM, E_MISSING, E_OLDER, E_KERNEL };

static SceUID hooks[7] = {-1, -1, -1, -1, -1, -1, -1};
static tai_hook_ref_t refs[7];
enum { LOAD, XML, GET, SET, INFO, TEXT, INIT };
static char *memory;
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

// ---- VitaDeploy
enum { PATCHED, EXT2GRW, GET_LOC, MINFW, LAUNCHARG, SUBMAIN, FW_LINK, TAI_LINK, SET_APPS, GET_APPS, REMOTE, ENSO, ABBY }; // cfgk/cfgk.h
enum { MAIN_CARD = 1, MAIN_MODORU, MAIN_APPS = 4, MAIN_NEAR }; // main/main.h
static int out[9];
static Ask ask;
static void add(int command, uint32_t arg) { ask.c[ask.count].command = command; ask.c[ask.count++].arg = arg; }
// Settings may not look into ux0:app: a file there always seems to be missing (1.0 said that VitaDeploy was not installed).
// Only the loader of kernel modules, which works for the kernel, can say if it is there. The last place is ours
enum { IN_UX0, IN_NEAR, IN_OURS, NOWHERE };
static const char *const PLACE[3] = {VD_UX0 "/plugins/", VD_VS0 "/plugins/", DIR "/"};
static bool there_already(int r) { return r == (int)0x8002D013 || r == (int)0x800D2000; }
static int load_kernel(const char *file, int *result) {
	int r = 0;
	for (int i = IN_UX0; i < NOWHERE; i++) {
		char path[96];
		tai_module_args_t k;
		sceClibMemset(&k, 0, sizeof k);
		k.size = sizeof k;
		k.pid = KERNEL_PID;
		sceClibSnprintf(path, sizeof path, "%s%s", PLACE[i], file);
		r = taiLoadStartKernelModuleForUser(path, &k);
		log_line(path, i, r);
		*result = r;
		if (r >= 0 || there_already(r)) return i;
		if (r != (int)0x80010002 && r != (int)0x80010013) break;  // it is there, and does not want to: the same would happen with another copy
	}
	page_code = r;
	return NOWHERE;
}
static int where = NOWHERE;
// Loads VitaDeploy's kernel module, as its launcher does, then has the helper pass it what is in `ask`
static bool send(void) {
	int r;
	where = load_kernel("cfgk_v05.skprx", &r);
	if (where == NOWHERE) { page_error = E_KERNEL; return false; }
	SceIoStat s;
	if (sceIoGetstat(HELPER_PATH, &s) < 0 || s.st_size != sizeof HELPER_FILE) {
		SceUID f = sceIoOpen(HELPER_PATH, SCE_O_WRONLY | SCE_O_CREAT | SCE_O_TRUNC, 0666);
		if (f >= 0) { sceIoWrite(f, HELPER_FILE, sizeof HELPER_FILE); sceIoClose(f); }
	}
	ask.magic = HELPER_MAGIC;
	ask.out = out;
	sceClibMemset(out, 0, sizeof out);
	r = sceKernelLoadStartModule(HELPER_PATH, sizeof ask, &ask, 0, NULL, NULL);
	log_line("helper", out[8], r);
	if (!out[8]) { page_error = E_KERNEL; page_code = r; }
	return out[8];
}
static int open_deploy(void) {
	int r = sceAppMgrLaunchAppByUri(0xFFFFF, where == IN_NEAR ? "near:" : "psgm:play?titleid=SKGD3PL0Y");
	log_line("open", where, r);
	if (r < 0) page_code = r;
	return r;
}
// The kernel module would put VitaDeploy's own Settings page into the next app that starts: not here (PATCHED)
static int run(int part) {
	ask.count = 0;
	add(PATCHED, 1);
	add(LAUNCHARG, part ? 0 : (uint32_t)-1);
	if (part) add(SUBMAIN, part);
	if (part) add(REMOTE, values[V_BACKUP]);
	if (part == MAIN_MODORU) { add(FW_LINK, values[V_TARGET]); add(TAI_LINK, values[V_TAICFG]); add(ENSO, values[V_ENSO] && (values[V_TARGET] == 1 || values[V_TARGET] == 2)); }
	static char apps[16];
	if (part == MAIN_APPS) { for (int i = 0; i < 12; i++) apps[i] = (char)values[V_APPS + i]; add(SET_APPS, (uint32_t)(uintptr_t)apps); }
	if (!send()) return -1;
	if (where == IN_OURS) { page_error = E_MISSING; return -1; }  // the kernel part is ours, but this one is done by the app
	return open_deploy();
}
static bool too_old(int firmware) {
	static const uint32_t FW[4] = {0x03740011, 0x03600011, 0x03650011, 0x03680011};
	ask.count = 0;
	add(PATCHED, 1);
	add(MINFW, FW[firmware & 3]);
	if (!send()) return true;
	if (out[1]) page_error = E_OLDER;
	return out[1];
}
static int one(int command) { // 0 for all right
	ask.count = 0;
	add(PATCHED, 1);
	add(command, 0);
	return send() ? out[1] : -1;
}

static int press(int what) {
	static const char *const DEV[5] = {"sdstor0:ext-lp-ign-entire", "sdstor0:uma-pp-act-a", "sdstor0:uma-lp-act-entire", "sdstor0:int-lp-ign-userext", "sdstor0:xmc-lp-ign-userext"};
	int r;
	page_error = E_FAILED;
	page_code = 0;
	if (needs_arming(what)) {
		if (!values[V_ARMED]) { page_error = E_ARM; return -1; }
		values[V_ARMED] = 0;
	}
	log_line("button", what, 0);
	switch (what) {
	case DO_HENKAKU: return sceAppMgrLaunchAppByUri(0x20000, "http://jailbreak.psp2.dev/");
	case DO_GET: return sceAppMgrLaunchAppByUri(0xFFFFF, "psgm:play?titleid=RTAP00001");
	case DO_REBOOT: return scePowerRequestColdReset();
	case DO_FILES: // VitaShell; without it the copy that VitaDeploy has inside
		r = sceAppMgrLaunchAppByUri(0xFFFFF, "psgm:play?titleid=VITASHELL");
		log_line("vitashell", 0, r);
		return r >= 0 ? r : run(0);
	case DO_APPS: return run(MAIN_APPS);
	case DO_CARD: return run(MAIN_CARD);
	case DO_NEAR: return run(MAIN_NEAR);
	case DO_QUICK: {
		int was[3] = {values[V_TARGET], values[V_TAICFG], values[V_ENSO]};
		if (too_old(2)) return -1;
		values[V_TARGET] = 2; values[V_ENSO] = 1;
		values[V_TAICFG] = vshSblAimgrIsGenuineDolce() ? 3 : 4;
		r = run(MAIN_MODORU);
		values[V_TARGET] = was[0]; values[V_TAICFG] = was[1]; values[V_ENSO] = was[2];
		return r;
	}
	case DO_INSTALL:
		if (too_old(values[V_TARGET])) return -1;
		return run(MAIN_MODORU);
	case DO_CLEAN:
		if (format_device("sdstor0:int-lp-ign-updater", 6, false) < 0) return -1;
		return scePowerRequestColdReset();
	case DO_FORMAT: r = format_device(DEV[values[V_STORAGE] % 5], values[V_FS], values[V_STORAGE] < 3); log_line("format", values[V_STORAGE], r); if (r < 0) page_code = r; return r;
	case DO_GRW0: return one(EXT2GRW);
	case DO_BATTERY: return one(ABBY);
	case DO_IDU: return vshSysconIduModeClear();
	case DO_PRODUCT: return sceSblPmMgrSetProductModeOffForUser();
	case DO_AVLS: {
		if (load_kernel("naavls.skprx", &r) != NOWHERE) return 0;
		page_error = E_KERNEL;
		return -1;
	}
	}
	return -1;
}

// ---- the page
static int load_xml(void *o, const char *xml, int size, void *more) {
	const char *at = xml && size > 0 ? page_place(xml, size) : 0;
	if (at && !memory) {
		void *base = 0;
		SceUID id = sceKernelAllocMemBlock("settingsdeploy", SCE_KERNEL_MEMBLOCK_TYPE_USER_RW, XML_MAX, NULL);
		if (id >= 0 && sceKernelGetMemBlockBase(id, &base) >= 0) memory = base;
	}
	if (at && memory && size < XML_MAX) {
		int head = (int)(at - xml), rows = page_rows(memory + head, XML_MAX - size), v = 1;
		if (rows) {
			if (sceRegMgrGetKeyInt("/CONFIG/SYSTEM", "language", &v) >= 0) page_language = v == 5; // Italian
			sceClibMemcpy(memory, xml, head);
			sceClibMemcpy(memory + head + rows, at, size - head);
			xml = memory;
			size += rows;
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
	static uint16_t ring[8][320];
	static int next;
	uint16_t *o = ring[next++ % 8];
	int n = 0;
	for (const uint8_t *p = (const uint8_t *)s; *p && n < 319;) { // ours: at most three bytes a letter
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
	return what != DO_NOTHING ? press(what) : their_button ? their_button(id, a, b) : 0;
}
static int init_plugin(void *a, int b, uint32_t *calls) { // the seventh is for buttons (VitaDeploy)
	int r = TAI_CONTINUE(int, refs[INIT], a, b, calls);
	const char *plugin = a ? (const char *)(uintptr_t)((uint32_t *)a)[1] : 0;
	if (same(plugin, "system_settings_plugin") && calls && calls[6] != (uint32_t)(uintptr_t)on_button) {
		their_button = (int (*)(const char *, int, void *))(uintptr_t)calls[6];
		calls[6] = (uint32_t)(uintptr_t)on_button;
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
