// "Dashboards and drawer": pages side by side, as on a phone. A dashboard has the apps and the widgets that
// were put on it, in a grid of 6 x 3; a drawer has all the apps, and is desk.c with a share of them.
// Square, or a finger held down, opens a menu for what is there and for the page.
#include "home.h"
#include "board.h"

#define NAMED CELLS
#define LINES 3 // of text in a widget; the first is in the large style
enum { B_TEXT = NAMED, B_PLUS = NAMED + WIDGETS * LINES, B_COUNT };
enum { MENU_ROWS = 8, M_TITLE = MENU_ROWS, M_HINT, M_COUNT };
enum { BROWSE, MENU, MOVE };
enum { MENU_CELL, MENU_PAGE, MENU_APPS, MENU_WIDGETS, MENU_DRAWER };
enum { DO_OPEN, DO_APP, DO_WIDGET, DO_MOVE, DO_REMOVE, DO_PAGE, DO_HOME, DO_HIDE, DO_LEFT, DO_RIGHT, DO_TURN, DO_MAIN, DO_DROP };

extern Config *home_config;
char board_text[BOARD_TEXT];
volatile int board_changed;
static Board board;
static bool loaded, failed;
static float at, shown;      // which page is in the middle, on its way to page
static int page, col, row, mode, moving, rest;
static bool used_buttons, fresh = true, ok_was = true, back_was = true;
static uint32_t pad_was;
static uint32_t written[2][B_COUNT]; // what each text says, so that it is written only when it changes
static int panel_wide[PANELS];
static uint8_t png[TILE_FILE];
static struct { int kind, sel, top, count, act[MENU_ROWS]; uint32_t written[M_COUNT]; int rows; float shown; bool drawer; } menu;
static struct { bool down, moved, dead, across; float x, y, x0, y0, at0, speed; int frames; } finger;

void launcher_forget(void) {
	failed = false;
	shown = 0;
	mode = BROWSE;
	menu.shown = 0;
	finger.down = false;
	for (int k = 0; k < 2; k++) for (int i = 0; i < B_COUNT; i++) written[k][i] = 0;
	for (int i = 0; i < PANELS; i++) panel_wide[i] = 0;
	for (int i = 0; i < M_COUNT; i++) menu.written[i] = 0;
	menu.rows = 0;
}
static void changed(void) {
	board_print(&board, board_text, sizeof board_text);
	__sync_synchronize();
	board_changed = 1;
}
static float cell_x(float c) { return -375.0f + 150.0f * c; }
static float cell_y(int r) { return 156.0f - 156.0f * (float)r; }
static const char *say(const char *en, const char *it) { return text_language ? it : en; }

static Widget *layer_of(Widget *holder, uint32_t id, bool make, int parity) {
	Widget *layer = kid(holder, id);
	if (layer || !make || failed) return layer;
	layer = w_new(holder, "plane", id, STYLE_PLANE);
	if (!layer) { failed = true; log_line("no layer for the dashboards\n"); return 0; }
	w_set_size(layer, 0, 0);
	w_set_pos(layer, 0, 0);
	w_set_alpha(layer, 0);
	w_ghost(layer, true);
	int count = parity < 0 ? M_COUNT + 1 : B_COUNT;
	for (int i = 0; i < count; i++) {
		Widget *t;
		if (parity < 0) t = i ? w_new(layer, "text", MENU_ID + (uint32_t)i, i <= MENU_ROWS ? STYLE_LEFT : STYLE_CENTRE) : w_new(layer, "plane", MENU_ID, STYLE_PLANE);
		else t = w_new(layer, "text", BOARD_ID + (uint32_t)i, i >= B_TEXT && i < B_PLUS && (i - B_TEXT) % LINES == 0 ? STYLE_BIG : STYLE_CENTRE);
		if (!t) { failed = true; log_line("no text %d for the dashboards\n", i); return layer; }
		w_set_alpha(t, 0);
		w_ghost(t, true);
	}
	return layer;
}

