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
#include <psp2kern/io/dirent.h>
#include <psp2kern/display.h>
#include <psp2kern/ctrl.h>
#include <psp2kern/power.h>
#include <taihen.h>
#include "zep.h"

int module_get_export_func(SceUID pid, const char *modname, uint32_t libnid, uint32_t funcnid, uintptr_t *func);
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

// ---- for the file manager
int64_t io_size(const char *path) {
	SceIoStat s;
	SceUID d;
	memset(&s, 0, sizeof s);
	if (ksceIoGetstat(path, &s) >= 0) return SCE_S_ISDIR(s.st_mode) ? -1 : (int64_t)s.st_size;
	if ((d = ksceIoDopen(path)) < 0) return -2;                 // the root of a memory has no stat
	ksceIoDclose(d);
	return -1;
}
int io_exists(const char *path) { return io_size(path) != -2; }
int io_mkdir(const char *path) { return ksceIoMkdir(path, 0777); }
int io_rmdir(const char *path) { return ksceIoRmdir(path); }
int io_list(const char *dir, Item *out, int max) {
	static SceIoDirent e;
	SceUID d = ksceIoDopen(dir);
	int n = 0;
	if (d < 0) return d;
	while (n < max) {
		memset(&e, 0, sizeof e);
		if (ksceIoDread(d, &e) <= 0) break;
		if (e.d_name[0] == '.' && (!e.d_name[1] || (e.d_name[1] == '.' && !e.d_name[2]))) continue;
		if (str_len(e.d_name) >= (int)sizeof out->name) continue;    // too long to be written on: not shown, never touched
		copy(out[n].name, e.d_name, sizeof out->name);
		out[n].dir = SCE_S_ISDIR(e.d_stat.st_mode);
		out[n++].size = e.d_stat.st_size;
	}
	ksceIoDclose(d);
	return n;
}
int io_copy(const char *from, const char *to) {
	SceUID a = ksceIoOpen(from, SCE_O_RDONLY, 0), b;
	int64_t want = io_size(from), done = 0;
	int n = -1, st = 0;
	if (a < 0) return a;
	if ((b = ksceIoOpen(to, SCE_O_WRONLY | SCE_O_CREAT | SCE_O_TRUNC, 0666)) >= 0) {
		while ((n = ksceIoRead(a, text2, TEXT_MAX)) > 0) {
			if (ksceIoWrite(b, text2, n) != n) { n = -1; break; }
			done += n;
			ksceKernelPowerTick(SCE_KERNEL_POWER_TICK_DEFAULT);
		}
		ksceIoSyncByFd(b, &st);
		ksceIoClose(b);
	}
	ksceIoClose(a);
	if (n == 0 && done == want && io_size(to) == want) return 0;
	if (b >= 0) ksceIoRemove(to);                               // half a file is worse than none
	return -1;
}

// ---- what day and hour it is. Asked for by name: a console without it only has no hours in the log
typedef struct { uint16_t year, month, day, hour, minute, second; uint32_t micro; } Clock;
void plat_clock(char out[20]) {
	static int (*local)(Clock *);
	static int looked;
	Clock c;
	out[0] = 0;
	if (!looked) { looked = 1; if (module_get_export_func(KERNEL_PID, "SceRtc", 0x0351D827, 0x7DC0DF93, (uintptr_t *)&local) < 0) local = NULL; }
	memset(&c, 0, sizeof c);
	if (!local || local(&c) < 0 || c.year < 2000 || c.year > 9999 || c.month > 12 || c.day > 31 || c.hour > 23 || c.minute > 59 || c.second > 61) return;
	const uint16_t v[6] = { c.day, c.month, c.year, c.hour, c.minute, c.second };
	int n = 0;
	for (int i = 0; i < 6; i++) {
		if (v[i] < 10) n = put(out, n, 20, "0");
		n = put_int(out, n, 20, v[i]);
		if (i < 5) n = put(out, n, 20, i < 2 ? "." : i == 2 ? " " : ":");
	}
}

