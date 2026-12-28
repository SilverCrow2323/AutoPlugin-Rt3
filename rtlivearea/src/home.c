// Moves the bubbles of the page on screen to where the view wants them, and writes the texts.
//
// SceShell keeps every bubble on its own grid and stays in charge of it: what opens, folders, edit
// mode, order, saving, and which bubble the buttons have selected. We only move, scale and dim the
// widgets, each frame, and put them back when SceShell animates them, in edit mode and when the page
// leaves the screen. Animations are Engram's: main.c runs it between home_release, which gives it the bubbles
// where SceShell and it left them, and home_frame, which carries what it did over to our layout. The idea, the ids of the widgets and the traps are Engram's (badmanwazzy37,
// MIT), see the README.
#include "home.h"

#define STRIP 0x9CC405A3u      // the home screen, and beside it the open LiveAreas
#define SCROLL_BOX 0x0E61B084u // its first child holds the pages, 512 px apart
#define BUBBLES 0xC6063E76u    // the parent of a page's bubbles, also in an open folder
#define PAGE_DOTS 0x39BDA15Fu

#define BUBBLE 138
#define HOME_PAGES_MAX 512
#define TRACKS 72 // the pages SceShell keeps, and some to spare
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
	float rs;               // and the size as it wrote it
	float x, y, s, a;       // where it is on its way to the view
	float fx, fy;           // the place Engram was given to work from
	float ix, iy, isx, isy; // and what it made of it
	bool there;             // seen alive in this very frame
	float lx, ly, lsx, lsy; // as we last left it
	uint32_t seen;
	bool ours, dimmed;
	float la;
	// What it has been told not to do: see veil()
	bool faint, mute, off;
	uint32_t had;
} Track;

int home_config_changed;
char home_open[ID_SIZE];
volatile uint32_t pad_strip, pad_inject;
bool home_showing, home_front, home_ours, home_hide, home_page;
int text_font;
static Track tracks[TRACKS];
static int track_count, logs;
static uint32_t frame, pad_was;
static Widget *home, *box, *dots, *strip;
static int zoom_frames, calm_frames;
static bool edit, box_was_small, layer_failed, focus_seen;
static uint32_t stuck_since;
static uint8_t cursors[PAGES];
static struct { uint32_t id[SLOTS]; bool known; } order[PAGES];
static struct { int phase, from, to, dir, wait, bad, leaks; bool was, moved; } nav; // see walk()
static bool nav_failed;
static int nav_focus;
static struct { int page, cursor, minute; uint32_t gen, mask; Config c; bool has; } shown;
static bool shown_valid;
static int shown_next;
static float shown_alpha, alpha_set, caption_alpha;
static Widget *away, *away_dots; // SceShell's, put away while our own page is in use
static bool page_up, page_held; // page_up: ours is what is on the screen

