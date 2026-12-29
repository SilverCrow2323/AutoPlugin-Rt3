// Explorer: folders, names, what may be touched, copies. Nothing here knows about screens
#include "core.h"

int text_len(const char *s) { int n = 0; while (s && s[n]) n++; return n; }
static char low(char c) { return c >= 'A' && c <= 'Z' ? (char)(c + 32) : c; }
static bool digit(char c) { return c >= '0' && c <= '9'; }
bool text_same(const char *a, const char *b) { while (*a && low(*a) == low(*b)) a++, b++; return low(*a) == low(*b); }
void text_copy(char *out, int size, const char *s) {
	int i = 0;
	for (; s && s[i] && i < size - 1; i++) out[i] = s[i];
	while (i > 0 && s && s[i] && (s[i] & 0xC0) == 0x80) i--; // never half a letter
	out[i] = 0;
}
int natural(const char *a, const char *b) {
	const char *x = a, *y = b;
	while (*a && *b) {
		if (digit(*a) && digit(*b)) {
			while (*a == '0') a++;
			while (*b == '0') b++;
			int n = 0, m = 0;
			while (digit(a[n])) n++;
			while (digit(b[m])) m++;
			if (n != m) return n - m;
			for (; n; n--, a++, b++) if (*a != *b) return *a - *b;
			continue;
		}
		int d = (uint8_t)low(*a) - (uint8_t)low(*b);
		if (d) return d;
		a++, b++;
	}
	if (*a || *b) return (uint8_t)*a - (uint8_t)*b;
	while (*x && *x == *y) x++, y++;
	return (uint8_t)*x - (uint8_t)*y;
}

int kind_of(const char *name, bool dir) {
	static const struct { const char *end; uint8_t kind; } K[] = {
		{"txt", KIND_TEXT}, {"ini", KIND_TEXT}, {"cfg", KIND_TEXT}, {"log", KIND_TEXT}, {"xml", KIND_TEXT}, {"json", KIND_TEXT}, {"md", KIND_TEXT}, {"lua", KIND_TEXT},
		{"csv", KIND_TEXT}, {"yml", KIND_TEXT}, {"yaml", KIND_TEXT}, {"html", KIND_TEXT}, {"css", KIND_TEXT}, {"js", KIND_TEXT}, {"c", KIND_TEXT}, {"h", KIND_TEXT}, {"py", KIND_TEXT},
		{"sh", KIND_TEXT}, {"srt", KIND_TEXT}, {"m3u", KIND_TEXT}, {"cue", KIND_TEXT}, {"conf", KIND_TEXT}, {"psvimgtools", KIND_TEXT},
		{"png", KIND_IMAGE}, {"jpg", KIND_IMAGE}, {"jpeg", KIND_IMAGE}, {"bmp", KIND_IMAGE}, {"gif", KIND_IMAGE}, {"tif", KIND_IMAGE}, {"dds", KIND_IMAGE}, {"gim", KIND_IMAGE},
		{"mp3", KIND_SOUND}, {"ogg", KIND_SOUND}, {"wav", KIND_SOUND}, {"flac", KIND_SOUND}, {"at9", KIND_SOUND}, {"m4a", KIND_SOUND}, {"mp4", KIND_VIDEO}, {"m4v", KIND_VIDEO},
		{"mkv", KIND_VIDEO}, {"avi", KIND_VIDEO}, {"zip", KIND_ARCHIVE}, {"7z", KIND_ARCHIVE}, {"rar", KIND_ARCHIVE}, {"tar", KIND_ARCHIVE}, {"gz", KIND_ARCHIVE}, {"psarc", KIND_ARCHIVE},
		{"vpk", KIND_PACKAGE}, {"pkg", KIND_PACKAGE}, {"pup", KIND_PACKAGE}, {"suprx", KIND_PLUGIN}, {"skprx", KIND_PLUGIN}, {"self", KIND_PLUGIN}, {"bin", KIND_FILE}};
	if (dir) return KIND_FOLDER;
	const char *dot = 0;
	for (const char *s = name; *s; s++) if (*s == '.') dot = s + 1;
	for (unsigned i = 0; dot && i < sizeof K / sizeof *K; i++) if (text_same(dot, K[i].end)) return K[i].kind;
	return KIND_FILE;
}