static const Name *name_of(const Names *names, const char *id) {
	for (int i = 0; id[0] && i < names->count; i++) {
		int k = 0;
		while (k < ID_SIZE - 1 && names->list[i].id[k] == id[k]) k++;
		if (k == ID_SIZE - 1) return &names->list[i];
	}
	return 0;
}
static uint32_t sum(const char *s) { uint32_t h = 2166136261u; while (*s) h = (h ^ (uint8_t)*s++) * 16777619u; return h | 1; }
static void open_app(const char *id) {
	if (rest || !id[0]) return;
	for (int i = 0; i < ID_SIZE; i++) home_open[i] = id[i];
	board_recent(&board, id);
	changed();
	rest = 90;
}
static void show_panel(int k, int wide, float x, float y, float a) { // wide: cells, 0 for a dot
	Widget *w = panel(k);
	if (!w) return;
	if (panel_wide[k] != wide + 1) {
		static const uint8_t DARK[4] = {10, 14, 26, 150}, WHITE[4] = {255, 255, 255, 255};
		int size = wide ? image_panel((wide * 150 - 14) / 4, 34, 5, DARK, png) : image_panel(8, 8, 4, WHITE, png);
		uint32_t key = 0x40000u + (uint32_t)wide;
		if (!size || (!w_reuse(w, key) && !w_keep(w, key, png, size))) { put_alpha(w, 0); return; }
		w_set_size(w, wide ? (float)(wide * 150 - 14) : 9.0f, wide ? 136.0f : 9.0f);
		panel_wide[k] = wide + 1;
	}
	place_text(w, x, y, 1, a);
}

// ---- widgets ----
static void line(Widget *layer, int parity, int k, int n, const char *s, float x, float y, float scale, float wide, int color) {
	int i = B_TEXT + k * LINES + n;
	Widget *t = kid(layer, BOARD_ID + (uint32_t)i);
	uint32_t key = sum(s) ^ (uint32_t)color << 1;
	if (written[parity][i] != key) { write_plain(t, s, wide / scale, n ? 48.0f : 78.0f, color); written[parity][i] = key; }
	place_text(t, x, y, scale, s[0] ? n ? 0.85f : 1.0f : 0);
}
static char *join(char *o, const char *s) { while (*s) *o++ = *s++; *o = 0; return o; }
static char *gigabytes(char *o, int mb) { // 12.3 GB
	o = digits(o, mb / 1024, 1);
	if (mb < 100 * 1024) { *o++ = text_language ? ',' : '.'; o = digits(o, mb % 1024 * 10 / 1024, 1); }
	return join(o, " GB");
}
static void widget(Widget *layer, int parity, int k, const Item *t, const Config *c, const Names *names, const Input *in, float ox, float oy, float x, float y) {
	static const char *const MONTHS[2][12] = {{"January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"},
		{"gennaio", "febbraio", "marzo", "aprile", "maggio", "giugno", "luglio", "agosto", "settembre", "ottobre", "novembre", "dicembre"}};
	static const char *const DAYS[2][7] = {{"Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"}, {"domenica", "lunedì", "martedì", "mercoledì", "giovedì", "venerdì", "sabato"}};
	int l = text_language ? 1 : 0, month = (in->month + 11) % 12, color = c->color;
	int m = in->month < 3 ? in->month + 12 : in->month, yy = in->month < 3 ? in->year - 1 : in->year; // Zeller
	const char *day = DAYS[l][((in->day + 13 * (m + 1) / 5 + yy + yy / 4 - yy / 100 + yy / 400) % 7 + 6) % 7];
	char a[40] = "", b[48] = "", *o;
	float wide = (float)item_width(t->kind) * 150.0f - 30.0f;
	switch (t->kind) {
	case W_CLOCK: case W_BIGCLOCK:
		o = digits(a, in->hour, 1); *o++ = ':'; digits(o, in->minute, 2);
		if (t->kind == W_BIGCLOCK) { o = join(b, day); *o++ = ' '; o = digits(o, in->day, 1); *o++ = ' '; join(o, MONTHS[l][month]); }
		line(layer, parity, k, 0, a, x, y + (b[0] ? 16.0f : 0), t->kind == W_CLOCK ? 1.5f : 1.75f, wide, color);
		line(layer, parity, k, 1, b, x, y - 42.0f, 0.8f, wide, color);
		line(layer, parity, k, 2, "", x, y, 1, wide, color);
		break;
	case W_DATE:
		digits(a, in->day, 1);
		line(layer, parity, k, 0, a, x, y, 1.15f, wide, color);
		line(layer, parity, k, 1, day, x, y + 44.0f, 0.62f, wide + 14, color);
		line(layer, parity, k, 2, MONTHS[l][month], x, y - 44.0f, 0.62f, wide + 14, color);
		break;
	case W_BATTERY:
		join(digits(a, in->battery < 0 ? 0 : in->battery, 1), "%");
		line(layer, parity, k, 0, a, x, y + 8.0f, 0.85f, wide, color);
		line(layer, parity, k, 1, in->charging ? say("Charging", "In carica") : say("Battery", "Batteria"), x, y - 36.0f, 0.62f, wide + 14, color);
		line(layer, parity, k, 2, "", x, y, 1, wide, color);
		break;
	case W_STORAGE:
		if (in->total_mb) { gigabytes(a, in->free_mb); gigabytes(join(b, say("free of ", "liberi su ")), in->total_mb); }
		else join(a, "-");
		line(layer, parity, k, 0, a, x, y + 10.0f, 0.95f, wide, color);
		line(layer, parity, k, 1, b, x, y - 34.0f, 0.7f, wide, color);
		line(layer, parity, k, 2, "", x, y, 1, wide, color);
		break;
	case W_RECENT:
		line(layer, parity, k, 0, "", x, y, 1, wide, color);
		line(layer, parity, k, 1, say("Opened lately", "Aperte di recente"), x, y + 48.0f, 0.62f, wide, color);
		line(layer, parity, k, 2, board.recent[0][0] ? "" : "-", x, y - 10.0f, 0.8f, wide, color);
		for (int i = 0; i < 3; i++) tile_show(-1, names, name_of(names, board.recent[i]), c->shape ? c->shape : SHAPE_ROUND, ox + x + 130.0f * (float)(i - 1), oy + y - 14.0f, 0.66f, shown);
		break;
	}

}

