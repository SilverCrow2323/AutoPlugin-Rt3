// Start, safety, settings and database. Loaded by taiHEN in SceShell (*main), before Paf, and in the
// Settings app (*NPXS10015, *NPXS10016), where settings.c takes over.
#include <psp2/appmgr.h>
#include <psp2/ctrl.h>
#include <psp2/io/fcntl.h>
#include <psp2/io/stat.h>
#include <psp2/kernel/clib.h>
#include <psp2/motion.h>
#include <psp2/power.h>
#include <psp2/registrymgr.h>
#include <psp2/rtc.h>
#include <psp2/kernel/modulemgr.h>
#include <psp2/kernel/sysmem.h>
#include <psp2/touch.h>
#include <psp2/kernel/processmgr.h>
#include <psp2/kernel/threadmgr.h>
#include <stdarg.h>
#include <taihen.h>
#include "rla.h"
#include "vita.h"

#define SCESHELL_365 0x5549BF1Fu // retail 3.65
#define LIB_AVCONFIG 0x79E0F03Fu // SceShell calls this on its main thread once Paf is up
#define NID_REGISTER_CALLBACK 0xFB5E3E74u


void *memset(void *d, int v, size_t n) { return sceClibMemset(d, v, n); }
void *memcpy(void *d, const void *s, size_t n) { return sceClibMemcpy(d, s, n); }

static Config cfg, incoming;
static volatile int incoming_ready, stop_asked, started, running, finished;
static volatile SceUInt64 first_frame;
static Names books[2];
static const Names *volatile names;
static volatile uint32_t names_gen;
static SceUID thread = -1, hook = -1;
static tai_hook_ref_t hook_ref;
static char saved[CONFIG_TEXT];

void log_line(const char *fmt, ...) {
	char line[256];
	va_list a;
	va_start(a, fmt);
	sceClibVsnprintf(line, sizeof line, fmt, a);
	va_end(a);
	SceUID f = sceIoOpen(LOG_PATH, SCE_O_WRONLY | SCE_O_CREAT | SCE_O_APPEND, 0666);
	if (f < 0) return;
	sceIoWrite(f, line, sceClibStrnlen(line, sizeof line));
	sceIoClose(f);
}
int read_file(const char *path, char *out, int size) {
	SceUID f = sceIoOpen(path, SCE_O_RDONLY, 0);
	if (f < 0) return -1;
	int n = sceIoRead(f, out, size);
	sceIoClose(f);
	return n;
}
void write_file(const char *path, const char *text, int n) {
	SceUID f = sceIoOpen(path, SCE_O_WRONLY | SCE_O_CREAT | SCE_O_TRUNC, 0666);
	if (f < 0) return;
	sceIoWrite(f, text, n);
	sceIoClose(f);
}
void *take_memory(const char *name, int size, int *block) {
	void *base = 0;
	SceUID id = sceKernelAllocMemBlock(name, SCE_KERNEL_MEMBLOCK_TYPE_USER_RW, (size + 0xFFF) & ~0xFFF, NULL);
	if (id < 0 || sceKernelGetMemBlockBase(id, &base) < 0) { log_line("no memory for %s: %08X\n", name, (unsigned)id); return 0; }
	*block = id;
	return base;
}
bool exists(const char *path) { SceIoStat s; return sceIoGetstat(path, &s) >= 0; }

void find_language(void) {
	int v = 1;
	if (sceRegMgrGetKeyInt("/CONFIG/SYSTEM", "language", &v) >= 0) text_language = v == 5; // Italian
}

// ---- depth: how far the Vita has just been turned. It leaks back to zero, so the bubbles drift home
// when it is held still. Numbers and the deadband trick are Engram's.
static bool sampling, sampling_ours;
static int deadband = -1;
static float tilt_x, tilt_y, seen_x, seen_y;
static SceUInt64 motion_time;
static uint32_t motion_wait;

