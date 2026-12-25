// Two whole home screens of our own.
// VitaFlix: rows of apps under a large picture of the chosen one, with its name, version and description.
// PS2 BBN: channels, as on the PlayStation BB Navigator, and in each one its apps, one in front of the others.
// OSDPS2: two words to begin with, then memories, a card or a disk for each kind of app, then what is in one. After the
// menu a PS2 shows without a disc; the drawings are ours.
// Icons are tiles.c's, what is behind is back.c's; the texts and the small pictures are here.
#include "home.h"

#define PLANES 14
#define LEFTS 14
#define CENTRES 8
#define TEXTS (LEFTS + CENTRES)
#define ROWS (GROUP_COUNT + 1)
#define ROW_MOST 160

static Widget *layer;
static bool failed, fresh = true, ok_was = true, back_was = true, used_buttons = true;
static uint32_t plane_key[PLANES], text_key[TEXTS], pad_was;
static bool lit[PLANES + TEXTS];
static int plane_n, left_n, centre_n, rest, budget;
static float shown;
static uint8_t png[TILE_FILE];
// The apps in rows, or channels: indices of names
static uint16_t list[ROWS][ROW_MOST];
static int count[ROWS], kind[ROWS], rows, total_was = -1;
static uint32_t gen_was, order_sum;
static int row, col[ROWS]; // VitaFlix: which row and where in it. PS2 BBN: which channel and where in it
static float row_at, col_at[ROWS];
static bool inside;        // PS2 BBN: in a channel
static float enter;        // 0 the channels, 1 inside one
static bool osd;           // OSDPS2
static int osd_page, osd_word;      // 0 the two words, 1 the memories, 2 what is in one; which word
static float osd_at;                // where the pages are, going from one to the other
static int osd_clock[2];
static int still;          // how long the same app has been chosen
static struct { bool down, moved, dead; float x, y, x0, y0; int frames; } finger;

void show_forget(void) {
	layer = 0;
	failed = false;
	shown = 0;
	fresh = true;
	finger.down = false;
	total_was = -1;
	inside = false;
	enter = 0;
	osd_page = osd_word = 0;
	osd_at = 0;
	for (int i = 0; i < PLANES; i++) plane_key[i] = 0;
	for (int i = 0; i < TEXTS; i++) text_key[i] = 0;
}
static const char *say(const char *en, const char *it) { return text_language ? it : en; }
static uint32_t sum(const char *s) { uint32_t h = 2166136261u; while (*s) h = (h ^ (uint8_t)*s++) * 16777619u; return h | 1; }
static char *join(char *o, const char *s) { while (*s) *o++ = *s++; *o = 0; return o; }

static Widget *ready(Widget *holder, bool make) {
	Widget *l = kid(holder, SHOW_LAYER);
	if (l || !make || failed) return l;
	for (int i = 0; i < PLANES; i++) plane_key[i] = 0;
	for (int i = 0; i < TEXTS; i++) text_key[i] = 0;
	l = w_new(holder, "plane", SHOW_LAYER, STYLE_PLANE);
	if (!l) { failed = true; log_line("no layer for the style\n"); return 0; }
	w_set_size(l, 0, 0);
	w_set_pos(l, 0, 0);
	w_set_alpha(l, 0);
	w_ghost(l, true);
	for (int i = 0; i < PLANES + TEXTS; i++) {
		Widget *t = w_new(l, i < PLANES ? "plane" : "text", SHOW_ID + (uint32_t)i, i < PLANES ? STYLE_PLANE : i < PLANES + LEFTS ? STYLE_LEFT : STYLE_CENTRE);
		if (!t) { failed = true; log_line("no piece %d for the style\n", i); return l; }
		w_set_alpha(t, 0);
		w_ghost(t, true);
	}
	return l;
}

