// The page in Settings > Theme & Background: its rows and its words, in English and Italian.
#include "rla.h"

int text_language;

typedef struct { const char *key, *title[2], *hint[2]; const char *const *items[2]; int count; } Row; // count 0: a switch
#define PAIR(n, ...) static const char *const n[] = {__VA_ARGS__}
#define T(x) {x##_EN, x##_IT}

PAIR(PRESET_EN, "Your own", "Vita", "With names", "Android", "PS2 PSBBN", "PS3 XMB", "PS4", "PS5", "Vitaflix", "Switchvita", "Wiivita", "Cinema", "Arcade", "Minimal", "Sector K", "Clock");
PAIR(PRESET_IT, "Personalizzato", "Vita", "Con etichette", "Android", "PS2 PSBBN", "PS3 XMB", "PS4", "PS5", "Vitaflix", "Switchvita", "Wiivita", "Cinema", "Sala giochi", "Minimale", "Sector K", "Orologio");
PAIR(VIEW_EN, "Vita grid", "Grid with names", "Tidy grid, 5 x 2", "List, two columns", "Compact list", "One big bubble", "Honeycomb", "Ring",
	"Cross", "Carousel", "Wheel", "Dock", "Clock", "Stairs", "Edges", "Wave", "Row of tiles", "Row along the top", "Large tiles", "Shelves", "Browser");
PAIR(VIEW_IT, "Griglia Vita", "Griglia con etichette", "Griglia ordinata, 5 x 2", "Elenco a due colonne", "Elenco compatto", "Bolla in primo piano", "Nido d'ape", "Anello",
	"Croce", "Carosello", "Ruota", "Dock", "Orologio", "Scala", "Ai bordi", "Onda", "Fila di riquadri", "Fila in alto", "Riquadri grandi", "Scaffali", "Browser");
PAIR(PAGE_EN, "Like the others", "Vita grid", "Grid with names", "Tidy grid, 5 x 2", "List, two columns", "Compact list", "One big bubble", "Honeycomb", "Ring",
	"Cross", "Carousel", "Wheel", "Dock", "Clock", "Stairs", "Edges", "Wave", "Row of tiles", "Row along the top", "Large tiles", "Shelves", "Browser");
PAIR(PAGE_IT, "Come le altre", "Griglia Vita", "Griglia con etichette", "Griglia ordinata, 5 x 2", "Elenco a due colonne", "Elenco compatto", "Bolla in primo piano", "Nido d'ape", "Anello",
	"Croce", "Carosello", "Ruota", "Dock", "Orologio", "Scala", "Ai bordi", "Onda", "Fila di riquadri", "Fila in alto", "Riquadri grandi", "Scaffali", "Browser");
