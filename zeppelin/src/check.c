// Tai Zeppelin - what AutoPlugin Rt knows, what is wrong and why, and how it is put right. MIT licence.
#include "zep.h"
#include "strings.h"
#define ZEP_CLASH
#define ZEP_ORDER
#include "clash.h"

// ---- know.txt: AutoPlugin writes there all that its catalogue knows, in the language of the menu. A row is a letter and its
// fields, with a tab between them. Without the file the pairs and the order are those of clash.h, and the plugins have no name
#define KNOW DIR "know.txt"
#define KNOW_MAX 0x30000
#define KNOW_ROWS 1600
static char *know;
static const char **row;
static int rows;
const char *field(const char *s, int k) {
	while (k--) { while (*s) s++; s++; }
	return s;
}
void know_close(void) { if (know) plat_memory(2, 0); know = NULL; rows = 0; }
void know_open(void) {
	if (know) return;
	int64_t size = io_size(KNOW);
	if (size < 16 || size >= KNOW_MAX - 64) return;
	know = plat_memory(2, KNOW_MAX + KNOW_ROWS * (int)sizeof *row);
	if (!know) return;
	row = (const char **)(void *)(know + KNOW_MAX);
	int n = io_read(KNOW, know, KNOW_MAX - 64);
	if (n != size || know[0] != 'K') { know_close(); return; }
	for (int i = 0; i < 64; i++) know[n + i] = 0;              // so a row with fewer fields ends in empty ones
	int tabs = 0, from = 0;
	for (int i = 0; i <= n; i++) {
		if (know[i] == '\t') { know[i] = 0; tabs++; }
		else if (know[i] == '\r') know[i] = ' ';
		else if (know[i] == '\n' || !know[i]) {
			know[i] = 0;
			if (rows < KNOW_ROWS && ((know[from] == 'P' && tabs >= 7) || (know[from] == 'C' && tabs >= 4) || (know[from] == 'O' && tabs >= 5))) row[rows++] = know + from;
			from = i + 1; tabs = 0;
		}
	}
}
// P file title firmware pstv needs section text
const char *known(const char *file, int what) {
	for (int i = 0; i < rows; i++) if (row[i][0] == 'P' && str_same(field(row[i], 1), file)) return field(row[i], what);
	return "";
}
static int known_pairs(void) { for (int i = 0; i < rows; i++) if (row[i][0] == 'C') return 1; return 0; }
int pair_get(int i, Pair *p) {
	if (known_pairs()) {
		p->a = NULL;
		if (i >= rows) return 0;
		if (row[i][0] == 'C') { p->a = field(row[i], 1); p->b = field(row[i], 2); p->sure = field(row[i], 3)[0] == '1'; p->why = field(row[i], 4); }
		return 1;
	}
	if (i >= (int)(sizeof CLASH / sizeof *CLASH)) return 0;
	p->a = CLASH[i].a; p->b = CLASH[i].b; p->sure = CLASH[i].sure; p->why = "";
	return 1;
}
typedef struct { char how; const char *section, *a, *b, *c; } Rule;
static int rule_get(int i, Rule *r) {
	if (known_pairs()) {
		if (i >= rows) return 0;
		r->how = 0;
		if (row[i][0] == 'O') { r->how = field(row[i], 1)[0]; r->section = field(row[i], 2); r->a = field(row[i], 3); r->b = field(row[i], 4); r->c = field(row[i], 5); }
		return 1;
	}
	if (i >= (int)(sizeof ORDER / sizeof *ORDER)) return 0;
	r->how = ORDER[i].how; r->section = ORDER[i].section; r->a = ORDER[i].a; r->b = ORDER[i].b; r->c = ORDER[i].c;
	return 1;
}