float absf(float v) { return v < 0 ? -v : v; }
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
Widget *kid(Widget *w, uint32_t id) {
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
static void left(Track *t) {
	const float *p = w_pos(t->w), *s = w_scale(t->w);
	t->lx = p[0]; t->ly = p[1]; t->lsx = s[0]; t->lsy = s[1];
}
static float natural(float s) { return s >= 0.95f && s <= 1.03f ? s : 1.0f; } // SceShell's own go from 98 % to 101 %
static void inner(Track *t) { // what Engram made of it; what SceShell is animating isn't that
	const float *p = w_pos(t->w), *s = w_scale(t->w);
	uint32_t busy = w_busy(t->w);
	if (!(busy & BUSY_POS)) { t->ix = p[0]; t->iy = p[1]; }
	if (!(busy & BUSY_SCALE)) { t->isx = s[0]; t->isy = s[1]; }
}
static float carried(float at, float gave, float made) { return same(gave, made) ? at : at + made - gave; }
static float grown(float now, float raw, float base) { return same_scale(now, raw) ? 1 : now / base; }
static Track *track_new(Widget *w) {
	Track *t = track(w);
	if (t) return t;
	if (track_count >= TRACKS) return 0;
	t = &tracks[track_count++];
	const float *p = w_pos(w), *k = w_scale(w);
	*t = (Track){.w = w, .bx = p[0], .by = p[1], .x = p[0], .y = p[1], .fx = p[0], .fy = p[1], .ix = p[0], .iy = p[1],
		.isx = k[0], .isy = k[1], .rs = k[0], .s = 1, .a = 1, .la = 1, .there = true};
	t->bsx = natural(k[0]);
	t->bsy = natural(k[1]);
	left(t);
	return t;
}

static void light(Track *t, float a) {
	if (a < 0.02f) a = 0.02f; // never quite gone: a widget at 0 may stay there
	if (a > 0.995f) a = 1;
	if ((!t->dimmed && a == 1) || (t->dimmed && absf(a - t->la) < 0.004f)) return;
	w_set_color(t->w, 1, 1, 1, a);
	t->la = a;
	t->dimmed = a != 1;
}

// A bubble that is there but not to be seen (its picture is ours, or it was hidden), not to be touched, not
// to be selected. All of it is given back when it isn't wanted any more.
enum { V_FAINT = 1, V_MUTE = 2, V_OFF = 4 };
static bool veiled(const Track *t) { return t->faint || t->mute || t->off; }
static void veil(Widget *w, int how) {
	Track *t = track(w);
	if (!how && (!t || !veiled(t))) return;
	if (!t && !(t = track_new(w))) return;
	t->seen = frame;
	bool faint = how & V_FAINT, mute = how & V_MUTE, off = how & V_OFF;
	if (faint && w_alpha(w) > 0.015f) { w_set_alpha(w, 0.01f); t->faint = true; }
	if (!faint && t->faint) { w_set_alpha(w, 1); t->faint = false; }
	if (mute) { uint32_t had = w_deaf(w); if (!t->mute) t->had = 0; t->had |= had; t->mute = true; }
	else if (t->mute) { w_hear(w, t->had); t->mute = false; }
	if (off && w_focus_is_on(w)) { w_focus_on(w, false); t->off = true; }
	if (!off && t->off) { w_focus_on(w, true); t->off = false; }
}

// Not ours any more: back to SceShell's place, or as far from it as Engram has it
static void give_back(Widget *w) {
	Track *t = track(w);
	if (!t || !t->ours) return;
	t->seen = frame;
	uint32_t busy = w_busy(w);
	if (!t->there) { t->ix = t->fx; t->iy = t->fy; t->isx = t->bsx; t->isy = t->bsy; } // far off in one go: Engram has let go too
	const float *p = w_pos(w), *s = w_scale(w);
	float x = carried(t->bx, t->fx, t->ix), y = carried(t->by, t->fy, t->iy);
	if (!(busy & BUSY_POS) && (!same(p[0], x) || !same(p[1], y))) w_set_pos(w, x, y);
	if (!(busy & BUSY_SCALE) && (!same_scale(s[0], t->isx) || !same_scale(s[1], t->isy))) w_set_scale(w, t->isx, t->isy);
	light(t, 1);
	t->x = t->bx; t->y = t->by;
	t->ours = false;
	left(t);
}

// Where SceShell has it, whatever Engram and we do with it
static void resting(Widget *w, float *x, float *y) {
	Track *t = track_new(w);
	const float *p = w_pos(w);
	if (t) t->seen = frame;
	*x = t ? t->bx : p[0];
	*y = t ? t->by : p[1];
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
		t->bsx = t->bsy = t->rs = 1;
		t->x = t->fx = t->ix = p[0]; t->y = t->fy = t->iy = p[1]; t->s = w_scale(w)[0];
		t->isx = t->isy = 1;
		left(t);
		t->ours = true;
		LOG("a bubble was left at %d,%d: back to slot %d\n", (int)t->x, (int)t->y, slot);
		return true;
	}
	return false;
}

typedef struct { const Config *c; uint32_t mask; int cursor; bool has, now; } Scene;

// True once it has arrived
static bool move(const Scene *v, Widget *w) {
	const Config *c = v->c;
	Track *t = track_new(w);
	if (!t) return false;
	t->seen = frame;
	uint32_t busy = w_busy(w);
	if (!t->ours) t->s = t->a = 1;
	int i = index_of(c, v->mask, grid_slot(t->bx, t->by));
	bool selected = v->has && i == v->cursor;
	Place to = layout_place(c, i, count_of(c, v->mask), v->cursor);
	if ((c->view != VIEW_VITA && c->view != VIEW_PACK) || c->shape) { // Sony's own light is under our picture
		if (selected && !view_follows(c->view)) to.s *= 1 + 0.12f * (c->zoom || c->view != VIEW_VITA ? c->zoom : 1);
		if (v->has && !selected) to.a *= 1 - 0.3f * c->dim;
	}
	// A new selection, or a new view: it glides there. Everything else that moves is Engram's
	float k = v->now ? 1 : 0.24f;
	t->x += (to.x - t->x) * k; t->y += (to.y - t->y) * k; t->s += (to.s - t->s) * k; t->a += (to.a - t->a) * k;
	bool there = absf(to.x - t->x) < 0.4f && absf(to.y - t->y) < 0.4f && absf(to.s - t->s) < 0.004f && absf(to.a - t->a) < 0.01f;
	if (there) { t->x = to.x; t->y = to.y; t->s = to.s; t->a = to.a; }

	// As far from its place, and as much larger, as Engram has just made it
	const float *p = w_pos(w), *s = w_scale(w);
	float px = carried(t->x, t->fx, t->ix), py = carried(t->y, t->fy, t->iy);
	float sx = t->bsx * t->s * grown(t->isx, t->rs, t->bsx), sy = t->bsy * t->s * grown(t->isy, t->rs, t->bsy);
	if (!same(p[0], px) || !same(p[1], py)) w_set_pos(w, px, py);
	if (!(busy & BUSY_SCALE) && (!same_scale(s[0], sx) || !same_scale(s[1], sy))) w_set_scale(w, sx, sy);
	if (!(busy & BUSY_COLOR) && !v->now) light(t, t->a); // while pages move, how clear they are is Engram's
	left(t);
	t->ours = true;
	return there;
}

