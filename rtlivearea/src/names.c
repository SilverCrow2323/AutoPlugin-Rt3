// The names of the bubbles, from the home screen's database (ur0:shell/db/app.db, SQLite 3).
// Read only, straight from the file format: https://www.sqlite.org/fileformat2.html
//   tbl_appinfo_page: pageId (the row id), pageNo, ...
//   tbl_appinfo_icon: pageId, pos, iconPath, title, type, command, titleId, ...
// Pages below 0 are the insides of folders; what is on HIDDEN_PAGE is installed but has no bubble.
#include "rla.h"

#define PAGE_MAX 8192
#define CELLS_LIMIT 2000
#define PAGES_MAX 200
#define HIDDEN_PAGE -100000000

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
	if (n < 2 || c[1].type != 1 || c[1].i <= HIDDEN_PAGE || page_count >= PAGES_MAX) return;
	pages[page_count].id = (int32_t)id;
	pages[page_count++].no = (int32_t)c[1].i;
}
void name_icon(const Names *n, const Name *name, char *out, int size) {
	const char *parts[3] = {"ur0:appmeta/", name->id, "/icon0.png"};
	int o = 0;
	if (name->path) { parts[0] = n->paths + name->path; parts[1] = parts[2] = ""; }
	for (int i = 0; i < 3; i++) for (const char *s = parts[i]; *s && o < size - 1; s++) out[o++] = *s;
	out[o] = 0;
}
int utf16_to_8(const uint16_t *s, int len, char *out, int size) {
	int o = 0;
	for (int i = 0; i < len && o + 4 <= size; i++) {
		uint16_t c = s[i];
		if (c < 0x80) out[o++] = (char)c;
		else {
			if (c < 0x800) out[o++] = (char)(0xC0 | c >> 6);
			else { out[o++] = (char)(0xE0 | c >> 12); out[o++] = (char)(0x80 | (c >> 6 & 63)); }
			out[o++] = (char)(0x80 | (c & 63));
		}
	}
	out[o] = 0;
	return o;
}
int names_apps(const Names *n, const Config *c, uint16_t *order, int most) {
	int count = 0;
	for (int i = 0; i < n->count && count < most; i++) {
		const Name *a = &n->list[i];
		if (!a->id[0] || config_hidden(c, a->id)) continue;
		int key = (a->page < 0 ? 30000 : a->page * 16) + a->slot, at = count++; // what is in folders comes last
		for (; at; at--) {
			const Name *b = &n->list[order[at - 1]];
			if ((b->page < 0 ? 30000 : b->page * 16) + b->slot <= key) break;
			order[at] = order[at - 1];
		}
		order[at] = (uint16_t)i;
	}
	return count;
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
	if (n < 4 || c[0].type != 1 || c[1].type != 1 || c[3].type != 2 || c[1].i < 0) return;
	if (target->count >= NAMES_MAX) return;
	int page = -1;
	for (int i = 0; i < page_count; i++) if (pages[i].id == c[0].i) page = i;
	if (page < 0) return;
	bool inside = pages[page].no < 0, app = n >= 7 && c[6].type == 2 && c[6].len == ID_SIZE - 1 && ((c[4].type == 1 && c[4].i == 0) || text_is(&c[4], "0"));
	if (inside ? !app : c[1].i >= SLOTS) return;
	int index = 0; // the page's place among the others, whatever its number
	for (int i = 0; i < page_count; i++) if (pages[i].no >= 0 && pages[i].no < pages[page].no) index++;
	Name *name = &target->list[target->count];
	name->page = (int16_t)(inside ? -1 : index);
	name->slot = (uint8_t)c[1].i;
	for (int i = 0; i < ID_SIZE; i++) name->id[i] = app && i < ID_SIZE - 1 ? (char)c[6].s[i] : 0;
	name->path = 0;
	if (app && c[2].type == 2 && c[2].len > 0) { // kept only when it isn't the usual one
		char usual[64];
		name_icon(target, name, usual, sizeof usual);
		if (!text_is(&c[2], usual) && c[2].len < 63 && target->path_end + c[2].len + 1 < PATHS_SIZE) {
			name->path = (uint16_t)target->path_end;
			for (int i = 0; i < c[2].len; i++) target->paths[target->path_end++] = (char)c[2].s[i];
			target->paths[target->path_end++] = 0;
		}
	}
	int out = utf8_to_16((const char *)c[3].s, c[3].len, name->text, NAME_MAX);
	name->len = (uint8_t)out;
	if (out) target->count++;
}