static void motion_off(void) {
	if (sampling && sampling_ours) {
		if (deadband >= 0) sceMotionSetDeadband(deadband);
		sceMotionStopSampling();
	}
	deadband = -1;
	sampling = sampling_ours = false;
	motion_time = 0;
	tilt_x = tilt_y = seen_x = seen_y = 0;
}
static float turned(float at, float speed, float dt) {
	if (speed > -0.02f && speed < 0.02f) speed = 0;
	at += speed * dt - at * (dt / 1.5f);
	return at > 0.45f ? 0.45f : at < -0.45f ? -0.45f : at;
}
static void motion_step(void) {
	if (motion_wait) { motion_wait--; return; }
	if (!sampling) {
		int r = sceMotionStartSampling();
		if (r != 0 && r != (int)SCE_MOTION_ERROR_ALREADY_SAMPLING) { motion_wait = 600; return; }
		sampling = true;
		sampling_ours = r == 0;
		if (sampling_ours && sceMotionGetDeadband() == 1) { deadband = 1; sceMotionSetDeadband(0); }
	}
	SceMotionState m;
	sceClibMemset(&m, 0, sizeof m);
	if (sceMotionGetState(&m) < 0) { motion_off(); motion_wait = 60; return; }
	SceUInt64 now = sceKernelGetProcessTimeWide();
	float dt = motion_time ? (float)(uint32_t)(now - motion_time) / 1000000.0f : 0;
	motion_time = now;
	if (dt > 0.1f) dt = 0.1f;
	tilt_x = turned(tilt_x, m.angularVelocity.x, dt);
	tilt_y = turned(tilt_y, m.angularVelocity.y, dt);
	seen_x += (tilt_x - seen_x) * (dt * 10 > 1 ? 1 : dt * 10);
	seen_y += (tilt_y - seen_y) * (dt * 10 > 1 ? 1 : dt * 10);
}

// ---- opening an app: as LiveArea Search (devnoname120) and psp2xmb do from SceShell ----
static void open_app(const char *id) {
	int r = -1;
	if (id[0] == 'N' && id[1] == 'P' && id[2] == 'X' && id[3] == 'S') r = sceAppMgrLaunchAppByName2ForShell(id, NULL, NULL);
	if (r < 0) {
		char uri[48];
		sceClibStrncpy(uri, "psgm:open?titleid=", sizeof uri);
		sceClibStrncpy(uri + 18, id, ID_SIZE);
		r = sceAppMgrLaunchAppByUri(0x20000, uri);
	}
	log_line("open %s: %08X\n", id, (unsigned)r);
}
static volatile int open_ready; // Settings asks for one
static char open_id[ID_SIZE];
static unsigned ok_button = SCE_CTRL_CROSS;

static volatile int battery, charging, free_mb, total_mb; // for the widgets

static void read_input(Input *in) {
	SceCtrlData pad;
	sceClibMemset(&pad, 0, sizeof pad);
	pad.lx = pad.ly = 128;
	sceCtrlPeekBufferPositive(0, &pad, 1);
	in->buttons = pad.buttons;
	in->ok = pad.buttons & ok_button;
	in->back = pad.buttons & (ok_button == SCE_CTRL_CROSS ? SCE_CTRL_CIRCLE : SCE_CTRL_CROSS);
	in->battery = battery;
	in->charging = charging;
	in->free_mb = free_mb;
	in->total_mb = total_mb;
	in->dir = pad.buttons & SCE_CTRL_UP ? DIR_UP : pad.buttons & SCE_CTRL_DOWN ? DIR_DOWN : pad.buttons & SCE_CTRL_LEFT ? DIR_LEFT : pad.buttons & SCE_CTRL_RIGHT ? DIR_RIGHT : DIR_NONE;
	int x = pad.lx - 128, y = pad.ly - 128, ax = x < 0 ? -x : x, ay = y < 0 ? -y : y;
	if (in->dir == DIR_NONE && (ax > 70 || ay > 70)) in->dir = ay > ax ? (y < 0 ? DIR_UP : DIR_DOWN) : x < 0 ? DIR_LEFT : DIR_RIGHT;
	SceTouchData t;
	sceClibMemset(&t, 0, sizeof t);
	in->touch = sceTouchPeek(SCE_TOUCH_PORT_FRONT, &t, 1) >= 0 && t.reportNum > 0;
	if (in->touch) { in->tx = (float)t.report[0].x / 2 - 480; in->ty = 272 - (float)t.report[0].y / 2; }
}