static Widget *bubbles_of(Widget *page) {
	return page && w_count(page) > 0 ? kid(w_child(page, 0), BUBBLES) : 0;
}

static void forget(void) {
	home = box = dots = strip = away = away_dots = 0;
	page_held = false;
	pad_strip = pad_inject = 0;
	nav.phase = 0;
	tiles_forget();
	desk_forget();
	launcher_forget();
	show_forget();
	back_forget();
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
	Widget *layer = kid(holder, TEXT_LAYER);
	if (layer || !make || layer_failed) return layer;
	layer = w_new(holder, "plane", TEXT_LAYER, STYLE_PLANE);
	if (!layer) { layer_failed = true; log_line("no layer for the names\n"); return 0; }
	w_set_size(layer, 0, 0);
	w_set_alpha(layer, 0);
	w_set_pos(layer, 0, 0);
	w_ghost(layer, true);
	alpha_set = 0;
	for (int i = 0; i < T_COUNT; i++) {
		Widget *t = w_new(layer, "text", TEXT_ID + i, i >= T_SIDE && i < T_CAPTION ? STYLE_LEFT : i == T_CLOCK ? STYLE_BIG : STYLE_CENTRE);
		if (!t) { layer_failed = true; log_line("no text widget %d\n", i); return layer; }
		w_ghost(t, true);
		w_set_alpha(t, 0);
	}
	log_line("texts: layer made\n");
	return layer;
}

void place_text(Widget *t, float x, float y, float s, float a) {
	float tall = w_size(t)[1];
	if (home_page && tall != TALL_QUICK) { if (tall == TALL_LEFT) x += 20.0f * s; } // our own styles: in the middle, and no margin
	else if (tall == TALL_CENTRE) y += 17.0f * s; else if (tall == TALL_QUICK) y += 21.0f * s;
	const float *p = w_pos(t), *k = w_scale(t);
	if (!same(p[0], x) || !same(p[1], y)) w_set_pos(t, x, y);
	if (!same_scale(k[0], s)) w_set_scale(t, s, s);
	put_alpha(t, a);
}
void put_alpha(Widget *w, float a) { if (absf(w_alpha(w) - a) > 0.002f) w_set_alpha(w, a); }
// width: on screen, at scale s
void write_text(Widget *t, const Name *name, float width, float s, bool side, int color) {
	uint16_t text[NAME_MAX + 4];
	int len = names_fit(name, width / (s * (side ? 1.08f : 1.4f)), text);
	text[len] = 0;
	w_set_size(t, width / s + (side ? 60.0f : 120.0f), side ? TALL_LEFT : TALL_CENTRE); // before the text, which is laid out in it
	w_set_text(t, text, len);
	w_font(t, text_font, len);
	w_set_color(t, COLORS[color][0], COLORS[color][1], COLORS[color][2], 1);
}
void write_plain(Widget *t, const char *s, float width, float height, int color) {
	uint16_t text[61];
	int len = 0;
	while (s[len]) len++;
	len = utf8_to_16(s, len, text, 60);
	text[len] = 0;
	w_set_size(t, width, height > 60 ? TALL_BIG : TALL_CENTRE);
	w_set_text(t, text, len);
	w_font(t, text_font, len);
	w_set_color(t, COLORS[color][0], COLORS[color][1], COLORS[color][2], 1);
}
char *digits(char *o, int v, int least) {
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
		shown.c.text == c->text && shown.c.color == c->color && shown.c.size == c->size && shown.c.shape == c->shape;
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
				Widget *other = kid(layer, TEXT_ID + (l.side ? 0 : T_SIDE) + slot);
				if (other) put_alpha(other, 0);
				if (!l.shown && text) put_alpha(text, 0);
				if (!l.shown || !text) continue;
				if (!names_find(names, f->index, slot)) { w_set_alpha(text, 0); continue; }
				Label full = layout_label(c, index_of(c, v->mask, slot), count, view_follows(c->view) ? index_of(c, v->mask, slot) : 0);
				float s = w_scale(text)[0], y = t->ly + l.y;
				if (shown.cursor < 0) s = l.s; else s += (l.s - s) * 0.25f;
				if (absf(l.s - s) < 0.004f) s = l.s;
				if (!t->faint) { w_set_alpha(text, 0); continue; } // Sony's bubble is there, and its name with it: never two
				float wide = (full.w / full.s + 20.0f) * s; // the box shrinks with the text: keep its left edge still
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
					write_plain(clock, s, 420, 78, c->color);
					o = digits(s, in->day, 1);
					*o++ = ' ';
					for (const char *m = MONTHS[text_language ? 1 : 0][(in->month + 11) % 12]; *m;) *o++ = *m++;
					*o++ = ' ';
					digits(o, in->year, 4);
					write_plain(date, s, 640, 48, c->color);
					shown.minute = minute;
				}
				bool on = c->view == VIEW_CLOCK;
				place_text(clock, ox - 160.0f, oy + 44.0f, 2.3f, on);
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

