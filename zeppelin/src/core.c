// Tai Zeppelin - config.txt, log of the plugins, what to skip. MIT licence.
#include "zep.h"
#include "strings.h"

Config cfg;
Log prev, view;
char text[TEXT_MAX], text2[TEXT_MAX];
int skip_mode, ux0_choice, lang, prev2_done, tui;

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

void settings_read(void) {
	char b[64];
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
		cfg.n++;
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

// Writes the on/off changes. The file is copied first; it is replaced only after the new one has been read back.
int config_save(void) {
	static char fresh[TEXT_MAX];
	char tmp[48];
	int out = 0, next = 0, n = io_read(cfg.file, text, TEXT_MAX);
	if (cfg.len < 0 || n != cfg.len) return -1;
	for (int i = 0; i < n;) {
		int turn = 0;
		while (next < cfg.n && cfg.line[next].at < i) next++;
		if (next < cfg.n && cfg.line[next].at == i && cfg.line[next].on != cfg.line[next].was) turn = cfg.line[next].on ? 1 : -1;
		if (turn < 0) { if (out + 1 >= TEXT_MAX) return -1; fresh[out++] = '#'; }
		if (turn > 0) while (i < n && (text[i] == ' ' || text[i] == '\t' || text[i] == '#')) i++;
		while (i < n) {
			if (out + 1 >= TEXT_MAX) return -1;
			fresh[out++] = text[i];
			if (text[i++] == '\n') break;
		}
	}
	if (io_write(DIR "config.bak", text, n, 0) < 0 || !same_file(DIR "config.bak", text, n)) return -1;
	put(tmp, put(tmp, 0, sizeof tmp, cfg.file), sizeof tmp, ".zep");
	if (io_write(tmp, fresh, out, 0) < 0 || !same_file(tmp, fresh, out)) { io_remove(tmp); return -1; }
	io_remove(cfg.file);
	if (io_rename(tmp, cfg.file) < 0) io_write(cfg.file, fresh, out, 0);
	if (!same_file(cfg.file, fresh, out)) {
		io_write(cfg.file, text, n, 0);
		return -1;
	}
	// what was turned off now must not load now either
	static char skipped[LINES][PATH_LEN];
	int k = 0;
	for (int i = 0; i < cfg.n; i++) if (cfg.line[i].skip || (cfg.line[i].was && !cfg.line[i].on)) copy(skipped[k++], cfg.line[i].path, PATH_LEN);
	config_read();
	for (int i = 0; i < k; i++) skip_path(skipped[i]);
	return 0;
}

// ---- log: "> id K path" before a load, "= id result start" after it, "DONE" when the console has started
void log_read(Log *l, const char *path) {
	int n = io_read(path, text2, TEXT_MAX - 1);
	l->n = l->done = l->bad = 0; l->open = -1; l->exists = n > 0; l->mount[0] = 0;
	if (n <= 0) return;
	if (n >= TEXT_MAX) n = TEXT_MAX - 1;
	text2[n] = 0;
	for (const char *p = text2; *p;) {
		if (starts(p, "DONE")) l->done = 1;
		else if (starts(p, "M ")) {
			int k = 0;
			for (p += 2; *p && *p != '\n' && k < (int)sizeof l->mount - 1;) l->mount[k++] = *p++;
			l->mount[k] = 0;
		} else if ((*p == '>' || *p == '-') && p[1] == ' ' && l->n < LINES) {
			Entry *e = &l->e[l->n];
			int k = 0;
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
	char a[48], b[48];
	static const char head[] = "ZEPPELIN 1\n";
	log_name(a, KEEP);
	io_remove(a);
	for (int i = KEEP - 1; i >= 0; i--) { log_name(a, i); log_name(b, i + 1); io_rename(a, b); }
	log_name(a, 0);
	io_remove(a);
	io_write(a, head, sizeof head - 1, 0);
}
static void log_line(const char *s, int n) { io_write(DIR "boot.txt", s, n, 1); }
void log_begin(int id, int kernel, const char *path) {
	static char b[PATH_LEN + 24];
	int skipped = id < 0, n = put(b, 0, sizeof b, skipped ? "- " : "> ");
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

// ---- what to load
static int storage_driver(const char *file) {
	static const char *const names[] = { "storagemgr.skprx", "yamt.skprx", "yamt_helper.skprx", "yamt_kernel.skprx", "gamesd.skprx", "usbmc.skprx",
		"psvgamesd.skprx", "gamecard-microsd.skprx", "vitastorage.skprx", "gcsd.skprx", "umassmount.skprx", "exfat.skprx" };
	for (unsigned i = 0; i < sizeof names / sizeof *names; i++) if (str_same(file, names[i])) return 1;
	return 0;
}
int must_skip(const char *path) {
	const char *file = file_of(path);
	for (int i = 0; i < cfg.n; i++) {
		if (!str_same(cfg.line[i].path, path)) continue;
		if (cfg.line[i].skip) return 1;
		if (skip_mode == SKIP_NONE || str_same(file, "henkaku.suprx") || str_same(file, "henkaku.skprx")) return 0;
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
