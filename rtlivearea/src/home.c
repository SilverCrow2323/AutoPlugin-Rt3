// Moves the bubbles of the page on screen to where the view wants them, and writes the texts.
//
// SceShell keeps every bubble on its own grid and stays in charge of it: what opens, folders, edit
// mode, order, saving, and which bubble the buttons have selected. We only move, scale and dim the
// widgets, each frame, and put them back when SceShell animates them, in edit mode and when the page
// leaves the screen. The idea, the ids of the widgets and the traps are Engram's (badmanwazzy37,
// MIT), see the README.
#include "rla.h"

#define SCROLL_BOX 0x0E61B084u // its first child holds the pages, 512 px apart
#define BUBBLES 0xC6063E76u    // the parent of a page's bubbles, also in an open folder
#define PAGE_DOTS 0x39BDA15Fu
#define LAYER_ID 0x524C4131u // ours
#define TEXT_ID 0x524C4200u
#define STYLE_PLANE 0x03C69492u  // styles of topmenu_plugin
#define STYLE_CENTRE 0xDA7DB816u // 26 px
#define STYLE_LEFT 0x19CBEC9Cu   // 20 px, with a 20 px margin of its own
#define STYLE_BIG 0x6CD0050Bu    // 42.7 px, centred

#define BUBBLE 138
#define KIDS_MAX 64
#define HOME_PAGES_MAX 512
#define TRACKS 48 // two pages on screen, and some to spare
#define PAGES 64  // pages whose selection and order are remembered
#define REST 0.5f
#define SAME 0.01f
#define STUCK_FRAMES 20
#define LOGS 60
#define PAD_SELECT 0x1u
#define PAD_L 0x100u
#define PAD_R 0x200u

// The texts of the layer, by number: ten centred names, ten names from the left, then these
enum { T_SIDE = SLOTS, T_CAPTION = SLOTS * 2, T_CLOCK, T_DATE, T_BAR, T_COUNT = T_BAR + 5 };

typedef struct {
	Widget *w; // only used in a frame that has found it in the tree
	float bx, by, bsx, bsy; // as SceShell has it
	float x, y, s, a;       // where it is on its way to the view
	float vx, vy, vs;       // and its speed, when it bounces
	float lx, ly, lsx, lsy; // as we last left it
	uint32_t seen;
	bool ours, dimmed;
	float la;
} Track;

int home_config_changed;
bool home_showing;
static Track tracks[TRACKS];
static int track_count, logs;
static uint32_t frame, pad_was;
static Widget *home, *box, *dots;
static int zoom_frames, calm_frames;
static bool edit, box_was_small, layer_failed, focus_seen;
static uint32_t stuck_since;
static uint8_t cursors[PAGES];
static struct { uint32_t id[SLOTS]; bool known; } order[PAGES];
static struct { int page, cursor, minute; uint32_t gen, mask; Config c; bool has; } shown;
static bool shown_valid;
static int shown_next;
static float shown_alpha, alpha_set, caption_alpha;

static float absf(float v) { return v < 0 ? -v : v; }
static bool same(float a, float b) { return absf(a - b) < SAME; }
static bool same_scale(float a, float b) { return absf(a - b) < SAME / 10; }
#define LOG(...) do { if (logs < LOGS) { logs++; log_line(__VA_ARGS__); } } while (0)

static Widget *find(Widget *w, uint32_t id, int depth) {
	if (!w || depth > 16) return 0;
	if (w_id(w) == id) return w;
	int n = w_count(w);
	if (n < 0 || n > KIDS_MAX) return 0;
	for (int i = 0; i < n; i++) {
		Widget *f = find(w_child(w, i), id, depth + 1);
		if (f) return f;
	}
	return 0;
}
static Widget *kid(Widget *w, uint32_t id) {
	int n = w ? w_count(w) : 0;
	for (int i = 0; i < n && i < KIDS_MAX; i++) {
		Widget *c = w_child(w, i);
		if (c && w_id(c) == id) return c;
	}
	return 0;
}
static bool is_bubble(Widget *w) { return w && (int)w_size(w)[0] == BUBBLE && (int)w_size(w)[1] == BUBBLE; }