// ---- lines of a text in memory
int doc_at(const char *b, int n, int line, int *end) {
	int i = 0, e;
	while (line-- > 0) { while (i < n && b[i] != '\n') i++; if (i < n) i++; }
	for (e = i; e < n && b[e] != '\n';) e++;
	if (e > i && b[e - 1] == '\r') e--;
	if (end) *end = e;
	return i;
}
int doc_lines(const char *b, int n) {
	int k = 0;
	for (int i = 0; i < n; i++) k += b[i] == '\n';
	return k + (n && b[n - 1] != '\n');
}
static int splice(char *b, int *n, int max, int at, int away, const char *s, int len) {
	int by = len - away;
	if (*n + by > max) return -1;
	if (by > 0) for (int i = *n - 1; i >= at + away; i--) b[i + by] = b[i];
	else if (by < 0) for (int i = at + away; i < *n; i++) b[i + by] = b[i];
	for (int i = 0; i < len; i++) b[at + i] = s[i];
	*n += by;
	return 0;
}
int doc_set(char *b, int *n, int max, int line, const char *s) {
	int e, a = doc_at(b, *n, line, &e);
	return splice(b, n, max, a, e - a, s, str_len(s));
}
int doc_insert(char *b, int *n, int max, int line, const char *s) {       // it becomes this line
	int a = doc_at(b, *n, line, NULL);
	if (a == *n && a && b[a - 1] != '\n') { if (splice(b, n, max, a, 0, "\n", 1) < 0) return -1; a++; }
	if (splice(b, n, max, a, 0, "\n", 1) < 0) return -1;
	return splice(b, n, max, a, 0, s, str_len(s));
}
void doc_delete(char *b, int *n, int line) {
	int a = doc_at(b, *n, line, NULL), z = a;
	while (z < *n && b[z] != '\n') z++;
	splice(b, n, *n, a, (z < *n ? z + 1 : z) - a, "", 0);
}
static void turn(char *b, int a, int z) { for (z--; a < z; a++, z--) { char c = b[a]; b[a] = b[z]; b[z] = c; } }
void doc_swap(char *b, int n, int line) {
	int e, f, a = doc_at(b, n, line, &e), c = doc_at(b, n, line + 1, &f);
	turn(b, a, e); turn(b, e, c); turn(b, c, f); turn(b, a, f);
}
void doc_get(const char *b, int n, int line, char *out, int max) {
	int e, a = doc_at(b, n, line, &e), k = 0;
	for (; a < e && k < max - 1; a++) out[k++] = b[a];
	out[k] = 0;
}
int doc_toggle(char *b, int *n, int max, int line) {
	int e, a = doc_at(b, *n, line, &e), i = a, hash = 0;
	for (; i < e && (b[i] == '#' || b[i] == ' ' || b[i] == '\t'); i++) hash |= b[i] == '#';
	if (i == e) return 0;
	return hash ? splice(b, n, max, a, i - a, "", 0) : splice(b, n, max, a, 0, "#", 1);
}

// ---- the lines of a config.txt, one by one
enum { K_NOTHING, K_SECTION, K_PLUGIN, K_OTHER };
#define ROWS_MAX 900
static struct Text { int a, e; uint8_t kind, mute; short head; } *R;      // head: the line of its section, -1 before the first
static int lines;
static char low(char c) { return c >= 'A' && c <= 'Z' ? c + 32 : c; }
static int same_n(const char *a, int n, const char *b) { while (n && *b && low(*a) == low(*b)) a++, b++, n--; return !n && !*b; }
static int ends(const char *b, int a, int e, const char *what) { int n = str_len(what); return e - a > n && same_n(b + e - n, n, what); }
static int utf8(const char *s, int n) {
	for (int i = 0; i < n;) {
		uint8_t c = (uint8_t)s[i++];
		int k = c < 128 ? 0 : c >= 192 && c < 224 ? 1 : c >= 224 && c < 240 ? 2 : c >= 240 && c < 248 ? 3 : -1;
		if (k < 0 || i + k > n) return 0;
		while (k--) if (((uint8_t)s[i++] & 0xC0) != 0x80) return 0;
	}
	return 1;
}
static void scan(const char *b, int n) {
	int head = -1;
	lines = 0;
	for (int i = 0; i < n && lines < ROWS_MAX; lines++) {
		int a = i, e;
		while (i < n && b[i] != '\n') i++;
		e = i++;
		R[lines].mute = e - a >= 256;                          // a note too: taiHEN stops there
		while (a < e && (b[a] == ' ' || b[a] == '\t' || b[a] == '\r')) a++;
		while (e > a && (b[e - 1] == ' ' || b[e - 1] == '\t' || b[e - 1] == '\r')) e--;
		int kind = a == e || b[a] == '#' ? K_NOTHING : b[a] == '*' ? K_SECTION : K_OTHER;
		if (kind != K_NOTHING && !utf8(b + a, e - a)) R[lines].mute = 1;
		if (kind == K_SECTION) {
			for (a++; a < e && (b[a] == ' ' || b[a] == '\t');) a++;
			if (a == e || (b[a] == '!' && a + 1 == e)) R[lines].mute = 1;
			head = lines;
		} else if (kind == K_OTHER) {
			int colon = 0, z = a;
			for (; z < e && b[z] != '#'; z++) colon |= b[z] == ':';
			while (z > a && (b[z - 1] == ' ' || b[z - 1] == '\t')) z--;
			for (int k = a; k < z; k++) if (b[k] == ' ' || b[k] == '\t') colon = 0;
			if (colon && z - a < PATH_LEN && (ends(b, a, z, ".skprx") || ends(b, a, z, ".suprx"))) kind = K_PLUGIN;
		}
		R[lines].a = a; R[lines].e = e; R[lines].kind = (uint8_t)kind; R[lines].head = (short)head;
	}
}
static int name_end(const char *b, int i) { int z = R[i].a; while (z < R[i].e && b[z] != '#') z++; while (z > R[i].a && (b[z - 1] == ' ' || b[z - 1] == '\t')) z--; return z; }
static void name_get(const char *b, int i, char *out, int max) {
	int z = name_end(b, i), k = 0;
	for (int a = R[i].a; a < z && k < max - 1; a++) out[k++] = b[a];
	out[k] = 0;
}
static int in_section(const char *b, int i, const char *s) { int h = R[i].head; return h >= 0 && same_n(b + R[h].a, R[h].e - R[h].a, s); }
// The first line of a section that loads this file, or -1; NULL: any plugin, last: the last one
static int find(const char *b, const char *section, const char *file, int last) {
	char name[PATH_LEN];
	int at = -1;
	for (int i = 0; i < lines; i++) if (R[i].kind == K_PLUGIN && !R[i].mute && in_section(b, i, section)) {
		if (file) { name_get(b, i, name, sizeof name); if (!str_same(file_of(name), file)) continue; }
		at = i;
		if (!last) break;
	}
	return at;
}
static int same_section(const char *b, int i, int j) {
	if (R[i].head < 0 || R[j].head < 0) return 0;
	const int h = R[i].head, k = R[j].head, n = R[h].e - R[h].a;
	if (n != R[k].e - R[k].a) return 0;
	for (int c = 0; c < n; c++) if (low(b[R[h].a + c]) != low(b[R[k].a + c])) return 0;
	return 1;
}