// ---- buttons ----
//
// Paf looks for the next bubble by the size it has without its scale (138 px): in a view with smaller or
// closer bubbles it takes the ones beside the selected one for bubbles underneath it, and jumps over them.
// So the D-pad and the stick don't get to Paf while a bubble is selected. We choose the next one from the
// view, leave only that one selectable, put the two where Paf can't get it wrong for the frame or two it
// takes, and then let one press through. What is selected stays SceShell's: X, folders, edit mode.
int steps(const Input *in, bool fresh) {
	static int last = DIR_NONE, timer;
	if (fresh || in->dir != last) {
		last = in->dir;
		timer = 18;
		return fresh ? DIR_NONE : last;
	}
	if (last == DIR_NONE || --timer > 0) return DIR_NONE;
	timer = 6;
	return last;
}

static void walk(const Scene *v, int focused, const Input *in, bool active) {
	const Config *c = v->c;
	if (nav_failed || !active || (focused < 0 && !nav.phase)) {
		nav.phase = 0;
		nav.was = false;
		pad_strip = pad_inject = 0;
		return;
	}
	bool fresh = !nav.was;
	nav.was = true;
	pad_strip = PAF_DPAD;
	int dir = steps(in, fresh);
	if (nav.phase == 2) { nav.phase = 0; nav_focus = focused; }
	if (nav.phase == 1) {
		nav.wait++;
		bool there = nav.to >= 0 && focused == nav.to;
		if (there || nav.wait > (nav.to < 0 ? 4 : 10)) {
			pad_inject = 0;
			nav.phase = 2;
			if (there) nav.bad = 0;
			else if (nav.to >= 0 && ++nav.bad >= 3) { nav_failed = true; log_line("buttons: the selection doesn't follow, left to the Vita\n"); }
		}
		return;
	}
	if (!fresh && focused != nav_focus && in->dir != DIR_NONE && !in->touch && ++nav.leaks >= 3) {
		nav_failed = true;
		log_line("buttons: the Vita moves the selection too, left to it\n");
		return;
	}
	nav_focus = focused;
	if (dir == DIR_NONE || focused < 0) return;
	int count = count_of(c, v->mask), cur = index_of(c, v->mask, focused);
	int next = nav_next(c, view_packs(c->view) ? 0x3FF : v->mask, count, cur, dir);
	nav.to = -1;
	for (int slot = 0; slot < SLOTS && next >= 0; slot++) if (v->mask >> slot & 1 && index_of(c, v->mask, slot) == next) nav.to = slot;
	if (nav.to < 0) { // the edge: up and down go on to the other pages, and in the cross left and right do
		if (c->view == VIEW_CROSS && dir >= DIR_LEFT) dir -= 2;
		else if (dir >= DIR_LEFT) return;
	}
	nav.phase = 1;
	nav.from = focused;
	nav.dir = dir;
	nav.wait = 0;
	nav.moved = false;
	pad_inject = 1u << dir;
}

// Where the two bubbles of a step stand while Paf looks
static void stand(Widget *own, int n) {
	static const float X[4] = {0, 0, -1, 1}, Y[4] = {1, -1, 0, 0};
	Track *t[2] = {0, 0};
	for (int b = 0; b < n; b++) {
		Track *k = is_bubble(w_child(own, b)) ? track(w_child(own, b)) : 0;
		int slot = k && k->ours ? grid_slot(k->bx, k->by) : -1;
		if (slot >= 0 && slot == nav.from) t[0] = k;
		if (slot >= 0 && slot == nav.to) t[1] = k;
	}
	if (!t[0] || !t[1]) return;
	float dx = t[1]->lx - t[0]->lx, dy = t[1]->ly - t[0]->ly;
	float along = dx * X[nav.dir] + dy * Y[nav.dir], aside = nav.dir >= DIR_LEFT ? absf(dy) : absf(dx);
	if (along > 150.0f && aside < 60.0f) return;
	float mx = (t[0]->lx + t[1]->lx) / 2, my = (t[0]->ly + t[1]->ly) / 2;
	mx = mx > 320 ? 320 : mx < -320 ? -320 : mx;
	my = my > 100 ? 100 : my < -100 ? -100 : my;
	nav.moved = true;
	for (int i = 0; i < 2; i++) {
		float k = i ? 82.0f : -82.0f;
		w_set_pos(t[i]->w, mx + X[nav.dir] * k, my + Y[nav.dir] * k);
		left(t[i]);
	}
}

// ---- a frame ----

static bool anew; // another style, or font: everything of ours goes away and is written again
static void desk_frame_or_launcher(Config *cfg, const Names *names, uint32_t gen, const Input *in, Widget *holder, bool on, bool front, float ox, float oy) {
	bool launcher = cfg->pages == PAGES_BOARD, one = cfg->pages == PAGES_ONE, show = cfg->pages == PAGES_FLIX || cfg->pages == PAGES_BBN || cfg->pages == PAGES_OSD;
	if (anew) {
		static const uint32_t OURS[5] = {DESK_LAYER, BOARD_LAYER, BOARD_LAYER + 1, MENU_LAYER, SHOW_LAYER};
		for (int i = 0; i < 5; i++) if (kid(holder, OURS[i])) w_set_alpha(kid(holder, OURS[i]), 0);
		for (int i = 0; i < PANELS; i++) if (panel(i)) put_alpha(panel(i), 0);
		launcher_forget();
		desk_forget();
		show_forget();
		shown_valid = anew = false;
	}
	back_frame(cfg, holder, on, ox, oy);
	if (!launcher || !on) desk_frame(cfg, names, gen, in, holder, on && one, front, ox, oy, 0); // else launcher.c calls it
	launcher_frame(cfg, names, gen, in, holder, on && launcher, front, ox, oy);
	show_frame(cfg, names, gen, in, holder, on && show, front, ox, oy);
}

