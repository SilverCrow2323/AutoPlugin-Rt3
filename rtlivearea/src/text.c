// The page in Settings > Theme & Background: its rows and its words, in English and Italian.
#include "rla.h"

int text_language;

typedef struct { const char *key, *title[2], *hint[2]; const char *const *items[2]; int count; } Row; // count 0: a switch
#define PAIR(n, ...) static const char *const n[] = {__VA_ARGS__}
#define T(x) {x##_EN, x##_IT}

PAIR(STYLE_EN, "Original", "Custom", "Android", "VitaFlix", "PS2 BBN");
PAIR(STYLE_IT, "Originale", "Custom", "Android", "VitaFlix", "PS2 BBN");
PAIR(VIEW_EN, "Vita grid", "Grid with names", "Tidy grid, 5 x 2", "List, two columns", "Compact list", "One big bubble", "Honeycomb", "Ring",
	"Cross", "Carousel", "Wheel", "Dock", "Clock", "Stairs", "Edges", "Wave", "Row of tiles", "Row along the top", "Large tiles", "Shelves", "Browser");
PAIR(VIEW_IT, "Griglia Vita", "Griglia con etichette", "Griglia ordinata, 5 x 2", "Elenco a due colonne", "Elenco compatto", "Bolla in primo piano", "Nido d'ape", "Anello",
	"Croce", "Carosello", "Ruota", "Dock", "Orologio", "Scala", "Ai bordi", "Onda", "Fila di riquadri", "Fila in alto", "Riquadri grandi", "Scaffali", "Browser");
PAIR(PAGE_EN, "Like the others", "Vita grid", "Grid with names", "Tidy grid, 5 x 2", "List, two columns", "Compact list", "One big bubble", "Honeycomb", "Ring",
	"Cross", "Carousel", "Wheel", "Dock", "Clock", "Stairs", "Edges", "Wave", "Row of tiles", "Row along the top", "Large tiles", "Shelves", "Browser");
PAIR(PAGE_IT, "Come le altre", "Griglia Vita", "Griglia con etichette", "Griglia ordinata, 5 x 2", "Elenco a due colonne", "Elenco compatto", "Bolla in primo piano", "Nido d'ape", "Anello",
	"Croce", "Carosello", "Ruota", "Dock", "Orologio", "Scala", "Ai bordi", "Onda", "Fila di riquadri", "Fila in alto", "Riquadri grandi", "Scaffali", "Browser");
