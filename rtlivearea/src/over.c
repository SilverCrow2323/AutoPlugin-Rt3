// What lies over everything: the panel that comes down from the top (over the home screen, and over the
// quick menu, so also with a game in front), and Vita Discover, a page of news. In Sony's own style: dark
// glass, white text, one light blue. Planes and texts are taken from two pools, in the order they are asked
// for in a frame, and written only when what they show changes.
#include "home.h"

#define PLANES 88
#define TEXTS 44
#define LEFTS 16 // the last of the texts, on the home screen: they start at the left
#define HITS 60
enum { NOTHING, SHADE, NEWS, TORCH };
enum { A_NONE, A_QUICK, A_BRIGHT, A_VOLUME, A_PREV, A_PLAY, A_NEXT, A_APP, A_SLEEP, A_RESTART, A_OFF, A_CLOSE, A_ARTICLE, A_AGAIN };
enum { Q_MUTE, Q_AWAKE, Q_TORCH, Q_NEWS, Q_SETTINGS, Q_PLAY, Q_SLEEP, Q_PHOTOS, Q_COUNT };

const char *const STYLE_NAMES[2][STYLE_COUNT] = {{"Original", "", "Android", "VitaFlix", "PSVBBN", "", "Custom LiveArea", "OSDPS2"}, {"Originale", "", "Android", "VitaFlix", "PSVBBN", "", "Custom LiveArea", "OSDPS2"}};
Sys sys = {.bright = -1, .volume = -1, .battery = -1};
volatile int news_state, news_gen, news_code;
News news_shown, news_ready;
char news_link[200];
bool over_asked;
static Widget *host, *layer;
static bool quick, failed;
static int what, row, col, sure, hold, rest, picking = -1, quiet_volume, tapped = -1;
static bool pulled, pushed; // by a finger that still holds it, down or back up: it is where the finger is
static float down, long_; // how far it has come down, and how far it is drawn out
static bool leaving, tall, was_ok = true, was_back = true, fresh = true;
static uint32_t pad_was, plane_key[PLANES], text_key[TEXTS];
static bool drawn[PLANES + TEXTS];
static int plane_n, text_n, left_n, news_seen, news_top, pick_at;
static struct { float x, y, w, h; int act, arg, row; } hit[HITS];
static int hits, rows;
static struct { bool down, moved, was_open; float x, y, x0, y0; int act, arg; } finger;
static uint8_t png[TILE_FILE];
static struct { char id[ID_SIZE]; int size; bool bad; uint8_t png[TILE_FILE]; } face[SHADE_APPS]; // kept: the quick menu makes its page anew
static int face_asked = -1;

bool over_up(void) { return what != NOTHING; }
static const char *say(const char *en, const char *it) { return text_language ? it : en; }
static uint32_t mix(uint32_t h, uint32_t v) { return (h ^ v) * 16777619u; }
static uint32_t sum(const char *s) { uint32_t h = 2166136261u; while (*s) h = mix(h, (uint8_t)*s++); return h; }
static char *join(char *o, const char *s) { while (*s) *o++ = *s++; *o = 0; return o; }
static char *copy(char *to, const char *from, int size) { int i = 0; for (; i < size - 1 && from[i]; i++) to[i] = from[i]; to[i] = 0; return to + i; }
static bool same_id(const char *a, const char *b) { for (int i = 0; i < ID_SIZE; i++) { if (a[i] != b[i]) return false; if (!a[i]) return true; } return true; }

static void drop_layer(void) {
	layer = 0;
	for (int i = 0; i < PLANES; i++) plane_key[i] = 0;
	for (int i = 0; i < TEXTS; i++) text_key[i] = 0;
}
static Widget *piece(int i) { // they are as many as Paf hands them out: by place first, looked for if need be
	uint32_t id = OVER_ID + (uint32_t)i;
	int n = w_count(layer);
	Widget *w = i < n ? w_child(layer, i) : 0;
	if (w && w_id(w) == id) return w;
	w = n - 1 - i >= 0 ? w_child(layer, n - 1 - i) : 0;
	if (w && w_id(w) == id) return w;
	for (int k = 0; k < n && k < 256; k++) if ((w = w_child(layer, k)) && w_id(w) == id) return w;
	return 0;
}
static Widget *make(Widget *parent, const char *type, uint32_t id, uint32_t style) {
	return quick ? w_new_quick(parent, type, id, style) : w_new(parent, type, id, style);
}
static bool ready(void) {
	layer = kid(host, OVER_LAYER);
	if (layer && !failed) return true;
	if (failed) return false;
	drop_layer();
	uint32_t plane = quick ? STYLE_QUICK_PLANE : STYLE_PLANE;
	Widget *l = make(host, "plane", OVER_LAYER, plane);
	if (!l) { failed = true; log_line("no layer for the panel\n"); return false; }
	w_set_size(l, 0, 0);
	w_set_pos(l, 0, 0);
	w_deaf(l);
	for (int i = 0; i < PLANES + TEXTS; i++) {
		bool text = i >= PLANES;
		Widget *w = make(l, text ? "text" : "plane", OVER_ID + (uint32_t)i, !text ? plane : quick ? STYLE_QUICK_TEXT : i >= PLANES + TEXTS - LEFTS ? STYLE_LEFT : STYLE_CENTRE);
		if (!w) { failed = true; w_set_alpha(l, 0); log_line("no piece %d for the panel\n", i); return false; }
		w_set_alpha(w, 0);
		w_ghost(w, true);
	}
	layer = l;
	log_line("panel: made, over %s\n", quick ? "the quick menu" : "the home screen");
	return true;
}
static void leave(void) { pulled = pushed = false; leaving = true; picking = -1; sure = 0; }
static void up(int kind) {
	what = kind;
	leaving = pulled = pushed = false;
	row = col = hold = sure = 0;
	down = 0;
	picking = tapped = -1;
	fresh = was_ok = was_back = true;
	finger.down = false;
	if (kind == NEWS && !news_shown.count && !news_ready.count && news_state != NEWS_BUSY && news_state != NEWS_BLOCKED) sys_ask(ASK_NEWS, 0);
}