// Something above the home screen, or an app in front, asked as LiveArea Search (devnoname120) does
static volatile bool covered = true;
static void look_around(void) {
	static bool said;
	SceAppMgrAppState state;
	SceAppMgrAppStatus front;
	sceClibMemset(&state, 0, sizeof state);
	sceClibMemset(&front, 0, sizeof front);
	int a = _sceAppMgrGetAppState(&state, sizeof state, 0x03600011), b = _sceAppMgrGetStatusByAppId((int)0xFFFFFFFDu, &front);
	covered = (a >= 0 && ((unsigned *)&state)[2]) || (b >= 0 && front.is_active);
	if (!said && (a < 0 || (b < 0 && b != (int)0x80802012u))) { said = true; log_line("what is in front: %08X %08X\n", (unsigned)a, (unsigned)b); }
}

static void on_frame(void *arg) {
	(void)arg;
	static Input in;
	static uint32_t count;
	if (!first_frame) {
		first_frame = sceKernelGetProcessTimeWide();
		find_language();
		int v = 1;
		if (sceRegMgrGetKeyInt("/CONFIG/SYSTEM", "button_assign", &v) >= 0 && v == 0) ok_button = SCE_CTRL_CIRCLE;
		paf_buttons(true);
	}
	if (incoming_ready) { cfg = incoming; __sync_synchronize(); incoming_ready = 0; }
	read_input(&in);
	in.covered = covered;
	in.stop = stop_asked;
	if (count++ % 30 == 0) {
		SceDateTime t;
		sceClibMemset(&t, 0, sizeof t);
		if (sceRtcGetCurrentClockLocalTime(&t) >= 0) { in.hour = t.hour; in.minute = t.minute; in.day = t.day; in.month = t.month; in.year = t.year; }
	}
	if (cfg.tilt && home_showing && !stop_asked) motion_step();
	else if (sampling) motion_off();
	in.tilt_x = seen_x;
	in.tilt_y = seen_y;
	home_frame(&cfg, names, names_gen, &in);
	if (open_ready) { sceClibStrncpy(home_open, open_id, ID_SIZE); __sync_synchronize(); open_ready = 0; }
	if (home_open[0]) { open_app(home_open); home_open[0] = 0; }
	if (stop_asked) { paf_buttons(false); paf_every_frame(on_frame, false); finished = 1; }
}

static SceInt32 register_callback(SceUID id, SceInt32 b) {
	if (!__sync_lock_test_and_set(&started, 1)) paf_every_frame(on_frame, true);
	return TAI_CONTINUE(SceInt32, hook_ref, id, b);
}

static int read_at(void *file, uint32_t offset, void *out, int size) {
	return sceIoPread(*(SceUID *)file, out, size, offset);
}
static void refresh_names(void) {
	static SceDateTime last;
	static bool any;
	SceIoStat s;
	if (sceIoGetstat(APPDB_PATH, &s) < 0 || (any && !sceClibMemcmp(&s.st_mtime, &last, sizeof last))) return;
	SceUID f = sceIoOpen(APPDB_PATH, SCE_O_RDONLY, 0);
	if (f < 0) return;
	Names *back = names == &books[0] ? &books[1] : &books[0];
	bool ok = names_load(back, read_at, &f);
	sceIoClose(f);
	if (!ok) return; // SceShell may be writing it: again in a while
	last = s.st_mtime;
	if (!any) log_line("%d names read\n", back->count);
	any = true;
	__sync_synchronize();
	names = back;
	names_gen++;
}

