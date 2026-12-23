/* Tai Zeppelin - the part that runs on the console.
   It is a kernel plugin and goes first under *KERNEL. It notes every plugin that taiHEN loads, before and after,
   and can open a menu before the others start. MIT licence.
   The menu at boot follows the way of EmergencyMount by teakhanirons (MIT); the mount points were documented by
   motoharu, xyz, yifanlu, TheFloW and CelesteBlue. */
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
#include <taihen.h>
#include "zep.h"

int module_get_offset(SceUID pid, SceUID modid, int segidx, size_t offset, uintptr_t *addr);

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
int io_write(const char *path, const char *buf, int len, int append) {
	SceUID fd = ksceIoOpen(path, SCE_O_WRONLY | SCE_O_CREAT | (append ? SCE_O_APPEND : SCE_O_TRUNC), 0666);
	int n = 0, r = 0, done = 0;
	if (fd < 0) return fd;
	while (n < len && (r = ksceIoWrite(fd, buf + n, len - n)) > 0) n += r;
	ksceIoSyncByFd(fd, &done);
	ksceIoClose(fd);
	return n == len ? n : -1;
}
int io_rename(const char *from, const char *to) { return ksceIoRename(from, to); }
int io_remove(const char *path) { return ksceIoRemove(path); }

unsigned plat_buttons(void) {
	static const unsigned map[][2] = {
		{ SCE_CTRL_UP, B_UP }, { SCE_CTRL_DOWN, B_DOWN }, { SCE_CTRL_LEFT, B_LEFT }, { SCE_CTRL_RIGHT, B_RIGHT }, { SCE_CTRL_CROSS, B_X },
		{ SCE_CTRL_CIRCLE, B_O }, { SCE_CTRL_SQUARE, B_SQUARE }, { SCE_CTRL_TRIANGLE, B_TRI }, { SCE_CTRL_LTRIGGER | SCE_CTRL_L1, B_L },
		{ SCE_CTRL_RTRIGGER | SCE_CTRL_R1, B_R }, { SCE_CTRL_START, B_START } };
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
	log_note("DONE", " menu");
	ksceIoSync("ur0:", 0);
	if (restart) kscePowerRequestColdReset(); else kscePowerRequestStandby();
	ksceKernelDelayThread(10 * 1000 * 1000);
}
const char *plat_firmware(void) {
	static SceKernelFwInfo fw;
	fw.size = sizeof fw;
	return ksceKernelGetSystemSwVersion(&fw) < 0 ? "" : fw.versionString;
}

// ---- screen
static SceUID fb_block = -1, back_block = -1;
static uint32_t *fb;
static void frame(void *base) {
	SceDisplayFrameBuf d;
	memset(&d, 0, sizeof d);
	d.size = sizeof d; d.base = base; d.pitch = 960; d.pixelformat = 0; d.width = 960; d.height = 544;
	ksceDisplaySetFrameBuf(&d, 1);
}
static int screen_open(void) {
	void *p = NULL;
	fb_block = ksceKernelAllocMemBlock("zeppelin_fb", 0x40404006, 0x200000, NULL);
	if (fb_block < 0 || ksceKernelGetMemBlockBase(fb_block, &p) < 0) return -1;
	fb = screen = p;
	memset(fb, 0, 960 * 544 * 4);
	// the text version does without the second picture: one thing less that can go wrong
	if (!tui) back_block = ksceKernelAllocMemBlock("zeppelin_back", 0x1020D006, 0x200000, NULL);
	if (back_block >= 0 && ksceKernelGetMemBlockBase(back_block, &p) >= 0) screen = p;
	frame(fb);
	return 0;
}
void plat_show(void) {
	if (screen != fb) for (int i = 0; i < 960 * 544; i++) fb[i] = screen[i];
}
// The picture stays (black) until the system shows its own: end_thread frees it then
static void screen_close(void) {
	memset(fb, 0, 960 * 544 * 4);
	if (back_block >= 0) ksceKernelFreeMemBlock(back_block);
	back_block = -1;
}