// ---- drawing ----
static float slide;
static Widget *next_plane(uint32_t key, bool *write) {
	if (plane_n >= PLANES) return 0;
	int i = plane_n++;
	drawn[i] = true;
	*write = plane_key[i] != key;
	plane_key[i] = key;
	return piece(i);
}
static void show(Widget *p, float x, float y, float w, float h, float r, float g, float b, float a) {
	w_set_size(p, w, h);
	w_set_color(p, r, g, b, 1);
	place_text(p, x, y + slide, 1, a);
}
static Widget *shaped(int shape, int g) { // a plane that has that picture on, or none
	bool write;
	Widget *p = next_plane(0x100u * (uint32_t)(shape + 1) + (uint32_t)g, &write);
	if (!p || !write || dress_in(p, shape, g)) return p;
	plane_key[plane_n - 1] = 0; // no room: not to be seen, rather than with the picture it had before
	drawn[plane_n - 1] = false;
	return 0;
}
// Made of the same few shapes, whatever its size: a point, a disc, a plate with round corners
static void box(float x, float y, float w, float h, float radius, float r, float g, float b, float a) {
	bool even = absf(w - h) < 1;
	if (radius <= 2 || (even && radius < w * 0.42f)) {
		Widget *p = shaped(radius <= 2 ? SHAPE_DOT : SHAPE_PLATE, 0);
		if (p) show(p, x, y, w, h, r, g, b, a);
		return;
	}
	for (int side = -1; side <= 1; side += 2) { // round ends
		Widget *p = shaped(SHAPE_DISC, 0);
		if (p) show(p, x + (float)side * (w - h) / 2, y, h, h, r, g, b, a);
		if (even) return;
	}
	Widget *p = shaped(SHAPE_DOT, 0);
	if (p) show(p, x, y, w - h, h, r, g, b, a);
}
static bool dark; // words and pictures on a light button
static void glyph(int g, float x, float y, float side, float a) {
	Widget *p = shaped(SHAPE_GLYPH, g);
	if (!p) return;
	if (dark) show(p, x, y, side, side, 0.03f, 0.12f, 0.22f, a); else show(p, x, y, side, side, 1, 1, 1, a);
}
static bool picture(int app, float x, float y, float side) {
	bool write;
	Widget *p = face[app].size ? next_plane((sum(face[app].id) & 0x3FFFFFFFu) | 1u << 30, &write) : 0;
	if (!p) return false;
	uint32_t key = plane_key[plane_n - 1];
	if (write && !w_reuse(p, key) && !w_keep(p, key, face[app].png, face[app].size)) { plane_key[--plane_n] = 0; drawn[plane_n] = false; return false; }
	show(p, x, y, side, side, 1, 1, 1, 1);
	return true;
}
static void put(int i, uint32_t key, const uint16_t *s, int len, float x, float y, float scale, float width, float high, float a, bool blue) {
	Widget *t = piece(PLANES + i);
	if (!t) return;
	key = mix(mix(key, (uint32_t)(width / scale)), blue | dark << 1) | 1;
	if (text_key[i] != key) {
		w_set_size(t, width / scale + (high < 48 ? 0 : 60), high < 48 ? TALL_LEFT : quick ? TALL_QUICK : TALL_CENTRE); // before the text, which is laid out in it
		w_set_text(t, s, len);
		if (dark) w_set_color(t, 0.03f, 0.12f, 0.22f, 1); else w_set_color(t, blue ? 0.55f : 1, blue ? 0.8f : 1, 1, 1);
		text_key[i] = key;
	}
	drawn[PLANES + i] = true;
	place_text(t, x, y + slide, scale, a);
}
#define LINE 120
static int cut(const char *s, uint16_t *out, float width) { // to so many px of 20 px text
	int len = 0;
	while (s[len]) len++;
	int n = utf8_to_16(s, len, out, LINE);
	float all = 0;
	for (int i = 0; i < n; i++) {
		all += text_width(out[i]);
		if (all <= width) continue;
		while (i > 0 && all > width - 17.0f) all -= text_width(out[i--]);
		for (int k = 0; k < 3; k++) out[++i] = '.';
		return i + 1;
	}
	return n;
}
static void words(const char *s, float x, float y, float scale, float width, float a, bool blue) { // x: its middle
	if (text_n >= (quick ? TEXTS : TEXTS - LEFTS) || !s[0]) return;
	uint16_t t[LINE + 8];
	int n = cut(s, t, width / scale / 1.3f);
	t[n] = 0;
	put(text_n++, sum(s), t, n, x, y, scale * (quick ? 0.8125f : 1), width + 30, 48, a, blue);
}
static void line_at(const uint16_t *t, int n, float x, float y, float scale, float width, float a) { // x: where it starts. Home screen only
	if (left_n >= LEFTS || !n) return;
	uint32_t key = 2166136261u;
	for (int k = 0; k < n; k++) key = mix(key, t[k]);
	put(TEXTS - LEFTS + left_n++, key, t, n, x + width / 2 - 20.0f * scale, y, scale, width, 38, a, false);
}
static void lines(const char *s, float x, float y, float step, float scale, float width, int most, float a) { // broken between words
	static uint16_t t[330];
	int len = 0;
	while (s[len]) len++;
	len = utf8_to_16(s, len, t, 324);
	for (int p = 0, k = 0; p < len && k < most; k++) {
		float w = 0, room = width / scale - 50.0f;
		int e = p, space = -1;
		while (e < len && e - p < LINE && (w += text_width(t[e])) <= room) { if (t[e] == ' ') space = e; e++; }
		bool last = k == most - 1, more = e < len;
		if (more && space > p) e = space;
		uint16_t l[LINE + 8];
		int n = 0;
		for (int i = p; i < e; i++) l[n++] = t[i];
		if (more && last) for (int i = 0; i < 3; i++) l[n++] = '.';
		l[n] = 0;
		line_at(l, n, x, y - step * (float)k, scale, width, a);
		p = e > p ? e : p + 1;
		while (p < len && t[p] == ' ') p++;
	}
}
static bool chosen(int r, int c) { return row == r && col == c && !finger.down; }
static void area(float x, float y, float w, float h, int act, int arg, int r) {
	if (hits < HITS) { hit[hits].x = x; hit[hits].y = y; hit[hits].w = w; hit[hits].h = h; hit[hits].act = act; hit[hits].arg = arg; hit[hits++].row = r; }
	if (r >= rows) rows = r + 1;
}
static int in_row(int r) { int n = 0; for (int i = 0; i < hits; i++) n += hit[i].row == r; return n; }
static int find_hit(int r, int c) { for (int i = 0; i < hits; i++) if (hit[i].row == r && c-- == 0) return i; return -1; }
static void ring(float x, float y, float w, float h, float radius, bool on) { if (on) box(x, y, w + 8, h + 8, radius + 4, 1, 1, 1, 0.95f); }
static void button(float x, float y, float w, float h, int g, const char *s, bool lit, int act, int arg, int r) { // its glass, a small picture and a word
	float radius = (w < h ? w : h) / 2;
	ring(x, y, w, h, radius, chosen(r, in_row(r)));
	if (lit) box(x, y, w, h, radius, 0.55f, 0.80f, 1, 1); else box(x, y, w, h, radius, 0.19f, 0.22f, 0.29f, 1);
	dark = lit;
	glyph(g, s ? x - w / 2 + 36 : x, y, 30, 1);
	if (s) words(s, x + 24, y, 0.72f, w - 66, 1, false);
	dark = false;
	area(x, y, w, h, act, arg, r);
}
#define BAR 350.0f
static void bar(float x, float y, int g, int value, int most, int act, int r) { // thick, with its picture inside
	float at = value < 0 ? 0 : (float)value / (float)most, left = x - BAR / 2;
	if (at > 1) at = 1;
	ring(x, y, BAR + 24, 40, 20, chosen(r, in_row(r)));
	box(x, y, BAR + 24, 40, 20, 0.19f, 0.22f, 0.29f, 1);
	float full = 40 + (BAR - 16) * at; // never less than round
	{ // the light part: two round ends and what is between them, so that nothing is made anew while it moves
		float l = left - 12;
		box(l + 20, y, 40, 40, 20, 0.55f, 0.80f, 1, value < 0 ? 0.4f : 1);
		box(l + full - 20, y, 40, 40, 20, 0.55f, 0.80f, 1, value < 0 ? 0.4f : 1);
		Widget *p = shaped(SHAPE_DOT, 0);
		if (p) show(p, l + full / 2, y, full - 39 > 1 ? full - 39 : 1, 40, 0.55f, 0.80f, 1, value < 0 ? 0.4f : 1);
	}
	dark = true;
	glyph(g, left + 10, y, 26, 1);
	dark = false;
	area(x, y, BAR + 24, 46, act, 0, r);
}

