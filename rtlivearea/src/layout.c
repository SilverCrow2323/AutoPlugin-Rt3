// Where each view puts the ten bubbles of a page, and their names.
// Paf's y points up; the middle of the page is 0,0; a page is 960 x 512; a bubble is 138 px.
#include "rla.h"

// The Vita's own 3-4-3 grid, as measured by Engram (badmanwazzy37, MIT)
static const float GRID[SLOTS][2] = {
	{-229, 158}, {0, 158}, {229, 158},
	{-336, 4}, {-112, 4}, {112, 4}, {336, 4},
	{-229, -150}, {0, -150}, {229, -150},
};
static const float SIZES[3] = {0.88f, 1.0f, 1.1f};
static const float TEXTS[3] = {0.85f, 1.0f, 1.15f};

// Ten points on an ellipse, from the top, clockwise: sin and cos of 36 degree steps
static const float SIN36[SLOTS] = {0, 0.5878f, 0.9511f, 0.9511f, 0.5878f, 0, -0.5878f, -0.9511f, -0.9511f, -0.5878f};
static const float COS36[SLOTS] = {1, 0.8090f, 0.3090f, -0.3090f, -0.8090f, -1, -0.8090f, -0.3090f, 0.3090f, 0.8090f};

int grid_slot(float x, float y) {
	for (int i = 0; i < SLOTS; i++) {
		float dx = x - GRID[i][0], dy = y - GRID[i][1];
		if (dx * dx + dy * dy <= 400.0f) return i;
	}
	return -1;
}
void grid_pos(int slot, float *x, float *y) { *x = GRID[slot][0]; *y = GRID[slot][1]; }

bool view_packs(int v) { return v != VIEW_VITA && v != VIEW_LABELS && v != VIEW_HONEY; }
bool view_follows(int v) { return v == VIEW_CROSS || v == VIEW_FLOW || v == VIEW_WHEEL || v == VIEW_DOCK || (v >= VIEW_STRIP && v < VIEW_COUNT); }

bool view_across(int v) { return v == VIEW_FLOW || v == VIEW_DOCK || (v >= VIEW_STRIP && v <= VIEW_SHELVES); }

float fsin(float x) {
	const float pi = 3.14159265f;
	int turns = (int)(x / (2 * pi) + (x < 0 ? -0.5f : 0.5f));
	x -= (float)turns * 2 * pi;
	float y = 4 / pi * x - 4 / (pi * pi) * x * (x < 0 ? -x : x);
	return 0.225f * (y * (y < 0 ? -y : y) - y) + y;
}
static float absf(float v) { return v < 0 ? -v : v; }

// How far i is from the selected one, the short way round
static int around(int i, int n, int cur) {
	int k = i - cur;
	if (k > n / 2) k -= n;
	if (k < -((n - 1) / 2)) k += n;
	return k;
}