// ---- drawing ----
typedef struct { float r, g, b; } Ink;
static const Ink WHITE = {1, 1, 1};
static Widget *next_plane(uint32_t key, bool *write) {
	if (plane_n >= PLANES) return 0;
	int i = plane_n++;
	lit[i] = true;
	*write = plane_key[i] != key;
	return kid(layer, SHOW_ID + (uint32_t)i);
}
static void show(Widget *p, float x, float y, float w, float h, Ink c, float a) { w_set_size(p, w, h); w_set_color(p, c.r, c.g, c.b, 1); place_text(p, x, y, 1, a); }
static void glyph(int g, float x, float y, float side, Ink c, float a) {
	bool write;
	Widget *p = next_plane((uint32_t)g + 2, &write);
	if (!p) return;
	if (write) { if (dress_in(p, SHAPE_GLYPH, g)) plane_key[plane_n - 1] = (uint32_t)g + 2; else { put_alpha(p, 0); return; } }
	show(p, x, y, side, side, c, a);
}
static void box(Widget *p, uint32_t *made, float x, float y, float w, float h, float radius, Ink c, float a) {
	bool even = absf(w - h) < 1;
	if (radius <= 1 || (even && radius > 6)) { // the shapes that are there already, as large as they are asked for
		int shape = radius <= 1 ? SHAPE_DOT : radius > w * 0.42f ? SHAPE_DISC : SHAPE_PLATE;
		if (*made != (uint32_t)shape + 1 && dress_in(p, shape, 0)) *made = (uint32_t)shape + 1;
		show(p, x, y, w, h, c, *made ? a : 0);
		return;
	}
	int k = 1;
	while ((w / (float)k) * (h / (float)k) > 2500.0f || w / (float)k > 250) k++;
	int pw = (int)(w / (float)k), ph = (int)(h / (float)k);
	pw = pw < 2 ? 2 : pw; ph = ph < 2 ? 2 : ph;
	uint32_t key = (uint32_t)pw << 16 | (uint32_t)ph << 6 | (uint32_t)(radius / 2) << 1 | 1u << 31;
	if (*made != key && radius > 1) {
		static const uint8_t W4[4] = {255, 255, 255, 255};
		int size = image_panel(pw, ph, radius / (float)k, W4, png);
		if (size && (w_reuse(p, key) || w_keep(p, key, png, size))) *made = key;
	}
	show(p, x, y, w, h, c, *made == key ? a : 0);
}
static void plate(float x, float y, float w, float h, float radius, Ink c, float a) { // over the icons
	bool write;
	Widget *p = next_plane(0, &write);
	if (p) box(p, &plane_key[plane_n - 1], x, y, w, h, radius, c, a);
}
static uint32_t under_key[PANELS];
static bool under_lit[PANELS];
static void under(int k, float x, float y, float w, float h, float radius, Ink c, float a, float ox, float oy) { // under them
	Widget *p = panel(k);
	if (!p) return;
	under_lit[k] = true;
	box(p, &under_key[k], x + ox, y + oy, w, h, radius, c, a);
}
static void write(bool left, uint32_t key, const uint16_t *s, int n, float x, float y, float scale, float width, Ink c, float a) {
	int i = left ? left_n++ : LEFTS + centre_n++;
	Widget *t = kid(layer, SHOW_ID + PLANES + (uint32_t)i);
	if (!t) return;
	key = (key ^ (uint32_t)(width / scale)) * 16777619u | 1;
	if (text_key[i] != key) {
		if (budget <= 0) { put_alpha(t, 0); lit[PLANES + i] = true; return; }
		budget--;
		w_set_size(t, width / scale + (left ? 60.0f : 120.0f), left ? TALL_LEFT : TALL_CENTRE);
		w_set_text(t, s, n);
		w_font(t, text_font, n);
		text_key[i] = key;
	}
	w_set_color(t, c.r, c.g, c.b, 1);
	lit[PLANES + i] = true;
	float wide = width / scale + (left ? 60.0f : 120.0f);
	place_text(t, left ? x + (wide / 2 - 20.0f) * scale : x, y, scale, a);
}
#define LINE 120
static void words(bool left, const char *s, float x, float y, float scale, float width, Ink c, float a) {
	if (!s[0] || (left ? left_n >= LEFTS : centre_n >= CENTRES)) return;
	Name n;
	uint16_t t[LINE + 8], cut[NAME_MAX + 4];
	int len = 0;
	while (s[len]) len++;
	len = utf8_to_16(s, len, t, LINE);
	if (len <= NAME_MAX) {
		n.len = (uint8_t)len;
		for (int i = 0; i < len; i++) n.text[i] = t[i];
		len = names_fit(&n, width / scale / (left ? 1.08f : 1.4f), cut);
		cut[len] = 0;
		write(left, sum(s), cut, len, x, y, scale, width, c, a);
	} else { t[len] = 0; write(left, sum(s), t, len, x, y, scale, width, c, a); }
}
static void name_words(bool left, const Name *n, float x, float y, float scale, float width, Ink c, float a) {
	if (left ? left_n >= LEFTS : centre_n >= CENTRES) return;
	uint16_t cut[NAME_MAX + 4];
	int len = names_fit(n, width / scale / (left ? 1.08f : 1.4f), cut);
	uint32_t key = 2166136261u;
	for (int i = 0; i < len; i++) key = (key ^ cut[i]) * 16777619u;
	cut[len] = 0;
	write(left, key, cut, len, x, y, scale, width, c, a);
}
static void lines(const char *s, float x, float y, float step, float scale, float width, int most, Ink c, float a) { // broken between words
	static uint16_t t[660];
	int len = 0;
	while (s[len]) len++;
	len = utf8_to_16(s, len, t, 640);
	for (int p = 0, k = 0; p < len && k < most && left_n < LEFTS; k++) {
		float w = 0, room = width / scale / 1.05f;
		int e = p, space = -1;
		while (e < len && e - p < LINE && (w += text_width(t[e])) <= room) { if (t[e] == ' ') space = e; e++; }
		bool more = e < len;
		if (more && space > p) e = space;
		uint16_t l[LINE + 8];
		int n = 0;
		uint32_t key = 2166136261u;
		for (int i = p; i < e; i++) { l[n++] = t[i]; key = (key ^ t[i]) * 16777619u; }
		if (more && k == most - 1) for (int i = 0; i < 3; i++) l[n++] = '.';
		l[n] = 0;
		write(true, key, l, n, x, y - step * (float)k, scale, width, c, a);
		p = e > p ? e : p + 1;
		while (p < len && t[p] == ' ') p++;
	}
}