PAIR(PAGES_EN, "As on the Vita", "All on one page", "Dashboards and drawer");
PAIR(PAGES_IT, "Come sulla Vita", "Tutto in una pagina", "Dashboard e cassetto");
PAIR(SORT_EN, "As on the home screen", "From A to Z");
PAIR(SORT_IT, "Come nella home", "Dalla A alla Z");
PAIR(SHAPE_EN, "Vita bubble", "Square", "Rounded square", "Flat circle", "Hexagon", "Cut corners");
PAIR(SHAPE_IT, "Bolla Vita", "Riquadro", "Riquadro smussato", "Cerchio piatto", "Esagono", "Angoli tagliati");
PAIR(SIZE_EN, "Small", "Normal", "Large");
PAIR(SIZE_IT, "Piccola", "Normale", "Grande");
PAIR(COLOR_EN, "White", "Cyan", "Magenta", "Amber", "Green", "Red", "Blue", "Grey");
PAIR(COLOR_IT, "Bianco", "Ciano", "Magenta", "Ambra", "Verde", "Rosso", "Blu", "Grigio");
PAIR(LEVEL_EN, "Off", "Light", "Strong");
PAIR(LEVEL_IT, "Spento", "Leggero", "Forte");
static const Row LOOK[] = {
	{"preset", {"Style", "Stile"}, {"A complete look: it sets the view and all the options below.", "Un aspetto completo: imposta la vista e tutte le opzioni qui sotto."}, T(PRESET), PRESET_COUNT + 1},
	{"view", {"View", "Vista"}, {"How the bubbles are laid out: animations are Engram's. Cross, Carousel, Wheel and Dock turn around the bubble selected with the buttons.",
		"Come sono disposte le bolle: le animazioni sono di Engram. Croce, Carosello, Ruota e Dock girano intorno alla bolla selezionata con i tasti."}, T(VIEW), VIEW_COUNT},
	{"pages", {"Pages", "Pagine"}, {"All on one page: every app in a page that scrolls. Dashboards and drawer: pages side by side, as on a phone, with the apps and widgets you choose; Square or a long touch opens the menu.",
		"Tutto in una pagina: ogni app in una pagina che scorre. Dashboard e cassetto: pagine affiancate come su un telefono, con le app e i widget che scegli; Quadrato o un tocco lungo apre il menu."}, T(PAGES), 3},
	{"sort", {"Order of the Apps", "Ordine delle app"}, {"On the page with all the apps and in the drawer.", "Nella pagina con tutte le app e nel cassetto."}, T(SORT), 2},
};
static const Row BUBBLE_ROWS[] = {
	{"shape", {"Shape", "Forma"}, {"The Vita's round bubbles, or the icon alone cut to a shape. Folders stay as they are.",
		"Le bolle rotonde della Vita, oppure la sola icona ritagliata. Le cartelle restano come sono."}, T(SHAPE), 6},
	{"size", {"Size", "Grandezza"}, {"It applies to every view but the Vita grid.", "Vale per tutte le viste tranne la griglia Vita."}, T(SIZE), 3},
	{"zoom", {"Enlarge the Selected One", "Ingrandisci la selezionata"}, {"The bubble selected with the buttons grows.", "La bolla selezionata con i tasti cresce."}, T(LEVEL), 3},
	{"dim", {"Dim the Others", "Attenua le altre"}, {"The bubbles that are not selected fade a little.", "Le bolle non selezionate si affievoliscono un po'."}, T(LEVEL), 3},
};
static const Row TEXT_ROWS[] = {
	{"labels", {"Names", "Etichette"}, {"The names of the apps, where the view has room for them. They take the place of the Vita's own.", "I nomi delle app, dove la vista ha posto. Prendono il posto di quelli della Vita."}, {0, 0}, 0},
	{"text", {"Text Size", "Grandezza del testo"}, {"The size of names and page titles.", "La grandezza di etichette e titoli delle pagine."}, T(SIZE), 3},
	{"color", {"Colour", "Colore"}, {"The colour of names, clock and page titles.", "Il colore di etichette, orologio e titoli delle pagine."}, T(COLOR), 8},
};
PAIR(QUICK_EN, "Mute", "Stay Awake", "Torch", "Vita Discover", "Settings", "Music", "Standby", "Photos");
PAIR(QUICK_IT, "Muto", "Resta acceso", "Torcia", "Vita Discover", "Impostazioni", "Musica", "Standby", "Foto");
PAIR(GLASS_EN, "Solid", "Glass", "Clear Glass");
PAIR(GLASS_IT, "Pieno", "Vetro", "Vetro chiaro");
#define QUICK_ROW(n) {"q" #n, {"Button " #n, "Tasto " #n}, {"One of the four buttons always in sight.", "Uno dei quattro tasti sempre in vista."}, T(QUICK), 8}
static const Row PANEL_ROWS[] = {
	{"shade", {"Quick Panel", "Pannello rapido"}, {"Swipe down from the top of the home screen, or press SELECT + Down. In a game: hold PS, then SELECT or the same swipe.",
		"Scorri giù dal bordo alto della schermata principale, o premi SELECT + Giù. In un gioco: tieni premuto PS, poi SELECT o lo stesso gesto."}, {0, 0}, 0},
	{"tall", {"Always Open in Full", "Apri sempre intero"}, {"Without this, swipe again, press Down or Triangle to see the rest.", "Se è spento, scorri ancora, premi Giù o Triangolo per vedere il resto."}, {0, 0}, 0},
	{"glass", {"Background", "Sfondo"}, {"How much of what is behind shows through.", "Quanto si vede di quello che c'è dietro."}, T(GLASS), 3},
	QUICK_ROW(1), QUICK_ROW(2), QUICK_ROW(3), QUICK_ROW(4),
	{"music", {"Music", "Musica"}, {"The song that is playing and its buttons.", "Il brano in ascolto e i suoi tasti."}, {0, 0}, 0},
	{"launch", {"Applications", "Applicazioni"}, {"Six of your choice. Choose them in the panel itself, with Square.", "Sei a tua scelta. Si scelgono nel pannello stesso, con Quadrato."}, {0, 0}, 0},
	{"power", {"Power", "Alimentazione"}, {"Standby, restart and turn off.", "Standby, riavvio e spegnimento."}, {0, 0}, 0},
	{"day", {"24-Hour Clock", "Orologio 24 ore"}, {"For the time in the panel.", "Per l'ora nel pannello."}, {0, 0}, 0},
};
#define FEED_ROW(n) {"feed" #n, {0, 0}, {"The latest headlines of this source. Add your own in AutoPlugin Rt.", "Gli ultimi titoli di questa fonte. Le tue si aggiungono da AutoPlugin Rt."}, {0, 0}, 0}
static const Row NEWS_ROWS[] = {
	{"news", {"Vita Discover", "Vita Discover"}, {"A page of news: SELECT + Up on the home screen, or its button in the quick panel. Most sources need iTLS-Enso.",
		"Una pagina di notizie: SELECT + Su nella schermata principale, o il suo tasto nel pannello rapido. Quasi tutte le fonti richiedono iTLS-Enso."}, {0, 0}, 0},
	FEED_ROW(1), FEED_ROW(2), FEED_ROW(3), FEED_ROW(4), FEED_ROW(5), FEED_ROW(6),
};
static const Row MORE_ROWS[] = {
	{"dots", {"Hide the Page Dots", "Nascondi i puntini delle pagine"}, {"The column of dots beside the pages.", "La colonna di puntini accanto alle pagine."}, {0, 0}, 0},
	{"combo", {"Change View with Buttons", "Cambia vista con i tasti"}, {"On the home screen, SELECT + R for the next view and SELECT + L for the one before.", "Dalla home, SELECT + R per la vista dopo e SELECT + L per quella prima."}, {0, 0}, 0},
	{"enabled", {"Personalised Home Screen", "Schermata personalizzata"}, {"It turns itself off after two starts that did not finish. Turn it on again and restart the Vita. The reason may be in ur0:data/rtlivearea/log.txt",
		"Si spegne da solo dopo due avvii non finiti. Riaccendilo e riavvia la Vita. Il motivo può essere in ur0:data/rtlivearea/log.txt"}, {0, 0}, 0},
};
static const struct { const char *id, *title[2]; const Row *rows; int count; } SECTIONS[] = {
	{"look", {"", ""}, LOOK, 4},
	{"bubbles", {"Bubbles", "Bolle"}, BUBBLE_ROWS, 4},
	{"text", {"Text", "Testo"}, TEXT_ROWS, 3},
	{"pages", {"A View for Each Page", "Una vista per pagina"}, 0, PAGE_VIEWS},
	{"panel", {"Quick Panel", "Pannello rapido"}, PANEL_ROWS, 11},
	{"news", {"Vita Discover", "Vita Discover"}, NEWS_ROWS, FEEDS + 1},
	{"more", {"Other", "Altro"}, MORE_ROWS, 3},
};
#define SECTION_COUNT ((int)(sizeof SECTIONS / sizeof *SECTIONS))