// ---- the panel ----
#define COMPACT 252.0f
#define FULL 524.0f
static void quick_key(int q, float x, float y, float w, float h, int r) {
	static const uint8_t PICTURE[Q_COUNT] = {G_MUTE, G_AWAKE, G_TORCH, G_NEWS, G_GEAR, G_PLAY, G_MOON, G_CAMERA};
	const char *s = "";
	bool lit = false;
	int g = PICTURE[q];
	switch (q) {
	case Q_MUTE: s = say("Mute", "Muto"); lit = sys.volume == 0; break;
	case Q_AWAKE: s = say("Stay awake", "Resta acceso"); lit = sys.awake; break;
	case Q_TORCH: s = say("Torch", "Torcia"); break;
	case Q_NEWS: s = "Discover"; break;
	case Q_SETTINGS: s = say("Settings", "Impostazioni"); break;
	case Q_PLAY: s = sys.playing ? say("Pause", "Pausa") : say("Music", "Musica"); g = sys.playing ? G_PAUSE : G_PLAY; lit = sys.playing; break;
	case Q_SLEEP: s = "Standby"; break;
	case Q_PHOTOS: s = say("Photos", "Foto"); break;
	}
	button(x, y, w, h, g, s, lit, A_QUICK, q, r);
}
static const Name *name_of(const Names *names, const char *id) {
	for (int i = 0; names && id[0] && i < names->count; i++) if (same_id(names->list[i].id, id)) return &names->list[i];
	return 0;
}
static void text_of_name(const Name *n, char *out, int size) { out[n ? utf16_to_8(n->text, n->len, out, size - 1) : 0] = 0; }