// ---- what is wrong
Issue *issue;
int issues;
void work_close(void) { plat_memory(3, 0); fresh = NULL; issue = NULL; R = NULL; issues = 0; }
int work_open(void) {
	char *p = plat_memory(3, TEXT_MAX + ROWS_MAX * (int)sizeof *R + ISSUES * (int)sizeof *issue);
	if (!p) return 0;
	fresh = p;
	R = (struct Text *)(void *)(p + TEXT_MAX);
	issue = (Issue *)(void *)(R + ROWS_MAX);
	return 1;
}
static Issue *add(const char *b, int kind, int safe, int line, const char *more) {
	static Issue none;
	Issue *x = issues < ISSUES ? &issue[issues++] : &none;
	x->kind = (uint8_t)kind; x->safe = (uint8_t)safe; x->line = (short)line; x->to = -1; x->why = 0;
	copy(x->more, more ? more : "", sizeof x->more);
	x->file[0] = x->section[0] = 0;
	if (line >= 0 && line < lines) {
		int k = 0, h = R[line].head;
		for (int a = R[line].a - (R[line].kind == K_SECTION); a < R[line].e && k < (int)sizeof x->file - 1; a++) x->file[k++] = (uint8_t)b[a] < 32 ? ' ' : b[a];
		x->file[k] = 0;
		if (h >= 0) { for (k = 0; k < (int)sizeof x->section - 1 && R[h].a + k < R[h].e; k++) x->section[k] = b[R[h].a + k]; x->section[k] = 0; }
	}
	return x;
}
// ur0: is always there; the other memories may still wait for their driver, and then only the last start can tell
static struct { unsigned h; int there; } seen[128];
static int seen_n;
static int gone(const char *path) {
	unsigned h = 5381;
	if (low(path[0]) != 'u' || low(path[1]) != 'r' || path[2] != '0') return 0;
	for (const char *p = path; *p; p++) h = h * 33 ^ (uint8_t)low(*p);
	for (int i = 0; i < seen_n; i++) if (seen[i].h == h) return !seen[i].there;
	int there = io_exists(path);
	if (seen_n < 128) { seen[seen_n].h = h; seen[seen_n++].there = there; }
	return !there;
}
static const Entry *entry_of(const char *path) {
	for (int i = 0; i < prev.n; i++) if ((i == prev.open || entry_bad(&prev.e[i])) && str_same(prev.e[i].path, path)) return &prev.e[i];
	return NULL;
}
// config.good is the config.txt of the last start that went well: 1 the plugin was not in it, 0 it was, -1 there is no such file
static int good_n;
static int is_new(const char *path) {
	int len = str_len(path);
	if (good_n <= 0) return -1;
	for (int i = 0; i < good_n;) {
		int a = i, e;
		while (i < good_n && text2[i] != '\n') i++;
		e = i++;
		while (a < e && (text2[a] == ' ' || text2[a] == '\t')) a++;
		while (e > a && (text2[e - 1] == '\r' || text2[e - 1] == ' ' || text2[e - 1] == '\t')) e--;
		if (e - a == len && same_n(text2 + a, len, path)) return 0;
	}
	return 1;
}
// 1 on, 2 off, 0 the system's
int boot_line(const char *b, int n, int line, char path[PATH_LEN]) {
	int e, a = doc_at(b, n, line, &e), off = 0, k = 0;
	while (a < e && (b[a] == ' ' || b[a] == '\t' || b[a] == '#')) off |= b[a++] == '#';
	while (a < e && (b[a] == '-' || b[a] == ' ' || b[a] == '\t')) a++;
	if (e - a < 12 || !same_n(b + a, 4, "load")) return 0;
	for (a += 4; a < e && (b[a] == ' ' || b[a] == '\t');) a++;
	while (e > a && (b[e - 1] == ' ' || b[e - 1] == '\t')) e--;
	if (e - a >= PATH_LEN || !ends(b, a, e, ".skprx") || !(same_n(b + a, 4, "ur0:") || same_n(b + a, 4, "ux0:"))) return 0;
	for (; a < e; a++) { if (b[a] == ' ' || b[a] == '\t') return 0; path[k++] = b[a]; }
	path[k] = 0;
	return is_core(path) ? 0 : off ? 2 : 1;
}
static void order_check(const char *b) {
	Rule r;
	for (int i = 0; rule_get(i, &r); i++) {
		if (!r.how) continue;
		int a = find(b, r.section, r.a, 0);
		if (a < 0) continue;
		if (r.how == 'f' || r.how == 'l') {
			if ((r.b[0] && find(b, r.section, r.b, 0) >= 0) || (r.c[0] && find(b, r.section, r.c, 0) >= 0)) continue;
			if (r.how == 'l') { int z = find(b, r.section, NULL, 1); if (z != a) add(b, I_LAST, 1, a, NULL)->to = (short)z; continue; }
			int bad = -1;                                      // another one that wants the first place may stay above
			for (int k = 0; k < a && bad < 0; k++) if (R[k].kind == K_PLUGIN && !R[k].mute && in_section(b, k, r.section)) {
				char name[PATH_LEN];
				Rule o;
				int fine = 0;
				name_get(b, k, name, sizeof name);
				for (int j = 0; !fine && rule_get(j, &o); j++) fine = o.how == 'f' && str_same(o.section, r.section) && str_same(o.a, file_of(name));
				if (!fine) bad = k;
			}
			if (bad >= 0) add(b, I_FIRST, 1, a, NULL)->to = (short)find(b, r.section, NULL, 0);
			continue;
		}
		int z = find(b, r.section, r.b, 0);
		if (z < 0 || a < z) continue;
		Issue *x = add(b, I_ABOVE, 1, a, r.b);
		if (r.how == 'B') { x->line = (short)z; x->to = (short)(a); copy(x->more, r.a, sizeof x->more); x->why = 1; name_get(b, z, x->file, sizeof x->file); }
		else x->to = (short)z;
	}
}
int issues_find(const char *b, int n) {
	static const char *const HOMES[] = { "main", "NPXS10015", "NPXS10016" };
	char name[PATH_LEN];
	const int cut = prev.exists && ((!prev.done && prev.open < 0 && !prev2_done) || prev.still);
	int zero = n >= 3 && (uint8_t)b[0] == 0xEF && (uint8_t)b[1] == 0xBB && (uint8_t)b[2] == 0xBF, anew = 0;
	issues = 0;
	scan(b, n);
	for (int i = 0; i < n; i++) zero |= !b[i];
	if (zero) copy(add(b, I_BYTES, 1, -1, NULL)->file, "config.txt", 72);
	good_n = cut ? io_read(DIR "config.good", text2, TEXT_MAX) : 0;
	for (int i = 0; cut && i < lines; i++) if (R[i].kind == K_PLUGIN && R[i].head >= 0 && !anew) { name_get(b, i, name, sizeof name); anew = is_new(name) == 1; }
	for (int i = 0; i < lines; i++) {
		const int kind = R[i].kind, kernel = in_section(b, i, "KERNEL");
		if (R[i].mute) { add(b, I_BROKEN, 1, i, NULL); continue; }
		if (kind == K_SECTION) { int space = 0; for (int k = R[i].a; k < R[i].e; k++) space |= b[k] == ' ' || b[k] == '\t'; if (space) add(b, I_SECTION, 0, i, NULL); }
		if (kind == K_OTHER) add(b, I_LINE, 1, i, NULL);
		if (kind != K_PLUGIN) continue;
		name_get(b, i, name, sizeof name);
		if (name_end(b, i) != R[i].e) { add(b, I_NOTE, 1, i, NULL); continue; }
		const int k_file = ends(name, 0, str_len(name), ".skprx");
		if (R[i].head < 0) { add(b, I_NOSECTION, 1, i, NULL); continue; }
		if (k_file && !kernel) { add(b, I_KERNEL, 1, i, NULL); continue; }
		if (!k_file && kernel) { add(b, I_USER, 1, i, NULL); continue; }
		const Entry *e = entry_of(name);
		if (gone(name)) { add(b, I_MISSING, 0, i, NULL); continue; }
		int twice = 0;
		for (int k = 0; k < i && !twice; k++) if (R[k].kind == K_PLUGIN && !R[k].mute && same_section(b, k, i)) {
			int za = name_end(b, k), a = za, len = str_len(file_of(name));
			while (a > R[k].a && b[a - 1] != '/' && b[a - 1] != ':') a--;
			twice = za - a == len && same_n(b + a, len, file_of(name));
		}
		if (twice) { add(b, I_TWICE, 1, i, NULL); continue; }
		if (e) add(b, !e->ended ? I_STUCK : entry_reason(e) == S_R_MISSING ? I_MISSING : I_ERROR, 0, i, NULL)->why = (int)(e - prev.e);
		else if (cut && !is_core(name) && !str_same(file_of(name), SELF) && (anew ? is_new(name) == 1 : prev.still && in_section(b, i, "main"))) add(b, I_SUSPECT, 0, i, NULL);
	}
	if (!gone("ur0:tai/henkaku.suprx")) for (int h = 0; h < 3; h++) {
		int there = 0;
		for (int i = 0; i < lines && !there; i++) if (R[i].kind == K_PLUGIN && !R[i].mute && in_section(b, i, HOMES[h])) { name_get(b, i, name, sizeof name); there = same_n(file_of(name), 7, "henkaku"); }
		if (!there) { Issue *x = add(b, I_HENKAKU, 1, -1, NULL); copy(x->file, "ur0:tai/henkaku.suprx", sizeof x->file); copy(x->section, HOMES[h], sizeof x->section); }
	}
	order_check(b);
	// boot_config.txt: only the lines of the user
	int m = io_read(BOOT_FILE, text2, TEXT_MAX), all = m > 0 && m < TEXT_MAX ? doc_lines(text2, m) : 0;
	for (int i = 0; i < all; i++) {
		if (boot_line(text2, m, i, name) != 1) continue;
		int k = find(b, "KERNEL", file_of(name), 0);
		if (gone(name)) { Issue *x = add(b, I_BOOTMISS, 0, -1, NULL); copy(x->file, name, sizeof x->file); copy(x->section, "boot_config", sizeof x->section); }
		else if (k >= 0) add(b, I_BOTH, 0, k, NULL);
	}
	return issues;
}
static uint8_t two[24][3];
void issues_read(void) {
	int n = fresh && cfg.file[0] ? io_read(cfg.file, fresh, TEXT_MAX) : -1;
	seen_n = issues = 0;
	if (n <= 0 || n >= TEXT_MAX) return;
	issues_find(fresh, n);
	int k = clashes(two, 24);
	for (int i = 0; i < k; i++) {
		const Line *a = &cfg.line[two[i][0]], *z = &cfg.line[two[i][1]];
		if (!two[i][2] || str_same(file_of(a->path), file_of(z->path))) continue;       // possible ones are in their own page
		Issue *x = add(fresh, I_CLASH, 0, -1, file_of(z->path));
		copy(x->file, a->path, sizeof x->file); copy(x->section, a->section, sizeof x->section);
	}
}

