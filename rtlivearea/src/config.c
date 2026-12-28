#include <stddef.h>
#include "rla.h"

const char *const VIEW_KEYS[VIEW_COUNT] = {"vita", "labels", "tidy", "list2", "list1", "hero", "honey", "ring",
	"cross", "flow", "wheel", "dock", "clock", "stairs", "edges", "wave",
	"strip", "cards", "tiles", "shelves", "browser"};

#define F(name, most) {#name, offsetof(Config, name), most}
// What the file holds. The other options of before 1.4 keep the value of config_defaults
const Field FIELDS[] = {F(style, STYLE_COUNT - 1), F(menu, 1),
	F(a_pages, 1), F(a_shape, SHAPE_COUNT - 2), F(a_size, 2), F(a_labels, 1), F(a_back, 4),
	F(f_accent, 4), F(f_art, 1), F(f_info, 1),
	F(b_color, 3), F(b_lights, 1), F(b_info, 1),
	F(o_color, 3), F(intro, 1), F(shade, 1), F(tall, 1), F(glass, 2), F(music, 1), F(launch, 1), F(power, 1), F(p_layout, 1), F(p_widget, 1), F(p_hide, 1), F(combo_on, 1), F(w1, CORNER_COUNT - 1), F(w2, CORNER_COUNT - 1), F(w3, CORNER_COUNT - 1), F(w4, CORNER_COUNT - 1),
	F(auto_news, 1), F(auto_info, 1), F(news, 1), F(feed1, 1), F(feed2, 1), F(feed3, 1), F(feed4, 1), F(feed5, 1), F(feed6, 1),
	F(feed7, 1), F(feed8, 1), F(feed9, 1), F(feed10, 1), F(feed11, 1), F(feed12, 1), F(feed13, 1), F(feed14, 1)};
const int FIELD_COUNT = sizeof FIELDS / sizeof *FIELDS;

static int *at(Config *c, int i) { return (int *)((char *)c + FIELDS[i].offset); }

void config_defaults(Config *c) {
	*c = (Config){.view = VIEW_VITA, .size = 1, .labels = 1, .text = 1, .zoom = 1, .combo = 1, .menu = 1,
		.intro = 1, .a_pages = 1, .a_shape = SHAPE_CIRCLE - 1, .a_size = 1, .a_labels = 1, .a_text = 1, .a_back = 1,
		.f_art = 1, .f_info = 1, .f_size = 1, .b_lights = 1, .b_info = 1,
		.p_layout = 1, .p_widget = 1, .p_hide = 1, .combo_on = 1, .shade = 1, .glass = 1, .music = 1, .launch = 1, .power = 1, .day = 1, .q1 = 1, .q2 = 2, .q3 = 3, .q4 = 4, .auto_news = 1, .auto_info = 1, .news = 1, .feed1 = 1, .feed7 = 1, .feed8 = 1, .feed10 = 1};
}
int style_next(int style, int step) { // the app in place of the home screen is chosen in Settings
	static const uint8_t ROUND[5] = {STYLE_ORIGINAL, STYLE_ANDROID, STYLE_FLIX, STYLE_BBN, STYLE_OSD};
	int at = 0;
	for (int i = 0; i < 5; i++) if (ROUND[i] == style) at = i;
	return ROUND[(at + step + 5) % 5];
}
void config_style(const Config *c, Config *e) {
	*e = *c;
	e->pages = PAGES_SONY;
	if (!c->p_widget) e->w1 = e->w2 = e->w3 = e->w4 = 0;
	if (!c->p_hide) for (int i = 0; i < HIDES; i++) e->hide[i][0] = 0;
	if (!c->combo_on) e->combo = 0;
	if (!c->p_layout) e->style = STYLE_ORIGINAL;
	if (e->style == STYLE_CUSTOM) return;
	for (int i = 0; i < PAGE_VIEWS; i++) e->page[i] = 0;
	e->view = VIEW_VITA;
	e->shape = SHAPE_VITA;
	e->dots = e->zoom = e->dim = 0;
	switch (e->style) {
	case STYLE_ANDROID:
		e->pages = c->a_pages ? PAGES_BOARD : PAGES_ONE;
		e->view = VIEW_LABELS;
		e->shape = c->a_shape + 1;
		e->size = c->a_size;
		e->labels = c->a_labels;
		e->text = c->a_text;
		e->color = c->a_color;
		e->zoom = 1;
		break;
	case STYLE_FLIX: e->pages = PAGES_FLIX; break;
	case STYLE_BBN: e->pages = PAGES_BBN; break;
	case STYLE_OSD: e->pages = PAGES_OSD; break;
	case STYLE_APP: e->pages = PAGES_APP; break;
	}
}

static bool same_id(const char *a, const char *b) {
	int i = 0;
	while (i < ID_SIZE - 1 && a[i] && a[i] == b[i]) i++;
	return i == ID_SIZE - 1 || a[i] == b[i];
}
bool config_hidden(const Config *c, const char *id) {
	if (!id[0] || same_id(id, SETTINGS_ID)) return false;
	for (int i = 0; i < HIDES; i++) if (c->hide[i][0] && same_id(c->hide[i], id)) return true;
	return false;
}
bool config_hide(Config *c, const char *id, bool hide) {
	int len = 0;
	while (id[len]) len++;
	if (len != ID_SIZE - 1 || same_id(id, SETTINGS_ID)) return false;
	for (int i = 0; i < HIDES; i++) if (c->hide[i][0] && same_id(c->hide[i], id)) { if (!hide) c->hide[i][0] = 0; return true; }
	for (int i = 0; hide && i < HIDES; i++) if (!c->hide[i][0]) { for (int k = 0; k < ID_SIZE; k++) c->hide[i][k] = id[k]; return true; }
	return !hide;
}

