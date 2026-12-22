// "All on one page": every app, also those in folders, on a page of ours that scrolls. It has its own
// pictures, names, buttons and touch, and asks for an app by its title id. SceShell's pages stay as they
// are underneath, and Triangle still opens their edit mode.
#include "home.h"

#define LISTED 12
enum { D_SIDE = TILES, D_CAPTION = TILES + LISTED, D_COUNT };

typedef struct { uint32_t key; float x, y, s, a; bool on; } Cell;
static Cell cells[TILES];
static uint16_t all[NAMES_MAX];
static const uint16_t *order = all;
static int all_count, total, cursor, part_first;
static uint32_t order_gen;
static Config last;
static bool ready, used_buttons, failed;
static uint32_t written[D_COUNT];
static float scroll, target, speed, shown;
static struct { bool down, moved, dead; float x, y, x0, y0, was; int frames; } finger;
static int rest;

void desk_forget(void) {
	ready = failed = false;
	finger.down = false;
	shown = 0;
	for (int i = 0; i < D_COUNT; i++) written[i] = 0;
	for (int i = 0; i < TILES; i++) cells[i].key = 0;
}

static int letter(uint16_t c) { return c >= 'a' && c <= 'z' ? c - 32 : c; }
static bool later(const Name *a, const Name *b) {
	for (int i = 0; i < NAME_MAX; i++) {
		int x = i < a->len ? letter(a->text[i]) : 0, y = i < b->len ? letter(b->text[i]) : 0;
		if (x != y) return x > y;
		if (!x) return false;
	}
	return false;
}
int desk_apps(const Config *c, const Names *names, uint32_t gen, const uint16_t **out) {
	static Config had;
	static bool any;
	bool same = any && gen == order_gen && c->sort == had.sort;
	for (int i = 0; same && i < HIDES; i++) for (int k = 0; k < ID_SIZE; k++) same = same && c->hide[i][k] == had.hide[i][k];
	if (!same) {
		all_count = names_apps(names, c, all, NAMES_MAX);
		for (int i = 1; c->sort && i < all_count; i++) {
			uint16_t v = all[i];
			int k = i;
			for (; k && later(&names->list[all[k - 1]], &names->list[v]); k--) all[k] = all[k - 1];
			all[k] = v;
		}
		order_gen = gen;
		had = *c;
		any = true;
		ready = false;
	}
	if (out) *out = all;
	return all_count;
}
int desk_chosen(void) { return cursor >= 0 && cursor < total ? order[cursor] : -1; }

static void open_app(const Names *names) {
	if (cursor < 0 || cursor >= total || rest) return;
	const Name *n = &names->list[order[cursor]];
	for (int i = 0; i < ID_SIZE; i++) home_open[i] = n->id[i];
	rest = 90; // one press, one app
}

static Widget *texts(Widget *holder, bool make) {
	Widget *layer = kid(holder, DESK_LAYER);
	if (layer || !make || failed) return layer;
	layer = w_new(holder, "plane", DESK_LAYER, STYLE_PLANE);
	if (!layer) { failed = true; log_line("no layer for the page with all the apps\n"); return 0; }
	w_set_size(layer, 0, 0);
	w_set_pos(layer, 0, 0);
	w_set_alpha(layer, 0);
	w_deaf(layer);
	for (int i = 0; i < D_COUNT; i++) {
		Widget *t = w_new(layer, "text", DESK_ID + (uint32_t)i, i >= D_SIDE && i < D_CAPTION ? STYLE_LEFT : STYLE_CENTRE);
		if (!t) { failed = true; log_line("no text %d for the page with all the apps\n", i); return layer; }
		w_set_alpha(t, 0);
		w_deaf(t);
	}
	return layer;
}

void desk_ready(Widget *holder) { texts(holder, true); }

static int under(const Config *c, float x, float y, int first, int end) {
	int style = desk_style(c);
	for (int i = first; i < end; i++) {
		Place p = desk_place(c, i, cursor, scroll);
		float w = 66.0f * p.s, dx = x - p.x, dy = y - p.y;
		if (p.a < 0.3f || dy > w || dy < -w - (style == DESK_GRID ? 26.0f : 0) || dx < -w) continue;
		if (dx < (style == DESK_LIST1 ? 700.0f : style == DESK_LIST2 ? 380.0f : w)) return i;
	}
	return -1;
}