// An open folder: bubbles outside the pages
static bool folder_open(Widget *w, int depth) {
	if (!w || depth > 8 || w == box || !w_visible(w)) return false;
	if (w_id(w) == BUBBLES) return true;
	int n = w_count(w);
	for (int i = 0; i < n && n <= KIDS_MAX; i++) if (folder_open(w_child(w, i), depth + 1)) return true;
	return false;
}

static Track *track(Widget *w) {
	for (int i = 0; i < track_count; i++) if (tracks[i].w == w) return &tracks[i];
	return 0;
}
static Track *track_new(Widget *w) {
	Track *t = track(w);
	if (t) return t;
	if (track_count >= TRACKS) return 0;
	t = &tracks[track_count++];
	*t = (Track){.w = w, .bsx = 1, .bsy = 1, .s = 1, .a = 1, .la = 1};
	return t;
}
static void left(Track *t) {
	const float *p = w_pos(t->w), *s = w_scale(t->w);
	t->lx = p[0]; t->ly = p[1]; t->lsx = s[0]; t->lsy = s[1];
}
static float natural(float s) { return s >= 0.95f && s <= 1.03f ? s : 1.0f; } // SceShell's own go from 98 % to 101 %

static void light(Track *t, float a) {
	if (a < 0.02f) a = 0.02f; // never quite gone: a widget at 0 may stay there
	if (a > 0.995f) a = 1;
	if ((!t->dimmed && a == 1) || (t->dimmed && absf(a - t->la) < 0.004f)) return;
	w_set_color(t->w, 1, 1, 1, a);
	t->la = a;
	t->dimmed = a != 1;
}

// Back to SceShell's place. What it is animating, or has changed since, is left alone.
static void give_back(Widget *w) {
	Track *t = track(w);
	if (!t || !t->ours) return;
	t->seen = frame;
	uint32_t busy = w_busy(w);
	const float *p = w_pos(w), *s = w_scale(w);
	if (!(busy & BUSY_POS) && same(p[0], t->lx) && same(p[1], t->ly)) w_set_pos(w, t->bx, t->by);
	if (!(busy & BUSY_SCALE) && same_scale(s[0], t->lsx) && same_scale(s[1], t->lsy)) w_set_scale(w, t->bsx, t->bsy);
	light(t, 1);
	t->ours = false;
}

// Where SceShell has it
static void resting(Widget *w, float *x, float *y) {
	Track *t = track(w);
	const float *p = w_pos(w);
	bool ours = t && t->ours && same(p[0], t->lx) && same(p[1], t->ly);
	*x = ours ? t->bx : p[0];
	*y = ours ? t->by : p[1];
}

static int bits(uint32_t mask) { int n = 0; for (int i = 0; i < SLOTS; i++) n += mask >> i & 1; return n; }
static int index_of(const Config *c, uint32_t mask, int slot) {
	return view_packs(c->view) ? bits(mask & ((1u << slot) - 1)) : slot;
}
static int count_of(const Config *c, uint32_t mask) { return view_packs(c->view) ? bits(mask) : SLOTS; }

// SceShell can write back a place it read while the bubble was ours (closing a folder does), and then
// the bubble is on no slot. The page's order, noted while all was well, tells which one was its own.
static bool recover(Widget *w, int index, uint32_t used) {
	if (index >= PAGES || !order[index].known) return false;
	for (int slot = 0; slot < SLOTS; slot++) {
		if (used >> slot & 1 || order[index].id[slot] != w_id(w)) continue;
		Track *t = track_new(w);
		if (!t) return false;
		const float *p = w_pos(w);
		t->seen = frame;
		grid_pos(slot, &t->bx, &t->by);
		t->bsx = t->bsy = 1;
		t->x = p[0]; t->y = p[1]; t->s = w_scale(w)[0];
		t->vx = t->vy = t->vs = 0;
		left(t);
		t->ours = true;
		LOG("a bubble was left at %d,%d: back to slot %d\n", (int)p[0], (int)p[1], slot);
		return true;
	}
	return false;
}