// ---- small strings ----
static int len(const char *s) { int n = 0; while (s[n]) n++; return n; }
static const char *after(const char *s, const char *start) { while (*start) if (*s++ != *start++) return 0; return s; }
static bool eq(const char *a, const char *b) { a = after(a, b); return a && !*a; }
static int number(const char *s) { // the whole of s, -1 if it isn't one
	int n = 0;
	if (!*s || len(s) > 2) return -1;
	for (; *s; s++) { if (*s < '0' || *s > '9') return -1; n = n * 10 + *s - '0'; }
	return n;
}
typedef struct { char *out; int n, size; bool full; } Out;
static void put(Out *o, const char *s) {
	int n = len(s);
	if (o->n + n >= o->size) { o->full = true; return; }
	while (*s) o->out[o->n++] = *s++;
	o->out[o->n] = 0;
}
static void put_number(Out *o, int v) {
	char s[3] = {v > 9 ? (char)('0' + v / 10) : (char)('0' + v), v > 9 ? (char)('0' + v % 10) : 0, 0};
	put(o, s);
}

// ---- the rows ----
// Ids: rla_t_<key> title, rla_h_<key> hint, rla_i_<key>x<n> item, rla_s_<section>. Two lists with the
// same item ids crash Settings (Engram's finding), so the key is part of them.
static void list(Out *o, const char *key, int page, int count) {
	const char *const open[4] = {"<list id=\"rla_", "\" title=\"rla_t_", "\" icon=\"tex_spanner\" hint=\"rla_h_", "\" key=\"/CONFIG/RTLA/"};
	if (!count) put(o, "<toggle_switch id=\"rla_");
	for (int i = 0; i < 4; i++) {
		if (i || count) put(o, open[i]);
		put(o, key);
		if (page) put_number(o, page);
	}
	if (!count) { put(o, "\"/>"); return; }
	put(o, "\">");
	for (int i = 0; i < count; i++) {
		put(o, "<list_item id=\"rla_i_");
		for (int k = 0; k < 2; k++) {
			put(o, key);
			if (page) put_number(o, page);
			put(o, "x");
			put_number(o, i);
			put(o, k ? "\" value=\"" : "\" title=\"rla_i_");
		}
		put_number(o, i);
		put(o, "\"/>");
	}
	put(o, "</list>");
}

