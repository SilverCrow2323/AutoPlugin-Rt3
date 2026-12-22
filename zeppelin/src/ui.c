// Tai Zeppelin - drawing and menus. MIT licence.
#define ZEP_TEXTS
#include "zep.h"
#include "strings.h"
#include "font.h"

#define W 960
#define H 544
// ABGR
#define RGB(r, g, b) (0xFF000000u | (b) << 16 | (g) << 8 | (r))
#define C_TEXT RGB(224, 236, 242)
#define C_DIM RGB(112, 136, 156)
#define C_CYAN RGB(28, 230, 186)
#define C_MAGENTA RGB(236, 64, 160)
#define C_RED RGB(255, 74, 88)
#define C_AMBER RGB(255, 178, 60)
#define C_PANEL RGB(9, 20, 36)
#define C_LINE RGB(26, 58, 78)
#define C_SEL RGB(12, 78, 74)

uint32_t *screen;
static const char *t(int s) { return TEXTS[lang][s]; }

static uint32_t mix(uint32_t a, uint32_t b, int n) {        // n: 0 = a, 15 = b
	uint32_t r = ((a & 0xFF) * (15 - n) + (b & 0xFF) * n) / 15, g = ((a >> 8 & 0xFF) * (15 - n) + (b >> 8 & 0xFF) * n) / 15;
	uint32_t bl = ((a >> 16 & 0xFF) * (15 - n) + (b >> 16 & 0xFF) * n) / 15;
	return 0xFF000000u | bl << 16 | g << 8 | r;
}
static void box(int x, int y, int w, int h, uint32_t c) {
	if (x < 0) w += x, x = 0;
	if (y < 0) h += y, y = 0;
	if (x + w > W) w = W - x;
	if (y + h > H) h = H - y;
	for (int j = 0; j < h; j++) for (int i = 0; i < w; i++) screen[(y + j) * W + x + i] = c;
}
static void frame_box(int x, int y, int w, int h, uint32_t fill, uint32_t line) {
	box(x, y, w, h, fill);
	box(x, y, w, 1, line); box(x, y + h - 1, w, 1, line); box(x, y, 1, h, line); box(x + w - 1, y, 1, h, line);
	// brighter corners
	uint32_t c = mix(line, C_CYAN, 10);
	box(x, y, 14, 2, c); box(x, y, 2, 14, c); box(x + w - 14, y + h - 2, 14, 2, c); box(x + w - 2, y + h - 14, 2, 14, c);
}
static const char *next_char(const char *s, unsigned *c) {
	const uint8_t *p = (const uint8_t *)s;
	if (p[0] < 0x80) { *c = p[0]; return s + 1; }
	if ((p[0] & 0xE0) == 0xC0 && (p[1] & 0xC0) == 0x80) { *c = (p[0] & 31u) << 6 | (p[1] & 63u); return s + 2; }
	if ((p[0] & 0xF0) == 0xE0 && (p[1] & 0xC0) == 0x80 && (p[2] & 0xC0) == 0x80) { *c = (p[0] & 15u) << 12 | (p[1] & 63u) << 6 | (p[2] & 63u); return s + 3; }
	*c = '?';
	return s + 1;
}
static const Glyph *glyph(const Font *f, unsigned c) {
	int a = 0, b = f->n - 1;
	while (a <= b) {
		int m = (a + b) / 2;
		if (f->g[m].code == c) return &f->g[m];
		if (f->g[m].code < c) a = m + 1; else b = m - 1;
	}
	return c == '?' ? NULL : glyph(f, '?');
}
static int width(const Font *f, const char *s) {
	unsigned c;
	int w = 0;
	while (*s) { s = next_char(s, &c); const Glyph *g = glyph(f, c); if (g) w += g->step; }
	return w;
}
// most: widest it can be, 0 = no limit. Longer texts end with ..
static int say(const Font *f, int x, int y, const char *s, uint32_t col, int most) {
	int cut = most && width(f, s) > most, dots = cut ? width(f, "..") : 0, x0 = x;
	unsigned c;
	while (*s) {
		const char *after = next_char(s, &c);
		const Glyph *g = glyph(f, c);
		if (!g) { s = after; continue; }
		if (cut && x + g->step - x0 > most - dots) { cut = 0; s = ".."; most = 0; continue; }
		for (int j = 0, k = 0; j < g->h; j++) for (int i = 0; i < g->w; i++, k++) {
			int a = f->px[g->at + k / 2] >> (k & 1 ? 0 : 4) & 15, px = x + g->x + i, py = y + g->y + j;
			if (a && px >= 0 && px < W && py >= 0 && py < H) screen[py * W + px] = mix(screen[py * W + px], col, a);
		}
		x += g->step;
		s = after;
	}
	return x;
}
static void say_right(const Font *f, int x, int y, const char *s, uint32_t col, int most) {
	int w = width(f, s);
	say(f, x - (most && w > most ? most : w), y, s, col, most);
}
static int wrap(const Font *f, int x, int y, const char *s, uint32_t col, int most, int lines) {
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
static void with_number(char *out, int max, const char *s, int v) {
	int n = 0;
	for (; *s && n < max - 1; s++) {
		if (s[0] == '%' && s[1] == 'd') { n = put_int(out, n, max, v); s++; } else out[n++] = *s;
	}
	out[n] = 0;
}

// ---- the page around everything
static void back_page(void) {
	for (int y = 0; y < H; y++) {
		uint32_t c = RGB(3 + y / 90, 7 + y / 45, 18 + y / 24);
		for (int x = 0; x < W; x++) screen[y * W + x] = c;
	}
	for (int y = 96; y < 500; y += 32) box(0, y, W, 1, RGB(7, 19, 33));
	for (int x = 0; x < W; x += 48) box(x, 84, 1, 420, RGB(7, 19, 33));
}
// An airship: cx, cy the centre, a and b half its length and height
static void airship(int cx, int cy, int a, int b) {
	for (int i = 0; i < 26; i++) {                                      // tail fins
		int h = 6 + i / 2;
		box(cx - a - 8 + i, cy - b - 4 + (26 - i) / 3, 1, h, i & 1 ? C_MAGENTA : RGB(150, 40, 104));
		box(cx - a - 8 + i, cy + b + 4 - (26 - i) / 3 - h, 1, h, i & 1 ? C_MAGENTA : RGB(150, 40, 104));
	}
	box(cx - 18, cy + b - 1, 40, 9, RGB(24, 60, 74));                    // cabin
	for (int i = 0; i < 4; i++) box(cx - 14 + i * 9, cy + b + 2, 5, 3, C_AMBER);
	for (int y = -b; y <= b; y++) for (int x = -a; x <= a; x++) {
		long in = (long)x * x * b * b + (long)y * y * a * a, all = (long)a * a * b * b;
		if (in > all) continue;
		int light = 11 - (y + b) * 9 / (2 * b), rib = (x + a) % 22 == 0 || y == 0;
		if (in > all * 90 / 100) light = 15;
		screen[(cy + y) * W + cx + x] = mix(RGB(5, 26, 38), C_CYAN, light < 1 ? 1 : rib ? light / 2 + 1 : light);
	}
	for (int i = 0; i < 90; i++) for (int j = -i / 7; j <= i / 7; j++)    // searchlight
		if (cy + b + 8 + j / 2 + i / 5 < 80) { uint32_t *p = &screen[(cy + b + 8 + j / 2 + i / 5) * W + cx + 24 + i]; *p = mix(*p, C_AMBER, 5 - i / 18); }
}
static void head(const char *right) {
	back_page();
	box(0, 0, W, 82, RGB(4, 10, 22));
	for (int i = 0; i < 34; i++) box((i * 197 + 31) % W, (i * 53 + 7) % 74, 1 + i % 2, 1 + i % 2, mix(RGB(4, 10, 22), C_TEXT, 3 + i % 6));
	airship(92, 34, 64, 21);
	int x = say(&big, 204, 12, "TAI ", C_TEXT, 0);
	say(&big, x, 12, "ZEPPELIN", C_CYAN, 0);
	say_right(&small, W - 20, 18, "AutoPlugin Rt:3rd", C_DIM, 0);
	say_right(&small, W - 20, 42, right, C_CYAN, 300);
	box(0, 80, W, 2, C_CYAN);
	box(0, 80, 204, 2, C_MAGENTA);
}

// ---- text version: 96 columns, 24 rows
#define T_BACK RGB(4, 8, 6)
#define T_TEXT RGB(170, 236, 200)
#define T_DIM RGB(84, 130, 108)
#define T_HIGH RGB(60, 255, 160)
#define TX(col) ((col) * 10)
#define TY(row) (6 + (row) * 22)
static int put_text(int col, int row, const char *s, uint32_t c, int cols) { return say(&mono, TX(col), TY(row), s, c, cols * 10); }
static void put_right(int col, int row, const char *s, uint32_t c, int cols) { say_right(&mono, TX(col), TY(row), s, c, cols * 10); }
static void put_row(int col, int row, int cols, uint32_t c) { box(TX(col), TY(row) - 1, cols * 10, 22, c); }
static void put_frame(int col, int row, int cols, int rows, const char *title, uint32_t c) {
	for (int i = 1; i < cols - 1; i++) { put_text(col + i, row, "─", c, 0); put_text(col + i, row + rows - 1, "─", c, 0); }
	for (int i = 1; i < rows - 1; i++) { put_text(col, row + i, "│", c, 0); put_text(col + cols - 1, row + i, "│", c, 0); }
	put_text(col, row, "┌", c, 0); put_text(col + cols - 1, row, "┐", c, 0);
	put_text(col, row + rows - 1, "└", c, 0); put_text(col + cols - 1, row + rows - 1, "┘", c, 0);
	if (title) {
		int w = width(&mono, title) / 10;
		if (w > cols - 6) w = cols - 6;
		put_row(col + 2, row, w + 2, T_BACK);
		put_text(col + 3, row, title, c, w);
	}
}
static void text_head(const char *right) {
	box(0, 0, W, H, T_BACK);
	put_row(0, 0, 96, RGB(16, 74, 50));
	put_text(1, 0, "TAI ZEPPELIN", T_HIGH, 0);
	put_text(15, 0, "AutoPlugin Rt:3rd", T_TEXT, 0);
	put_right(95, 0, right, T_TEXT, 40);
}
static int text_key(int col, const char *k, int s) {
	int x = put_text(col, 23, "[", T_DIM, 0);
	x = say(&mono, x, TY(23), k, C_AMBER, 0);
	x = say(&mono, x, TY(23), "] ", T_DIM, 0);
	return say(&mono, x, TY(23), t(s), T_TEXT, 0) / 10 + 3;
}

static int icon(int x, int y, int b) {
	uint32_t c = C_DIM, l = C_TEXT;
	frame_box(x, y, 24, 24, RGB(14, 30, 48), c);
	if (b == B_X) { for (int i = 0; i < 11; i++) { box(x + 6 + i, y + 6 + i, 2, 2, RGB(120, 170, 255)); box(x + 16 - i, y + 6 + i, 2, 2, RGB(120, 170, 255)); } }
	else if (b == B_SQUARE) { l = RGB(240, 130, 200); box(x + 6, y + 6, 12, 2, l); box(x + 6, y + 16, 12, 2, l); box(x + 6, y + 6, 2, 12, l); box(x + 16, y + 6, 2, 12, l); }
	else if (b == B_O) {
		for (int j = -7; j <= 7; j++) for (int i = -7; i <= 7; i++) { int d = i * i + j * j; if (d <= 46 && d >= 28) screen[(y + 12 + j) * W + x + 12 + i] = C_RED; }
	} else say(&small, x + 12 - width(&small, b == B_L ? "L" : "R") / 2, y + 2, b == B_L ? "L" : "R", l, 0);
	return x + 31;
}
static int key(int x, int b, int s) { return say(&small, icon(x, 510, b), 511, t(s), C_TEXT, 0) + 26; }
static void foot(void) { box(0, 502, W, 42, RGB(4, 10, 22)); box(0, 502, W, 1, C_LINE); }

// ---- buttons, with repeat
static unsigned held;
static int hold_ms;
static void forget_buttons(void) { held = 0xFFFFFFFF; hold_ms = 0; }
static unsigned press(void) {
	unsigned now = plat_buttons(), fresh = now & ~held;
	plat_delay(20);
	if (now & (B_UP | B_DOWN) && !fresh) {
		if ((hold_ms += 20) > 400) { hold_ms -= 80; fresh |= now & (B_UP | B_DOWN); }
	} else hold_ms = 0;
	held = now;
	return fresh;
}
static int ask(const char *s) {
	if (tui) {
		box(TX(13), TY(7), 700, 22 * 8, T_BACK);
		put_frame(13, 7, 70, 8, NULL, C_AMBER);
		wrap(&mono, TX(16), TY(8), s, T_TEXT, 640, 4);
		put_text(16, 13, "[X]", C_AMBER, 0); put_text(20, 13, t(S_YES), T_TEXT, 0);
		put_text(30, 13, "[O]", C_AMBER, 0); put_text(34, 13, t(S_NO), T_TEXT, 0);
	} else {
	frame_box(170, 190, 620, 170, C_PANEL, C_CYAN);
	wrap(&mid, 200, 214, s, C_TEXT, 560, 4);
	int x = say(&mid, icon(300, 318, B_X), 315, t(S_YES), C_TEXT, 0);
	say(&mid, icon(x + 60, 318, B_O), 315, t(S_NO), C_TEXT, 0);
	}
	plat_show();
	for (;;) {
		unsigned b = press();
		if (b & B_X) return 1;
		if (b & B_O) return 0;
	}
}
static void tell(const char *s, uint32_t c) {
	if (tui) {
		box(TX(13), TY(9), 700, 22 * 5, T_BACK);
		put_frame(13, 9, 70, 5, NULL, c);
		wrap(&mono, TX(16), TY(10) + 8, s, T_TEXT, 640, 2);
	} else {
	frame_box(170, 220, 620, 100, C_PANEL, c);
	wrap(&mid, 200, 254, s, C_TEXT, 560, 2);
	}
	plat_show();
	plat_delay(1500);
}

static uint32_t entry_color(const Entry *e) { return !e->ended || entry_bad(e) ? C_RED : e->skipped ? C_AMBER : C_CYAN; }
static void entry_text(char *out, int max, const Entry *e) {
	int r = entry_reason(e), n = put(out, 0, max, t(r));
	if (r == S_R_ERROR) put_hex(out, put(out, n, max, " "), max, (unsigned)e->ret);
}
static void scroll_mark(int y, int h, int top, int seen, int all) {
	if (all <= seen) return;
	box(W - 14, y, 4, h, C_LINE);
	box(W - 14, y + h * top / all, 4, h * seen / all + 1, C_CYAN);
}

// ---- plugins one by one
static const Entry *last_result(const char *path) {
	for (int i = 0; i < prev.n; i++) if (str_same(prev.e[i].path, path)) return &prev.e[i];
	return NULL;
}
static void list_page(void) {
	enum { GUI_ROWS = 12, TUI_ROWS = 20 };
	const int ROWS = tui ? TUI_ROWS : GUI_ROWS;
	int sel = 0, top = 0, changed = 0;
	char b[80];
	if (cfg.len < 0 || !cfg.n) { tell(t(S_NOLIST), C_RED); return; }
	for (;;) {
		if (sel < top) top = sel;
		if (sel >= top + ROWS) top = sel - ROWS + 1;
		int n = put_int(b, 0, sizeof b, sel + 1);
		put_int(b, put(b, n, sizeof b, " / "), sizeof b, cfg.n);
		if (tui) {
			text_head(b);
			for (int i = top, r = 2; i < cfg.n && i < top + ROWS; i++, r++) {
				const Line *l = &cfg.line[i];
				const Entry *e = last_result(l->path);
				uint32_t c = !l->on ? T_DIM : l->skip ? C_AMBER : T_HIGH;
				if (i == sel) { put_row(0, r, 96, RGB(16, 74, 50)); put_text(0, r, "▶", T_HIGH, 0); }
				put_text(2, r, !l->on ? "[ ]" : l->skip ? "[-]" : "[x]", c, 0);
				if (l->on != l->was) put_text(5, r, "*", C_MAGENTA, 0);
				put_text(7, r, file_of(l->path), l->on ? T_TEXT : T_DIM, 34);
				put_text(43, r, l->section, T_DIM, 11);
				put_text(55, r, t(!l->on ? S_LINEOFF : l->skip ? S_THIS : S_ON), c, 14);
				if (e) { entry_text(b, sizeof b, e); put_right(95, r, b, e->ended && !entry_bad(e) ? T_DIM : entry_color(e), 25); }
			}
			text_key(text_key(text_key(1, "X", S_K_SKIP), "□", S_K_FILE), "O", S_K_BACK);
		} else {
		head(b);
		for (int i = top, y = 94; i < cfg.n && i < top + ROWS; i++, y += 33) {
			const Line *l = &cfg.line[i];
			const Entry *e = last_result(l->path);
			uint32_t c = !l->on ? C_DIM : l->skip ? C_AMBER : C_CYAN;
			if (i == sel) { box(16, y, W - 40, 31, C_SEL); box(16, y, 4, 31, C_CYAN); }
			box(32, y + 9, 13, 13, c);
			if (!l->on) box(34, y + 11, 9, 9, RGB(5, 12, 24));
			say(&mid, 58, y + 2, file_of(l->path), l->on ? C_TEXT : C_DIM, 340);
			say(&small, 410, y + 6, l->section, C_DIM, 110);
			say(&small, 530, y + 6, t(!l->on ? S_LINEOFF : l->skip ? S_THIS : S_ON), c, 130);
			if (l->on != l->was) say(&small, 520, y + 6, "*", C_MAGENTA, 0);
			if (e) { entry_text(b, sizeof b, e); say_right(&small, W - 30, y + 6, b, e->ended && !entry_bad(e) ? C_DIM : entry_color(e), 280); }
		}
		scroll_mark(94, ROWS * 33, top, ROWS, cfg.n);
		foot();
		key(key(key(20, B_X, S_K_SKIP), B_SQUARE, S_K_FILE), B_O, S_K_BACK);
		}
		plat_show();
		unsigned p;
		while (!(p = press())) ;
		if (p & B_UP) sel = sel ? sel - 1 : cfg.n - 1;
		else if (p & B_DOWN) sel = sel < cfg.n - 1 ? sel + 1 : 0;
		else if (p & B_L) sel = sel > ROWS ? sel - ROWS : 0;
		else if (p & B_R) sel = sel + ROWS < cfg.n ? sel + ROWS : cfg.n - 1;
		else if (p & B_X) { if (cfg.line[sel].on) cfg.line[sel].skip ^= 1; }
		else if (p & B_SQUARE) cfg.line[sel].on ^= 1;
		else if (p & B_O) {
			for (int i = changed = 0; i < cfg.n; i++) changed |= cfg.line[i].on != cfg.line[i].was;
			if (!changed) return;
			if (ask(t(S_SAVE))) { if (config_save() < 0) tell(t(S_FAILED), C_RED); else tell(t(S_SAVED), C_CYAN); }
			for (int i = 0; i < cfg.n; i++) cfg.line[i].on = cfg.line[i].was;
			return;
		}
	}
}

// ---- logs. boot.txt is the start that is going on now, so they begin from 1
static void log_page(void) {
	enum { GUI_ROWS = 15, TUI_ROWS = 19 };
	const int ROWS = tui ? TUI_ROWS : GUI_ROWS;
	int back = 1, top = 0;
	char b[80], name[48];
	for (;;) {
		log_name(name, back);
		log_read(&view, name);
		for (;;) {
			if (tui) text_head(file_of(name)); else head(file_of(name));
			const char *state = !view.exists ? t(S_TITLE_FIRST) : view.open >= 0 ? t(S_TITLE_STUCK) : view.done ? NULL : t(S_TITLE_CUT);
			if (state) copy(b, state, sizeof b); else with_number(b, sizeof b, t(view.bad ? S_TITLE_BAD : S_TITLE_OK), view.bad ? view.bad : view.n);
			if (tui) {
				put_text(1, 1, b, !view.exists ? T_DIM : view.open >= 0 || view.bad ? C_RED : view.done ? T_HIGH : C_AMBER, 70);
				if (view.mount[0]) { put(b, put(b, 0, sizeof b, "ux0: "), sizeof b, view.mount); put_right(95, 1, b, C_AMBER, 22); }
				for (int i = top, r = 3; i < view.n && i < top + ROWS; i++, r++) {
					const Entry *e = &view.e[i];
					uint32_t c = entry_color(e);
					if (c == C_RED) put_row(0, r, 96, RGB(52, 12, 20));
					put_int(b, 0, sizeof b, i + 1);
					put_right(4, r, b, T_DIM, 0);
					put_text(6, r, c == C_RED ? "!!" : c == C_AMBER ? "--" : "ok", c == C_CYAN ? T_HIGH : c, 0);
					put_text(10, r, e->path, T_TEXT, 52);
					entry_text(b, sizeof b, e);
					put_right(95, r, b, c == C_CYAN ? T_DIM : c, 32);
				}
				text_key(text_key(1, "L R", S_K_OTHER), "O", S_K_BACK);
			} else {
			say(&small, 24, 90, b, !view.exists ? C_DIM : view.open >= 0 || view.bad ? C_RED : view.done ? C_CYAN : C_AMBER, 700);
			if (view.mount[0]) { put(b, put(b, 0, sizeof b, "ux0: "), sizeof b, view.mount); say_right(&small, W - 24, 90, b, C_AMBER, 200); }
			for (int i = top, y = 116; i < view.n && i < top + ROWS; i++, y += 25) {
				const Entry *e = &view.e[i];
				uint32_t c = entry_color(e);
				if (c == C_RED) box(16, y, W - 40, 24, RGB(52, 14, 28));
				put_int(b, 0, sizeof b, i + 1);
				say_right(&small, 58, y + 2, b, C_DIM, 0);
				box(68, y + 8, 9, 9, c);
				say(&small, 88, y + 2, e->path, C_TEXT, 500);
				entry_text(b, sizeof b, e);
				say_right(&small, W - 30, y + 2, b, c == C_CYAN ? C_DIM : c, 320);
			}
			scroll_mark(116, ROWS * 25, top, ROWS, view.n);
			foot();
			key(key(icon(20, 510, B_L), B_R, S_K_OTHER), B_O, S_K_BACK);
			}
			plat_show();
			unsigned p;
			while (!(p = press())) ;
			if (p & B_O) return;
			if (p & B_UP && top) top--;
			if (p & B_DOWN && top + ROWS < view.n) top++;
			if (p & B_L && back < KEEP) { back++; top = 0; break; }
			if (p & B_R && back > 1) { back--; top = 0; break; }
		}
	}
}

// ---- main page
enum { M_SKIP, M_KILL, M_GO, M_KEEP, M_NONE, M_LIST, M_UX0, M_LOG, M_SONY, M_RESTART, M_OFF, M_COUNT };
static const struct { int text, help; } ITEMS[M_COUNT] = { { S_SKIP, S_SKIP_D }, { S_KILL, S_KILL_D }, { S_GO, S_GO_D }, { S_KEEP, S_KEEP_D }, { S_NONE, S_NONE_D },
	{ S_LIST, S_LIST_D }, { S_UX0, S_UX0_D }, { S_LOG, S_LOG_D }, { S_SONY, S_SONY_D }, { S_RESTART, S_RESTART_D }, { S_OFF, S_OFF_D } };

static const char *culprit(void) { return prev.open >= 0 ? prev.e[prev.open].path : NULL; }
// The one that stopped the last start can be left out as long as config.txt still loads it
static int can_show(int i) {
	if (i == M_KILL) return troubles() > 0;
	if (i != M_SKIP) return 1;
	for (int k = 0; culprit() && k < cfg.n; k++) if (cfg.line[k].was && str_same(cfg.line[k].path, culprit())) return 1;
	return 0;
}
static void item_text(char *b, int max, int i) {
	if (i == M_SKIP) put(b, put(b, put(b, 0, max, t(S_SKIP)), max, " "), max, file_of(culprit()));
	else with_number(b, max, t(ITEMS[i].text), troubles());
}

static void main_page(int sel, int seconds) {
	char b[160];
	const char *who = culprit();
	int cut = prev.exists && !prev.done, wrong = who || prev.bad;
	const char *title = who ? t(S_TITLE_STUCK) : cut ? t(prev2_done ? S_TITLE_CUT : S_TITLE_LOOP) : !prev.exists ? t(S_TITLE_FIRST) : NULL;
	char sum[96];
	if (!title) { with_number(sum, sizeof sum, t(prev.bad ? S_TITLE_BAD : S_TITLE_OK), prev.bad ? prev.bad : prev.n); title = sum; }
	uint32_t c = !prev.exists ? C_DIM : wrong ? C_RED : cut ? C_AMBER : C_CYAN;

	if (tui) {
		if (c == C_CYAN) c = T_HIGH;
		text_head(plat_firmware());
		put_frame(0, 1, 96, 4, NULL, c);
		put_text(2, 2, title, T_TEXT, 92);
		if (who) put_text(2, 3, who, c, 92);
		else if (cut && prev.n) put_text(say(&mono, TX(2), TY(3), t(S_AFTER), T_DIM, 0) / 10 + 1, 3, prev.e[prev.n - 1].path, T_TEXT, 60);
		else if (!cfg.first) put_text(2, 3, t(S_NOTFIRST), C_AMBER, 92);
		put_frame(0, 5, 48, 17, "MENU", T_DIM);
		for (int i = 0, r = 7; i < M_COUNT; i++) {
			if (!can_show(i)) continue;
			if (i == sel) { put_row(1, r, 46, RGB(16, 74, 50)); put_text(1, r, "▶", T_HIGH, 0); }
			item_text(b, sizeof b, i);
			put_text(3, r, b, i <= M_KILL ? C_AMBER : i == sel ? T_HIGH : T_TEXT, i == M_UX0 ? 24 : 43);
			if (i == M_UX0) put_right(46, r, t(S_U0 + ux0_choice), ux0_choice ? C_MAGENTA : T_DIM, 18);
			r++;
		}
		put_frame(48, 5, 48, 9, "INFO", T_DIM);
		wrap(&mono, TX(50), TY(6), t(ITEMS[sel].help), T_TEXT, 440, 7);
		put_frame(48, 14, 48, 8, t(wrong ? S_FOUND : S_NOERR), wrong ? C_RED : T_DIM);
		for (int i = 0, r = 15; i < prev.n && r < 21; i++) {
			const Entry *e = &prev.e[i];
			if (!entry_bad(e) && i != prev.open) continue;
			put_text(50, r, file_of(e->path), T_TEXT, 44);
			entry_text(b, sizeof b, e);
			put_text(52, r + 1, b, C_RED, 42);
			r += 2;
		}
		if (seconds >= 0) { with_number(b, sizeof b, t(S_AUTO), seconds); put_text(1, 23, b, C_AMBER, 94); }
		else text_key(1, "X", S_K_OK);
		plat_show();
		return;
	}

	head(plat_firmware());
	frame_box(20, 92, 920, 62, mix(C_PANEL, c, 2), c);
	box(20, 92, 6, 62, c);
	int two = who || cut || !cfg.first;
	say(&mid, 40, two ? 95 : 109, title, C_TEXT, 880);
	if (who) say(&mid, 40, 122, who, c, 880);
	else if (cut) { if (prev.n) say(&small, say(&small, 40, 126, t(S_AFTER), C_DIM, 0) + 8, 126, prev.e[prev.n - 1].path, C_TEXT, 600); }
	else if (!cfg.first) say(&small, 40, 126, t(S_NOTFIRST), C_AMBER, 880);

	// what can be done
	int rows = 0;
	for (int i = 0; i < M_COUNT; i++) rows += can_show(i);
	frame_box(20, 164, 440, 330, C_PANEL, C_LINE);
	for (int i = 0, y = 164 + (330 - rows * 29) / 2; i < M_COUNT; i++) {
		if (!can_show(i)) continue;
		if (i == sel) { box(24, y, 432, 29, C_SEL); box(24, y, 4, 29, C_CYAN); }
		item_text(b, sizeof b, i);
		say(&mid, 42, y + 1, b, i <= M_KILL ? C_AMBER : i == sel ? C_CYAN : C_TEXT, i == M_UX0 ? 230 : 405);
		if (i == M_UX0) say_right(&small, 446, y + 5, t(S_U0 + ux0_choice), ux0_choice ? C_MAGENTA : C_DIM, 165);
		y += 29;
	}

	// help, and what went wrong
	frame_box(474, 164, 466, 330, C_PANEL, C_LINE);
	int y = wrap(&small, 492, 176, t(ITEMS[sel].help), C_TEXT, 430, 6) + 6;
	if (y < 272) y = 272;
	box(492, y, 430, 1, C_LINE);
	y += 8;
	say(&small, 492, y, t(wrong ? S_FOUND : S_NOERR), wrong ? C_RED : prev.exists ? C_CYAN : C_DIM, 430);
	y += 26;
	for (int i = 0; i < prev.n && y < 450; i++) {
		const Entry *e = &prev.e[i];
		if (!entry_bad(e) && i != prev.open) continue;
		say(&small, 492, y, file_of(e->path), C_TEXT, 430);
		entry_text(b, sizeof b, e);
		say(&small, 508, y + 20, b, C_RED, 414);
		y += 43;
	}
	foot();
	if (seconds >= 0) {
		with_number(b, sizeof b, t(S_AUTO), seconds);
		say(&small, 20, 511, b, C_AMBER, 920);
	} else key(20, B_X, S_K_OK);
	plat_show();
}

static void kill_troubles(void) {
	static char q[400];
	int n = put(q, 0, sizeof q, t(S_KILL_Q)), shown = 0;
	for (int i = 0; i < cfg.n; i++) if (is_trouble(&cfg.line[i])) {
		if (shown++ == 4) { put(q, n, sizeof q, " ..."); break; }
		n = put(q, put(q, n, sizeof q, shown == 1 ? " " : ", "), sizeof q, file_of(cfg.line[i].path));
	}
	if (!ask(q)) return;
	if (troubles_off() < 0) tell(t(S_FAILED), C_RED); else tell(t(S_SAVED), C_CYAN);
}

int menu_run(int why) {
	int sel = why == WHY_LOOP ? M_KEEP : can_show(M_SKIP) ? M_SKIP : M_GO, wait = why == WHY_KEYS ? -1 : 20000;
	forget_buttons();
	for (;;) {
		while (!can_show(sel)) sel = (sel + 1) % M_COUNT;
		main_page(sel, wait < 0 ? -1 : (wait + 999) / 1000);
		unsigned p = 0;
		while (!p) {
			int s = wait / 1000;
			p = press();
			if (wait >= 0 && !p) {
				if ((wait -= 20) <= 0) p = B_X;
				else if (wait / 1000 != s) break;
			}
		}
		if (!p) continue;
		if (wait > 0) { wait = -1; if (!(p & (B_X | B_UP | B_DOWN))) continue; }
		wait = -1;
		if (p & B_UP) do sel = (sel + M_COUNT - 1) % M_COUNT; while (!can_show(sel));
		else if (p & B_DOWN) do sel = (sel + 1) % M_COUNT; while (!can_show(sel));
		else if (sel == M_UX0 && p & (B_LEFT | B_RIGHT | B_X)) ux0_choice = (ux0_choice + (p & B_LEFT ? UX0_COUNT - 1 : 1)) % UX0_COUNT;
		else if (p & B_X) switch (sel) {
			case M_SKIP: skip_path(culprit()); return 0;
			case M_KILL: kill_troubles(); break;
			case M_GO: return 0;
			case M_KEEP: skip_mode = SKIP_KEEP; return 0;
			case M_NONE: skip_mode = SKIP_ALL; return 0;
			case M_LIST: list_page(); break;
			case M_LOG: log_page(); break;
			case M_SONY: case M_OFF: if (ask(t(sel == M_SONY ? S_SONY_D : S_SURE))) { plat_off(0); return 1; } break;
			case M_RESTART: plat_off(1); return 1;
		}
	}
}