// ---- why it happened. The same questions that AutoPlugin asks, in the same order, until there is something to say
static int say_it(char *out, int n, int max, int s, const char *name) {
	if (n) n = put(out, n, max, " ");
	for (const char *p = text_of(s); *p && n < max - 1; p++) if (p[0] == '%' && p[1] == 's') { n = put(out, n, max, name); p++; } else out[n++] = *p;
	out[n] = 0;
	return n;
}
static int line_of(const char *file, int from) {
	for (int i = from; i < cfg.n; i++) if (cfg.line[i].on && str_same(file_of(cfg.line[i].path), file)) return i;
	return -1;
}
int cause(char *out, int max, const char *path, const Entry *e) {
	static char one[48];
	const char *file = file_of(path), *p;
	const int r = e ? entry_reason(e) : S_R_OK, me = line_of(file, 0);
	int n = 0;
	out[0] = 0;
	if (e && r == S_R_MISSING) {
		const char *mem = path;
		int k = 0;
		while (*mem && *mem != ':' && k < 6) one[k++] = *mem++;
		one[k++] = ':'; one[k] = 0;
		return str_same(one, "ur0:") ? say_it(out, n, max, S_C_GONE, file) : say_it(out, n, max, S_C_MEMORY, one);
	}
	// made for something else
	p = known(file, 3);
	if (*p) {
		const char *fw = plat_firmware();
		int fits = !fw[0];
		for (const char *q = p; *q && !fits; q++) fits = q[0] == fw[0] && q[1] == fw[1] && q[2] == fw[2] && q[3] == fw[3];
		if (!fits) n = say_it(out, n, max, S_C_FW, p);
	}
	if (known(file, 4)[0] == '1') n = say_it(out, n, max, S_C_TV, file);
	// what it stands on
	for (p = known(file, 5); *p;) {
		int k = 0, at;
		while (*p && *p != ',') { if (*p != ' ' && k < 47) one[k++] = *p; p++; }
		one[k] = 0;
		if (*p) p++;
		if (!k) continue;
		at = line_of(one, 0);
		if (at < 0) n = say_it(out, n, max, S_C_NEEDS, one);
		else if (me >= 0 && cfg.line[me].kernel && at > me) n = say_it(out, n, max, S_C_LATE, one);
	}
	if (r == S_R_TWICE) n = say_it(out, n, max, S_C_TWICE, file);
	if (r == S_R_MEMORY) n = say_it(out, n, max, S_C_FULL, file);
	// who it fights with
	Pair pr;
	for (int sure = 1; sure >= 0 && !(n && !sure); sure--) for (int i = 0; pair_get(i, &pr); i++) {
		if (!pr.a || pr.sure != sure) continue;
		const char *other = str_same(pr.a, file) ? pr.b : str_same(pr.b, file) ? pr.a : NULL;
		if (!other || line_of(other, 0) < 0 || n > max - 90) continue;
		n = say_it(out, n, max, sure ? S_C_CLASH : S_C_MAYBE, *known(other, K_TITLE) ? known(other, K_TITLE) : other);
		if (*pr.why) n = put(out, put(out, put(out, n, max, " "), max, pr.why), max, ".");
	}
	// where it is
	for (int i = 0; i < issues; i++) if (issue[i].kind == I_ABOVE && str_same(file_of(issue[i].file), file)) n = say_it(out, n, max, issue[i].why ? S_I_BELOW : S_I_ABOVE, issue[i].more);
	else if ((issue[i].kind == I_FIRST || issue[i].kind == I_LAST) && str_same(file_of(issue[i].file), file)) n = say_it(out, n, max, issue[i].kind == I_FIRST ? S_I_FIRST : S_I_LAST, file);
	good_n = io_read(DIR "config.good", text2, TEXT_MAX);
	if (is_new(path) == 1) n = say_it(out, n, max, S_C_NEW, file);
	if (r == S_R_NEEDS && !n) n = say_it(out, n, max, S_C_ASKS, file);
	if (r == S_R_REFUSED && !n) n = say_it(out, n, max, S_C_NO, file);
	if (!n) n = say_it(out, n, max, S_C_UNKNOWN, file);
	return n;
}
void issue_text(char *out, int max, const Issue *x) {
	static const short S[] = { 0, 0, S_R_MISSING, S_I_SUSPECT, S_I_BYTES, S_I_BROKEN, S_I_NOTE, S_I_SECTION, S_I_LINE, S_I_NOSECTION, S_I_KERNEL, S_I_USER, S_I_TWICE, S_I_HENKAKU, S_I_FIRST, S_I_LAST, S_I_ABOVE, S_I_BOTH, S_I_BOOTMISS, S_I_CLASH };
	if (x->kind == I_STUCK || x->kind == I_ERROR) { entry_text(out, max, &prev.e[x->why]); return; }
	out[0] = 0;
	say_it(out, 0, max, x->kind == I_ABOVE && x->why ? S_I_BELOW : S[x->kind], x->more);
}
// The whole explanation of one: what is wrong, why, and what the repair does
void issue_why(char *out, int max, const Issue *x) {
	char *to = out;
	int n = 0;
	to[0] = 0;
	if (x->kind <= I_SUSPECT) n = cause(out, max, x->file, x->kind == I_SUSPECT || (x->kind == I_MISSING && x->why == 0 && !entry_of(x->file)) ? NULL : &prev.e[x->why]);
	if (x->kind == I_MISSING && !entry_of(x->file)) n = say_it(out, 0, max, S_C_GONE, "");
	if (x->kind == I_CLASH) { Pair p; for (int i = 0; pair_get(i, &p); i++) if (p.a && ((str_same(p.a, file_of(x->file)) && str_same(p.b, x->more)) || (str_same(p.b, file_of(x->file)) && str_same(p.a, x->more)))) { n = put(out, n, max, p.why); break; } }
	static const short W[] = { 0, 0, 0, 0, S_W_BYTES, S_W_BROKEN, S_W_NOTE, S_W_LINE, S_W_LINE, S_W_LINE, S_W_KERNEL, S_W_USER, S_W_TWICE, S_W_HENKAKU, S_W_ORDER, S_W_ORDER, S_W_ORDER, S_W_TWICE, S_C_GONE, 0 };
	if (W[x->kind]) n = say_it(out, n, max, W[x->kind], "");
	const int k = x->kind;
	say_it(out, n, max, k == I_CLASH ? S_F_CHOOSE : k == I_BYTES || k == I_NOTE ? S_F_CLEAN : k == I_HENKAKU ? S_F_ADD : k == I_FIRST || k == I_LAST || k == I_ABOVE ? S_F_MOVE : S_F_OFF, "");
}

