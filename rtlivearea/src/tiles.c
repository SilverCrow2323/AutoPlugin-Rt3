// Pictures of our own, over the bubbles or on the page with all the apps: the app's icon cut to a shape.
// They are 80 px and 24 at most: SceShell has little memory for pictures to spare.
#include "home.h"

typedef struct { uint32_t key, used; bool shown, set, asked; } Tile; // key: which icon and shape
Job job;
bool home_no_pictures; // the last start ended while it loaded one
static Tile tiles[TILES];
int tile_asked = -1; // which one is being made
static int idle;
static Widget *layer, *last_tile;
static bool layer_failed, old_ones; // old_ones: on the page from before, with pictures nobody keeps count of
static uint32_t now;
static struct { uint32_t key, again; int tries; } bad[32]; // the icons that could not be shown: asked for again after a while, three times
Pictures pics;
static int bad_next;

static uint32_t key_of(const Name *n, int shape) {
	uint32_t h = 2166136261u ^ (uint32_t)shape;
	for (int i = 0; i < ID_SIZE; i++) h = (h ^ (uint8_t)n->id[i]) * 16777619u;
	return h | 1;
}
void tiles_forget(void) {
	for (int i = 0; i < TILES; i++) tiles[i] = (Tile){0};
	layer = last_tile = 0;
	tile_asked = -1;
	layer_failed = false;
	old_ones = true;
}
void tiles_layer(Widget *holder, bool make) {
	layer = kid(holder, TILE_LAYER);
	if (layer && old_ones) for (int i = 0; i < TILES; i++) { Widget *t = kid(layer, TILE_ID + (uint32_t)i); if (t) w_set_alpha(t, 0); }
	old_ones = false;
	if (layer || !make || layer_failed || home_no_pictures) return;
	layer = w_new(holder, "plane", TILE_LAYER, STYLE_PLANE);
	if (!layer) { layer_failed = true; log_line("no layer for the pictures\n"); return; }
	w_set_size(layer, 0, 0);
	w_set_pos(layer, 0, 0);
	w_ghost(layer, true);
	for (int i = 0; i < PANELS; i++) { // first, to lie under the icons
		Widget *t = w_new(layer, "plane", PANEL_ID + (uint32_t)i, STYLE_PLANE);
		if (!t) { layer_failed = true; return; }
		w_set_color(t, 1, 1, 1, 1);
		w_set_alpha(t, 0);
		w_ghost(t, true);
	}
	for (int i = 0; i < TILES; i++) {
		Widget *t = w_new(layer, "plane", TILE_ID + i, STYLE_PLANE);
		if (!t) { layer_failed = true; log_line("no plane %d\n", i); return; }
		w_set_size(t, 124, 124);
		w_set_color(t, 1, 1, 1, 1);
		w_set_alpha(t, 0);
		w_ghost(t, true);
	}
}
bool dress_in(Widget *w, int shape, int glyph) {
	static const uint8_t WHITE[4] = {255, 255, 255, 255};
	static uint8_t png[TILE_FILE];
	uint32_t key = 0x100u * (uint32_t)(shape + 1) + (uint32_t)glyph;
	if (w_reuse(w, key)) return true;
	if (shape == SHAPE_DOT) return w_keep(w, key, 0, 0);
	int size = shape == SHAPE_GLYPH ? image_glyph(glyph, WHITE, png) : shape == SHAPE_DISC ? image_panel(48, 48, 24, WHITE, png) : image_panel(48, 48, 13, WHITE, png);
	return size && w_keep(w, key, png, size);
}
Widget *panel(int k) { return layer ? kid(layer, PANEL_ID + (uint32_t)k) : 0; }
void tiles_begin(void) { now++; for (int i = 0; i < TILES; i++) tiles[i].shown = false; }

