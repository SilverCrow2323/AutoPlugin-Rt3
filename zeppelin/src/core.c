// Tai Zeppelin - config.txt, log of the plugins, what to skip. MIT licence.
#include "zep.h"
#include "strings.h"

Config cfg;
Log prev, view;
char text[TEXT_MAX], text2[TEXT_MAX], *fresh;
Options opt = { B_SQUARE, B_R | B_SQUARE, 0, 20, 1 };
int skip_mode, ux0_choice, lang, prev2_done, tui, restart_for;

int str_len(const char *s) { int n = 0; while (s[n]) n++; return n; }
static char low(char c) { return c >= 'A' && c <= 'Z' ? c + 32 : c; }
int str_same(const char *a, const char *b) {
	while (*a && low(*a) == low(*b)) a++, b++;
	return low(*a) == low(*b);
}
const char *file_of(const char *path) {
	const char *f = path;
	for (; *path; path++) if (*path == '/' || *path == ':') f = path + 1;
	return f;
}
void copy(char *to, const char *from, int max) {
	int i = 0;
	for (; i < max - 1 && from[i]; i++) to[i] = from[i];
	to[i] = 0;
}
int put(char *buf, int at, int max, const char *s) {
	while (*s && at < max - 1) buf[at++] = *s++;
	buf[at] = 0;
	return at;
}
int put_hex(char *buf, int at, int max, unsigned v) {
	char t[9];
	for (int i = 0; i < 8; i++) t[i] = "0123456789ABCDEF"[v >> (28 - i * 4) & 15];
	t[8] = 0;
	return put(buf, at, max, t);
}
int put_int(char *buf, int at, int max, int v) {
	char t[12];
	int i = 11;
	unsigned u = v < 0 ? -(unsigned)v : (unsigned)v;
	t[i] = 0;
	do t[--i] = '0' + u % 10; while (u /= 10);
	if (v < 0) t[--i] = '-';
	return put(buf, at, max, t + i);
}
static unsigned get_hex(const char **p) {
	unsigned v = 0;
	for (;; (*p)++) {
		char c = low(**p);
		if (c >= '0' && c <= '9') v = v << 4 | (c - '0');
		else if (c >= 'a' && c <= 'f') v = v << 4 | (c - 'a' + 10);
		else return v;
	}
}
static int get_int(const char **p) {
	int v = 0;
	while (**p >= '0' && **p <= '9') v = v * 10 + *(*p)++ - '0';
	return v;
}
static int starts(const char *s, const char *what) {
	while (*what) if (*s++ != *what++) return 0;
	return 1;
}

// ---- settings.txt: graphic, text (buttons), ux0, wait, fix
static const struct { unsigned b; const char *id, *nice; } KEY[] = { { B_SQUARE, "square", "Square" }, { B_TRI, "triangle", "Triangle" }, { B_O, "circle", "Circle" }, { B_X, "cross", "Cross" },
	{ B_UP, "up", "Up" }, { B_DOWN, "down", "Down" }, { B_LEFT, "left", "Left" }, { B_RIGHT, "right", "Right" }, { B_SELECT, "select", "Select" }, { B_START, "start", "Start" }, { B_R, "r", "R" } };
