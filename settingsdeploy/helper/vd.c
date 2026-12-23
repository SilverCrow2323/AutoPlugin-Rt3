// Passes a few commands to the kernel module of VitaDeploy (vdkernel, by SKGleba, MIT) and goes away. It is a module of
// its own because its import can only be resolved once vdkernel has been loaded.
#include <psp2/kernel/modulemgr.h>
#include "../src/sd.h"
int vdKUcmd(int cmd, uint32_t arg);
int module_start(SceSize n, const void *arg) {
	const Ask *a = arg;
	if (n != sizeof *a || a->magic != HELPER_MAGIC) return SCE_KERNEL_START_NO_RESIDENT;
	for (int i = 0; i < a->count && i < 8; i++) a->out[i] = vdKUcmd(a->c[i].command, a->c[i].arg);
	a->out[8] = 1;
	return SCE_KERNEL_START_NO_RESIDENT;
}
int _start(SceSize n, const void *arg) __attribute__((weak, alias("module_start")));
int module_stop(SceSize n, const void *arg) { (void)n; (void)arg; return SCE_KERNEL_STOP_SUCCESS; }