// ---- what is in the rows ----
static const uint8_t PICTURE[GROUP_COUNT] = {G_PAD, G_BOX, G_FILM, G_NOTE, G_CAMERA, G_GLOBE, G_TOOLS};
static const char *group_name(int g, bool channel) {
	static const char *const ROW[2][GROUP_COUNT] = {{"Games", "Homebrew", "Films and video", "Music", "Photos and comics", "Internet", "System"}, {"Giochi", "Homebrew", "Film e video", "Musica", "Foto e fumetti", "Internet", "Sistema"}};
	static const char *const CHANNEL[2][GROUP_COUNT] = {{"Game Channel", "Homebrew Channel", "Movie Channel", "Music Channel", "Photo Channel", "Internet Channel", "System"},
		{"Canale Giochi", "Canale Homebrew", "Canale Film", "Canale Musica", "Canale Foto", "Canale Internet", "Sistema"}};
	return (channel ? CHANNEL : ROW)[text_language ? 1 : 0][g];
}
static const char *group_about(int g) {
	static const char *const T[2][GROUP_COUNT] = {{"PS Vita, PSP and PlayStation games", "What the community has made", "To watch something", "To listen to something", "Your photos, and something to read", "Browser, store, friends and downloads", "Settings and tools"},
		{"Giochi PS Vita, PSP e PlayStation", "Quello che ha fatto la comunità", "Per guardare qualcosa", "Per ascoltare qualcosa", "Le tue foto, e qualcosa da leggere", "Browser, store, amici e download", "Impostazioni e strumenti"}};
	return T[text_language ? 1 : 0][g];
}
static void arrange(const Config *c, const Names *names, uint32_t gen, bool flix) {
	const uint16_t *apps;
	int total = desk_apps(c, names, gen, &apps);
	uint32_t s = 2166136261u;
	for (int i = 0; i < total; i++) s = (s ^ apps[i]) * 16777619u;
	const Name *lately[8];
	int recent = flix ? launcher_recent(names, gen, lately, 8) : 0;
	for (int i = 0; i < recent; i++) s = (s ^ (uint32_t)(lately[i] - names->list)) * 16777619u;
	if (total == total_was && gen == gen_was && s == order_sum) return;
	bool first = total_was < 0;
	int kind_was[ROWS], col_was[ROWS], rows_was = first ? 0 : rows, chosen_was = first ? 0 : kind[row];
	for (int r = 0; r < rows_was; r++) { kind_was[r] = kind[r]; col_was[r] = col[r]; }
	total_was = total; gen_was = gen; order_sum = s;
	rows = 0;
	if (recent) {
		kind[0] = -1;
		count[0] = 0;
		for (int i = 0; i < recent; i++) list[0][count[0]++] = (uint16_t)(lately[i] - names->list);
		rows = 1;
	}
	for (int g = 0; g < GROUP_COUNT; g++) {
		int n = 0;
		for (int i = 0; i < total && n < ROW_MOST; i++) if (name_group(&names->list[apps[i]]) == g) list[rows][n++] = apps[i];
		if (!n) continue;
		kind[rows] = g;
		count[rows++] = n;
	}
	for (int r = 0; r < ROWS; r++) {
		if (first) { col[r] = 0; col_at[r] = 0; }
		else if (r < rows) { // a row may have come or gone above: each keeps its own place
			col[r] = 0;
			for (int k = 0; k < rows_was; k++) if (kind_was[k] == kind[r]) col[r] = col_was[k];
			col_at[r] = 0;
		}
		if (r < rows && col[r] >= count[r]) col[r] = count[r] - 1;
	}
	if (first) { row = 0; row_at = 0; }
	else for (int r = 0; r < rows; r++) if (kind[r] == chosen_was) { row_at += (float)(r - row); row = r; break; }
	if (row >= rows) row = rows ? rows - 1 : 0;
}
static const Name *chosen(const Names *names) { return rows ? &names->list[list[row][col[row]]] : 0; }
static void open_app(const Name *n) {
	if (!n || rest) return;
	for (int i = 0; i < ID_SIZE; i++) home_open[i] = n->id[i];
	launcher_opened(n->id);
	rest = 90;
}
static float glide(float at, float to, float k) { at += (to - at) * k; return absf(to - at) < 0.003f ? to : at; }

// ---- what is known of the chosen app ----
static bool same_id(const char *a, const char *b) { for (int i = 0; i < ID_SIZE - 1; i++) if (a[i] != b[i]) return false; return true; }
static const Info *info_of(const Name *n, bool art, uint8_t dark) { // asked for when the choice has come to rest
	static char last[ID_SIZE];
	if (!n) return 0;
	if (!same_id(last, n->id)) { for (int i = 0; i < ID_SIZE; i++) last[i] = n->id[i]; still = 0; } else still++;
	if (card.state == JOB_DONE && same_id(card.id, n->id) && (!art || card.art)) return &card.info;
	if (still > 12 && card.state != JOB_ASKED) {
		for (int i = 0; i < ID_SIZE; i++) card.id[i] = n->id[i];
		card.art = art;
		card.has_art = false;
		card.back[0] = card.back[1] = card.back[2] = dark;
		__sync_synchronize();
		card.state = JOB_ASKED;
	}
	return 0;
}
static void about(const Name *n, const Info *i, char *out) { // Game  -  1.02  -  2013  -  PCSE00001
	const char *d = n->id, *what;
	int g = name_group(n);
	bool pcs = d[0] == 'P' && d[1] == 'C' && d[2] == 'S', sony = d[0] == 'N' && d[1] == 'P' && d[2] == 'X' && d[3] == 'S';
	what = sony ? say("Sony's app", "App di Sony") : pcs ? (g == GROUP_GAMES ? say("PS Vita game", "Gioco PS Vita") : say("Official app", "App ufficiale")) : g == GROUP_GAMES ? say("PSP or PlayStation game", "Gioco PSP o PlayStation") : "Homebrew";
	char *o = join(out, i && i->line[0] ? i->line : what);
	if (i && i->version[0]) o = join(join(o, " · v"), i->version);
	if (i && i->year[0]) o = join(join(o, " · "), i->year);
	join(join(o, " · "), d);
}