static const unsigned CHOICES[] = { B_SQUARE, B_TRI, B_O, B_X, B_UP, B_DOWN, B_LEFT, B_RIGHT, B_SELECT, B_START, B_R, B_R | B_SQUARE, B_R | B_TRI, B_R | B_O, B_R | B_X, B_R | B_UP, B_R | B_DOWN, B_R | B_LEFT, B_R | B_RIGHT, 0 };
#define KEYS ((int)(sizeof KEY / sizeof *KEY))
#define CHOICE_COUNT ((int)(sizeof CHOICES / sizeof *CHOICES))
static const char *const UX0_ID[UX0_COUNT] = { "auto", "card", "internal", "sd2vita", "usb" };
void keys_name(unsigned keys, char *out, int max, int nice) {
	int n = 0;
	out[0] = 0;
	if (!keys) { put(out, 0, max, "off"); return; }
	if (keys & B_R && keys != B_R) n = put(out, n, max, nice ? "R + " : "r+"), keys &= ~B_R;
	for (int i = 0; i < KEYS; i++) if (KEY[i].b == keys) put(out, n, max, nice ? KEY[i].nice : KEY[i].id);
}
static unsigned keys_read(const char *s, unsigned old) {
	char b[24];
	for (int i = 0; i < CHOICE_COUNT; i++) { keys_name(CHOICES[i], b, sizeof b, 0); if (str_same(b, s)) return CHOICES[i]; }
	return old;
}
unsigned keys_next(unsigned now, unsigned other, int way) {
	int at = 0;
	for (int i = 0; i < CHOICE_COUNT; i++) if (CHOICES[i] == now) at = i;
	do at = (at + way + CHOICE_COUNT) % CHOICE_COUNT; while (CHOICES[at] == other);      // so both can never be off
	return CHOICES[at];
}
int keys_which(unsigned held) {        // all the buttons of a menu; the one that asks for more of them wins
	int g = opt.graphic && (held & opt.graphic) == opt.graphic, t = opt.text && (held & opt.text) == opt.text;
	if (g && t) return (opt.text & opt.graphic) == opt.graphic ? 2 : 1;
	return g ? 1 : t ? 2 : 0;
}
static void options_read(void) {
	char b[256], key[12], value[24];
	int n = io_read(DIR "settings.txt", b, sizeof b - 1);
	for (int i = 0; i < n;) {
		int k = 0, v = 0;
		for (; i < n && b[i] != '=' && b[i] != '\n'; i++) if (b[i] > ' ' && k < 11) key[k++] = b[i];
		key[k] = 0;
		if (i < n && b[i] == '=') for (i++; i < n && b[i] != '\n'; i++) if (b[i] > ' ' && v < 23) value[v++] = b[i];
		value[v] = 0;
		i++;
		if (str_same(key, "graphic")) opt.graphic = keys_read(value, opt.graphic);
		else if (str_same(key, "text")) opt.text = keys_read(value, opt.text);
		else if (str_same(key, "ux0")) { for (int u = 0; u < UX0_COUNT; u++) if (str_same(value, UX0_ID[u])) opt.ux0 = u; }
		else if (str_same(key, "fix")) opt.fix = !str_same(value, "off");
		else if (str_same(key, "wait") && v) { const char *p = value; int s = get_int(&p); if (!*p && s <= 120) opt.wait = s; }
	}
	if (opt.graphic == opt.text) { opt.graphic = B_SQUARE; opt.text = B_R | B_SQUARE; }
	ux0_choice = opt.ux0;
}
int settings_write(void) {
	char b[160], k[24];
	int n = put(b, 0, sizeof b, "graphic=");
	keys_name(opt.graphic, k, sizeof k, 0); n = put(b, n, sizeof b, k); n = put(b, n, sizeof b, "\ntext=");
	keys_name(opt.text, k, sizeof k, 0); n = put(b, n, sizeof b, k); n = put(b, n, sizeof b, "\nux0=");
	n = put(b, n, sizeof b, UX0_ID[opt.ux0]); n = put(b, n, sizeof b, "\nwait="); n = put_int(b, n, sizeof b, opt.wait); n = put(b, n, sizeof b, opt.fix ? "\nfix=on\n" : "\nfix=off\n");
	return io_write(DIR "settings.txt", b, n, 0);
}

void settings_read(void) {
	char b[64];
	options_read();
	int n = io_read(DIR "lang.txt", b, sizeof b - 1);
	lang = 0;
	if (n < 2) return;
	b[2] = 0;
	for (int i = 0; i < LANGS; i++) if (str_same(b, LANG_ID[i])) lang = i;
}

