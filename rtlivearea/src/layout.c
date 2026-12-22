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
bool view_follows(int v) { return v == VIEW_CROSS || v == VIEW_FLOW || v == VIEW_WHEEL || v == VIEW_DOCK; }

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
	}
	return p;
}

Label layout_label(const Config *c, int i, int n, int cur) {
	Label l = {0};
	if (!c->labels) return l;
	float half = 69.0f * layout_place(c, i, n, cur).s, t = TEXTS[c->text];
	switch (c->view) {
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

// progress: 0 at rest, 1 a whole page above the screen, -1 below
void layout_scroll(int effect, float progress, int i, Place *p) {
	float m = absf(progress);
	if (m > 1) m = 1;
	switch (effect) {
	case 1: p->a *= m > 0.8f ? 0 : 1 - m * 1.25f; break;                                                   // fade
	case 2: p->s *= 1 - 0.75f * m; p->x *= 1 - 0.4f * m; p->a *= 1 - 0.6f * m; break;                      // zoom
	case 3: p->x += progress * (60.0f + 70.0f * (i % 5)); p->a *= 1 - 0.5f * m; break;                     // cascade
	case 4: p->x += SIN36[i] * 520.0f * m; p->y += COS36[i] * 260.0f * m; p->a *= 1 - 0.8f * m; break;     // scatter
	case 5: p->x += (i & 1 ? 760.0f : -760.0f) * m; break;                                                 // sides
	case 6: {                                                                                             // whirl
		float a = progress * 3.0f, s = fsin(a), c = fsin(a + 1.5708f), x = p->x, y = p->y, k = 1 - 0.8f * m;
		p->x = (x * c - y * s) * k;
		p->y = (x * s + y * c) * k;
		p->s *= 1 - 0.7f * m;
		break;
	}
	}
}