static void draw_shade(const Config *c, const Names *names, const Input *in) {
	static const char *const DAYS[2][7] = {{"Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"}, {"dom", "lun", "mar", "mer", "gio", "ven", "sab"}};
	static const char *const MONTHS[2][12] = {{"Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"}, {"gen", "feb", "mar", "apr", "mag", "giu", "lug", "ago", "set", "ott", "nov", "dic"}};
	static const float GLASS[3] = {1.0f, 0.93f, 0.8f};
	int l = text_language ? 1 : 0, r = 0;
	float high = COMPACT + (FULL - COMPACT) * long_;
	slide = (1 - down) * high;
	{ // the glass: one picture for every height
		Widget *p = shaped(SHAPE_DOT, 0);
		if (p) show(p, 0, 272 - high / 2, 960, high, 0.045f, 0.06f, 0.095f, GLASS[c->glass]);
	}
	box(0, 272 - high, 960, 2, 1, 0.55f, 0.8f, 1, 0.35f);
	char a[160], t[128], *o;
	o = digits(a, c->day ? in->hour : (in->hour + 11) % 12 + 1, c->day ? 2 : 1); *o++ = ':'; o = digits(o, in->minute, 2);
	if (!c->day) join(o, in->hour < 12 ? " AM" : " PM");
	words(a, -376, 230, 1.7f, 220, 1, false);
	int m = in->month < 3 ? in->month + 12 : in->month, yy = in->month < 3 ? in->year - 1 : in->year; // Zeller
	o = join(a, DAYS[l][((in->day + 13 * (m + 1) / 5 + yy + yy / 4 - yy / 100 + yy / 400) % 7 + 6) % 7]);
	*o++ = ' '; o = digits(o, in->day, 1); *o++ = ' '; join(o, MONTHS[l][(in->month + 11) % 12]);
	words(a, -206, 230, 0.8f, 170, 0.9f, false);
	if (sys.game[0]) { text_of_name(name_of(names, sys.game), t, sizeof t); join(join(a, say("In use: ", "In uso: ")), t[0] ? t : sys.game); words(a, 40, 230, 0.7f, 290, 0.75f, false); }
	words(sys.ip[0] ? sys.ip : say("Not connected", "Non connessa"), 290, 230, 0.75f, 180, sys.ip[0] ? 1 : 0.6f, false);
	if (sys.battery >= 0) { o = digits(a, sys.battery, 1); join(o, sys.charging ? "% +" : "%"); words(a, 424, 230, 0.85f, 96, 1, sys.charging); }

	const int q[4] = {c->q1, c->q2, c->q3, c->q4};
	for (int i = 0; i < 4; i++) quick_key(q[i], -342 + 228 * (float)i, 158, 212, 62, r);
	r++;
	bar(-198, 84, G_SUN, sys.bright, 100, A_BRIGHT, r);
	bar(258, 84, sys.volume ? G_VOLUME : G_MUTE, sys.volume, 30, A_VOLUME, r++);
	float y = 84;
	if (long_ > 0.6f && c->music) {
		y -= 78;
		box(0, y, 896, 62, 24, 0.10f, 0.12f, 0.17f, 1);
		o = copy(a, sys.title, 64);
		if (sys.artist[0]) copy(join(o, "  -  "), sys.artist, 64);
		words(sys.track ? a : say("No music", "Nessun brano"), -120, y, 0.85f, 600, sys.track ? 1 : 0.6f, false);
		button(266, y, 64, 48, G_PREV, 0, false, A_PREV, 0, r);
		button(342, y, 64, 48, sys.playing ? G_PAUSE : G_PLAY, 0, sys.playing, A_PLAY, 0, r);
		button(418, y, 64, 48, G_NEXT, 0, false, A_NEXT, 0, r++);
	}
	if (long_ > 0.7f && c->launch) {
		y -= 100;
		for (int i = 0; i < SHADE_APPS; i++) {
			float x = -380 + 152 * (float)i;
			const Name *n = name_of(names, c->app[i]);
			ring(x, y + 14, 72, 72, 20, chosen(r, i) || picking == i);
			if (!n || !picture(i, x, y + 14, 72)) { box(x, y + 14, 72, 72, 20, 0.17f, 0.20f, 0.27f, 1); if (!n) glyph(G_PLUS, x, y + 14, 32, 0.7f); }
			text_of_name(n, t, sizeof t);
			words(n ? t : say("Choose", "Scegli"), x, y - 40, 0.62f, 142, picking >= 0 && picking != i ? 0.4f : 0.85f, picking == i);
			area(x, y, 140, 112, A_APP, i, r);
		}
		r++;
	}
	if (long_ > 0.8f && c->power) {
		static const uint8_t WISHES[] = {Q_SETTINGS, Q_NEWS, Q_TORCH, Q_AWAKE, Q_MUTE};
		int other = 0; // the first that isn't among the four
		while (other < 4 && (WISHES[other] == q[0] || WISHES[other] == q[1] || WISHES[other] == q[2] || WISHES[other] == q[3])) other++;
		y -= 100;
		button(-342, y, 212, 54, G_MOON, "Standby", false, A_SLEEP, 0, r);
		button(-114, y, 212, 54, G_RESTART, sure == A_RESTART ? say("Press again", "Premi ancora") : say("Restart", "Riavvia"), sure == A_RESTART, A_RESTART, 0, r);
		button(114, y, 212, 54, G_POWER, sure == A_OFF ? say("Press again", "Premi ancora") : say("Turn off", "Spegni"), sure == A_OFF, A_OFF, 0, r);
		quick_key(WISHES[other], 342, y, 212, 54, r++);
	}
	int now = find_hit(row, col);
	const char *hint = picking >= 0 ? say("Up and down: the app · L R: faster · OK: take it", "Su e giù: l'app · L R: più veloce · OK: prendila") :
		now >= 0 && hit[now].act == A_APP && !finger.down ? say("Square: another app", "Quadrato: un'altra app") : "";
	if (hint[0]) words(hint, 0, 272 - high + 14, 0.6f, 700, 0.8f, true);
	else box(0, 272 - high + 18, 64, 5, 2, 0.6f, 0.65f, 0.72f, 0.9f);
}

