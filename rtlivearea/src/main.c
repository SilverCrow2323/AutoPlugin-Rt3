// Start, safety, settings and database. Loaded by taiHEN in SceShell (*main), before Paf, and in the
// Settings app (*NPXS10015, *NPXS10016), where settings.c takes over.
#include <psp2/appmgr.h>
#include <psp2/ctrl.h>
#include <psp2/io/fcntl.h>
#include <psp2/io/stat.h>
#include <psp2/kernel/clib.h>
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
static void *take(const char *name, SceKernelMemBlockType type, int size, int *block) {
	void *base = 0;
	SceUID id = sceKernelAllocMemBlock(name, type, (size + 0xFFF) & ~0xFFF, NULL);
	if (id < 0 || sceKernelGetMemBlockBase(id, &base) < 0) { log_line("no memory for %s: %08X\n", name, (unsigned)id); return 0; }
	*block = id;
	return base;
}
void *take_memory(const char *name, int size, int *block) { return take(name, SCE_KERNEL_MEMBLOCK_TYPE_USER_RW, size, block); }
void *take_gpu_memory(const char *name, int size, int *block) { return take(name, SCE_KERNEL_MEMBLOCK_TYPE_USER_RW_UNCACHE, size, block); }
bool exists(const char *path) { SceIoStat s; return sceIoGetstat(path, &s) >= 0; }

void find_language(void) {
	int v = 1;
	if (sceRegMgrGetKeyInt("/CONFIG/SYSTEM", "language", &v) >= 0) text_language = v == 5; // Italian
}

// ---- Engram ----
//
// It moves the bubbles too, for its animations. It asks Paf for a call each frame, like us; we take that
// call and make it ourselves, between giving the bubbles back and laying them out. It never sees our layout,
// and nothing of it is changed: when we go, its call goes back to Paf.
#define LIB_PAF_COMMON 0x3C1965CD
#define NID_FRAME_ON 0x6735B503
#define NID_FRAME_OFF 0x4A8115D5
#define ENGRAM_CONFIG "ur0:data/engram/config.txt"
typedef void (*Frame)(void *);
static struct { Frame f; void *arg; } theirs[4];
static volatile int their_main = -1; // the one that has the home screen: the last it asked for
static SceUID engram_hooks[2] = {-1, -1};
static tai_hook_ref_t engram_refs[2];
static bool engram_there, engram_in_time;
static volatile bool engram_places;
static void our_frame(void);
static void their_frame(int k, void *arg) {
	Frame f = theirs[k].f;
	if (!f) return;
	if (k != their_main || !started || finished) { f(arg); return; }
	if (home_ours && home_showing && !w_quick()) { our_frame(); return; } // our page covers the bubbles: Engram rests until Sony's come back
	home_release();
	f(arg);
	our_frame();
}
static void their_0(void *a) { their_frame(0, a); }
static void their_1(void *a) { their_frame(1, a); }
static void their_2(void *a) { their_frame(2, a); }
static void their_3(void *a) { their_frame(3, a); }
static const Frame THEIRS[4] = {their_0, their_1, their_2, their_3};
static void frame_on(Frame f, void *arg) {
	for (int k = 0; k < 4; k++) if (!theirs[k].f) {
		theirs[k].arg = arg;
		theirs[k].f = f;
		TAI_CONTINUE(void *, engram_refs[0], THEIRS[k], arg);
		if (started || k) their_main = k;
		log_line("Engram: call %d taken in\n", k);
		return;
	}
	TAI_CONTINUE(void *, engram_refs[0], f, arg);
}
static void frame_off(Frame f, void *arg) {
	for (int k = 0; k < 4; k++) if (theirs[k].f == f && theirs[k].arg == arg) {
		if (their_main == k) their_main = -1;
		TAI_CONTINUE(void *, engram_refs[1], THEIRS[k], arg);
		theirs[k].f = 0;
		return;
	}
	TAI_CONTINUE(void *, engram_refs[1], f, arg);
}
static void meet_engram(void) {
	static volatile int busy;
	if (engram_there || __sync_lock_test_and_set(&busy, 1)) return;
	tai_module_info_t info;
	info.size = sizeof info;
	if (taiGetModuleInfo("engram", &info) >= 0) {
		engram_hooks[1] = taiHookFunctionImport(&engram_refs[1], "engram", LIB_PAF_COMMON, NID_FRAME_OFF, frame_off);
		if (engram_hooks[1] >= 0) engram_hooks[0] = taiHookFunctionImport(&engram_refs[0], "engram", LIB_PAF_COMMON, NID_FRAME_ON, frame_on);
		engram_in_time = !started && engram_hooks[0] >= 0;
		engram_there = true;
		log_line("Engram is here: %s (%08X %08X)\n", engram_in_time ? "animations are its own, places ours" : "too late to share, the Vita's own places for this start", (unsigned)engram_hooks[0], (unsigned)engram_hooks[1]);
	}
	__sync_lock_release(&busy);
}
static void read_engram(void) { // its Icon Placement, if it is on, has the places
	static char text[8 * 1024];
	int len = engram_there ? read_file(ENGRAM_CONFIG, text, sizeof text) : 0;
	bool places = false;
	for (int i = 0; i + 8 <= len; i++) if ((!i || text[i - 1] == '\n') && !sceClibMemcmp(text + i, "layout=", 7)) places = text[i + 7] > '0' && text[i + 7] <= '9';
	if (places != engram_places) log_line("Engram's Icon Placement: %s\n", places ? "on, our views wait" : "off");
	engram_places = places;
}