typedef struct { const Config *c; uint32_t mask; int cursor; bool has, now; float progress, tilt_x, tilt_y; } Scene;

// True once it has arrived
static bool move(const Scene *v, Widget *w) {
	const Config *c = v->c;
	Track *t = track_new(w);
	if (!t) return false;
	t->seen = frame;
	const float *p = w_pos(w), *s = w_scale(w);
	uint32_t busy = w_busy(w);
	if (!t->ours || !same(p[0], t->lx) || !same(p[1], t->ly)) {
		t->bx = p[0]; t->by = p[1];
		if (!t->ours) { t->x = p[0]; t->y = p[1]; t->s = t->a = 1; t->vx = t->vy = t->vs = 0; }
	}
	if (!(busy & BUSY_SCALE) && (!t->ours || !same_scale(s[0], t->lsx) || !same_scale(s[1], t->lsy))) { t->bsx = natural(s[0]); t->bsy = natural(s[1]); }
	int i = index_of(c, v->mask, grid_slot(t->bx, t->by));
	bool selected = v->has && i == v->cursor;
	Place to = layout_place(c, i, count_of(c, v->mask), v->cursor);
	if (c->view != VIEW_VITA) {
		if (selected && !view_follows(c->view)) to.s *= 1 + 0.12f * c->zoom;
		if (v->has && !selected) to.a *= 1 - 0.3f * c->dim;
	}
	if (v->now) { t->vx = t->vy = t->vs = 0; t->x = to.x; t->y = to.y; t->s = to.s; t->a = to.a; }
	else if (c->anim == 3) {
		t->vx = (t->vx + (to.x - t->x) * 0.16f) * 0.76f; t->x += t->vx;
		t->vy = (t->vy + (to.y - t->y) * 0.16f) * 0.76f; t->y += t->vy;
		t->vs = (t->vs + (to.s - t->s) * 0.16f) * 0.76f; t->s += t->vs;
		t->a += (to.a - t->a) * 0.24f;
	} else {
		float k = c->anim == 2 ? 0.10f : 0.24f;
		t->x += (to.x - t->x) * k; t->y += (to.y - t->y) * k; t->s += (to.s - t->s) * k; t->a += (to.a - t->a) * k;
	}
	bool there = absf(to.x - t->x) < 0.4f && absf(to.y - t->y) < 0.4f && absf(to.s - t->s) < 0.004f && absf(to.a - t->a) < 0.01f &&
		absf(t->vx) < 0.2f && absf(t->vy) < 0.2f;
	if (there) { t->x = to.x; t->y = to.y; t->s = to.s; t->a = to.a; t->vx = t->vy = t->vs = 0; }

	// What only lies on top: page transitions, floating, tilt
	Place q = {t->x, t->y, t->s, t->a};
	if (c->view != VIEW_VITA) {
		if (v->progress != 0) layout_scroll(c->scroll, v->progress, i, &q);
		else if (c->idle) {
			float time = (float)(frame % 37699) / 60.0f, far = 3.0f * c->idle;
			q.x += fsin(time * 1.0f + i * 1.9f) * far * 0.6f;
			q.y += fsin(time * 1.5f + i * 1.3f) * far;
		}
		q.x += v->tilt_y * 60.0f * c->tilt;
		q.y -= v->tilt_x * 60.0f * c->tilt;
	}
	if (!same(p[0], q.x) || !same(p[1], q.y)) w_set_pos(w, q.x, q.y);
	if (!(busy & BUSY_SCALE) && (!same_scale(s[0], t->bsx * q.s) || !same_scale(s[1], t->bsy * q.s))) w_set_scale(w, t->bsx * q.s, t->bsy * q.s);
	if (!(busy & BUSY_COLOR)) light(t, q.a);
	left(t);
	t->ours = true;
	return there;
}