PAIR(APAGES_EN, "All on one page", "Dashboards and drawer");
PAIR(APAGES_IT, "Tutto in una pagina", "Dashboard e cassetto");
PAIR(ASHAPE_EN, "Square", "Rounded square", "Circle", "Hexagon", "Cut corners");
PAIR(ASHAPE_IT, "Quadrato", "Quadrato smussato", "Cerchio", "Esagono", "Angoli tagliati");
PAIR(ABACK_EN, "The theme's own", "Dusk", "Teal", "Coral", "Black");
PAIR(ABACK_IT, "Quello del tema", "Crepuscolo", "Petrolio", "Corallo", "Nero");
PAIR(ACCENT_EN, "Red", "Blue", "Green", "Orange", "Violet");
PAIR(ACCENT_IT, "Rosso", "Blu", "Verde", "Arancio", "Viola");
PAIR(BBN_EN, "Blue", "Silver", "Violet", "Black");
PAIR(BBN_IT, "Blu", "Argento", "Viola", "Nero");
PAIR(FONT_EN, "Sony's", "Font A", "Font B", "Font C", "Font D", "Font E", "Font F", "Font G", "Font H");
PAIR(FONT_IT, "Quello di Sony", "Carattere A", "Carattere B", "Carattere C", "Carattere D", "Carattere E", "Carattere F", "Carattere G", "Carattere H");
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
#define FONT_HINT {"The other fonts Sony has put in the console. Letters one of them lacks come from the usual font.", "Gli altri caratteri che Sony ha messo nella console. Le lettere che a uno mancano vengono dal solito."}
static const Row LOOK[] = {
	{"style", {"Style", "Stile"}, {"A whole home screen, each with options of its own below. On the home screen: SELECT with right and left. Original is the Vita's, Custom goes with Engram; with the others Engram rests.",
		"Una schermata principale intera, ognuna con le sue opzioni qui sotto. Dalla home: SELECT con destra e sinistra. Originale è quella della Vita, Custom convive con Engram; con gli altri Engram si mette in pausa."}, T(STYLE), STYLE_COUNT},
	{"sort", {"Order of the Apps", "Ordine delle app"}, {"In the pages of Android, VitaFlix and PS2 BBN.", "Nelle pagine di Android, VitaFlix e PS2 BBN."}, T(SORT), 2},
};
static const Row ANDROID_ROWS[] = {
	{"a_pages", {"Pages", "Pagine"}, {"Dashboards and drawer: pages side by side, with the apps and widgets you choose. Square or a long touch opens the menu.",
		"Dashboard e cassetto: pagine affiancate, con le app e i widget che scegli. Quadrato o un tocco lungo apre il menu."}, T(APAGES), 2},
	{"a_back", {"Background", "Sfondo"}, {"Behind the icons.", "Dietro le icone."}, T(ABACK), 5},
	{"a_shape", {"Icons", "Icone"}, {"The shape they are cut to.", "La forma in cui sono ritagliate."}, T(ASHAPE), 5},
	{"a_size", {"Icon Size", "Grandezza icone"}, {"In the dashboards and in the drawer.", "Nelle dashboard e nel cassetto."}, T(SIZE), 3},
	{"a_labels", {"Names", "Nomi"}, {"Under the icons.", "Sotto le icone."}, {0, 0}, 0},
	{"a_text", {"Text Size", "Grandezza del testo"}, {"Of the names.", "Dei nomi."}, T(SIZE), 3},
	{"a_color", {"Text Colour", "Colore del testo"}, {"Of names and widgets.", "Di nomi e widget."}, T(COLOR), 8},
	{"a_font", {"Font", "Carattere"}, FONT_HINT, T(FONT), 9},
};
static const Row FLIX_ROWS[] = {
	{"f_accent", {"Colour", "Colore"}, {"Of the title.", "Del titolo."}, T(ACCENT), 5},
	{"f_art", {"Large Picture", "Immagine grande"}, {"The start picture of the chosen app, behind its name.", "L'immagine di avvio dell'app scelta, dietro il suo nome."}, {0, 0}, 0},
	{"f_info", {"Description", "Descrizione"}, {"AutoPlugin Rt downloads them, in the page of RtLiveArea. You can write your own in ur0:data/rtlivearea/info/<title id>.txt",
		"Le scarica AutoPlugin Rt, nella pagina di RtLiveArea. Puoi scrivere le tue in ur0:data/rtlivearea/info/<title id>.txt"}, {0, 0}, 0},
	{"f_size", {"Icon Size", "Grandezza icone"}, {"Of the rows.", "Delle file."}, T(SIZE), 3},
	{"f_font", {"Font", "Carattere"}, FONT_HINT, T(FONT), 9},
};
static const Row BBN_ROWS[] = {
	{"b_color", {"Colour", "Colore"}, {"Of the background and its lights.", "Dello sfondo e delle sue luci."}, T(BBN), 4},
	{"b_lights", {"Lights", "Luci"}, {"They move slowly behind the channels.", "Si muovono piano dietro i canali."}, {0, 0}, 0},
	{"b_start", {"Start in the First Channel", "Parti dal primo canale"}, {"Without this it starts from the list of the channels.", "Se è spento si parte dall'elenco dei canali."}, {0, 0}, 0},
	{"b_info", {"Description", "Descrizione"}, {"Two lines under the name, when there is one.", "Due righe sotto il nome, quando c'è."}, {0, 0}, 0},
	{"b_font", {"Font", "Carattere"}, FONT_HINT, T(FONT), 9},
};
static const Row CUSTOM_ROWS[] = {
	{"view", {"Places of the Bubbles", "Disposizione delle bolle"}, {"SELECT with R and L on the home screen. Animations are Engram's.",
		"SELECT con R e L dalla home. Le animazioni sono di Engram."}, T(VIEW), VIEW_COUNT},
	{"shape", {"Shape", "Forma"}, {"The Vita's bubbles, or the icon alone cut to a shape. Folders stay as they are.",
		"Le bolle della Vita, oppure la sola icona ritagliata. Le cartelle restano come sono."}, T(SHAPE), 6},
	{"size", {"Size", "Grandezza"}, {"It applies to every arrangement but the Vita grid.", "Vale per tutte le disposizioni tranne la griglia Vita."}, T(SIZE), 3},
	{"zoom", {"Enlarge the Selected One", "Ingrandisci la selezionata"}, {"The bubble selected with the buttons grows.", "La bolla selezionata con i tasti cresce."}, T(LEVEL), 3},
	{"dim", {"Dim the Others", "Attenua le altre"}, {"The bubbles that are not selected fade a little.", "Le bolle non selezionate si affievoliscono un po'."}, T(LEVEL), 3},
	{"labels", {"Names", "Etichette"}, {"Beside the icons cut to a shape. Sony's bubbles keep their own.", "Accanto alle icone ritagliate. Le bolle di Sony tengono i loro."}, {0, 0}, 0},
	{"text", {"Text Size", "Grandezza del testo"}, {"The size of names and page titles.", "La grandezza di etichette e titoli delle pagine."}, T(SIZE), 3},
	{"color", {"Text Colour", "Colore del testo"}, {"The colour of names, clock and page titles.", "Il colore di etichette, orologio e titoli delle pagine."}, T(COLOR), 8},
	{"dots", {"Hide the Page Dots", "Nascondi i puntini delle pagine"}, {"The column of dots beside the pages.", "La colonna di puntini accanto alle pagine."}, {0, 0}, 0},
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
	FEED_ROW(1), FEED_ROW(2), FEED_ROW(3), FEED_ROW(4), FEED_ROW(5), FEED_ROW(6), FEED_ROW(7), FEED_ROW(8), FEED_ROW(9), FEED_ROW(10), FEED_ROW(11), FEED_ROW(12), FEED_ROW(13), FEED_ROW(14),
};
static const Row MORE_ROWS[] = {
	{"menu", {"Buttons in the Quick Menu", "Tasti nel menu rapido"}, {"Style and Panel, beside the list you see while holding PS.", "Stile e Pannello, accanto all'elenco che vedi tenendo premuto PS."}, {0, 0}, 0},
	{"combo", {"Change with SELECT", "Cambia con SELECT"}, {"SELECT with right and left: the style. In Custom, SELECT with R and L: the places of the bubbles.", "SELECT con destra e sinistra: lo stile. In Custom, SELECT con R e L: la disposizione delle bolle."}, {0, 0}, 0},
	{"enabled", {"Personalised Home Screen", "Schermata personalizzata"}, {"It turns itself off after two starts that did not finish. Turn it on again and restart the Vita. The reason may be in ur0:data/rtlivearea/log.txt",
		"Si spegne da solo dopo due avvii non finiti. Riaccendilo e riavvia la Vita. Il motivo può essere in ur0:data/rtlivearea/log.txt"}, {0, 0}, 0},
};
static const struct { const char *id, *title[2]; const Row *rows; int count; } SECTIONS[] = {
	{"look", {"", ""}, LOOK, 2},
	{"android", {"Android: Options", "Android: opzioni"}, ANDROID_ROWS, 8},
	{"flix", {"VitaFlix: Options", "VitaFlix: opzioni"}, FLIX_ROWS, 5},
	{"bbn", {"PS2 BBN: Options", "PS2 BBN: opzioni"}, BBN_ROWS, 5},
	{"custom", {"Custom: Options", "Custom: opzioni"}, CUSTOM_ROWS, 9},
	{"pages", {"Custom: Places for Each Page", "Custom: disposizione per pagina"}, 0, PAGE_VIEWS},
	{"panel", {"Quick Panel", "Pannello rapido"}, PANEL_ROWS, 11},
	{"news", {"Vita Discover: Sources", "Vita Discover: fonti"}, NEWS_ROWS, FEEDS + 1},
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