void folder_clear(Folder *f) { f->count = f->used = 0; f->cut = false; }
bool folder_add(Folder *f, const Item *i) {
	int n = text_len(i->name) + 1;
	if (f->count >= ENTRIES_MAX || f->used + n > NAMES_SIZE) { f->cut = true; return false; }
	Entry *e = &f->e[f->count++];
	char *name = f->names + f->used;
	text_copy(name, n, i->name);
	f->used += n;
	*e = (Entry){.name = name, .size = i->size, .when = i->when, .dir = i->dir, .kind = (uint8_t)kind_of(name, i->dir)};
	return true;
}
static int64_t stamp(const When *w) { return ((((w->year * 13ll + w->month) * 32 + w->day) * 24 + w->hour) * 60 + w->minute) * 60 + w->second; }
static int before(const Entry *a, const Entry *b, int sort) {
	if (a->dir != b->dir) return a->dir ? -1 : 1;
	if (sort == SORT_DATE) { int64_t d = stamp(&b->when) - stamp(&a->when); if (d) return d < 0 ? -1 : 1; }
	if (sort == SORT_SIZE && a->size != b->size) return a->size > b->size ? -1 : 1;
	if (sort == SORT_KIND && a->kind != b->kind) return a->kind - b->kind;
	return natural(a->name, b->name);
}
void folder_sort(Folder *f, int sort) { // no recursion, no memory
	for (int gap = f->count / 2; gap > 0; gap /= 2) for (int i = gap; i < f->count; i++) {
		Entry t = f->e[i];
		int k = i;
		for (; k >= gap && before(&t, &f->e[k - gap], sort) < 0; k -= gap) f->e[k] = f->e[k - gap];
		f->e[k] = t;
	}
}
static int call(int what, const char *path, const char *to, void *out, int a, int b) { Call c = {path, to, out, a, b}; return rxCall(what, &c); }

int folder_read(Folder *f, const char *path, int sort) {
	Item i;
	folder_clear(f);
	int d = call(K_LIST, path, 0, 0, 0, 0), r;
	if (d < 0) return d;
	while ((r = call(K_NEXT, 0, 0, &i, d, 0)) > 0) if (!folder_add(f, &i)) break;
	call(K_UNLIST, 0, 0, 0, d, 0);
	folder_sort(f, sort);
	return r < 0 && !f->count ? r : 0;
}
int folder_places(Folder *f, bool system) {
	static const char *const MEMORY[] = {"ux0:", "ur0:", "uma0:", "imc0:", "xmc0:", "grw0:", "gro0:"};
	static const char *const WAY[] = {"ux0:data", "ur0:tai", "ux0:picture", "ux0:music", "ux0:pspemu"};
	static const char *const SYSTEM[] = {"os0:", "vs0:", "sa0:", "pd0:", "ud0:", "tm0:", "vd0:"};
	folder_clear(f);
	for (int g = 0; g < 3; g++) {
		if (g == 2 && !system) break;
		int n = g == 0 ? 7 : g == 1 ? 5 : 7;
		for (int k = 0; k < n; k++) {
			Item i = {.dir = 1};
			Space s = {0, 0};
			const char *p = g == 0 ? MEMORY[k] : g == 1 ? WAY[k] : SYSTEM[k];
			if (call(K_STAT, p, 0, &i, 0, 0) < 0 || !i.dir) continue;
			text_copy(i.name, sizeof i.name, p);
			if (g != 1) call(K_SPACE, p, 0, &s, 0, 0);
			i.size = s.free;
			if (!folder_add(f, &i)) break;
			Entry *e = &f->e[f->count - 1];
			e->kind = g == 0 ? KIND_MEMORY : g == 1 ? KIND_FOLDER : KIND_LOCKED;
			e->when = (When){0, 0, 0, 0, 0, 0};
			if (s.total) e->when.year = (uint16_t)(1000 - (s.free > s.total ? 1000 : s.free * 1000 / s.total) + 1); // how full, in thousandths, plus one
		}
	}
	return 0;
}

