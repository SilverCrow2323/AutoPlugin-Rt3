// Where the icons go. In ur0:shell/db/app.db (what is known of it: psdevwiki, and layout_core.c of PS Vita Recovery Menu, MIT):
//   tbl_appinfo_page  pageId, pageNo: 0, 1, 2... the pages of the home screen, below 0 the insides of the folders
//   tbl_appinfo_icon  pageId, pos (0 to 9), type (0 an app, 5 a folder with its page's number in reserved01), titleId
// What is on page 0 is installed and has no bubble: a guide on GBAtemp hides whole folders there, on consoles.
// Each time everything goes back where it was, and then out again as asked: two changes never pile up.
#include "rla.h"
#include "sql.h"

#define ROWS_MAX PLACES_MAX
#define PAGES_MAX 400
#define HOMES_MAX 10
#define NO_BUBBLES (-100000000) // the number of Sony's page without bubbles, when it has a row
typedef struct { sqlite3_int64 row; uint32_t key; int page, pos, base, base_pos, to, to_pos, inside; char id[ID_SIZE]; uint8_t type, away, lost; } Row;
static Row *rows; // the caller's memory: the home screen's process, where this never runs, has little
static int row_count, homes[HOMES_MAX], home_count, park;
static struct { int id, no; } pages[PAGES_MAX];
static int page_count;

_Static_assert(sizeof(Row) * ROWS_MAX + PLACES_MAX <= ORDER_MEMORY, "more memory");