static Config for_page(const Config *c, int page) {
	Config p = *c;
	if (page < PAGE_VIEWS && c->page[page]) p.view = c->page[page] - 1;
	return p;
}

// Engram has the next word. It finds each bubble where it left it, or at its new place in our layout, which it
// takes as the bubble's own and animates from there. A place or a size that isn't the one we wrote is SceShell's news.
void home_release(void) {
	if (home_page) return; // they are put away
	for (int i = 0; i < track_count; i++) tracks[i].there = false;
	Widget *scene = w_home();
	if (!scene || scene != home || !box || !w_visible(scene) || w_count(box) < 1) return;
	Widget *plane = w_child(box, 0);
	int count = plane ? w_count(plane) : 0;
	for (int i = 0; i < count && count <= HOME_PAGES_MAX; i++) {
		Widget *page = w_child(plane, i), *own = page && absf(w_pos(plane)[1] + w_pos(page)[1]) < PAGE_H * 1.6f ? bubbles_of(page) : 0;
		int n = own ? w_count(own) : 0;
		for (int b = 0; b < n && n <= KIDS_MAX; b++) {
			Widget *w = w_child(own, b);
			if (!is_bubble(w)) continue;
			Track *t = track(w);
			if (!t) { if ((t = track_new(w))) t->seen = frame; continue; } // before Engram has touched it
			t->there = true;
			t->seen = frame;
			uint32_t busy = w_busy(w);
			const float *p = w_pos(w), *s = w_scale(w);
			if (!same(p[0], t->lx) || !same(p[1], t->ly)) {
				t->bx = t->fx = t->ix = p[0]; t->by = t->fy = t->iy = p[1];
				if (!t->ours) { t->x = t->bx; t->y = t->by; }
			} else if (!(busy & BUSY_POS)) {
				bool moved = !same(t->x, t->fx) || !same(t->y, t->fy);
				if (moved) { t->fx = t->x; t->fy = t->y; }
				float x = moved ? t->x : t->ix, y = moved ? t->y : t->iy;
				if (!same(p[0], x) || !same(p[1], y)) w_set_pos(w, x, y);
			}
			if (!same_scale(s[0], t->lsx) || !same_scale(s[1], t->lsy)) {
				t->rs = t->isx = s[0]; t->isy = s[1];
				t->bsx = natural(s[0]); t->bsy = natural(s[1]);
			}
			else if (!(busy & BUSY_SCALE) && (!same_scale(s[0], t->isx) || !same_scale(s[1], t->isy))) w_set_scale(w, t->isx, t->isy);
		}
	}
}
// What Engram, or nobody, has done since
static void look_inside(void) { for (int i = 0; i < track_count; i++) if (tracks[i].there) { inner(&tracks[i]); left(&tracks[i]); } }

// ---- on our own page ----
// SceShell's bubbles are put away once, all together, and are neither moved nor read any more: what is on the screen
// is only ours. The page shows while the home screen does, follows its strip when a LiveArea opens, and gives way
// to the quick menu.
#define THEIR_BUBBLES 0xCBD8EDA5u // the group with the bubbles of every page
Widget *home_host(void) { return page_up ? w_page() : home_page ? 0 : w_home(); }
static void put_away(Widget *scene, bool on) {
	if (on == (away != 0) && !(on && !away_dots && frame % 30 == 0)) return;
	if (on) {
		if (!away && (away = find(scene, THEIR_BUBBLES, 0))) { w_away(away, true); LOG("the Vita's bubbles are put away\n"); }
		if (!away_dots && (away_dots = find(scene, PAGE_DOTS, 0))) w_away(away_dots, true);
	} else {
		w_away(away, false);
		if (away_dots) w_away(away_dots, false);
		away = away_dots = 0;
		LOG("the Vita's bubbles are back\n");
	}
}
// The PS button's cards: SceShell shows a row of the strip with them (found by psp2xmb). Believed once it has been seen hidden
#define CARDS_ROW 0x7D744DC2u
static bool cards_known;
static bool cards_up(void) {
	Widget *row = kid(strip, CARDS_ROW);
	if (!row) return false;
	if (!w_visible(row)) cards_known = true;
	return cards_known && w_visible(row);
}
// Is something above the home screen? It comes with the PS button or the power button, and goes with the PS button: what
// was there without them, or is still there after, is there always, and must not leave the home screen empty
static bool above(const Input *in) {
	static uint32_t was, last;
	static int presses, long_for;
	uint32_t keys = in->buttons & 0x40010000u;
	if (keys & ~was) { last = frame; presses++; }
	was = keys;
	bool over = w_overlay(), cards = cards_up();
	if (!over && !cards) { long_for = 0; if (frame - last > 60) presses = 0; return false; }
	long_for++;
	if ((presses == 0 && long_for > 180) || (presses && !(presses & 1) && frame - last > 150)) {
		log_line("home: something above it that is always there (%d, cards %d): not counted\n", over, cards);
		if (over) w_overlay_none();
		if (cards) cards_known = false;
		presses = long_for = 0;
		return false;
	}
	return true;
}
static void page_off(void) {
	w_page_show(false);
	page_up = home_page = false;
}

