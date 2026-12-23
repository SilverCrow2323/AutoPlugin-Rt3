// Build Boot - its menu. MIT licence.
#include "bb.h"
#include "strings.h"
#include "../../zeppelin/src/draw.h"

uint32_t *screen;
static const char *t(int s) { return TEXTS[s][lang]; }
static const char *name(int m) { return m == MEM_SD ? "SD2Vita" : m == MEM_CARD ? "Memory Card" : t(S_INSIDE); }
enum { M_SD, M_CARD, M_INTERNAL, M_RECOVERY, M_ZEPPELIN, M_RESTART, M_OFF, M_COUNT }; // the memories in the order of MEM_
static const int ITEMS[M_COUNT] = { S_SD, S_CARD, S_INTERNAL, S_RECOVERY, S_ZEPPELIN, S_RESTART, S_OFF };

static int can_show(int i) {
	if (i <= M_INTERNAL) return (st.by == BY_MGR || st.by == BY_YAMT) && st.has[i];
	return i != M_ZEPPELIN || st.zeppelin;
}

static void large(int x, int y, const char *s, uint32_t c) { // the middle letters, twice as big
	static uint8_t cover[64][64];
	unsigned code;
	while (*s) {
		s = next_char(s, &code);
		const Glyph *g = glyph(&mid, code);
		if (!g) continue;
		for (int j = 0; j < 64; j++) for (int i = 0; i < 64; i++) cover[j][i] = 0;
		for (int j = 0, k = 0; j < g->h; j++) for (int i = 0; i < g->w; i++, k++) if (j < 60 && i < 60) cover[j + 1][i + 1] = mid.px[g->at + k / 2] >> (k & 1 ? 0 : 4) & 15;
		for (int j = 0; j < 2 * g->h + 2; j++) for (int i = 0; i < 2 * g->w + 2 && j < 120 && i < 120; i++) {
			int a = (i - 1) >> 1, b = (j - 1) >> 1, u = (i - 1) & 1 ? 3 : 1, v = (j - 1) & 1 ? 3 : 1;
			int n = ((4 - u) * (4 - v) * cover[b + 1][a + 1] + u * (4 - v) * cover[b + 1][a + 2] + (4 - u) * v * cover[b + 2][a + 1] + u * v * cover[b + 2][a + 2]) / 16;
			int px = x + 2 * g->x + i, py = y + 2 * g->y + j;
			n = n > 5 ? (n - 5) * 3 / 2 + 5 : n; if (n > 15) n = 15; // sharper edges
			if (n && px >= 0 && px < W && py >= 0 && py < H) screen[py * W + px] = mix(screen[py * W + px], c, n);
		}
		x += 2 * g->step;
	}
}
// A crane that puts a block on the others
static void crane(int x, int y) {
	uint32_t steel = RGB(255, 178, 60), dark = RGB(120, 84, 30);
	box(x + 10, y + 6, 4, 62, steel);
	for (int i = 0; i < 6; i++) for (int k = 0; k < 8; k++) box(x + 14 + (i & 1 ? 7 - k : k), y + 14 + i * 9 + k, 2, 1, dark);
	box(x + 22, y + 6, 3, 62, steel);
	box(x, y + 6, 104, 4, steel); box(x + 25, y + 13, 72, 2, dark);
	for (int i = 0; i < 9; i++) box(x + 28 + i * 8, y + 10, 1, 4, dark);
	box(x + 80, y + 10, 1, 14, C_TEXT);
	frame_box(x + 68, y + 24, 25, 13, RGB(150, 40, 104), C_MAGENTA);
	for (int i = 0; i < 3; i++) for (int j = 0; j < 2; j++) if (i < 2 || !j) frame_box(x + 42 + i * 26, y + 55 - j * 14, 25, 13, RGB(8, 60, 66), C_CYAN);
	box(x, y + 68, 130, 2, C_LINE);
}
static int key(int x, int b, int s) { return say(&small, icon(x, 510, b), 511, t(s), C_TEXT, 0) + 26; }