static Widget *bubbles_of(Widget *page) {
	return page && w_count(page) > 0 ? kid(w_child(page, 0), BUBBLES) : 0;
}

static void forget(void) {
	home = box = dots = 0;
	track_count = 0;
	edit = box_was_small = false;
	zoom_frames = calm_frames = 0;
	shown_valid = false;
	shown_alpha = caption_alpha = 0;
	alpha_set = -1;
	stuck_since = 0;
	for (int i = 0; i < PAGES; i++) order[i].known = false;
}

// Edit mode shrinks the home screen and makes the pages' box taller (seen by Engram and LiveArea Search)
static void watch_edit(Widget *holder, Widget *plane, Widget *front) {
	Widget *ws[5] = {home, holder, box, plane, front};
	bool on = false;
	for (int i = 0; i < 5; i++) on = on || (ws[i] && w_scale(ws[i])[0] < 0.98f);
	if (w_size(box)[1] < 530) box_was_small = true;
	else on = on || box_was_small;
	if (on) {
		calm_frames = 0;
		if (!edit && ++zoom_frames >= 4) { edit = true; LOG("edit mode\n"); }
	} else {
		zoom_frames = 0;
		if (edit && ++calm_frames >= 20) {
			edit = false;
			for (int i = 0; i < PAGES; i++) order[i].known = false; // they may have been moved
		}
	}
}

// ---- texts ----

static const float COLORS[8][3] = {{1, 1, 1}, {0, 1, 0.8f}, {1, 0.35f, 1}, {1, 0.75f, 0.24f}, {0.45f, 1, 0.45f}, {1, 0.42f, 0.42f}, {0.45f, 0.7f, 1}, {0.75f, 0.75f, 0.78f}};

// Text widgets of our own, made once, beside the pages' scroller: found again by id each frame, never kept
static Widget *text_layer(Widget *holder, bool make) {
	Widget *layer = kid(holder, LAYER_ID);
	if (layer || !make || layer_failed) return layer;
	layer = w_new(holder, "plane", LAYER_ID, STYLE_PLANE);
	if (!layer) { layer_failed = true; log_line("no layer for the names\n"); return 0; }
	w_set_size(layer, 0, 0);
	w_set_alpha(layer, 0);
	w_set_pos(layer, 0, 0);
	alpha_set = 0;
	for (int i = 0; i < T_COUNT; i++) {
		Widget *t = w_new(layer, "text", TEXT_ID + i, i >= T_SIDE && i < T_CAPTION ? STYLE_LEFT : i == T_CLOCK ? STYLE_BIG : STYLE_CENTRE);
		if (!t) { layer_failed = true; log_line("no text widget %d\n", i); return layer; }
		w_set_alpha(t, 0);
	}
	log_line("texts: layer made\n");
	return layer;
}

static void place_text(Widget *t, float x, float y, float s, float a) {
	const float *p = w_pos(t), *k = w_scale(t);
	if (!same(p[0], x) || !same(p[1], y)) w_set_pos(t, x, y);
	if (!same_scale(k[0], s)) w_set_scale(t, s, s);
	w_set_alpha(t, a);
}
// width: on screen, at scale s
static void write_text(Widget *t, const Name *name, float width, float s, bool side, int color) {
	uint16_t text[NAME_MAX + 4];
	int len = names_fit(name, width / (s * (side ? 1.0f : 1.3f)), text);
	text[len] = 0;
	w_set_text(t, text, len);
	w_set_size(t, width / s + (side ? 40.0f : 60.0f), side ? 30.0f : 38.0f);
	w_set_color(t, COLORS[color][0], COLORS[color][1], COLORS[color][2], 1);
}
static void write_plain(Widget *t, const char *s, float width, float height, int color) {
	uint16_t text[NAME_MAX + 1];
	int len = 0;
	while (s[len]) len++;
	len = utf8_to_16(s, len, text, NAME_MAX);
	text[len] = 0;
	w_set_text(t, text, len);
	w_set_size(t, width, height);
	w_set_color(t, COLORS[color][0], COLORS[color][1], COLORS[color][2], 1);
}
static char *digits(char *o, int v, int least) {
	char d[6];
	int n = 0;
	do d[n++] = (char)('0' + v % 10); while ((v /= 10) && n < 5);
	while (n < least) d[n++] = '0';
	while (n) *o++ = d[--n];
	*o = 0;
	return o;
}
static void page_title(const Config *c, int page, char *out) {
	if (page < PAGE_VIEWS && c->title[page][0]) { int i = 0; do out[i] = c->title[page][i]; while (out[i++]); return; }
	const char *w = text_language ? "Pagina " : "Page ";
	while (*w) *out++ = *w++;
	digits(out, page + 1, 1);
}