// ---- opening an app: as LiveArea Search (devnoname120) and psp2xmb do from SceShell ----
static volatile int open_ready; // Settings asks for one
static char open_id[ID_SIZE];
static bool open_play;            // the app in place of the home screen: started at once, without its page
static volatile int open_result; // and how that went
static void open_app(const char *id) {
	int r = -1;
	if (open_play) {
		char uri[48];
		sceClibSnprintf(uri, sizeof uri, "psgm:play?titleid=%s", id);
		r = id[0] == 'N' ? sceAppMgrLaunchAppByName2ForShell(id, NULL, NULL) : sceAppMgrLaunchAppByUri(0xFFFFF, uri);
		open_play = false;
		open_result = r;
		log_line("in place of the home screen: %s, %08X\n", id, (unsigned)r);
		return;
	}
	if (id[0] == 'N' && id[1] == 'P' && id[2] == 'X' && id[3] == 'S') r = sceAppMgrLaunchAppByName2ForShell(id, NULL, NULL);
	if (r < 0) {
		char uri[48];
		sceClibStrncpy(uri, "psgm:open?titleid=", sizeof uri);
		sceClibStrncpy(uri + 18, id, ID_SIZE);
		r = sceAppMgrLaunchAppByUri(0x20000, uri);
	}
	log_line("open %s: %08X\n", id, (unsigned)r);
}
static unsigned ok_button = SCE_CTRL_CROSS;

static volatile int battery, charging, free_mb, total_mb; // for the widgets

static void read_input(Input *in) {
	SceCtrlData pad;
	sceClibMemset(&pad, 0, sizeof pad);
	pad.lx = pad.ly = pad.ry = 128;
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
	in->stick_l = ay > 70 && ay > ax ? (y < 0 ? 1 : -1) : 0;
	in->stick_r = pad.ry < 58 ? 1 : pad.ry > 198 ? -1 : 0;
	SceTouchData t;
	sceClibMemset(&t, 0, sizeof t);
	in->touch = sceTouchPeek(SCE_TOUCH_PORT_FRONT, &t, 1) >= 0 && t.reportNum > 0;
	if (in->touch) { in->tx = (float)t.report[0].x / 2 - 480; in->ty = 272 - (float)t.report[0].y / 2; }
}