// ---- VitaFlix ----
static const Ink ACCENT[5] = {{0.90f, 0.08f, 0.13f}, {0.10f, 0.55f, 0.95f}, {0.10f, 0.75f, 0.45f}, {0.98f, 0.65f, 0.10f}, {0.72f, 0.30f, 0.95f}};
static const float CARD[3] = {96, 112, 128};
static float card_x(const Config *c, int r, int i) { float w = CARD[c->f_size] + 12; return -440.0f + CARD[c->f_size] / 2 + w * ((float)i - col_at[r]); }
static float row_y(const Config *c, int r) { return -56.0f - (CARD[c->f_size] + 40.0f) * ((float)r - row_at); } // of its title
static void flix_draw(const Config *c, const Names *names, float ox, float oy) {
	const Ink red = ACCENT[c->f_accent], grey = {0.72f, 0.72f, 0.72f};
	const Name *n = chosen(names);
	const Info *i = info_of(n, c->f_art, 20);
	static float art;
	bool there = c->f_art && n && back_art(n->id, 212, 82, 536, 348, shown * art);
	art = glide(there ? art : 0, there ? 1 : 0, 0.1f);
	if (!c->f_art) back_art(0, 0, 0, 1, 1, 0);
	words(true, "VITAFLIX", -440, 226, 1.15f, 200, red, 1);
	if (n) {
		char a[160];
		name_words(true, n, -440, 172, 1.75f, 620, WHITE, 1);
		about(n, i, a);
		words(true, a, -440, 130, 0.85f, 600, grey, 1);
		if (c->f_info) {
			const char *t = i && i->text[0] ? i->text : i ? say("No description yet: download them from Settings, Theme and Background, Home Screen, Downloads.", "Ancora nessuna descrizione: scaricale da Impostazioni, Tema e sfondo, Schermata principale, Scaricamenti.") : "";
			lines(t, -440, 98, 25, 0.86f, 500, 4, i && i->text[0] ? WHITE : grey, 0.92f);
		}
		plate(-376, -14, 128, 36, 6, WHITE, 1);
		glyph(G_PLAY, -414, -14, 24, (Ink){0, 0, 0}, 1);
		words(true, say("Play", "Avvia"), -392, -14, 0.95f, 90, (Ink){0, 0, 0}, 1);
	}
	float side = CARD[c->f_size];
	for (int r = 0; r < rows; r++) {
		float y = row_y(c, r), a = y > -50 ? 1 - (y + 50) / 60 : 1;
		if (a <= 0.02f || y < -262) continue;
		words(true, kind[r] < 0 ? say("Opened lately", "Continua") : group_name(kind[r], false), -440, y, 0.95f, 400, r == row ? WHITE : grey, a);
		int first = (int)col_at[r] - 1;
		for (int k = first < 0 ? 0 : first; k < count[r]; k++) {
			float x = card_x(c, r, k), top = y - 18 - side / 2;
			if (x < -480 - side / 2) continue;
			if (x > 480 + side / 2) break;
			bool on = r == row && k == col[r];
			float s = side / 124.0f * (on ? 1.08f : 1), dim = a * (r == row ? 1 : 0.55f);
			if (on) under(0, x, top, side * 1.08f + 8, side * 1.08f + 8, 1, WHITE, a * shown, ox, oy);
			if (!tile_show(-1, names, &names->list[list[r][k]], SHAPE_SQUARE, ox + x, oy + top, s, dim * shown) && r == row) under(1 + (k - (first < 0 ? 0 : first)) % 10, x, top, side, side, 1, (Ink){0.16f, 0.16f, 0.17f}, a * shown, ox, oy);
		}
	}
}

