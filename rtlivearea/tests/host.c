// A home screen on a PC: just enough of Paf's widgets for home.c. Used by test_rtlivearea.py.
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "../src/rla.h"
struct Widget { uint32_t id, style; int events, focus_on; void *pic, *px; int wide, font, ghost; float pos[4], scale[4], size[4], rot[4], alpha; int visible, busy, n, freed, focused; float color[4]; Widget *up, *kids[600]; uint16_t text[160]; int len; };
static Widget *root;
int touched_freed, texts_set;
char log_text[20000];
static Widget *ok(Widget *w) { if (w->freed) touched_freed++; return w; }
Widget *h_new(Widget *up, uint32_t id, float x, float y, float size) {
	Widget *w = calloc(1, sizeof *w);
	w->events = 7; w->focus_on = 1; w->id = id; w->pos[0] = x; w->pos[1] = y; w->size[0] = w->size[1] = size;
	w->scale[0] = w->scale[1] = w->scale[2] = w->alpha = 1; w->visible = 1; for (int i = 0; i < 4; i++) w->color[i] = 1; w->up = up;
	if (up) up->kids[up->n++] = w;
	return w;
}
void h_root(Widget *w) { root = w; }
void h_free(Widget *w) { Widget *u = w->up; for (int i = 0; i < u->n; i++) if (u->kids[i] == w) { memmove(u->kids + i, u->kids + i + 1, (u->n - i - 1) * sizeof(Widget *)); u->n--; } w->freed = 1; }
void h_pos(Widget *w, float x, float y) { w->pos[0] = x; w->pos[1] = y; }
void h_scale(Widget *w, float s) { w->scale[0] = w->scale[1] = s; }
void h_busy(Widget *w, int b) { w->busy = b; }
void h_visible(Widget *w, int v) { w->visible = v; }
float h_get(Widget *w, int k) { return k == 0 ? w->pos[0] : k == 1 ? w->pos[1] : k == 2 ? w->scale[0] : k == 3 ? w->alpha : k == 4 ? w->size[0] : k == 5 ? (float)w->n : k == 12 ? w->size[1] : k == 13 ? w->rot[1] : w->color[k - 6]; }
void h_focus(Widget *w, int f) { w->focused = f; }
void h_size(Widget *w, float x, float y) { w->size[0] = x; w->size[1] = y; }
Widget *h_kid(Widget *w, int i) { return i < w->n ? w->kids[i] : 0; }
uint32_t h_id(Widget *w) { return w->id; }
int h_text(Widget *w, uint16_t *out) { memcpy(out, w->text, w->len * 2); return w->len; }

