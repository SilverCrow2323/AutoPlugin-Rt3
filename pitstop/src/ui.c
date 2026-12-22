// Boot Pit-Stop - drawing and menus. MIT licence.
#define PIT_TEXTS
#include "pit.h"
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
		y += f->line + 1;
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
static void flag(int x, int y, int cols, int size) {
	for (int j = 0; j < 4; j++) for (int i = 0; i < cols; i++) {
		int slant = (3 - j) * size / 3, fade = 15 - i * 15 / cols;
		box(x + i * size + slant, y + j * size, size, size, (i + j) & 1 ? mix(RGB(3, 8, 20), RGB(20, 34, 48), fade) : mix(RGB(3, 8, 20), C_CYAN, fade));
	}
}
static void head(const char *right) {
	back_page();
	box(0, 0, W, 82, RGB(4, 10, 22));
	flag(8, 10, 9, 15);
	int x = say(&big, 176, 12, "BOOT ", C_TEXT, 0);
	say(&big, x, 12, "PIT-STOP", C_CYAN, 0);
	say_right(&small, W - 20, 18, "AutoPlugin Rt:3rd", C_DIM, 0);
	say_right(&small, W - 20, 42, right, C_CYAN, 300);
	box(0, 80, W, 2, C_CYAN);
	box(0, 80, 176, 2, C_MAGENTA);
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
	frame_box(170, 190, 620, 170, C_PANEL, C_CYAN);
	wrap(&mid, 200, 214, s, C_TEXT, 560, 4);
	int x = say(&mid, icon(300, 318, B_X), 315, t(S_YES), C_TEXT, 0);
	say(&mid, icon(x + 60, 318, B_O), 315, t(S_NO), C_TEXT, 0);
	plat_show();
	for (;;) {
		unsigned b = press();
		if (b & B_X) return 1;
		if (b & B_O) return 0;
	}
}
static void tell(const char *s, uint32_t c) {
	frame_box(170, 220, 620, 100, C_PANEL, c);
	wrap(&mid, 200, 254, s, C_TEXT, 560, 2);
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
	enum { ROWS = 12 };
	int sel = 0, top = 0, changed = 0;
	char b[80];
	if (cfg.len < 0 || !cfg.n) { tell(t(S_NOLIST), C_RED); return; }
	for (;;) {
		if (sel < top) top = sel;
		if (sel >= top + ROWS) top = sel - ROWS + 1;
		int n = put_int(b, 0, sizeof b, sel + 1);
		put_int(b, put(b, n, sizeof b, " / "), sizeof b, cfg.n);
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
	enum { ROWS = 15 };
	int back = 1, top = 0;
	char b[80], name[48];
	for (;;) {
		log_name(name, back);
		log_read(&view, name);
		for (;;) {
			head(file_of(name));
			const char *state = !view.exists ? t(S_TITLE_FIRST) : view.open >= 0 ? t(S_TITLE_STUCK) : view.done ? NULL : t(S_TITLE_CUT);
			if (state) copy(b, state, sizeof b); else with_number(b, sizeof b, t(view.bad ? S_TITLE_BAD : S_TITLE_OK), view.bad ? view.bad : view.n);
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
typedef struct { int text, help; } Item;
static const Item ITEMS[] = { { S_SKIP, S_SKIP_D }, { S_GO, S_GO_D }, { S_KEEP, S_KEEP_D }, { S_NONE, S_NONE_D }, { S_LIST, S_LIST_D }, { S_UX0, S_UX0_D },
	{ S_LOG, S_LOG_D }, { S_SONY, S_SONY_D }, { S_RESTART, S_RESTART_D }, { S_OFF, S_OFF_D } };
#define ITEM_COUNT (int)(sizeof ITEMS / sizeof *ITEMS)

static void main_page(int sel, int from, int seconds) {
	char b[160];
	const char *culprit = prev.open >= 0 ? prev.e[prev.open].path : NULL;
	uint32_t c = C_CYAN;
	head(plat_firmware());

	// how the last start went
	if (culprit || (prev.exists && !prev.done) || prev.bad) c = culprit || prev.bad ? C_RED : C_AMBER;
	if (!prev.exists) c = C_DIM;
	frame_box(20, 92, 920, 62, mix(C_PANEL, c, 2), c);
	box(20, 92, 6, 62, c);
	if (culprit || (prev.exists && !prev.done)) {
		say(&mid, 40, 95, t(culprit ? S_TITLE_STUCK : prev2_done ? S_TITLE_CUT : S_TITLE_LOOP), C_TEXT, 880);
		if (culprit) say(&mid, 40, 122, culprit, c, 880);
		else if (prev.n) say(&small, say(&small, 40, 126, t(S_AFTER), C_DIM, 0) + 8, 126, prev.e[prev.n - 1].path, C_TEXT, 600);
	} else {
		if (!prev.exists) copy(b, t(S_TITLE_FIRST), sizeof b);
		else with_number(b, sizeof b, t(prev.bad ? S_TITLE_BAD : S_TITLE_OK), prev.bad ? prev.bad : prev.n);
		say(&mid, 40, cfg.first ? 109 : 95, b, C_TEXT, 880);
		if (!cfg.first) say(&small, 40, 126, t(S_NOTFIRST), C_AMBER, 880);
	}

	// what can be done
	frame_box(20, 164, 440, 328, C_PANEL, C_LINE);
	for (int i = from, y = 169 + from * 16; i < ITEM_COUNT; i++, y += 32) {
		if (i == sel) { box(24, y, 432, 31, C_SEL); box(24, y, 4, 31, C_CYAN); }
		int x = say(&mid, 42, y + 2, t(ITEMS[i].text), i == 0 ? C_AMBER : i == sel ? C_CYAN : C_TEXT, i == 5 ? 230 : 400);
		if (i == 0) say(&mid, x + 7, y + 2, file_of(culprit), C_AMBER, 440 - x);
		if (i == 5) say_right(&small, 446, y + 6, t(S_U0 + ux0_choice), ux0_choice ? C_MAGENTA : C_DIM, 165);
	}

	// help, and what went wrong
	frame_box(474, 164, 466, 328, C_PANEL, C_LINE);
	int y = wrap(&small, 492, 176, t(ITEMS[sel].help), C_TEXT, 430, 6) + 6;
	if (y < 272) y = 272;
	box(492, y, 430, 1, C_LINE);
	y += 8;
	say(&small, 492, y, t(prev.bad || culprit ? S_FOUND : S_NOERR), prev.bad || culprit ? C_RED : prev.exists ? C_CYAN : C_DIM, 430);
	y += 26;
	for (int i = 0, n = 0; i < prev.n && n < 4; i++) {
		const Entry *e = &prev.e[i];
		if (!entry_bad(e) && i != prev.open) continue;
		n++;
		say(&small, 492, y, file_of(e->path), C_TEXT, 430);
		entry_text(b, sizeof b, e);
		say(&small, 508, y + 20, b, C_RED, 414);
		y += 43;
		if (y > 448) break;
	}
	foot();
	if (seconds >= 0) {
		with_number(b, sizeof b, t(S_AUTO), seconds);
		say(&small, 20, 511, b, C_AMBER, 920);
	} else key(20, B_X, S_K_OK);
	plat_show();
}

int menu_run(int why) {
	int from = prev.open >= 0 ? 0 : 1, sel = why == WHY_LOOP ? 2 : from, wait = why == WHY_KEYS ? -1 : 20000;
	forget_buttons();
	for (;;) {
		main_page(sel, from, wait < 0 ? -1 : (wait + 999) / 1000);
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
		if (p & B_UP) sel = sel > from ? sel - 1 : ITEM_COUNT - 1;
		else if (p & B_DOWN) sel = sel < ITEM_COUNT - 1 ? sel + 1 : from;
		else if (sel == 5 && p & (B_LEFT | B_RIGHT | B_X)) ux0_choice = (ux0_choice + (p & B_LEFT ? UX0_COUNT - 1 : 1)) % UX0_COUNT;
		else if (p & B_X) switch (sel) {
			case 0: skip_path(prev.e[prev.open].path); return 0;
			case 1: return 0;
			case 2: skip_mode = SKIP_KEEP; return 0;
			case 3: skip_mode = SKIP_ALL; return 0;
			case 4: list_page(); break;
			case 6: log_page(); break;
			case 7: case 9: if (ask(t(sel == 7 ? S_SONY_D : S_SURE))) { plat_off(0); return 1; } break;
			case 8: plat_off(1); return 1;
		}
	}
}
