/* Build Boot - the part that runs on the console.
   A kernel plugin. Hold X while the Vita starts and it asks which memory becomes ux0:. It mounts nothing itself: it
   writes the settings of StorageMgr (CelesteBlue), which reads them right after, or of YAMT (SKGleba). MIT licence.
   The menu at boot follows the way of EmergencyMount by teakhanirons (MIT); how to see that something is in the
   game card slot comes from YAMT Lite. */
#include <psp2kern/kernel/modulemgr.h>
#include <psp2kern/kernel/threadmgr.h>
#include <psp2kern/kernel/sysmem.h>
#include <psp2kern/kernel/suspend.h>
#include <psp2kern/kernel/iofilemgr.h>
#include <psp2kern/kernel/aimgr.h>
#include <psp2kern/io/fcntl.h>
#include <psp2kern/io/stat.h>
#include <psp2kern/display.h>
#include <psp2kern/ctrl.h>
#include <psp2kern/power.h>
#include "bb.h"

extern uint32_t *screen;
void *ksceSdifGetSdContextGlobal(int slot);                      // SceSdifForDriver
void *memset(void *d, int c, size_t n) { for (char *p = d; n--;) *p++ = c; return d; }
void *memcpy(void *d, const void *s, size_t n) { char *p = d; const char *q = s; while (n--) *p++ = *q++; return d; }

int io_read(const char *path, char *buf, int max) {
	SceUID fd = ksceIoOpen(path, SCE_O_RDONLY, 0);
	int n = 0, r = 0;
	if (fd < 0) return fd;
	while (n < max && (r = ksceIoRead(fd, buf + n, max - n)) > 0) n += r;
	ksceIoClose(fd);
	return r < 0 ? r : n;
}
int io_write(const char *path, const char *buf, int len) {
	SceUID fd = ksceIoOpen(path, SCE_O_WRONLY | SCE_O_CREAT | SCE_O_TRUNC, 0666);
	int n = 0, r = 0, done = 0;
	if (fd < 0) return fd;
	while (n < len && (r = ksceIoWrite(fd, buf + n, len - n)) > 0) n += r;
	ksceIoSyncByFd(fd, &done);
	ksceIoClose(fd);
	return n == len ? n : -1;
}
int io_remove(const char *path) { return ksceIoRemove(path); }

unsigned plat_buttons(void) {
	static const unsigned map[][2] = {
		{ SCE_CTRL_UP, B_UP }, { SCE_CTRL_DOWN, B_DOWN }, { SCE_CTRL_LEFT, B_LEFT }, { SCE_CTRL_RIGHT, B_RIGHT }, { SCE_CTRL_CROSS, B_X },
		{ SCE_CTRL_CIRCLE, B_O }, { SCE_CTRL_SQUARE, B_SQUARE }, { SCE_CTRL_TRIANGLE, B_TRI }, { SCE_CTRL_LTRIGGER | SCE_CTRL_L1, B_L } };
	SceCtrlData pad;
	unsigned out = 0;
	pad.buttons = 0;
	if (ksceCtrlPeekBufferPositive(0, &pad, 1) < 0) return 0;
	for (unsigned i = 0; i < sizeof map / sizeof *map; i++) if (pad.buttons & map[i][0]) out |= map[i][1];
	return out;
}
void plat_delay(int ms) {
	ksceKernelPowerTick(SCE_KERNEL_POWER_TICK_DEFAULT);
	ksceKernelDelayThread(ms * 1000);
}
void plat_off(int restart) {
	ksceIoSync("ur0:", 0);
	if (restart) kscePowerRequestColdReset(); else kscePowerRequestStandby();
	ksceKernelDelayThread(10 * 1000 * 1000);
}