unsigned plat_buttons(void) {
	static const unsigned map[][2] = {
		{ SCE_CTRL_UP, B_UP }, { SCE_CTRL_DOWN, B_DOWN }, { SCE_CTRL_LEFT, B_LEFT }, { SCE_CTRL_RIGHT, B_RIGHT }, { SCE_CTRL_CROSS, B_X },
		{ SCE_CTRL_CIRCLE, B_O }, { SCE_CTRL_SQUARE, B_SQUARE }, { SCE_CTRL_TRIANGLE, B_TRI }, { SCE_CTRL_LTRIGGER | SCE_CTRL_L1, B_L },
		{ SCE_CTRL_RTRIGGER | SCE_CTRL_R1, B_R }, { SCE_CTRL_START, B_START }, { SCE_CTRL_SELECT, B_SELECT } };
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

void *plat_memory(int which, int size) {
	static SceUID block[4] = { -1, -1, -1, -1 };
	void *p = NULL;
	if (block[which] >= 0) ksceKernelFreeMemBlock(block[which]);
	block[which] = -1;
	if (!size) return NULL;
	block[which] = ksceKernelAllocMemBlock("zeppelin_work", 0x1020D006, (size + 0xFFF) & ~0xFFF, NULL);
	return block[which] < 0 || ksceKernelGetMemBlockBase(block[which], &p) < 0 ? NULL : p;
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
static int on_thread(int (*f)(SceSize, void *)) {       // sdstor0: answers only to a thread of its own
	int r = -1;
	SceUID t = ksceKernelCreateThread("zeppelin_mount", f, 64, 0x4000, 0, 0, NULL);
	if (t < 0) return t;
	if (ksceKernelStartThread(t, 0, NULL) >= 0) ksceKernelWaitThreadEnd(t, &r, NULL);
	ksceKernelDeleteThread(t);
	return r;
}

static const char *usb_blk;
static int blk_thread(SceSize n, void *p) { return blk_ok(usb_blk) ? 0 : -1; }

// ---- a microSD in the game slot. The driver that makes it readable is one of the plugins, and none has loaded yet: the same
// two patches, for as long as the menu is open (motoharu's, as in StorageMgr by CelesteBlue and Yoti). 3.60 - 3.68
static SceUID sd_patch[2] = { -1, -1 };
static void sd_sleep(void) {
	for (int i = 0; i < 2; i++) if (sd_patch[i] >= 0) taiInjectReleaseForKernel(sd_patch[i]);
	sd_patch[0] = sd_patch[1] = -1;
}
static void sd_wake(void) {
	static const uint8_t yes[4] = { 0x01, 0x20, 0x00, 0xBF };   // movs r0, #1; nop
	static const uint32_t at[2] = { 0x2498, 0x2940 };
	const char *fw = plat_firmware();
	tai_module_info_t m;
	uint8_t *was = NULL;
	int (*insert)(int, void *) = NULL, (*away)(int, void *) = NULL;
	void *slot = NULL;
	usb_blk = UX0_BLK[UX0_SD][0];
	if (sd_patch[0] >= 0 || on_thread(blk_thread) >= 0) return;  // it answers already: YAMT, or a second look
	m.size = sizeof m;
	if (fw[0] != '3' || fw[2] != '6' || fw[3] > '8' || taiGetModuleInfoForKernel(KERNEL_PID, "SceSdstor", &m) < 0) return;
	for (int i = 0; i < 2; i++) {
		// only over a call (BLX): anything else is not the module we know
		if (module_get_offset(KERNEL_PID, m.modid, 0, at[i], (uintptr_t *)&was) < 0 || (was[1] & 0xF8) != 0xF0) { sd_sleep(); return; }
		if ((sd_patch[i] = taiInjectDataForKernel(KERNEL_PID, m.modid, 0, at[i], yes, sizeof yes)) < 0) { sd_sleep(); return; }
	}
	if (module_get_offset(KERNEL_PID, m.modid, 0, 0x3BD5, (uintptr_t *)&insert) < 0 || module_get_offset(KERNEL_PID, m.modid, 0, 0x3BC9, (uintptr_t *)&away) < 0
		|| module_get_offset(KERNEL_PID, m.modid, 1, 0x1B20 + 40, (uintptr_t *)&slot) < 0) return;
	away(0, slot);
	ksceKernelDelayThread(200 * 1000);
	insert(0, slot);
	ksceKernelDelayThread(500 * 1000);
}

// ---- the first sector of the SD card
static uint8_t *sector_buf;
static int sector_read(SceSize n, void *p) {
	SceUID fd = ksceIoOpen(UX0_BLK[UX0_SD][0], SCE_O_RDONLY, 0);
	if (fd < 0) return fd;
	int r = ksceIoRead(fd, sector_buf, 512);
	ksceIoClose(fd);
	return r == 512 ? 0 : -1;
}
static int sector_write(SceSize n, void *p) {
	SceUID fd = ksceIoOpen(UX0_BLK[UX0_SD][0], SCE_O_WRONLY, 0);
	if (fd < 0) return fd;
	int r = ksceIoWrite(fd, sector_buf, 512), st = 0;
	ksceIoSyncByFd(fd, &st);
	ksceIoClose(fd);
	return r == 512 ? 0 : -1;
}
int plat_sector(uint8_t b[512], int write) {
	static uint8_t copy_[512] __attribute__((aligned(64)));
	sector_buf = copy_;
	sd_wake();
	if (write) { memcpy(copy_, b, 512); return on_thread(sector_write); }
	int r = on_thread(sector_read);
	if (r >= 0) memcpy(b, copy_, 512);
	return r;
}

// ---- a memory as a USB drive on the PC: the way of EmergencyMount by teakhanirons and VitaShell by TheFloW
static tai_hook_ref_t open_ref, read_ref;
static SceUID usb_hook[3] = { -1, -1, -1 };
static int usb_first, (*usb_name)(const char *, const char *), (*usb_path)(const char *), (*usb_go)(int), (*usb_stop)(void), (*usb_clear)(int);
static SceUID usb_open(const char *file, int flags, SceMode mode) {
	usb_first = 1;
	SceUID fd = TAI_CONTINUE(SceUID, open_ref, file, flags, mode);
	return fd == (SceUID)0x800F090D ? TAI_CONTINUE(SceUID, open_ref, file, flags & ~SCE_O_WRONLY, mode) : fd;
}
static int usb_read(SceUID fd, void *data, SceSize size) {
	int r = TAI_CONTINUE(int, read_ref, fd, data, size);
	uint8_t *s = data;
	if (usb_first && size >= 512) {
		usb_first = 0;
		if (s[3] == 'E' && s[4] == 'X' && s[5] == 'F' && s[6] == 'A' && s[7] == 'T') {      // exFAT: what the driver reads of a FAT sector
			unsigned bytes = 1u << (s[0x6C] & 15);
			s[0xB] = (uint8_t)bytes; s[0xC] = (uint8_t)(bytes >> 8);
			memcpy(s + 0x20, s + 0x48, 4);
		}
	}
	return r;
}
static int usb_start(SceSize n, void *p) {
	int r = usb_name("\"PS Vita\" MC", "1.00");
	if (r >= 0) r = usb_path(usb_blk);
	return r < 0 ? r : usb_go(0);                               // FAT
}
static int usb_end(SceSize n, void *p) { return usb_stop(); }
static void usb_free(void) {
	if (usb_hook[2] >= 0) taiHookReleaseForKernel(usb_hook[2], read_ref);
	if (usb_hook[1] >= 0) taiHookReleaseForKernel(usb_hook[1], open_ref);
	if (usb_hook[0] >= 0) taiInjectReleaseForKernel(usb_hook[0]);
	usb_hook[0] = usb_hook[1] = usb_hook[2] = -1;
}
int plat_usb(int which, int on) {
	static const char zero[0x6E];
	tai_module_info_t m;
	if (!on) {
		on_thread(usb_end);
		if (usb_clear) usb_clear(2);
		usb_free();
		ksceIoSync("ur0:", 0);
		return 0;
	}
	if (which == UX0_SD) sd_wake();
	const char *const *b = which < UX0_COUNT ? UX0_BLK[which] : NULL;
	usb_blk = b ? b[0] : "sdstor0:int-lp-ign-user";
	if (on_thread(blk_thread) < 0) {
		if (which == UX0_CARD) usb_blk = UX0_BLK[UX0_INTERNAL][0];
		else if (b && b[1]) usb_blk = b[1];
		else return -1;
		if (on_thread(blk_thread) < 0) return -1;
	}
	m.size = sizeof m;
	if (taiGetModuleInfoForKernel(KERNEL_PID, "SceUsbstorVStorDriver", &m) < 0) return -1;
	if (module_get_offset(KERNEL_PID, m.modid, 0, 0x16B8 | 1, (uintptr_t *)&usb_name) < 0 || module_get_offset(KERNEL_PID, m.modid, 0, 0x16D8 | 1, (uintptr_t *)&usb_path) < 0
		|| module_get_offset(KERNEL_PID, m.modid, 0, 0x1710 | 1, (uintptr_t *)&usb_go) < 0 || module_get_offset(KERNEL_PID, m.modid, 0, 0x1858 | 1, (uintptr_t *)&usb_stop) < 0) return -1;
	if (module_get_export_func(KERNEL_PID, "SceUdcd", 0xBC05A8FB, 0x0F3595AE, (uintptr_t *)&usb_clear) < 0) usb_clear = NULL;
	if (usb_clear) usb_clear(2);
	usb_hook[0] = taiInjectDataForKernel(KERNEL_PID, m.modid, 0, 0x1738, zero, sizeof zero);     // it only takes disc images without this
	usb_hook[1] = taiHookFunctionImportForKernel(KERNEL_PID, &open_ref, "SceUsbstorVStorDriver", 0x40FD29C7, 0x75192972, usb_open);
	usb_hook[2] = taiHookFunctionImportForKernel(KERNEL_PID, &read_ref, "SceUsbstorVStorDriver", 0x40FD29C7, 0xE17EFC03, usb_read);
	int r = usb_hook[0] < 0 ? -1 : on_thread(usb_start);
	if (r < 0) usb_free();
	return r;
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

// Whether the screen is alive: SceShell gives the display one picture after the other, a console that has stopped leaves the
// same one. Only looked at, the way vita-udcd-uvc by xerpi does. -1: it can't be known
static int picture(uintptr_t *now) {
	SceDisplayFrameBufInfo d;
	for (int i = 0; i < 2; i++) {
		memset(&d, 0, sizeof d);
		d.size = sizeof d;
		if (ksceDisplayGetProcFrameBufInternal(-1, 0, i, &d) >= 0 && d.paddr) { *now = d.paddr; return 0; }
	}
	return -1;
}
// The start is over when nothing has been loaded for 20 seconds
static int end_thread(SceSize n, void *p) {
	int quiet = 0, last = -1, changes = 0, seen = 0;
	uintptr_t was = 0, now = 0;
	while (quiet < 20 * 16) {
		ksceKernelDelayThread(62 * 1000);
		if (last == moved) quiet++; else quiet = changes = seen = 0;
		last = moved;
		if (picture(&now) >= 0) { seen++; changes += now != was; was = now; }
	}
	if (seen > 200 && changes < 4) log_note("STILL", "");
	finished = 1;
	ksceKernelLockMutex(lock, 1, NULL);
	log_note("DONE", "");
	ksceKernelUnlockMutex(lock, 1);
	log_read(&view, DIR "boot.txt");
	if (!view.still) config_good();                             // this is the config.txt to go back to
	know_open();
	report_write(&view, DIR "frontbericht.txt");
	know_close();
	if (fb_block >= 0) {
		SceUID b = fb_block;
		fb_block = -1;
		ksceKernelFreeMemBlock(b);
	}
	return ksceKernelExitDeleteThread(0);
}

// Plugins that gave an error: the page opens for them once, and again only when they are not the same ones
static int new_errors(void) {
	char now[12] = "", was[12];
	unsigned mark = bad_mark();
	int n = io_read(DIR "seen.txt", was, sizeof was - 1);
	was[n > 0 ? n : 0] = 0;
	put_hex(now, 0, sizeof now, mark);
	if (str_same(now, was) || (!mark && n <= 0)) return 0;
	io_write(DIR "seen.txt", now, 8, 0);
	return mark != 0;
}

void _start() __attribute__((weak, alias("module_start")));
int module_start(SceSize argc, const void *args) {
	int why = -1, tv = ksceSblAimgrIsGenuineDolce();
	unsigned held = tv ? 0 : plat_buttons(), want;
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
	// the start before this one did not get as far as writing its report
	if (prev.exists && !prev.done) report_write(&prev, DIR "frontbericht.txt");

	if ((want = (unsigned)keys_which(held))) { why = WHY_KEYS; tui = want == 2; }
	else if (io_read(DIR "open.txt", &ask, 1) >= 0) why = WHY_KEYS;       // another program asked for the menu, once
	else if (!tv && hunt_on()) why = WHY_HUNT;
	else if (prev.exists && prev.open >= 0) why = WHY_STUCK;
	else if (prev.exists && !prev.done && !prev2_done) why = WHY_LOOP;
	else if (!tv && prev.exists && prev.still) why = WHY_STILL;
	else if (!tv && new_errors()) why = WHY_BAD;
	io_remove(DIR "open.txt");
	if (why >= 0) {
		if (tv || screen_open() < 0) {
			// no screen to ask on: leave out what stopped the last start
			if (why == WHY_STUCK) skip_path(prev.e[prev.open].path);
			else if (why == WHY_LOOP) skip_mode = SKIP_KEEP;
		} else {
			menu_run(why);
			sd_sleep();
			screen_close();
		}
	}
	if (ux0_choice) mount_prepare();
	left = kernel_after();
	hook = taiHookFunctionImportForKernel(KERNEL_PID, &load_ref, "taihen", TAI_ANY_LIBRARY, 0x9D953C22, load_plugin);
	if (hook < 0) log_note("HOOK FAILED", "");
	if (!left && ux0_choice) on_thread(mount_thread);
	SceUID t = ksceKernelCreateThread("zeppelin_end", end_thread, 0x10000100, 0x2000, 0, 0, NULL);
	if (t >= 0) ksceKernelStartThread(t, 0, NULL);
	return SCE_KERNEL_START_SUCCESS;
}
int module_stop(SceSize argc, const void *args) { return SCE_KERNEL_STOP_CANCEL; }