static void touch(const Config *c, const Names *names, const Input *in, int first, int end, Part *part) {
	bool across = c->view == VIEW_FLOW || c->view == VIEW_DOCK, turns = desk_style(c) == DESK_FOLLOW;
	float x = in->tx, y = in->ty + 16.0f; // the page begins below the status bar
	if (in->touch && !finger.down) {
		finger.down = true;
		finger.moved = false;
		finger.dead = in->ty > 236.0f; // the status bar is Sony's
		finger.x = finger.x0 = x;
		finger.y = finger.y0 = y;
		finger.was = scroll;
		finger.frames = 0;
		speed = 0;
		return;
	}
	if (!finger.down) return;
	if (in->touch) {
		finger.frames++;
		if (part && part->cancel) finger.dead = true;
		if (part && finger.frames == 36 && !finger.moved && !finger.dead) {
			int hit = under(c, x, y, first, end);
			finger.dead = true;
			if (hit >= 0) { cursor = hit; part->held = true; }
		}
		if (absf(x - finger.x0) > 14.0f || absf(y - finger.y0) > 14.0f) finger.moved = true;
		if (finger.moved && !finger.dead) {
			used_buttons = false;
			if (turns) { // a bubble for every so much of finger
				float far = across ? finger.x0 - x : y - finger.y0;
				if (absf(far) > 70.0f) {
					int to = cursor + (far > 0 ? 1 : -1);
					if (to >= 0 && to < total) cursor = to;
					finger.x0 = x;
					finger.y0 = y;
				}
			} else {
				speed = (y - finger.y) / desk_pitch(c);
				scroll += speed;
				target = scroll;
			}
		}
		finger.x = x;
		finger.y = y;
		return;
	}
	finger.down = false;
	if (finger.moved || finger.dead || finger.frames > 45 || (part && part->cancel)) return;
	speed = 0;
	int hit = under(c, finger.x, finger.y, first, end);
	if (hit < 0) return;
	if (turns && hit != cursor) { cursor = hit; return; } // to the middle first
	cursor = hit;
	open_app(names);
}