typedef struct { Widget *holder, *plane, *page, *own; int index, pages, n; bool ready; } Front;

static void texts_step(const Scene *v, const Names *names, uint32_t gen, const Input *in, const Front *f) {
	const Config *c = v->c;
	int count = count_of(c, v->mask);
	Spot cap = layout_caption(c);
	bool want = f->ready && names && names->count && (c->view == VIEW_CLOCK || layout_label(c, 0, count, 0).shown || cap.shown || c->view == VIEW_CROSS);
	Widget *layer = text_layer(f->holder, want);
	if (!layer || layer_failed) { if (layer && alpha_set != 0) { w_set_alpha(layer, 0); alpha_set = 0; } return; }
	int minute = in->hour * 60 + in->minute;
	bool right = shown_valid && shown.page == f->index && shown.gen == gen && shown.mask == v->mask && shown.c.view == c->view && shown.c.labels == c->labels &&
		shown.c.text == c->text && shown.c.color == c->color && shown.c.size == c->size;
	if (want && !right && shown_alpha <= 0) {
		shown.page = f->index; shown.gen = gen; shown.c = *c; shown.mask = v->mask;
		shown.cursor = shown.minute = -1;
		shown_valid = right = true;
		shown_next = 0;
	}
	// The way from the holder down to the page's bubbles
	float ox = 0, oy = 0;
	if (f->page) {
		Widget *chain[5] = {box, f->plane, f->page, w_child(f->page, 0), f->own};
		for (int i = 0; i < 5; i++) if (chain[i]) { ox += w_pos(chain[i])[0]; oy += w_pos(chain[i])[1]; }
	}
	if (want && right) {
		// a few at a time: laying out text costs
		for (int budget = 4; shown_next < SLOTS && budget; budget--, shown_next++) {
			int slot = shown_next;
			Widget *centre = kid(layer, TEXT_ID + slot), *side = kid(layer, TEXT_ID + T_SIDE + slot);
			if (!centre || !side) continue;
			w_set_alpha(centre, 0);
			w_set_alpha(side, 0);
			const Name *name = v->mask >> slot & 1 ? names_find(names, f->index, slot) : 0;
			int i = index_of(c, v->mask, slot);
			Label l = layout_label(c, i, count, view_follows(c->view) ? i : 0); // as wide as when it is the selected one
			if (name && l.shown) write_text(l.side ? side : centre, name, l.w, l.s, l.side, c->color);
		}
		if (shown_next >= SLOTS) {
			// Names go with their bubbles
			for (int b = 0; b < f->n; b++) {
				Widget *w = w_child(f->own, b);
				Track *t = is_bubble(w) ? track(w) : 0;
				int slot = t && t->ours ? grid_slot(t->bx, t->by) : -1;
				if (slot < 0) continue;
				Label l = layout_label(c, index_of(c, v->mask, slot), count, v->cursor);
				Widget *text = kid(layer, TEXT_ID + (l.side ? T_SIDE : 0) + slot);
				if (!l.shown || !text) continue;
				if (!names_find(names, f->index, slot)) { w_set_alpha(text, 0); continue; }
				Label full = layout_label(c, index_of(c, v->mask, slot), count, view_follows(c->view) ? index_of(c, v->mask, slot) : 0);
				float s = w_scale(text)[0], y = t->ly + l.y;
				if (shown.cursor < 0) s = l.s; else s += (l.s - s) * 0.25f;
				if (absf(l.s - s) < 0.004f) s = l.s;
				float wide = full.w / full.s * s; // the box shrinks with the text: keep its left edge still
				float x = t->lx + l.x + (l.side ? wide / 2 : 0);
				float lit = v->has && c->dim && index_of(c, v->mask, slot) != v->cursor ? 1 - 0.3f * c->dim : 1;
				place_text(text, ox + x, oy + y, s, l.a * lit);
			}
			// The name of the selected bubble, once more and larger
			Widget *t = kid(layer, TEXT_ID + T_CAPTION);
			if (t) {
				bool now = cap.shown && (v->has || view_follows(c->view));
				if (now && shown.cursor != v->cursor) {
					for (int slot = 0; slot < SLOTS; slot++) {
						if (!(v->mask >> slot & 1) || index_of(c, v->mask, slot) != v->cursor) continue;
						const Name *name = names_find(names, f->index, slot);
						if (name) { write_text(t, name, cap.w, cap.s, false, c->color); caption_alpha = 0; }
						else now = false;
					}
				}
				caption_alpha += now ? 0.12f : -0.2f;
				caption_alpha = caption_alpha < 0 ? 0 : caption_alpha > 1 ? 1 : caption_alpha;
				if (cap.shown) place_text(t, ox + cap.x, oy + cap.y, cap.s, caption_alpha);
				else w_set_alpha(t, 0);
			}
			shown.cursor = v->cursor;
			Widget *clock = kid(layer, TEXT_ID + T_CLOCK), *date = kid(layer, TEXT_ID + T_DATE);
			if (clock && date) {
				if (c->view == VIEW_CLOCK && shown.minute != minute) {
					static const char *const MONTHS[2][12] = {{"January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"},
						{"gennaio", "febbraio", "marzo", "aprile", "maggio", "giugno", "luglio", "agosto", "settembre", "ottobre", "novembre", "dicembre"}};
					char s[40], *o = digits(s, in->hour, 1);
					*o++ = ':';
					digits(o, in->minute, 2);
					write_plain(clock, s, 260, 60, c->color);
					o = digits(s, in->day, 1);
					*o++ = ' ';
					for (const char *m = MONTHS[text_language ? 1 : 0][(in->month + 11) % 12]; *m;) *o++ = *m++;
					*o++ = ' ';
					digits(o, in->year, 4);
					write_plain(date, s, 520, 38, c->color);
					shown.minute = minute;
				}
				bool on = c->view == VIEW_CLOCK;
				place_text(clock, ox - 160.0f, oy + 40.0f, 2.6f, on);
				place_text(date, ox - 160.0f, oy - 62.0f, 1.0f, on ? 0.85f : 0);
			}
			for (int k = 0; k < 5; k++) { // the pages, across: this one stands over its bubbles
				Widget *bar = kid(layer, TEXT_ID + T_BAR + k);
				int page = f->index + k - 1;
				bool on = c->view == VIEW_CROSS && page >= 0 && page < f->pages;
				if (!bar) continue;
				static const float X[5] = {-407, -210, 15, 215, 392}, W[5] = {140, 240, 190, 190, 160};
				float size = k == 1 ? 1.0f : 0.72f;
				if (on && !shown.has) {
					char title[TITLE_SIZE + 12];
					Name name;
					int len = 0;
					page_title(c, page, title);
					while (title[len]) len++;
					name.len = (uint8_t)utf8_to_16(title, len, name.text, NAME_MAX);
					write_text(bar, &name, W[k], size, false, c->color);
				}
				place_text(bar, ox + X[k], oy + 130.0f, size, on ? k == 1 ? 1.0f : 0.55f : 0);
			}
			shown.has = true;
		} else shown.has = false;
	}
	float to = want && right && shown_next >= SLOTS ? 1.0f : 0.0f;
	float step = !f->ready ? 0.34f : 0.12f; // out of the way at once when the page moves
	if (shown_alpha < to) shown_alpha = shown_alpha + step > to ? to : shown_alpha + step;
	else if (shown_alpha > to) shown_alpha = shown_alpha - step < to ? to : shown_alpha - step;
	if (shown_alpha != alpha_set) { w_set_alpha(layer, shown_alpha); alpha_set = shown_alpha; }
}