// ---- paths
const char *path_name(const char *path) {
	const char *n = path;
	for (const char *s = path; *s; s++) if (*s == '/' || (*s == ':' && s[1])) n = s + 1;
	return n;
}
bool path_join(char *out, int size, const char *folder, const char *name) {
	int n = text_len(folder), m = text_len(name), slash = n && folder[n - 1] != ':' && folder[n - 1] != '/';
	if (n + slash + m >= size) return false;
	if (out != folder) for (int i = 0; i < n; i++) out[i] = folder[i];
	if (slash) out[n++] = '/';
	for (int i = 0; i <= m; i++) out[n + i] = name[i];
	return true;
}
bool path_up(char *path) {
	int n = text_len(path);
	while (n > 0 && path[n - 1] == '/') n--;
	if (!n || path[n - 1] == ':') { path[n] = 0; return false; }
	while (n > 0 && path[n - 1] != '/' && path[n - 1] != ':') n--;
	if (n > 0 && path[n - 1] == '/') n--;
	path[n] = 0;
	return true;
}
static int past_root(const char *p) { int i = 0; while (p[i] && p[i] != ':') i++; if (p[i]) i++; while (p[i] == '/') i++; return i; } // ux0:/a is ux0:a
bool path_inside(const char *path, const char *folder) {
	int a = past_root(path), b = past_root(folder);
	for (int i = 0; path[i] != ':' || folder[i] != ':'; i++) if (!path[i] || low(path[i]) != low(folder[i])) return false;
	if (!folder[b]) return true;
	while (folder[b] && low(path[a]) == low(folder[b])) a++, b++;
	return !folder[b] && (!path[a] || path[a] == '/' || (b && folder[b - 1] == '/'));
}
bool name_good(const char *n) {
	int len = text_len(n);
	if (!len || len > 200 || n[0] == ' ' || n[len - 1] == ' ' || n[len - 1] == '.') return false;
	for (; *n; n++) if ((uint8_t)*n < 32 || *n == 127 || *n == '/' || *n == '\\' || *n == ':' || *n == '*' || *n == '?' || *n == '"' || *n == '<' || *n == '>' || *n == '|') return false;
	return true;
}

// ---- words made of numbers
static char *number(char *o, uint64_t v, int least) { char t[24]; int n = 0; do t[n++] = (char)('0' + v % 10); while (v /= 10); while (n < least) t[n++] = '0'; while (n) *o++ = t[--n]; *o = 0; return o; }
void size_text(char *out, int size, uint64_t b, char comma) {
	static const char *const U[] = {" B", " KB", " MB", " GB", " TB"};
	char t[40], *o = t;
	int u = 0;
	uint64_t tenths = b * 10;
	if (b >= 1024) { while (tenths >= 10240 && u < 4) { tenths = (tenths + 512) / 1024; u++; } }
	o = number(o, tenths / 10, 1);
	if (u && tenths < 1000 && tenths % 10) { *o++ = comma; o = number(o, tenths % 10, 1); }
	for (const char *s = U[u]; *s;) *o++ = *s++;
	*o = 0;
	text_copy(out, size, t);
}
void when_text(char *out, int size, const When *w) {
	char t[40], *o = t;
	if (!w->year) { out[0] = 0; return; }
	o = number(o, w->day, 2); *o++ = '/'; o = number(o, w->month, 2); *o++ = '/'; o = number(o, w->year, 4); *o++ = ' ';
	o = number(o, w->hour, 2); *o++ = ':'; number(o, w->minute, 2);
	text_copy(out, size, t);
}

