// What lies behind a page of ours, over the theme's wallpaper: a colour, a gradient that Android and PS2 BBN
// have in their own colours, slow lights, and VitaFlix's large picture. Few planes and small pictures.
#include "home.h"

enum { B_FLAT, B_FADE, B_LIGHT, B_ART = B_LIGHT + ORBS, B_COUNT };
static Widget *layer;
static bool failed;
static uint32_t made[B_COUNT]; // what each picture is of
static float shown;
static char art_of[ID_SIZE];
static uint32_t frame;
Card card;

void back_forget(void) {
	layer = 0;
	failed = false;
	shown = 0;
	art_of[0] = 0;
	for (int i = 0; i < B_COUNT; i++) made[i] = 0;
}
void back_ready(Widget *holder) {
	layer = kid(holder, BACK_LAYER);
	if (layer || failed) return;
	layer = w_new(holder, "plane", BACK_LAYER, STYLE_PLANE);
	if (!layer) { failed = true; log_line("no layer for the background\n"); return; }
	w_set_size(layer, 0, 0);
	w_set_pos(layer, 0, 0);
	w_set_alpha(layer, 0);
	w_ghost(layer, true);
	for (int i = 0; i < B_COUNT; i++) {
		Widget *t = w_new(layer, "plane", BACK_ID + (uint32_t)i, STYLE_PLANE);
		if (!t) { failed = true; return; }
		w_set_alpha(t, 0);
		w_ghost(t, true);
	}
}

typedef struct { uint8_t top[3], middle[3], end[3], light[3]; } Look;
static const Look ANDROID[4] = { // the first is not used: the theme's own wallpaper
	{{38, 50, 92}, {74, 66, 128}, {24, 28, 52}, {120, 150, 255}},   // dusk
	{{8, 74, 84}, {16, 112, 104}, {8, 34, 46}, {90, 230, 200}},     // teal
	{{104, 48, 62}, {150, 82, 70}, {44, 24, 46}, {255, 170, 120}},  // coral
	{{0, 0, 0}, {0, 0, 0}, {0, 0, 0}, {0, 0, 0}},                   // black, for the OLED
};
static const Look OSD[4] = {
	{{2, 4, 14}, {20, 34, 84}, {0, 0, 4}, {110, 150, 255}},        // blue
	{{8, 3, 16}, {58, 26, 88}, {2, 0, 6}, {190, 120, 255}},        // violet
	{{2, 10, 10}, {14, 66, 60}, {0, 2, 4}, {90, 230, 190}},        // green
	{{6, 6, 8}, {52, 54, 62}, {2, 2, 3}, {200, 206, 220}},         // grey
};
static const Look BBN[4] = {
	{{6, 14, 48}, {28, 70, 150}, {4, 8, 30}, {130, 190, 255}},      // the blue of the console's start
	{{54, 60, 72}, {150, 160, 176}, {40, 44, 56}, {235, 240, 255}}, // silver
	{{26, 10, 56}, {88, 48, 150}, {14, 6, 34}, {210, 160, 255}},    // violet
	{{0, 0, 0}, {12, 18, 34}, {0, 0, 0}, {90, 130, 200}},           // black
};

static uint32_t sum(const void *p, int n, uint32_t h) { const uint8_t *b = p; while (n--) h = (h ^ *b++) * 16777619u; return h | 1; }
static void fade(Widget *w, const Look *l, bool curve) { // the colours from the top to the end, brighter towards one side
	static uint32_t px[80 * 45];
	uint32_t key = sum(l, sizeof *l, 2166136261u) + curve;
	if (made[B_FADE] == key) return;
	for (int y = 0; y < 45; y++) for (int x = 0; x < 80; x++) {
		float t = (float)y / 44, side = (float)x / 79 - 0.5f, m = curve ? t + 0.22f * fsin(side * 3.1f) : t + side * 0.35f;
		m = m < 0 ? 0 : m > 1 ? 1 : m;
		int v[3];
		for (int k = 0; k < 3; k++) {
			float a = m < 0.5f ? (float)l->top[k] : (float)l->end[k], b = (float)l->middle[k], q = m < 0.5f ? m * 2 : 2 - m * 2;
			q = q * q * (3 - 2 * q);
			v[k] = (int)(a + (b - a) * q);
			if (v[k] > 255) v[k] = 255;
		}
		px[y * 80 + x] = 255u << 24 | (uint32_t)v[2] << 16 | (uint32_t)v[1] << 8 | (uint32_t)v[0];
	}
	if (w_full(w, px, 80, 45)) made[B_FADE] = key;
}
static void light(Widget *w, int i) {
	static uint8_t png[TILE_FILE];
	if (made[B_LIGHT + i]) return;
	if (w_reuse(w, 0x50000u)) { made[B_LIGHT + i] = 1; return; }
	int size = image_light(png);
	if (size && w_keep(w, 0x50000u, png, size)) made[B_LIGHT + i] = 1;
}
static void put(int i, float x, float y, float w, float h, float r, float g, float b, float a) {
	Widget *t = kid(layer, BACK_ID + (uint32_t)i);
	if (!t) return;
	if (a > 0) { w_set_size(t, w, h); w_set_color(t, r, g, b, 1); }
	place_text(t, x, y, 1, a);
}