// ---- Vita Discover ----
#define SHOWN 5
static void draw_news(const Input *in) {
	slide = (1 - down) * 544;
	box(0, 0, 960, 544, 1, 0.045f, 0.06f, 0.095f, 0.97f);
	words("Vita Discover", -340, 224, 1.25f, 250, 1, true);
	const char *s = "";
	switch (news_state) {
	case NEWS_BUSY: s = say("Reading the news...", "Leggo le notizie..."); break;
	case NEWS_NO_NET: s = say("The Vita is not connected", "La Vita non è connessa"); break;
	case NEWS_NO_TLS: s = say("Secure connection refused: iTLS-Enso is needed", "Connessione sicura rifiutata: serve iTLS-Enso"); break;
	case NEWS_FAILED: s = say("The sources did not answer", "Le fonti non hanno risposto"); break;
	case NEWS_NO_FEEDS: s = say("Turn on a source in Settings", "Accendi una fonte nelle Impostazioni"); break;
	case NEWS_BLOCKED: s = say("Off: the last time the Vita stopped here", "Spento: l'ultima volta la Vita si è fermata qui"); break;
	}
	if (news_shown.count) words(s, 60, 224, 0.75f, 520, 0.8f, false);
	button(368, 224, 56, 44, G_RESTART, 0, false, A_AGAIN, 0, 0);
	button(436, 224, 56, 44, G_CLOSE, 0, false, A_CLOSE, 0, 0);
	int n = news_shown.count, sel = row - 1;
	if (sel >= 0 && sel < news_top) news_top = sel;
	if (sel >= news_top + SHOWN) news_top = sel - SHOWN + 1;
	if (news_top > n - SHOWN) news_top = n - SHOWN;
	if (news_top < 0) news_top = 0;
	uint32_t now = minutes_of(in->year, in->month, in->day, in->hour, in->minute);
	for (int i = 0; i < SHOWN && news_top + i < n; i++) {
		const Article *e = &news_shown.a[news_top + i];
		float y = 164 - 58 * (float)i;
		if (news_top + i == sel) box(0, y, 912, 54, 16, 0.16f, 0.36f, 0.58f, 1); else box(0, y, 912, 54, 16, 0.10f, 0.12f, 0.17f, 1);
		lines(e->title, -440, y + 10, 0, 0.98f, 880, 1, 1);
		char a[64], *o = join(a, e->source);
		if (e->when && now + 900 > e->when) { // the articles' time is UTC, the Vita's is its own: near enough
			uint32_t age = now > e->when ? now - e->when : 0;
			o = join(o, "  -  ");
			if (age >= 2880) { o = digits(o, (int)(age / 1440), 1); join(o, say(" days ago", " giorni fa")); }
			else if (age >= 1440) join(o, say("yesterday", "ieri"));
			else if (age >= 60) { o = digits(o, (int)(age / 60), 1); join(o, say(" h ago", " h fa")); }
			else join(o, say("just now", "poco fa"));
		}
		lines(a, -440, y - 14, 0, 0.68f, 700, 1, 0.7f);
	}
	for (int i = 0; i < n; i++) area(0, i >= news_top && i < news_top + SHOWN ? 164 - 58 * (float)(i - news_top) : -2000, 912, 56, A_ARTICLE, i, i + 1); // out of sight: only for the buttons
	if (!n) {
		const char *what = "";
		switch (news_state) {
		case NEWS_NO_NET: what = say("Turn on Wi-Fi, then press Triangle", "Accendi il Wi-Fi, poi premi Triangolo"); break;
		case NEWS_NO_TLS: what = say("Install iTLS-Enso, or download them from Settings, Theme and Background, Home Screen, Downloads", "Installa iTLS-Enso, o scaricale da Impostazioni, Tema e sfondo, Schermata principale, Scaricamenti"); break;
		case NEWS_FAILED: what = say("Try later, or download them from Settings, Theme and Background, Home Screen, Downloads", "Riprova più tardi, o scaricale da Impostazioni, Tema e sfondo, Schermata principale, Scaricamenti"); break;
		case NEWS_NO_FEEDS: what = say("Settings, Theme and Background, Home Screen, Vita Discover", "Impostazioni, Tema e sfondo, Schermata principale, Vita Discover"); break;
		case NEWS_BUSY: break;
		default: what = say("Triangle: read the news", "Triangolo: leggi le notizie");
		}
		glyph(G_NEWS, 0, 96, 64, 0.8f);
		words(s[0] ? s : say("No news yet", "Ancora nessuna notizia"), 0, 30, 1.1f, 860, 1, false);
		words(what, 0, -14, 0.72f, 900, 0.8f, true);
		if (news_code && (news_state == NEWS_FAILED || news_state == NEWS_NO_TLS)) { // to be told when asking for help
			char a[24], *o = join(a, say("Error ", "Errore "));
			uint32_t v = (uint32_t)news_code;
			if (news_code > -1000 && news_code < 0) digits(join(o, "HTTP "), -news_code, 1);
			else { for (int i = 28; i >= 0; i -= 4) *o++ = "0123456789ABCDEF"[v >> i & 15]; *o = 0; }
			words(a, 0, -52, 0.62f, 400, 0.6f, false);
		}
	}
	if (sel >= 0 && sel < n) {
		const Article *e = &news_shown.a[sel];
		lines(e->text[0] ? e->text : e->title, -440, -132, 27, 0.92f, 880, 4, 0.9f);
		words(say("OK: open in the browser · Triangle: refresh", "OK: apri nel browser · Triangolo: aggiorna"), 0, -252, 0.62f, 800, 0.8f, true);
	}
}

// ---- what the keys do ----
static void start(const char *id) {
	if (rest) return;
	rest = 90;
	copy(home_open, id, ID_SIZE);
	leave();
}
static void press(const Config *c, int act, int arg) {
	if ((act == A_RESTART || act == A_OFF) && act != sure) { sure = act; hold = 180; return; }
	sure = 0;
	switch (act) {
	case A_QUICK:
		switch (arg) {
		case Q_MUTE: if (sys.volume > 0) { quiet_volume = sys.volume; sys.volume = 0; } else sys.volume = quiet_volume ? quiet_volume : 10; sys_ask(ASK_VOLUME, sys.volume); break;
		case Q_AWAKE: sys.awake = !sys.awake; sys_ask(ASK_AWAKE, sys.awake); break;
		case Q_TORCH: what = TORCH; down = 0; leaving = false; sys_ask(ASK_BRIGHT, 1000); break;
		case Q_NEWS: if (c->news && !quick) up(NEWS); break;
		case Q_SETTINGS: start(SETTINGS_ID); break;
		case Q_PLAY: press(c, A_PLAY, 0); break;
		case Q_SLEEP: press(c, A_SLEEP, 0); break;
		case Q_PHOTOS: start("NPXS10004"); break;
		}
		break;
	case A_PLAY: sys.playing = !sys.playing; sys_ask(ASK_PLAY, sys.playing); break;
	case A_NEXT: sys_ask(ASK_NEXT, 0); break;
	case A_PREV: sys_ask(ASK_PREV, 0); break;
	case A_APP: if (c->app[arg][0]) start(c->app[arg]); else { picking = arg; pick_at = 0; } break;
	case A_SLEEP: leave(); sys_ask(ASK_SLEEP, 0); break;
	case A_RESTART: sys_ask(ASK_RESTART, 0); break;
	case A_OFF: sys_ask(ASK_OFF, 0); break;
	case A_CLOSE: leave(); break;
	case A_AGAIN: if (news_state != NEWS_BUSY) sys_ask(ASK_NEWS, 0); break;
	case A_ARTICLE:
		if (arg < news_shown.count && news_shown.a[arg].link[0] && !rest) { rest = 90; copy(news_link, news_shown.a[arg].link, sizeof news_link); sys_ask(ASK_LINK, 0); }
		break;
	}
}
static void set_bar(int act, int value) {
	int most = act == A_BRIGHT ? 100 : 30, *now = act == A_BRIGHT ? &sys.bright : &sys.volume;
	value = value < 0 ? 0 : value > most ? most : value;
	if (*now == value) return;
	*now = value;
	sys_ask(act == A_BRIGHT ? ASK_BRIGHT : ASK_VOLUME, value);
}