// ---- putting it right, in a text in memory
static int mute(char *b, int *n, int max, int line) {
	int e, a = doc_at(b, *n, line, &e);
	if (e - a > 250) { if (splice(b, n, max, a + 250, e - a - 250, "", 0) < 0) return -1; doc_at(b, *n, line, &e); }
	int k = a;
	while (k < e && (b[k] == ' ' || b[k] == '\t')) k++;
	return k < e && b[k] == '#' ? 0 : splice(b, n, max, a, 0, "#", 1);
}
static void line_to(char *b, int n, int from, int to) {
	for (; from > to; from--) doc_swap(b, n, from - 1);
	for (; from < to; from++) doc_swap(b, n, from);
}
static int repair(char *b, int *n, int max, const Issue *x) {
	switch (x->kind) {
		case I_BYTES: {
			int k = 0, i = *n >= 3 && (uint8_t)b[0] == 0xEF && (uint8_t)b[1] == 0xBB && (uint8_t)b[2] == 0xBF ? 3 : 0;
			for (; i < *n; i++) if (b[i]) b[k++] = b[i];
			*n = k;
			return 0;
		}
		case I_NOTE: { int z = name_end(b, x->line); return splice(b, n, max, z, R[x->line].e - z, "", 0); }
		case I_HENKAKU: {
			char head[20];
			int h = -1;
			for (int i = 0; i < lines && h < 0; i++) if (R[i].kind == K_SECTION && !R[i].mute && same_n(b + R[i].a, R[i].e - R[i].a, x->section)) h = i;
			if (h >= 0) return doc_insert(b, n, max, h + 1, x->file);
			put(head, put(head, 0, sizeof head, "*"), sizeof head, x->section);
			return doc_insert(b, n, max, doc_lines(b, *n), head) < 0 ? -1 : doc_insert(b, n, max, doc_lines(b, *n), x->file);
		}
		case I_FIRST: case I_LAST: case I_ABOVE: if (x->to < 0) return -1; line_to(b, *n, x->line, x->to); return 0;
		case I_CLASH: case I_SUSPECT: case I_BOOTMISS: return -1;
		default: return mute(b, n, max, x->line);
	}
}
static void note_repair(const Issue *x) {                       // repairs.txt: what was done and why
	static char b[320];
	char day[20];
	int n = 0;
	plat_clock(day);
	if (day[0]) n = put(b, put(b, n, sizeof b, day), sizeof b, "  ");
	n = put(b, put(b, n, sizeof b, x->file), sizeof b, x->section[0] ? "  *" : "  ");
	n = put(b, put(b, n, sizeof b, x->section), sizeof b, ": ");
	issue_text(b + n, (int)sizeof b - n - 1, x);
	n = str_len(b);
	if (io_size(DIR "repairs.txt") > 24000) io_rename(DIR "repairs.txt", DIR "repairs.1.txt");
	io_write(DIR "repairs.txt", b, put(b, n, sizeof b, "\n"), 1);
}
int config_clean(int *n) {                                      // only what stops taiHEN, or homebrew
	int done = 0;
	for (int turns = 0; turns < 60; turns++) {
		int k = 0;
		issues_find(fresh, *n);
		while (k < issues && issue[k].kind != I_BYTES && issue[k].kind != I_BROKEN && issue[k].kind != I_NOSECTION && issue[k].kind != I_HENKAKU) k++;
		if (k == issues || repair(fresh, n, TEXT_MAX - 1, &issue[k]) < 0) break;
		done++;
	}
	return done;
}
int issue_repair(int which) {
	static Issue one, done[24];
	int n = fresh ? io_read(cfg.file, fresh, TEXT_MAX) : -1, count = 0, boot = 0;
	if (n <= 0 || n >= TEXT_MAX) return -1;
	if (which >= 0) one = issue[which];
	seen_n = 0;
	for (int turns = 0; turns < 60; turns++) {
		int k = 0, before = issues_find(fresh, n);
		for (; k < issues; k++) {
			const Issue *x = &issue[k];
			if (which >= 0) { if (x->kind == one.kind && str_same(x->file, one.file) && str_same(x->section, one.section) && str_same(x->more, one.more)) break; else continue; }
			// without the driver of the memories there may be no ux0: at all: that one only by hand
			if (x->kind <= I_MISSING && (storage_driver(file_of(x->file)) || is_core(x->file))) continue;
			if (which == -2 ? x->safe : x->kind != I_CLASH && x->kind != I_SUSPECT && x->kind != I_BOOTMISS) break;
		}
		if (k == issues) break;
		// a plugin that is kept never goes off, whatever its line says
		static Issue now;
		now = issue[k];
		if (now.kind == I_SUSPECT) now.kind = I_ERROR;          // chosen by hand
		if (now.kind == I_BOOTMISS) { boot = 1; break; }
		if (repair(fresh, &n, TEXT_MAX - 1, &now) < 0) break;
		if (count < 24) done[count] = issue[k];
		count++;
		if (which >= 0 || issues_find(fresh, n) >= before) break;
	}
	if (boot) {
		int m = io_read(BOOT_FILE, fresh, TEXT_MAX), all;
		char path[PATH_LEN];
		if (m <= 0 || m >= TEXT_MAX) return -1;
		all = doc_lines(fresh, m);
		for (int i = 0; i < all; i++) if (boot_line(fresh, m, i, path) == 1 && str_same(path, one.file)) { if (mute(fresh, &m, TEXT_MAX - 1, i) < 0) return -1; count++; }
		if (!count || boot_save(fresh, m) < 0) return -1;
		note_repair(&one);
		return count;
	}
	if (!count) return 0;
	if (config_store(n) < 0) return -1;
	for (int i = 0; i < count && i < 24; i++) {
		note_repair(&done[i]);
		if (done[i].kind > I_SUSPECT) restart_for = 1; else skip_path(done[i].file);
	}
	config_again();
	return count;
}

