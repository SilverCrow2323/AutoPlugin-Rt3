// The Vita's calls that main.c and sql.c use, on a PC: files under $VITA, one folder for each memory
#pragma once
#include <stdint.h>
#include <stdarg.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <fcntl.h>
#include <unistd.h>
#undef st_mtime
typedef int SceUID; typedef unsigned SceSize; typedef long long SceOff; typedef void *SceClibMspace;
typedef struct { int st_mode; SceOff st_size; long st_mtime; } SceIoStat;
typedef struct { void *(*xMalloc)(int); void *(*xRealloc)(void *, int); void (*xFree)(void *); } SceSqliteMallocMethods;
typedef struct { size_t size; int modid; } tai_module_info_t; typedef uintptr_t tai_hook_ref_t; typedef int SceKernelMemBlockType;
enum { SCE_O_RDONLY = O_RDONLY, SCE_O_WRONLY = O_WRONLY, SCE_O_RDWR = O_RDWR, SCE_O_CREAT = O_CREAT, SCE_O_TRUNC = O_TRUNC, SCE_O_APPEND = O_APPEND, SCE_SEEK_END = 2, SCE_CST_SIZE = 4, SCE_KERNEL_MEMBLOCK_TYPE_USER_RW = 1, SCE_SYSMODULE_SQLITE = 0x1F,
	SCE_KERNEL_START_SUCCESS = 0, SCE_KERNEL_START_NO_RESIDENT = 1, SCE_KERNEL_START_FAILED = 2, SCE_KERNEL_STOP_SUCCESS = 0 };
const char *pc_path(const char *p); extern int pc_shell, pc_fail_rename; int pc_import(void **ref, const char *m, uint32_t lib, uint32_t nid, void *f); extern char pc_said[400];
static inline SceUID sceIoOpen(const char *p, int f, int m) { return open(pc_path(p), f, m); }
#define sceIoClose close
#define sceIoRead(f, b, n) ((int)read(f, b, n))
#define sceIoWrite(f, b, n) ((int)write(f, b, n))
#define sceIoPread(f, b, n, o) ((int)pread(f, b, n, o))
#define sceIoPwrite(f, b, n, o) ((int)pwrite(f, b, n, o))
#define sceIoLseek lseek
#define sceIoSyncByFd(f, x) fsync(f)
#define sceIoSync(d, x) 0
static inline int sceIoChstatByFd(int f, SceIoStat *s, int what) { (void)what; return ftruncate(f, s->st_size); }
static inline int sceIoGetstat(const char *p, SceIoStat *s) { struct stat t; if (stat(pc_path(p), &t)) return -1; s->st_size = t.st_size; s->st_mtime = t.st_mtim.tv_nsec + t.st_mtim.tv_sec; return 0; }
static inline int sceIoRemove(const char *p) { return unlink(pc_path(p)); }
static inline int sceIoMkdir(const char *p, int m) { return mkdir(pc_path(p), m); }
int sceIoRename(const char *a, const char *b); // as on the Vita: not over a file that is there
#define sceClibMemset memset
#define sceClibMemcpy memcpy
#define sceClibMemcmp memcmp
#define sceClibStrcmp strcmp
#define sceClibStrstr strstr
#define sceClibStrnlen strnlen
#define sceClibSnprintf snprintf
#define sceClibVsnprintf vsnprintf
#define sceClibMspaceCreate(b, n) (b)
#define sceClibMspaceMalloc(h, n) malloc(n)
#define sceClibMspaceRealloc(h, p, n) realloc(p, n)
#define sceClibMspaceFree(h, p) free(p)
static inline int sceKernelAllocMemBlock(const char *n, int t, int size, void *o) { (void)n; (void)t; (void)o; return size; }
static inline int sceKernelGetMemBlockBase(int id, void **b) { *b = malloc(id); return 0; }
static inline int sceKernelFreeMemBlock(int id) { (void)id; return 0; }
static inline int sceSysmoduleIsLoaded(int m) { (void)m; return 1; }
static inline int sceSysmoduleLoadModule(int m) { (void)m; return 0; }
static inline int sceSqliteConfigMallocMethods(SceSqliteMallocMethods *m) { (void)m; return 0; }
static inline uint64_t sceKernelGetProcessTimeWide(void) { return 12345; }
int sceKernelDelayThread(int us);
int sceKernelCreateThread(const char *n, int (*f)(SceSize, void *), int prio, int stack, int a, int c, const void *o);
int sceKernelStartThread(int t, int n, void *a);
static inline int sceKernelWaitThreadEnd(int t, int *s, unsigned *u) { (void)t; (void)s; (void)u; return 0; }
static inline int sceKernelDeleteThread(int t) { (void)t; return 0; }
static inline int sceKernelExitThread(int r) { return r; }
int scePowerRequestColdReset(void);
static inline int sceRegMgrGetKeyInt(const char *c, const char *n, int *v) { (void)c; (void)n; *v = 5; return 0; }
int sceAppMgrLaunchAppByName2ForShell(const char *id, const char *p, void *o);
static inline int sceAppMgrLaunchAppByUri(int f, const char *u) { (void)f; (void)u; return -1; }
typedef struct { int size, size_user, size_cdram, size_phycont; } SceKernelFreeMemorySizeInfo;
static inline int sceKernelGetFreeMemorySize(SceKernelFreeMemorySizeInfo *i) { i->size_user = 1 << 20; return 0; }
int sceKernelLoadStartModule(const char *path, SceSize n, const void *arg, int f, void *o, int *status);
static inline int taiGetModuleInfo(const char *n, tai_module_info_t *i) { (void)i; return strcmp(n, pc_shell ? "SceShell" : "SceSettings") ? -1 : 0; }
#define taiHookFunctionImport(ref, m, lib, nid, f) pc_import((void **)(ref), m, lib, nid, (void *)(f))
#define taiHookRelease(h, r) 0
#define TAI_CONTINUE(type, ref, ...) ((type (*)())(ref))(__VA_ARGS__)