Place layout_place(const Config *c, int i, int n, int cur) {
	Place p = {GRID[i][0], GRID[i][1], 1.0f, 1.0f};
	float k = SIZES[c->size];
	bool named = c->labels;
	if (n < 1) n = 1;
	if (cur > n - 1) cur = n - 1; // a slot with nothing in it, past the last one
	if (cur < 0) cur = 0;
	if (c->view == VIEW_PACK) return p;
	if (view_packs(c->view) && i > n - 1) i = n - 1;
	switch (c->view) {
	case VIEW_LABELS:
		p.s = 0.82f * (named && k > 1.05f ? 1.05f : k);
		p.y += named ? 14.0f : 0.0f;
		break;
	case VIEW_TIDY:
		p.x = -340.0f + 170.0f * (i % 5);
		p.y = (i < 5 ? 118.0f : -112.0f) + (named ? 14.0f : 0.0f);
		p.s = 1.0f * k;
		break;
	case VIEW_LIST2: // two columns, down the first and then the second
		p.x = i < 5 ? -368.0f : 40.0f;
		p.y = 196.0f - 98.0f * (i % 5);
		p.s = 0.62f * k;
		break;
	case VIEW_LIST1:
		p.x = -300.0f;
		p.y = 220.5f - 49.0f * i;
		p.s = 0.32f * k;
		break;
	case VIEW_HERO: // the first one big, the others 3 x 3
		if (i == 0) {
			p.x = -262.0f; p.y = 24.0f; p.s = 1.9f * k;
			if (p.s > 2.0f) p.s = 2.0f;
		} else {
			p.x = 60.0f + 150.0f * ((i - 1) % 3);
			p.y = 156.0f - 152.0f * ((i - 1) / 3);
			p.s = 0.9f * k;
		}
		break;
	case VIEW_HONEY: { // the same rows, closed up like a honeycomb
		int row = i < 3 ? 0 : i < 7 ? 1 : 2;
		int col = i - (row == 0 ? 0 : row == 1 ? 3 : 7);
		p.x = ((float)col - (row == 1 ? 1.5f : 1.0f)) * 164.0f * k;
		p.y = 4.0f + (1 - row) * 142.0f * (k > 1.05f ? 1.05f : k);
		p.s = 1.12f * k;
		if (p.s > 1.18f) p.s = 1.18f;
		break;
	}
	case VIEW_RING:
		p.x = 370.0f * SIN36[i];
		p.y = 2.0f + 184.0f * COS36[i];
		p.s = 0.78f * k;
		break;
	case VIEW_CROSS: { // pages across, the bubbles of this one down; what comes before the selected one goes above the bar
		int d = i - cur;
		p.x = -210.0f;
		if (d == 0) { p.y = 48.0f; p.s = 0.80f * k; }
		else if (d > 0) {
			int after = n - 1 - cur;
			float step = after > 1 ? 203.0f / (after - 1) : 46.0f;
			if (step > 46.0f) step = 46.0f;
			p.y = -30.0f - step * (d - 1);
			p.s = step / 46.0f * 0.33f * (k > 1.0f ? 1.0f : k);
			p.a = 0.85f;
		} else {
			p.y = d == -1 ? 190.0f : d == -2 ? 230.0f : 244.0f;
			p.s = d == -1 ? 0.33f : d == -2 ? 0.26f : 0.14f;
			p.a = d == -1 ? 0.7f : d == -2 ? 0.45f : 0.05f;
		}
		break;
	}
	case VIEW_FLOW: { // the selected one in the middle, the others smaller and smaller at the sides
		static const float X[6] = {0, 176, 278, 348, 398, 438}, S[6] = {1.55f, 0.98f, 0.62f, 0.44f, 0.32f, 0.26f};
		int d = around(i, n, cur), m = d < 0 ? -d : d;
		p.x = d < 0 ? -X[m] : X[m];
		p.y = 20.0f;
		p.s = S[m] * (k > 1.0f ? 1.0f : k);
		p.a = 1.0f - 0.1f * m;
		break;
	}
	case VIEW_WHEEL: { // on the rim of a wheel at the left edge
		static const float X[6] = {-210, -236, -300, -372, -424, -446}, Y[6] = {0, 104, 176, 218, 238, 243}, S[6] = {1.05f, 0.62f, 0.50f, 0.36f, 0.2f, 0.14f};
		int d = around(i, n, cur), m = d < 0 ? -d : d;
		p.x = X[m];
		p.y = d < 0 ? Y[m] : -Y[m];
		p.s = S[m] * (k > 1.0f ? 1.0f : k);
		p.a = 1.0f - 0.12f * m;
		break;
	}
	case VIEW_DOCK: { // a row at the bottom that grows around the selected one
		int d = i - cur, m = d < 0 ? -d : d;
		static const float S[3] = {1.30f, 0.82f, 0.62f}, X[3] = {0, 142, 238};
		float side = d < 0 ? -1.0f : 1.0f, x = m < 3 ? X[m] : X[2] + 72.0f * (m - 2);
		float before = cur < 3 ? X[cur] : X[2] + 72.0f * (cur - 2), after = n - 1 - cur < 3 ? X[n - 1 - cur] : X[2] + 72.0f * (n - 3 - cur);
		float small = m < 3 ? S[m] : 0.52f, fit = 1.0f;
		if (before + after > 860.0f) fit = 860.0f / (before + after);
		p.s = small * (k > 1.0f ? 1.0f : k) * fit;
		p.x = (side * x + (before - after) / 2) * fit;
		p.y = -230.0f + 69.0f * p.s;
		break;
	}
	case VIEW_CLOCK: // the time on the left, two columns on the right
		p.x = i % 2 ? 390.0f : 280.0f;
		p.y = 198.0f - 98.0f * (i / 2) - (i % 2 ? 6.0f : 0.0f);
		p.s = 0.68f * k;
		break;
	case VIEW_STAIRS:
		p.x = -390.0f + 72.0f * i;
		p.y = 212.0f - 47.0f * i;
		p.s = 0.46f * k;
		break;
	case VIEW_EDGES: // along the two sides: the wallpaper stays free
		p.x = i % 2 ? 420.0f : -420.0f;
		p.y = 196.0f - 98.0f * (i / 2);
		p.s = 0.66f * k;
		break;
	case VIEW_WAVE:
		p.x = -414.0f + 92.0f * i;
		p.y = 110.0f * SIN36[i];
		p.s = 0.66f * k;
		break;
	case VIEW_STRIP: { // a row that runs under the selected one, large at the left
		int d = i - cur;
		k = k > 1 ? 1 : k;
		p.x = d == 0 ? -340.0f : d > 0 ? -156.0f + 136.0f * (d - 1) : -560.0f + 136.0f * (d + 1);
		p.y = d == 0 ? 70.0f : 118.0f;
		p.s = (d == 0 ? 1.75f : 1.0f) * k;
		break;
	}
	case VIEW_CARDS: { // the same, small and along the top
		int d = i - cur;
		k = k > 1 ? 1 : k;
		p.x = d == 0 ? -400.0f : d > 0 ? -289.0f + 88.0f * (d - 1) : -540.0f + 88.0f * (d + 1);
		p.y = d == 0 ? 168.0f : 189.0f;
		p.s = (d == 0 ? 0.95f : 0.62f) * k;
		break;
	}
	case VIEW_TILES: { // large tiles, four and a bit in sight
		int most = n - 4, first = cur - 1;
		if (first > most) first = most;
		if (first < 0) first = 0;
		p.x = -360.0f + 204.0f * (i - first);
		p.y = 16.0f;
		p.s = (i == cur ? 1.56f : 1.48f) * (k > 1 ? 1 : k);
		break;
	}
	case VIEW_SHELVES: { // the selected one on top, the others on two shelves
		int j = i < cur ? i : i - 1;
		k = k > 1 ? 1 : k;
		if (i == cur) { p.x = -330.0f; p.y = 116.0f; p.s = 1.7f * k; }
		else { p.x = -340.0f + 170.0f * (j % 5); p.y = -70.0f - 122.0f * (j / 5); p.s = 0.86f * k; }
		break;
	}
	case VIEW_BROWSER: { // a list on the right, what it is on at the left
		int d = i - cur, m = d < 0 ? -d : d;
		k = k > 1 ? 1 : k;
		if (d == 0) { p.x = -290.0f; p.y = 0; p.s = 2.0f * k; }
		else { p.x = 20.0f; p.y = -47.0f * d; p.s = 0.3f * k; p.a = m > 5 ? 0.05f : 1 - 0.14f * m; }
		break;
	}
	}
	return p;
}

