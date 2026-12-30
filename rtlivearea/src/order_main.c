// order.suprx: makes the new order from the copy of the home screen's database, then goes away. It has SQLite inside
// (public domain, sqlite.org): Sony's own module did not start where the plugin needs it.
#include <psp2/kernel/modulemgr.h>
#include <psp2/kernel/sysmem.h>
#include <psp2/kernel/threadmgr.h>
#include "files.h"
#include "order.h"
#include "sql.h"
#ifdef __vita__
void *memset(void *d, int v, size_t n) { return sceClibMemset(d, v, n); }
void *memcpy(void *d, const void *s, size_t n) { return sceClibMemcpy(d, s, n); }
struct tm;
struct tm *gmtime(const long long *t) { (void)t; return 0; } // no dates in here
size_t strftime(char *out, size_t n, const char *f, const struct tm *t) { (void)n; (void)f; (void)t; *out = 0; return 0; }
#endif
static Order *job;
static int stop(int error, int code) { job->answer->error = error; job->answer->code = code; return 0; }
static int make(void) {
	void *base = 0;
	int r;
	SceUID block = sceKernelAllocMemBlock("rtlivearea_order", SCE_KERNEL_MEMBLOCK_TYPE_USER_RW, ORDER_MEMORY + 64 * 1024, NULL);
	if (block < 0 || sceKernelGetMemBlockBase(block, &base) < 0) return stop(E_FAILED, block);
	Places *was = (Places *)((char *)base + ORDER_MEMORY), *now = was + 1;
	_Static_assert(sizeof(Places) * 2 <= 64 * 1024, "more memory");
	Report rep = {0};
	sqlite3 *db = 0;
	Sum s;
	bool ok = false;
	if ((r = sql_ready())) { log_line("SQLite: %08X\n", (unsigned)r); stop(E_SQL, r); goto out; }
	if ((r = sql_open(WORK_PATH, &db))) { log_line("SQLite does not open the copy: %d\n", r); if (db) sqlite3_close(db); stop(E_SQL, r); goto out; }
	if (read_file(PLACES_PATH, was, sizeof *was) < 8 || was->magic != PLACES_MAGIC || was->count > PLACES_MAX) was->count = 0;
	ok = order_apply(db, job->config, was, now, &rep, base);
	r = sqlite3_close(db);
	log_line("order: %s, hidden %d, back %d, moved %d, no room for %d, changed %d\n", ok ? "ready" : rep.why, rep.hidden, rep.back, rep.moved, rep.left, rep.changed);
	if (!ok || r) { stop(E_ORDER, r); goto out; }
	if (!rep.changed) { stop(E_NOTHING, 0); goto out; }
	state_set(S_READY, 0, rep.hidden);
	stop(E_WRITE, 0);
	sceIoRemove(NEW_PATH);
	if (sceIoRename(WORK_PATH, NEW_PATH) >= 0 && sum_of(NEW_PATH, &s) && write_file(NEW_PLACES, now, 8 + (int)(now->count * sizeof(Place))) && write_file(GO_PATH, &s, sizeof s)) stop(-1, 0);
out:
	sql_end();
	sceKernelFreeMemBlock(block);
	return 0;
}
static int run(SceSize n, void *arg) { (void)n; (void)arg; make(); return sceKernelExitThread(0); }
int module_start(SceSize n, const void *arg) {
	if (n != sizeof(Order)) return SCE_KERNEL_START_FAILED;
	Order mine;
	sceClibMemcpy(&mine, arg, sizeof mine);
	job = &mine;
	SceUID t = sceKernelCreateThread("rtlivearea_order", run, 0x10000100, 0x40000, 0, 0, NULL); // SQLite wants more stack than is given
	if (t < 0 || sceKernelStartThread(t, 0, NULL) < 0) { stop(E_FAILED, t); return SCE_KERNEL_START_NO_RESIDENT; }
	sceKernelWaitThreadEnd(t, NULL, NULL);
	sceKernelDeleteThread(t);
	return SCE_KERNEL_START_NO_RESIDENT; // its work is done: out of the memory
}
#ifdef __vita__
int _start(SceSize n, const void *arg) __attribute__((weak, alias("module_start")));
#endif
int module_stop(SceSize n, const void *arg) { (void)n; (void)arg; return SCE_KERNEL_STOP_SUCCESS; }