// ---- a dashboard ----
static void dashboard(Widget *layer, int index, const Config *c, const Names *names, const Input *in, float ox, float oy, int *budget) {
	static const float SIZES[3] = {0.76f, 0.86f, 0.9f}, TEXTS[3] = {0.85f, 1.0f, 1.15f};
	const Page *p = &board.page[index];
	int parity = index & 1, widgets = 0, names_used = 0;
	bool here = index == page && (used_buttons || mode != BROWSE);
	int chosen = here && mode != MOVE ? board_at(p, col, row) : here ? moving : -1;
	float off = ((float)index - at) * 960.0f;
	const float *pos = w_pos(layer);
	if (absf(pos[0] - ox - off) > 0.01f || absf(pos[1] - oy) > 0.01f) w_set_pos(layer, ox + off, oy);
	put_alpha(layer, shown);
	bool lit[B_COUNT] = {false}, panels[WIDGETS] = {false};
	for (int i = 0; i < p->n; i++) {
		const Item *t = &p->item[i];
		float x = cell_x((float)t->c + (float)(item_width(t->kind) - 1) / 2), y = cell_y(t->r);
		bool lifted = mode == MOVE && here && i == moving;
		if (lifted) { x = cell_x((float)col + (float)(item_width(t->kind) - 1) / 2); y = cell_y(row) + 8.0f; }
		if (t->kind == W_APP) {
			const Name *name = name_of(names, t->id);
			bool there = tile_show(-1, names, name, c->shape ? c->shape : SHAPE_CIRCLE, ox + off + x, oy + y + 10.0f, SIZES[c->size] * (i == chosen ? 1.12f : 1), shown);
			int n = names_used++;
			if (!name || (!c->labels && there)) continue;
			uint32_t key = sum(t->id) ^ (uint32_t)(c->color << 4 | c->text << 1);
			Widget *text = kid(layer, BOARD_ID + (uint32_t)n);
			if (written[parity][n] != key) {
				if (!*budget) continue;
				--*budget;
				write_text(text, name, 142.0f, 0.62f * TEXTS[c->text], false, c->color);
				written[parity][n] = key;
			}
			lit[n] = true;
			place_text(text, x, y + 10.0f - 62.0f * SIZES[c->size] - 14.0f, 0.62f * TEXTS[c->text], 1);
		} else if (widgets < WIDGETS) {
			int k = widgets++;
			show_panel(parity * WIDGETS + k, item_width(t->kind), ox + off + x, oy + y, shown * (i == chosen ? 1.0f : 0.8f));
			panels[k] = true;
			widget(layer, parity, k, t, c, names, in, ox + off, oy, x, y);
			for (int n = 0; n < LINES; n++) lit[B_TEXT + k * LINES + n] = true;
		}
	}
	bool empty = here && mode == BROWSE && chosen < 0 && !p->drawer, hint = !p->n;
	if (empty || hint) {
		const char *s = hint ? say("Square or a long touch: apps, widgets, pages", "Quadrato o tocco lungo: app, widget, pagine") : "+";
		Widget *t = kid(layer, BOARD_ID + B_PLUS);
		if (written[parity][B_PLUS] != sum(s)) { write_plain(t, s, 800, 48, 0); written[parity][B_PLUS] = sum(s); }
		place_text(t, hint ? 0 : cell_x((float)col), hint ? 0 : cell_y(row), hint ? 0.9f : 1.6f, 0.7f);
		lit[B_PLUS] = true;
	}
	for (int i = 0; i < B_COUNT; i++) if (!lit[i]) put_alpha(kid(layer, BOARD_ID + (uint32_t)i), 0);
	for (int k = 0; k < WIDGETS; k++) if (!panels[k] && panel(parity * WIDGETS + k)) put_alpha(panel(parity * WIDGETS + k), 0);
}