Label layout_label(const Config *c, int i, int n, int cur) {
	Label l = {0};
	if (!c->labels) return l;
	float half = 69.0f * layout_place(c, i, n, cur).s, t = TEXTS[c->text];
	switch (c->view) {
	case VIEW_VITA: // with pictures of our own, the bubble's name goes with it
		if (c->shape) return (Label){true, false, 0, -half - 9.0f, 190.0f, 0.66f * t, 1};
		break;
	case VIEW_LABELS: return (Label){true, false, 0, -half - 13.0f, 204.0f, 0.70f * t, 1};
	case VIEW_TIDY: return (Label){true, false, 0, -half - 14.0f, 160.0f, 0.66f * t, 1};
	case VIEW_LIST2: return (Label){true, true, 60.0f, 0, 296.0f, 1.0f * t, 1};
	case VIEW_LIST1: return (Label){true, true, 40.0f, 0, 600.0f, 1.05f * t, 1};
	case VIEW_HERO:
		if (i == 0) return (Label){true, false, 0, -half - 22.0f, 380.0f, 1.0f * t, 1};
		break;
	case VIEW_STAIRS: return (Label){true, true, 40.0f, 0, i < 8 ? 270.0f : i == 8 ? 240.0f : 178.0f, 0.95f * t, 1};
	case VIEW_CROSS: {
		int d = i - cur;
		if (d == 0) return (Label){true, true, 74.0f, 0, 560.0f, 1.45f * t, 1};
		if (d > 0) return (Label){true, true, 74.0f, 0, 560.0f, (n - 1 - cur > 7 ? 0.78f : 0.9f) * (t > 1 ? 1 : t), 0.6f};
		return (Label){true, true, 74.0f, 0, 560.0f, 0.85f, d == -1 ? 0.45f : 0};
	}
	case VIEW_WHEEL: {
		int d = around(i, n, cur), m = d < 0 ? -d : d;
		return (Label){true, true, half + 22.0f, 0, 520.0f, m == 0 ? 1.45f * t : 0.95f * (t > 1 ? 1 : t), m == 0 ? 1 : m == 1 ? 0.7f : m == 2 ? 0.4f : 0};
	}
	case VIEW_STRIP: if (i == cur) return (Label){true, true, -half * 0.93f, -half - 30.0f, 780.0f, 1.5f * t, 1}; break;
	case VIEW_CARDS: if (i == cur) return (Label){true, true, -half * 0.93f, -270.0f, 860.0f, 2.0f * t, 1}; break;
	case VIEW_TILES: if (i == cur) return (Label){true, false, 0, half + 24.0f, 236.0f, 0.95f * (t > 1 ? 1 : t), 1}; break;
	case VIEW_SHELVES: if (i == cur) return (Label){true, true, half + 22.0f, 20.0f, 640.0f, 1.6f * t, 1}; break;
	case VIEW_BROWSER: {
		int d = i - cur, m = d < 0 ? -d : d;
		if (d == 0) return (Label){true, true, 300.0f, 0, 450.0f, 1.35f * t, 1};
		return (Label){true, true, 34.0f, 0, 420.0f, 0.95f * (t > 1 ? 1 : t), m > 5 ? 0 : 0.9f - 0.13f * m};
	}
	}
	return l;
}