// ---- icons, on the worker thread ----
static uint8_t *image_work;
static int image_block;
static int icon_file(const char *path) { // read into the memory for pictures; its size
	if (!image_work && !(image_work = take_memory("rtlivearea_icons", IMAGE_WORK, &image_block))) return 0;
	int n = read_file(path, (char *)image_work, 96 * 1024);
	return n > 0 && n < 96 * 1024 ? n : 0;
}
static bool a_picture(void) { // one the home screen waits for
	static int count;
	if (job.state != JOB_ASKED) return false;
	if (!count) write_file(TRYING_PATH, "", 0);
	int n = icon_file(job.path);
	job.size = n ? image_tile(image_work, n, job.shape, job.png) : 0;
	__sync_synchronize();
	job.state = job.size ? JOB_DONE : JOB_FAILED;
	if (++count == 40) sceIoRemove(TRYING_PATH);
	return true;
}
// Sony's apps, for the page in Settings: apps.txt with their names, and a picture each
static void sony_apps(const Names *list) {
	static char text[APPS_MAX * 48];
	static uint8_t gim[GIM_FILE];
	int o = 0, count = 0;
	sceIoMkdir(ICONS_DIR, 0777);
	for (int i = 0; i < list->count && count < APPS_MAX; i++) {
		const Name *n = &list->list[i];
		if (n->id[0] != 'N' || n->id[1] != 'P' || n->id[2] != 'X' || n->id[3] != 'S') continue;
		if (o + 48 > (int)sizeof text) break;
		for (int k = 0; k < ID_SIZE - 1; k++) text[o++] = n->id[k];
		text[o++] = ' ';
		o += utf16_to_8(n->text, n->len, text + o, 36);
		text[o++] = '\n';
		count++;
		char path[64], icon[64];
		sceClibStrncpy(path, ICONS_DIR "/", sizeof path);
		sceClibStrncpy(path + sizeof ICONS_DIR, n->id, ID_SIZE);
		sceClibStrncpy(path + sizeof ICONS_DIR + ID_SIZE - 1, ".gim", 5);
		if (exists(path)) continue;
		name_icon(list, n, icon, sizeof icon);
		int size = icon_file(icon);
		if (size && image_gim(image_work, size, gim)) write_file(path, (char *)gim, GIM_FILE);
		sceKernelDelayThread(5 * 1000);
	}
	static char was[sizeof text];
	int n = read_file(APPS_PATH, was, sizeof was);
	if (n != o || sceClibMemcmp(was, text, o)) write_file(APPS_PATH, text, o);
	log_line("%d Sony apps for Settings\n", count);
}

static int worker(SceSize n, void *arg) {
	(void)n; (void)arg;
	bool stable = false;
	uint32_t apps_gen = 0;
	for (int tick = 0; running; tick++) {
		if (first_frame) look_around();
		while (running && a_picture()) { sceKernelDelayThread(2 * 1000); look_around(); }
		if (tick % 5) { sceKernelDelayThread(100 * 1000); continue; } // the rest every half second
		if (!stable && first_frame && sceKernelGetProcessTimeWide() - first_frame > 30 * 1000 * 1000ull) {
			stable = true;
			sceIoRemove(BOOTING_PATH);
			sceIoRemove(TRYING_PATH);
		}
		if (stable && names && apps_gen != names_gen) { apps_gen = names_gen; sony_apps((const Names *)names); }
		if (!open_ready && read_file(OPEN_PATH, open_id, ID_SIZE - 1) == ID_SIZE - 1) {
			sceIoRemove(OPEN_PATH);
			open_id[ID_SIZE - 1] = 0;
			__sync_synchronize();
			open_ready = 1;
		}
		static char text[CONFIG_TEXT], print[CONFIG_TEXT];
		if (home_config_changed) { // SELECT + L / R
			home_config_changed = 0;
			Config now = cfg;
			int len = config_print(&now, saved, sizeof saved);
			write_file(CONFIG_PATH, saved, len);
		} else if (tick % 10 == 0 && !incoming_ready) { // changed by AutoPlugin, or by hand
			int len = read_file(CONFIG_PATH, text, sizeof text);
			if (len > 0) {
				Config now;
				config_defaults(&now);
				config_parse(&now, text, len);
				config_print(&now, print, sizeof print);
				if (sceClibStrcmp(print, saved)) {
					sceClibStrncpy(saved, print, sizeof saved - 1);
					incoming = now;
					__sync_synchronize();
					incoming_ready = 1;
				}
			}
		}
		if (board_changed) {
			static char board[sizeof board_text];
			board_changed = 0;
			__sync_synchronize();
			sceClibMemcpy(board, board_text, sizeof board);
			write_file(BOARD_PATH, board, sceClibStrnlen(board, sizeof board));
		}
		if (cfg.pages == 2 && tick % 50 == 0) {
			uint64_t most = 0, left = 0;
			battery = scePowerGetBatteryLifePercent();
			charging = scePowerIsBatteryCharging();
			if (sceAppMgrGetDevInfo("ux0:", &most, &left) >= 0) { free_mb = (int)(left >> 20); total_mb = (int)(most >> 20); }
		}
		if (first_frame && tick % 20 == 5) refresh_names();
		sceKernelDelayThread(100 * 1000);
	}
	return sceKernelExitThread(0);
}

