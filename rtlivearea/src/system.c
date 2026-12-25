// What the panel and Vita Discover ask of the Vita. Never on Paf's thread: the worker does it, ten times a
// second, and the news have a thread of their own while they are read.
#include <psp2/appmgr.h>
#include <psp2/audioout.h>
#include <psp2/avconfig.h>
#include <psp2/io/fcntl.h>
#include <psp2/kernel/clib.h>
#include <psp2/kernel/processmgr.h>
#include <psp2/kernel/threadmgr.h>
#include <psp2/libssl.h>
#include <psp2/net/http.h>
#include <psp2/net/netctl.h>
#include <psp2/power.h>
#include <psp2/registrymgr.h>
#include <psp2/sysmodule.h>
#include <taihen.h>
#include "vita.h"

int sceHttpsDisableOption2(int id, unsigned int flags); // like sceHttpsDisableOption, but for one template

int sceAVConfigWriteRegSystemVol(void);

volatile bool link_ready; // main.c opens it
static volatile struct { int what, value; } asked[16];
static volatile unsigned asked_in, asked_out;
void sys_ask(int what, int value) { // from Paf's thread
	if (asked_in - asked_out >= 16) return;
	asked[asked_in % 16].what = what;
	asked[asked_in % 16].value = value;
	__sync_synchronize();
	asked_in++;
}

// ---- music: SceShell's own service, with the ids and layouts of GrapheneCt's libShellAudio, as Engram (MIT) uses it ----
typedef struct { const void *p[4][2]; } Args;
typedef int (*Invoke)(void *obj, int method, Args *in, int in_count, int *result, Args *out, int out_count);
static const int CLIENT[3] = {0, 1, 8};
static void *service(Invoke *call) {
	static void *(*get)(void);
	static int tries;
	if (!get) {
		uintptr_t f = 0;
		if (tries >= 3) return 0;
		tries++;
		if (taiGetModuleExportFunc("SceShellSvc", 0x773242C7, 0xB31E7F1C, &f) < 0 && taiGetModuleExportFunc("SceShellUtil", 0x773242C7, 0xB31E7F1C, &f) < 0) { log_line("music: no service\n"); return 0; }
		get = (void *(*)(void))f;
	}
	void *obj = get();
	if (obj) *call = (*(Invoke **)obj)[5];
	return obj;
}
static int music_ask(int method, void *out, unsigned size) {
	Invoke call;
	void *obj = service(&call);
	if (!obj) return -1;
	Args in, o;
	int result = 0;
	sceClibMemset(&in, 0, sizeof in);
	sceClibMemset(&o, 0, sizeof o);
	in.p[0][0] = CLIENT; in.p[0][1] = (const void *)sizeof CLIENT;
	o.p[0][0] = out; o.p[0][1] = (const void *)(uintptr_t)size;
	int r = call(obj, method, &in, 1, &result, &o, 1);
	return r ? r : result;
}
static void music_do(int event) { // 1 play, 2 pause, 3 next, 4 back
	Invoke call;
	void *obj = service(&call);
	if (!obj) return;
	const int command[2] = {event, 0};
	Args in;
	int result = 0;
	sceClibMemset(&in, 0, sizeof in);
	in.p[0][0] = command; in.p[0][1] = (const void *)sizeof command;
	in.p[1][0] = CLIENT; in.p[1][1] = (const void *)sizeof CLIENT;
	call(obj, 0x30006, &in, 2, &result, 0, 0);
}
static void music_look(void) {
	static uint8_t status[0x70] __attribute__((aligned(8))), info[0x1810] __attribute__((aligned(8)));
	sceClibMemset(status, 0, sizeof status);
	if (music_ask(0x30007, status, sizeof status) < 0) { sys.track = sys.playing = false; return; }
	sys.playing = *(int *)(status + 0x10) == 1;
	sceClibMemset(info, 0, sizeof info);
	bool ok = music_ask(0x3001B, info, sizeof info) >= 0;
	info[0xC + 62] = info[0x100C + 62] = 0;
	sceClibStrncpy(sys.title, (char *)info + 0xC, sizeof sys.title - 1);
	sceClibStrncpy(sys.artist, (char *)info + 0x100C, sizeof sys.artist - 1);
	sys.track = ok && sys.title[0];
}