Spot layout_caption(const Config *c) {
	float t = TEXTS[c->text];
	switch (c->labels ? c->view : -1) {
	case VIEW_HONEY: return (Spot){true, 0, -236.0f, 700.0f, 0.85f * t};
	case VIEW_RING: return (Spot){true, 0, 2.0f, 420.0f, 1.2f * t};
	case VIEW_FLOW: return (Spot){true, 0, -140.0f, 800.0f, 1.3f * t};
	case VIEW_DOCK: return (Spot){true, 0, 0, 800.0f, 1.5f * t};
	case VIEW_CLOCK: return (Spot){true, -160.0f, -170.0f, 560.0f, 0.95f * t};
	case VIEW_EDGES: return (Spot){true, 0, -225.0f, 640.0f, 1.0f * t};
	case VIEW_WAVE: return (Spot){true, 0, -215.0f, 800.0f, 1.2f * t};
	}
	return (Spot){0};
}

// ---- buttons: from one bubble to the next ----
int nav_next(const Config *c, uint32_t have, int n, int cur, int dir) {
	int step = dir == DIR_DOWN || dir == DIR_RIGHT ? 1 : -1;
	bool across = dir == DIR_LEFT || dir == DIR_RIGHT;
	switch (c->view) {
	case VIEW_SHELVES: // the same order, five to a shelf
		if (!across) step *= 5;
		break;
	case VIEW_LIST1: case VIEW_CROSS: case VIEW_WHEEL: case VIEW_BROWSER:
		if (across) return -1;
		break;
	case VIEW_FLOW:
		return across && n > 1 ? (cur + step + n) % n : -1;
	case VIEW_DOCK: case VIEW_WAVE: case VIEW_STRIP: case VIEW_CARDS: case VIEW_TILES:
		if (!across) return -1;
		break;
	case VIEW_STAIRS: break;
	case VIEW_LIST2:
		if (across) {
			if (step > 0) return cur < 5 && n > 5 ? (cur + 5 < n ? cur + 5 : n - 1) : -1;
			return cur >= 5 ? cur - 5 : -1;
		}
		break;
	default: { // the nearest on that side
		Place from = layout_place(c, cur, n, cur);
		int best = -1;
		float least = 1e9f;
		for (int i = 0; i < SLOTS; i++) {
			if (i == cur || !(have >> i & 1)) continue;
			Place p = layout_place(c, i, n, cur);
			float dx = p.x - from.x, dy = p.y - from.y;
			float along = dir == DIR_UP ? dy : dir == DIR_DOWN ? -dy : dir == DIR_LEFT ? -dx : dx, aside = absf(across ? dy : dx);
			if (along < 20.0f || aside > along * 2.4f) continue;
			float cost = along + aside * 1.6f;
			if (cost < least) { least = cost; best = i; }
		}
		return best;
	}
	}
	int to = cur + step;
	return to >= 0 && to < n ? to : -1;
}

// ---- all the apps on one page ----
typedef struct { int columns, rows; float x, dx, y, dy; } Table;
static const Table TABLES[3] = {{6, 3, -375, 150, 152, 158}, {1, 10, -300, 0, 220.5f, 49}, {2, 5, -368, 408, 196, 98}};