// Fills cfg from the text of a config.txt. Lines turned off with # are kept too.
static void parse(int len) {
	char section[16] = "";
	int kernel = 0, seen = 0;
	cfg.n = 0; cfg.len = len; cfg.first = 0;
	for (int i = 0; i < len;) {
		int start = i, end;
		while (i < len && text[i] != '\n') i++;
		end = i++;
		while (end > start && (text[end - 1] == '\r' || text[end - 1] == ' ' || text[end - 1] == '\t')) end--;
		int a = start, off = 0;
		while (a < end && (text[a] == ' ' || text[a] == '\t' || text[a] == '#')) off |= text[a++] == '#';
		if (a >= end) continue;
		if (text[a] == '*' && !off) {
			int k = 0;
			for (a++; a < end && k < 15; a++) if (text[a] != ' ' && text[a] != '\t') section[k++] = text[a];
			section[k] = 0;
			kernel = str_same(section, "KERNEL");
			continue;
		}
		// name:path, ending in .skprx or .suprx, without spaces
		int colon = 0, space = 0;
		for (int k = a; k < end; k++) { colon |= text[k] == ':'; space |= text[k] == ' ' || text[k] == '\t'; }
		if (!colon || space || end - a < 9 || end - a >= PATH_LEN || !section[0] || cfg.n == LINES) continue;
		if (!starts(text + end - 5, "skprx") && !starts(text + end - 5, "suprx")) continue;
		Line *l = &cfg.line[cfg.n];
		copy(l->path, text + a, end - a + 1);
		copy(l->section, section, sizeof l->section);
		l->at = start; l->on = l->was = !off; l->skip = 0; l->kernel = kernel;
		if (kernel && !off && str_same(file_of(l->path), SELF)) { seen = 1; cfg.first = 1; continue; }
		if (kernel && !off && !seen) cfg.first = 0;
		l->after = kernel && !off && seen;
		cfg.slot[cfg.n++] = start;
	}
	for (int i = 0; i < cfg.n; i++) if (cfg.line[i].kernel && cfg.line[i].on && !cfg.line[i].after) cfg.first = 0;
}

// taiHEN reads ux0 first, then ur0
int config_read(void) {
	static const char *const files[] = { "ux0:tai/config.txt", "ur0:tai/config.txt" };
	for (int i = 0; i < 2; i++) {
		int n = io_read(files[i], text, TEXT_MAX);
		if (n < 0) continue;
		copy(cfg.file, files[i], sizeof cfg.file);
		if (n >= TEXT_MAX) { cfg.n = 0; cfg.len = -1; return -1; }
		parse(n);
		return 0;
	}
	cfg.n = 0; cfg.len = -1; cfg.file[0] = 0;
	return -1;
}

static int same_file(const char *path, const char *want, int len) {
	int n = io_read(path, text2, TEXT_MAX);
	if (n != len) return 0;
	for (int i = 0; i < n; i++) if (text2[i] != want[i]) return 0;
	return 1;
}

