// The pages of the Android-like home screen: dashboards with apps and widgets, and drawers with every app.
// ur0:data/rtlivearea/desk.txt:
//   main=1               the page the home screen starts on, from 0
//   page=dashboard       a page; its things follow it
//   app=0,2,PCSE00001    column and row of its first cell
//   widget=0,0,clock
//   page=drawer
//   recent=PCSE00001     opened lately, the last one first
#include "board.h"

const char *const WIDGET_KEYS[W_KINDS] = {"app", "clock", "bigclock", "date", "battery", "storage", "recent"};
static const uint8_t WIDE[W_KINDS] = {1, 2, 3, 1, 1, 2, 3};
int item_width(int kind) { return WIDE[kind]; }

static bool same(const char *a, const char *b) { int i = 0; while (a[i] && a[i] == b[i]) i++; return a[i] == b[i]; }
static void copy_id(char *to, const char *from) { int i = 0; for (; i < ID_SIZE - 1 && from[i]; i++) to[i] = from[i]; for (; i < ID_SIZE; i++) to[i] = 0; }

int board_at(const Page *p, int c, int r) {
	for (int i = 0; i < p->n; i++) if (p->item[i].r == r && c >= p->item[i].c && c < p->item[i].c + WIDE[p->item[i].kind]) return i;
	return -1;
}
bool board_fits(const Page *p, int kind, int c, int r, int skip) {
	if (c < 0 || r < 0 || r >= ROWS || c + WIDE[kind] > COLUMNS) return false;
	for (int i = 0; i < WIDE[kind]; i++) { int at = board_at(p, c + i, r); if (at >= 0 && at != skip) return false; }
	int widgets = 0;
	for (int i = 0; i < p->n; i++) widgets += i != skip && p->item[i].kind != W_APP;
	return kind == W_APP || widgets < WIDGETS;
}
bool board_add(Page *p, int kind, int c, int r, const char *id) {
	if (p->drawer || p->n >= CELLS || !board_fits(p, kind, c, r, -1)) return false;
	Item *i = &p->item[p->n++];
	i->kind = (uint8_t)kind; i->c = (uint8_t)c; i->r = (uint8_t)r;
	copy_id(i->id, id);
	return true;
}
bool board_add_free(Page *p, int kind, const char *id) {
	for (int r = 0; r < ROWS; r++) for (int c = 0; c < COLUMNS; c++) if (board_add(p, kind, c, r, id)) return true;
	return false;
}
void board_remove(Page *p, int i) {
	if (i < 0 || i >= p->n) return;
	for (p->n--; i < p->n; i++) p->item[i] = p->item[i + 1];
}
static int drawers(const Board *b) { int n = 0; for (int i = 0; i < b->pages; i++) n += b->page[i].drawer; return n; }
bool board_new_page(Board *b, int at, bool drawer) {
	if (b->pages >= BOARD_PAGES || at < 0 || at > b->pages) return false;
	for (int i = b->pages; i > at; i--) b->page[i] = b->page[i - 1];
	b->page[at] = (Page){.drawer = drawer};
	b->pages++;
	if (b->main >= at) b->main++;
	return true;
}
bool board_drop_page(Board *b, int at) { // the apps have to be somewhere: the last drawer stays
	if (at < 0 || at >= b->pages || b->pages < 2 || (b->page[at].drawer && drawers(b) < 2)) return false;
	for (int i = at; i < b->pages - 1; i++) b->page[i] = b->page[i + 1];
	b->pages--;
	if (b->main > at || b->main >= b->pages) b->main--;
	return true;
}
bool board_turn_page(Board *b, int at) { // dashboard or drawer
	if (at < 0 || at >= b->pages || (b->page[at].drawer && drawers(b) < 2)) return false;
	b->page[at] = (Page){.drawer = !b->page[at].drawer};
	return true;
}
void board_part(const Board *b, int at, int total, int *first, int *count) { // the apps of a drawer
	int before = 0, all = drawers(b);
	for (int i = 0; i < at; i++) before += b->page[i].drawer;
	if (all < 1) all = 1;
	int each = (total + all - 1) / all;
	*first = before * each > total ? total : before * each;
	*count = *first + each > total ? total - *first : each;
}
void board_recent(Board *b, const char *id) {
	int at = 0;
	while (at < RECENT - 1 && !same(b->recent[at], id)) at++;
	for (; at; at--) copy_id(b->recent[at], b->recent[at - 1]);
	copy_id(b->recent[0], id);
}
void board_default(Board *b, const Names *names, const uint16_t *order, int total) {
	*b = (Board){.pages = 3, .main = 1};
	board_add(&b->page[0], W_DATE, 0, 0, "");
	board_add(&b->page[0], W_STORAGE, 2, 0, "");
	board_add(&b->page[0], W_BATTERY, 5, 0, "");
	board_add(&b->page[0], W_RECENT, 0, 1, "");
	board_add(&b->page[1], W_BIGCLOCK, 0, 0, "");
	board_add(&b->page[1], W_BATTERY, 5, 0, "");
	for (int i = 0; i < total && i < COLUMNS; i++) board_add(&b->page[1], W_APP, i, 2, names->list[order[i]].id);
	b->page[2].drawer = true;
}