// ---- boot_config.txt. A wrong line there stops the Vita before anything can help: those of the system never change
static int system_same(const char *a, int n, const char *b, int m) {
	char path[PATH_LEN];
	int i = 0, j = 0;
	const int la = doc_lines(a, n), lb = doc_lines(b, m);
	for (;; i++, j++) {
		int s = 0, e = 0, u = 0, v = 0;
		for (; i < la; i++) { s = doc_at(a, n, i, &e); while (s < e && (a[s] == ' ' || a[s] == '\t')) s++; while (e > s && (a[e - 1] == ' ' || a[e - 1] == '\t')) e--; if (s < e && a[s] != '#' && !boot_line(a, n, i, path)) break; }
		for (; j < lb; j++) { u = doc_at(b, m, j, &v); while (u < v && (b[u] == ' ' || b[u] == '\t')) u++; while (v > u && (b[v - 1] == ' ' || b[v - 1] == '\t')) v--; if (u < v && b[u] != '#' && !boot_line(b, m, j, path)) break; }
		if (i >= la || j >= lb) return i >= la && j >= lb;
		if (e - s != v - u) return 0;
		while (s < e) if (a[s++] != b[u++]) return 0;
	}
}
int boot_save(const char *b, int n) {
	int m = io_read(BOOT_FILE, text2, TEXT_MAX);
	if (m <= 0 || m >= TEXT_MAX || n <= 0 || !system_same(text2, m, b, n)) return -1;
	if (!io_exists(BOOT_FILE ".original")) io_copy(BOOT_FILE, BOOT_FILE ".original");
	if (safe_write(BOOT_FILE, DIR "boot_config.bak", b, n) < 0) return -1;
	restart_for = 1;
	return 0;
}