static void touch(const Config *c, const Input *in) {
	float x = in->tx, y = in->ty;
	if (in->touch && !finger.down) {
		finger.down = true;
		finger.moved = false;
		finger.was_open = down > 0.9f;
		finger.x = finger.x0 = x;
		finger.y = finger.y0 = y;
		finger.act = A_NONE;
		for (int i = 0; i < hits; i++) if (absf(x - hit[i].x) < hit[i].w / 2 && absf(y - hit[i].y) < hit[i].h / 2) { finger.act = hit[i].act; finger.arg = hit[i].arg; }
	} else if (in->touch) {
		if (absf(x - finger.x0) > 14 || absf(y - finger.y0) > 14) finger.moved = true;
		finger.x = x;
		finger.y = y;
		if (what == NEWS && finger.moved && absf(y - finger.y0) > 58) { // a line for every so much of finger
			int most = news_shown.count - SHOWN;
			news_top += y > finger.y0 ? 1 : -1;
			news_top = news_top > most ? most : news_top;
			news_top = news_top < 0 ? 0 : news_top;
			finger.y0 = y;
			row = row > news_top + SHOWN ? news_top + SHOWN : row < news_top + 1 ? news_top + 1 : row;
		}
	}
	bool on_bar = finger.act == A_BRIGHT || finger.act == A_VOLUME;
	if (in->touch) {
		if (on_bar) set_bar(finger.act, (int)((x - (finger.act == A_BRIGHT ? -198.0f : 258.0f) + BAR / 2) / BAR * (finger.act == A_BRIGHT ? 100 : 30) + 0.5f));
		return;
	}
	if (!finger.down) return;
	finger.down = false;
	if (on_bar) return;
	if (finger.moved) {
		float far = finger.y - finger.y0;
		if (what != SHADE || absf(far) < 40) return;
		if (far < 0) tall = true;
		else if (tall && !c->tall) tall = false;
		else leave();
		return;
	}
	if (what == SHADE && finger.y < 272 - (COMPACT + (FULL - COMPACT) * long_)) { if (finger.was_open) leave(); return; }
	if (finger.act == A_ARTICLE) { // the first tap shows it, the second opens it
		row = finger.arg + 1;
		col = 0;
		if (tapped == finger.arg) press(c, A_ARTICLE, finger.arg);
		tapped = finger.arg;
	} else if (picking >= 0) picking = -1;
	else if (finger.act != A_NONE) press(c, finger.act, finger.arg);
}

static void sticks(const Input *in) { // left: brightness, right: volume
	static int wait;
	if (wait) { wait--; return; }
	if (in->stick_l && sys.bright >= 0) { set_bar(A_BRIGHT, sys.bright + in->stick_l * 2); wait = 1; }
	if (in->stick_r && sys.volume >= 0) { set_bar(A_VOLUME, sys.volume + in->stick_r); wait = 5; }
}

static void keys(Config *c, const Names *names, uint32_t gen, const Input *in) {
	uint32_t pressed = in->buttons & ~pad_was;
	bool ok = in->ok && !was_ok, back = in->back && !was_back;
	Input pad = *in;
	if (what == SHADE && !(in->buttons & 0xF0)) pad.dir = DIR_NONE; // the stick is the brightness
	int dir = steps(&pad, fresh);
	fresh = false;
	if (picking >= 0) {
		const uint16_t *order = 0;
		char *id = c->app[picking];
		int n = names ? desk_apps(c, names, gen, &order) : 0, by = dir == DIR_DOWN ? 1 : dir == DIR_UP ? -1 : pressed & 0x200 ? 10 : pressed & 0x100 ? -10 : 0;
		if (!n || back) { picking = -1; home_config_changed = 1; return; }
		if (!id[0] || by) {
			pick_at = id[0] ? ((pick_at + by) % n + n) % n : 0;
			copy(id, names->list[order[pick_at]].id, ID_SIZE);
		}
		if (ok) { picking = -1; home_config_changed = 1; }
		return;
	}
	if (back) { leave(); return; }
	if (what == SHADE) sticks(in);
	int now = find_hit(row, col), act = now >= 0 ? hit[now].act : A_NONE;
	bool on_bar = act == A_BRIGHT || act == A_VOLUME;
	if (dir != DIR_NONE) { sure = 0; tapped = -1; }
	if (dir == DIR_DOWN) { if (row + 1 < rows) row++; else if (what == SHADE) tall = true; }
	else if (dir == DIR_UP) { if (row) row--; }
	else if (dir >= DIR_LEFT && on_bar) set_bar(act, (act == A_BRIGHT ? sys.bright : sys.volume) + (dir == DIR_RIGHT ? 1 : -1) * (act == A_BRIGHT ? 5 : 1));
	else if (dir >= DIR_LEFT && what == NEWS && row) { row += dir == DIR_RIGHT ? SHOWN : -SHOWN; if (row < 1) row = 1; }
	else if (dir == DIR_LEFT && col) col--;
	else if (dir == DIR_RIGHT && col + 1 < in_row(row)) col++;
	if (row >= rows) row = rows ? rows - 1 : 0;
	if (col >= in_row(row)) col = in_row(row) ? in_row(row) - 1 : 0;
	if (pressed & 0x1000) { if (what == SHADE) tall = !tall; else press(c, A_AGAIN, 0); }
	if (pressed & 0x8000 && act == A_APP && names) {
		const uint16_t *order;
		int n = desk_apps(c, names, gen, &order);
		picking = hit[now].arg;
		pick_at = 0;
		for (int i = 0; i < n; i++) if (same_id(names->list[order[i]].id, c->app[picking])) pick_at = i;
		return;
	}
	if (ok && on_bar) col = !col; // on to the other bar
	else if (ok && now >= 0) press(c, act, hit[now].arg);
}

// The apps' icons, one at a time from the worker, as for the home screen's own
static void faces(const Config *c, const Names *names) {
	if (over_asked && (job.state == JOB_DONE || job.state == JOB_FAILED)) {
		int size = job.state == JOB_DONE ? job.size : 0;
		face[face_asked].bad = !size;
		for (int i = 0; i < size; i++) face[face_asked].png[i] = job.png[i];
		face[face_asked].size = size;
		face_asked = -1;
		over_asked = false;
		__sync_synchronize();
		job.state = JOB_NONE;
	}
	if (what != SHADE || !(tall || c->tall) || picking >= 0 || over_asked || job.state != JOB_NONE || home_no_pictures) return;
	for (int i = 0; i < SHADE_APPS; i++) {
		if (same_id(face[i].id, c->app[i]) && (face[i].size || face[i].bad)) continue;
		const Name *n = name_of(names, c->app[i]);
		if (!n) continue;
		copy(face[i].id, c->app[i], ID_SIZE);
		face[i].size = 0;
		face[i].bad = false;
		name_icon(names, n, job.path, sizeof job.path);
		copy(job.id, n->id, ID_SIZE);
		job.shape = SHAPE_ROUND;
		face_asked = i;
		over_asked = true;
		__sync_synchronize();
		job.state = JOB_ASKED;
		return;
	}
}