Config *home_config;
// Sony's bubbles are what is on the screen: neither a LiveArea nor a folder
static bool corners_calm(void) {
	if (!strip && frame % 30 == 0) strip = find(home, STRIP, 0);
	Widget *across = strip && w_count(strip) > 0 ? w_child(strip, 0) : 0;
	return across && absf(w_pos(across)[0]) < 3 && w_scale(across)[0] > 0.98f && !(box && folder_open(home, 0));
}
static void desk_frame_or_launcher(Config *cfg, const Names *names, uint32_t gen, const Input *in, Widget *holder, bool on, bool front, float ox, float oy);
// false: not for our page, the rest of home_frame goes on
static bool page_frame(Config *own, Config *cfg, const Names *names, uint32_t gen, const Input *in, Widget *scene, uint32_t pressed, bool select) {
	static int calm, waited;
	static uint32_t had[2];
	Widget *root = w_page();
	bool wanted = root && cfg->pages && cfg->pages != PAGES_APP && !in->stop;
	bool ready = names && names->count;
	waited = wanted && !ready ? waited + 1 : 0;
	if (waited > 900) wanted = false; // no list of the apps: better Sony's bubbles than nothing
	corners_frame(cfg, in, root && !wanted && cfg->style == STYLE_ORIGINAL && !in->stop && !edit && home_showing && !in->covered && !above(in) && corners_calm());
	if (!wanted) {
		if (page_held && strip) { w_hear(scene, had[0]); w_hear(strip, had[1]); }
		page_held = false;
		if (away) put_away(scene, false);
		if (home_page) { page_off(); pad_strip = pad_inject = 0; }
		return false;
	}
	if (!home_page) { home_page = true; shown_valid = false; tiles_forget(); LOG("our own page is in use\n"); }
	if (!strip && frame % 30 == 0) strip = find(scene, STRIP, 0);
	Widget *across = strip && w_count(strip) > 0 ? w_child(strip, 0) : 0;
	float x = across ? w_pos(across)[0] : 0, size = across ? w_scale(across)[0] : 1;
	bool over = above(in);
	bool seen = home_showing && ready && !over && absf(x) < 940.0f;
	bool front = seen && across && absf(x) < 3 && size > 0.98f && !in->covered;
	calm = front ? calm + 1 : 0;
	home_ours = true;
	home_front = front = calm > 8;
	if (cfg->combo && front && select && (pressed & (0x20 | 0x80))) {
		own->style = style_next(own->style, pressed & 0x20 ? 1 : -1);
		home_config_changed = 1;
		over_toast(STYLE_NAMES[text_language ? 1 : 0][own->style]);
	}
	// The finger is ours: Sony's page and its strip don't hear it meanwhile
	if (front != page_held && strip) {
		if (front) { had[0] = w_deaf(scene); had[1] = w_deaf(strip); }
		else { w_hear(scene, had[0]); w_hear(strip, had[1]); }
		page_held = front;
	}
	static int state = -1, said;
	int state_now = seen | front << 1 | over << 2 | in->covered << 3 | ready << 4 | home_showing << 5 | (across != 0) << 6;
	if (state_now != state && said < 60) { said++; log_line("page: shown %d, ours %d; above %d, covered %d, names %d, home %d, strip %d at %d\n", seen, front, over, in->covered, ready, home_showing, across != 0, (int)x); }
	state = state_now;
	static int touches;
	static bool touch_was;
	if (in->touch && !touch_was && touches < 10) { touches++; log_line("touch: %d %d, %s\n", (int)in->tx, (int)in->ty, front ? "ours" : "not ours"); }
	touch_was = in->touch;
	if (seen || away) put_away(scene, true); // only once there is something in their place
	page_up = seen;
	if (!seen) { w_page_show(false); if (!in->covered) pad_strip = pad_inject = 0; return true; }
	put_alpha(root, size < 0.98f ? size : 1);
	back_ready(root);
	tiles_layer(root, true);
	tiles_begin();
	desk_frame_or_launcher(cfg, names, gen, in, root, true, front, x, -16.0f); // the bar with the clock is above
	if (front && cfg->combo && select) { pad_strip |= PAF_DPAD; pad_inject = 0; }
	tiles_end();
	static int waits;
	if (front && tiles_missing() ? ++waits == 600 : (waits = 0)) log_line("pictures: %d still missing after 10 s (job %d, asked %d)\n", tiles_missing(), job.state, tile_asked);
	w_page_show(true); // once it is laid out
	return true;
}

