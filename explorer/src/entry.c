// Explorer: the entry in Settings. Hooks on imports of the Settings app, as HENkaku, VitaDeploy (SKGleba) and
// SettingsDeploy do. Whatever isn't ours goes straight through. A button opens an app: 1.0 had pages of its own inside
// Settings, and they stopped it on the first console that tried them (the source is in the branch esplora-risorse).
#include <psp2/appmgr.h>
#include <psp2/io/fcntl.h>
#include <psp2/io/stat.h>
#include <psp2/kernel/clib.h>
#include <psp2/kernel/modulemgr.h>
#include <psp2/kernel/sysmem.h>
#include <psp2/registrymgr.h>
#include <taihen.h>
#include "page.h"
#define DIR "ur0:data/rtexplorer"
#define WANT_DIR "ur0:data/settingsdeploy" // where AutoPlugin Rt:3 looks for what to install

void *memset(void *d, int v, size_t n) { return sceClibMemset(d, v, n); }
void *memcpy(void *d, const void *s, size_t n) { return sceClibMemcpy(d, s, n); }

enum { LOAD, XML, TEXT, INIT, HOOKS };
static SceUID hooks[HOOKS] = {-1, -1, -1, -1};
static tai_hook_ref_t refs[HOOKS];
static char *memory;
static SceUID block = -1;
static int block_size;
static bool ready;
static bool same(const char *a, const char *b) { return a && !sceClibStrcmp(a, b); }
static void log_line(const char *what, int code) {
	char s[128];
	SceUID f = sceIoOpen(DIR "/log.txt", SCE_O_WRONLY | SCE_O_CREAT | SCE_O_APPEND, 0666);
	if (f < 0) return;
	sceIoWrite(f, s, sceClibSnprintf(s, sizeof s, "%s %08X\n", what, (unsigned)code));
	sceIoClose(f);
}

static int open_app(const char *uri) {
	int r = sceAppMgrLaunchAppByUri(0xFFFFF, uri);
	log_line(uri, r);
	return r;
}
static int press(int what) {
	if (what == PRESS_SHELL) { page_error = E_NO_SHELL; return open_app("psgm:play?titleid=VITASHELL") < 0 ? -1 : 0; }
	if (open_app("psgm:play?titleid=FILEMGR01") >= 0) return 0;
	page_error = E_NO_APP;
	sceIoMkdir(WANT_DIR, 0777);
	SceUID f = sceIoOpen(WANT_DIR "/want.txt", SCE_O_WRONLY | SCE_O_CREAT | SCE_O_TRUNC, 0666);
	if (f < 0) return -1;
	sceIoWrite(f, "app FILEMGR01\n", 14);
	sceIoClose(f);
	if (open_app("psgm:play?titleid=RTAP00001") >= 0) return 0;
	sceIoRemove(WANT_DIR "/want.txt");
	return -1;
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
	block = sceKernelAllocMemBlock("rtexplorer_xml", SCE_KERNEL_MEMBLOCK_TYPE_USER_RW, want, NULL);
	if (block >= 0 && sceKernelGetMemBlockBase(block, &base) >= 0) { memory = base; block_size = want; }
	else log_line("no memory for the page", block);
	return memory != 0;
}
static int load_xml(void *o, const char *xml, int size, void *more) {
	const char *at = xml && size > 0 ? page_place(xml, size) : 0;
	if (at) {
		int v = 1;
		if (sceRegMgrGetKeyInt("/CONFIG/SYSTEM", "language", &v) >= 0) page_console = v;
		int head = (int)(at - xml), room = 4 * 1024, rows = take(size + room) ? page_rows(memory + head, room) : 0;
		log_line("page", rows);
		if (rows) {
			sceClibMemcpy(memory, xml, head);
			sceClibMemcpy(memory + head + rows, at, size - head);
			xml = memory;
			size += rows;
		}
	}
	return TAI_CONTINUE(int, refs[XML], o, xml, size, more);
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