// ---- menu ----
static void open_menu(int kind) {
	menu.kind = kind;
	menu.sel = menu.top = 0;
	mode = MENU;
	for (int i = 0; i < M_COUNT; i++) menu.written[i] = 0;
	int n = 0;
	const Page *p = &board.page[page];
	int item = p->drawer ? -1 : board_at(p, col, row);
	if (kind == MENU_CELL) {
		if (item >= 0) {
			if (p->item[item].kind == W_APP) menu.act[n++] = DO_OPEN;
			menu.act[n++] = DO_MOVE; menu.act[n++] = DO_REMOVE;
		} else { menu.act[n++] = DO_APP; menu.act[n++] = DO_WIDGET; }
		menu.act[n++] = DO_PAGE;
	} else if (kind == MENU_DRAWER) { menu.act[n++] = DO_OPEN; menu.act[n++] = DO_HOME; menu.act[n++] = DO_HIDE; menu.act[n++] = DO_PAGE; }
	else if (kind == MENU_PAGE) { menu.act[n++] = DO_LEFT; menu.act[n++] = DO_RIGHT; menu.act[n++] = DO_TURN; menu.act[n++] = DO_MAIN; menu.act[n++] = DO_DROP; }
	else if (kind == MENU_WIDGETS) n = W_KINDS - 1;
	menu.count = n; // the list of the apps: every frame
}
static const char *act_text(int act) {
	bool drawer = board.page[page].drawer;
	switch (act) {
	case DO_OPEN: return say("Open", "Apri");
	case DO_APP: return say("Put an app here", "Metti un'app qui");
	case DO_WIDGET: return say("Put a widget here", "Metti un widget qui");
	case DO_MOVE: return say("Move", "Sposta");
	case DO_REMOVE: return say("Take away", "Togli");
	case DO_PAGE: return say("This page...", "Questa pagina...");
	case DO_HOME: return say("Put it on a dashboard", "Metti in una dashboard");
	case DO_HIDE: return say("Hide from the drawer", "Nascondi dal cassetto");
	case DO_LEFT: return say("New page on the left", "Nuova pagina a sinistra");
	case DO_RIGHT: return say("New page on the right", "Nuova pagina a destra");
	case DO_TURN: return drawer ? say("Make it a dashboard", "Falla diventare dashboard") : say("Make it an app drawer", "Falla diventare cassetto app");
	case DO_MAIN: return say("Start from this page", "Parti da questa pagina");
	case DO_DROP: return say("Remove the page", "Elimina la pagina");
	}
	return "";
}
static const char *widget_text(int kind) {
	static const char *const T[2][W_KINDS] = {{"", "Clock", "Clock and date", "Day", "Battery", "Free space", "Opened lately"}, {"", "Orologio", "Orologio e data", "Giorno", "Batteria", "Spazio libero", "Aperte di recente"}};
	return T[text_language ? 1 : 0][kind];
}
static const char *note = 0; // a line in the menu when something can't be done
static void go(int to) { page = to < 0 ? 0 : to >= board.pages ? board.pages - 1 : to; }