// ---- news ----
#define NEWS_TRYING DIR "/trying-news" // there while they are read: found at a start, the news stay off until asked again
static volatile bool reading, here; // here: only what AutoPlugin Rt has downloaded

static Config feeds_config;
static char page[72 * 1024];

static int fetch(int template, const char *url, bool *tls) { // bytes in page, or below zero
	int c = sceHttpCreateConnectionWithURL(template, url, 0), r = -1, n = -1, code = 0;
	if (c < 0) return c;
	r = sceHttpCreateRequestWithURL(c, SCE_HTTP_METHOD_GET, url, 0);
	if (r >= 0) {
		n = sceHttpSendRequest(r, 0, 0);
		if (n >= 0) n = sceHttpGetStatusCode(r, &code);
		if (n >= 0 && code != 200) n = -code;
		if (n >= 0) {
			int got;
			for (n = 0; n < (int)sizeof page - 1 && (got = sceHttpReadData(r, page + n, sizeof page - 1 - n)) > 0;) n += got; // the latest come first: what doesn't fit isn't missed
		} else if ((unsigned)n == 0x80431075u || ((unsigned)n & 0xFFFFF000u) == 0x80435000u) *tls = true;
		sceHttpDeleteRequest(r);
	} else n = r;
	sceHttpDeleteConnection(c);
	return n;
}
// What AutoPlugin Rt has downloaded for us, when the Vita itself can't
static int fetched(const char *name) {
	char path[96];
	int o = sceClibSnprintf(path, sizeof path, DIR "/feeds/");
	for (int i = 0; name[i] && o < 90; i++) path[o++] = (name[i] >= '0' && name[i] <= '9') || (name[i] >= 'A' && name[i] <= 'Z') || (name[i] >= 'a' && name[i] <= 'z') ? name[i] : '_';
	sceClibStrncpy(path + o, ".xml", 5);
	return read_file(path, page, sizeof page - 1);
}
static int news_thread(SceSize size, void *arg) {
	(void)size; (void)arg;
	static Feed feed[FEEDS + FEEDS_OWN];
	static News fresh;
	static char own[2048];
	int len = read_file(FEEDS_PATH, own, sizeof own), net = 0, state = NEWS_FAILED;
	int count = news_feeds(&feeds_config, own, len > 0 ? len : 0, feed);
	bool tls = false;
	fresh = (News){0};
	if (here) sceIoRemove(FEEDS_NEW);
	if (!count) state = NEWS_NO_FEEDS;
	else if (here || sceNetCtlInetGetState(&net) < 0 || net != 3) {
		state = here ? NEWS_IDLE : NEWS_NO_NET;
		for (int i = 0; i < count; i++) { int n = fetched(feed[i].name); if (n > 0) news_parse(&fresh, page, n, feed[i].name); }
		if (fresh.count) state = NEWS_IDLE;
	}
	else {
		write_file(NEWS_TRYING, "", 0);
		int m = sceSysmoduleLoadModule(SCE_SYSMODULE_HTTPS), s = sceSslInit(256 * 1024), h = sceHttpInit(64 * 1024); // SceShell may have them up already
		int t = sceHttpCreateTemplate("Mozilla/5.0 (PlayStation Vita) VitaDiscover/" RLA_VERSION, SCE_HTTP_VERSION_1_1, SCE_TRUE);
		log_line("news: %d sources, modules %08X %08X %08X, template %08X\n", count, (unsigned)m, (unsigned)s, (unsigned)h, (unsigned)t);
		if (t >= 0) {
			sceHttpSetResolveTimeOut(t, 5 * 1000 * 1000);
			sceHttpSetConnectTimeOut(t, 8 * 1000 * 1000);
			sceHttpSetSendTimeOut(t, 8 * 1000 * 1000);
			sceHttpSetRecvTimeOut(t, 8 * 1000 * 1000);
			// Public pages: the Vita's list of authorities is from years ago, so who signed them is not asked. For
			// these requests only: the rest of the system goes on asking
			int v = sceHttpsDisableOption2(t, SCE_HTTPS_FLAG_SERVER_VERIFY | SCE_HTTPS_FLAG_KNOWN_CA_CHECK | SCE_HTTPS_FLAG_NOT_AFTER_CHECK | SCE_HTTPS_FLAG_NOT_BEFORE_CHECK);
			if (v < 0) log_line("news: signatures still asked for, %08X\n", (unsigned)v);
			for (int i = 0; i < count; i++) {
				int n = fetch(t, feed[i].url, &tls);
				log_line("news: %s %d (%08X)\n", feed[i].name, n, (unsigned)n);
				if (n <= 0 && feed[i].url[4] == 's') { // the same page without the lock, where there is one
					static char plain[160];
					bool no = false;
					sceClibStrncpy(plain, "http", 5);
					sceClibStrncpy(plain + 4, feed[i].url + 5, sizeof plain - 5);
					n = fetch(t, plain, &no);
					log_line("news: %s without TLS %d (%08X)\n", feed[i].name, n, (unsigned)n);
				}
				if (n <= 0) { news_code = n; n = fetched(feed[i].name); }
				if (n > 0) news_parse(&fresh, page, n, feed[i].name);
			}
			sceHttpDeleteTemplate(t);
		}
		sceIoRemove(NEWS_TRYING);
		if (fresh.count) state = NEWS_IDLE; else if (tls) state = NEWS_NO_TLS;
	}
	if (fresh.count) {
		news_ready = fresh;
		__sync_synchronize();
		news_gen++;
		write_file(NEWS_PATH, (const char *)&news_ready, sizeof news_ready);
	}
	news_state = state;
	reading = false;
	return sceKernelExitDeleteThread(0);
}
static void news_start(const Config *c, bool from_files) {
	if (reading) return;
	reading = true;
	here = from_files;
	feeds_config = *c;
	news_state = NEWS_BUSY;
	news_code = 0;
	SceUID t = sceKernelCreateThread("rtlivearea_news", news_thread, 0xB0, 0x10000, 0, 0, NULL);
	if (t < 0 || sceKernelStartThread(t, 0, NULL) < 0) { reading = false; news_state = NEWS_FAILED; log_line("news: no thread %08X\n", (unsigned)t); }
}
// The port is there only while the sound plays, so that SceShell and the apps find theirs free
static volatile bool ringing, sound_stop;
static int chime_style;
static int chime_thread(SceSize n, void *arg) {
	(void)n; (void)arg;
	static int16_t wave[2][512 * 2];
	int port = sceAudioOutOpenPort(SCE_AUDIO_OUT_PORT_TYPE_MAIN, 512, 48000, SCE_AUDIO_OUT_MODE_STEREO);
	if (port < 0) port = sceAudioOutOpenPort(SCE_AUDIO_OUT_PORT_TYPE_BGM, 512, 48000, SCE_AUDIO_OUT_MODE_STEREO);
	log_line("start sound: %08X\n", (unsigned)port);
	if (port >= 0) {
		for (uint32_t at = 0, k = 0; !sound_stop && chime(chime_style, at, wave[k], 512); at += 512, k ^= 1) if (sceAudioOutOutput(port, wave[k]) < 0) break;
		sceAudioOutOutput(port, NULL);
		sceAudioOutReleasePort(port);
	}
	ringing = false;
	return sceKernelExitDeleteThread(0);
}
void sys_chime(int style) {
	if (ringing) return;
	ringing = true;
	chime_style = style;
	SceUID t = sceKernelCreateThread("rtlivearea_chime", chime_thread, 0x60, 0x2000, 0, 0, NULL);
	if (t < 0 || sceKernelStartThread(t, 0, NULL) < 0) ringing = false;
}