// ---- a frame ----

static Config for_page(const Config *c, int page) {
	Config p = *c;
	if (page < PAGE_VIEWS && c->page[page]) p.view = c->page[page] - 1;
	return p;
}

void home_frame(Config *cfg, const Names *names, uint32_t gen, const Input *in) {
	frame++;
	Widget *scene = w_home();
	if (scene != home) { forget(); home = scene; if (scene) LOG("home page found\n"); }
	uint32_t pressed = in->buttons & ~pad_was;
	pad_was = in->buttons;
	home_showing = scene && w_visible(scene);
	if (!scene) return;
	if (!home_showing && !in->stop) { // an app is in front: rest, but don't forget
		for (int i = 0; i < track_count; i++) tracks[i].seen = frame;
		return;
	}
	if (!box) {
		if (frame % 30) return;
		box = find(scene, SCROLL_BOX, 0);
		if (!box) return;
		LOG("pages found at frame %u, %dx%d\n", (unsigned)frame, (int)w_size(box)[0], (int)w_size(box)[1]);
	}
	if (w_count(box) < 1) return;
	Widget *plane = w_child(box, 0), *holder = w_parent(box);
	int count = plane ? w_count(plane) : 0;
	if (!holder || count < 1 || count > HOME_PAGES_MAX) return;

	float offset = w_pos(plane)[1], top = -1e9f, best = PAGE_H;
	Widget *front = 0;
	for (int i = 0; i < count; i++) {
		Widget *page = w_child(plane, i);
		if (!page) continue;
		float y = w_pos(page)[1];
		if (y > top) top = y;
		if (absf(offset + y) < best) { best = absf(offset + y); front = page; }
	}
	int front_index = front ? (int)((top - w_pos(front)[1]) / PAGE_H + 0.5f) : 0;
	watch_edit(holder, plane, front);

	if (cfg->combo && !in->stop && !edit && (in->buttons & PAD_SELECT) && (pressed & (PAD_L | PAD_R))) {
		int step = pressed & PAD_R ? 1 : VIEW_COUNT - 1;
		if (front_index < PAGE_VIEWS && cfg->page[front_index]) cfg->page[front_index] = (cfg->page[front_index] - 1 + step) % VIEW_COUNT + 1;
		else cfg->view = (cfg->view + step) % VIEW_COUNT;
		home_config_changed = 1;
	}
	if (frame % 15 == 0 || in->stop) {
		bool hide = cfg->dots && !in->stop && !edit;
		Widget *now = hide || dots ? find(scene, PAGE_DOTS, 0) : 0;
		if (hide && now && now != dots) w_set_alpha(now, 0);
		if (!hide && now && now == dots) w_set_alpha(now, 1);
		dots = hide ? now : 0;
	}

	Config front_config = for_page(cfg, front_index);
	Scene shot = {.c = &front_config};
	Front f = {.holder = holder, .plane = plane, .page = front, .index = front_index, .pages = count};
	for (int i = 0; i < count; i++) {
		Widget *page = w_child(plane, i), *own = bubbles_of(page);
		int n = own ? w_count(own) : 0;
		if (n < 1 || n > KIDS_MAX) continue;
		float at = offset + w_pos(page)[1], d = absf(at);
		if (d > PAGE_H - REST) { // out of sight: as SceShell wants it
			for (int b = 0; track_count && b < n; b++) if (is_bubble(w_child(own, b))) give_back(w_child(own, b));
			continue;
		}
		int index = (int)((top - w_pos(page)[1]) / PAGE_H + 0.5f);
		Config c = for_page(cfg, index);
		bool on = c.view != VIEW_VITA && !edit && !in->stop;
		uint32_t mask = 0, ids[SLOTS] = {0};
		int lost = 0, focused = -1;
		bool busy = false, twins = false;
		for (int b = 0; b < n; b++) {
			Widget *w = w_child(own, b);
			if (!is_bubble(w)) continue;
			float x, y;
			resting(w, &x, &y);
			int slot = grid_slot(x, y);
			if (w_busy(w) & BUSY_POS) busy = true;
			else if (slot < 0 || mask >> slot & 1) lost++;
			if (slot < 0) continue;
			for (int k = 0; k < SLOTS; k++) twins = twins || (mask >> k & 1 && ids[k] == w_id(w));
			ids[slot] = w_id(w);
			mask |= 1u << slot;
			if (w_focused(w)) focused = slot;
		}
		if (!busy && !lost && !edit && index < PAGES) {
			for (int k = 0; k < SLOTS; k++) order[index].id[k] = mask >> k & 1 ? ids[k] : 0;
			order[index].known = !twins;
		}
		if (on && !busy && lost) {
			if (!stuck_since) stuck_since = frame;
			if (frame - stuck_since >= STUCK_FRAMES) {
				for (int b = 0; b < n && lost; b++) {
					Widget *w = w_child(own, b);
					float x, y;
					if (!is_bubble(w)) continue;
					resting(w, &x, &y);
					if (grid_slot(x, y) >= 0 || !recover(w, index, mask)) continue;
					resting(w, &x, &y);
					mask |= 1u << grid_slot(x, y);
					lost--;
				}
				if (lost && frame - stuck_since == STUCK_FRAMES) LOG("page %d: %d bubbles off the grid, left as it is\n", index, lost);
			}
		} else if (page == front) stuck_since = 0;

		int total = count_of(&c, mask);
		int cursor = index < PAGES ? cursors[index] : 0;
		if (focused >= 0) {
			cursor = index_of(&c, mask, focused);
			if (index < PAGES) cursors[index] = (uint8_t)cursor;
			if (!focus_seen) { focus_seen = true; log_line("a bubble is selected: the views can follow it\n"); }
		}
		if (cursor >= total) cursor = total ? total - 1 : 0;
		Scene v = {&c, mask, cursor, focused >= 0, d > REST || !c.anim, d > REST ? at / PAGE_H : 0, in->tilt_x, in->tilt_y};
		bool place = on && !busy && !lost, all = true;
		for (int b = 0; b < n; b++) {
			Widget *w = w_child(own, b);
			Track *t = is_bubble(w) ? track(w) : 0;
			if (!is_bubble(w)) continue;
			if (place) all = move(&v, w) && all;
			else if (c.view == VIEW_VITA && !in->stop && !edit && !busy && !lost && c.anim && d <= REST && t && t->ours) {
				// home again, with the same ease: the Vita's grid is a view like the others
				if (move(&v, w)) { w_set_scale(w, t->bsx, t->bsy); w_set_pos(w, t->bx, t->by); light(t, 1); t->ours = false; }
			} else give_back(w);
		}
		if (page == front) {
			shot = v;
			shot.c = &front_config;
			f.own = own;
			f.n = n;
			// following views are ready while they turn, the others once they have arrived
			f.ready = place && d <= REST && (all || (shown_valid && shown.page == index && shown.c.view == c.view && shown_alpha > 0));
		}
	}
	f.ready = f.ready && !folder_open(home, 0);
	texts_step(&shot, names, gen, in, &f);

	int kept = 0;
	for (int i = 0; i < track_count; i++) if (tracks[i].ours && frame - tracks[i].seen <= 30) tracks[kept++] = tracks[i];
	track_count = kept;
}