static void choose(const Names *names, const uint16_t *apps, int sel) {
	Page *p = &board.page[page];
	int item = p->drawer ? -1 : board_at(p, col, row);
	mode = BROWSE;
	note = 0;
	if (menu.kind == MENU_APPS) { board_add(p, W_APP, col, row, names->list[apps[sel]].id); changed(); return; }
	if (menu.kind == MENU_WIDGETS) {
		if (board_add(p, sel + 1, col, row, "")) changed();
		else { mode = MENU; note = say("There is no room for it here", "Qui non c'è posto"); }
		return;
	}
	int chosen = desk_chosen();
	const char *app = p->drawer ? (chosen >= 0 ? names->list[chosen].id : "") : item >= 0 ? p->item[item].id : "";
	bool ok = true;
	switch (menu.act[sel]) {
	case DO_OPEN: open_app(app); return;
	case DO_APP: open_menu(MENU_APPS); return;
	case DO_WIDGET: open_menu(MENU_WIDGETS); return;
	case DO_PAGE: open_menu(MENU_PAGE); return;
	case DO_MOVE: moving = item; col = p->item[item].c; mode = MOVE; return;
	case DO_REMOVE: board_remove(p, item); break;
	case DO_HOME: { // the main page if it is one, then the others
		ok = !board.page[board.main].drawer && board_add_free(&board.page[board.main], W_APP, app);
		for (int i = 0; i < board.pages && !ok; i++) ok = board_add_free(&board.page[i], W_APP, app);
		break;
	}
	case DO_HIDE: ok = config_hide(home_config, app, true); if (ok) home_config_changed = 1; break;
	case DO_LEFT: ok = board_new_page(&board, page, false); if (ok) at += 1; break;
	case DO_RIGHT: ok = board_new_page(&board, page + 1, false); if (ok) page++; break;
	case DO_TURN: ok = board_turn_page(&board, page); break;
	case DO_MAIN: board.main = page; break;
	case DO_DROP: ok = board_drop_page(&board, page); go(page); at = (float)page; break;
	}
	if (ok) { changed(); return; }
	mode = MENU;
	note = menu.act[sel] == DO_HOME ? say("The dashboards are full", "Le dashboard sono piene") : menu.act[sel] == DO_HIDE ? say("This one can't be hidden", "Questa non si può nascondere") :
		menu.act[sel] == DO_LEFT || menu.act[sel] == DO_RIGHT ? say("Seven pages at most", "Al massimo sette pagine") : say("One app drawer has to stay", "Un cassetto app deve restare");
}

#define ROW_H 42.0f
static float menu_top(void) { return (float)menu.rows * ROW_H / 2; }
static void draw_menu(Widget *layer, const Config *c, const Names *names, const uint16_t *apps, float ox, float oy) {
	int rows = menu.count < MENU_ROWS ? menu.count : MENU_ROWS;
	Widget *box = kid(layer, MENU_ID);
	float high = (float)rows * ROW_H + 92.0f;
	if (menu.rows != rows) {
		static const uint8_t DARK[4] = {8, 12, 22, 242};
		int size = image_panel(76, (int)(high / 6), 4, DARK, png);
		if (size && w_picture(box, png, size)) { w_set_size(box, 460, high); w_set_color(box, 1, 1, 1, 1); }
		menu.rows = rows;
	}
	w_set_pos(layer, ox, oy);
	place_text(box, 0, 0, 1, 1);
	for (int i = 0; i < MENU_ROWS; i++) {
		Widget *t = kid(layer, MENU_ID + 1 + (uint32_t)i);
		int k = menu.top + i;
		if (k >= menu.count || i >= rows) { put_alpha(t, 0); continue; }
		bool sel = k == menu.sel;
		uint32_t key = (uint32_t)(k + 1) << 1 | sel;
		if (menu.written[i] != key) {
			const char *s = menu.kind == MENU_WIDGETS ? widget_text(k + 1) : menu.kind == MENU_APPS ? "" : act_text(menu.act[k]);
			Name own, *name = &own;
			if (menu.kind == MENU_APPS) own = names->list[apps[k]];
			else { int len = 0; while (s[len]) len++; own.len = (uint8_t)utf8_to_16(s, len, own.text, NAME_MAX); }
			write_text(t, name, 390.0f, 1.0f, true, sel ? (c->color ? c->color : 1) : 0);
			menu.written[i] = key;
		}
		place_text(t, -200.0f + 205.0f, menu_top() - 16.0f - ROW_H * ((float)i + 0.5f), 1.0f, sel ? 1.0f : 0.75f);
	}
	const char *title = menu.kind == MENU_APPS ? say("Which app?", "Quale app?") : menu.kind == MENU_WIDGETS ? say("Which widget?", "Quale widget?") : menu.kind == MENU_PAGE ? say("This page", "Questa pagina") : say("Home screen", "Schermata principale");
	const char *hint = note ? note : "";
	const char *both[2] = {title, hint};
	for (int i = 0; i < 2; i++) {
		Widget *t = kid(layer, MENU_ID + 1 + M_TITLE + (uint32_t)i);
		if (menu.written[M_TITLE + i] != sum(both[i])) { write_plain(t, both[i], 440.0f / 0.8f, 48, i ? 3 : c->color); menu.written[M_TITLE + i] = sum(both[i]); }
		place_text(t, 0, i ? -high / 2 + 20.0f : high / 2 - 28.0f, i ? 0.68f : 0.85f, both[i][0] ? 1 : 0);
	}
}