bool names_load(Names *n, ReadAt read, void *file) {
	uint8_t h[100];
	n->count = 0;
	n->path_end = 1;
	n->paths[0] = 0;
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
float text_width(uint16_t c) {
	if (c >= 0x1100) return 20.0f;
	if (c == 'i' || c == 'l' || c == 'j' || c == 'I' || c == '.' || c == ',' || c == ':' || c == '\'' || c == '!' || c == '|') return 5.5f;
	if (c == ' ' || c == 'f' || c == 't' || c == 'r' || c == '-' || c == '(' || c == ')') return 7.5f;
	if (c == 'm' || c == 'w' || c == 'M' || c == 'W' || c == '@') return 17.0f;
	if (c >= 'A' && c <= 'Z') return 13.5f;
	return 11.3f;
}
int names_fit(const Name *n, float most, uint16_t *out) {
	float all = 0;
	for (int i = 0; i < n->len; i++) all += text_width(n->text[i]);
	int len = 0;
	if (all <= most) {
		for (; len < n->len; len++) out[len] = n->text[len];
	} else {
		float w = 3 * 5.5f;
		while (len < n->len && len < NAME_MAX - 3 && w + text_width(n->text[len]) <= most) { w += text_width(n->text[len]); out[len] = n->text[len]; len++; }
		while (len && out[len - 1] == ' ') len--;
		for (int i = 0; i < 3; i++) out[len++] = '.';
	}
	return len;
}

// Which channel an app belongs to: Sony's by their id, games by theirs, the others by a word in the name
static bool has_word(const Name *a, const char *w) {
	for (int i = 0; i < a->len; i++) {
		int k = 0;
		while (w[k] && i + k < a->len && (a->text[i + k] >= 'A' && a->text[i + k] <= 'Z' ? a->text[i + k] + 32 : a->text[i + k]) == (uint8_t)w[k]) k++;
		if (!w[k]) return true;
	}
	return false;
}
int name_group(const Name *a) {
	static const struct { const char *id; uint8_t group; } SONY[] = {{"10009", GROUP_MUSIC}, {"10010", GROUP_VIDEO}, {"10004", GROUP_PHOTO}, {"10007", GROUP_GAMES}, {"10000", GROUP_NET},
		{"10001", GROUP_NET}, {"10002", GROUP_NET}, {"10003", GROUP_NET}, {"10006", GROUP_NET}, {"10014", GROUP_NET}, {"10072", GROUP_NET}, {"10012", GROUP_NET}, {"10098", GROUP_NET}};
	static const struct { const char *word; uint8_t group; } WORDS[] = {{"youtube", GROUP_VIDEO}, {"netflix", GROUP_VIDEO}, {"crunchyroll", GROUP_VIDEO}, {"infinity", GROUP_VIDEO}, {"twitch", GROUP_VIDEO}, {"hulu", GROUP_VIDEO},
		{"video", GROUP_VIDEO}, {"movie", GROUP_VIDEO}, {"media center", GROUP_VIDEO}, {"kodi", GROUP_VIDEO}, {"plex", GROUP_VIDEO}, {"anime", GROUP_VIDEO}, {"music", GROUP_MUSIC}, {"elevenmpv", GROUP_MUSIC}, {"spotify", GROUP_MUSIC},
		{"radio", GROUP_MUSIC}, {"photo", GROUP_PHOTO}, {"album", GROUP_PHOTO}, {"comic", GROUP_PHOTO}, {"manga", GROUP_PHOTO}, {"twitter", GROUP_NET}, {"livetweet", GROUP_NET}, {"facebook", GROUP_NET}, {"skype", GROUP_NET},
		{"browser", GROUP_NET}, {"moonlight", GROUP_NET}, {"pkgj", GROUP_NET}, {"vitadb", GROUP_NET}, {"downloader", GROUP_NET}, {"vitashell", GROUP_SYSTEM}, {"autoplugin", GROUP_SYSTEM}, {"henkaku", GROUP_SYSTEM}, {"molecular", GROUP_SYSTEM},
		{"registry", GROUP_SYSTEM}, {"savemgr", GROUP_SYSTEM}, {"save manager", GROUP_SYSTEM}, {"identity", GROUP_SYSTEM}};
	const char *d = a->id;
	if (d[0] == 'N' && d[1] == 'P' && d[2] == 'X' && d[3] == 'S') {
		for (unsigned i = 0; i < sizeof SONY / sizeof *SONY; i++) { int k = 0; while (k < 5 && SONY[i].id[k] == d[4 + k]) k++; if (k == 5) return SONY[i].group; }
		return GROUP_SYSTEM;
	}
	bool pcs = d[0] == 'P' && d[1] == 'C' && d[2] == 'S';
	for (unsigned i = 0; i < sizeof WORDS / sizeof *WORDS; i++) {
		if (pcs && WORDS[i].group != GROUP_VIDEO && WORDS[i].group != GROUP_NET) continue; // a game can have any word in its name
		if (pcs && WORDS[i].word[0] == 'v') continue;
		if (has_word(a, WORDS[i].word)) return WORDS[i].group;
	}
	if (pcs) return GROUP_GAMES;
	static const char *const PSP[] = {"ULU", "ULE", "ULJ", "ULK", "ULA", "UCU", "UCE", "UCJ", "UCA", "UCK", "NPU", "NPE", "NPJ", "NPH", "NPK", "SLU", "SLE", "SLP", "SCU", "SCE", "SCP"};
	for (unsigned i = 0; i < sizeof PSP / sizeof *PSP; i++) if (d[0] == PSP[i][0] && d[1] == PSP[i][1] && d[2] == PSP[i][2] && d[4] >= '0' && d[4] <= '9') return GROUP_GAMES;
	return GROUP_HOMEBREW;
}
