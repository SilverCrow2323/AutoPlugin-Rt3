/* The engine as a module that ONElua loads (os.requireu). It stays, with one thread that waits for a question. GPL-3.0 */
#include <psp2/appmgr.h>
#include <psp2/io/devctl.h>
#include <psp2/io/dirent.h>
#include <psp2/io/fcntl.h>
#include <psp2/io/stat.h>
#include <psp2/kernel/clib.h>
#include <psp2/kernel/modulemgr.h>
#include <psp2/kernel/processmgr.h>
#include <psp2/kernel/sysmem.h>
#include <psp2/kernel/threadmgr.h>
#include <psp2/promoterutil.h>
#include <psp2/sysmodule.h>
#include <psp2/vshbridge.h>
#include <taihen.h>
#include "engine.h"
#include "io.h"
#include "plat.h"

/* ---- memory of its own: the one of ONElua is not touched */
static SceClibMspace space;
void *malloc(size_t n) { return space ? sceClibMspaceMalloc(space, n ? n : 1) : 0; }
void *calloc(size_t a, size_t b) { if (a && b > (size_t)-1 / a) return 0; size_t n = a * b; void *p = malloc(n); if (p) memset(p, 0, n); return p; }
void *realloc(void *p, size_t n) { return p ? sceClibMspaceRealloc(space, p, n) : malloc(n); }
void free(void *p) { if (p) sceClibMspaceFree(space, p); }
static int memory(void) {
  static const struct { unsigned type, size; } T[] = {{SCE_KERNEL_MEMBLOCK_TYPE_USER_RW, 12 << 20}, {SCE_KERNEL_MEMBLOCK_TYPE_USER_MAIN_PHYCONT_NC_RW, 12 << 20}, {SCE_KERNEL_MEMBLOCK_TYPE_USER_RW, 8 << 20}, {SCE_KERNEL_MEMBLOCK_TYPE_USER_CDRAM_RW, 12 << 20}};
  for (unsigned i = 0; i < sizeof T / sizeof *T; i++) {
    void *p; SceUID b = sceKernelAllocMemBlock("umao", T[i].type, T[i].size, 0);
    if (b < 0) continue;
    if (sceKernelGetMemBlockBase(b, &p) >= 0 && (space = sceClibMspaceCreate(p, T[i].size))) return 1;
    sceKernelFreeMemBlock(b); /* do not exhaust the remaining memory while trying the next pool */
  }
  return 0;
}

int io_stat(const char *p, int64_t *size) { SceIoStat s; memset(&s, 0, sizeof s); if (sceIoGetstat(p, &s) < 0) return 0; if (size) *size = s.st_size; return SCE_S_ISDIR(s.st_mode) ? 2 : 1; }
int io_open(const char *p, int m) { return sceIoOpen(p, m == IO_READ ? SCE_O_RDONLY : m == IO_NEW ? SCE_O_WRONLY | SCE_O_CREAT | SCE_O_TRUNC : SCE_O_WRONLY, 0666); }
int io_read(int h, void *p, int n) { return sceIoRead(h, p, n); }
int io_write(int h, const void *p, int n) { return sceIoWrite(h, p, n); }
int io_seek(int h, int64_t at) { return sceIoLseek(h, at, SCE_SEEK_SET) == at ? 0 : -1; }
void io_close(int h) { sceIoSyncByFd(h, 0); sceIoClose(h); }
int io_opendir(const char *p) { return sceIoDopen(p); }
int io_readdir(int h, Ent *e) { static SceIoDirent d; memset(&d, 0, sizeof d); if (sceIoDread(h, &d) <= 0) return 0; int i = 0; for (; d.d_name[i] && i < 255; i++) e->name[i] = d.d_name[i]; e->name[i] = 0; e->dir = SCE_S_ISDIR(d.d_stat.st_mode); e->size = d.d_stat.st_size; return 1; }
void io_closedir(int h) { sceIoDclose(h); }
int io_mkdir(const char *p) { return sceIoMkdir(p, 0777); }
int io_move(const char *a, const char *b) { return io_stat(b, 0) ? -1 : sceIoRename(a, b); }
int64_t io_free(const char *dev) { SceIoDevInfo i; memset(&i, 0, sizeof i); return sceIoDevctl(dev, 0x3001, 0, 0, &i, sizeof i) < 0 ? 0 : i.free_size; }