static void page(int sel, int seconds) {
	char b[96];
	back_page();
	box(0, 0, W, 82, RGB(4, 10, 22));
	crane(24, 6);
	large(178, 14, "BUILD", C_TEXT); large(178 + 2 * width(&mid, "BUILD "), 14, "BOOT", C_CYAN);
	say_right(&small, W - 20, 18, "AutoPlugin Rt:3rd", C_DIM, 0);
	say_right(&small, W - 20, 42, VERSION, C_CYAN, 0);
	box(0, 80, W, 2, C_CYAN);

	int rows = 0;
	for (int i = 0; i < M_COUNT; i++) rows += can_show(i);
	frame_box(20, 100, 470, 392, C_PANEL, C_LINE);
	for (int i = 0, y = 100 + (392 - rows * 50) / 2; i < M_COUNT; i++) {
		if (!can_show(i)) continue;
		if (i == sel) { box(24, y, 462, 48, C_SEL); box(24, y, 4, 48, C_CYAN); }
		box(44, y + 18, 12, 12, i <= M_INTERNAL ? C_CYAN : i >= M_RESTART ? C_AMBER : C_MAGENTA);
		say(&mid, 72, y + 11, t(ITEMS[i]), i == sel ? C_CYAN : C_TEXT, 330);
		if (i <= M_INTERNAL && st.ux0 == i) say_right(&small, 474, y + 15, t(S_NOW), C_DIM, 60);
		y += 50;
	}
	frame_box(504, 100, 436, 392, C_PANEL, C_LINE);
	int x = 522, y = 118, w = 400;
	if (sel <= M_INTERNAL) {
		int other = other_memory(sel);
		say(&mid, x, y, name(sel), C_CYAN, w);
		y = wrap(&small, x, y + 34, t(other == MEM_NONE ? S_ALONE : S_BESIDE), C_TEXT, w, 4);
		if (other != MEM_NONE) { say(&mid, x, y + 2, name(other), C_MAGENTA, w); y += 34; }
		y = wrap(&small, x, y + 14, t(S_ONCE), C_AMBER, w, 3);
		if (st.by == BY_YAMT) y = wrap(&small, x, y + 14, t(S_YAMT), C_TEXT, w, 3);
		wrap(&small, x, y + 14, t(S_ICONS), C_DIM, w, 4);
	} else {
		static const int help[M_COUNT] = { [M_ZEPPELIN] = S_ZEPPELIN_D, [M_RESTART] = S_RESTART_D, [M_OFF] = S_OFF_D };
		say(&mid, x, y, t(ITEMS[sel]), C_CYAN, w);
		y = wrap(&small, x, y + 34, t(sel == M_RECOVERY ? st.recovery ? S_RECOVERY_D : S_RECOVERY_SONY : help[sel]), C_TEXT, w, 7);
		if (st.by == BY_NOBODY || st.by == BY_YAMT_FULL) wrap(&small, x, y + 20, t(st.by == BY_NOBODY ? S_NOBODY : S_FULL), C_AMBER, w, 5);
	}
	box(0, 502, W, 42, RGB(4, 10, 22)); box(0, 502, W, 1, C_LINE);
	if (seconds >= 0) {
		int n = 0;
		for (const char *s = t(S_AUTO); *s && n < 90; s++) {
			if (s[0] == '%') { if (seconds > 9) b[n++] = (char)('0' + seconds / 10); b[n++] = (char)('0' + seconds % 10); s++; }
			else b[n++] = *s;
		}
		b[n] = 0;
		say(&small, 20, 511, b, C_AMBER, 900);
	} else {
		x = key(20, B_X, S_K_OK);
		if (sel <= M_INTERNAL) x = key(x, B_SQUARE, S_K_KEEP);
		key(x, B_O, S_K_GO);
	}
	plat_show();
}

static unsigned held;
static int hold_ms;
static unsigned press(void) {
	unsigned now = plat_buttons(), fresh = now & ~held;
	plat_delay(20);
	if (now & (B_UP | B_DOWN) && !fresh) { if ((hold_ms += 20) > 400) { hold_ms -= 120; fresh |= now & (B_UP | B_DOWN); } }
	else hold_ms = 0;
	held = now;
	return fresh;
}
static int ask(const char *s) {
	frame_box(170, 180, 620, 190, C_PANEL, C_CYAN);
	wrap(&mid, 200, 200, s, C_TEXT, 560, 4);
	int x = say(&mid, icon(300, 330, B_X), 327, t(S_YES), C_TEXT, 0);
	say(&mid, icon(x + 60, 330, B_O), 327, t(S_NO), C_TEXT, 0);
	plat_show();
	for (;;) {
		unsigned b = press();
		if (b & B_X) return 1;
		if (b & B_O) return 0;
	}
}

int menu_run(void) {
	int sel = 0, wait = 30000;
	held = ~0u;                                                  // X is still down: it counts once it has been let go
	while (!can_show(sel)) sel++;
	if (can_show(M_SD) + can_show(M_CARD) + can_show(M_INTERNAL)) { sel = st.ux0 != MEM_NONE && can_show(st.ux0) ? st.ux0 : sel; }
	for (;;) {
		page(sel, wait < 0 ? -1 : (wait + 999) / 1000);
		unsigned p = 0;
		while (!p) {
			int s = wait / 1000;
			p = press();
			if (wait >= 0 && !p) { if ((wait -= 20) <= 0) return DO_GO; if (wait / 1000 != s) break; }
		}
		if (!p) continue;
		wait = -1;
		if (p & B_UP) do sel = (sel + M_COUNT - 1) % M_COUNT; while (!can_show(sel));
		else if (p & B_DOWN) do sel = (sel + 1) % M_COUNT; while (!can_show(sel));
		else if (p & B_O) return DO_GO;
		else if (sel <= M_INTERNAL && p & (B_X | B_SQUARE)) {
			int r = choose(sel, !!(p & B_SQUARE));
			if (r >= 0) return r ? DO_RESTART : DO_GO;
			frame_box(170, 220, 620, 100, C_PANEL, C_RED);
			wrap(&mid, 200, 254, t(S_FAILED), C_TEXT, 560, 2);
			plat_show();
			plat_delay(2000);
		} else if (p & B_X) switch (sel) {
			case M_RECOVERY:
				if (st.recovery) { if (io_write("ur0:tai/recovery_boot_trigger", "1", 1) >= 0) return DO_GO; }
				else if (ask(t(S_RECOVERY_SONY))) return DO_OFF;
				break;
			case M_ZEPPELIN: if (io_write("ur0:tai/zeppelin/open.txt", "1", 1) >= 0) return DO_RESTART; break;
			case M_RESTART: return DO_RESTART;
			case M_OFF: return DO_OFF;
		}
	}
}
