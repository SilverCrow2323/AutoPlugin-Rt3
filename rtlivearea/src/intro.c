// The few seconds a style starts with, once, when the Vita has started: lights and plates of ours that gather into the
// name of the style, over black. Any button or a touch ends it.
#include "home.h"
#define LIGHTS 14
enum { I_BLACK, I_LIGHT, I_WORD = I_LIGHT + LIGHTS, I_COUNT };
static Widget *host;
static int frame = -1; // of the animation; -1 not started, -2 over
static uint32_t pad_was;
bool intro_sound; // for the worker: play now
static float ease(float t) { t = t < 0 ? 0 : t > 1 ? 1 : t; return t * t * (3 - 2 * t); }
static void put(Widget *l, int i, float x, float y, float w, float h, float r, float g, float b, float a) {
	Widget *t = kid(l, INTRO_ID + (uint32_t)i);
	if (!t) return;
	w_set_size(t, w, h);
	w_set_color(t, r, g, b, 1);
	place_text(t, x, y, 1, a);
}
static bool make(Widget *scene, int style) {
	Widget *l = w_new(scene, "plane", INTRO_LAYER, STYLE_PLANE);
	if (!l) return false;
	w_set_size(l, 0, 0);
	w_set_pos(l, 0, 0);
	for (int i = 0; i < I_COUNT; i++) {
		Widget *t = w_new(l, i == I_WORD ? "text" : "plane", INTRO_ID + (uint32_t)i, i == I_WORD ? STYLE_CENTRE : STYLE_PLANE);
		if (!t) return false;
		w_set_alpha(t, 0);
		if (i) w_ghost(t, true);
		if (i == I_WORD) {
			const char *name = STYLE_NAMES[text_language ? 1 : 0][style];
			uint16_t s[24];
			int n = 0;
			while (name[n] && n < 20) n++;
			n = utf8_to_16(name, n, s, 20);
			s[n] = 0;
			w_set_size(t, 600, TALL_CENTRE);
			w_set_text(t, s, n);
		} else dress_in(t, !i || style == STYLE_FLIX ? SHAPE_DOT : style == STYLE_ANDROID ? SHAPE_PLATE : SHAPE_DISC, 0);
	}
	return true;
}
bool intro_going(void) { return frame >= 0; }
void intro_frame(const Config *c, const Input *in, bool fresh_start) {
	Widget *scene = home_host();
	uint32_t pressed = in->buttons & ~pad_was;
	pad_was = in->buttons;
	bool has = c->style == STYLE_ANDROID || c->style == STYLE_FLIX || c->style == STYLE_BBN || c->style == STYLE_OSD;
	if (frame == -2) return;
	if (frame == -1) {
		if (!fresh_start || !c->intro || !c->p_layout || !has || in->stop) { if (!fresh_start || in->stop) frame = -2; return; }
		if (!scene || !home_showing || in->covered) return; // the lock screen is still there
		if (!make(scene, c->style)) { frame = -2; Widget *l = kid(scene, INTRO_LAYER); if (l) w_set_alpha(l, 0); return; }
		host = scene;
		frame = 0;
		intro_sound = true;
	}
	Widget *l = scene == host ? kid(scene, INTRO_LAYER) : 0;
	if (!l) { frame = -2; return; }
	if ((pressed || (in->touch && frame > 20)) && frame < INTRO_END - 24) frame = INTRO_END - 24;
	float t = (float)frame / 60, out = frame > INTRO_END - 24 ? (float)(INTRO_END - frame) / 24 : 1;
	put(l, I_BLACK, 0, 0, 960, 544, 0, 0, 0, 1);
	for (int i = 0; i < LIGHTS; i++) {
		float k = (float)i, u;
		switch (c->style) {
		case STYLE_ANDROID: { // four plates fall into place, one after the other
			static const float C[4][3] = {{0.38f, 0.60f, 1}, {0.30f, 0.80f, 0.65f}, {1, 0.68f, 0.40f}, {0.80f, 0.50f, 0.95f}};
			if (i > 3) break;
			u = ease((t - 0.12f * k) * 1.8f);
			float hop = u < 1 ? 0 : fsin(ease((t - 0.12f * k - 0.56f) * 3) * 3.14159f) * 9;
			put(l, I_LIGHT + i, (i & 1 ? 44.0f : -44.0f), (i > 1 ? 16.0f : 104.0f) + (1 - u) * 260 + hop, 76, 76, C[i][0], C[i][1], C[i][2], u);
			break;
		}
		case STYLE_FLIX: { // bars of light that open like a curtain
			u = ease((t - 0.05f * absf(k - 6.5f)) * 1.3f);
			float h = 40 + 190 * u * (0.55f + 0.45f * fsin(k * 1.9f + t * 2)), red = 0.55f + 0.45f * u;
			put(l, I_LIGHT + i, (k - 6.5f) * (20 + 44 * u), 60, 10 + 22 * u, h, red, 0.10f + 0.04f * k, 0.16f + 0.03f * (13 - k), u * 0.9f * (t > 1.5f ? 1 - ease((t - 1.5f) * 1.6f) * 0.75f : 1));
			break;
		}
		case STYLE_BBN: { // rings that widen, as from a drop
			u = (t * 0.55f - 0.09f * k);
			u = u < 0 ? 0 : u - (float)(int)u;
			float side = 30 + 560 * u;
			put(l, I_LIGHT + i, 0, 60, side, side, 0.35f, 0.62f, 1, t * 0.55f > 0.09f * k ? (1 - u) * (1 - u) * 0.22f : 0);
			break;
		}
		default: { // OSD: far lights come together on a circle that turns
			u = ease(t / 1.7f);
			float turn = k * 0.4488f + t * (0.5f + 0.5f * u), far = 430 - 310 * u + (1 - u) * 60 * fsin(k * 2.4f);
			float side = 12 + 10 * u + 3 * fsin(t * 4 + k);
			put(l, I_LIGHT + i, fsin(turn + 1.5708f) * far, 60 + fsin(turn) * far * (0.35f + 0.65f * u), side, side, 0.45f + 0.35f * u, 0.65f + 0.2f * u, 1, ease(t * 1.2f) * (0.35f + 0.55f * u));
		}
		}
	}
	Widget *w = kid(l, INTRO_ID + I_WORD);
	if (w) { w_set_color(w, 1, 1, 1, 1); place_text(w, 0, -140 - 14 * (1 - ease((t - 0.9f) * 1.6f)), 1.7f, ease((t - 0.9f) * 1.6f)); }
	put_alpha(l, out < 0 ? 0 : out);
	if (++frame > INTRO_END) { put_alpha(l, 0); for (int i = 0; i < I_COUNT; i++) { Widget *p = kid(l, INTRO_ID + (uint32_t)i); if (p) put_alpha(p, 0); } w_ghost(kid(l, INTRO_ID), true); frame = -2; }
}