// ---- a frame ----
static bool step_cell(int dir) { // false: off the page
	const Page *p = &board.page[page];
	int c = col, r = row, item = mode == MOVE ? -1 : board_at(p, col, row);
	if (item >= 0) { // from its own edge
		if (dir == DIR_LEFT) c = p->item[item].c;
		if (dir == DIR_RIGHT) c = p->item[item].c + item_width(p->item[item].kind) - 1;
	}
	c += dir == DIR_RIGHT ? 1 : dir == DIR_LEFT ? -1 : 0;
	r += dir == DIR_DOWN ? 1 : dir == DIR_UP ? -1 : 0;
	int wide = mode == MOVE ? item_width(p->item[moving].kind) : 1;
	if (c < 0 || c + wide > COLUMNS) return false;
	col = c;
	if (r >= 0 && r < ROWS) row = r;
	return true;
}
static void turn(int by) {
	int to = page + by;
	if (to < 0 || to >= board.pages) return;
	if (!board.page[page].drawer || !board.page[to].drawer) col = by > 0 ? 0 : COLUMNS - 1;
	page = to;
	fresh = true;
}
static void drop_moving(void) {
	Page *p = &board.page[page];
	int other = board_at(p, col, row);
	if (board_fits(p, p->item[moving].kind, col, row, moving)) { p->item[moving].c = (uint8_t)col; p->item[moving].r = (uint8_t)row; }
	else if (p->item[moving].kind == W_APP && other >= 0 && p->item[other].kind == W_APP) { // the two change places
		p->item[other].c = p->item[moving].c; p->item[other].r = p->item[moving].r;
		p->item[moving].c = (uint8_t)col; p->item[moving].r = (uint8_t)row;
	} else return;
	mode = BROWSE;
	changed();
}

static void touch(const Input *in, const Names *names, const uint16_t *apps, Part *part) {
	float x = in->tx, y = in->ty + 16.0f;
	int c = (int)((x + 450.0f) / 150.0f), r = (int)((234.0f - y) / 156.0f);
	c = c < 0 ? 0 : c >= COLUMNS ? COLUMNS - 1 : c;
	r = r < 0 ? 0 : r >= ROWS ? ROWS - 1 : r;
	bool drawer = board.page[page].drawer;
	if (in->touch && !finger.down) {
		finger.down = true;
		finger.moved = finger.across = false;
		finger.dead = in->ty > 236.0f;
		finger.x = finger.x0 = x;
		finger.y = finger.y0 = y;
		finger.at0 = at;
		finger.speed = 0;
		finger.frames = 0;
		return;
	}
	if (!finger.down) return;
	if (in->touch) {
		finger.frames++;
		if (!finger.moved && (absf(x - finger.x0) > 16.0f || absf(y - finger.y0) > 16.0f)) {
			finger.moved = true;
			finger.across = mode == BROWSE && absf(x - finger.x0) > absf(y - finger.y0);
		}
		if (finger.across && !finger.dead) {
			part->cancel = true;
			used_buttons = false;
			finger.speed = (finger.x - x) / 960.0f;
			at = finger.at0 + (finger.x0 - x) / 960.0f;
			if (at < -0.2f) at = -0.2f;
			if (at > (float)board.pages - 0.8f) at = (float)board.pages - 0.8f;
		}
		if (finger.frames == 36 && !finger.moved && !finger.dead && mode == BROWSE && !drawer) {
			col = c; row = r;
			finger.dead = true;
			open_menu(MENU_CELL);
		}
		finger.x = x;
		finger.y = y;
		return;
	}
	finger.down = false;
	if (finger.dead) return;
	if (finger.across) {
		part->cancel = true;
		float aim = at + finger.speed * 8.0f;
		int to = aim > (float)page + 0.35f ? page + 1 : aim < (float)page - 0.35f ? page - 1 : page;
		if (to != page) turn(to - page);
		return;
	}
	if (finger.moved) return;
	x = finger.x; y = finger.y;
	if (mode == MENU) {
		float down = menu_top() - 16.0f - y;
		int i = (int)(down / ROW_H);
		if (absf(x) > 230.0f || absf(y) > (float)menu.rows * ROW_H / 2 + 46.0f) mode = BROWSE;
		else if (down >= 0 && i < menu.rows && menu.top + i < menu.count) { menu.sel = menu.top + i; choose(names, apps, menu.sel); }
		return;
	}
	if (drawer) return; // desk.c's
	c = (int)((finger.x + 450.0f) / 150.0f); r = (int)((234.0f - finger.y) / 156.0f);
	c = c < 0 ? 0 : c >= COLUMNS ? COLUMNS - 1 : c;
	r = r < 0 ? 0 : r >= ROWS ? ROWS - 1 : r;
	if (mode == MOVE) {
		int wide = item_width(board.page[page].item[moving].kind);
		col = c + wide > COLUMNS ? COLUMNS - wide : c;
		row = r;
		drop_moving();
		return;
	}
	int item = board_at(&board.page[page], c, r);
	col = c; row = r;
	if (item >= 0 && board.page[page].item[item].kind == W_APP) open_app(board.page[page].item[item].id);
	else if (item >= 0 && board.page[page].item[item].kind == W_RECENT) open_app(board.recent[c - board.page[page].item[item].c]);
}