// ---- PS2 BBN ----
static float channel_far(int r) { // round and round, when they are enough to fill the screen
	float d = (float)r - row_at, n = (float)rows;
	if (rows > 5) { if (d > n / 2) d -= n; if (d < -n / 2) d += n; }
	return d;
}
static float channel_y(float d) { return -72.0f * d; }
static float channel_x(float d) { return -330.0f - 8.0f * d * d; } // along a curve
static void bbn_draw(const Config *c, const Names *names, float ox, float oy) {
	const Ink soft = {0.78f, 0.88f, 1}, glow = {0.55f, 0.78f, 1};
	float out = 1 - enter * 2, in = enter * 2 - 1; // one leaves before the other comes
	out = out < 0 ? 0 : out; in = in < 0 ? 0 : in;
	char a[200], *o;
	if (out > 0 && rows) {
		words(true, "BB Navigator", -440, 226, 0.95f, 300, soft, out * 0.8f);
		for (int r = 0; r < rows; r++) {
			float d = channel_far(r), m = absf(d), fade = m > 2.6f ? 0 : (1 - m * 0.3f) * out;
			if (fade <= 0) continue;
			float x = channel_x(d) - (1 - out) * 80, y = channel_y(d), big = m < 1 ? 1 - m : 0;
			int slot = r % 7;
			under(slot, x, y, 52 + 30 * big, 52 + 30 * big, 26 + 15 * big, glow, fade * shown * (0.22f + 0.5f * big), ox, oy);
			glyph(PICTURE[kind[r]], x, y, 28 + 18 * big, WHITE, fade);
			words(true, group_name(kind[r], true), x + 50 + 14 * big, y, 1.0f + 0.7f * big, 420, m < 0.5f ? WHITE : soft, fade);
		}
		int g = row;
		words(false, group_about(kind[g]), 250, -120, 0.8f, 440, soft, out);
		o = digits(a, count[g], 1);
		join(o, count[g] == 1 ? say(" title", " titolo") : say(" titles", " titoli"));
		words(false, a, 250, -156, 0.75f, 300, soft, out * 0.8f);
		for (int k = 0; k < 3 && k < count[g]; k++) { // the first ones, one behind the other
			static const float X[3] = {0, 105, -105}, S[3] = {1.15f, 0.8f, 0.8f};
			int which = (col[g] + k) % count[g];
			tile_show(-1, names, &names->list[list[g][which]], SHAPE_SQUARE, ox + 250 + X[k], oy + 10, S[k], shown * out * (k ? 0.45f : 0.95f));
		}
	}
	if (in > 0 && rows) {
		const Name *n = chosen(names);
		int g = row;
		glyph(PICTURE[kind[g]], -424, 224, 30, WHITE, in);
		words(true, group_name(kind[g], true), -396, 224, 1.05f, 420, WHITE, in);
		o = digits(a, col[g] + 1, 1);
		digits(join(o, " / "), count[g], 1);
		words(false, a, 420, 224, 0.75f, 110, soft, in);
		under(7, 0, 202, 920, 2, 1, glow, in * shown * 0.5f, ox, oy);
		under(8, 0, 44, 232, 232, 10, glow, in * shown * 0.35f, ox, oy);
		for (int m = 4; m >= 0; m--) for (int side = m ? -1 : 1; side <= 1; side += 2) { // the farthest first
			static const float X[6] = {0, 196, 310, 392, 452, 500}, S[6] = {1.72f, 0.98f, 0.76f, 0.58f, 0.44f, 0.36f};
			int k = (int)(col_at[g] + 0.5f) + side * m;
			if (k < 0 || k >= count[g]) continue;
			float d = (float)k - col_at[g], q = absf(d);
			if (q > 4.9f) continue;
			int b = (int)q;
			float t = q - (float)b, x = X[b] + (X[b + 1] - X[b]) * t, s = S[b] + (S[b + 1] - S[b]) * t;
			if (!tile_show(-1, names, &names->list[list[g][k]], SHAPE_SQUARE, ox + (d < 0 ? -x : x), oy + 44, s, shown * in * (1 - 0.17f * q)))
				under(9 + (k & 7), d < 0 ? -x : x, 44, 118 * s, 118 * s, 8, glow, shown * in * 0.15f, ox, oy);
		}
		if (n) {
			const Info *i = info_of(n, false, 0);
			name_words(false, n, 0, -108, 1.35f, 840, WHITE, in);
			about(n, i, a);
			words(false, a, 0, -144, 0.72f, 800, soft, in * 0.9f);
			if (c->b_info && i && i->text[0]) lines(i->text, -400, -176, 24, 0.84f, 800, 2, soft, in);
		}
	}
	back_art(0, 0, 0, 1, 1, 0);
	const char *hint = inside ? say("X: start · O: channels · L R: other channel", "X: avvia · O: canali · L R: altro canale") : say("X: enter · Up and down: channel", "X: entra · Su e giù: canale");
	words(false, hint, 0, -238, 0.62f, 800, soft, 0.75f);
}