// Something above the home screen, or an app in front, asked as LiveArea Search (devnoname120) does
static volatile bool covered = true;
static char app_in_front[ID_SIZE];
static void look_around(void) {
	static bool said;
	SceAppMgrAppState state;
	SceAppMgrAppStatus front;
	sceClibMemset(&state, 0, sizeof state);
	sceClibMemset(&front, 0, sizeof front);
	int a = _sceAppMgrGetAppState(&state, sizeof state, 0x03600011), b = _sceAppMgrGetStatusByAppId((int)0xFFFFFFFDu, &front);
	covered = (a >= 0 && ((unsigned *)&state)[2]) || (b >= 0 && front.is_active);
	sceClibStrncpy(app_in_front, b >= 0 && front.is_active ? front.app_name : "", ID_SIZE - 1);
	if (!said && (a < 0 || (b < 0 && b != (int)0x80802012u))) { said = true; log_line("what is in front: %08X %08X\n", (unsigned)a, (unsigned)b); }
}

// ---- PSP2XMB, when it is installed as a plugin of its own: the home screen is its ----
#define XMB_MODULE "Psp2Xmb"
static volatile bool paging; // our page has been opened, and nothing bad has come of it yet
static volatile bool stay_out; // it has the home screen
static void meet_xmb(void) {
	tai_module_info_t info;
	info.size = sizeof info;
	if (stay_out || taiGetModuleInfo(XMB_MODULE, &info) < 0) return;
	stay_out = true;
	log_line("PSP2XMB has the home screen: we stay out of it\n");
}

// ---- an app in place of the home screen: keep.c decides ----
static Keep keep;
static bool alive(const char *id) { SceUID pid = -1; return id[0] && sceAppMgrGetIdByName(&pid, id) >= 0 && pid > 0; }
static void keep_look(const Config *c) {
	static Seen s;
	if (c->style != STYLE_APP || !c->p_layout || stay_out) { if (home_hide) keep_forget(&keep); home_hide = false; return; }
	SceCtrlData pad;
	sceClibMemset(&pad, 0, sizeof pad);
	sceCtrlPeekBufferPositive(0, &pad, 1);
	s.now = (uint32_t)(sceKernelGetProcessTimeWide() / 1000);
	sceClibMemcpy(s.app, c->launcher, ID_SIZE);
	sceClibMemcpy(s.front, app_in_front, ID_SIZE);
	s.covered = covered && !app_in_front[0];
	s.held = pad.buttons & SCE_CTRL_LTRIGGER;
	s.app_alive = alive(s.app);
	s.other_alive = alive(keep.other);
	if (open_result < 0) { keep.asked = s.now - KEEP_AGAIN + 1000; open_result = 0; } // refused: again in a second
	bool was = keep.free;
	if (keep_step(&keep, &s) && !open_ready) {
		sceClibMemcpy(open_id, s.app, ID_SIZE);
		open_play = true;
		__sync_synchronize();
		open_ready = 1;
	}
	if (keep.free != was) log_line("in place of the home screen: %s\n", keep.free ? "the Vita's own is back (L, or the app doesn't stay)" : "the app again");
	home_hide = keep.hide;
}
// Those one can choose, for Settings: everything but Sony's own
static void list_launchers(const Names *list) {
	static char text[LAUNCHERS_MAX * 48], was[LAUNCHERS_MAX * 48];
	int o = 0, count = 0;
	for (int i = 0; i < list->count && count < LAUNCHERS_MAX; i++) {
		const Name *n = &list->list[i];
		if (!n->id[0] || !sceClibMemcmp(n->id, "NPXS", 4) || sceClibStrnlen(n->id, ID_SIZE) != ID_SIZE - 1) continue;
		for (int k = 0; k < ID_SIZE - 1; k++) text[o++] = n->id[k];
		text[o++] = ' ';
		o += utf16_to_8(n->text, n->len, text + o, 36);
		text[o++] = '\n';
		count++;
	}
	int n = read_file(LAUNCHERS_PATH, was, sizeof was);
	if (n != o || sceClibMemcmp(was, text, o)) write_file(LAUNCHERS_PATH, text, o);
	log_line("%d apps to choose from\n", count);
}