void home_frame(Config *own, const Names *names, uint32_t gen, const Input *given) {
	static Config effective;
	static Input calm_in;
	static int style_was = -1, font_was;
	const Input *in = given;
	Config *cfg = &effective;
	home_config = own;
	config_style(own, cfg);
	if (cfg->pages == PAGES_APP && !home_hide) cfg->pages = PAGES_SONY;
	if (home_no_pictures && cfg->pages != PAGES_APP) cfg->pages = PAGES_SONY; // a page without its icons is no use: the Vita's own, this once
	frame++;
	text_font = cfg->style == STYLE_ANDROID ? own->a_font : own->style == STYLE_FLIX ? own->f_font : own->style == STYLE_BBN ? own->b_font : 0;
	text_font = text_font ? text_font + 1 : 0;
	if (style_was != cfg->style || font_was != text_font) { // everything is written and placed again
		if (style_was >= 0) anew = true;
		style_was = cfg->style;
		font_was = text_font;
	}
	home_ours = false;
	if (cfg->combo && (in->buttons & PAD_SELECT)) { calm_in = *in; calm_in.dir = DIR_NONE; calm_in.buttons &= ~0xF0u; in = &calm_in; } // these are for us
	home_front = false;
	Widget *scene = w_home();
	if (scene != home) { forget(); home = scene; if (scene) LOG("home page found\n"); }
	uint32_t pressed = given->buttons & ~pad_was;
	pad_was = given->buttons;
	home_showing = scene && w_visible(scene);
	// SceShell reads the buttons also with a game in front: nothing is kept from it then
	if (!home_showing || in->covered || in->stop) pad_strip = pad_inject = 0;
	if (!scene) { if (home_page) page_off(); return; }
	if (!home_showing && !in->stop) { // an app is in front: rest, but don't forget
		for (int i = 0; i < track_count; i++) tracks[i].seen = frame;
		corners_frame(cfg, in, false);
		if (page_up) { page_up = false; w_page_show(false); }
		return;
	}
	if (page_frame(own, cfg, names, gen, in, scene, pressed, (given->buttons & PAD_SELECT) != 0)) return;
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
	look_inside();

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

	if (own->combo && own->style == STYLE_CUSTOM && !in->stop && !edit && (in->buttons & PAD_SELECT) && (pressed & (PAD_L | PAD_R))) {
		int step = pressed & PAD_R ? 1 : VIEW_COUNT - 1;
		if (front_index < PAGE_VIEWS && own->page[front_index]) own->page[front_index] = (own->page[front_index] - 1 + step) % VIEW_COUNT + 1;
		else own->view = (own->view + step) % VIEW_COUNT;
		home_config_changed = 1;
	}
	// Is it the home screen that has the buttons and the finger?
	if (!strip && frame % 30 == 0) strip = find(scene, STRIP, 0);
	Widget *across = strip && w_count(strip) > 0 ? w_child(strip, 0) : 0;
	bool folder = folder_open(home, 0);
	bool in_front = across && absf(w_pos(across)[0]) < 3 && w_scale(across)[0] > 0.98f && !edit && !folder && !in->stop && !in->covered && !w_overlay();
	static int calm;
	calm = in_front ? calm + 1 : 0;
	home_front = in_front = calm > 8;
	if (cfg->combo && home_front && (given->buttons & PAD_SELECT) && (pressed & (0x20 | 0x80))) { // SELECT + right or left: the next style
		own->style = style_next(own->style, pressed & 0x20 ? 1 : -1);
		home_config_changed = 1;
		over_toast(STYLE_NAMES[text_language ? 1 : 0][own->style]);
	}
	bool desk = cfg->pages && (cfg->pages == PAGES_APP || (names && names->count)) && !edit && !folder && !in->stop;

	if (frame % 15 == 0 || in->stop) {
		bool hide = (cfg->dots || desk) && !in->stop && !edit;
		Widget *now = hide || dots ? find(scene, PAGE_DOTS, 0) : 0;
		if (hide && now && now != dots) w_set_alpha(now, 0);
		if (!hide && now && now == dots) w_set_alpha(now, 1);
		dots = hide ? now : 0;
	}
	home_ours = desk;
	back_ready(holder);
	if (cfg->shape || desk || cfg->view > VIEW_TIDY) tiles_layer(holder, true);
	tiles_begin();

	// All the apps on one page: SceShell's pages wait underneath, unseen and untouched
	static bool desk_was, held;
	static uint32_t had[4];
	Widget *under[4] = {scene, strip, holder, box};
	bool hold = desk && in_front;
	for (int i = 0; i < 4 && hold != held; i++) {
		if (!under[i]) continue;
		if (hold) had[i] = w_deaf(under[i]);
		else w_hear(under[i], had[i]);
	}
	held = hold;

	Config front_config = for_page(cfg, front_index);
	if (in->engram == ENGRAM_LOOSE || (in->engram_places && in->engram)) front_config.view = VIEW_VITA;
	Scene shot = {.c = &front_config};
	Front f = {.holder = holder, .plane = plane, .page = front, .index = front_index, .pages = count};
	bool walked = false;
	for (int i = 0; i < count; i++) {
		Widget *page = w_child(plane, i), *own = bubbles_of(page);
		int n = own ? w_count(own) : 0;
		if (n < 1 || n > KIDS_MAX) continue;
		if (desk) put_alpha(own, 0);
		else if (desk_was) put_alpha(own, 1);
		float at = offset + w_pos(page)[1], d = absf(at);
		int index = (int)((top - w_pos(page)[1]) / PAGE_H + 0.5f);
		if (desk || d > PAGE_H - REST) { // out of sight: as SceShell wants it
			for (int b = 0; (desk || track_count) && b < n; b++) {
				Widget *w = w_child(own, b);
				if (!is_bubble(w)) continue;
				give_back(w);
				veil(w, desk ? V_MUTE | V_OFF : 0);
			}
			continue;
		}
		Config c = for_page(cfg, index);
		if (in->engram == ENGRAM_LOOSE) { c.view = VIEW_VITA; c.shape = 0; }   // two would write the same places
		else if (in->engram_places && in->engram) c.view = VIEW_VITA; // Icon Placement lays them out already
		bool calm_page = !edit && !in->stop, on = (c.view != VIEW_VITA || c.shape) && calm_page;
		if (!c.shape && c.view > VIEW_TIDY) c.shape = SHAPE_CIRCLE; // names of ours need pictures of ours: Sony's come with their name under them
		uint32_t mask = 0, gone = 0, ids[SLOTS] = {0};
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
			const Name *name = calm_page && names ? names_find(names, index, slot) : 0;
			if (name && config_hidden(cfg, name->id)) gone |= 1u << slot;
			else if (w_focused(w)) focused = slot;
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
		mask &= ~gone;
		if (gone && c.view == VIEW_VITA && calm_page && in->engram != ENGRAM_LOOSE && !(in->engram_places && in->engram)) { // the others close the ranks
			c.view = VIEW_PACK;
			on = true;
		}

		int total = count_of(&c, mask);
		int cursor = index < PAGES ? cursors[index] : 0;
		if (focused >= 0) {
			cursor = index_of(&c, mask, focused);
			if (index < PAGES) cursors[index] = (uint8_t)cursor;
			if (!focus_seen) { focus_seen = true; log_line("a bubble is selected: the views can follow it\n"); }
		}
		if (cursor >= total) cursor = total ? total - 1 : 0;
		Scene v = {&c, mask, cursor, focused >= 0, d > REST};
		bool place = on && !busy && !lost, all = true;
		if (page == front) { walked = true; walk(&v, focused, in, place && c.view != VIEW_VITA && d <= REST && in_front); }
		bool step = page == front && nav.phase == 1;
		for (int b = 0; b < n; b++) {
			Widget *w = w_child(own, b);
			if (!is_bubble(w)) continue;
			float x, y;
			resting(w, &x, &y);
			int slot = grid_slot(x, y), how = 0;
			if (slot >= 0 && gone >> slot & 1 && !busy) { give_back(w); veil(w, V_FAINT | V_MUTE | V_OFF); continue; }
			const Name *name = names && slot >= 0 ? names_find(names, index, slot) : 0;
			if (place) {
				all = move(&v, w) && all;
				if (c.shape && slot >= 0) {
					Widget *chain[5] = {box, plane, page, w_child(page, 0), own};
					float px = w_pos(w)[0], py = w_pos(w)[1];
					for (int k = 0; k < 5; k++) { px += w_pos(chain[k])[0]; py += w_pos(chain[k])[1]; }
					Track *t = track(w);
					if (t && tile_show((index & 1) * SLOTS + slot, names, name, c.shape, px, py, w_scale(w)[0], t->dimmed ? t->la : 1)) { how |= V_FAINT; tile_turn(w_rot(w)); }
				}
				if (step && slot != nav.from && slot != nav.to) how |= V_OFF;
			} else give_back(w);
			veil(w, how);
		}
		if (step && nav.to >= 0) stand(own, n);
		if (page == front) {
			shot = v;
			shot.c = &front_config;
			f.own = own;
			f.n = n;
			// following views are ready while they turn, the others once they have arrived
			f.ready = place && d <= REST && (all || (shown_valid && shown.page == index && shown.c.view == c.view && shown_alpha > 0));
		}
	}
	if (!walked) { Scene none = {.c = &front_config}; walk(&none, -1, in, false); }
	desk_was = desk;
	if (in_front && cfg->combo && (given->buttons & PAD_SELECT)) { pad_strip |= PAF_DPAD; pad_inject = 0; }
	f.ready = f.ready && !folder && !desk;
	texts_step(&shot, names, gen, in, &f);
	float ox = w_pos(box)[0], oy = w_pos(box)[1];
	desk_frame_or_launcher(cfg, names, gen, in, holder, desk, in_front, ox, oy);
	tiles_end();

	int kept = 0;
	for (int i = 0; i < track_count; i++) if (frame - tracks[i].seen <= ((tracks[i].ours || veiled(&tracks[i])) ? 30 : 2)) tracks[kept++] = tracks[i];
	track_count = kept;
}