typedef struct { char *out; int n, size; } Out;
static void put(Out *o, const char *s) { while (*s && o->n < o->size - 1) o->out[o->n++] = *s++; o->out[o->n] = 0; }
int board_print(const Board *b, char *out, int size) {
	Out o = {out, 0, size};
	char d[2] = {(char)('0' + b->main), 0};
	put(&o, "main="); put(&o, d); put(&o, "\n");
	for (int i = 0; i < b->pages; i++) {
		const Page *p = &b->page[i];
		put(&o, p->drawer ? "page=drawer\n" : "page=dashboard\n");
		for (int k = 0; k < p->n; k++) {
			const Item *t = &p->item[k];
			char at[5] = {(char)('0' + t->c), ',', (char)('0' + t->r), ',', 0};
			put(&o, t->kind == W_APP ? "app=" : "widget="); put(&o, at); put(&o, t->kind == W_APP ? t->id : WIDGET_KEYS[t->kind]); put(&o, "\n");
		}
	}
	for (int i = 0; i < RECENT; i++) if (b->recent[i][0]) { put(&o, "recent="); put(&o, b->recent[i]); put(&o, "\n"); }
	return o.n;
}
// Whatever doesn't make sense is left out. False: nothing to go by
bool board_parse(Board *b, const char *t, int len) {
	int main_page = 0, recent = 0;
	*b = (Board){0};
	for (int p = 0; p < len;) {
		char key[12], v[24];
		int k = 0, n = 0;
		while (p < len && t[p] != '\n' && t[p] != '=') { if (k < 11 && t[p] > ' ') key[k++] = t[p]; p++; }
		if (p < len && t[p] == '=') p++;
		while (p < len && t[p] != '\n') { if (n < 23 && t[p] > ' ') v[n++] = t[p]; p++; }
		p++;
		key[k] = v[n] = 0;
		Page *page = b->pages ? &b->page[b->pages - 1] : 0;
		if (same(key, "main") && v[0] >= '0' && v[0] <= '9') main_page = v[0] - '0';
		else if (same(key, "page") && b->pages < BOARD_PAGES) b->page[b->pages++].drawer = same(v, "drawer");
		else if (same(key, "recent") && n == ID_SIZE - 1 && recent < RECENT) copy_id(b->recent[recent++], v);
		else if (page && n > 4 && v[1] == ',' && v[3] == ',' && v[0] >= '0' && v[2] >= '0' && v[0] <= '9' && v[2] <= '9') {
			if (same(key, "app") && n == 4 + ID_SIZE - 1) board_add(page, W_APP, v[0] - '0', v[2] - '0', v + 4);
			for (int i = 1; i < W_KINDS && same(key, "widget"); i++) if (same(v + 4, WIDGET_KEYS[i])) board_add(page, i, v[0] - '0', v[2] - '0', "");
		}
	}
	if (!b->pages) return false;
	if (!drawers(b) && !board_new_page(b, b->pages, true)) b->page[b->pages - 1] = (Page){.drawer = true};
	b->main = main_page < b->pages ? main_page : 0;
	return true;
}
