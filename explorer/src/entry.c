// Explorer: the entry in Settings. Hooks on imports of the Settings app, as HENkaku, VitaDeploy (SKGleba) and
// SettingsDeploy do. Whatever isn't ours goes straight through. The rest is loaded only when a button is pressed.
#include <psp2/io/fcntl.h>
#include <psp2/io/stat.h>
#include <psp2/kernel/clib.h>
#include <psp2/kernel/modulemgr.h>
#include <psp2/kernel/sysmem.h>
#include <psp2/registrymgr.h>
#include <taihen.h>
#include "rx.h"
#include "page.h"
#include "words.h"

#define XML_MAX (128 * 1024)
void *memset(void *d, int v, size_t n) { return sceClibMemset(d, v, n); }
void *memcpy(void *d, const void *s, size_t n) { return sceClibMemcpy(d, s, n); }

enum { LOAD, XML, GET, SET, INFO, TEXT, INIT, HOOKS };
static SceUID hooks[HOOKS] = {-1, -1, -1, -1, -1, -1, -1};
static tai_hook_ref_t refs[HOOKS];
static char *memory;
static bool ready;
static int system_too;                                           // the switch: until Settings is closed
static int (*open_pages)(const char *folder, int language, int system);

static bool same(const char *a, const char *b) { return a && !sceClibStrcmp(a, b); }
static void log_line(const char *what, int code) {
	char s[128];
	SceUID f = sceIoOpen(DIR "/log.txt", SCE_O_WRONLY | SCE_O_CREAT | SCE_O_APPEND, 0666);
	if (f < 0) return;
	sceIoWrite(f, s, sceClibSnprintf(s, sizeof s, "%s %08X\n", what, (unsigned)code));
	sceIoClose(f);
}

static int press(int what) {
	static const char *const FOLDER[] = {"", "ux0:data", "ur0:tai"};
	int r;
	page_error = W_E_FILES;
	if (!open_pages) {
		tai_module_args_t k;
		sceClibMemset(&k, 0, sizeof k);
		k.size = sizeof k;
		k.pid = KERNEL_PID;
		r = taiLoadStartKernelModuleForUser(DIR "/rtexplorer_k.skprx", &k);
		log_line("kernel part", r);
		if (r < 0 && r != (int)0x8002D013) { page_code = (unsigned)r; return -1; } // that one: it is there since before
		Start s = {START_MAGIC, &open_pages};
		int status = 0;
		r = sceKernelLoadStartModule(DIR "/rtexplorer_ui.suprx", sizeof s, &s, 0, NULL, &status);
		log_line("pages", r < 0 ? r : status);
		if (r < 0 || !open_pages) { page_code = (unsigned)(r < 0 ? r : status); return -1; }
	}
	page_error = W_E_LOAD;
	r = open_pages(FOLDER[what], page_console, system_too);
	log_line("open", r);
	page_code = r < 0 ? (unsigned)r : 0;
	return r < 0 ? -1 : 0;
}

// ---- the page
static int load_xml(void *o, const char *xml, int size, void *more) {
	const char *at = xml && size > 0 ? page_place(xml, size) : 0;
	if (at && !memory) {
		void *base = 0;
		SceUID id = sceKernelAllocMemBlock("rtexplorer_xml", SCE_KERNEL_MEMBLOCK_TYPE_USER_RW, XML_MAX, NULL);
		if (id >= 0 && sceKernelGetMemBlockBase(id, &base) >= 0) memory = base;
	}
	if (at && memory && size < XML_MAX) {
		int head = (int)(at - xml), rows = page_rows(memory + head, XML_MAX - size), v = 1;
		if (rows) {
			if (sceRegMgrGetKeyInt("/CONFIG/SYSTEM", "language", &v) >= 0) page_console = v;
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
	if (value) *value = system_too;
	return 0;
}
static int set_int(const char *category, const char *name, int value) {
	if (!same(category, CATEGORY)) return TAI_CONTINUE(int, refs[SET], category, name, value);
	system_too = value != 0;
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
static uint32_t *table, first;
static int on_button(const char *id, int a, void *b) {
	int what = page_press(id);
	return what != PRESS_NONE ? press(what) : their_button ? their_button(id, a, b) : 0;
}
static int init_plugin(void *a, int b, uint32_t *calls) { // the seventh is for buttons (VitaDeploy)
	int r = TAI_CONTINUE(int, refs[INIT], a, b, calls);
	const char *plugin = a ? (const char *)(uintptr_t)((uint32_t *)a)[1] : 0;
	if (!same(plugin, "system_settings_plugin") || !calls || calls[6] == (uint32_t)(uintptr_t)on_button) return r;
	// The same table a second time, with another plugin's function in it: that one already leads to ours, and would go round for ever
	if (calls == table && calls[6] != first) return r;
	table = calls;
	first = calls[6];
	their_button = (int (*)(const char *, int, void *))(uintptr_t)calls[6];
	calls[6] = (uint32_t)(uintptr_t)on_button;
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
	for (int i = HOOKS - 1; i >= 0; i--) if (hooks[i] >= 0) taiHookRelease(hooks[i], refs[i]);
	return SCE_KERNEL_STOP_SUCCESS;
}