void back_frame(const Config *c, Widget *holder, bool on, float ox, float oy) {
	(void)holder;
	frame++;
	if (!layer || failed) return;
	on = on && (c->style != STYLE_APP || c->pages == PAGES_APP) && c->style != STYLE_CUSTOM && !(c->style == STYLE_ANDROID && !c->a_back);
	shown += on ? 0.12f : -0.25f;
	shown = shown < 0 ? 0 : shown > 1 ? 1 : shown;
	put_alpha(layer, shown);
	if (!on && shown <= 0) return;
	w_set_pos(layer, ox, oy);
	if (!on) return;
	const Look *l = c->style == STYLE_APP ? &ANDROID[3] : c->style == STYLE_ANDROID ? &ANDROID[c->a_back - 1] : c->style == STYLE_BBN ? &BBN[c->b_color] : c->style == STYLE_OSD ? &OSD[c->o_color] : 0;
	if (!l) { // VitaFlix: nearly black, and the picture goes with it
		put(B_FLAT, 0, 0, 960, 516, 0.078f, 0.078f, 0.078f, 1);
		put(B_FADE, 0, 0, 960, 516, 1, 1, 1, 0);
		for (int i = 0; i < ORBS; i++) put(B_LIGHT + i, 0, 0, 1, 1, 1, 1, 1, 0);
		return;
	}
	put(B_ART, 0, 0, 1, 1, 1, 1, 1, 0);
	put(B_FLAT, 0, 0, 960, 516, (float)l->top[0] / 255, (float)l->top[1] / 255, (float)l->top[2] / 255, 1);
	Widget *f = kid(layer, BACK_ID + B_FADE);
	if (f) fade(f, l, c->style == STYLE_BBN);
	put(B_FADE, 0, 0, 960, 516, 1, 1, 1, made[B_FADE] ? 1 : 0);
	bool lights = l->light[0] && (c->style != STYLE_BBN || c->b_lights);
	for (int i = 0; i < ORBS; i++) {
		static const float X[ORBS] = {-340, -120, 150, 330, 420}, Y[ORBS] = {-150, 170, -90, 120, -200}, SIDE[ORBS] = {420, 260, 520, 300, 220}, A[ORBS] = {0.20f, 0.13f, 0.17f, 0.20f, 0.13f};
		Widget *t = kid(layer, BACK_ID + B_LIGHT + (uint32_t)i);
		if (lights && t) light(t, i);
		float time = (float)(frame % 100000) * 0.004f, still = c->style == STYLE_ANDROID ? 0 : 1; // a phone's wallpaper stays still
		put(B_LIGHT + i, X[i] + still * 70 * fsin(time * (0.5f + 0.13f * (float)i) + (float)i), Y[i] + still * 40 * fsin(time * (0.7f - 0.09f * (float)i) + 2 * (float)i), SIDE[i], SIDE[i],
			(float)l->light[0] / 255, (float)l->light[1] / 255, (float)l->light[2] / 255, lights && made[B_LIGHT + i] ? A[i] : 0);
	}
}

bool back_art(const char *id, float x, float y, float w, float h, float a) {
	if (!layer || failed) return false;
	Widget *t = kid(layer, BACK_ID + B_ART);
	bool same = id && art_of[0];
	for (int i = 0; same && i < ID_SIZE - 1; i++) same = art_of[i] == id[i];
	if (id && !same && card.state == JOB_DONE && card.has_art) {
		bool mine = true;
		for (int i = 0; i < ID_SIZE - 1; i++) mine = mine && card.id[i] == id[i];
		if (mine && t && w_wide(t, card.px, WIDE_W, WIDE_H)) { for (int i = 0; i < ID_SIZE; i++) art_of[i] = id[i]; same = true; }
	}
	put(B_ART, x, y, w, h, 1, 1, 1, same ? a : 0);
	return same;
}