// ---- ux0: for this start only
typedef struct { const char *dev, *dev2, *blk, *blk2; int id; } Device;
typedef struct { int id; const char *unix_dev; int a, major, minor; const char *fs; int b; Device *dev; int c; Device *dev2; int d[4]; } Mount;
static Mount *(*find_mount)(int id);
static Device ux0_dev = { "ux0:", "exfatux0", NULL, NULL, 0x800 };
static const char *const UX0_BLK[UX0_COUNT][2] = { { NULL, NULL }, { "sdstor0:xmc-lp-ign-userext", NULL }, { "sdstor0:int-lp-ign-userext", NULL },
	{ "sdstor0:gcd-lp-ign-entire", NULL }, { "sdstor0:uma-pp-act-a", "sdstor0:uma-lp-act-entire" } };
static const char *const UX0_NAME[UX0_COUNT] = { "auto", "card", "internal", "sd2vita", "usb" };

static int blk_ok(const char *blk) {
	SceUID fd = blk ? ksceIoOpen(blk, SCE_O_RDONLY, 0) : -1;
	if (fd >= 0) ksceIoClose(fd);
	return fd >= 0;
}
static int remount(void) {
	ksceIoUmount(0x800, 0, 0, 0);
	ksceIoUmount(0x800, 1, 0, 0);
	return ksceIoMount(0x800, NULL, 0, 0, 0, 0);
}
static int mount_thread(SceSize n, void *p) {
	const char *const *want = UX0_BLK[ux0_choice];
	const char *blk = blk_ok(want[0]) ? want[0] : blk_ok(want[1]) ? want[1] : NULL;
	Mount *m = find_mount ? find_mount(0x800) : NULL;
	int r = -1;
	if (blk && m) {
		Device *old = m->dev, *old2 = m->dev2;
		ux0_dev.blk = blk; ux0_dev.blk2 = blk;
		m->dev = m->dev2 = &ux0_dev;
		if ((r = remount()) < 0) { m->dev = old; m->dev2 = old2; remount(); }
	}
	log_note("M ", UX0_NAME[ux0_choice]);
	if (r < 0) log_note("M ", "failed");
	return r;
}
static void on_thread(int (*f)(SceSize, void *)) {      // sdstor0: answers only to a thread of its own
	SceUID t = ksceKernelCreateThread("zeppelin_mount", f, 64, 0x2000, 0, 0, NULL);
	if (t < 0) return;
	if (ksceKernelStartThread(t, 0, NULL) >= 0) ksceKernelWaitThreadEnd(t, NULL, NULL);
	ksceKernelDeleteThread(t);
}
static void mount_prepare(void) {
	tai_module_info_t io;
	uint32_t at = 0;
	io.size = sizeof io;
	if (taiGetModuleInfoForKernel(KERNEL_PID, "SceIofilemgr", &io) < 0) return;
	switch (io.module_nid) {
		case 0x9642948C: at = 0x138C1; break;                                                         // 3.60
		case 0xE923F19C: at = 0x138D5; break;                                                         // 3.61
		case 0x5FC2B87D: case 0xA96ACE9D: case 0x3347A95F: case 0x90DA33DE: at = 0x182F5; break;      // 3.63 - 3.68
		case 0xF16E72C7: case 0x81A49C2B: case 0xF2D59083: case 0x9C16D40A: case 0xF7794A6C: case 0x796DAFAF: at = 0x18735; break;  // 3.69 - 3.74
	}
	if (at) module_get_offset(KERNEL_PID, io.modid, 0, at, (uintptr_t *)&find_mount);
}

// ---- every plugin that taiHEN loads passes here
static SceUID hook = -1, lock = -1;
static tai_hook_ref_t load_ref;
static volatile int finished, count, moved;
static int left;