// ---- OSDPS2 ----
#define OSD_ACROSS 6
#define OSD_DOWN 3
static float osd_x(int k) { return -330.0f + 132.0f * (float)(k % OSD_ACROSS); }
static float osd_y(int k, float scroll) { return 70.0f - 118.0f * ((float)(k / OSD_ACROSS) - scroll); }
static float osd_device_x(int r) { return (float)(r - (rows - 1) / 2.0f) * (rows > 6 ? 126.0f : 142.0f); }
static bool on_disk(int g) { return g == GROUP_HOMEBREW || g == GROUP_NET || g == GROUP_SYSTEM; }
static void osd_draw(const Config *c, const Names *names, float ox, float oy) {
	static const Ink TINT[4] = {{0.45f, 0.62f, 1}, {0.75f, 0.52f, 1}, {0.40f, 0.90f, 0.75f}, {0.80f, 0.83f, 0.90f}};
	static int time;
	const Ink tint = TINT[c->o_color], soft = {0.62f, 0.68f, 0.80f}, body = {0.13f, 0.15f, 0.22f};
	char a[200], *o;
	time++;
	float here[3];
	for (int i = 0; i < 3; i++) { float d = absf(osd_at - (float)i) * 2; here[i] = d > 1 ? 0 : 1 - d; }
	if (here[0] > 0) { // a circle of lights with the time in it, and the two words
		for (int i = 0; i < 12; i++) {
			float turn = (float)i * 0.5236f + (float)time * 0.0035f, near = 0.5f + 0.5f * fsin(turn * 2 + (float)time * 0.02f);
			under(i, -230 + fsin(turn + 1.5708f) * 130, 10 + fsin(turn) * 130, 12 + 8 * near, 12 + 8 * near, 6 + 4 * near, tint, shown * here[0] * (0.25f + 0.5f * near), ox, oy);
		}
		o = digits(a, osd_clock[0], 1);
		digits(join(o, ":"), osd_clock[1], 2);
		words(false, a, -230, 10, 1.5f, 220, WHITE, here[0]);
		for (int i = 0; i < 2; i++) words(true, i ? say("System Configuration", "Configurazione di sistema") : "Browser", 20 + (i == osd_word ? 10.0f : 0), 40.0f - 62.0f * (float)i, i == osd_word ? 1.5f : 1.25f, 430, i == osd_word ? WHITE : soft, here[0] * (i == osd_word ? 1 : 0.6f));
	}
	if (here[1] > 0) { // the memories: upright a card, lying a disk
		words(true, "Browser", -440, 224, 1.05f, 300, WHITE, here[1]);
		for (int r = 0; r < rows; r++) {
			bool on = r == row, disk = on_disk(kind[r]);
			float x = osd_device_x(r), y = 40 + (on ? 8 * fsin((float)time * 0.05f) : 0), big = on ? 1.12f : 0.92f, al = here[1] * shown;
			if (on) under(0, x, y, 124 * big, 128 * big, 14, tint, al * 0.28f, ox, oy);
			under(1 + r, x, y, (disk ? 106.0f : 84.0f) * big, (disk ? 76.0f : 100.0f) * big, 12, on ? (Ink){0.24f, 0.28f, 0.40f} : body, al, ox, oy);
			under(8 + r, x, y + (disk ? 0 : 8.0f) * big, (disk ? 70.0f : 60.0f) * big, (disk ? 52.0f : 54.0f) * big, 8, tint, al * (on ? 0.55f : 0.28f), ox, oy);
			glyph(PICTURE[kind[r]], x, y + (disk ? 0 : 8.0f) * big, 34 * big, WHITE, here[1] * (on ? 1 : 0.6f));
			plate(x, y - (disk ? 32.0f : 38.0f) * big, (disk ? 60.0f : 34.0f) * big, 4 * big, 1, on ? WHITE : soft, here[1] * 0.7f); // its contacts, or its light
		}
		int g = row;
		words(false, group_name(kind[g], false), 0, -82, 1.35f, 600, WHITE, here[1]);
		o = digits(a, count[g], 1);
		join(join(o, count[g] == 1 ? say(" title · ", " titolo · ") : say(" titles · ", " titoli · ")), on_disk(kind[g]) ? say("Disk", "Disco") : say("Memory Card", "Memory Card"));
		words(false, a, 0, -120, 0.8f, 500, soft, here[1]);
	}
	if (here[2] > 0) {
		const Name *n = chosen(names);
		int g = row, first = (int)(col_at[g] + 0.01f) * OSD_ACROSS;
		words(true, group_name(kind[g], false), -440, 224, 0.95f, 260, soft, here[2]);
		if (n) {
			const Info *i = info_of(n, false, 0);
			name_words(true, n, -440, 184, 1.5f, 860, WHITE, here[2]);
			about(n, i, a);
			words(true, a, -440, 150, 0.78f, 860, soft, here[2]);
		}
		for (int k = first < 0 ? 0 : first; k < count[g] && k < first + OSD_ACROSS * (OSD_DOWN + 1); k++) {
			float x = osd_x(k), y = osd_y(k, col_at[g]);
			if (y > 140 || y < -210) continue;
			bool on = k == col[g];
			float edge = y > 80 ? 1 - (y - 80) / 60 : y < -180 ? 1 - (-180 - y) / 30 : 1, s = on ? 0.86f + 0.03f * fsin((float)time * 0.08f) : 0.68f;
			if (on) { y += 4 * fsin((float)time * 0.05f); under(0, x, y, 122, 122, 60, tint, shown * here[2] * 0.4f, ox, oy); }
			if (!tile_show(-1, names, &names->list[list[g][k]], SHAPE_ROUND, ox + x, oy + y, s, shown * here[2] * edge * (on ? 1 : 0.75f))) under(1 + (k - first) % 18, x, y, 84, 84, 12, body, shown * here[2] * edge, ox, oy);
		}
	}
	back_art(0, 0, 0, 1, 1, 0);
	words(false, osd_page == 0 ? say("X: enter", "X: entra") : osd_page == 1 ? say("X: open · O: back", "X: apri · O: indietro") : say("X: start · O: back · L R: other memory", "X: avvia · O: indietro · L R: altra memoria"), 0, -238, 0.62f, 800, soft, 0.8f);
}
static void osd_enter(const Names *names) {
	if (osd_page == 2) { open_app(chosen(names)); return; }
	if (osd_page == 0 && osd_word) {
		if (rest) return;
		for (int i = 0; i < ID_SIZE; i++) home_open[i] = SETTINGS_ID[i];
		rest = 90;
		return;
	}
	osd_page++;
}

