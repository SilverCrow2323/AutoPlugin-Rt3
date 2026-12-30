// Two halves of one plugin. In the home screen's process (*main): puts the new database in before the home screen opens it,
// watches that it starts, makes the copies and opens the apps that Settings asks for. In Settings (*NPXS10015,
// *NPXS10016): the page. No picture, no bubble and no function of the home screen is touched.
#include <psp2/appmgr.h>
#include <psp2/ctrl.h>
#include <psp2/io/fcntl.h>
#include <psp2/io/stat.h>
#include <psp2/kernel/clib.h>
#include <psp2/kernel/modulemgr.h>
#include <psp2/kernel/processmgr.h>
#include <psp2/kernel/sysmem.h>
#include <psp2/kernel/threadmgr.h>
#include <psp2/power.h>
#include <psp2/registrymgr.h>
#include <stdarg.h>
#include <taihen.h>
#include "rla.h"
#include "sql.h"

#ifdef __vita__
void *memset(void *d, int v, size_t n) { return sceClibMemset(d, v, n); }
void *memcpy(void *d, const void *s, size_t n) { return sceClibMemcpy(d, s, n); }
#endif

static void log_line(const char *fmt, ...) {
	char line[200];
	va_list a;
	va_start(a, fmt);
	int n = sceClibVsnprintf(line, sizeof line, fmt, a);
	va_end(a);
	SceUID f = sceIoOpen(LOG_PATH, SCE_O_WRONLY | SCE_O_CREAT | SCE_O_APPEND, 0666);
	if (f < 0) return;
	sceIoWrite(f, line, n < (int)sizeof line ? n : (int)sizeof line - 1);
	sceIoClose(f);
}
static bool exists(const char *path) { SceIoStat s; return sceIoGetstat(path, &s) >= 0; }
static int read_file(const char *path, void *out, int size) {
	SceUID f = sceIoOpen(path, SCE_O_RDONLY, 0);
	if (f < 0) return -1;
	int n = sceIoRead(f, out, size);
	sceIoClose(f);
	return n;
}
static bool write_file(const char *path, const void *from, int size) {
	SceUID f = sceIoOpen(path, SCE_O_WRONLY | SCE_O_CREAT | SCE_O_TRUNC, 0666);
	if (f < 0) return false;
	bool ok = sceIoWrite(f, from, size) == size && sceIoSyncByFd(f, 0) >= 0;
	return sceIoClose(f) >= 0 && ok;
}
static uint32_t crc(uint32_t c, const uint8_t *p, int n) {
	c = ~c;
	while (n--) { c ^= *p++; for (int k = 0; k < 8; k++) c = c >> 1 ^ (0xEDB88320u & -(c & 1)); }
	return ~c;
}
typedef struct { uint32_t size, crc; } Sum;
static uint8_t buffer[32 * 1024];
static bool sum_of(const char *path, Sum *s) {
	*s = (Sum){0, 0};
	SceUID f = sceIoOpen(path, SCE_O_RDONLY, 0);
	if (f < 0) return false;
	int n;
	while ((n = sceIoRead(f, buffer, sizeof buffer)) > 0) { s->crc = crc(s->crc, buffer, n); s->size += n; }
	sceIoClose(f);
	return n == 0 && s->size >= 4096;
}
static bool same_sum(const Sum *a, const Sum *b) { return a->size == b->size && a->crc == b->crc; }
static bool copy(const char *from, const char *to, Sum *s) { // and reads it again
	SceUID i = sceIoOpen(from, SCE_O_RDONLY, 0), o = i < 0 ? -1 : sceIoOpen(to, SCE_O_WRONLY | SCE_O_CREAT | SCE_O_TRUNC, 0666);
	int n = -1;
	*s = (Sum){0, 0};
	if (o >= 0) while ((n = sceIoRead(i, buffer, sizeof buffer)) > 0) {
		if (sceIoWrite(o, buffer, n) != n) { n = -1; break; }
		s->crc = crc(s->crc, buffer, n);
		s->size += n;
	}
	if (i >= 0) sceIoClose(i);
	if (o >= 0) { if (sceIoSyncByFd(o, 0) < 0) n = -1; if (sceIoClose(o) < 0) n = -1; }
	Sum back;
	return n == 0 && s->size >= 4096 && sum_of(to, &back) && same_sum(s, &back);
}