void desk_frame(const Config *c, const Names *names, uint32_t gen, const Input *in, Widget *holder, bool on, bool front, float ox, float oy, Part *part) {
	static bool fresh = true;
	Widget *layer = texts(holder, on);
	if (rest) rest--;
	if (!on || !layer || failed) {
		if (layer && shown > 0) { shown = 0; w_set_alpha(layer, 0); }
		fresh = true;
		return;
	}
	pad_inject = 0;
	pad_strip = front ? PAF_DPAD | PAF_CROSS | PAF_CIRCLE | PAF_L | PAF_R : 0;
	bool same_look = c->view == last.view && c->size == last.size && c->labels == last.labels && c->text == last.text && c->color == last.color;
	int many = desk_apps(c, names, gen, 0);
	if (part && part->first != part_first) ready = false;
	bool same_list = ready;
	part_first = part ? part->first : 0;
	order = all + part_first;
	total = part ? part->count : many;
	if (!same_list || !same_look) {
		for (int i = 0; i < D_COUNT; i++) written[i] = 0;
		if (cursor >= total) cursor = total ? total - 1 : 0;
		scroll = target = desk_scroll(c, total, cursor, scroll);
	}
	last = *c;
	ready = true;
	if (!total) return;

	int dir = front ? steps(in, fresh) : DIR_NONE;
	static bool ok_was = true;
	static uint32_t pad_was;
	uint32_t pressed = in->buttons & ~pad_was;
	pad_was = in->buttons;
	if (front) {
		int jump = !part && !(in->buttons & 1) ? (pressed & 0x200 ? 1 : pressed & 0x100 ? -1 : 0) : 0; // L and R, without SELECT
		if ((dir != DIR_NONE || jump) && !used_buttons) used_buttons = true;
		else if (dir != DIR_NONE) { int to = desk_next(c, total, cursor, dir); if (to >= 0) cursor = to; else if (part && dir >= DIR_LEFT) part->edge = dir; }
		if (part && pressed & 0x8000) used_buttons = part->held = true;
		if (jump) { cursor += jump * (desk_style(c) == DESK_GRID ? 18 : 10); cursor = cursor < 0 ? 0 : cursor > total - 1 ? total - 1 : cursor; }
		if (dir != DIR_NONE || jump) { speed = 0; target = desk_scroll(c, total, cursor, target); }
		if (in->ok && !ok_was && !fresh) { if (used_buttons) open_app(names); else used_buttons = true; }
		fresh = false;
	} else { finger.down = false; fresh = true; }
	ok_was = in->ok;
	int first, end;
	desk_range(c, total, cursor, scroll < 0 ? 0 : scroll, &first, &end);
	if (front) touch(c, names, in, first, end, part);

	float most = desk_limit(c, total);
	if (!finger.down) {
		if (absf(speed) > 0.002f) { scroll += speed; speed *= 0.94f; target = scroll; }
		else target += ((float)(int)(target + 0.5f) - target) * 0.2f; // it comes to rest on a row
	}
	if (target < 0) target = 0;
	if (target > most) target = most;
	scroll = finger.down && finger.moved ? (scroll < 0 ? 0 : scroll > most ? most : scroll) : scroll + (target - scroll) * (c->anim ? 0.28f : 1.0f);
	if (absf(target - scroll) < 0.003f) scroll = target;
	desk_range(c, total, cursor, scroll, &first, &end);

	bool turns = desk_style(c) == DESK_FOLLOW;
	int budget = 4; // laying out text costs
	for (int i = 0; i < TILES; i++) cells[i].on = false;
	static bool lit[D_COUNT];
	for (int i = 0; i < D_COUNT; i++) lit[i] = false;
	for (int i = first; i < end; i++) {
		Cell *e = &cells[i % TILES];
		const Name *name = &names->list[order[i]];
		Place p = desk_place(c, i, cursor, scroll);
		Label l = desk_label(c, i, cursor, scroll);
		bool chosen = i == cursor && (used_buttons || turns);
		if (chosen && !turns) p.s *= 1.08f + 0.05f * (float)c->zoom;
		if (used_buttons && !chosen) p.a *= 1 - 0.3f * (float)c->dim;
		uint32_t key = (uint32_t)i + 1;
		float k = c->anim ? 0.26f : 1.0f;
		if (e->key != key) { *e = (Cell){key, p.x, p.y, p.s, 0, true}; }
		e->on = true;
		if (turns) { e->x += (p.x - e->x) * k; e->y += (p.y - e->y) * k; } else { e->x = p.x; e->y = p.y; }
		e->s += (p.s - e->s) * k;
		e->a += (p.a - e->a) * k;
		tile_show(-1, names, name, c->shape ? c->shape : SHAPE_CIRCLE, ox + e->x, oy + e->y, e->s, e->a * shown);
		if (!l.shown) continue;
		int at = l.side ? D_SIDE + i % LISTED : i % TILES;
		Widget *t = kid(layer, DESK_ID + (uint32_t)at);
		if (!t) continue;
		if (written[at] != key) {
			if (!budget) continue;
			budget--;
			write_text(t, name, turns ? 520.0f : l.w, turns ? 1.45f : l.s, l.side, c->color);
			written[at] = key;
		}
		lit[at] = true;
		float wide = l.side ? ((turns ? 520.0f / 1.45f : l.w / l.s) + 20.0f) * l.s : 0;
		place_text(t, ox + e->x + l.x + wide / 2, oy + e->y + l.y, chosen && !turns && !l.side ? l.s * 1.08f : l.s, l.a * (used_buttons && !chosen && !turns ? 0.75f : 1));
	}
	Spot cap = turns ? layout_caption(c) : (Spot){0};
	if (cap.shown) {
		Widget *t = kid(layer, DESK_ID + D_CAPTION);
		if (written[D_CAPTION] != (uint32_t)cursor + 1) { write_text(t, &names->list[order[cursor]], cap.w, cap.s, false, c->color); written[D_CAPTION] = (uint32_t)cursor + 1; }
		place_text(t, ox + cap.x, oy + cap.y, cap.s, 1);
		lit[D_CAPTION] = true;
	}
	for (int i = 0; i < D_COUNT; i++) if (!lit[i]) put_alpha(kid(layer, DESK_ID + (uint32_t)i), 0);
	for (int i = 0; i < TILES; i++) if (!cells[i].on) cells[i].key = 0;
	shown += 0.1f;
	if (shown > 1) shown = 1;
	put_alpha(layer, shown);
}