// ---- buttons and finger ----
static void to_row(int r) { row = r < 0 ? 0 : r >= rows ? rows - 1 : r; }
static void to_col(int i) { col[row] = i < 0 ? 0 : i >= count[row] ? count[row] - 1 : i; }
static void keys(const Names *names, const Input *in, bool flix) {
	uint32_t pressed = in->buttons & ~pad_was;
	bool ok = in->ok && !ok_was && !fresh, back = in->back && !back_was && !fresh;
	int dir = steps(in, fresh), jump = in->buttons & 1 ? 0 : pressed & 0x200 ? 1 : pressed & 0x100 ? -1 : 0;
	fresh = false;
	if (dir != DIR_NONE) used_buttons = true;
	if (flix) {
		if (dir == DIR_UP || dir == DIR_DOWN) to_row(row + (dir == DIR_DOWN ? 1 : -1));
		if (dir >= DIR_LEFT) to_col(col[row] + (dir == DIR_RIGHT ? 1 : -1));
		if (jump) to_col(col[row] + jump * 7);
		if (back) { if (col[row]) to_col(0); else to_row(0); }
		if (ok) open_app(chosen(names));
	} else if (osd) {
		if (osd_page == 0 && (dir == DIR_UP || dir == DIR_DOWN)) osd_word ^= 1;
		if (osd_page == 1) { if (dir >= DIR_LEFT) to_row(row + (dir == DIR_RIGHT ? 1 : -1)); }
		if (osd_page == 2) {
			if (dir >= DIR_LEFT) to_col(col[row] + (dir == DIR_RIGHT ? 1 : -1));
			if (dir == DIR_DOWN && col[row] / OSD_ACROSS < (count[row] - 1) / OSD_ACROSS) to_col(col[row] + OSD_ACROSS);
			if (dir == DIR_UP && col[row] >= OSD_ACROSS) to_col(col[row] - OSD_ACROSS);
			if (jump) to_row(row + jump);
		}
		if (back) { if (osd_page) osd_page--; }
		else if (ok) osd_enter(names);
	} else if (!inside) {
		if (dir == DIR_UP || dir == DIR_DOWN) {
			int to = row + (dir == DIR_DOWN ? 1 : -1);
			if (rows > 5 && to < 0) { to += rows; row_at += (float)rows; }
			else if (rows > 5 && to >= rows) { to -= rows; row_at -= (float)rows; }
			to_row(to);
		}
		if (ok || dir == DIR_RIGHT) inside = true;
	} else {
		if (dir >= DIR_LEFT) to_col(col[row] + (dir == DIR_RIGHT ? 1 : -1));
		if (dir == DIR_UP || dir == DIR_DOWN) to_col(col[row] + (dir == DIR_DOWN ? 5 : -5));
		if (jump) { to_row(row + jump); row_at = (float)row; }
		if (back) inside = false;
		else if (ok) open_app(chosen(names));
	}
}
static void tap(const Config *c, const Names *names, float x, float y, bool flix) {
	if (flix) {
		if (y > -34 && y < 6 && x < -300) { open_app(chosen(names)); return; }
		float side = CARD[c->f_size];
		for (int r = 0; r < rows; r++) {
			float top = row_y(c, r) - 18;
			if (row_y(c, r) > -20 || y > top || y < top - side) continue;
			for (int k = 0; k < count[r]; k++) if (absf(x - card_x(c, r, k)) < side / 2 + 5) {
				bool same = r == row && k == col[r];
				row = r;
				col[r] = k;
				if (same) open_app(chosen(names)); // the first tap shows it, the second opens it
				return;
			}
		}
	} else if (osd) {
		if (osd_page == 0) { for (int i = 0; i < 2; i++) if (x > 0 && absf(y - (40.0f - 62.0f * (float)i)) < 30) { if (osd_word == i) osd_enter(names); else osd_word = i; return; } }
		else if (osd_page == 1) { for (int r = 0; r < rows; r++) if (absf(x - osd_device_x(r)) < 62 && absf(y - 40) < 80) { if (r == row) osd_enter(names); else row = r; return; } }
		else for (int k = 0; k < count[row]; k++) if (absf(x - osd_x(k)) < 62 && absf(y - osd_y(k, col_at[row])) < 56) { if (k == col[row]) osd_enter(names); else col[row] = k; return; }
		if (osd_page && y > 200 && x < -200) osd_page--;
	} else if (!inside) {
		if (x > 60 && absf(y - 10) < 90) { inside = true; return; }
		for (int r = 0; r < rows; r++) if (absf(y - channel_y(channel_far(r))) < 34 && x < 200) { if (r == row) inside = true; else row = r; return; }
	} else if (y > 196) inside = false;
	else if (absf(y - 44) < 110) { if (absf(x) < 110) open_app(chosen(names)); else to_col(col[row] + (x > 0 ? 1 : -1) * (absf(x) < 250 ? 1 : 2)); }
}
static void touch(const Config *c, const Names *names, const Input *in, bool flix) {
	float x = in->tx, y = in->ty + 16.0f;
	if (in->touch && !finger.down) {
		finger.down = true;
		finger.moved = false;
		finger.dead = in->ty > 236.0f;
		finger.x = finger.x0 = x;
		finger.y = finger.y0 = y;
		finger.frames = 0;
	} else if (in->touch) {
		finger.frames++;
		finger.x = x;
		finger.y = y;
		if (finger.dead) return;
		float dx = x - finger.x0, dy = y - finger.y0, step = flix ? CARD[c->f_size] * 0.8f : 80.0f;
		if (absf(dx) > 14 || absf(dy) > 14) finger.moved = true;
		if (absf(dx) > step && absf(dx) > absf(dy) && (flix || inside)) { to_col(col[row] + (dx < 0 ? 1 : -1)); finger.x0 = x; finger.y0 = y; }
		else if (osd && osd_page == 1 && absf(dx) > 90 && absf(dx) > absf(dy)) { to_row(row + (dx < 0 ? 1 : -1)); finger.x0 = x; finger.y0 = y; }
		else if (osd && osd_page == 2 && absf(dy) > 70 && absf(dy) > absf(dx)) { int to = col[row] + (dy > 0 ? OSD_ACROSS : -OSD_ACROSS); if (to >= 0 && to / OSD_ACROSS <= (count[row] - 1) / OSD_ACROSS) to_col(to); finger.x0 = x; finger.y0 = y; }
		else if (!osd && absf(dy) > 60 && absf(dy) > absf(dx) && (flix || !inside)) { to_row(row + (dy > 0 ? 1 : -1)); finger.x0 = x; finger.y0 = y; }
	} else if (finger.down) {
		finger.down = false;
		if (!finger.moved && !finger.dead && finger.frames < 45) tap(c, names, finger.x, finger.y, flix);
	}
}

