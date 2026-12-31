// Tai Zeppelin - drawing on a picture of 960 x 544. MIT licence.
// The file that includes this has `screen`, and the buttons' names from zep.h or bb.h.
#pragma once
#pragma GCC optimize("O2")
#include "font.h"
#define DRAW static __attribute__((unused))
extern uint32_t *screen;

#define W 960
#define H 544
// ABGR
#define RGB(r, g, b) (0xFF000000u | (b) << 16 | (g) << 8 | (r))
#define C_TEXT RGB(224, 236, 242)
#define C_DIM RGB(112, 136, 156)
#define C_CYAN RGB(28, 230, 186)
#define C_MAGENTA RGB(236, 64, 160)
#define C_RED RGB(255, 74, 88)
#define C_GREEN RGB(80, 230, 120)
#define C_AMBER RGB(255, 178, 60)
#define C_PANEL RGB(9, 20, 36)
#define C_LINE RGB(26, 58, 78)
#define C_SEL RGB(12, 78, 74)

DRAW uint32_t mix(uint32_t a, uint32_t b, int n) {        // n: 0 = a, 15 = b
	uint32_t r = ((a & 0xFF) * (15 - n) + (b & 0xFF) * n) / 15, g = ((a >> 8 & 0xFF) * (15 - n) + (b >> 8 & 0xFF) * n) / 15;
	uint32_t bl = ((a >> 16 & 0xFF) * (15 - n) + (b >> 16 & 0xFF) * n) / 15;
	return 0xFF000000u | bl << 16 | g << 8 | r;
}
DRAW void box(int x, int y, int w, int h, uint32_t c) {
	if (x < 0) w += x, x = 0;
	if (y < 0) h += y, y = 0;
	if (x + w > W) w = W - x;
	if (y + h > H) h = H - y;
	for (int j = 0; j < h; j++) { uint32_t *p = screen + (y + j) * W + x; for (int i = 0; i < w; i++) *p++ = c; }
}
DRAW void frame_box(int x, int y, int w, int h, uint32_t fill, uint32_t line) {
	box(x, y, w, h, fill);
	box(x, y, w, 1, line); box(x, y + h - 1, w, 1, line); box(x, y, 1, h, line); box(x + w - 1, y, 1, h, line);
	// brighter corners
	uint32_t c = mix(line, C_CYAN, 10);
	box(x, y, 14, 2, c); box(x, y, 2, 14, c); box(x + w - 14, y + h - 2, 14, 2, c); box(x + w - 2, y + h - 14, 2, 14, c);
}
DRAW const char *next_char(const char *s, unsigned *c) {
	const uint8_t *p = (const uint8_t *)s;
	if (p[0] < 0x80) { *c = p[0]; return s + 1; }
	if ((p[0] & 0xE0) == 0xC0 && (p[1] & 0xC0) == 0x80) { *c = (p[0] & 31u) << 6 | (p[1] & 63u); return s + 2; }
	if ((p[0] & 0xF0) == 0xE0 && (p[1] & 0xC0) == 0x80 && (p[2] & 0xC0) == 0x80) { *c = (p[0] & 15u) << 12 | (p[1] & 63u) << 6 | (p[2] & 63u); return s + 3; }
	*c = '?';
	return s + 1;
}
DRAW const Glyph *glyph(const Font *f, unsigned c) {
	int a = 0, b = f->n - 1;
	while (a <= b) {
		int m = (a + b) / 2;
		if (f->g[m].code == c) return &f->g[m];
		if (f->g[m].code < c) a = m + 1; else b = m - 1;
	}
	return c == '?' ? NULL : glyph(f, '?');
}
DRAW int width(const Font *f, const char *s) {
	unsigned c;
	int w = 0;
	while (*s) { s = next_char(s, &c); const Glyph *g = glyph(f, c); if (g) w += g->step; }
	return w;
}
static int slant;                                                     // 1: italics
// most: widest it can be, 0 = no limit. Longer texts end with ..
DRAW int say(const Font *f, int x, int y, const char *s, uint32_t col, int most) {
	int cut = most && width(f, s) > most, dots = cut ? width(f, "..") : 0, x0 = x;
	unsigned c;
	while (*s) {
		const char *after = next_char(s, &c);
		const Glyph *g = glyph(f, c);
		if (!g) { s = after; continue; }
		if (cut && x + g->step - x0 > most - dots) { cut = 0; s = ".."; most = 0; continue; }
		for (int j = 0, k = 0; j < g->h; j++) for (int i = 0; i < g->w; i++, k++) {
			int a = f->px[g->at + k / 2] >> (k & 1 ? 0 : 4) & 15, px = x + g->x + i + (slant ? (f->line - g->y - j) / 5 : 0), py = y + g->y + j;
			if (a && px >= 0 && px < W && py >= 0 && py < H) screen[py * W + px] = mix(screen[py * W + px], col, a);
		}
		x += g->step;
		s = after;
	}
	return x;
}
DRAW void say_right(const Font *f, int x, int y, const char *s, uint32_t col, int most) {
	int w = width(f, s);
	say(f, x - (most && w > most ? most : w), y, s, col, most);
}
DRAW int wrap(const Font *f, int x, int y, const char *s, uint32_t col, int most, int lines) {
	char row[200];
	while (*s && lines-- > 0) {
		int n = 0, good = 0;
		for (;;) {
			int k = n;
			while (s[k] && s[k] != ' ' && k < 198) k++;
			for (int i = 0; i < k; i++) row[i] = s[i];
			row[k] = 0;
			if (width(f, row) > most && good) break;
			good = k;
			if (!s[k] || k >= 198) break;
			n = k + 1;
		}
		for (int i = 0; i < good; i++) row[i] = s[i];
		row[good] = 0;
		say(f, x, y, row, col, most);
		y += f == &mono ? 22 : f->line + 1;
		s += good;
		while (*s == ' ') s++;
	}
	return y;
}
// ---- the page around everything
DRAW void back_page(void) {
	for (int y = 0; y < H; y++) {
		uint32_t c = RGB(3 + y / 90, 7 + y / 45, 18 + y / 24);
		uint32_t *p = screen + y * W;
		for (int x = 0; x < W; x++) *p++ = c;
	}
	for (int y = 96; y < 500; y += 32) box(0, y, W, 1, RGB(7, 19, 33));
	for (int x = 0; x < W; x += 48) box(x, 84, 1, 420, RGB(7, 19, 33));
}
DRAW int icon(int x, int y, int b) {
	uint32_t c = C_DIM, l = C_TEXT;
	frame_box(x, y, 24, 24, RGB(14, 30, 48), c);
	if (b == B_X) { for (int i = 0; i < 11; i++) { box(x + 6 + i, y + 6 + i, 2, 2, RGB(120, 170, 255)); box(x + 16 - i, y + 6 + i, 2, 2, RGB(120, 170, 255)); } }
	else if (b == B_SQUARE) { l = RGB(240, 130, 200); box(x + 6, y + 6, 12, 2, l); box(x + 6, y + 16, 12, 2, l); box(x + 6, y + 6, 2, 12, l); box(x + 16, y + 6, 2, 12, l); }
	else if (b == B_O) {
		for (int j = -7; j <= 7; j++) for (int i = -7; i <= 7; i++) { int d = i * i + j * j; if (d <= 46 && d >= 28) screen[(y + 12 + j) * W + x + 12 + i] = C_RED; }
	} else if (b == B_TRI) for (int j = 0; j < 12; j++) { l = RGB(110, 230, 180); int w = j / 2 + 1; if (j > 9) box(x + 12 - w, y + 5 + j, w * 2, 1, l); else { box(x + 11 - w, y + 5 + j, 2, 1, l); box(x + 11 + w, y + 5 + j, 2, 1, l); } }
	else if (b == B_LEFT || b == B_RIGHT) for (int i = 0; i < 7; i++) box(b == B_LEFT ? x + 8 + i : x + 15 - i, y + 12 - i, 1, 2 * i + 1, l);
	else if (b == B_UP || b == B_DOWN) for (int i = 0; i < 7; i++) box(x + 12 - i, b == B_UP ? y + 8 + i : y + 15 - i, 2 * i + 1, 1, l);
	else say(&small, x + 12 - width(&small, b == B_L ? "L" : "R") / 2, y + 2, b == B_L ? "L" : "R", l, 0);
	return x + 31;
}
