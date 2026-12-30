// SQLite for order.suprx: its way to the files, and its memory. The file is a copy that nobody else has open.
#include <psp2/io/fcntl.h>
#include <psp2/io/stat.h>
#include <psp2/kernel/clib.h>
#include <psp2/kernel/processmgr.h>
#include <psp2/kernel/sysmem.h>
#include <psp2/kernel/threadmgr.h>
#include "rla.h"
#include "sql.h"
#define WAY "rtla"

typedef struct { sqlite3_file base; SceUID fd; } File;
static SceUID fd_of(sqlite3_file *f) { return ((File *)f)->fd; }
static int f_close(sqlite3_file *f) { sceIoClose(fd_of(f)); return SQLITE_OK; }
static int f_read(sqlite3_file *f, void *out, int n, sqlite3_int64 at) {
	int got = sceIoPread(fd_of(f), out, n, at);
	if (got < 0) return SQLITE_IOERR_READ;
	if (got == n) return SQLITE_OK;
	sceClibMemset((char *)out + got, 0, n - got);
	return SQLITE_IOERR_SHORT_READ;
}
static int f_write(sqlite3_file *f, const void *from, int n, sqlite3_int64 at) { return sceIoPwrite(fd_of(f), from, n, at) == n ? SQLITE_OK : SQLITE_IOERR_WRITE; }
static int f_cut(sqlite3_file *f, sqlite3_int64 size) {
	SceIoStat s;
	sceClibMemset(&s, 0, sizeof s);
	s.st_size = size;
	return sceIoChstatByFd(fd_of(f), &s, SCE_CST_SIZE) < 0 ? SQLITE_IOERR_TRUNCATE : SQLITE_OK;
}
static int f_sync(sqlite3_file *f, int how) { (void)how; return sceIoSyncByFd(fd_of(f), 0) < 0 ? SQLITE_IOERR_FSYNC : SQLITE_OK; }
static int f_size(sqlite3_file *f, sqlite3_int64 *out) { *out = sceIoLseek(fd_of(f), 0, SCE_SEEK_END); return *out < 0 ? SQLITE_IOERR_FSTAT : SQLITE_OK; }
static int f_lock(sqlite3_file *f, int how) { (void)f; (void)how; return SQLITE_OK; }
static int f_locked(sqlite3_file *f, int *out) { (void)f; *out = 0; return SQLITE_OK; }
static int f_control(sqlite3_file *f, int what, void *arg) { (void)f; (void)what; (void)arg; return SQLITE_NOTFOUND; }
static int f_sector(sqlite3_file *f) { (void)f; return 512; }
static int f_kind(sqlite3_file *f) { (void)f; return 0; }
static const sqlite3_io_methods METHODS = {1, f_close, f_read, f_write, f_cut, f_sync, f_size, f_lock, f_lock, f_locked, f_control, f_sector, f_kind};

static int v_open(sqlite3_vfs *v, const char *name, sqlite3_file *f, int flags, int *out) {
	(void)v;
	f->pMethods = 0;
	if (!name) return SQLITE_CANTOPEN; // no temporary files: those stay in memory
	SceUID fd = sceIoOpen(name, flags & SQLITE_OPEN_READWRITE ? SCE_O_RDWR : SCE_O_RDONLY, 0666);
	if (fd < 0) return SQLITE_CANTOPEN;
	((File *)f)->fd = fd;
	f->pMethods = &METHODS;
	if (out) *out = flags;
	return SQLITE_OK;
}
static int v_delete(sqlite3_vfs *v, const char *name, int sync) { (void)v; (void)sync; sceIoRemove(name); return SQLITE_OK; }
static int v_access(sqlite3_vfs *v, const char *name, int flags, int *out) { SceIoStat s; (void)v; (void)flags; *out = sceIoGetstat(name, &s) >= 0; return SQLITE_OK; }
static int v_path(sqlite3_vfs *v, const char *name, int n, char *out) { (void)v; if ((int)sceClibStrnlen(name, 256) >= n) return SQLITE_CANTOPEN; sceClibSnprintf(out, n, "%s", name); return SQLITE_OK; }
static int v_random(sqlite3_vfs *v, int n, char *out) {
	(void)v;
	uint32_t x = (uint32_t)sceKernelGetProcessTimeWide() | 1;
	for (int i = 0; i < n; i++) { x ^= x << 13; x ^= x >> 17; x ^= x << 5; out[i] = (char)x; }
	return n;
}
static int v_sleep(sqlite3_vfs *v, int us) { (void)v; sceKernelDelayThread(us); return us; }
static int v_time(sqlite3_vfs *v, double *out) { (void)v; *out = 2461000.5; return SQLITE_OK; } // not used for anything
static int v_error(sqlite3_vfs *v, int n, char *out) { (void)v; if (n > 0) out[0] = 0; return 0; }

static SceUID heap = -1;
static sqlite3_vfs way = {.iVersion = 1, .szOsFile = sizeof(File), .mxPathname = 256, .zName = WAY, .xOpen = v_open, .xDelete = v_delete, .xAccess = v_access, .xFullPathname = v_path,
	.xRandomness = v_random, .xSleep = v_sleep, .xCurrentTime = v_time, .xGetLastError = v_error};
#ifdef __vita__
int sqlite3_os_init(void) { return sqlite3_vfs_register(&way, 1); } // built for no system: this way is the only one, and it is wanted while SQLite starts
int sqlite3_os_end(void) { return SQLITE_OK; }
#endif
int sql_ready(void) {
	void *base = 0;
	int size = 1536 * 1024;
	for (; size >= 512 * 1024; size -= 256 * 1024) if ((heap = sceKernelAllocMemBlock("rtlivearea_sql", SCE_KERNEL_MEMBLOCK_TYPE_USER_RW, size, NULL)) >= 0) break;
	if (heap < 0) return heap;
	int r = sceKernelGetMemBlockBase(heap, &base);
	if (r < 0) return r;
#ifdef __vita__
	if ((r = sqlite3_config(SQLITE_CONFIG_HEAP, base, size, 64))) return r;
#endif
	if ((r = sqlite3_initialize())) return r;
	return sqlite3_vfs_find(WAY) ? 0 : sqlite3_vfs_register(&way, 1);
}
void sql_end(void) {
	sqlite3_shutdown();
	if (heap >= 0) sceKernelFreeMemBlock(heap);
	heap = -1;
}
int sql_open(const char *path, sqlite3 **db) {
	int r = sqlite3_open_v2(path, db, SQLITE_OPEN_READWRITE, WAY);
	if (r == SQLITE_OK) r = sqlite3_exec(*db, "PRAGMA journal_mode=MEMORY; PRAGMA temp_store=MEMORY; PRAGMA cache_size=64;", 0, 0, 0);
	return r;
}