void show_frame(const Config *c, const Names *names, uint32_t gen, const Input *in, Widget *holder, bool on, bool front, float ox, float oy) {
	layer = ready(holder, on);
	if (rest) rest--;
	bool any = false;
	for (int i = 0; i < PANELS; i++) { any = any || under_lit[i]; under_lit[i] = false; }
	if (!on || failed || !layer) {
		if (layer && shown > 0) w_set_alpha(layer, 0);
		if (any) for (int i = 0; i < PANELS; i++) { Widget *p = panel(i); if (p) put_alpha(p, 0); }
		if (c->style != STYLE_FLIX) back_art(0, 0, 0, 1, 1, 0);
		for (int i = 0; i < PANELS; i++) under_key[i] = 0; // the dashboards have them too
		shown = 0;
		fresh = ok_was = back_was = true;
		pad_was = in->buttons;
		return;
	}
	bool flix = c->style == STYLE_FLIX;
	osd = c->style == STYLE_OSD;
	osd_clock[0] = in->hour; osd_clock[1] = in->minute;
	bool starting = total_was < 0;
	arrange(c, names, gen, flix);
	if (starting) { inside = !flix && c->b_start; enter = inside; }
	w_set_pos(layer, ox, oy);
	budget = 6;
	plane_n = left_n = centre_n = 0;
	for (int i = 0; i < PLANES + TEXTS; i++) lit[i] = false;
	if (rows && front) { keys(names, in, flix); touch(c, names, in, flix); }
	else { fresh = true; finger.down = false; }
	pad_was = in->buttons;
	ok_was = in->ok;
	back_was = in->back;
	row_at = glide(row_at, (float)row, 0.2f);
	int fit = (int)(880.0f / (CARD[c->f_size] + 12));
	for (int r = 0; r < rows; r++) {
		float to = (float)col[r];
		if (osd) { // in lines: the chosen one stays among the three on the screen
			float line = (float)(col[r] / OSD_ACROSS), at = (float)(int)(col_at[r] + 0.5f);
			to = line < at ? line : line > at + OSD_DOWN - 1 ? line - (OSD_DOWN - 1) : at;
		}
		if (flix) { // it runs only when the chosen one would leave the screen
			float most = (float)(count[r] - fit);
			to = to - (float)(fit - 2);
			to = to < col_at[r] && (float)col[r] >= col_at[r] ? (float)(int)(col_at[r] + 0.5f) : (float)col[r] < col_at[r] ? (float)col[r] : to;
			to = to > most ? most : to;
			to = to < 0 ? 0 : to;
		}
		col_at[r] = glide(col_at[r], to, 0.22f);
	}
	enter += inside ? 0.08f : -0.08f;
	enter = enter < 0 ? 0 : enter > 1 ? 1 : enter;
	osd_at += osd_at < (float)osd_page ? 0.07f : osd_at > (float)osd_page ? -0.07f : 0;
	if (absf(osd_at - (float)osd_page) < 0.07f) osd_at = (float)osd_page;
	shown += 0.1f;
	if (shown > 1) shown = 1;
	if (rows) { if (osd) osd_draw(c, names, ox, oy); else if (flix) flix_draw(c, names, ox, oy); else bbn_draw(c, names, ox, oy); }
	else words(false, say("There is no app to show", "Non c'è nessuna app da mostrare"), 0, 0, 1, 800, WHITE, 0.8f);
	put_alpha(layer, shown);
	for (int i = 0; i < PLANES + TEXTS; i++) if (!lit[i]) { Widget *t = kid(layer, SHOW_ID + (uint32_t)i); if (t) put_alpha(t, 0); }
	for (int i = 0; i < PANELS; i++) if (!under_lit[i]) { Widget *p = panel(i); if (p) put_alpha(p, 0); }
	pad_inject = 0;
	pad_strip = front ? PAF_DPAD | PAF_CROSS | PAF_CIRCLE | PAF_L | PAF_R : 0;
}
