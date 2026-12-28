// Small widgets in the corners of the Vita's own home screen, which the rows of three bubbles leave free.
// They hang from our page, lie above the bubbles without stopping the finger, and go when anything else comes.
#include "home.h"
#define EACH 3 // a plate and two texts
static Widget *layer;
static bool failed;
static float shown;
static uint32_t written[4][2];
static bool plated[4];
static char *join(char *o, const char *s) { while (*s) *o++ = *s++; *o = 0; return o; }
static uint32_t sum(const char *s) { uint32_t h = 2166136261u; while (*s) h = (h ^ (uint8_t)*s++) * 16777619u; return h | 1; }

static bool make(Widget *root) {
	layer = kid(root, CORNER_LAYER);
	if (layer || failed) return layer != 0;
	layer = w_new(root, "plane", CORNER_LAYER, STYLE_PLANE);
	if (!layer) { failed = true; return false; }
	w_set_size(layer, 0, 0);
	w_set_pos(layer, 0, 0);
	w_set_alpha(layer, 0);
	w_ghost(layer, true);
	for (int i = 0; i < 4 * EACH; i++) {
		Widget *w = w_new(layer, i % EACH ? "text" : "plane", CORNER_ID + (uint32_t)i, i % EACH ? STYLE_CENTRE : STYLE_PLANE);
		if (!w) { failed = true; log_line("no piece %d for the corners\n", i); return false; }
		w_set_alpha(w, 0);
		w_ghost(w, true);
	}
	for (int i = 0; i < 4; i++) { written[i][0] = written[i][1] = 0; plated[i] = false; }
	return true;
}
static void words(int kind, const Input *in, char *a, char *b) {
	static const char *const MONTHS[2][12] = {{"Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"}, {"gen", "feb", "mar", "apr", "mag", "giu", "lug", "ago", "set", "ott", "nov", "dic"}};
	static const char *const DAYS[2][7] = {{"Saturday", "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday"}, {"sabato", "domenica", "lunedì", "martedì", "mercoledì", "giovedì", "venerdì"}};
	int l = text_language ? 1 : 0;
	char *o;
	a[0] = b[0] = 0;
	switch (kind) {
	case CORNER_CLOCK:
		o = digits(a, in->hour, 1);
		digits(join(o, ":"), in->minute, 2);
		break;
	case CORNER_DATE: {
		int m = in->month < 3 ? in->month + 12 : in->month, y = in->month < 3 ? in->year - 1 : in->year; // Zeller
		join(b, DAYS[l][(in->day + 13 * (m + 1) / 5 + y + y / 4 - y / 100 + y / 400) % 7]);
		join(join(digits(a, in->day, 1), " "), MONTHS[l][(in->month + 11) % 12]);
		break;
	}
	case CORNER_BATTERY:
		join(digits(a, in->battery < 0 ? 0 : in->battery, 1), "%");
		join(b, in->charging ? l ? "in carica" : "charging" : l ? "batteria" : "battery");
		break;
	case CORNER_SPACE:
		join(digits(a, in->free_mb / 1024, 1), " GB");
		join(b, l ? "liberi" : "free");
		break;
	}
}
void corners_frame(const Config *c, const Input *in, bool on) {
	const int kind[4] = {c->w1, c->w2, c->w3, c->w4};
	static const float X[4] = {-396, 396, -396, 396}, Y[4] = {158, 158, -150, -150};
	Widget *root = w_page();
	static bool up;
	on = on && (kind[0] || kind[1] || kind[2] || kind[3]);
	if (!root || (!on && !up)) return;
	if (!make(root)) return;
	shown += on ? 0.1f : -0.34f;
	shown = shown < 0 ? 0 : shown > 1 ? 1 : shown;
	for (int i = 0; on && i < 4; i++) {
		Widget *w[EACH];
		for (int k = 0; k < EACH; k++) if (!(w[k] = kid(layer, CORNER_ID + (uint32_t)(i * EACH + k)))) return;
		if (!kind[i]) { for (int k = 0; k < EACH; k++) put_alpha(w[k], 0); continue; }
		if (!plated[i]) plated[i] = dress_in(w[0], SHAPE_PLATE, 0);
		w_set_size(w[0], 148, 104);
		w_set_color(w[0], 0.05f, 0.07f, 0.12f, 1);
		place_text(w[0], X[i], Y[i], 1, plated[i] ? 0.55f : 0);
		char s[2][32];
		words(kind[i], in, s[0], s[1]);
		static const float SCALE[2] = {1.25f, 0.66f};
		for (int k = 0; k < 2; k++) {
			uint32_t key = sum(s[k]);
			if (written[i][k] != key) { write_plain(w[k + 1], s[k], 140 / SCALE[k], 48, 0); written[i][k] = key; }
			place_text(w[k + 1], X[i], Y[i] + (k ? -26.0f : s[1][0] ? 12.0f : 0), SCALE[k], s[k][0] ? k ? 0.8f : 1 : 0);
		}
	}
	put_alpha(root, 1);
	put_alpha(layer, shown);
	up = shown > 0;
	w_page_show(up);
}