void tile_turn(const float *r) { // like the bubble under it, which Engram turns
	const float *now = last_tile ? w_rot(last_tile) : r;
	if (absf(now[0] - r[0]) + absf(now[1] - r[1]) + absf(now[2] - r[2]) > 0.0005f) w_set_rot(last_tile, r);
}
bool tile_show(int k, const Names *names, const Name *name, int shape, float x, float y, float s, float a) {
	if (!layer || !name || !name->id[0] || !shape || home_no_pictures) return false;
	uint32_t key = key_of(name, shape);
	for (int i = 0; i < 32; i++) if (bad[i].key == key && (bad[i].tries > 2 || now < bad[i].again)) return false;
	if (k < 0) { // the one that has it, else one that nobody has used for a frame
		for (int i = 0; i < TILES && k < 0; i++) if (tiles[i].key == key && tiles[i].used != now) k = i;
		for (int i = 0; i < TILES && k < 0; i++) if (!tiles[i].key) k = i;
		for (int i = 0; i < TILES; i++) if (tiles[i].used + 1 < now && i != tile_asked && (k < 0 || (tiles[k].key && tiles[k].key != key && tiles[i].used < tiles[k].used))) k = i;
		if (k < 0) return false;
	}
	Widget *w = kid(layer, TILE_ID + (uint32_t)k);
	if (!w) return false;
	Tile *t = &tiles[k];
	t->used = now;
	if (t->key != key) {
		if (tile_asked == k) return false; // the one before is still on its way
		t->key = key;
		t->set = t->asked = false;
	}
	if (!t->set) {
		if (!t->asked && job.state == JOB_NONE && !over_asked && tile_asked < 0) {
			name_icon(names, name, job.path, sizeof job.path);
			for (int i = 0; i < ID_SIZE; i++) job.id[i] = name->id[i];
			job.shape = shape;
			pics.asked++;
			__sync_synchronize();
			job.state = JOB_ASKED;
			tile_asked = k;
			t->asked = true;
		}
		return false;
	}
	place_text(w, x, y, s, a);
	last_tile = w;
	static const float UPRIGHT[4] = {0, 0, 0, 0};
	tile_turn(UPRIGHT);
	t->shown = true;
	return true;
}

int tiles_missing(void) { int n = 0; for (int i = 0; i < TILES; i++) n += tiles[i].used == now && !tiles[i].set; return n; }
void tiles_end(void) {
	// Asked before the home page was made again: nobody waits for it, and the ones after it were never asked for
	if (tile_asked < 0 && !over_asked && (job.state == JOB_DONE || job.state == JOB_FAILED)) { __sync_synchronize(); job.state = JOB_NONE; }
	if (tile_asked >= 0 && (job.state == JOB_DONE || job.state == JOB_FAILED)) {
		Tile *t = &tiles[tile_asked];
		Widget *w = layer ? kid(layer, TILE_ID + (uint32_t)tile_asked) : 0;
		bool ok = w && job.state == JOB_DONE && w_picture(w, job.png, job.size);
		t->set = ok;
		pics.made += ok;
		if (!ok && w && job.state == JOB_DONE) { // no room: the ones nobody has seen for longest give theirs back
			for (int i = 0; i < TILES; i++) if (tiles[i].set && !tiles[i].shown) { w_picture(kid(layer, TILE_ID + (uint32_t)i), 0, 0); tiles[i] = (Tile){0}; }
			t->key = 0;
			pics.no_room++;
		} else if (!ok) {
			int b = 0;
			while (b < 32 && bad[b].key != t->key) b++;
			if (b == 32) { b = bad_next++ % 32; bad[b].tries = 0; }
			bad[b].key = t->key; bad[b].tries++; bad[b].again = now + 600;
			pics.unread++;
			t->key = 0; log_line("no picture from %s\n", job.path); }
		tile_asked = -1;
		__sync_synchronize();
		job.state = JOB_NONE;
	}
	bool any = false;
	for (int i = 0; layer && i < TILES; i++) {
		if (tiles[i].shown || tiles[i].asked) any = true;
		if (!tiles[i].shown && tiles[i].set) put_alpha(kid(layer, TILE_ID + (uint32_t)i), 0);
	}
	if (any) for (int i = 0; i < TILES; i++) if (tiles[i].shown) { idle = 0; return; }
	if (!any || tile_asked >= 0 || ++idle < 300) return; // not in use for a while: the memory goes back
	for (int i = 0; i < TILES; i++) {
		if (tiles[i].set) w_picture(kid(layer, TILE_ID + (uint32_t)i), 0, 0);
		tiles[i] = (Tile){0};
	}
}