// ---- what may be touched
int may_write(const char *p) {
	static const char *const OK[] = {"ux0:", "ur0:", "uma0:", "imc0:", "xmc0:", "grw0:", "ud0:"};
	for (int i = 0; i < 7; i++) if (path_inside(p, OK[i])) return MAY;
	return IS_SYSTEM;
}
// Without these the console loses its apps, its users or its plugins. What is inside them can be touched
int may_take(const char *path) {
	static const char *const VITAL[] = {"app", "appmeta", "addcont", "patch", "license", "user", "bgdl", "data", "tai", "shell", "iconlayout.ini", "id.dat", "calendar", "picture", "video", "music", "pspemu", "temp"};
	if (may_write(path) != MAY) return IS_SYSTEM;
	const char *in = path + past_root(path);
	if (!*in) return IS_VITAL; // a whole memory
	int n = 0;
	while (in[n] && in[n] != '/') n++;
	int end = n;
	while (in[end] == '/') end++;
	if (in[end]) {
		if (path_inside(path, "ur0:shell/db") || path_inside("ur0:tai/config.txt", path) || path_inside("ur0:tai/boot_config.txt", path)) return IS_VITAL;
		return MAY;
	}
	if (path_inside(path, "ur0:")) return IS_VITAL;
	if (!path_inside(path, "ux0:")) return MAY; // a USB stick, another card
	for (unsigned i = 0; i < sizeof VITAL / sizeof *VITAL; i++) { char t[24]; text_copy(t, n + 1 < 24 ? n + 1 : 24, in); if (n < 23 && text_same(t, VITAL[i])) return IS_VITAL; }
	return MAY;
}
bool is_delicate(const char *path) {
	return path_inside(path, "ur0:") || path_inside(path, "ux0:tai") || path_inside(path, "ux0:app") || path_inside(path, "ux0:user") || path_inside(path, "ux0:license");
}

// ---- copy, move, delete
#define PART ".rxpart" // the name of a file until all of it is there
static int count_tree(Job *j, bool one) { // j->path: what is in it is added up
	Item i;
	int r = 0;
	if (j->stop) return R_STOPPED;
	if (one) { if ((r = call(K_STAT, j->path, 0, &i, 0, 0)) < 0) return r; j->all++; if (!i.dir) { j->total += i.size; return 0; } }
	int d = call(K_LIST, j->path, 0, 0, 0, 0), n = text_len(j->path);
	if (d < 0) return d;
	while (!j->stop && (r = call(K_NEXT, 0, 0, &i, d, 0)) > 0) {
		j->all++;
		if (!i.dir) { j->total += i.size; continue; }
		r = path_join(j->path, PATH_MAX_, j->path, i.name) ? count_tree(j, false) : R_LONG;
		j->path[n] = 0;
		if (r < 0) break;
	}
	call(K_UNLIST, 0, 0, 0, d, 0);
	return j->stop ? R_STOPPED : r < 0 ? r : 0;
}
static int delete_tree(Job *j, bool dir) {
	int n = text_len(j->path), r;
	if (j->stop) return R_STOPPED;
	text_copy(j->now, sizeof j->now, path_name(j->path));
	if (!dir) { if ((r = call(K_REMOVE, j->path, 0, 0, 0, 0)) >= 0) j->files++; return r < 0 ? r : 0; }
	for (int found = 1; found;) { // again from the start until it is empty: FAT may skip some while others go
		Item i;
		int d = call(K_LIST, j->path, 0, 0, 0, 0);
		if (d < 0) return d;
		found = 0;
		while ((r = call(K_NEXT, 0, 0, &i, d, 0)) > 0) {
			found = 1;
			r = path_join(j->path, PATH_MAX_, j->path, i.name) ? delete_tree(j, i.dir) : R_LONG;
			j->path[n] = 0;
			if (r < 0) break;
		}
		call(K_UNLIST, 0, 0, 0, d, 0);
		if (r < 0) return r;
	}
	if ((r = call(K_RMDIR, j->path, 0, 0, 0, 0)) >= 0) j->files++;
	return r < 0 ? r : 0;
}
static int copy_file(Job *j, uint64_t size) {
	int n = text_len(j->other), r, in, out;
	uint64_t done = 0;
	if (n + (int)sizeof PART > PATH_MAX_) return R_LONG;
	text_copy(j->now, sizeof j->now, path_name(j->path));
	if ((in = call(K_OPEN, j->path, 0, 0, 0, 0)) < 0) return in;
	for (int i = 0; i < (int)sizeof PART; i++) j->other[n + i] = PART[i];
	call(K_REMOVE, j->other, 0, 0, 0, 0); // what a stopped copy left
	out = call(K_CREATE, j->other, 0, 0, 0, 0);
	r = out;
	if (out >= 0) {
		while (!j->stop && (r = call(K_PIPE, 0, 0, 0, in, out)) > 0) { done += (uint64_t)r; j->done += (uint64_t)r; }
		int c = call(K_CLOSE, 0, 0, 0, out, 0);
		if (r >= 0 && c < 0) r = c;
		if (j->stop) r = R_STOPPED;
		else if (r >= 0 && done != size) r = (int)0x80010005; // EIO: shorter than it was said to be
	}
	call(K_CLOSE, 0, 0, 0, in, 0);
	if (r >= 0) {
		char part[PATH_MAX_];
		text_copy(part, sizeof part, j->other);
		j->other[n] = 0;
		r = call(K_RENAME, part, j->other, 0, 0, 0);
		if (r < 0) call(K_REMOVE, part, 0, 0, 0, 0);
	} else if (out >= 0) call(K_REMOVE, j->other, 0, 0, 0, 0);
	j->other[n] = 0;
	if (r >= 0) j->files++;
	return r < 0 ? r : 0;
}
static int copy_tree(Job *j) {
	Item i;
	int n = text_len(j->path), m = text_len(j->other), r = call(K_MKDIR, j->other, 0, 0, 0, 0);
	if (r < 0) return r;
	int d = call(K_LIST, j->path, 0, 0, 0, 0);
	if (d < 0) return d;
	while (!j->stop && (r = call(K_NEXT, 0, 0, &i, d, 0)) > 0) {
		r = path_join(j->path, PATH_MAX_, j->path, i.name) && path_join(j->other, PATH_MAX_, j->other, i.name) ? i.dir ? copy_tree(j) : copy_file(j, i.size) : R_LONG;
		j->path[n] = j->other[m] = 0;
		if (r < 0) break;
	}
	call(K_UNLIST, 0, 0, 0, d, 0);
	if (j->stop) return R_STOPPED;
	if (r >= 0) j->files++;
	return r < 0 ? r : 0;
}
// "name (2).txt": nothing is ever written over
static bool free_name(char *out, const char *folder, const char *name, bool dir) {
	Item i;
	char t[NAME_MAX_ + 16];
	int n = text_len(name), dot = n;
	if (!dir) for (int k = n - 1; k > 0; k--) if (name[k] == '.') { dot = k; break; }
	for (int v = 1; v < 1000; v++) {
		char *o = t;
		for (int k = 0; k < dot && k < NAME_MAX_ - 8; k++) *o++ = name[k];
		if (v > 1) { *o++ = ' '; *o++ = '('; o = number(o, (uint64_t)v, 1); *o++ = ')'; }
		for (int k = dot; k < n && o < t + sizeof t - 1; k++) *o++ = name[k];
		*o = 0;
		if (!path_join(out, PATH_MAX_, folder, t)) return false;
		if (call(K_STAT, out, 0, &i, 0, 0) < 0) return true;
	}
	return false;
}
static bool same_memory(const char *a, const char *b) { while (*a != ':' && low(*a) == low(*b)) a++, b++; return *a == ':' && *b == ':'; }