static bool is(const char *s, int len, const char *word) {
	int i = 0;
	while (i < len && word[i] && s[i] == word[i]) i++;
	return i == len && !word[i];
}
static bool space(char c) { return c == ' ' || c == '\t' || c == '\r'; }
// "page3" or "title3": 2, -1 if it isn't one
static int numbered(const char *s, int len, const char *word) {
	int i = 0;
	while (i < len && word[i] && s[i] == word[i]) i++;
	if (word[i] || i == len || len - i > 2) return -1;
	int n = 0;
	for (; i < len; i++) { if (s[i] < '0' || s[i] > '9') return -1; n = n * 10 + s[i] - '0'; }
	return n >= 1 && n <= PAGE_VIEWS ? n - 1 : -1;
}

int *config_field(Config *c, const char *key, int *most) {
	int len = 0;
	while (key[len]) len++;
	for (int i = 0; i < FIELD_COUNT; i++) if (is(key, len, FIELDS[i].key)) { *most = FIELDS[i].most; return at(c, i); }
	return 0;
}

void config_parse(Config *c, const char *t, int len) {
	int p = 0, old = 0; // of 1.2 and before, without a style: 1 for the page of all the apps
	bool style = false;
	while (p < len) {
		int end = p;
		while (end < len && t[end] != '\n') end++;
		int eq = p;
		while (eq < end && t[eq] != '=') eq++;
		if (eq < end) {
			int a = p, b = eq, v = eq + 1, e = end;
			while (a < b && space(t[a])) a++;
			while (b > a && space(t[b - 1])) b--;
			while (v < e && space(t[v])) v++;
			while (e > v && space(t[e - 1])) e--;
			int title = numbered(t + a, b - a, "title"), app = numbered(t + a, b - a, "app");
			if (is(t + a, b - a, "style")) style = true;
			if (is(t + a, b - a, "pages") && t[v] > '0') { old = 1; c->a_pages = t[v] == '2'; }
			if (is(t + a, b - a, "launcher")) { for (int i = 0; i < ID_SIZE; i++) c->launcher[i] = i < ID_SIZE - 1 && e - v == ID_SIZE - 1 ? t[v + i] : 0; }
			else if (is(t + a, b - a, "hide")) {
				char id[ID_SIZE] = {0};
				if (e - v == ID_SIZE - 1) { for (int i = 0; i < ID_SIZE - 1; i++) id[i] = t[v + i]; config_hide(c, id, true); }
			}
			else if (app >= 0) {
				for (int i = 0; app < SHADE_APPS && i < ID_SIZE; i++) c->app[app][i] = i < ID_SIZE - 1 && e - v == ID_SIZE - 1 ? t[v + i] : 0;
			}
			else if (title >= 0) {
				int n = 0;
				while (n < TITLE_SIZE - 1 && v + n < e) { c->title[title][n] = t[v + n]; n++; }
				while (n && v + n < e && (t[v + n] & 0xC0) == 0x80) n--; // not half a letter
				c->title[title][n] = 0;
			} else if (e - v == 1 && t[v] >= '0' && t[v] <= '9')
				for (int i = 0; i < FIELD_COUNT; i++)
					if (is(t + a, b - a, FIELDS[i].key) && t[v] - '0' <= FIELDS[i].most) *at(c, i) = t[v] - '0';
		}
		p = end + 1;
	}
	if (!style && old) c->style = STYLE_ANDROID;
	if (c->style == STYLE_CUSTOM || c->style == STYLE_OLD_XMB) c->style = STYLE_ORIGINAL; // of 1.3 and of 2.0
}

typedef struct { char *out; int n, size; } Out;
static void put(Out *o, const char *s) {
	while (*s && o->n < o->size - 1) o->out[o->n++] = *s++;
	o->out[o->n] = 0;
}
static void put_line(Out *o, const char *key, int number, const char *value) {
	char n[3] = {number > 9 ? '1' : (char)('0' + number), number > 9 ? (char)('0' + number - 10) : 0, 0};
	put(o, key);
	if (number) put(o, n);
	put(o, "=");
	put(o, value);
	put(o, "\n");
}
int config_print(const Config *c, char *out, int size) {
	Out o = {out, 0, size};
	for (int i = 0; i < FIELD_COUNT; i++) {
		char v[2] = {(char)('0' + *at((Config *)c, i)), 0};
		put_line(&o, FIELDS[i].key, 0, v);
	}
	for (int i = 0; i < PAGE_VIEWS; i++) if (c->title[i][0]) put_line(&o, "title", i + 1, c->title[i]);
	for (int i = 0; i < HIDES; i++) if (c->hide[i][0]) put_line(&o, "hide", 0, c->hide[i]);
	for (int i = 0; i < SHADE_APPS; i++) if (c->app[i][0]) put_line(&o, "app", i + 1, c->app[i]);
	if (c->launcher[0]) put_line(&o, "launcher", 0, c->launcher);
	return o.n;
}