// ---- in the home screen's process, before the home screen itself
static bool put_in(const char *from, const Sum *want) { // in Sony's place; the old one goes only when the new one is beside it, whole
	Sum s;
	if (exists(APPDB "-journal")) { log_line("a change of the home screen's own is not finished: not now\n"); return false; }
	if (!copy(from, APPDB ".rtla", &s) || (want && !same_sum(&s, want))) { sceIoRemove(APPDB ".rtla"); log_line("the copy is not right\n"); return false; }
	int r = sceIoRename(APPDB, APPDB ".old");
	if (r < 0) { sceIoRemove(APPDB ".rtla"); log_line("in use: %08X\n", (unsigned)r); return false; }
	r = sceIoRename(APPDB ".rtla", APPDB);
	if (r < 0) { log_line("not put in: %08X, back %08X\n", (unsigned)r, (unsigned)sceIoRename(APPDB ".old", APPDB)); return false; }
	sceIoRemove(APPDB ".old");
	return true;
}
static void at_start(void) {
	Sum want, s;
	char tries = 0;
	if (!exists(APPDB) && exists(APPDB ".old")) log_line("the last change stopped halfway: %08X\n", (unsigned)sceIoRename(APPDB ".old", APPDB));
	if (exists(APPDB)) { sceIoRemove(APPDB ".old"); sceIoRemove(APPDB ".rtla"); }
	if (read_file(GO_PATH, &want, sizeof want) == sizeof want) {
		sceIoRemove(GO_PATH); // once only, whatever happens
		if (sum_of(NEW_PATH, &s) && same_sum(&s, &want) && copy(APPDB, BEFORE_PATH, &s) && put_in(NEW_PATH, &want)) {
			sceIoRemove(BEFORE_PLACES);
			sceIoRename(PLACES_PATH, BEFORE_PLACES);
			sceIoRename(NEW_PLACES, PLACES_PATH);
			write_file(TRIAL_PATH, "1", 1);
			log_line("the new order is in\n");
		} else log_line("the new order was not used\n");
		sceIoRemove(NEW_PATH);
		sceIoRemove(NEW_PLACES);
		return;
	}
	if (read_file(TRIAL_PATH, &tries, 1) != 1) return;
	if (tries < '3') { tries++; write_file(TRIAL_PATH, &tries, 1); return; }
	// Three starts that did not get to 30 seconds: the database of before
	sceIoRemove(TRIAL_PATH);
	if (put_in(BEFORE_PATH, 0)) {
		sceIoRemove(PLACES_PATH);
		sceIoRename(BEFORE_PLACES, PLACES_PATH);
		log_line("three starts did not finish: the order of before is back\n");
	}
}
static int read_at(void *file, uint32_t offset, void *out, int size) { return sceIoPread(*(SceUID *)file, out, size, offset); }
static void list_apps(void) {
	static char text[APPS_MAX * 72], was[APPS_MAX * 72];
	SceUID f = sceIoOpen(APPDB, SCE_O_RDONLY, 0);
	if (f < 0) { log_line("app.db: %08X\n", (unsigned)f); return; }
	int n = apps_list(read_at, &f, text, sizeof text);
	sceIoClose(f);
	if (n <= 0) return; // the home screen may be writing it: again later
	if (read_file(APPS_PATH, was, sizeof was) != n || sceClibMemcmp(was, text, n)) { write_file(APPS_PATH, text, n); log_line("the list of Sony's apps, %d bytes\n", n); }
}
static void copy_for_settings(void) { // only one that nobody was writing meanwhile
	bool ok = false;
	for (int i = 0; i < 5 && !ok; i++) {
		SceIoStat a, b;
		Sum s;
		if (i) sceKernelDelayThread(300 * 1000);
		ok = !exists(APPDB "-journal") && sceIoGetstat(APPDB, &a) >= 0 && copy(APPDB, WORK_PATH, &s) && !exists(APPDB "-journal") && sceIoGetstat(APPDB, &b) >= 0
			&& a.st_size == b.st_size && !sceClibMemcmp(&a.st_mtime, &b.st_mtime, sizeof a.st_mtime);
	}
	write_file(COPIED_PATH, ok ? "1" : "0", 1);
	log_line("a copy for Settings: %d\n", ok);
}
static void open_app(const char *id) {
	char uri[48];
	int r = sceAppMgrLaunchAppByName2ForShell(id, NULL, NULL);
	if (r < 0) {
		sceClibSnprintf(uri, sizeof uri, "psgm:play?titleid=%s", id);
		r = sceAppMgrLaunchAppByUri(0xFFFFF, uri);
	}
	log_line("open %s: %08X\n", id, (unsigned)r);
}
static volatile bool running;
static SceUID thread = -1;
static int worker(SceSize n, void *arg) {
	(void)n; (void)arg;
	for (int tick = 0; running; tick++) {
		sceKernelDelayThread(100 * 1000);
		if (tick < 100) continue; // the start is the home screen's
		if (exists(ASK_PATH)) { sceIoRemove(ASK_PATH); copy_for_settings(); }
		char id[ID_SIZE] = "";
		if (read_file(OPEN_PATH, id, ID_SIZE - 1) == ID_SIZE - 1) { sceIoRemove(OPEN_PATH); open_app(id); }
		if (tick == 300 && exists(TRIAL_PATH)) { sceIoRemove(TRIAL_PATH); log_line("it started well\n"); }
		if (tick == 150 || tick % 600 == 300) list_apps();
	}
	return sceKernelExitThread(0);
}
static void shell_start(void) {
	SceIoStat s;
	if (sceIoGetstat(LOG_PATH, &s) >= 0 && s.st_size > 32 * 1024) sceIoRemove(LOG_PATH);
	log_line("== " NAME "\n");
	sceIoRemove(ASK_PATH);
	sceIoRemove(OPEN_PATH);
	sceIoRemove(WORK_PATH);
	if (exists(DIR "/config.txt")) { // up to 2.3, which redrew the home screen: this one takes its place
		static const char *const OLD[] = {"desk.txt", "launchers.txt", "apps.txt", "status.txt", "page.rco", "paging", "trying", "booting", "disabled", "version", "news.bin", "trying-news", "feeds.txt", "when_news", "settings.rco", "settings.stamp", "config.txt"};
		char path[64];
		for (unsigned i = 0; i < sizeof OLD / sizeof *OLD; i++) { sceClibSnprintf(path, sizeof path, DIR "/%s", OLD[i]); sceIoRemove(path); }
		log_line("the version before is gone\n");
	}
	at_start();
	running = true;
	thread = sceKernelCreateThread("rtlivearea", worker, 0xA0, 0x8000, 0, 0, NULL);
	if (thread >= 0) sceKernelStartThread(thread, 0, NULL);
}