static void on_frame(void *arg);
static void our_frame(void) {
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
	in.covered = covered || over_up();
	in.stop = stop_asked;
	if (count++ % 30 == 0) {
		SceDateTime t;
		sceClibMemset(&t, 0, sizeof t);
		if (sceRtcGetCurrentClockLocalTime(&t) >= 0) { in.hour = t.hour; in.minute = t.minute; in.day = t.day; in.month = t.month; in.year = t.year; }
	}
	in.engram = !engram_there ? ENGRAM_NONE : engram_in_time ? ENGRAM_INSIDE : ENGRAM_LOOSE;
	in.engram_places = engram_places;
	if (!stay_out) {
		Input calm = in;
		if (intro_going()) { calm.buttons = 0; calm.ok = calm.back = calm.touch = false; calm.dir = DIR_NONE; calm.stick_l = calm.stick_r = 0; } // they end the animation, and nothing else
		home_frame(&cfg, names, names_gen, &calm);
		over_frame(&cfg, names, names_gen, &calm);
		if (intro_going()) { pad_strip = PAF_DPAD | PAF_CROSS | PAF_CIRCLE | PAF_L | PAF_R; pad_inject = 0; }
		intro_frame(&cfg, &in, sceKernelGetProcessTimeWide() - first_frame < 90 * 1000 * 1000ull);
	}
	if (link_ready) { link_ready = false; int r = sceAppMgrLaunchAppByUri(0x20000, news_link); log_line("news: opened, %08X\n", (unsigned)r); }
	if (open_ready) { sceClibStrncpy(home_open, open_id, ID_SIZE); __sync_synchronize(); open_ready = 0; }
	if (home_open[0]) { open_app(home_open); home_open[0] = 0; }
	if (stop_asked) { paf_buttons(false); paf_every_frame(on_frame, false); finished = 1; }
}
static void on_frame(void *arg) {
	(void)arg;
	if (their_main >= 0) return; // Engram's call makes ours
	home_release();
	our_frame();
}