// The file is copied first; it is replaced only after the new one has been read back.
int safe_write(const char *path, const char *bak, const char *data, int n) {
	char tmp[280];
	int64_t old = io_size(path);
	put(tmp, put(tmp, 0, sizeof tmp, path), sizeof tmp, ".zep");
	if (old >= 0 && bak && io_copy(path, bak) < 0) return -1;
	if (io_write(tmp, data, n, 0) < 0 || !same_file(tmp, data, n)) { io_remove(tmp); return -1; }
	io_remove(path);
	if (io_rename(tmp, path) < 0) { io_write(path, data, n, 0); io_remove(tmp); }
	if (same_file(path, data, n)) return 0;
	if (old >= 0 && bak) io_copy(bak, path);
	return -1;
}
int config_store(int n) {
	if (!fresh || n <= 0 || n >= TEXT_MAX || !cfg.file[0]) return -1;
	return safe_write(cfg.file, DIR "config.bak", fresh, n);
}
int config_changed(void) {
	for (int i = 0; i < cfg.n; i++) if (cfg.line[i].on != cfg.line[i].was || cfg.line[i].at != cfg.slot[i]) return 1;
	return 0;
}
int line_move(int at, int way) {
	int to = at + way;
	if (to < 0 || to >= cfg.n || !str_same(cfg.line[at].section, cfg.line[to].section)) return at;
	Line *a = &cfg.line[at], *b = &cfg.line[to];               // a byte at a time: a Line is too big for the stack here
	for (unsigned i = 0; i < sizeof *a; i++) { char c = ((char *)a)[i]; ((char *)a)[i] = ((char *)b)[i]; ((char *)b)[i] = c; }
	return to;
}
// Writes what was turned on or off and the new order. Notes and empty lines stay where they are: only the plugins change place
int config_save(void) {
	int out = 0, k = 0, n = io_read(cfg.file, text, TEXT_MAX), later = 0;
	if (!fresh || cfg.len < 0 || n != cfg.len) return -1;
	for (int i = 0; i < n;) {
		int from = i, end = i, own;
		while (i < n && text[i] != '\n') i++;
		own = i;                                               // the end of this line stays its own
		if (own > from && text[own - 1] == '\r') own--;
		end = own;
		while (k < cfg.n && cfg.slot[k] < from) k++;
		if (k < cfg.n && cfg.slot[k] == from) {
			const Line *l = &cfg.line[k];
			int a = l->at, turn = l->on == l->was || (l->was && is_core(l->path)) ? 0 : l->on ? 1 : -1;
			if (l->at != cfg.slot[k] || turn > 0) later = 1;
			if (turn < 0) { if (out + 1 >= TEXT_MAX) return -1; fresh[out++] = '#'; }
			if (turn > 0) while (a < n && (text[a] == ' ' || text[a] == '\t' || text[a] == '#')) a++;
			for (from = end = a; end < n && text[end] != '\n' && text[end] != '\r';) end++;
		}
		for (; from < end; from++) { if (out + 3 >= TEXT_MAX) return -1; fresh[out++] = text[from]; }
		if (own < n && text[own] == '\r') fresh[out++] = '\r';
		if (i < n) { fresh[out++] = '\n'; i++; }
	}
	if (config_store(out) < 0) return -1;
	restart_for |= later;
	// what was turned off now must not load now either
	config_again();
	return 0;
}
int config_put_back(const char *path) {
	int n = fresh ? io_read(path, fresh, TEXT_MAX) : -1, star = 0;
	for (int i = 0; i < n; i++) star |= fresh[i] == '*';
	if (n <= 0 || n >= TEXT_MAX || !star) return -1;
	if (config_store(n) < 0) return -1;
	restart_for = 1;
	config_again();
	return 0;
}
// text still holds what taiHEN read, if nothing was written that waits for a restart
void config_good(void) {
	if (cfg.len <= 0 || restart_for || skip_mode != SKIP_NONE) return;
	for (int i = 0; i < cfg.n; i++) if (cfg.line[i].on && cfg.line[i].skip) return;
	if (!same_file(DIR "config.good", text, cfg.len)) io_write(DIR "config.good", text, cfg.len, 0);
}
void config_again(void) {
	static char skipped[LINES][PATH_LEN];
	int k = 0;
	for (int i = 0; i < cfg.n; i++) if (cfg.line[i].skip || (cfg.line[i].was && !cfg.line[i].on)) copy(skipped[k++], cfg.line[i].path, PATH_LEN);
	config_read();
	for (int i = 0; i < k; i++) skip_path(skipped[i]);
}