// ---- Sony's apps ----
int apps_count;
AppId apps[APPS_MAX];
bool apps_icons;
static char app_names[APPS_MAX][40];
void apps_load(const char *t, int size) { // "NPXS10003 Browser" and a line break
	apps_count = 0;
	for (int p = 0; p < size && apps_count < APPS_MAX;) {
		int end = p;
		while (end < size && t[end] != '\n') end++;
		if (end - p > ID_SIZE && t[p] == 'N' && t[p + ID_SIZE - 1] == ' ') {
			for (int i = 0; i < ID_SIZE; i++) apps[apps_count].id[i] = i < ID_SIZE - 1 ? t[p + i] : 0;
			int n = 0;
			for (int i = p + ID_SIZE; i < end && n < 39; i++) app_names[apps_count][n++] = t[i];
			app_names[apps_count++][n] = 0;
		}
		p = end + 1;
	}
}
static void app_rows(Out *o) {
	put(o, "<setting_list id=\"rtlivearea_apps\" title=\"rla_s_apps\" icon=\"tex_spanner\">");
	for (int i = 0; i < apps_count; i++) {
		const char *id = apps[i].id;
		const char *const parts[] = {"<setting_list id=\"rla_app_", id, "\" title=\"rla_a_", id, "\" icon=\"", apps_icons ? "tex_rla_" : "tex_spanner", apps_icons ? id : "",
			"\"><toggle_switch id=\"rla_open_", id, "\" title=\"rla_t_open\" icon=\"tex_spanner\" hint=\"rla_h_open\" key=\"/CONFIG/RTLA/open", id, "\"/>"};
		for (unsigned k = 0; k < sizeof parts / sizeof *parts; k++) put(o, parts[k]);
		if (!eq(id, SETTINGS_ID)) {
			put(o, "<toggle_switch id=\"rla_hide_"); put(o, id);
			put(o, "\" title=\"rla_t_hide\" icon=\"tex_spanner\" hint=\"rla_h_hide\" key=\"/CONFIG/RTLA/hide"); put(o, id); put(o, "\"/>");
		}
		put(o, "</setting_list>");
	}
	put(o, "</setting_list>");
}

int settings_rows(char *out, int size) {
	Out o = {out, 0, size, false};
	put(&o, "<setting_list id=\"rtlivearea_settings\" title=\"rla_s_main\" icon=\"tex_spanner\">");
	for (int s = 0; s < SECTION_COUNT; s++) {
		if (s) {
			put(&o, "<setting_list id=\"rla_l_");
			put(&o, SECTIONS[s].id);
			put(&o, "\" title=\"rla_s_");
			put(&o, SECTIONS[s].id);
			put(&o, "\" icon=\"tex_spanner\">");
		}
		for (int r = 0; r < SECTIONS[s].count; r++) {
			if (SECTIONS[s].rows) list(&o, SECTIONS[s].rows[r].key, 0, SECTIONS[s].rows[r].count);
			else list(&o, "page", r + 1, VIEW_COUNT + 1);
		}
		if (s) put(&o, "</setting_list>");
	}
	put(&o, "</setting_list>");
	if (apps_count) app_rows(&o);
	return o.full ? 0 : o.n;
}