static void one_less(const char *path, int kernel) {
	if (!kernel || left <= 0 || !is_kernel_line(path)) return;
	if (--left == 0 && ux0_choice) on_thread(mount_thread);
}
static int load_plugin(SceUID pid, const char *path, SceSize args, void *argp, int flags, SceKernelLMOption *opt, int *status) {
	int kernel = pid == KERNEL_PID, id = 0, ret, note = path && !finished;
	moved++;
	if (path && must_skip(path)) {
		if (note) { ksceKernelLockMutex(lock, 1, NULL); log_begin(-1, kernel, path); ksceKernelUnlockMutex(lock, 1); }
		one_less(path, kernel);
		return 0x8002D01C;
	}
	if (note) { ksceKernelLockMutex(lock, 1, NULL); id = ++count; log_begin(id, kernel, path); ksceKernelUnlockMutex(lock, 1); }
	ret = TAI_CONTINUE(int, load_ref, pid, path, args, argp, flags, opt, status);
	if (note) { ksceKernelLockMutex(lock, 1, NULL); log_end(id, ret, status && ret >= 0 ? *status : 0); ksceKernelUnlockMutex(lock, 1); }
	if (path) one_less(path, kernel);
	return ret;
}

// The start is over when nothing has been loaded for 20 seconds
static int end_thread(SceSize n, void *p) {
	int quiet = 0, last = -1;
	while (quiet < 20) {
		ksceKernelDelayThread(1000 * 1000);
		if (last == moved) quiet++; else quiet = 0;
		last = moved;
	}
	finished = 1;
	ksceKernelLockMutex(lock, 1, NULL);
	log_note("DONE", "");
	ksceKernelUnlockMutex(lock, 1);
	if (fb_block >= 0) {
		SceUID b = fb_block;
		fb_block = -1;
		ksceKernelFreeMemBlock(b);
	}
	return ksceKernelExitDeleteThread(0);
}

void _start() __attribute__((weak, alias("module_start")));
int module_start(SceSize argc, const void *args) {
	int why = -1, tv = ksceSblAimgrIsGenuineDolce();
	unsigned held = tv ? 0 : plat_buttons();
	char name[48], ask;

	lock = ksceKernelCreateMutex("zeppelin", 0, 0, NULL);
	if (lock < 0) return SCE_KERNEL_START_NO_RESIDENT;
	ksceIoMkdir("ur0:tai/zeppelin", 0777);
	settings_read();
	log_name(name, 1); log_read(&view, name);
	prev2_done = !view.exists || view.done;
	log_name(name, 0); log_read(&prev, name);
	log_rotate();
	config_read();

	// Square opens the text version, R + Square the one with graphics
	if (held & B_SQUARE) { why = WHY_KEYS; tui = !(held & B_R); }
	else if (io_read(DIR "open.txt", &ask, 1) >= 0) why = WHY_KEYS;       // another program asked for the menu, once
	else if (prev.exists && prev.open >= 0) why = WHY_STUCK;
	else if (prev.exists && !prev.done && !prev2_done) why = WHY_LOOP;
	io_remove(DIR "open.txt");
	if (why >= 0) {
		if (tv || screen_open() < 0) {
			// no screen to ask on: leave out what stopped the last start
			if (why == WHY_STUCK) skip_path(prev.e[prev.open].path);
			else if (why == WHY_LOOP) skip_mode = SKIP_KEEP;
		} else {
			menu_run(why);
			screen_close();
		}
	}
	if (ux0_choice) mount_prepare();
	left = kernel_after();
	hook = taiHookFunctionImportForKernel(KERNEL_PID, &load_ref, "taihen", TAI_ANY_LIBRARY, 0x9D953C22, load_plugin);
	if (hook < 0) log_note("HOOK FAILED", "");
	if (!left && ux0_choice) on_thread(mount_thread);
	SceUID t = ksceKernelCreateThread("zeppelin_end", end_thread, 0x10000100, 0x1000, 0, 0, NULL);
	if (t >= 0) ksceKernelStartThread(t, 0, NULL);
	return SCE_KERNEL_START_SUCCESS;
}
int module_stop(SceSize argc, const void *args) { return SCE_KERNEL_STOP_CANCEL; }