// ---- in Settings
#define XML_MAX (160 * 1024)
static SceUID hooks[7] = {-1, -1, -1, -1, -1, -1, -1};
static tai_hook_ref_t refs[7];
enum { LOAD, XML, GET, SET, INFO, TEXT, INIT };
static char *memory;
static bool same(const char *a, const char *b) { return a && !sceClibStrcmp(a, b); }

static int order_thread(SceSize n, void *arg) { // SQLite wants more stack than Settings gives
	(void)n; (void)arg;
	void *base = 0;
	SceUID block = sceKernelAllocMemBlock("rtlivearea_order", SCE_KERNEL_MEMBLOCK_TYPE_USER_RW, ORDER_MEMORY + 64 * 1024, NULL);
	if (block < 0 || sceKernelGetMemBlockBase(block, &base) < 0) { page_error = E_FAILED; page_code = block; return sceKernelExitThread(0); }
	Places *was = (Places *)((char *)base + ORDER_MEMORY), *now = was + 1;
	_Static_assert(sizeof(Places) * 2 <= 64 * 1024, "more memory");
	Report r = {0};
	sqlite3 *db = 0;
	Sum s;
	page_error = E_SQL;
	if ((page_code = sql_ready())) return sceKernelExitThread(0);
	if ((page_code = sql_open(WORK_PATH, &db))) { if (db) sqlite3_close(db); return sceKernelExitThread(0); }
	if (read_file(PLACES_PATH, was, sizeof *was) < 8 || was->magic != PLACES_MAGIC || was->count > PLACES_MAX) was->count = 0;
	bool ok = order_apply(db, &page_config, was, now, &r, base);
	int closed = sqlite3_close(db);
	log_line("order: %s, hidden %d, back %d, moved %d, no room for %d, changed %d\n", ok ? "ready" : r.why, r.hidden, r.back, r.moved, r.left, r.changed);
	page_error = !ok || closed ? E_ORDER : !r.changed ? E_NOTHING : E_WRITE;
	if (!ok || closed || !r.changed) return sceKernelExitThread(0);
	sceIoRemove(NEW_PATH);
	if (sceIoRename(WORK_PATH, NEW_PATH) >= 0 && sum_of(NEW_PATH, &s) && write_file(NEW_PLACES, now, 8 + (int)(now->count * sizeof(Place))) && write_file(GO_PATH, &s, sizeof s)) page_error = -1;
	return sceKernelExitThread(0);
}
static int apply(void) {
	char ok = 0;
	page_error = E_NO_SHELL;
	page_code = 0;
	sceIoRemove(COPIED_PATH);
	sceIoRemove(GO_PATH);
	if (!write_file(ASK_PATH, "", 0)) { page_error = E_WRITE; return -1; }
	for (int i = 0; i < 100 && read_file(COPIED_PATH, &ok, 1) != 1; i++) sceKernelDelayThread(100 * 1000);
	sceIoRemove(ASK_PATH);
	sceIoRemove(COPIED_PATH);
	if (!ok) return -1;
	if (ok != '1') { page_error = E_COPY; return -1; }
	SceUID t = sceKernelCreateThread("rtlivearea_order", order_thread, 0x10000100, 0x40000, 0, 0, NULL);
	if (t < 0 || sceKernelStartThread(t, 0, NULL) < 0) { page_error = E_FAILED; page_code = t; return -1; }
	sceKernelWaitThreadEnd(t, NULL, NULL);
	sceKernelDeleteThread(t);
	sceIoRemove(WORK_PATH);
	if (page_error >= 0) { sceIoRemove(GO_PATH); return -1; }
	return scePowerRequestColdReset();
}
static int load_xml(void *o, const char *xml, int size, void *more) {
	const char *at = xml && size > 0 ? page_place(xml, size) : 0;
	if (at && !memory) {
		void *base = 0;
		SceUID id = sceKernelAllocMemBlock("rtlivearea", SCE_KERNEL_MEMBLOCK_TYPE_USER_RW, XML_MAX, NULL);
		if (id >= 0 && sceKernelGetMemBlockBase(id, &base) >= 0) memory = base;
	}
	if (at && memory && size < XML_MAX) {
		static char text[APPS_MAX * 72];
		int n = read_file(APPS_PATH, text, sizeof text), v = 1;
		page_apps(text, n > 0 ? n : 0);
		n = read_file(CONFIG_PATH, text, sizeof text);
		config_parse(&page_config, text, n > 0 ? n : 0);
		if (sceRegMgrGetKeyInt("/CONFIG/SYSTEM", "language", &v) >= 0) page_language = v;
		int head = (int)(at - xml), rows = page_rows(memory + head, XML_MAX - size);
		if (rows) {
			sceClibMemcpy(memory, xml, head);
			sceClibMemcpy(memory + head + rows, at, size - head);
			xml = memory;
			size += rows;
		}
	}
	return TAI_CONTINUE(int, refs[XML], o, xml, size, more);
}
static int get_int(const char *category, const char *name, int *value) {
	if (!same(category, "/CONFIG/RTLA")) return TAI_CONTINUE(int, refs[GET], category, name, value);
	if (value) *value = page_get(name);
	return 0;
}
static int set_int(const char *category, const char *name, int value) {
	if (!same(category, "/CONFIG/RTLA")) return TAI_CONTINUE(int, refs[SET], category, name, value);
	static char text[APPS_MAX * 16 + 32];
	if (page_set(name, value)) write_file(CONFIG_PATH, text, config_print(&page_config, text, sizeof text));
	return 0;
}
static int get_info(const char *category, void *info, int more) {
	if (!same(category, "/CONFIG/RTLA")) return TAI_CONTINUE(int, refs[INFO], category, info, more);
	if (info) ((int *)info)[2] = 0x00040000; // a number
	return 0;
}
static const uint16_t *get_text(void *arg, const char **id) {
	const char *s = id && *id ? page_text(*id) : 0;
	if (!s) return TAI_CONTINUE(const uint16_t *, refs[TEXT], arg, id);
	static uint16_t ring[8][400];
	static int next;
	uint16_t *o = ring[next++ % 8];
	int n = 0;
	for (const uint8_t *p = (const uint8_t *)s; *p && n < 399;) {
		int more = *p >= 0xF0 ? 3 : *p >= 0xE0 ? 2 : *p >= 0xC0 ? 1 : 0;
		uint32_t c = more ? *p & (0x3F >> more) : *p;
		p++;
		while (more-- && (*p & 0xC0) == 0x80) c = c << 6 | (*p++ & 0x3F);
		o[n++] = c > 0xFFFF ? 0x25A1 : (uint16_t)c;
	}
	o[n] = 0;
	return o;
}
static int (*their_button)(const char *id, int a, void *b);
static int on_button(const char *id, int a, void *b) {
	const char *app = 0;
	switch (page_press(id, &app)) {
	case DO_APPLY: return apply();
	case DO_OPEN:
		page_error = E_WRITE;
		page_code = 0;
		return write_file(OPEN_PATH, app, ID_SIZE - 1) ? 0 : -1;
	}
	return their_button ? their_button(id, a, b) : 0;
}
#ifndef __vita__
int on_button_pc(const char *id) { return on_button(id, 0, 0); } // tests/test_whole.py
#endif
static int init_plugin(void *a, int b, uint32_t *calls) { // the seventh is for buttons (VitaDeploy, SKGleba)
	int r = TAI_CONTINUE(int, refs[INIT], a, b, calls);
	const char *plugin = a ? (const char *)(uintptr_t)((uint32_t *)a)[1] : 0;
	static uint32_t *table, first;
	if (same(plugin, "system_settings_plugin") && calls && calls[6] != (uint32_t)(uintptr_t)on_button && (calls != table || calls[6] == first)) {
		table = calls; // a second time, with another plugin's function in it, it already leads to ours
		first = calls[6];
		their_button = (int (*)(const char *, int, void *))(uintptr_t)calls[6];
		calls[6] = (uint32_t)(uintptr_t)on_button;
	}
	return r;
}
static SceUID load_module(const char *path, SceSize args, void *argp, int flags, void *option, int *status) {
	static bool ready;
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
	bool shell = taiGetModuleInfo("SceShell", &info) >= 0;
	if (!shell && taiGetModuleInfo("SceSettings", &info) < 0) return SCE_KERNEL_START_NO_RESIDENT;
	sceIoMkdir(DIR, 0777);
	if (shell) shell_start();
	else hooks[LOAD] = taiHookFunctionImport(&refs[LOAD], "SceSettings", 0xCAE9ACE6, 0x2DCC4AFA, load_module); // SceLibKernel
	return SCE_KERNEL_START_SUCCESS;
}
int _start(SceSize n, const void *arg) __attribute__((weak, alias("module_start")));
int module_stop(SceSize n, const void *arg) {
	(void)n; (void)arg;
	running = false;
	if (thread >= 0) { sceKernelWaitThreadEnd(thread, NULL, NULL); sceKernelDeleteThread(thread); }
	for (int i = 6; i >= 0; i--) if (hooks[i] >= 0) taiHookRelease(hooks[i], refs[i]);
	return SCE_KERNEL_STOP_SUCCESS;
}
