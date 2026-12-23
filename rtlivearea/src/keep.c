// An app in place of the home screen. SceShell can't be left out: it is what opens apps, and holds Wi-Fi, sound, notices
// and the PS menu. So it stays underneath, black, and the chosen app is opened as soon as it can be, and again each time
// the home screen would come back. This file only decides; main.c looks and opens. It also builds on a PC (tests/).
#include "rla.h"
static bool same(const char *a, const char *b) { int i = 0; while (i < ID_SIZE - 1 && a[i] && a[i] == b[i]) i++; return i == ID_SIZE - 1 || a[i] == b[i]; }
static void copy(char *to, const char *from) { for (int i = 0; i < ID_SIZE; i++) to[i] = i < ID_SIZE - 1 ? from[i] : 0; }
static bool sony(const char *id) { return id[0] == 'N' && id[1] == 'P' && id[2] == 'X' && id[3] == 'S'; }

void keep_forget(Keep *k) { *k = (Keep){.hide = true}; }
// Called every 0.1 s or so. Returns true when the app is to be opened now
bool keep_step(Keep *k, const Seen *s) {
	if (!same(k->app, s->app)) { keep_forget(k); copy(k->app, s->app); }
	if (!s->app[0]) { k->hide = false; return false; }
	if (s->front[0]) {
		if (same(s->front, s->app)) {
			if (!k->in_front) k->front_since = s->now;
			if (s->now - k->front_since > KEEP_GOOD) k->tries = k->falls = 0;
			k->in_front = true;
			k->free = false;
			k->asked = 0;
			k->other[0] = 0;
		} else {
			k->in_front = false;
			if (!sony(s->front)) copy(k->other, s->front);
		}
		k->was_app = same(s->front, s->app);
		k->home_since = 0;
		k->hide = !k->free;
		return false;
	}
	if (s->covered) { k->home_since = 0; return false; } // lock screen, quick menu, a dialog
	if (!k->home_since) {
		k->home_since = s->now ? s->now : 1;
		// Closed by itself soon after it was opened: three times in a row and it is left alone
		if (k->was_app && !s->app_alive && s->now - k->front_since < KEEP_GOOD && ++k->falls >= 3) k->free = true;
	}
	k->in_front = false;
	if (s->held) k->free = true; // L: Sony's home screen, until the app is opened again by hand
	bool game = k->other[0] && s->other_alive; // it is only paused: its page is needed, to go back to it or to close it
	k->hide = !k->free && !game;
	if (k->free || game) return false;
	uint32_t quiet = s->now - k->home_since;
	if (!k->opened && quiet < KEEP_FIRST) return false;            // the shell has just started
	if (k->was_app && !s->app_alive && quiet < KEEP_LAUNCH) return false; // it may have closed to start a game
	if (quiet < KEEP_CALM) return false;
	if (k->asked && s->now - k->asked < KEEP_AGAIN) return false;
	if (k->tries++ >= 5) { k->free = true; k->hide = false; return false; } // it doesn't open
	k->asked = s->now ? s->now : 1;
	k->opened = true;
	return true;
}
