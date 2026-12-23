// Formats a memory with the function that Sony's Settings app has inside. From VitaDeploy's FatFormatProxy.h, by
// SKGleba (MIT), only for the firmwares of its first two cases: 3.60 and 3.65.
#include <psp2/kernel/modulemgr.h>
#include <taihen.h>
#include "sd.h"

static bool address(int uid, uint32_t offset, uint32_t *out) {
	SceKernelModuleInfo info;
	info.size = sizeof info;
	if (sceKernelGetModuleInfo(uid, &info) < 0 || offset > info.segments[0].memsz) return false;
	*out = (uint32_t)(uintptr_t)info.segments[0].vaddr + offset;
	return true;
}
static tai_hook_ref_t args_ref;
static int whole_device(void *old, uint32_t *args, int mode) { // the partition begins at the start of the device, not at the first block
	int r = TAI_CONTINUE(int, args_ref, old, args, mode);
	args[7] = 0;
	return r;
}
int format_device(const char *dev, int fs, bool whole) {
	static const uint32_t AT[2][2] = {{0x15b20c, 0x15e752}, {0x15b208, 0x15e74e}};
	tai_module_info_t settings;
	settings.size = sizeof settings;
	if (taiGetModuleInfo("SceSettings", &settings) < 0) return -1;
	for (int i = 0; i < 2; i++) {
		uint32_t at;
		if (!address(settings.modid, AT[i][0] + 1, &at)) return -1;
		if (*(uint16_t *)(uintptr_t)at != 0xF0E9) continue; // VitaDeploy's own check that the function is there
		SceUID hook = -1;
		if (whole && (hook = taiHookFunctionOffset(&args_ref, settings.modid, 0, AT[i][1], 1, whole_device)) < 0) return hook;
		int r = ((int (*)(const char *, int, uint32_t, uint32_t, void *, void *))(uintptr_t)at)(dev, fs, 0x8000, 0x8000, 0, 0);
		if (hook >= 0) taiHookRelease(hook, args_ref);
		return r;
	}
	return -1;
}
