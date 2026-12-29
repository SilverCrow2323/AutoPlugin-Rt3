// Explorer, the part in the kernel: files as the kernel sees them, for Settings and nobody else. Loaded when the
// explorer is opened, never at boot: it cannot stop the console from starting..
#include <psp2kern/kernel/cpu.h>
#include <psp2kern/kernel/modulemgr.h>
#include <psp2kern/kernel/sysmem.h>
#include <psp2kern/kernel/threadmgr.h>
#include <psp2kern/kernel/iofilemgr.h>
#include <psp2kern/kernel/suspend.h>
#include <psp2kern/io/fcntl.h>
#include <psp2kern/io/stat.h>
#include <psp2kern/io/dirent.h>
#include <psp2kern/io/devctl.h>
#include <taihen.h>
#include "rx.h"

#define OPEN_MAX 40
#define PIPE_SIZE (128 * 1024)
#define NO 0x80010001   // EPERM
#define BAD 0x80010016  // EINVAL
static SceUID mutex = -1, block = -1, open_[OPEN_MAX];
static char kind[OPEN_MAX];             // 0 free, 'd' folder, 'r' read, 'w' written
static char *pipe_;
static char path[PATH_MAX_], to[PATH_MAX_];
static SceIoDirent entry;
static Item item;

void *memset(void *d, int c, size_t n) { for (char *p = d; n--;) *p++ = (char)c; return d; }
void *memcpy(void *d, const void *s, size_t n) { char *p = d; const char *q = s; while (n--) *p++ = *q++; return d; }

static bool starts(const char *s, const char *with) { while (*with) if (*s++ != *with++) return false; return true; }
// Sony's own partitions are only ever read. The pages say so too: this is the lock behind the sign
static bool writable(const char *p) {
	static const char *const OK[] = {"ux0:", "ur0:", "uma0:", "imc0:", "xmc0:", "grw0:", "ud0:"};
	for (unsigned i = 0; i < sizeof OK / sizeof *OK; i++) if (starts(p, OK[i])) return true;
	return false;
}
static int keep(SceUID id, char what) {
	if (id < 0) return id;
	for (int i = 0; i < OPEN_MAX; i++) if (!kind[i]) { kind[i] = what; open_[i] = id; return i; }
	if (what == 'd') ksceIoDclose(id); else ksceIoClose(id);
	return 0x80010018; // EMFILE
}
static bool is(int i, char what) { return i >= 0 && i < OPEN_MAX && kind[i] == what; }
static int shut(int i) {
	int r = BAD, done = 0;
	if (i < 0 || i >= OPEN_MAX || !kind[i]) return r;
	if (kind[i] == 'w') { r = ksceIoSyncByFd(open_[i], &done); int c = ksceIoClose(open_[i]); if (r >= 0) r = c; }
	else r = kind[i] == 'd' ? ksceIoDclose(open_[i]) : ksceIoClose(open_[i]);
	kind[i] = 0;
	return r;
}
static void describe(const SceIoStat *s) {
	item.size = (uint64_t)s->st_size;
	item.dir = SCE_S_ISDIR(s->st_mode);
	item.when = (When){s->st_mtime.year, s->st_mtime.month, s->st_mtime.day, s->st_mtime.hour, s->st_mtime.minute, s->st_mtime.second};
}
static int give(void *user, const void *what, int size) { int r = ksceKernelCopyToUser(user, what, size); return r < 0 ? r : 0; }