Widget *w_home(void) { return root; }
static Widget *page; int page_on, page_turns; // our own page, if the test gives one
void h_page(Widget *w) { page = w; }
Widget *w_page(void) { return page; }
void w_page_show(bool on) { page_turns += on != page_on; page_on = on; }
void w_away(Widget *w, bool away) { ok(w)->visible = !away; for (int i = 0; i < w->n; i++) w->kids[i]->focus_on = !away; }
bool h_on_page(Widget *w) { for (; w; w = w->up) if (w == page) return true; return false; }
static Widget *menu; int asks[64][2], ask_n;
void h_menu(Widget *w) { menu = w; }
Widget *w_quick(void) { return menu; }
Widget *w_new_quick(Widget *p, const char *type, uint32_t id, uint32_t style) { return w_new(p, type, id, style); }
void sys_ask(int what, int value) { if (ask_n < 64) { asks[ask_n][0] = what; asks[ask_n++][1] = value; } }
Widget *w_child(Widget *w, int i) { return i >= 0 && i < ok(w)->n ? w->kids[i] : 0; }
Widget *w_parent(Widget *w) { return ok(w)->up; }
int w_count(Widget *w) { return ok(w)->n; }
uint32_t w_id(Widget *w) { return ok(w)->id; }
bool w_visible(Widget *w) { return ok(w)->visible && w->alpha > 0.02f; }
bool w_focused(Widget *w) { return ok(w)->focused; }
float w_alpha(Widget *w) { return ok(w)->alpha; }
void w_focus_on(Widget *w, bool on) { ok(w)->focus_on = on; }
bool w_focus_is_on(Widget *w) { return ok(w)->focus_on; }
uint32_t w_deaf(Widget *w) { uint32_t h = ok(w)->events; w->events = 0; return h; }
void w_hear(Widget *w, uint32_t had) { ok(w)->events |= had; }
int overlay, pictures;
int overlay_always; // counted as never there, once told
bool w_overlay(void) { return overlay && !overlay_always; }
void w_overlay_none(void) { overlay_always = 1; }
static bool h_set_wide(Widget *w, const uint16_t *px, int width, int height) { ok(w); free(w->px); w->px = memcpy(malloc((size_t)(width * height) * 2), px, (size_t)(width * height) * 2); w->wide = width << 16 | height; return true; }
int h_wide(Widget *w) { return w->wide; }
void *h_px(Widget *w) { return w->px; }
uint32_t h_style(Widget *w) { return w->style; }
const void *h_card(void) { return &card; }
int h_font(Widget *w) { return w->font; }
void w_font(Widget *w, int family, int len) { (void)len; ok(w)->font = family; }
bool w_picture(Widget *w, const uint8_t *png, int size) { ok(w); if (png && (size < 100 || png[1] != 'P')) return false; pictures += (png != 0) - (w->pic != 0); free(w->pic); w->pic = png ? memcpy(malloc(TILE_FILE + 64 > size ? TILE_FILE + 64 : size), png, size) : 0; return true; }
void *h_pic(Widget *w) { return w->pic; }
// Pictures many planes share, in the 90 KB there are: `h_room` is what is left of them
static struct { uint32_t key; uint8_t png[TILE_FILE + 64]; int size, cost; } kept[40];
int h_room = 1 << 30;
void w_ghost(Widget *w, bool on) { ok(w)->ghost = on; if (on) w->events = 0; }
int h_ghost(Widget *w) { return w->ghost; }
bool w_reuse(Widget *w, uint32_t key) { for (int i = 0; i < 40; i++) if (kept[i].key == key) return w_picture(w, kept[i].size ? kept[i].png : 0, kept[i].size); return false; }
bool w_keep(Widget *w, uint32_t key, const uint8_t *png, int size) {
	int cost = png ? (int)(png[18] << 8 | png[19]) * (png[22] << 8 | png[23]) * 4 : 64, i = 0;
	while (i < 39 && kept[i].key) i++;
	if (cost > h_room || !w_picture(w, png, size)) return false;
	h_room -= cost; kept[i].key = key; kept[i].size = size; kept[i].cost = cost;
	if (png) memcpy(kept[i].png, png, (size_t)size);
	return true;
}
int h_kept(void) { int n = 0; for (int i = 0; i < 40; i++) n += kept[i].cost; return n; }
bool w_full(Widget *w, const uint32_t *px, int width, int height) {
	uint16_t *o = malloc((size_t)(width * height) * 2);
	for (int i = 0; i < width * height; i++) o[i] = (uint16_t)((px[i] >> 19 & 31) << 11 | (px[i] >> 10 & 63) << 5 | (px[i] >> 3 & 31));
	bool r = h_set_wide(w, o, width, height); free(o); return r;
}
int h_state(Widget *w, int k) { return k == 0 ? w->events : k == 1 ? w->focus_on : k == 2 ? 0 : k == 3 ? w->pic != 0 : k == 5 ? w->visible : w->focused; }
// Paf's search as it seems to be: the nearest that lies wholly beyond the selected one, by sizes without their scale
static void collect(Widget *w, float x, float y, Widget **out, float (*at)[2], int *n) {
	x += w->pos[0]; y += w->pos[1];
	if ((int)w->size[0] == 138 && w->focus_on) { out[*n] = w; at[*n][0] = x; at[(*n)++][1] = y; }
	for (int i = 0; i < w->n; i++) collect(w->kids[i], x, y, out, at, n);
}
// Engram 2.1's way with a bubble, on a page that scrolls (animate) and on one that has come to rest (settle)
static struct { Widget *w; float base[3], last[3], turn; bool modified; } marks[700]; static int mark_count;
int engram_effect;
static bool alike(float a, float b) { return a - b < 0.001f && b - a < 0.001f; }
void h_engram(Widget *own, float d) {
	for (int b = 0; engram_effect && b < own->n; b++) {
		Widget *w = own->kids[b]; int k = 0;
		if ((int)w->size[0] != 138) continue;
		while (k < mark_count && marks[k].w != w) k++;
		if (k == mark_count) marks[mark_count++].w = w;
		float *base = marks[k].base, *last = marks[k].last;
		bool still = alike(w->pos[0], last[0]) && alike(w->pos[1], last[1]), sized = alike(w->scale[0], last[2]);
		if ((d > -0.5f && d < 0.5f) || d > 511 || d < -511) {
			if (marks[k].modified && still) h_pos(w, base[0], base[1]);
			if (marks[k].modified && sized) h_scale(w, base[2]);
			if (marks[k].modified) { w->rot[1] = 0; w->color[3] = 1; }
			marks[k].modified = false;
			continue;
		}
		if (!marks[k].modified || !still) { base[0] = w->pos[0]; base[1] = w->pos[1]; }
		if (!marks[k].modified || !sized) base[2] = w->scale[0] >= 0.95f && w->scale[0] <= 1.03f ? w->scale[0] : 1;
		float p = d / 512, x = base[0], y = base[1] + d, g = 1;
		if (engram_effect == 1) { g = 1 - 0.5f * (p < 0 ? -p : p); x *= g; y *= g; w->rot[1] = p; }          // shrinks towards the middle, turning
		else { x += p * 100 * (1 + (int)(base[1] + 300) % 5); w->color[3] = 1 - 0.6f * (p < 0 ? -p : p); }   // by the place it finds the bubble in
		h_pos(w, x, y - d); h_scale(w, base[2] * g);
		last[0] = w->pos[0]; last[1] = w->pos[1]; last[2] = w->scale[0]; marks[k].modified = true;
	}
}
void h_paf(void) { // one frame of Paf's, with the buttons it is let to see
	static uint32_t was;
	uint32_t now = pad_inject, press = now & ~was;
	was = now;
	for (int d = 0; d < 4; d++) {
		if (!(press >> d & 1)) continue;
		static Widget *w[700]; static float at[700][2];
		int n = 0, cur = -1, best = -1; float least = 1e9f;
		collect(root, 0, 0, w, at, &n);
		for (int i = 0; i < n; i++) if (w[i]->focused) cur = i;
		for (int i = 0; i < n && cur >= 0; i++) {
			float dx = at[i][0] - at[cur][0], dy = at[i][1] - at[cur][1], along = d == 0 ? dy : d == 1 ? -dy : d == 2 ? -dx : dx, side = d < 2 ? dx : dy;
			if (i == cur || along < 138 || (side < 0 ? -side : side) > along) continue;
			if (along + 2 * (side < 0 ? -side : side) < least) { least = along + 2 * (side < 0 ? -side : side); best = i; }
		}
		if (best >= 0) { w[cur]->focused = 0; w[best]->focused = 1; }
	}
}
bool h_job(void) { // the worker's part
	static uint8_t work[IMAGE_WORK];
	if (job.state != JOB_ASKED) return false;
	FILE *f = fopen(job.path, "rb"); int n = f ? (int)fread(work, 1, 96 * 1024, f) : 0; if (f) fclose(f);
	job.size = n ? image_tile(work, n, job.shape, job.png) : 0; job.state = job.size ? JOB_DONE : JOB_FAILED; return true;
}
void w_set_color(Widget *w, float r, float g, float b, float a) { ok(w)->color[0] = r; w->color[1] = g; w->color[2] = b; w->color[3] = a; }
const float *w_pos(Widget *w) { return ok(w)->pos; }
const float *w_scale(Widget *w) { return ok(w)->scale; }
const float *w_rot(Widget *w) { return ok(w)->rot; }
void w_set_rot(Widget *w, const float *r) { memcpy(ok(w)->rot, r, sizeof w->rot); }
void h_turn(Widget *w, float a) { w->rot[1] = a; }
const float *w_size(Widget *w) { return ok(w)->size; }
uint32_t w_busy(Widget *w) { return ok(w)->busy; }
void w_set_pos(Widget *w, float x, float y) { h_pos(ok(w), x, y); }
void w_set_scale(Widget *w, float x, float y) { ok(w)->scale[0] = x; w->scale[1] = y; }
void w_set_size(Widget *w, float x, float y) { ok(w)->size[0] = x; w->size[1] = y; }
void w_set_alpha(Widget *w, float a) { ok(w)->alpha = a; }
void w_set_text(Widget *w, const uint16_t *t, int len) { memcpy(ok(w)->text, t, len * 2); w->len = len; texts_set++; }
Widget *w_new(Widget *p, const char *type, uint32_t id, uint32_t style) { (void)type; Widget *w = h_new(ok(p), id, 0, 0, 10); w->style = style; return w; }
void *paf_memory(unsigned n) { return malloc(n); }
void log_line(const char *f, ...) { va_list a; va_start(a, f); size_t n = strlen(log_text); vsnprintf(log_text + n, sizeof log_text - n, f, a); va_end(a); }

static int read_at(void *f, uint32_t off, void *out, int size) { if (fseek(f, off, SEEK_SET)) return -1; return (int)fread(out, 1, size, f); }
bool h_load(Names *n, const char *path) { FILE *f = fopen(path, "rb"); if (!f) return false; bool r = names_load(n, read_at, f); fclose(f); return r; }
