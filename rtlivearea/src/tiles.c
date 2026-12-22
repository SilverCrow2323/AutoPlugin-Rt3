// Pictures of our own, over the bubbles or on the page with all the apps: the app's icon cut to a shape.
// They are 88 px, 8 bits a point, and 24 at most: SceShell has little memory for pictures to spare.
#include "home.h"

typedef struct { uint32_t key, failed; bool shown, set, asked; } Tile; // key: which icon and shape
Job job;
bool home_no_pictures; // the last start ended while it loaded one
static Tile tiles[TILES];
int tile_asked = -1; // which one is being made
static int idle;
static Widget *layer;
static bool layer_failed;

static uint32_t key_of(const Name *n, int shape) {
	uint32_t h = 2166136261u ^ (uint32_t)shape;
	for (int i = 0; i < ID_SIZE; i++) h = (h ^ (uint8_t)n->id[i]) * 16777619u;
	return h | 1;
}
void tiles_forget(void) {
	for (int i = 0; i < TILES; i++) tiles[i] = (Tile){0};
	layer = 0;
	tile_asked = -1;
	layer_failed = false;
}
void tiles_layer(Widget *holder, bool make) {
	layer = kid(holder, TILE_LAYER);
	if (layer || !make || layer_failed || home_no_pictures) return;
	layer = w_new(holder, "plane", TILE_LAYER, STYLE_PLANE);
	if (!layer) { layer_failed = true; log_line("no layer for the pictures\n"); return; }
	w_set_size(layer, 0, 0);
	w_set_pos(layer, 0, 0);
	w_deaf(layer);
	for (int i = 0; i < TILES; i++) {
		Widget *t = w_new(layer, "plane", TILE_ID + i, STYLE_PLANE);
		if (!t) { layer_failed = true; log_line("no plane %d\n", i); return; }
		w_set_size(t, 124, 124);
		w_set_color(t, 1, 1, 1, 1);
		w_set_alpha(t, 0);
		w_deaf(t);
	}
}
void tiles_begin(void) { for (int i = 0; i < TILES; i++) tiles[i].shown = false; }

bool tile_show(int k, const Names *names, const Name *name, int shape, float x, float y, float s, float a) {
	Widget *w = layer ? kid(layer, TILE_ID + (uint32_t)k) : 0;
	if (!w || !name || !name->id[0] || !shape || home_no_pictures) return false;
	Tile *t = &tiles[k];
	uint32_t key = key_of(name, shape);
	if (t->failed == key) return false;
	if (t->key != key) {
		if (tile_asked == k) return false; // the one before is still on its way
		t->key = key;
		t->set = t->asked = false;
	}
	if (!t->set) {
		if (!t->asked && job.state == JOB_NONE && tile_asked < 0) {
			name_icon(names, name, job.path, sizeof job.path);
			job.shape = shape;
			__sync_synchronize();
			job.state = JOB_ASKED;
			tile_asked = k;
			t->asked = true;
		}
		return false;
	}
	place_text(w, x, y, s, a);
	t->shown = true;
	return true;
}

void tiles_end(void) {
	if (tile_asked >= 0 && (job.state == JOB_DONE || job.state == JOB_FAILED)) {
		Tile *t = &tiles[tile_asked];
		Widget *w = layer ? kid(layer, TILE_ID + (uint32_t)tile_asked) : 0;
		bool ok = w && job.state == JOB_DONE && w_picture(w, job.png, job.size);
		t->set = ok;
		if (!ok) { t->failed = t->key; t->key = 0; log_line("no picture from %s\n", job.path); }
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
