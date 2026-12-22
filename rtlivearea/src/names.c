// The names of the bubbles, from the home screen's database (ur0:shell/db/app.db, SQLite 3).
// Read only, straight from the file format: https://www.sqlite.org/fileformat2.html
//   tbl_appinfo_page: pageId (the row id), pageNo, ...
//   tbl_appinfo_icon: pageId, pos, iconPath, title, ...
#include "rla.h"

#define PAGE_MAX 8192
#define CELLS_LIMIT 2000
#define PAGES_MAX 160

typedef struct {
	ReadAt read;
	void *file;
	uint32_t size, usable, loaded;
	int budget; // pages still to read: a broken file can't keep us here
	uint8_t page[PAGE_MAX];
} Db;
typedef struct { int type; int64_t i; const uint8_t *s; int len; } Col; // type: 0 null or other, 1 int, 2 text

static Db db;
static struct { int32_t id, no; } pages[PAGES_MAX];
static int page_count;
static Names *target;

static bool load(uint32_t no) {
	if (no < 1 || db.budget-- <= 0) return false;
	if (db.loaded == no) return true;
	db.loaded = 0;
	if (db.read(db.file, (no - 1) * db.size, db.page, (int)db.size) != (int)db.size) return false;
	db.loaded = no;
	return true;
}
static uint32_t be(const uint8_t *p, int n) {
	uint32_t v = 0;
	while (n--) v = v << 8 | *p++;
	return v;
}
static const uint8_t *varint(const uint8_t *p, const uint8_t *end, int64_t *out) {
	uint64_t v = 0;
	for (int i = 0; i < 9; i++) {
		if (p >= end) return 0;
		uint8_t b = *p++;
		if (i == 8) { *out = (int64_t)(v << 8 | b); return p; }
		v = v << 7 | (b & 0x7F);
		if (!(b & 0x80)) { *out = (int64_t)v; return p; }
	}
	return 0;
}

static int columns(const uint8_t *p, const uint8_t *end, Col *c, int most) {
	const uint8_t *start = p;
	int64_t head, type;
	if (!(p = varint(p, end, &head)) || head < 1 || head > end - start) return 0;
	const uint8_t *hend = start + head, *body = hend;
	int n = 0;
	while (p < hend && n < most) {
		if (!(p = varint(p, hend, &type)) || type < 0) break;
		static const uint8_t SIZE[10] = {0, 1, 2, 3, 4, 6, 8, 8, 0, 0};
		int64_t len = type < 10 ? SIZE[type] : (type - 12) / 2;
		if (type == 10 || type == 11 || len > end - body) break; // the rest is on another page
		c[n].type = 0; c[n].i = 0; c[n].s = body; c[n].len = (int)len;
		if (type >= 1 && type <= 6) {
			int64_t v = (int8_t)body[0];
			for (int i = 1; i < len; i++) v = (int64_t)((uint64_t)v << 8 | body[i]);
			c[n].type = 1; c[n].i = v;
		} else if (type == 8 || type == 9) { c[n].type = 1; c[n].i = type - 8; }
		else if (type >= 13 && (type & 1)) c[n].type = 2;
		body += len;
		n++;
	}
	return n;
}

typedef void (*Row)(int64_t id, const Col *c, int n);

static bool walk(uint32_t no, int depth, Row row) {
	if (depth > 8 || !load(no)) return false;
	uint32_t h = no == 1 ? 100 : 0;
	int kind = db.page[h], cells = (int)be(db.page + h + 3, 2);
	uint32_t right = be(db.page + h + 8, 4), list = h + (kind == 5 ? 12 : 8);
	if ((kind != 5 && kind != 13) || cells > CELLS_LIMIT || list + cells * 2 > db.usable) return false;
	for (int i = 0; i < cells; i++) {
		if (kind == 5) { // the page was replaced by the ones below it
			if (!load(no)) return false;
			uint32_t at = be(db.page + list + i * 2, 2);
			if (at + 4 > db.usable || !walk(be(db.page + at, 4), depth + 1, row)) return false;
			continue;
		}
		uint32_t at = be(db.page + list + i * 2, 2);
		if (at < list || at >= db.usable) return false;
		const uint8_t *end = db.page + db.usable, *p = db.page + at;
		int64_t len, id;
		if (!(p = varint(p, end, &len)) || !(p = varint(p, end, &id)) || len < 1) return false;
		int64_t local = len, most = db.usable - 35;
		if (len > most) {
			int64_t least = (db.usable - 12) * 32 / 255 - 23;
			local = least + (len - least) % (db.usable - 4);
			if (local > most) local = least;
		}
		if (local > end - p) return false;
		Col c[8];
		row(id, c, columns(p, p + local, c, 8));
	}
	return kind == 13 || walk(right, depth + 1, row);
}