const char *text_for(const char *id) {
	static char page[24];
	int l = text_language ? 1 : 0;
	if (!(id = after(id, "rla_"))) return 0;
	const char *key = after(id, "a_");
	if (key) {
		for (int i = 0; i < apps_count; i++) if (eq(key, apps[i].id)) return app_names[i];
		return 0;
	}
	if (eq(id, "s_apps")) return l ? "Applicazioni ufficiali" : "Official Applications";
	if (eq(id, "t_open")) return l ? "Apri ora" : "Open Now";
	if (eq(id, "h_open")) return l ? "Si apre subito, anche se è nascosta dalla home. L'interruttore torna spento da solo." : "It opens at once, even when hidden from the home screen. The switch goes back by itself.";
	if (eq(id, "t_hide")) return l ? "Nascondi dalla home" : "Hide from the Home Screen";
	if (eq(id, "h_hide")) return l ? "Non viene disinstallata e il suo posto resta suo: spegni l'interruttore per rivederla." : "It isn't uninstalled and keeps its place: turn this off to see it again.";
	key = after(id, "s_");
	if (key) {
		if (eq(key, "main")) return l ? "Schermata principale" : "Home Screen";
		for (int s = 0; s < SECTION_COUNT; s++) if (eq(key, SECTIONS[s].id)) return SECTIONS[s].title[l];
		return 0;
	}
	const char *t = after(id, "t_"), *h = after(id, "h_"), *item = after(id, "i_");
	key = t ? t : h ? h : item;
	if (!key) return 0;
	const char *p = after(key, "page");
	if (p && *p >= '0' && *p <= '9') {
		if (item) {
			while (*p && *p != 'x') p++;
			int n = *p ? number(p + 1) : -1;
			return n >= 0 && n <= VIEW_COUNT ? (l ? PAGE_IT : PAGE_EN)[n] : 0;
		}
		int n = number(p);
		if (n < 1 || n > PAGE_VIEWS) return 0;
		if (h) return l ? "La vista di questa pagina della home." : "The view of this page of the home screen.";
		Out o = {page, 0, sizeof page, false};
		put(&o, l ? "Pagina " : "Page ");
		put_number(&o, n);
		return page;
	}
	for (int s = 0; s < SECTION_COUNT; s++)
		for (int r = 0; SECTIONS[s].rows && r < SECTIONS[s].count; r++) {
			const Row *row = &SECTIONS[s].rows[r];
			if (item) {
				const char *x = after(item, row->key);
				int n = x && *x == 'x' ? number(x + 1) : -1;
				if (n >= 0 && n < row->count) return row->items[l][n];
			} else if (eq(key, row->key)) return h ? row->hint[l] : row->title[l] ? row->title[l] : FEED[number(row->key + 4) - 1].name;
		}
	return 0;
}

// ---- where it goes ----
static const char *seek(const char *s, const char *end, const char *what) {
	int n = len(what);
	for (; s + n <= end; s++) {
		int i = 0;
		while (i < n && s[i] == what[i]) i++;
		if (i == n) return s;
	}
	return 0;
}
// Last in the list of Theme & Background: before the tag that closes it
const char *settings_place(const char *xml, int size) {
	const char *end = xml + size, *p = seek(xml, end, "theme_settings_plugin");
	if (!p || seek(xml, end, "rtlivearea_settings")) return 0;
	p = seek(xml, end, "<setting_list id=\"theme_settings\"");
	for (int depth = 0; p;) {
		const char *open = seek(p, end, "<setting_list"), *close = seek(p, end, "</setting_list>");
		if (!close) return 0;
		if (open && open < close) {
			const char *tag = seek(open, end, ">");
			if (tag && tag[-1] != '/') depth++;
			p = open + 13;
		} else {
			if (--depth <= 0) return close;
			p = close + 15;
		}
	}
	return 0;
}