static uint32_t hash(uint32_t h, const unsigned char *s) {
	while (s && *s) h = (h ^ *s++) * 16777619u;
	return (h ^ 0xFF) * 16777619u;
}
static int number(sqlite3 *db, const char *sql, int none) {
	sqlite3_stmt *s = 0;
	int v = none;
	if (sqlite3_prepare_v2(db, sql, -1, &s, 0) != SQLITE_OK) return none;
	if (sqlite3_step(s) == SQLITE_ROW) v = sqlite3_column_int(s, 0);
	sqlite3_finalize(s);
	return v;
}
static const char *load(sqlite3 *db) {
	sqlite3_stmt *s = 0;
	row_count = page_count = home_count = 0;
	if (sqlite3_prepare_v2(db, "SELECT pageId, pageNo FROM tbl_appinfo_page ORDER BY pageNo", -1, &s, 0) != SQLITE_OK) return "no pages";
	int zero = -1, none = -1, r;
	while ((r = sqlite3_step(s)) == SQLITE_ROW && page_count < PAGES_MAX) {
		int id = sqlite3_column_int(s, 0), no = sqlite3_column_int(s, 1);
		if (no == NO_BUBBLES) none = id;
		if (id == 0) zero = no;
		if (id == 0 && no >= 0) { sqlite3_finalize(s); return "page 0 is in use"; }
		pages[page_count].id = id;
		pages[page_count++].no = no;
		if (no >= 0 && home_count < HOMES_MAX) homes[home_count++] = id;
	}
	sqlite3_finalize(s);
	if (r != SQLITE_DONE) return "too many pages";
	if (!home_count) return "no home page";
	park = zero == -1 && none > 0 ? none : 0;
	if (sqlite3_prepare_v2(db, "SELECT rowid, pageId, pos, type, titleId, command, reserved01 FROM tbl_appinfo_icon ORDER BY pageId, pos", -1, &s, 0) != SQLITE_OK) return "no icons";
	while ((r = sqlite3_step(s)) == SQLITE_ROW && row_count < ROWS_MAX) {
		Row *w = &rows[row_count++];
		w->row = sqlite3_column_int64(s, 0);
		w->page = sqlite3_column_int(s, 1);
		w->pos = sqlite3_column_int(s, 2);
		w->type = (uint8_t)sqlite3_column_int(s, 3);
		const unsigned char *id = sqlite3_column_text(s, 4);
		int n = 0;
		for (; id && id[n] && n < ID_SIZE; n++) if (n < ID_SIZE - 1) w->id[n] = (char)id[n];
		if (n != ID_SIZE - 1) n = 0;
		w->id[n] = 0;
		w->key = hash(hash(2166136261u + w->type, sqlite3_column_text(s, 4)), sqlite3_column_text(s, 5));
		w->inside = 0;
		if (w->type == 5) { // the page of what is in it
			int no = sqlite3_column_int(s, 6);
			for (int i = 0; i < page_count; i++) if (pages[i].no < 0 && pages[i].no != NO_BUBBLES && (pages[i].no == no || pages[i].id == no)) w->inside = pages[i].id;
			w->key = hash(w->key, sqlite3_column_text(s, 6));
		}
		w->away = w->lost = 0;
		w->base = w->to = w->page;
		w->base_pos = w->to_pos = w->pos;
	}
	sqlite3_finalize(s);
	return r != SQLITE_DONE ? "too many icons" : 0;
}
static bool ours(const Row *w) { return w->page == park && w->pos >= PARKED; }
static bool taken(int page, int pos, const Row *but, bool settled) { // settled: only by who has its place already
	for (int i = 0; i < row_count; i++) if (&rows[i] != but && rows[i].base == page && rows[i].base_pos == pos && !(settled && rows[i].lost)) return true;
	return false;
}
static bool page_there(int id) { for (int i = 0; i < page_count; i++) if (pages[i].id == id) return true; return false; }
static bool add_page(sqlite3 *db) { // at the end, with the look of the one before it
	sqlite3_stmt *s = 0;
	if (home_count >= HOMES_MAX || page_count >= PAGES_MAX) return false;
	if (sqlite3_prepare_v2(db, "INSERT INTO tbl_appinfo_page(pageNo,themeFile,bgColor,texWidth,texHeight,imageWidth,imageHeight,reserved01,reserved02,reserved03,reserved04,reserved05) "
		"SELECT ?,themeFile,bgColor,texWidth,texHeight,imageWidth,imageHeight,reserved01,reserved02,reserved03,reserved04,reserved05 FROM tbl_appinfo_page WHERE pageId=?", -1, &s, 0) != SQLITE_OK) return false;
	sqlite3_bind_int64(s, 1, home_count);
	sqlite3_bind_int64(s, 2, homes[home_count - 1]);
	int r = sqlite3_step(s);
	sqlite3_finalize(s);
	if (r != SQLITE_DONE) return false;
	int id = (int)sqlite3_last_insert_rowid(db);
	pages[page_count].id = id;
	pages[page_count++].no = home_count;
	homes[home_count++] = id;
	return true;
}
static bool in_free_slot(sqlite3 *db, Row *w) {
	for (int h = 0; h < home_count || add_page(db); h++)
		for (int k = 0; k < SLOTS; k++) if (!taken(homes[h], k, w, true)) { w->base = homes[h]; w->base_pos = k; w->lost = 0; return true; }
	return false;
}
// 1. Everything where it was before us. What somebody has moved since then stays where it is now
static void put_back(sqlite3 *db, const Places *was) {
	uint8_t *used = (uint8_t *)(rows + ROWS_MAX);
	for (int i = 0; i < PLACES_MAX; i++) used[i] = 0;
	for (int i = 0; i < row_count; i++) {
		Row *w = &rows[i];
		if (ours(w)) { w->lost = 1; w->base = -1; }
		for (uint32_t k = 0; was && k < was->count; k++) {
			const Place *p = &was->list[k];
			if (used[k] || p->key != w->key || p->to_page != w->page || p->to_pos != w->pos) continue;
			used[k] = 1;
			w->lost = 1;
			w->base = page_there(p->page) && p->pos >= 0 && p->pos < SLOTS ? p->page : -1;
			w->base_pos = p->pos;
			break;
		}
	}
	for (int i = 0; i < row_count; i++) if (rows[i].lost && rows[i].base >= 0 && !taken(rows[i].base, rows[i].base_pos, &rows[i], true)) rows[i].lost = 0;
	for (int i = 0; i < row_count; i++) if (rows[i].lost && !ours(&rows[i])) in_free_slot(db, &rows[i]); // one of ours can wait: it may stay hidden
}
static int here(int page, bool base) {
	int n = 0;
	for (int i = 0; i < row_count; i++) n += base ? rows[i].base == page : rows[i].to == page && !rows[i].away;
	return n;
}
// 3. The others close ranks, only on the pages that have lost one; a page left empty goes last
static void close_ranks(void) {
	for (int p = 0; p < page_count; p++) {
		bool lost = false;
		for (int i = 0; i < row_count; i++) lost = lost || (rows[i].away && rows[i].base == pages[p].id);
		if (!lost || pages[p].id == park) continue;
		for (int k = 0, next = 0; k < SLOTS; k++)
			for (int i = 0; i < row_count; i++) if (!rows[i].away && rows[i].to == pages[p].id && rows[i].base_pos == k) rows[i].to_pos = next++;
	}
	for (int h = home_count - 2; h >= 0; h--) {
		if (here(homes[h], false) || !here(homes[h], true)) continue;
		for (int k = h; k < home_count - 1; k++)
			for (int i = 0; i < row_count; i++) if (!rows[i].away && rows[i].to == homes[k + 1]) rows[i].to = homes[k];
	}
}
static const char *write_rows(sqlite3 *db) {
	sqlite3_stmt *s = 0;
	if (sqlite3_prepare_v2(db, "UPDATE tbl_appinfo_icon SET pageId=?, pos=? WHERE rowid=?", -1, &s, 0) != SQLITE_OK) return "can't write";
	const char *why = 0;
	for (int turn = 0; turn < 2; turn++) // first all out of the way, so that two are never in one slot
		for (int i = 0; i < row_count && !why; i++) {
			const Row *w = &rows[i];
			if (w->to == w->page && w->to_pos == w->pos) continue;
			sqlite3_bind_int64(s, 1, turn ? w->to : park);
			sqlite3_bind_int64(s, 2, turn ? w->to_pos : 500000 + i);
			sqlite3_bind_int64(s, 3, w->row);
			if (sqlite3_step(s) != SQLITE_DONE) why = "an icon can't be moved";
			sqlite3_reset(s);
		}
	sqlite3_finalize(s);
	return why;
}
#define DOUBLES "SELECT COUNT(*) FROM (SELECT pageId FROM tbl_appinfo_icon GROUP BY pageId, pos HAVING COUNT(*)>1)"
static const char *check(sqlite3 *db, int icons, int apps, int doubles) {
	if (number(db, "SELECT COUNT(*) FROM tbl_appinfo_icon", -1) != icons || number(db, "SELECT COUNT(*) FROM tbl_appinfo_icon WHERE type<>5", -1) != apps) return "an icon is missing";
	if (number(db, DOUBLES, 9999) > doubles) return "two icons in one place";
	if (number(db, "SELECT COUNT(*) FROM tbl_appinfo_icon i JOIN tbl_appinfo_page p ON p.pageId=i.pageId WHERE p.pageNo>=0 AND (i.pos<0 OR i.pos>9)", -1)) return "an icon out of its page";
	if (number(db, "SELECT COUNT(*) FROM tbl_appinfo_icon WHERE pos>=500000", -1)) return "an icon left on the way";
	if (number(db, "SELECT COUNT(*) FROM tbl_appinfo_page WHERE pageNo>=0", -1) != home_count || number(db, "SELECT MAX(pageNo) FROM tbl_appinfo_page", -1) != home_count - 1) return "the pages are not in order";
	if (number(db, "SELECT COUNT(*) FROM tbl_appinfo_icon i JOIN tbl_appinfo_page p ON p.pageId=i.pageId WHERE p.pageNo>=0 AND i.titleId='" SETTINGS_ID "'", 0) < 1 &&
		number(db, "SELECT COUNT(*) FROM tbl_appinfo_icon i JOIN tbl_appinfo_page p ON p.pageId=i.pageId WHERE p.pageNo<0 AND p.pageNo<>-100000000 AND i.titleId='" SETTINGS_ID "'", 0) < 1) return "Settings would be gone";
	return 0;
}
static bool whole(sqlite3 *db) {
	sqlite3_stmt *s = 0;
	bool ok = false;
	if (sqlite3_prepare_v2(db, "PRAGMA integrity_check", -1, &s, 0) != SQLITE_OK) return false;
	if (sqlite3_step(s) == SQLITE_ROW) { const unsigned char *t = sqlite3_column_text(s, 0); ok = t && t[0] == 'o' && t[1] == 'k' && !t[2]; }
	sqlite3_finalize(s);
	return ok;
}
static bool sonys(const Row *w) {
	static const char START[] = "NPXS1", NEVER[] = SETTINGS_ID;
	bool never = true;
	for (int i = 0; i < 5; i++) if (w->id[i] != START[i]) return false;
	for (int i = 0; i < ID_SIZE; i++) never = never && w->id[i] == NEVER[i];
	return w->type == 0 && !never;
}
bool order_apply(sqlite3 *db, const Config *c, const Places *was, Places *now, Report *r, void *memory) {
	*r = (Report){0};
	rows = memory;
	if (!whole(db)) { r->why = "the database is damaged"; return false; }
	if (sqlite3_exec(db, "BEGIN", 0, 0, 0) != SQLITE_OK) { r->why = "can't begin"; return false; }
	int icons, apps = 0, doubles, slot = PARKED;
	if ((r->why = load(db))) goto no;
	icons = row_count;
	doubles = number(db, DOUBLES, 0);
	for (int i = 0; i < row_count; i++) apps += rows[i].type != 5;
	put_back(db, was);
	// 2. Out those to be hidden
	for (int i = 0; i < row_count; i++) {
		Row *w = &rows[i];
		w->away = c->on && sonys(w) && config_hidden(c, w->id) && (w->base != park || ours(w)); // what Sony itself shows nowhere is let be
		if (w->away && w->lost && w->base < 0) w->base_pos = 0; // hidden, and nobody knows from where: a free slot when it comes back
		if (!w->away && w->lost && !in_free_slot(db, w)) { w->away = 1; r->left++; }
	}
	for (int i = 0; i < row_count; i++) { // a folder with nothing left in it goes with them
		Row *w = &rows[i];
		if (w->type != 5 || !w->inside || w->base == park) continue;
		int all = 0, gone = 0;
		for (int k = 0; k < row_count; k++) if (rows[k].base == w->inside) { all++; gone += rows[k].away; }
		if (all && all == gone) w->away = 1;
	}
	for (int i = 0; i < row_count; i++) {
		Row *w = &rows[i];
		if (!w->away) { w->to = w->base; w->to_pos = w->base_pos; continue; }
		if (ours(w)) { w->to = w->page; w->to_pos = w->pos; }
	}
	for (int i = 0; i < row_count; i++) {
		Row *w = &rows[i];
		if (!w->away || ours(w)) continue;
		for (bool busy = true; busy;) { busy = false; for (int k = 0; k < row_count; k++) if (rows[k].page == park && rows[k].pos == slot) busy = true; if (busy) slot++; }
		w->to = park;
		w->to_pos = slot++;
	}
	if (c->mode == MODE_GROUP) close_ranks();
	now->magic = PLACES_MAGIC;
	now->count = 0;
	for (int i = 0; i < row_count; i++) {
		Row *w = &rows[i];
		if (w->to != w->page || w->to_pos != w->pos) r->changed++;
		if (w->type == 0 && w->away) r->hidden++;
		if (w->type == 0 && !w->away && ours(w)) r->back++;
		if (w->to == w->base && w->to_pos == w->base_pos) continue;
		if (!w->away) r->moved++;
		now->list[now->count++] = (Place){w->key, w->base, w->base_pos, w->to, w->to_pos};
	}
	if ((r->why = write_rows(db)) || (r->why = check(db, icons, apps, doubles))) goto no;
	if (sqlite3_exec(db, "COMMIT", 0, 0, 0) != SQLITE_OK) { r->why = "can't finish"; goto no; }
	if (!whole(db)) { r->why = "the new one is damaged"; return false; }
	return true;
no:
	sqlite3_exec(db, "ROLLBACK", 0, 0, 0);
	return false;
}