static int act(int what, const Call *c) {
	int r;
	switch (what) {
	case K_LIST: return keep(ksceIoDopen(path), 'd');
	case K_NEXT: // 1 for one more, 0 at the end
		if (!is(c->a, 'd')) return BAD;
		for (;;) {
			memset(&entry, 0, sizeof entry);
			if ((r = ksceIoDread(open_[c->a], &entry)) <= 0) return r;
			const char *n = entry.d_name;
			if (n[0] == '.' && (!n[1] || (n[1] == '.' && !n[2]))) continue;
			memset(&item, 0, sizeof item);
			for (int i = 0; i < NAME_MAX_ - 1 && n[i]; i++) item.name[i] = n[i];
			describe(&entry.d_stat);
			return (r = give(c->out, &item, sizeof item)) < 0 ? r : 1;
		}
	case K_UNLIST: return is(c->a, 'd') ? shut(c->a) : (int)BAD;
	case K_STAT: {
		static SceIoStat s;
		memset(&s, 0, sizeof s);
		if ((r = ksceIoGetstat(path, &s)) < 0) { // the root of a memory has none
			SceUID d = ksceIoDopen(path);
			if (d < 0) return r;
			ksceIoDclose(d);
			s.st_mode = SCE_S_IFDIR;
		}
		memset(&item, 0, sizeof item);
		describe(&s);
		return give(c->out, &item, sizeof item);
	}
	case K_OPEN: return keep(ksceIoOpen(path, SCE_O_RDONLY, 0), 'r');
	case K_CREATE: return keep(ksceIoOpen(path, SCE_O_WRONLY | SCE_O_CREAT | SCE_O_EXCL, 0666), 'w'); // never over another
	case K_READ:
		if (!is(c->a, 'r') || c->b < 0) return BAD;
		r = ksceIoRead(open_[c->a], pipe_, c->b < PIPE_SIZE ? c->b : PIPE_SIZE);
		if (r > 0) { int g = give(c->out, pipe_, r); if (g < 0) return g; }
		return r;
	case K_PIPE: { // from one to the other, without passing through Settings
		if (!is(c->a, 'r') || !is(c->b, 'w')) return BAD;
		if ((r = ksceIoRead(open_[c->a], pipe_, PIPE_SIZE)) <= 0) return r;
		int w = ksceIoWrite(open_[c->b], pipe_, r);
		ksceKernelPowerTick(SCE_KERNEL_POWER_TICK_DEFAULT);
		return w == r ? r : w < 0 ? w : (int)0x8001001C; // ENOSPC
	}
	case K_CLOSE: return shut(c->a);
	case K_MKDIR: return ksceIoMkdir(path, 0777);
	case K_RMDIR: return ksceIoRmdir(path);
	case K_REMOVE: return ksceIoRemove(path);
	case K_RENAME: return ksceIoRename(path, to);
	case K_SPACE: {
		static SceIoDevInfo d;
		memset(&d, 0, sizeof d);
		if ((r = ksceIoDevctl(path, 0x3001, NULL, 0, &d, sizeof d)) < 0) return r;
		Space s = {(uint64_t)d.max_size, (uint64_t)d.free_size};
		return give(c->out, &s, sizeof s);
	}
	}
	return BAD;
}
static bool settings_calls(void) {
	tai_module_info_t m;
	m.size = sizeof m;
	return taiGetModuleInfoForKernel(ksceKernelGetProcessId(), "SceSettings", &m) >= 0;
}
int rxCall(int what, const Call *user) {
	uint32_t state;
	Call c;
	int r;
	ENTER_SYSCALL(state);
	if (!settings_calls()) r = NO;
	else if (what == K_VERSION) r = K_READY;
	else if ((r = ksceKernelCopyFromUser(&c, user, sizeof c)) >= 0 && (r = ksceKernelLockMutex(mutex, 1, NULL)) >= 0) {
		memset(path, 0, sizeof path);
		memset(to, 0, sizeof to);
		int n = c.path ? ksceKernelStrncpyFromUser(path, c.path, sizeof path) : 0, m = c.to ? ksceKernelStrncpyFromUser(to, c.to, sizeof to) : 0;
		bool writes = what == K_CREATE || what == K_MKDIR || what == K_RMDIR || what == K_REMOVE || what == K_RENAME;
		if (n < 0 || m < 0) r = n < 0 ? n : m;
		else if (path[PATH_MAX_ - 2] || to[PATH_MAX_ - 2]) r = 0x8001005B; // ENAMETOOLONG
		else if (writes && (!writable(path) || (what == K_RENAME && !writable(to)))) r = 0x8001001E; // EROFS
		else r = act(what, &c);
		ksceKernelUnlockMutex(mutex, 1);
	}
	EXIT_SYSCALL(state);
	return r;
}
int module_start(SceSize n, const void *a) {
	(void)n; (void)a;
	void *p = NULL;
	mutex = ksceKernelCreateMutex("rtexplorer", 0, 0, NULL);
	block = ksceKernelAllocMemBlock("rtexplorer", SCE_KERNEL_MEMBLOCK_TYPE_KERNEL_RW, PIPE_SIZE, NULL);
	if (mutex < 0 || block < 0 || ksceKernelGetMemBlockBase(block, &p) < 0) {
		if (block >= 0) ksceKernelFreeMemBlock(block);
		if (mutex >= 0) ksceKernelDeleteMutex(mutex);
		return SCE_KERNEL_START_FAILED;
	}
	pipe_ = p;
	return SCE_KERNEL_START_SUCCESS;
}
int _start(SceSize n, const void *a) __attribute__((weak, alias("module_start")));
int module_stop(SceSize n, const void *a) {
	(void)n; (void)a;
	for (int i = 0; i < OPEN_MAX; i++) if (kind[i]) shut(i);
	ksceKernelFreeMemBlock(block);
	ksceKernelDeleteMutex(mutex);
	return SCE_KERNEL_STOP_SUCCESS;
}