static uint32_t root_page, root_icon;
static bool text_is(const Col *c, const char *s) {
	int i = 0;
	while (i < c->len && s[i] && c->s[i] == (uint8_t)s[i]) i++;
	return c->type == 2 && i == c->len && !s[i];
}
static void schema_row(int64_t id, const Col *c, int n) {
	(void)id;
	if (n < 4 || !text_is(&c[0], "table") || c[3].type != 1) return;
	if (text_is(&c[1], "tbl_appinfo_page")) root_page = (uint32_t)c[3].i;
	if (text_is(&c[1], "tbl_appinfo_icon")) root_icon = (uint32_t)c[3].i;
}
static void page_row(int64_t id, const Col *c, int n) {
	if (n < 2 || c[1].type != 1 || c[1].i < 0 || page_count >= PAGES_MAX) return; // below 0: inside a folder
	pages[page_count].id = (int32_t)id;
	pages[page_count++].no = (int32_t)c[1].i;
}
// Line breaks and runs of spaces become one space
int utf8_to_16(const char *s, int len, uint16_t *text, int most) {
	int out = 0;
	const uint8_t *p = (const uint8_t *)s, *end = p + len;
	bool gap = false;
	while (p < end && out < most) {
		uint32_t ch = *p++;
		int more = ch >= 0xF0 ? 3 : ch >= 0xE0 ? 2 : ch >= 0xC0 ? 1 : 0;
		if (more) ch &= 0x3F >> more;
		while (more-- && p < end && (*p & 0xC0) == 0x80) ch = ch << 6 | (*p++ & 0x3F);
		if (ch <= ' ') { gap = out > 0; continue; }
		if (ch > 0xFFFF) ch = 0x25A1;
		if (gap && out < most - 1) text[out++] = ' ';
		gap = false;
		text[out++] = (uint16_t)ch;
	}
	return out;
}

static void icon_row(int64_t id, const Col *c, int n) {
	(void)id;
	if (n < 4 || c[0].type != 1 || c[1].type != 1 || c[3].type != 2 || c[1].i < 0 || c[1].i >= SLOTS) return;
	if (target->count >= NAMES_MAX) return;
	int page = -1;
	for (int i = 0; i < page_count; i++) if (pages[i].id == c[0].i) page = i;
	if (page < 0) return;
	int index = 0; // the page's place among the others, whatever its number
	for (int i = 0; i < page_count; i++) if (pages[i].no < pages[page].no) index++;
	Name *name = &target->list[target->count];
	name->page = (int16_t)index;
	name->slot = (uint8_t)c[1].i;
	int out = utf8_to_16((const char *)c[3].s, c[3].len, name->text, NAME_MAX);
	name->len = (uint8_t)out;
	if (out) target->count++;
}

bool names_load(Names *n, ReadAt read, void *file) {
	uint8_t h[100];
	n->count = 0;
	target = n;
	page_count = 0;
	root_page = root_icon = 0;
	db.read = read;
	db.file = file;
	db.loaded = 0;
	db.budget = 4000;
	if (read(file, 0, h, 100) != 100 || h[0] != 'S' || h[1] != 'Q' || h[2] != 'L') return false;
	db.size = be(h + 16, 2);
	if (db.size < 512 || db.size > PAGE_MAX || (db.size & (db.size - 1))) return false;
	db.usable = db.size - h[20];
	return walk(1, 0, schema_row) && root_page && root_icon && walk(root_page, 0, page_row) && walk(root_icon, 0, icon_row);
}

const Name *names_find(const Names *n, int page, int slot) {
	for (int i = 0; i < n->count; i++) if (n->list[i].page == page && n->list[i].slot == slot) return &n->list[i];
	return 0;
}

// A guess of a letter's width at 20 px: there is no safe call to measure text before showing it
static float width(uint16_t c) {
	if (c >= 0x1100) return 20.0f;
	if (c == 'i' || c == 'l' || c == 'j' || c == 'I' || c == '.' || c == ',' || c == ':' || c == '\'' || c == '!' || c == '|') return 5.5f;
	if (c == ' ' || c == 'f' || c == 't' || c == 'r' || c == '-' || c == '(' || c == ')') return 7.5f;
	if (c == 'm' || c == 'w' || c == 'M' || c == 'W' || c == '@') return 17.0f;
	if (c >= 'A' && c <= 'Z') return 13.5f;
	return 11.3f;
}
int names_fit(const Name *n, float most, uint16_t *out) {
	float all = 0;
	for (int i = 0; i < n->len; i++) all += width(n->text[i]);
	int len = 0;
	if (all <= most) {
		for (; len < n->len; len++) out[len] = n->text[len];
	} else {
		float w = 3 * 5.5f;
		while (len < n->len && len < NAME_MAX - 3 && w + width(n->text[len]) <= most) { w += width(n->text[len]); out[len] = n->text[len]; len++; }
		while (len && out[len - 1] == ' ') len--;
		for (int i = 0; i < 3; i++) out[len++] = '.';
	}
	return len;
}
