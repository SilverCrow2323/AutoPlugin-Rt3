// Start, safety, settings and database. Loaded by taiHEN in SceShell (*main), before Paf, and in the
// Settings app (*NPXS10015, *NPXS10016), where settings.c takes over.
#include <psp2/ctrl.h>
#include <psp2/io/fcntl.h>
#include <psp2/io/stat.h>
#include <psp2/kernel/clib.h>
#include <psp2/motion.h>
#include <psp2/registrymgr.h>
#include <psp2/rtc.h>
#include <psp2/kernel/modulemgr.h>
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

static void on_frame(void *arg) {
	(void)arg;
	static Input in;
	static uint32_t count;
	if (!first_frame) { first_frame = sceKernelGetProcessTimeWide(); find_language(); }
	if (incoming_ready) { cfg = incoming; __sync_synchronize(); incoming_ready = 0; }
	SceCtrlData pad;
	sceClibMemset(&pad, 0, sizeof pad);
	sceCtrlPeekBufferPositive(0, &pad, 1);
	in.buttons = pad.buttons;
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
	if (stop_asked) { paf_every_frame(on_frame, false); finished = 1; }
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

static int worker(SceSize n, void *arg) {
	(void)n; (void)arg;
	bool stable = false;
	for (int tick = 0; running; tick++) {
		if (!stable && first_frame && sceKernelGetProcessTimeWide() - first_frame > 30 * 1000 * 1000ull) {
			stable = true;
			sceIoRemove(BOOTING_PATH);
		}
		static char text[CONFIG_TEXT], print[CONFIG_TEXT];
		if (home_config_changed) { // SELECT + L / R
			home_config_changed = 0;
			Config now = cfg;
			int len = config_print(&now, saved, sizeof saved);
			write_file(CONFIG_PATH, saved, len);
		} else if (tick % 2 == 0 && !incoming_ready) { // changed by AutoPlugin, or by hand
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
		if (first_frame && tick % 4 == 1) refresh_names();
		sceKernelDelayThread(500 * 1000);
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
	tries++;
	write_file(BOOTING_PATH, &tries, 1);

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