// ---- a few words at the bottom; two buttons beside the quick menu's own list ----
static char toast_text[48];
static int toast_left;
void over_toast(const char *s) { copy(toast_text, s, sizeof toast_text); toast_left = 100; }
static void toast(void) { // a plate and a text of their own: the panel's pieces are many
	Widget *l = quick ? 0 : kid(host, PILL_LAYER);
	if (!l && toast_left && !quick) {
		l = w_new(host, "plane", PILL_LAYER, STYLE_PLANE);
		if (!l) { toast_left = 0; return; }
		w_set_size(l, 0, 0);
		w_set_pos(l, 0, 0);
		w_set_alpha(l, 0);
		w_ghost(l, true);
		Widget *p = w_new(l, "plane", PILL_ID, STYLE_PLANE), *t = w_new(l, "text", PILL_ID + 1, STYLE_CENTRE);
		if (!p || !t) { toast_left = 0; return; }
		w_ghost(p, true);
		w_ghost(t, true);
		static const uint8_t DARK[4] = {18, 22, 34, 235};
		int size = image_panel(90, 26, 13, DARK, png);
		if (size) w_picture(p, png, size);
		w_set_size(p, 180, 52);
		w_set_size(p, 270, 56);
	}
	if (!l) return;
	static uint32_t said;
	Widget *t = kid(l, PILL_ID + 1), *p = kid(l, PILL_ID);
	if (!toast_left) { if (w_alpha(l) > 0) put_alpha(l, w_alpha(l) > 0.1f ? w_alpha(l) - 0.1f : 0); said = 0; return; }
	if (t && said != sum(toast_text)) {
		uint16_t s[LINE + 8];
		int n = cut(toast_text, s, 300);
		s[n] = 0;
		w_set_size(t, 360, TALL_CENTRE);
		w_set_text(t, s, n);
		w_set_color(t, 1, 1, 1, 1);
		said = sum(toast_text);
	}
	if (p) place_text(p, 0, -200, 1, 1);
	if (t) place_text(t, 0, -200, 1, 1);
	put_alpha(l, 1);
	toast_left--;
}
#define PILL_X (-428.0f)
#define PILLS 5 // style, panel, and three that turn on and off: the layouts, the corners, the hidden apps
static const float PILL_Y[PILLS] = {-128, -212, -44, 40, 124};
static const uint8_t PILL_G[PILLS] = {G_STYLE, G_DOWN, G_BOX, G_PLUS, G_CLOSE};
static void pills(Config *c, const Input *in) { // the quick menu makes its page anew each time: so do we
	static bool was, moved;
	static float x0, y0;
	static int said;
	Widget *l = kid(host, PILL_LAYER);
	if (!l) {
		said = 0;
		l = w_new_quick(host, "plane", PILL_LAYER, STYLE_QUICK_PLANE);
		if (!l) return;
		w_set_size(l, 0, 0);
		w_set_pos(l, 0, 0);
		for (int i = 0; i < 3 * PILLS; i++) { // plate, picture and word of each. The plates keep the finger from what is under them
			int kind = i % 3, k = i / 3;
			Widget *p = w_new_quick(l, kind == 2 ? "text" : "plane", PILL_ID + (uint32_t)i, kind == 2 ? STYLE_QUICK_TEXT : STYLE_QUICK_PLANE);
			if (!p) return;
			if (kind) w_ghost(p, true);
			if (kind == 0) { dress_in(p, SHAPE_DISC, 0); w_set_size(p, 52, 52); w_set_color(p, 0.19f, 0.22f, 0.29f, 1); place_text(p, PILL_X, PILL_Y[k], 1, 1); }
			if (kind == 1) { dress_in(p, SHAPE_GLYPH, PILL_G[k]); w_set_size(p, 28, 28); w_set_color(p, 1, 1, 1, 1); place_text(p, PILL_X, PILL_Y[k], 1, 1); }
			if (kind == 2) { w_set_size(p, 240, TALL_QUICK); place_text(p, PILL_X, PILL_Y[k] - 36, 0.5f, 1); }
		}
	}
	int now = c->style + 1 + 16 * c->p_layout + 32 * c->p_widget + 64 * c->p_hide;
	if (said != now) {
		for (int k = 0; k < PILLS; k++) {
			Widget *t = kid(l, PILL_ID + (uint32_t)k * 3 + 2);
			uint16_t s[LINE + 8];
			const char *const w[PILLS] = {STYLE_NAMES[text_language ? 1 : 0][c->p_layout ? c->style : STYLE_ORIGINAL], "Quick Panel", "Layout", "Widget", say("Hidden", "Nascoste")};
			Widget *plate = kid(l, PILL_ID + (uint32_t)k * 3);
			bool on = (k == 2 && c->p_layout) || (k == 3 && c->p_widget) || (k == 4 && c->p_hide);
			if (plate && on) w_set_color(plate, 0.10f, 0.52f, 0.86f, 1); // lit, as in the panel
			else if (plate) w_set_color(plate, 0.19f, 0.22f, 0.29f, 1);
			int n = cut(w[k], s, 200);
			s[n] = 0;
			if (!t) continue;
			w_set_size(t, 240, TALL_QUICK);
			w_set_text(t, s, n);
			w_set_color(t, 1, 1, 1, 1);
		}
		said = now;
	}
	Widget *second = kid(l, PILL_ID + 3), *picture2 = kid(l, PILL_ID + 4), *word2 = kid(l, PILL_ID + 5);
	if (second && picture2 && word2) { put_alpha(second, c->shade); put_alpha(picture2, c->shade); put_alpha(word2, c->shade); }
	put_alpha(l, what == NOTHING && c->menu);
	if (what != NOTHING || !c->menu) { was = in->touch; moved = true; return; }
	if (in->touch && !was) { x0 = in->tx; y0 = in->ty; moved = false; }
	if (in->touch && (absf(in->tx - x0) > 20 || absf(in->ty - y0) > 20)) moved = true;
	if (!in->touch && was && !moved) for (int k = 0; k < PILLS; k++) if (absf(x0 - PILL_X) < 44 && absf(y0 - PILL_Y[k]) < 41) {
		if (k == 1 && c->shade) up(SHADE);
		if (k == 2) c->p_layout = !c->p_layout;
		if (k == 3) c->p_widget = !c->p_widget;
		if (k == 4) c->p_hide = !c->p_hide;
		if (k > 1) home_config_changed = 1;
		if (!k) { c->p_layout = 1; c->style = style_next(c->style, 1); home_config_changed = 1; }
	}
	was = in->touch;
}