// ---- what is in the console
static int found[MEM_COUNT];
static int blk_ok(const char *blk) {
	SceUID fd = ksceIoOpen(blk, SCE_O_RDONLY, 0);
	if (fd >= 0) ksceIoClose(fd);
	return fd >= 0;
}
static int look_thread(SceSize n, void *p) {                     // sdstor0: answers only to a thread of its own
	found[MEM_CARD] = blk_ok("sdstor0:xmc-lp-ign-userext");
	found[MEM_INTERNAL] = blk_ok("sdstor0:int-lp-ign-userext");
	return 0;
}
static void look(void) {
	// The driver is not there yet, so the slot itself is asked, on the firmwares YAMT Lite knows
	SceKernelFwInfo fw;
	fw.size = sizeof fw;
	if (ksceKernelGetSystemSwVersion(&fw) >= 0 && fw.version >= 0x03600000 && fw.version < 0x03690000) {
		const char *slot = ksceSdifGetSdContextGlobal(1);
		const uint32_t *regs = slot ? *(const uint32_t *const *)(slot + 0x2430) : NULL;
		if (regs) found[MEM_SD] = regs[0x24 / 4] >> 16 & 1;
	}
	SceUID t = ksceKernelCreateThread("buildboot_look", look_thread, 64, 0x2000, 0, 0, NULL);
	if (t < 0) return;
	if (ksceKernelStartThread(t, 0, NULL) >= 0) ksceKernelWaitThreadEnd(t, NULL, NULL);
	ksceKernelDeleteThread(t);
}
int plat_has(int memory) { return found[memory]; }

// ---- screen
static SceUID fb_block = -1, back_block = -1;
static uint32_t *fb;
static int screen_open(void) {
	void *p = NULL;
	SceDisplayFrameBuf d;
	fb_block = ksceKernelAllocMemBlock("buildboot_fb", 0x40404006, 0x200000, NULL);
	if (fb_block < 0 || ksceKernelGetMemBlockBase(fb_block, &p) < 0) return -1;
	fb = screen = p;
	memset(fb, 0, 960 * 544 * 4);
	back_block = ksceKernelAllocMemBlock("buildboot_back", 0x1020D006, 0x200000, NULL);
	if (back_block >= 0 && ksceKernelGetMemBlockBase(back_block, &p) >= 0) screen = p;
	memset(&d, 0, sizeof d);
	d.size = sizeof d; d.base = fb; d.pitch = 960; d.pixelformat = 0; d.width = 960; d.height = 544;
	ksceDisplaySetFrameBuf(&d, 1);
	return 0;
}
void plat_show(void) {
	if (screen != fb) for (int i = 0; i < 960 * 544; i++) fb[i] = screen[i];
}

// Once the start is well over: the black picture is no longer on the screen, and the settings of StorageMgr, read by
// now, go back to what they were
static int end_thread(SceSize n, void *p) {
	ksceKernelDelayThread(40 * 1000 * 1000);
	if (undo_later) undo();
	if (fb_block >= 0) ksceKernelFreeMemBlock(fb_block);
	return ksceKernelExitDeleteThread(0);
}

void _start() __attribute__((weak, alias("module_start")));
int module_start(SceSize argc, const void *args) {
	int go;
	undo();                                                      // YAMT has read a choice for one start; or the last start was cut short
	if (ksceSblAimgrIsGenuineDolce() || !(plat_buttons() & B_X)) return SCE_KERNEL_START_NO_RESIDENT;
	ksceIoMkdir("ur0:tai/buildboot", 0777);
	look();
	state_read();
	if (screen_open() < 0) return SCE_KERNEL_START_NO_RESIDENT;
	go = menu_run();
	memset(fb, 0, 960 * 544 * 4);
	if (back_block >= 0) ksceKernelFreeMemBlock(back_block);
	if (go != DO_GO) plat_off(go == DO_RESTART);
	SceUID t = ksceKernelCreateThread("buildboot_end", end_thread, 0x10000100, 0x1000, 0, 0, NULL);
	if (t >= 0) ksceKernelStartThread(t, 0, NULL);
	return SCE_KERNEL_START_SUCCESS;
}
int module_stop(SceSize argc, const void *args) { return SCE_KERNEL_STOP_CANCEL; }