// ---- log: "> id K path" before a load, "= id result start" after it, "DONE" when the console has started
void log_read(Log *l, const char *path) {
	char hour[9] = "";
	int n = io_read(path, text2, TEXT_MAX - 1);
	l->day[0] = 0;
	l->n = l->done = l->bad = l->still = 0; l->open = -1; l->exists = n > 0; l->mount[0] = 0;
	if (n <= 0) return;
	if (n >= TEXT_MAX) n = TEXT_MAX - 1;
	text2[n] = 0;
	for (const char *p = text2; *p;) {
		if (starts(p, "DONE")) l->done = 1;
		else if (starts(p, "STILL")) l->still = 1;
		else if (starts(p, "D ") || starts(p, "T ")) {
			char *to = *p == 'D' ? l->day : hour;
			int most = *p == 'D' ? (int)sizeof l->day : (int)sizeof hour, k = 0;
			for (p += 2; *p && *p != '\n' && k < most - 1;) to[k++] = *p++;
			to[k] = 0;
		}
		else if (starts(p, "M ")) {
			int k = 0;
			for (p += 2; *p && *p != '\n' && k < (int)sizeof l->mount - 1;) l->mount[k++] = *p++;
			l->mount[k] = 0;
		} else if ((*p == '>' || *p == '-') && p[1] == ' ' && l->n < LINES) {
			Entry *e = &l->e[l->n];
			int k = 0;
			copy(e->hour, hour, sizeof e->hour);
			e->skipped = e->ended = *p == '-'; e->ret = e->start = 0;
			p += 2;
			e->id = get_int(&p);
			if (*p == ' ') p++;
			e->kernel = *p == 'K';
			if (*p && *p != '\n') p++;
			if (*p == ' ') p++;
			while (*p && *p != '\n' && *p != '\r' && k < PATH_LEN - 1) e->path[k++] = *p++;
			e->path[k] = 0;
			if (k) l->n++;
		} else if (*p == '=' && p[1] == ' ') {
			p += 2;
			int id = get_int(&p);
			for (int i = l->n - 1; i >= 0; i--) if (l->e[i].id == id && !l->e[i].skipped) {
				if (*p == ' ') p++;
				l->e[i].ret = (int)get_hex(&p);
				if (*p == ' ') p++;
				l->e[i].start = (int)get_hex(&p);
				l->e[i].ended = 1;
				break;
			}
		}
		while (*p && *p != '\n') p++;
		if (*p) p++;
	}
	// this one restarts the console on purpose, once, while it loads
	if (l->n && !l->e[l->n - 1].ended && str_same(file_of(l->e[l->n - 1].path), "coldboot_reset.skprx")) { l->done = 1; l->e[l->n - 1].ended = 1; }
	for (int i = 0; i < l->n; i++) {
		l->bad += entry_bad(&l->e[i]);
		if (!l->e[i].ended && !l->done) l->open = i;
	}
}

int entry_bad(const Entry *e) { return e->ended && !e->skipped && (e->ret < 0 || e->start < 0 || e->start == 2); }

int is_trouble(const Line *l) {
	if (!l->was) return 0;
	for (int i = 0; i < prev.n; i++) if ((i == prev.open || entry_bad(&prev.e[i])) && str_same(prev.e[i].path, l->path)) return 1;
	return 0;
}
int troubles(void) {
	int n = 0;
	for (int i = 0; i < cfg.n; i++) n += is_trouble(&cfg.line[i]);
	return n;
}
int stuck_times(const char *path) {
	char name[48];
	int n = 0;
	for (int i = 1; i <= KEEP; i++) {
		log_name(name, i);
		log_read(&view, name);
		n += view.open >= 0 && str_same(view.e[view.open].path, path);
	}
	return n;
}
unsigned bad_mark(void) {
	unsigned h = 0;
	for (int i = 0; i < prev.n; i++) if (entry_bad(&prev.e[i])) for (const char *p = prev.e[i].path; *p; p++) h = h * 31 + (uint8_t)low(*p) + 1;
	return h;
}
int troubles_off(void) {
	for (int i = 0; i < cfg.n; i++) cfg.line[i].on = is_trouble(&cfg.line[i]) ? 0 : cfg.line[i].was;
	if (config_save() == 0) return 0;
	for (int i = 0; i < cfg.n; i++) cfg.line[i].on = cfg.line[i].was;
	return -1;
}

// index of the text that explains the result
int entry_reason(const Entry *e) {
	unsigned r = (unsigned)e->ret;
	if (e->skipped) return S_R_SKIPPED;
	if (!e->ended) return S_R_STUCK;
	if (!entry_bad(e)) return S_R_OK;
	if (e->ret >= 0) return S_R_REFUSED;
	if (r == 0x80010002 || r == 0x8002D01C) return S_R_MISSING;
	if (r == 0x8002D003 || r == 0x8002D081 || r == 0x8002D00B || r == 0x8002D00C) return S_R_NEEDS;
	if (r >= 0x8002D005 && r <= 0x8002D008) return S_R_MEMORY;
	if (r == 0x8002D000) return S_R_REFUSED;
	if (r == 0x8002D014) return S_R_TWICE;
	return S_R_ERROR;
}