static void seen(const Input *in) { pad_was = in->buttons; was_ok = in->ok; was_back = in->back; }
void over_frame(Config *c, const Names *names, uint32_t gen, const Input *in) {
	static struct { bool down, bad; float x, y; } edge; // a finger that comes in from the top
	Widget *menu = w_quick(), *now = menu ? menu : home_host();
	if (now != host) { // the quick menu came or went, and what was on it with it
		if (what != NOTHING) { pad_strip = 0; if (what == TORCH) sys_ask(ASK_BRIGHT, sys.bright < 0 ? 60 : sys.bright); }
		if (!menu && now && kid(now, OVER_LAYER)) w_set_alpha(kid(now, OVER_LAYER), 0);
		host = now;
		quick = menu != 0;
		what = NOTHING;
		failed = tall = false;
		drop_layer();
	}
	faces(c, names);
	if (host && !in->stop) { if (quick) pills(c, in); else toast(); }
	if (rest) rest--;
	uint32_t pressed = in->buttons & ~pad_was;
	if (what == NOTHING && host && !in->stop && (menu || home_front)) {
		bool select = in->buttons & 1;
		if (c->shade && (menu ? pressed & 1 : select && pressed & 0x40)) up(SHADE);
		else if (c->news && !menu && select && pressed & 0x10) up(NEWS);
		if (in->touch && !edge.down) { edge.bad = in->ty < 226; edge.x = in->tx; edge.y = in->ty; }
		if (c->shade && in->touch && !edge.bad && edge.y - in->ty > 14 && absf(in->tx - edge.x) < edge.y - in->ty) {
			edge.bad = true;
			up(SHADE);
			finger.down = finger.moved = true; // the same finger goes on
			finger.act = A_NONE;
			pulled = true;
			finger.x = in->tx;
			finger.y = finger.y0 = in->ty;
		}
	}
	edge.down = in->touch;
	if (what != NOTHING && (in->stop || !ready())) {
		if (what == TORCH) sys_ask(ASK_BRIGHT, sys.bright < 0 ? 60 : sys.bright);
		what = NOTHING;
		pad_strip = 0;
		if (host && kid(host, OVER_LAYER)) { w_set_alpha(kid(host, OVER_LAYER), 0); if (layer && piece(0)) w_ghost(piece(0), true); }
	}
	if (what == NOTHING) { seen(in); return; }
	pad_inject = 0;
	pad_strip = 0xFFF; // nothing for what is under it
	if (what == TORCH) {
		if (down > 0.5f && (pressed || (in->touch && !finger.down))) { sys_ask(ASK_BRIGHT, sys.bright < 0 ? 60 : sys.bright); what = SHADE; down = 0; fresh = true; seen(in); }
		else down += 0.05f;
		finger.down = in->touch;
	} else {
		if ((pulled || pushed) && !in->touch) { // let go: it stays if it is far enough
			bool stays = down > (pushed ? 0.8f : 0.35f);
			pulled = pushed = finger.down = false;
			if (!stays) leave();
		}
		if (!pulled && !leaving && what == SHADE && in->touch && finger.down && finger.moved && finger.act != A_BRIGHT && finger.act != A_VOLUME && in->ty > finger.y0 + 14) pushed = true;
		if (pushed) {
			down = 1 - (in->ty - finger.y0) / (COMPACT + (FULL - COMPACT) * long_);
			down = down < 0 ? 0 : down > 1 ? 1 : down;
		} else if (pulled) {
			float far = 272 - in->ty;
			down = far < COMPACT ? far / COMPACT : 1;
			tall = far > COMPACT + 60; // further than its short form: the whole of it
		} else if (!leaving && down > 0.6f) { keys(c, names, gen, in); if (what == SHADE || what == NEWS) touch(c, in); }
		else if (!in->touch) finger.down = false;
		if (what != TORCH && !pulled && !pushed) down += ((leaving ? 0.0f : 1.0f) - down) * 0.24f;
		if (absf(down - 1) < 0.004f) down = 1;
		float to = tall || c->tall ? 1 : 0;
		long_ += (to - long_) * 0.24f;
		if (absf(to - long_) < 0.004f) long_ = to;
		if (hold && !--hold) sure = 0;
	}
	if (news_gen != news_seen) {
		__sync_synchronize();
		news_shown = news_ready;
		news_seen = news_gen;
		news_top = 0;
		tapped = -1;
		if (what == NEWS) { row = news_shown.count > 0; col = 0; }
	}
	plane_n = text_n = left_n = hits = rows = 0;
	for (int i = 0; i < PLANES + TEXTS; i++) drawn[i] = false;
	put_alpha(layer, 1);
	Widget *glass = piece(0); // as large as the panel: while it is there it keeps the finger from what is under it
	if (glass) w_ghost(glass, false);
	if (what == TORCH) { slide = 0; box(0, 0, 960, 544, 1, 1, 1, 1, 1); }
	else if (what == SHADE) draw_shade(c, names, in);
	else draw_news(in);
	if (leaving && down < 0.02f) { what = NOTHING; tall = false; long_ = 0; put_alpha(layer, 0); pad_strip = 0; if (glass) w_ghost(glass, true); }
	for (int i = 0; i < PLANES + TEXTS; i++) if (!drawn[i]) { Widget *w = piece(i); if (w) put_alpha(w, 0); }
	seen(in);
}