int job_run(Job *j) {
	const char *p = j->paths;
	int r = 0;
	Item i;
	j->done = j->total = 0;
	j->files = j->all = 0;
	j->now[0] = j->last[0] = 0;
	if (j->what != DO_DELETE && j->what != DO_COUNT_ && may_write(j->to) != MAY) return j->result = R_SYSTEM;
	for (int k = 0; k < j->count; k++, p += text_len(p) + 1) { // first all the questions, then the first change
		if (j->what == DO_DELETE || j->what == DO_MOVE) { int m = may_take(p); if (m) return j->result = m == IS_SYSTEM ? R_SYSTEM : R_VITAL; }
		if ((j->what == DO_COPY || j->what == DO_MOVE) && path_inside(j->to, p) && call(K_STAT, p, 0, &i, 0, 0) >= 0 && i.dir) return j->result = R_INSIDE;
		if (j->what == DO_MOVE && same_memory(p, j->to)) { j->all++; continue; } // only a new name for it
		text_copy(j->path, PATH_MAX_, p);
		if ((r = count_tree(j, true)) < 0) return j->result = r;
	}
	if (j->what == DO_COUNT_) return j->result = 0;
	if (j->total && j->what != DO_DELETE) {
		char root[16];
		Space s;
		int n = 0;
		while (j->to[n] && j->to[n] != ':' && n < 14) { root[n] = j->to[n]; n++; }
		root[n] = ':'; root[n + 1] = 0;
		if (call(K_SPACE, root, 0, &s, 0, 0) >= 0 && s.total && s.free < j->total + 1024 * 1024) return j->result = R_ROOM;
	}
	p = j->paths;
	for (int k = 0; k < j->count && r >= 0; k++, p += text_len(p) + 1) {
		if (j->stop) { r = R_STOPPED; break; }
		if ((r = call(K_STAT, p, 0, &i, 0, 0)) < 0) break;
		text_copy(j->path, PATH_MAX_, p);
		if (j->what == DO_DELETE) { r = delete_tree(j, i.dir); continue; }
		if (j->what == DO_MOVE) { // already there
			char up[PATH_MAX_];
			text_copy(up, sizeof up, p);
			path_up(up);
			if (path_inside(up, j->to) && path_inside(j->to, up)) { j->files++; continue; }
		}
		if (!free_name(j->other, j->to, path_name(p), i.dir)) { r = R_LONG; break; }
		text_copy(j->last, sizeof j->last, path_name(j->other));
		if (j->what == DO_MOVE && same_memory(p, j->to)) {
			text_copy(j->now, sizeof j->now, path_name(p));
			if ((r = call(K_RENAME, p, j->other, 0, 0, 0)) >= 0) { j->files++; r = 0; }
			continue;
		}
		r = i.dir ? copy_tree(j) : copy_file(j, i.size);
		if (r >= 0 && j->what == DO_MOVE) { // only now that all of it is on the other side
			int files = j->files;
			text_copy(j->path, PATH_MAX_, p);
			r = delete_tree(j, i.dir);
			j->files = files;
		}
	}
	return j->result = r < 0 ? r : 0;
}