void log_name(char *out, int back) {
	int n = put(out, 0, 48, DIR "boot");
	if (back) n = put(out, n, 48, "."), n = put_int(out, n, 48, back);
	put(out, n, 48, ".txt");
}
void log_rotate(void) {
	char a[48], b[48], head[48];
	int size = put(head, 0, sizeof head, "ZEPPELIN 1\n");
	plat_clock(b);
	if (b[0]) size = put(head, put(head, put(head, size, sizeof head, "D "), sizeof head, b), sizeof head, "\n");
	log_name(a, KEEP);
	io_remove(a);
	for (int i = KEEP - 1; i >= 0; i--) { log_name(a, i); log_name(b, i + 1); io_rename(a, b); }
	log_name(a, 0);
	io_remove(a);
	io_write(a, head, size, 0);
}
static void log_line(const char *s, int n) { io_write(DIR "boot.txt", s, n, 1); }
void log_begin(int id, int kernel, const char *path) {
	static char b[PATH_LEN + 40];
	char now[20];
	int skipped = id < 0, n = 0;
	plat_clock(now);
	if (now[0]) n = put(b, put(b, put(b, 0, sizeof b, "T "), sizeof b, now + 11), sizeof b, "\n");
	n = put(b, n, sizeof b, skipped ? "- " : "> ");
	n = put_int(b, n, sizeof b, skipped ? 0 : id);
	n = put(b, n, sizeof b, kernel ? " K " : " U ");
	n = put(b, n, sizeof b - 1, path);
	log_line(b, put(b, n, sizeof b, "\n"));
}
void log_end(int id, int ret, int start) {
	static char b[48];
	int n = put_int(b, put(b, 0, sizeof b, "= "), sizeof b, id);
	n = put_hex(b, put(b, n, sizeof b, " "), sizeof b, (unsigned)ret);
	n = put_hex(b, put(b, n, sizeof b, " "), sizeof b, (unsigned)start);
	log_line(b, put(b, n, sizeof b, "\n"));
}
void log_note(const char *kind, const char *value) {
	static char b[64];
	int n = put(b, 0, sizeof b, kind);
	n = put(b, n, sizeof b - 1, value);
	log_line(b, put(b, n, sizeof b, "\n"));
}

// ---- plugins that fight each other, and the two that hold up all the others
int is_core(const char *path) {
	const char *f = file_of(path);
	return str_same(f, "henkaku.suprx") || str_same(f, "henkaku.skprx") || str_same(f, "taihen.skprx");
}
int clashes(uint8_t (*out)[3], int max) {
	int n = 0;
	Pair p;
	for (int a = 0; a < cfg.n; a++) for (int b = a + 1; b < cfg.n && n < max; b++) {         // written twice in one section
		const Line *x = &cfg.line[a], *y = &cfg.line[b];
		if (x->on && y->on && str_same(file_of(x->path), file_of(y->path)) && str_same(x->section, y->section)) { out[n][0] = (uint8_t)a; out[n][1] = (uint8_t)b; out[n++][2] = 1; }
	}
	for (int sure = 1; sure >= 0; sure--) for (int i = 0; n < max && pair_get(i, &p); i++) {
		int a = -1, b = -1;
		if (!p.a || p.sure != sure) continue;
		for (int k = 0; k < cfg.n; k++) if (cfg.line[k].on) {
			const char *f = file_of(cfg.line[k].path);
			if (a < 0 && str_same(f, p.a)) a = k; else if (b < 0 && str_same(f, p.b)) b = k;
		}
		if (a >= 0 && b >= 0) { out[n][0] = (uint8_t)(a < b ? a : b); out[n][1] = (uint8_t)(a < b ? b : a); out[n++][2] = (uint8_t)sure; }
	}
	return n;
}

