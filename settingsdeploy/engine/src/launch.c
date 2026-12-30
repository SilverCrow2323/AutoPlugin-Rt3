// Starts engine.self from ur0:data/settingsdeploy as an app, with no bubble and nothing installed: SceAppMgr is
// asked to start a file by its path, as modoru (TheFloW, MIT) does with Sony's updater. It only lets a development
// console do so: the answer to that one question is changed while the file starts, and put back after it.
#include <psp2kern/kernel/modulemgr.h>
#include <psp2kern/kernel/threadmgr.h>
#include <psp2kern/io/fcntl.h>
#include <taihen.h>
#define DIR "ur0:data/settingsdeploy/"
int ksceAppMgrLaunchAppByPath(const char *path, const char *arg, int size, int dynamic, void *option, void *id);
void *memset(void *d, int v, size_t n) { unsigned char *p = d; while (n--) *p++ = (unsigned char)v; return d; }

static tai_hook_ref_t development_ref;
static int development(void) { TAI_CONTINUE(int, development_ref); return 1; }
static void note(const char *what, unsigned value) {
	char s[64];
	int n = 0;
	while (what[n]) { s[n] = what[n]; n++; }
	for (int i = 28; i >= 0; i -= 4) s[n++] = "0123456789ABCDEF"[value >> i & 15];
	s[n++] = '\n';
	SceUID f = ksceIoOpen(DIR "engine.txt", SCE_O_WRONLY | SCE_O_CREAT | SCE_O_APPEND, 0666);
	if (f >= 0) { ksceIoWrite(f, s, n); ksceIoClose(f); }
}
static int launch(SceSize n, void *arg) {
	(void)n; (void)arg;
	int option[13];
	memset(option, 0, sizeof option);
	option[0] = sizeof option;
	SceUID hook = taiHookFunctionImportForKernel(KERNEL_PID, &development_ref, "SceAppMgr", TAI_ANY_LIBRARY, 0xBBA13D9C, development);
	if (hook < 0) hook = taiHookFunctionImportForKernel(KERNEL_PID, &development_ref, "SceAppMgr", TAI_ANY_LIBRARY, 0xE87D1777, development);
	note("hook ", (unsigned)hook);
	if (hook >= 0) {
		note("launch ", (unsigned)ksceAppMgrLaunchAppByPath(DIR "engine.self", 0, 0, 0, option, 0));
		ksceKernelDelayThread(3 * 1000 * 1000);
		taiHookReleaseForKernel(hook, development_ref);
	}
	return ksceKernelExitDeleteThread(0);
}
int module_start(SceSize n, const void *arg) {
	(void)n; (void)arg;
	ksceIoRemove(DIR "engine.txt");
	SceUID t = ksceKernelCreateThread("sdpl_launch", launch, 0x40, 0x2000, 0, 0, 0);
	if (t < 0) return SCE_KERNEL_START_FAILED;
	ksceKernelStartThread(t, 0, 0);
	return SCE_KERNEL_START_SUCCESS;
}
int _start(SceSize n, const void *arg) __attribute__((weak, alias("module_start")));
int module_stop(SceSize n, const void *arg) { (void)n; (void)arg; return SCE_KERNEL_STOP_FAIL; } // its hook may still be there