int desk_style(const Config *c) {
	return view_follows(c->view) ? DESK_FOLLOW : c->view == VIEW_LIST1 || c->view == VIEW_STAIRS ? DESK_LIST1 : c->view == VIEW_LIST2 ? DESK_LIST2 : DESK_GRID;
}
float desk_pitch(const Config *c) { int s = desk_style(c); return s == DESK_FOLLOW ? 80.0f : TABLES[s].dy; }
// The views that turn show ten of them at a time, the selected one fifth
#define WINDOW 4

Place desk_place(const Config *c, int i, int cur, float scroll) {
	int style = desk_style(c);
	if (style == DESK_FOLLOW) return layout_place(c, i - cur + WINDOW, SLOTS, WINDOW);
	const Table *t = &TABLES[style];
	Place p = {t->x + t->dx * (i % t->columns), t->y - t->dy * ((float)(i / t->columns) - scroll), 0, 1};
	Config like = *c;
	like.view = style == DESK_LIST1 ? VIEW_LIST1 : VIEW_LIST2;
	p.s = style == DESK_GRID ? 0.86f * SIZES[c->size] : layout_place(&like, 0, 10, 0).s;
	if (style == DESK_GRID && p.s > 0.9f) p.s = 0.9f;
	if (style == DESK_GRID && !c->labels) p.y -= 10.0f;
	float out = absf(p.y) + 64.0f * p.s - 246.0f; // it fades as it leaves the page
	if (out > 0) p.a = 1.0f - out / (64.0f * p.s);
	if (p.a < 0) p.a = 0;
	return p;
}
Label desk_label(const Config *c, int i, int cur, float scroll) {
	int style = desk_style(c);
	if (!c->labels) return (Label){0};
	if (style == DESK_FOLLOW) return layout_label(c, i - cur + WINDOW, SLOTS, WINDOW);
	Place p = desk_place(c, i, cur, scroll);
	float t = TEXTS[c->text];
	if (style == DESK_GRID) return (Label){true, false, 0, -64.0f * p.s - 14.0f, 142.0f, 0.62f * t, p.a};
	return style == DESK_LIST1 ? (Label){true, true, 40.0f, 0, 600.0f, 1.05f * t, p.a} : (Label){true, true, 60.0f, 0, 296.0f, 1.0f * t, p.a};
}
void desk_range(const Config *c, int total, int cur, float scroll, int *first, int *last) {
	int style = desk_style(c);
	if (style == DESK_FOLLOW) { *first = cur - WINDOW; *last = cur - WINDOW + SLOTS; }
	else {
		const Table *t = &TABLES[style];
		int top = (int)(scroll + 0.001f);
		*first = top * t->columns;
		*last = (top + t->rows + (scroll - (float)top > 0.002f)) * t->columns;
	}
	if (*first < 0) *first = 0;
	if (*last > total) *last = total;
}
float desk_limit(const Config *c, int total) {
	int style = desk_style(c);
	if (style == DESK_FOLLOW) return 0;
	int rows = (total + TABLES[style].columns - 1) / TABLES[style].columns - TABLES[style].rows;
	return rows > 0 ? (float)rows : 0;
}
float desk_scroll(const Config *c, int total, int cur, float scroll) {
	int style = desk_style(c);
	if (style == DESK_FOLLOW) return 0;
	float row = (float)(cur / TABLES[style].columns), most = desk_limit(c, total);
	if (scroll > row) scroll = row;
	if (scroll < row - (float)(TABLES[style].rows - 1)) scroll = row - (float)(TABLES[style].rows - 1);
	return scroll < 0 ? 0 : scroll > most ? most : scroll;
}
int desk_next(const Config *c, int total, int cur, int dir) {
	int style = desk_style(c), step = dir == DIR_DOWN || dir == DIR_RIGHT ? 1 : -1;
	bool across = dir == DIR_LEFT || dir == DIR_RIGHT;
	if (style == DESK_FOLLOW) { if (c->view == VIEW_SHELVES) step *= across ? 1 : 5; else if (across != view_across(c->view)) return -1; }
	else {
		int columns = TABLES[style].columns;
		if (across && columns == 1) return -1;
		if (across && (step > 0 ? cur % columns == columns - 1 : cur % columns == 0)) return -1;
		if (!across) {
			if (step > 0 && cur + columns >= total) return cur / columns < (total - 1) / columns ? total - 1 : -1; // a short last row
			step *= columns;
		}
	}
	int to = cur + step;
	return to >= 0 && to < total ? to : -1;
}
