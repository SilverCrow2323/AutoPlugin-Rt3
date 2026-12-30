// Our engine. This first one only finds out what an app started from a file may do. It changes nothing: it opens
// folders to read, loads Sony's modules for the network and for installing apps, writes what happened and closes.
#include <psp2/ctrl.h>
#include <psp2/display.h>
#include <psp2/io/dirent.h>
#include <psp2/io/fcntl.h>
#include <psp2/kernel/clib.h>
#include <psp2/kernel/processmgr.h>
#include <psp2/kernel/sysmem.h>
#include <psp2/kernel/threadmgr.h>
#include <psp2/sysmodule.h>
#include <stdbool.h>
#include "font.h"
#define LOG "ur0:data/settingsdeploy/engine.txt"
void *memset(void *d, int v, size_t n) { return sceClibMemset(d, v, n); }
void *memcpy(void *d, const void *s, size_t n) { return sceClibMemcpy(d, s, n); }
static uint32_t *screen;
static int line;
static void say(const char *what, int value, bool number) {
	char s[80];
	int n = number ? sceClibSnprintf(s, sizeof s, "%s %08X\n", what, (unsigned)value) : sceClibSnprintf(s, sizeof s, "%s\n", what);
	SceUID f = sceIoOpen(LOG, SCE_O_WRONLY | SCE_O_CREAT | SCE_O_APPEND, 0666);
	if (f >= 0) { sceIoWrite(f, s, n); sceIoClose(f); }
	if (!screen || line > 24) return;
	for (int i = 0; i < n - 1 && i < 56; i++) for (int y = 0; y < 16; y++) for (int x = 0; x < 16; x++)
		if (msx[(unsigned char)s[i] * 8 + y / 2] & 0x80 >> x / 2) screen[(32 + line * 20 + y) * 960 + 32 + i * 16 + x] = number ? 0xFFFFFF00 : 0xFFFFFFFF;
	line++;
}
static void look(const char *folder) {
	SceUID d = sceIoDopen(folder);
	say(folder, d, true);
	if (d >= 0) sceIoDclose(d);
}
int module_start(SceSize n, const void *arg) {
	(void)n; (void)arg;
	void *base = 0;
	SceUID m = sceKernelAllocMemBlock("screen", SCE_KERNEL_MEMBLOCK_TYPE_USER_CDRAM_RW, 0x200000, 0);
	if (m >= 0 && sceKernelGetMemBlockBase(m, &base) >= 0) {
		screen = base;
		for (int i = 0; i < 960 * 544; i++) screen[i] = 0xFF1A0D0D;
		SceDisplayFrameBuf b = {sizeof b, base, 960, SCE_DISPLAY_PIXELFORMAT_A8B8G8R8, 960, 544};
		sceDisplaySetFrameBuf(&b, SCE_DISPLAY_SETBUF_NEXTFRAME);
	}
	say("SPDW Factory - Settings Deploy, engine test 3", 0, false);
	say("Based on VitaDeploy by SKGleba. Thank you.", 0, false);
	say("Nothing is changed. Circle closes it.", 0, false);
	say("screen", m, true);
	look("ux0:app"); look("ur0:tai"); look("ud0:"); look("vs0:app"); look("app0:");
	say("network module", sceSysmoduleLoadModule(SCE_SYSMODULE_NET), true);
	say("http module", sceSysmoduleLoadModule(SCE_SYSMODULE_HTTP), true);
	say("installer module", sceSysmoduleLoadModuleInternal(SCE_SYSMODULE_INTERNAL_PROMOTER_UTIL), true);
	SceUID f = sceIoOpen("ud0:sdpl_test.tmp", SCE_O_WRONLY | SCE_O_CREAT, 0666);
	say("write on ud0:", f, true);
	if (f >= 0) { sceIoClose(f); sceIoRemove("ud0:sdpl_test.tmp"); }
	say("done", 0, false);
	for (int i = 0; i < 60 * 60; i++) { // a minute at most
		SceCtrlData pad;
		sceClibMemset(&pad, 0, sizeof pad);
		sceCtrlPeekBufferPositive(0, &pad, 1);
		if (i > 30 && pad.buttons & SCE_CTRL_CIRCLE) break;
		sceDisplayWaitVblankStart();
	}
	say("closed", 0, false);
	sceKernelExitProcess(0);
	return 0;
}
int _start(SceSize n, const void *arg) __attribute__((weak, alias("module_start")));
int module_stop(SceSize n, const void *arg) { (void)n; (void)arg; return 0; }