static void load(const Names *names, const uint16_t *apps, int total) {
	if (loaded) return;
	int len = 0;
	while (board_text[len]) len++;
	if (!board_parse(&board, board_text, len)) { board_default(&board, names, apps, total); changed(); }
	loaded = true;
	page = board.main;
	at = (float)page;
}
int launcher_recent(const Names *names, uint32_t gen, const Name **out, int most) {
	const uint16_t *apps;
	int total = desk_apps(home_config, names, gen, &apps), n = 0;
	if (total) load(names, apps, total);
	for (int i = 0; loaded && i < RECENT && n < most; i++) { const Name *a = name_of(names, board.recent[i]); if (a && !config_hidden(home_config, a->id)) out[n++] = a; }
	return n;
}
void launcher_opened(const char *id) { if (loaded) { board_recent(&board, id); changed(); } }

void launcher_frame(Config *cfg, const Names *names, uint32_t gen, const Input *in, Widget *holder, bool on, bool front, float ox, float oy) {
	Widget *layer[2] = {layer_of(holder, BOARD_LAYER, on, 0), layer_of(holder, BOARD_LAYER + 1, on, 1)};
	if (on) desk_ready(holder);
	Widget *top = layer_of(holder, MENU_LAYER, on, -1);
	if (rest) rest--;
	if (!on || failed || !layer[0] || !layer[1] || !top) {
		if (shown > 0) for (int i = 0; i < 2; i++) if (layer[i]) w_set_alpha(layer[i], 0);
		if (menu.shown > 0 && top) w_set_alpha(top, 0);
		if (shown > 0) for (int i = 0; i < PANELS; i++) if (panel(i)) put_alpha(panel(i), 0);
		shown = menu.shown = 0;
		if (mode == MENU) mode = BROWSE;
		fresh = true;
		return;
	}
	const uint16_t *apps;
	int total = desk_apps(cfg, names, gen, &apps);
	if (!total) return;
	load(names, apps, total);
	if (page >= board.pages) go(page);
	uint32_t pressed = in->buttons & ~pad_was;
	bool ok = in->ok && !ok_was, back = in->back && !back_was, select = in->buttons & 1;
	pad_was = in->buttons;
	ok_was = in->ok;
	back_was = in->back;
	Part part = {.edge = DIR_NONE};
	static bool first_front = true;
	if (!front) { fresh = true; finger.down = false; first_front = true; }
	else if (first_front) { ok = back = false; pressed = 0; first_front = false; }

	bool drawer = board.page[page].drawer;
	if (front && (mode != BROWSE || !drawer)) {
		int dir = steps(in, fresh);
		fresh = false;
		if ((dir != DIR_NONE || ok) && !used_buttons && mode == BROWSE) { used_buttons = true; dir = DIR_NONE; ok = false; }
		if (mode == MENU) {
			if (menu.kind == MENU_APPS) menu.count = total;
			if (dir == DIR_DOWN || dir == DIR_UP) { menu.sel += dir == DIR_DOWN ? 1 : -1; menu.sel = menu.sel < 0 ? menu.count - 1 : menu.sel >= menu.count ? 0 : menu.sel; }
			if (menu.kind == MENU_APPS && (dir >= DIR_LEFT)) { menu.sel += dir == DIR_RIGHT ? MENU_ROWS : -MENU_ROWS; menu.sel = menu.sel < 0 ? 0 : menu.sel >= menu.count ? menu.count - 1 : menu.sel; }
			if (menu.sel < menu.top) menu.top = menu.sel;
			if (menu.sel >= menu.top + MENU_ROWS) menu.top = menu.sel - MENU_ROWS + 1;
			if (dir != DIR_NONE) note = 0;
			if (back) { mode = BROWSE; note = 0; }
			else if (ok && menu.sel < menu.count) choose(names, apps, menu.sel);
		} else {
			if (dir != DIR_NONE && !step_cell(dir) && mode == BROWSE) turn(dir == DIR_RIGHT ? 1 : -1);
			int item = board_at(&board.page[page], col, row);
			if (mode == MOVE) { if (ok) drop_moving(); else if (back) { col = board.page[page].item[moving].c; row = board.page[page].item[moving].r; mode = BROWSE; } }
			else if (ok && item >= 0 && board.page[page].item[item].kind == W_APP) open_app(board.page[page].item[item].id);
			else if (ok && item >= 0 && board.page[page].item[item].kind == W_RECENT) open_app(board.recent[0]);
			else if ((ok && item < 0) || pressed & 0x8000) { used_buttons = true; open_menu(MENU_CELL); }
			else if (back && page != board.main) go(board.main);
		}
	} else if (front && back && page != board.main) go(board.main);
	if (front && mode == BROWSE && !select && pressed & 0x300) turn(pressed & 0x200 ? 1 : -1);
	if (front) touch(in, names, apps, &part);

	bool dragging = finger.down && finger.across;
	if (!dragging) { at += ((float)page - at) * 0.22f; if (absf((float)page - at) < 0.002f) at = (float)page; }
	shown += 0.1f;
	if (shown > 1) shown = 1;

	// The two pages in sight, or the one
	int left_page = (int)(at < 0 ? 0 : at), budget = 4, drawn = -1;
	bool used[2] = {false, false};
	for (int i = left_page; i <= left_page + 1 && i < board.pages; i++) {
		if (absf((float)i - at) >= 0.999f) continue;
		if (board.page[i].drawer) { if (drawn < 0 || absf((float)i - at) < 0.5f) drawn = i; continue; }
		used[i & 1] = true;
		dashboard(layer[i & 1], i, cfg, names, in, ox, oy, &budget);
	}
	for (int k = 0; k < 2; k++) if (!used[k]) {
		put_alpha(layer[k], 0);
		for (int i = 0; i < WIDGETS; i++) if (panel(k * WIDGETS + i)) put_alpha(panel(k * WIDGETS + i), 0);
	}
	if (drawn >= 0) {
		Config c = *cfg; // what turns around the selected one has no place beside other pages
		if (desk_style(&c) == DESK_FOLLOW) c.view = VIEW_LABELS;
		board_part(&board, drawn, total, &part.first, &part.count);
		desk_frame(&c, names, gen, in, holder, true, front && drawn == page && mode == BROWSE && !dragging && at == (float)page, ox + ((float)drawn - at) * 960.0f, oy, &part);
		if (part.edge != DIR_NONE) turn(part.edge == DIR_RIGHT ? 1 : -1);
		if (part.held) open_menu(MENU_DRAWER);
		if (home_open[0]) { board_recent(&board, home_open); changed(); }
	} else desk_frame(cfg, names, gen, in, holder, false, false, ox, oy, 0);

	for (int i = 0; i < BOARD_PAGES; i++) {
		int k = WIDGETS * 2 + i;
		if (!panel(k)) continue;
		if (i >= board.pages || board.pages < 2) { put_alpha(panel(k), 0); continue; }
		float near = 1 - absf((float)i - at);
		show_panel(k, 0, ox + 18.0f * ((float)i - (float)(board.pages - 1) / 2), oy - 249.0f, shown * (0.3f + 0.7f * (near < 0 ? 0 : near)));
	}
	if (mode == MENU) { if (menu.kind == MENU_APPS) menu.count = total; draw_menu(top, cfg, names, apps, ox, oy); }
	menu.shown += mode == MENU ? 0.2f : -0.2f;
	menu.shown = menu.shown < 0 ? 0 : menu.shown > 1 ? 1 : menu.shown;
	put_alpha(top, menu.shown);
	pad_inject = 0;
	pad_strip = front ? PAF_DPAD | PAF_CROSS | PAF_CIRCLE | PAF_L | PAF_R | 0x80 : 0;
}