int module_start(SceSize n, const void *arg) {
	(void)n; (void)arg;
	tai_module_info_t info;
	info.size = sizeof info;
	if (taiGetModuleInfo("SceShell", &info) < 0) {
		if (taiGetModuleInfo("SceSettings", &info) >= 0) { sceIoMkdir(DIR, 0777); settings_start(); }
		return SCE_KERNEL_START_SUCCESS;
	}
	sceIoMkdir(DIR, 0777);
	SceIoStat s;
	if (sceIoGetstat(LOG_PATH, &s) >= 0 && s.st_size > 64 * 1024) sceIoRemove(LOG_PATH);
	log_line("== RtLiveArea " RLA_VERSION "\n");
	if (info.module_nid != SCESHELL_365) { log_line("this is not firmware 3.65 (%08X): off\n", (unsigned)info.module_nid); return SCE_KERNEL_START_SUCCESS; }
	if (exists(DISABLED_PATH)) { log_line("off: delete %s to try again\n", DISABLED_PATH); return SCE_KERNEL_START_SUCCESS; }
	SceCtrlData pad;
	sceClibMemset(&pad, 0, sizeof pad);
	sceCtrlPeekBufferPositive(0, &pad, 1);
	if (pad.buttons & SCE_CTRL_LTRIGGER) { log_line("L held: off for this start\n"); return SCE_KERNEL_START_SUCCESS; }

	// Two starts in a row that don't reach 30 s of home screen turn the plugin off
	char tries = '0';
	if (read_file(BOOTING_PATH, &tries, 1) != 1 || tries < '0' || tries > '9') tries = '0';
	if (tries >= '2') {
		write_file(DISABLED_PATH, "", 0);
		sceIoRemove(BOOTING_PATH);
		log_line("two starts did not finish: off\n");
		return SCE_KERNEL_START_SUCCESS;
	}
	if (exists(TRYING_PATH)) { // the Vita stopped while the first pictures went in
		sceIoRemove(TRYING_PATH);
		home_no_pictures = true;
		log_line("the last start ended while loading pictures: the Vita's own bubbles for this one\n");
	}
	tries++;
	write_file(BOOTING_PATH, &tries, 1);

	sceIoRemove(OPEN_PATH);
	if (read_file(BOARD_PATH, board_text, sizeof board_text - 1) < 0) board_text[0] = 0;
	config_defaults(&cfg);
	static char text[CONFIG_TEXT];
	int len = read_file(CONFIG_PATH, text, sizeof text);
	if (len > 0) config_parse(&cfg, text, len);
	len = config_print(&cfg, saved, sizeof saved);
	if (!exists(CONFIG_PATH)) write_file(CONFIG_PATH, saved, len);

	hook = taiHookFunctionImport(&hook_ref, "SceShell", LIB_AVCONFIG, NID_REGISTER_CALLBACK, register_callback);
	if (hook < 0) { log_line("hook: %08X\n", (unsigned)hook); sceIoRemove(BOOTING_PATH); return SCE_KERNEL_START_SUCCESS; }
	running = 1;
	thread = sceKernelCreateThread("rtlivearea", worker, 0xA0, 0x4000, 0, 0, NULL);
	if (thread >= 0) sceKernelStartThread(thread, 0, NULL);
	return SCE_KERNEL_START_SUCCESS;
}
int _start(SceSize n, const void *arg) __attribute__((weak, alias("module_start")));

int module_stop(SceSize n, const void *arg) {
	(void)n; (void)arg;
	settings_stop();
	stop_asked = 1;
	for (int i = 0; started && !finished && i < 100; i++) sceKernelDelayThread(10 * 1000);
	running = 0;
	if (thread >= 0) { sceKernelWaitThreadEnd(thread, NULL, NULL); sceKernelDeleteThread(thread); }
	if (hook >= 0) taiHookRelease(hook, hook_ref);
	return SCE_KERNEL_STOP_SUCCESS;
}
