// A console that starts, runs and opens its Settings, for tests/test_whole.py
#include "vita_pc.h"
#undef sceClibMemset
int pc_shell, pc_fail_rename; char pc_said[400]; static char paths[8][300]; static int at;
int resets, ticks_left; char opened[32]; static int (*body)(SceSize, void *); int (*pc_other)(int); static struct { uint32_t nid; void *f; } hooks[16]; static int hook_count;
const char *pc_path(const char *p) { const char *root = getenv("VITA"); char *o = paths[at++ % 8]; int n = snprintf(o, 300, "%s/", root); for (; *p && n < 299; p++) if (*p != ':') o[n++] = *p; else o[n++] = '/'; o[n] = 0; return o; }
int sceIoRename(const char *a, const char *b) { if (pc_fail_rename && !--pc_fail_rename) return -2; if (!access(pc_path(b), F_OK)) return (int)0x80010011; return rename(pc_path(a), pc_path(b)); }
int pc_import(void **ref, const char *m, uint32_t lib, uint32_t nid, void *f) { extern int pc_nothing(void); (void)m; (void)lib; *ref = (void *)pc_nothing; hooks[hook_count].nid = nid; hooks[hook_count++].f = f; return hook_count; }
int pc_nothing(void) { return 0; }
void *pc_hook(uint32_t nid) { for (int i = 0; i < hook_count; i++) if (hooks[i].nid == nid) return hooks[i].f; return 0; }
static int order_now, (*order_body)(SceSize, void *); int order_start(SceSize, const void *);
int sceKernelLoadStartModule(const char *path, SceSize n, const void *arg, int f, void *o, int *status) { (void)f; (void)o; (void)status; if (getenv("NO_ORDER") || !strstr(path, "order.suprx")) return (int)0x80010002; order_now = 1; order_start(n, arg); order_now = 0; return 0x40010001; }
int sceKernelCreateThread(const char *n, int (*f)(SceSize, void *), int prio, int stack, int a, int c, const void *o) { (void)n; (void)prio; (void)stack; (void)a; (void)c; (void)o; if (order_now) order_body = f; else body = f; return 5; }
int sceKernelStartThread(int t, int n, void *a) { (void)t; if (order_now) { order_body(n, a); return 0; } if (pc_shell) return 0; body(n, a); return 0; } // the shell's is run by pc_run
int sceKernelDelayThread(int us) { (void)us; if (pc_shell) { extern void pc_stop(void); if (ticks_left-- <= 0) pc_stop(); } else if (pc_other) pc_other(0); return 0; }
int scePowerRequestColdReset(void) { resets++; return 0; }
int sceAppMgrLaunchAppByName2ForShell(const char *id, const char *p, void *o) { (void)p; (void)o; snprintf(opened, 32, "%s", id); return 0; }
int module_start(unsigned, const void *); int module_stop(unsigned, const void *);
void pc_start(int shell) { pc_shell = shell; module_start(0, 0); }
#include <setjmp.h>
static jmp_buf out; void pc_stop(void) { longjmp(out, 1); }
void pc_run(int ticks) { ticks_left = ticks; if (!setjmp(out)) body(0, 0); }
