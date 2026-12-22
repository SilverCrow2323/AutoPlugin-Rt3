#include <stddef.h>
#include "rla.h"

const char *const VIEW_KEYS[VIEW_COUNT] = {"vita", "labels", "tidy", "list2", "list1", "hero", "honey", "ring",
	"cross", "flow", "wheel", "dock", "clock", "stairs", "edges", "wave"};

#define F(name, most) {#name, offsetof(Config, name), most}
const Field FIELDS[] = {F(view, VIEW_COUNT - 1), F(size, 2), F(labels, 1), F(text, 2), F(color, 7), F(anim, 3), F(zoom, 2), F(dim, 2),
	F(scroll, 6), F(idle, 2), F(tilt, 2), F(dots, 1), F(combo, 1)};
const int FIELD_COUNT = sizeof FIELDS / sizeof *FIELDS;

// In the order of the fields, combo left out: it is a habit, not a look
static const uint8_t PRESETS[PRESET_COUNT][12] = {
	{VIEW_VITA, 1, 1, 1, 0, 1, 0, 0, 0, 0, 0, 0},   // Vita
	{VIEW_LABELS, 1, 1, 1, 0, 1, 1, 0, 0, 0, 0, 0}, // with names
	{VIEW_CROSS, 1, 1, 1, 0, 1, 0, 1, 1, 0, 0, 1},  // cross
	{VIEW_FLOW, 1, 1, 1, 0, 1, 0, 1, 2, 0, 1, 1},   // cinema
	{VIEW_RING, 1, 1, 1, 2, 3, 1, 1, 4, 2, 0, 0},   // arcade
	{VIEW_LIST1, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 1},  // minimal
	{VIEW_LIST2, 1, 1, 1, 1, 1, 1, 1, 3, 0, 0, 1},  // Sector K
	{VIEW_CLOCK, 1, 1, 1, 0, 2, 1, 0, 1, 1, 1, 1},  // clock
};

static int *at(Config *c, int i) { return (int *)((char *)c + FIELDS[i].offset); }

void config_defaults(Config *c) {
	*c = (Config){.view = VIEW_LABELS, .size = 1, .labels = 1, .text = 1, .anim = 1, .zoom = 1, .combo = 1};
}
void config_preset(Config *c, int p) {
	if (p < 1 || p > PRESET_COUNT) return;
	for (int i = 0; i < 12; i++) *at(c, i) = PRESETS[p - 1][i];
	for (int i = 0; i < PAGE_VIEWS; i++) c->page[i] = 0;
}
int config_which_preset(const Config *c) {
	for (int i = 0; i < PAGE_VIEWS; i++) if (c->page[i]) return 0;
	for (int p = 0; p < PRESET_COUNT; p++) {
		int same = 0;
		while (same < 12 && *at((Config *)c, same) == PRESETS[p][same]) same++;
		if (same == 12) return p + 1;
	}
	return 0;
}

static bool is(const char *s, int len, const char *word) {
	int i = 0;
	while (i < len && word[i] && s[i] == word[i]) i++;
	return i == len && !word[i];
}
static bool space(char c) { return c == ' ' || c == '\t' || c == '\r'; }
static int view_of(const char *s, int len) {
	for (int i = 0; i < VIEW_COUNT; i++) if (is(s, len, VIEW_KEYS[i])) return i;
	return -1;
}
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
	int p = numbered(key, len, "page");
	if (p < 0) return 0;
	*most = VIEW_COUNT;
	return &c->page[p];
}

void config_parse(Config *c, const char *t, int len) {
	int p = 0;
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
			int page = numbered(t + a, b - a, "page"), title = numbered(t + a, b - a, "title"), view = view_of(t + v, e - v);
			if (is(t + a, b - a, "view")) { if (view >= 0) c->view = view; }
			else if (page >= 0) c->page[page] = view + 1; // 0 for anything else
			else if (title >= 0) {
				int n = 0;
				while (n < TITLE_SIZE - 1 && v + n < e) { c->title[title][n] = t[v + n]; n++; }
				while (n && v + n < e && (t[v + n] & 0xC0) == 0x80) n--; // not half a letter
				c->title[title][n] = 0;
			} else if (e - v == 1 && t[v] >= '0' && t[v] <= '9')
				for (int i = 1; i < FIELD_COUNT; i++)
					if (is(t + a, b - a, FIELDS[i].key) && t[v] - '0' <= FIELDS[i].most) *at(c, i) = t[v] - '0';
		}
		p = end + 1;
	}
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
	put_line(&o, "view", 0, VIEW_KEYS[c->view]);
	for (int i = 1; i < FIELD_COUNT; i++) {
		char v[2] = {(char)('0' + *at((Config *)c, i)), 0};
		put_line(&o, FIELDS[i].key, 0, v);
	}
	for (int i = 0; i < PAGE_VIEWS; i++) if (c->page[i]) put_line(&o, "page", i + 1, VIEW_KEYS[c->page[i] - 1]);
	for (int i = 0; i < PAGE_VIEWS; i++) if (c->title[i][0]) put_line(&o, "title", i + 1, c->title[i]);
	return o.n;
}