// ---- the hunt. hunt.txt has a line for each plugin that is still under suspicion: "L path" it loaded last time, "W path" it was left out
#define HUNT DIR "hunt.txt"
int hunt_on(void) { return io_exists(HUNT); }
void hunt_end(void) { io_remove(HUNT); }
static int suspect_ok(const Line *l) { return l->on && !is_core(l->path) && !storage_driver(file_of(l->path)); }
static int hunt_round(const uint8_t *in, int count) {            // half of them stay out this time
	static char b[PATH_LEN + 4];
	int k = 0;
	io_remove(HUNT);
	for (int i = 0; i < cfg.n; i++) if (in[i]) {
		int out = k++ >= (count + 1) / 2;
		if (out) skip_path(cfg.line[i].path);
		io_write(HUNT, b, put(b, put(b, put(b, 0, sizeof b, out ? "W " : "L "), sizeof b, cfg.line[i].path), sizeof b, "\n"), 1);
	}
	return count;
}
int hunt_begin(void) {
	static uint8_t in[LINES];
	int n = 0;
	for (int i = 0; i < cfg.n; i++) n += in[i] = (uint8_t)suspect_ok(&cfg.line[i]);
	if (n < 2) return 0;
	return hunt_round(in, n);
}
int hunt_next(int fine, char found[PATH_LEN]) {
	static uint8_t in[LINES];
	int n = io_read(HUNT, text2, TEXT_MAX - 1), count = 0;
	if (n < 0) return 0;
	text2[n] = 0;
	for (int i = 0; i < cfg.n; i++) {
		in[i] = 0;
		if (!suspect_ok(&cfg.line[i])) continue;
		for (const char *p = text2; *p;) {
			const char *e = p;
			while (*e && *e != '\n') e++;
			if (p[0] == (fine ? 'W' : 'L') && e - p > 2 && same_n(p + 2, (int)(e - p) - 2, cfg.line[i].path)) in[i] = 1;
			p = *e ? e + 1 : e;
		}
		if (in[i]) { count++; copy(found, cfg.line[i].path, PATH_LEN); }
	}
	if (count < 2) hunt_end(); else hunt_round(in, count);
	return count;
}