unsigned plat_now(void) { return sceKernelGetProcessTimeWide() / 1000; }
unsigned plat_up(void) { return sceKernelGetSystemTimeWide() / 1000000; }
int plat_mount_code;
int plat_mount(const char *app, char mp[32]) {
  char rif[200]; memset(mp, 0, 32); if ((plat_mount_code = sceAppMgrGameDataMount(app, 0, 0, mp)) >= 0) return 0;
  sceClibSnprintf(rif, sizeof rif, "%s/sce_sys/package/work.bin", app); memset(mp, 0, 32); int r = sceAppMgrGameDataMount(app, 0, rif, mp); if (r >= 0) plat_mount_code = 1; return r >= 0 ? 0 : -1;
}
void plat_umount(const char *mp) { sceAppMgrUmount(mp); }
static int paf(int on) {
  static uint32_t a[] = {0x180000, -1, -1, 1, -1, -1}; int res = -1; SceSysmoduleOpt o; memset(&o, 0, sizeof o); if (!on) return sceSysmoduleUnloadModuleInternalWithArg(SCE_SYSMODULE_INTERNAL_PAF, 0, 0, &o);
  o.flags = sizeof o; o.result = &res; o.unused[0] = o.unused[1] = -1; return sceSysmoduleLoadModuleInternalWithArg(SCE_SYSMODULE_INTERNAL_PAF, sizeof a, a, &o);
}
int plat_promote(const char *folder) {
  int r = paf(1); if (r < 0) return r;
  if ((r = sceSysmoduleLoadModuleInternal(SCE_SYSMODULE_INTERNAL_PROMOTER_UTIL)) >= 0) { if ((r = scePromoterUtilityInit()) >= 0) { r = scePromoterUtilityPromotePkgWithRif(folder, 1); scePromoterUtilityExit(); } sceSysmoduleUnloadModuleInternal(SCE_SYSMODULE_INTERNAL_PROMOTER_UTIL); }
  paf(0); return r;
}
int plat_launch(const char *id) { (void)id; return 0; }
int plat_bridge(void) { int u[2] = {0}; return _vshKernelSearchModuleByName("umabridge7", u) >= 0; }
int plat_bridge_old(void) { static const char *const n[] = {"umabridge", "umabridge2", "umabridge3", "umabridge4", "umabridge5", "umabridge6"}; int u[2] = {0}; for (int i = 0; i < 6; i++) if (_vshKernelSearchModuleByName(n[i], u) >= 0) return 1; return 0; }
int plat_bridge_load(const char *path) { tai_module_args_t a; memset(&a, 0, sizeof a); a.size = sizeof a; a.pid = KERNEL_PID; int r = taiLoadStartKernelModuleForUser(path, &a); sceKernelDelayThread(600000); return r; }
int plat_battery(void) { return 100; } /* config.txt is written by AutoPlugin */
void plat_busy(int on) { (void)on; sceKernelPowerTick(SCE_KERNEL_POWER_TICK_DISABLE_AUTO_SUSPEND); }

static int run(SceSize n, void *p) { (void)n; (void)p; if (!memory()) return 0; engine_hello(); for (;;) if (!engine_turn()) sceKernelDelayThread(40000); return 0; }
void _start() __attribute__((weak, alias("module_start")));
int module_start(SceSize n, const void *p) {
  (void)n; (void)p; SceUID t = sceKernelCreateThread("umao", run, 0x10000100, 0x40000, 0, 0, 0);
  return t >= 0 && sceKernelStartThread(t, 0, 0) >= 0 ? SCE_KERNEL_START_SUCCESS : SCE_KERNEL_START_FAILED;
}
int module_stop(SceSize n, const void *p) { (void)n; (void)p; return SCE_KERNEL_STOP_SUCCESS; }