// ---- the SD card. The Vita wants exFAT from the first sector, and asks to format what it cannot mount
int sd_judge(const uint8_t *s) {
	static const char exfat[] = "EXFAT   ";
	int same = 1;
	for (int i = 0; i < 8; i++) same &= s[3 + i] == (uint8_t)exfat[i];
	if (same) return s[106] & 2 ? SD_DIRTY : SD_GOOD;                                    // VolumeFlags: VolumeDirty
	if (s[510] == 0x55 && s[511] == 0xAA && (s[3] != 'M' && s[3] != 'm') && (s[446] == 0 || s[446] == 0x80) && s[450]) return SD_PART;
	return SD_OTHER;
}

// ---- the report that people read: numbered, with the hour, and under the plugins that failed the reason in italics
void report_write(const Log *l, const char *path) {
	static char row[PATH_LEN + 96];
	uint8_t pair[16][3];
	int n = put(row, 0, sizeof row, "TAI ZEPPELIN FRONTBERICHT\n");
	n = put(row, put(row, n, sizeof row, l->day), sizeof row, "\n\n");
	if (io_write(path, row, n, 0) < 0) return;
	for (int i = 0; i < l->n; i++) {
		const Entry *e = &l->e[i];
		n = i < 9 ? put(row, 0, sizeof row, "  ") : i < 99 ? put(row, 0, sizeof row, " ") : 0;
		n = put(row, put_int(row, n, sizeof row, i + 1), sizeof row, ". ");
		if (e->hour[0]) n = put(row, put(row, n, sizeof row, e->hour), sizeof row, "  ");
		n = put(row, put(row, n, sizeof row, e->path), sizeof row, "\n");
		if (entry_bad(e) || !e->ended || e->skipped) {
			char why[80];
			entry_text(why, sizeof why, e);
			n = put(row, put(row, put(row, n, sizeof row, "      *"), sizeof row, why), sizeof row, "*\n");
		}
		io_write(path, row, n, 1);
	}
	if (l->still || (!l->done && l->open < 0 && l != &view)) {      // no plugin failed, and yet
		n = put(row, put(row, put(row, 0, sizeof row, "\n      *"), sizeof row, text_of(S_TITLE_CUT)), sizeof row, "*\n");
		io_write(path, row, n, 1);
	}
	int k = clashes(pair, 16);
	if (k) { n = put(row, 0, sizeof row, "\nKONFLIKTE\n"); io_write(path, row, n, 1); }
	for (int i = 0; i < k; i++) {
		n = put(row, put(row, 0, sizeof row, "  - "), sizeof row, file_of(cfg.line[pair[i][0]].path));
		n = put(row, put(row, put(row, n, sizeof row, "  x  "), sizeof row, file_of(cfg.line[pair[i][1]].path)), sizeof row, "\n");
		io_write(path, row, n, 1);
	}
}

// ---- what to load
int storage_driver(const char *file) {
	static const char *const names[] = { "storagemgr.skprx", "yamt.skprx", "yamt_helper.skprx", "yamt_kernel.skprx", "gamesd.skprx", "usbmc.skprx",
		"psvgamesd.skprx", "gamecard-microsd.skprx", "vitastorage.skprx", "gcsd.skprx", "umassmount.skprx", "exfat.skprx" };
	for (unsigned i = 0; i < sizeof names / sizeof *names; i++) if (str_same(file, names[i])) return 1;
	return 0;
}
int must_skip(const char *path) {
	const char *file = file_of(path);
	for (int i = 0; i < cfg.n; i++) {
		if (!str_same(cfg.line[i].path, path)) continue;
		if (cfg.line[i].skip && !is_core(path)) return 1;
		if (skip_mode == SKIP_NONE || is_core(path)) return 0;
		return !(skip_mode == SKIP_KEEP && storage_driver(file));
	}
	return 0;
}
void skip_path(const char *path) {
	for (int i = 0; i < cfg.n; i++) if (str_same(cfg.line[i].path, path)) cfg.line[i].skip = 1;
}
int kernel_after(void) {
	int n = 0;
	for (int i = 0; i < cfg.n; i++) n += cfg.line[i].after;
	return n;
}
int is_kernel_line(const char *path) {
	for (int i = 0; i < cfg.n; i++) if (cfg.line[i].after && str_same(cfg.line[i].path, path)) return 1;
	return 0;
}