static void open_page(void) { // on SceShell's main thread, while it starts
	if (home_no_pictures) return;
	char was_so[2] = {'r', '0'}; // 'o': being opened, 'r': let rest; and how many times it went wrong
	if (exists(PAGING_PATH) && read_file(PAGING_PATH, was_so, 2) != 2) { was_so[0] = 'o'; was_so[1] = '0'; }
	if (was_so[0] == 'o') { // the Vita stopped the last time: one start without, and after two times no more
		was_so[0] = 'r';
		was_so[1] = was_so[1] == '0' ? '1' : '2';
		write_file(PAGING_PATH, was_so, 2);
		log_line("page: the last start ended while it was opened (%c), none for this one\n", was_so[1]);
		return;
	}
	if (was_so[1] >= '2') { log_line("page: it stopped two starts, off: delete %s to try again\n", PAGING_PATH); return; }
	was_so[0] = 'o';
	SceIoStat s;
	static uint8_t was[4096];
	bool same = sceIoGetstat(PAGE_PATH, &s) >= 0 && s.st_size == page_rco_size && read_file(PAGE_PATH, (char *)was, sizeof was) == page_rco_size && !sceClibMemcmp(was, page_rco, page_rco_size);
	if (!same) write_file(PAGE_PATH, (const char *)page_rco, page_rco_size);
	write_file(PAGING_PATH, was_so, 2);
	paging = true;
	if (!w_page_open()) { paging = false; sceIoRemove(PAGING_PATH); log_line("page: the styles are drawn on SceShell's own, as in 1.4\n"); }
}
static SceInt32 register_callback(SceUID id, SceInt32 b) {
	if (!started) { meet_engram(); open_page(); }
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
static bool work_ready(void) {
	if (!image_work) image_work = take_memory("rtlivearea_icons", IMAGE_WORK, &image_block);
	if (!image_work) { // no block to be had: what SceShell and Paf share has 2 MB and more
		uint8_t *p = paf_memory(IMAGE_WORK);
		if ((uintptr_t)p >= 0x80000000u && (uintptr_t)p < 0xE0000000u) image_work = p;
		log_line("icons: memory from the shared heap, %d\n", image_work != 0);
	}
	return image_work != 0;
}
static int icon_file(const char *path) { // read into the memory for pictures; its size
	if (!work_ready()) return 0;
	int n = read_file(path, (char *)image_work, 96 * 1024);
	return n > 0 && n < 96 * 1024 ? n : 0;
}
static bool a_picture(void) { // one the home screen waits for
	static int count;
	if (job.state != JOB_ASKED) return false;
	if (!count) write_file(TRYING_PATH, "", 0);
	job.size = 0;
	for (int i = 0; i < 4 && !job.size; i++) { // where app.db says, and the usual places
		static const char *const FROM[4] = {"%s", "ur0:appmeta/%s/icon0.png", "ux0:app/%s/sce_sys/icon0.png", "vs0:app/%s/sce_sys/icon0.png"};
		char path[80];
		sceClibSnprintf(path, sizeof path, FROM[i], i ? job.id : job.path);
		int n = icon_file(path);
		job.size = n ? image_tile(image_work, n, job.shape, job.png) : 0;
	}
	__sync_synchronize();
	job.state = job.size ? JOB_DONE : JOB_FAILED;
	if (++count == 6) sceIoRemove(TRYING_PATH);
	return true;
}
static int from_file(void *file, uint32_t at, void *out, int size) { return sceIoPread(*(SceUID *)file, out, size, at); }
static void a_card(void) { // version, year and description of the app the home screen has chosen, and its large picture
	static uint8_t sfo[4096];
	static char text[1024];
	if (card.state != JOB_ASKED) return;
	char path[80];
	sceClibSnprintf(path, sizeof path, "ur0:appmeta/%s/param.sfo", card.id);
	int size = read_file(path, (char *)sfo, sizeof sfo);
	if (size <= 0) { sceClibSnprintf(path, sizeof path, "ux0:app/%s/sce_sys/param.sfo", card.id); size = read_file(path, (char *)sfo, sizeof sfo); }
	sceClibSnprintf(path, sizeof path, INFO_DIR "/%s.txt", card.id);
	int len = read_file(path, text, sizeof text);
	info_read(&card.info, card.id, sfo, size, text, len);
	card.has_art = false;
	if (card.art && !home_no_pictures) {
		static const char *const FROM[4] = {"ur0:appmeta/%s/pic0.png", "ux0:app/%s/sce_sys/pic0.png", "ur0:appmeta/%s/livearea/contents/bg0.png", "ur0:appmeta/%s/livearea/contents/bg.png"};
		work_ready();
		for (int i = 0; i < 4 && image_work && !card.has_art; i++) {
			sceClibSnprintf(path, sizeof path, FROM[i], card.id);
			SceUID f = sceIoOpen(path, SCE_O_RDONLY, 0);
			if (f < 0) continue;
			card.has_art = image_wide(from_file, &f, image_work, WIDE_W, WIDE_H, card.back, card.px);
			sceIoClose(f);
		}
	}
	__sync_synchronize();
	card.state = JOB_DONE;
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

// For the page in Settings: if the pictures don't come, there is something to read there and to send us
static void tell(void) {
	static Pictures was;
	static uint32_t turn;
	if (turn++ % 20 || !sceClibMemcmp(&was, &pics, sizeof was)) return;
	was = pics;
	char s[200];
	int n = sceClibSnprintf(s, sizeof s, text_language ? "Icone: %d chieste, %d pronte, %d illeggibili, %d senza posto. Memoria %s, %d KB liberi, codice %08X. Versione " RLA_VERSION :
		"Icons: %d asked for, %d ready, %d unreadable, %d without room. Memory %s, %d KB free, code %08X. Version " RLA_VERSION, was.asked, was.made, was.unread, was.no_room,
		was.pool == 1 ? "A" : was.pool == 2 ? "B" : "C", was.free_kb, was.code);
	write_file(STATUS_PATH, s, n);
}

static int worker(SceSize n, void *arg) {
	(void)n; (void)arg;
	bool stable = false;
	uint32_t apps_gen = 0, list_gen = 0;
	for (int i = 0; running && !first_frame && i < 3000; i++) { meet_engram(); sceKernelDelayThread(20 * 1000); } // it may be loaded after us
	for (int tick = 0; running; tick++) {
		if (tick % 5 == 0) meet_xmb();
		if (first_frame) { look_around(); Config now = cfg; keep_look(&now); sys_step(&now, app_in_front); }
		if (intro_sound) { intro_sound = false; sys_chime(cfg.style); }
		a_card();
		tell();
		while (running && a_picture()) { sceKernelDelayThread(2 * 1000); look_around(); }
		if (tick % 5) { for (int i = 0; i < 5 && job.state != JOB_ASKED && card.state != JOB_ASKED; i++) sceKernelDelayThread(20 * 1000); continue; } // the rest every half second
		if (!stable && first_frame && sceKernelGetProcessTimeWide() - first_frame > 30 * 1000 * 1000ull) {
			stable = true;
			sceIoRemove(BOOTING_PATH);
			sceIoRemove(TRYING_PATH);
		}
		if (paging && first_frame && sceKernelGetProcessTimeWide() - first_frame > 8 * 1000 * 1000ull) { paging = false; sceIoRemove(PAGING_PATH); }
		if (first_frame && names && list_gen != names_gen) { list_gen = names_gen; list_launchers((const Names *)names); }
		if (stable && names && apps_gen != names_gen) { apps_gen = names_gen; sony_apps((const Names *)names); }
		if (!open_ready && read_file(OPEN_PATH, open_id, ID_SIZE - 1) == ID_SIZE - 1) {
			sceIoRemove(OPEN_PATH);
			open_id[ID_SIZE - 1] = 0;
			__sync_synchronize();
			open_ready = 1;
		}
		static char text[CONFIG_TEXT], print[CONFIG_TEXT];
		if (home_config_changed) { // SELECT + L / R, or the panel's apps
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
		if ((cfg.style == STYLE_ANDROID || cfg.w1 || cfg.w2 || cfg.w3 || cfg.w4) && tick % 50 == 0) {
			uint64_t most = 0, left = 0;
			battery = scePowerGetBatteryLifePercent();
			charging = scePowerIsBatteryCharging();
			if (sceAppMgrGetDevInfo("ux0:", &most, &left) >= 0) { free_mb = (int)(left >> 20); total_mb = (int)(most >> 20); }
		}
		if (tick % 25 == 0) read_engram();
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

	char version[16] = "";
	int v = read_file(VERSION_PATH, version, sizeof version - 1);
	version[v > 0 ? v : 0] = 0;
	if (sceClibStrcmp(version, RLA_VERSION)) { // another version than the last time: what went wrong then may be mended
		sceIoRemove(PAGING_PATH); sceIoRemove(TRYING_PATH); sceIoRemove(BOOTING_PATH);
		write_file(VERSION_PATH, RLA_VERSION, sizeof RLA_VERSION - 1);
		log_line("a new version: a clean try\n");
	}

	// Two starts in a row that don't reach 30 s of home screen turn the plugin off
	char tries = '0';
	if (read_file(BOOTING_PATH, &tries, 1) != 1 || tries < '0' || tries > '9') tries = '0';
	if (tries >= '2') {
		write_file(DISABLED_PATH, "", 0);
		sceIoRemove(BOOTING_PATH);
		log_line("two starts did not finish: off\n");
		return SCE_KERNEL_START_SUCCESS;
	}
	if (exists(TRYING_PATH) && tries < '1') sceIoRemove(TRYING_PATH); // turned off early, not stopped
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

	sys_start();
	hook = taiHookFunctionImport(&hook_ref, "SceShell", LIB_AVCONFIG, NID_REGISTER_CALLBACK, register_callback);
	if (hook < 0) { log_line("hook: %08X\n", (unsigned)hook); sceIoRemove(BOOTING_PATH); return SCE_KERNEL_START_SUCCESS; }
	meet_engram();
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
	for (int i = 0; sys_busy() && i < 3000; i++) sceKernelDelayThread(20 * 1000);
	if (thread >= 0) { sceKernelWaitThreadEnd(thread, NULL, NULL); sceKernelDeleteThread(thread); }
	if (hook >= 0) taiHookRelease(hook, hook_ref);
	for (int k = 0; k < 2; k++) if (engram_hooks[k] >= 0) taiHookRelease(engram_hooks[k], engram_refs[k]);
	for (int k = 0; k < 4; k++) if (theirs[k].f) { paf_every_frame_with(THEIRS[k], theirs[k].arg, false); paf_every_frame_with(theirs[k].f, theirs[k].arg, true); }
	return SCE_KERNEL_STOP_SUCCESS;
}