int make_folder(const char *folder, const char *name) {
	char p[PATH_MAX_];
	if (may_write(folder) != MAY) return R_SYSTEM;
	if (!name_good(name)) return R_NAME;
	if (!path_join(p, sizeof p, folder, name)) return R_LONG;
	Item i;
	if (call(K_STAT, p, 0, &i, 0, 0) >= 0) return R_TAKEN;
	return call(K_MKDIR, p, 0, 0, 0, 0);
}
int give_name(const char *path, const char *name) {
	char p[PATH_MAX_];
	int m = may_take(path);
	if (m) return m == IS_SYSTEM ? R_SYSTEM : R_VITAL;
	if (!name_good(name)) return R_NAME;
	text_copy(p, sizeof p, path);
	path_up(p);
	if (!path_join(p, sizeof p, p, name)) return R_LONG;
	Item i;
	if (!text_same(path_name(path), name) && call(K_STAT, p, 0, &i, 0, 0) >= 0) return R_TAKEN;
	return call(K_RENAME, path, p, 0, 0, 0);
}
int file_read(const char *path, char *out, int max) {
	int f = call(K_OPEN, path, 0, 0, 0, 0), n = 0, r = 0;
	if (f < 0) return f;
	while (n < max && (r = call(K_READ, 0, 0, out + n, f, max - n)) > 0) n += r;
	call(K_CLOSE, 0, 0, 0, f, 0);
	return r < 0 ? r : n;
}

// ---- reading a text
bool text_is(const char *t, int n) {
	int odd = 0;
	if (n > 4096) n = 4096;
	for (int i = 0; i < n; i++) { uint8_t c = (uint8_t)t[i]; if (!c) return false; if (c < 32 && c != '\n' && c != '\r' && c != '\t') odd++; }
	return odd * 50 <= n;
}
int text_lines(const char *t, int size, int wide, int *at, int max) {
	int n = 0, i = 0;
	if (size > 2 && (uint8_t)t[0] == 0xEF && (uint8_t)t[1] == 0xBB && (uint8_t)t[2] == 0xBF) i = 3;
	while (i < size && n < max) {
		int from = i, letters = 0, space = 0;
		at[n++] = i;
		while (i < size && t[i] != '\n') {
			if (letters == wide) { if (space > from) i = space; break; }
			if (t[i] == ' ') space = i + 1;
			letters += t[i] == '\t' ? 4 : 1;
			if (letters > wide) letters = wide;
			for (i++; i < size && (t[i] & 0xC0) == 0x80;) i++;
		}
		if (i < size && t[i] == '\n') i++;
	}
	return n;
}