void sys_start(void) { // the news of the last time, whole ones only
	News *n = &news_ready;
	bool stuck = exists(NEWS_TRYING);
	if (stuck) { sceIoRemove(NEWS_TRYING); news_state = NEWS_BLOCKED; log_line("news: the last start ended while reading them\n"); }
	if (read_file(NEWS_PATH, (char *)n, sizeof *n) != sizeof *n || n->magic != NEWS_MAGIC || n->count < 1 || n->count > NEWS_MAX) { sceClibMemset(n, 0, sizeof *n); return; }
	for (int i = 0; i < NEWS_MAX; i++) { Article *a = &n->a[i]; a->title[sizeof a->title - 1] = a->text[sizeof a->text - 1] = a->link[sizeof a->link - 1] = a->source[sizeof a->source - 1] = 0; }
	news_gen++;
}
bool sys_busy(void) { sound_stop = true; return reading || ringing; } // asked only by module_stop

// ---- once every 100 ms ----
#define DARK 21
#define LIT 65536
void sys_step(const Config *c, const char *front) {
	static bool was_up;
	static int quiet, turn, look, keep = -1;
	bool up = over_up();
	while (asked_out != asked_in) {
		int what = asked[asked_out % 16].what, v = asked[asked_out % 16].value;
		__sync_synchronize();
		asked_out++;
		quiet = 0;
		switch (what) {
		case ASK_BRIGHT:
			if (v > 100) sceAVConfigSetDisplayBrightness(LIT); // the torch: not to be remembered
			else { keep = DARK + (LIT - DARK) * v / 100; sceAVConfigSetDisplayBrightness(keep); }
			break;
		case ASK_VOLUME: sceAVConfigSetSystemVol(v); sceAVConfigWriteRegSystemVol(); break;
		case ASK_PLAY: music_do(v ? 1 : 2); break;
		case ASK_NEXT: music_do(3); break;
		case ASK_PREV: music_do(4); break;
		case ASK_AWAKE: break; // sys.awake itself
		case ASK_SLEEP: sceKernelDelayThread(400 * 1000); scePowerRequestSuspend(); break;
		case ASK_RESTART: scePowerRequestColdReset(); break;
		case ASK_OFF: scePowerRequestStandby(); break;
		case ASK_NEWS: news_start(c, false); break;
		case ASK_LINK: link_ready = true; break;
		}
	}
	if (sys.awake && turn++ % 50 == 0) sceKernelPowerTick(SCE_KERNEL_POWER_TICK_DEFAULT);
	if (look++ % 50 == 49 && c->news && !front[0] && !reading && exists(FEEDS_NEW)) news_start(c, true);
	if (quiet < 1000) quiet++;
	if (keep >= 0 && quiet == 8) { sceRegMgrSetKeyInt("/CONFIG/DISPLAY", "brightness", keep); keep = -1; } // where Sony's own slider reads it
	if (!up) { was_up = false; return; }
	if (was_up && (quiet < 12 || quiet % 10)) return; // once a second, and not while a slider moves
	was_up = true;
	int v = 0;
	if (sceRegMgrGetKeyInt("/CONFIG/DISPLAY", "brightness", &v) >= 0 && v > 0) sys.bright = v >= LIT ? 100 : v <= DARK ? 0 : ((v - DARK) * 100 + (LIT - DARK) / 2) / (LIT - DARK);
	if (sceAVConfigGetSystemVol(&v) >= 0) sys.volume = v;
	sys.battery = scePowerGetBatteryLifePercent();
	sys.charging = scePowerIsBatteryCharging();
	sceClibStrncpy(sys.game, front, ID_SIZE - 1);
	SceNetCtlInfo info;
	int net = 0;
	sceClibMemset(&info, 0, sizeof info);
	if (sceNetCtlInetGetState(&net) >= 0 && net == 3 && sceNetCtlInetGetInfo(SCE_NETCTL_INFO_GET_IP_ADDRESS, &info) >= 0) sceClibStrncpy(sys.ip, info.ip_address, sizeof sys.ip - 1);
	else sys.ip[0] = 0;
	if (c->music) music_look();
}
