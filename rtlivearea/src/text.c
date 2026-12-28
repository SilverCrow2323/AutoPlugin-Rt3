// The page in Settings > Theme & Background: its rows and its words, in English and Italian.
#include "rla.h"

int text_language;

typedef struct { const char *key, *title[2], *hint[2]; const char *const *items[2]; int count; } Row; // count 0: a switch
#define TYPED -1 // written with the keyboard
#define PAIR(n, ...) static const char *const n[] = {__VA_ARGS__}
#define T(x) {x##_EN, x##_IT}

PAIR(STYLE_EN, "The Vita's Own", "", "Android", "VitaFlix", "PSVBBN", "", "Custom LiveArea", "OSDPS2");
PAIR(STYLE_IT, "Quella della Vita", "", "Android", "VitaFlix", "PSVBBN", "", "Custom LiveArea", "OSDPS2");
PAIR(APAGES_EN, "All on one page", "Dashboards and drawer");
PAIR(APAGES_IT, "Tutto in una pagina", "Dashboard e cassetto");
PAIR(ASHAPE_EN, "Square", "Rounded square", "Circle", "Hexagon", "Cut corners");
PAIR(ASHAPE_IT, "Quadrato", "Quadrato smussato", "Cerchio", "Esagono", "Angoli tagliati");
PAIR(ABACK_EN, "The theme's own", "Dusk", "Teal", "Coral", "Black");
PAIR(ABACK_IT, "Quello del tema", "Crepuscolo", "Petrolio", "Corallo", "Nero");
PAIR(ACCENT_EN, "Red", "Blue", "Green", "Orange", "Violet");
PAIR(ACCENT_IT, "Rosso", "Blu", "Verde", "Arancio", "Viola");
PAIR(OSD_EN, "Blue", "Violet", "Green", "Grey");
PAIR(OSD_IT, "Blu", "Viola", "Verde", "Grigio");
PAIR(BBN_EN, "Blue", "Silver", "Violet", "Black");
PAIR(BBN_IT, "Blu", "Argento", "Viola", "Nero");
PAIR(CORNER_EN, "None", "Clock", "Day", "Battery", "Free Space");
PAIR(CORNER_IT, "Nessuno", "Orologio", "Giorno", "Batteria", "Spazio libero");
PAIR(SIZE_EN, "Small", "Normal", "Large");
PAIR(SIZE_IT, "Piccola", "Normale", "Grande");
static const Row LOOK[] = {
	{"style", {"LiveArea Style", "Stile LiveArea"}, {"What the home screen looks like. The page of the chosen style, below, has its options.",
		"Com'è fatta la schermata principale. La pagina dello stile scelto, qui sotto, ha le sue opzioni."}, T(STYLE), STYLE_COUNT},
	{"intro", {"Start Animation and Sound", "Animazione e suono d'avvio"}, {"Each style has its own. It is shown once, when the Vita has started. Any button ends it.", "Ogni stile ha i suoi. Si vede una volta, quando la Vita è partita. Un tasto qualsiasi la chiude."}, {0, 0}, 0},
};
#define CORNER_HINT {"Beside the bubbles of the Vita's own style. It is there on every page.", "Accanto alle bolle dello stile della Vita. C'è in ogni pagina."}
static const Row CORNER_ROWS[] = {
	{"w1", {"Top Left", "In alto a sinistra"}, CORNER_HINT, T(CORNER), CORNER_COUNT},
	{"w2", {"Top Right", "In alto a destra"}, CORNER_HINT, T(CORNER), CORNER_COUNT},
	{"w3", {"Bottom Left", "In basso a sinistra"}, CORNER_HINT, T(CORNER), CORNER_COUNT},
	{"w4", {"Bottom Right", "In basso a destra"}, CORNER_HINT, T(CORNER), CORNER_COUNT},
};
static const Row ANDROID_ROWS[] = {
	{"a_pages", {"Pages", "Pagine"}, {"Dashboards and drawer: pages side by side, with the apps and widgets you choose. Square or a long touch opens the menu.",
		"Dashboard e cassetto: pagine affiancate, con le app e i widget che scegli. Quadrato o un tocco lungo apre il menu."}, T(APAGES), 2},
	{"a_back", {"Background", "Sfondo"}, {"Behind the icons.", "Dietro le icone."}, T(ABACK), 5},
	{"a_shape", {"Icons", "Icone"}, {"The shape they are cut to.", "La forma in cui sono ritagliate."}, T(ASHAPE), 5},
	{"a_size", {"Icon Size", "Grandezza icone"}, {"In the dashboards and in the drawer.", "Nelle dashboard e nel cassetto."}, T(SIZE), 3},
	{"a_labels", {"Names", "Nomi"}, {"Under the icons.", "Sotto le icone."}, {0, 0}, 0},
};
static const Row FLIX_ROWS[] = {
	{"f_accent", {"Colour", "Colore"}, {"Of the title.", "Del titolo."}, T(ACCENT), 5},
	{"f_art", {"Large Picture", "Immagine grande"}, {"The start picture of the chosen app, behind its name.", "L'immagine di avvio dell'app scelta, dietro il suo nome."}, {0, 0}, 0},
	{"f_info", {"Description", "Descrizione"}, {"Vita Discover, Downloads gets them. You can write your own in ur0:data/rtlivearea/info/<title id>.txt",
		"Si scaricano da Scaricamenti, in Vita Discover. Puoi scrivere le tue in ur0:data/rtlivearea/info/<title id>.txt"}, {0, 0}, 0},
};
static const Row BBN_ROWS[] = {
	{"b_color", {"Colour", "Colore"}, {"Of the background and its lights.", "Dello sfondo e delle sue luci."}, T(BBN), 4},
	{"b_lights", {"Lights", "Luci"}, {"They move slowly behind the channels.", "Si muovono piano dietro i canali."}, {0, 0}, 0},
	{"b_info", {"Description", "Descrizione"}, {"Two lines under the name, when there is one.", "Due righe sotto il nome, quando c'è."}, {0, 0}, 0},
};
static const Row OSD_ROWS[] = {
	{"o_color", {"Colour", "Colore"}, {"Of the background and its lights.", "Dello sfondo e delle sue luci."}, T(OSD), 4},
};
static const Row APP_ROWS[] = {
	{"launcher", {"App", "App"}, {"It opens as soon as the Vita has started and each time you would go back to the home screen. For the Vita's own: hold L on the way back, or while the Vita starts.",
		"Si apre appena la Vita è partita e ogni volta che torneresti alla schermata principale. Per avere quella della Vita: tieni premuto L tornando indietro, o durante l'avvio."}, {0, 0}, LAUNCHERS_MAX},
};
#define FEED_ROW(n) {"feed" #n, {0, 0}, {"The latest headlines of this source.", "Gli ultimi titoli di questa fonte."}, {0, 0}, 0}
#define OWN_ROW(n) {"own" #n, {"Add a Source (" #n ")", "Aggiungi una fonte (" #n ")"}, {"", ""}, {0, 0}, TYPED}
static const Row NEWS_ROWS[] = {
	{"news", {"Vita Discover", "Vita Discover"}, {"A page of news: SELECT + Up on the home screen, or its button in the quick panel. Most sources need iTLS-Enso.",
		"Una pagina di notizie: SELECT + Su nella schermata principale, o il suo tasto nel pannello rapido. Quasi tutte le fonti richiedono iTLS-Enso."}, {0, 0}, 0},
	FEED_ROW(1), FEED_ROW(2), FEED_ROW(3), FEED_ROW(4), FEED_ROW(5), FEED_ROW(6), FEED_ROW(7), FEED_ROW(8), FEED_ROW(9), FEED_ROW(10), FEED_ROW(11), FEED_ROW(12), FEED_ROW(13), FEED_ROW(14),
	OWN_ROW(1), OWN_ROW(2), OWN_ROW(3), OWN_ROW(4), OWN_ROW(5), OWN_ROW(6),
};
// The last two do something and go back by themselves
static const Row GET_ROWS[] = {
	{"auto_news", {"News: Automatic", "Notizie: automatico"}, {"AutoPlugin Rt gets them in the background while it is open, a few times a day. They are there for Vita Discover also without iTLS-Enso.",
		"Le prende AutoPlugin Rt in sottofondo mentre è aperto, qualche volta al giorno. Così Vita Discover le ha anche senza iTLS-Enso."}, {0, 0}, 0},
	{"auto_info", {"Game Descriptions: Automatic", "Descrizioni dei giochi: automatico"}, {"AutoPlugin Rt looks on Wikipedia for the games that have none, once a day while it is open. VitaFlix and PSVBBN show them.",
		"AutoPlugin Rt cerca su Wikipedia i giochi che non ne hanno, una volta al giorno mentre è aperto. VitaFlix e PSVBBN le mostrano."}, {0, 0}, 0},
	{"get_news", {"Download the News Now", "Scarica ora le notizie"}, {"Opens AutoPlugin Rt, which gets those of the sources that are on. The switch goes back by itself.",
		"Apre AutoPlugin Rt, che prende quelle delle fonti accese. L'interruttore torna spento da solo."}, {0, 0}, 0},
	{"get_info", {"Download the Descriptions Now", "Scarica ora le descrizioni"}, {"Opens AutoPlugin Rt, which looks for all the games without one. The switch goes back by itself.",
		"Apre AutoPlugin Rt, che cerca tutti i giochi senza descrizione. L'interruttore torna spento da solo."}, {0, 0}, 0},
};
PAIR(GLASS_EN, "Solid", "Glass", "Clear Glass");
PAIR(GLASS_IT, "Pieno", "Vetro", "Vetro chiaro");
static const Row PANEL_ROWS[] = { // which of the plugin's parts it is: also in Preferences
	{"tall", {"Always Open It Whole", "Aprilo sempre intero"}, {"Off: the first pull shows the buttons and the two bars, the next one the rest.", "Spento: il primo gesto mostra i tasti e le due barre, il secondo il resto."}, {0, 0}, 0},
	{"glass", {"Background", "Sfondo"}, {"How much is seen through it.", "Quanto si vede attraverso."}, T(GLASS), 3},
	{"music", {"Music", "Musica"}, {"The track being played and its buttons.", "Il brano in corso e i suoi tasti."}, {0, 0}, 0},
	{"launch", {"Your Applications", "Le tue app"}, {"Six places for the ones you choose: Square on one of them changes it.", "Sei posti per quelle che scegli: Quadrato su uno di loro lo cambia."}, {0, 0}, 0},
	{"power", {"Standby, Restart, Turn Off", "Standby, Riavvia, Spegni"}, {"The last row.", "L'ultima riga."}, {0, 0}, 0},
};
static const Row MORE_ROWS[] = { // what is off is neither drawn nor listened to
	{"p_layout", {"Layouts", "Layout"}, {"Off: always the Vita's own home screen, whatever the chosen style.", "Spento: sempre la schermata principale della Vita, qualunque sia lo stile scelto."}, {0, 0}, 0},
	{"p_widget", {"LiveArea Widgets", "Widget LiveArea"}, {"Those in the corners of the Vita's own home screen.", "Quelli negli angoli della schermata principale della Vita."}, {0, 0}, 0},
	{"p_hide", {"Hidden Applications", "App nascoste"}, {"Off: all of them are seen again. The choices are kept.", "Spento: si rivedono tutte. Le scelte restano."}, {0, 0}, 0},
	{"shade", {"Quick Panel", "Quick Panel"}, {"The panel from the top of the screen. Its page has the options.", "Il pannello dal bordo alto dello schermo. La sua pagina ha le opzioni."}, {0, 0}, 0},
	{"menu", {"Buttons in the Quick Menu", "Tasti nel menu rapido"}, {"Beside what you see while holding PS: style, Quick Panel, and three that turn on and off the layouts, the widgets and the hidden applications.",
		"Accanto a quello che vedi tenendo premuto PS: stile, Quick Panel e tre che accendono e spengono layout, widget e app nascoste."}, {0, 0}, 0},
	{"combo_on", {"SELECT + Left or Right", "SELECT + Sinistra o Destra"}, {"Changes the style from the home screen.", "Cambia lo stile dalla schermata principale."}, {0, 0}, 0},
	{"enabled", {"The Whole Plugin", "Tutto il plugin"}, {"It turns itself off after two starts that did not finish. Turn it on again and restart the Vita. The reason may be in ur0:data/rtlivearea/log.txt",
		"Si spegne da solo dopo due avvii non finiti. Riaccendilo e riavvia la Vita. Il motivo può essere in ur0:data/rtlivearea/log.txt"}, {0, 0}, 0},
};
enum { S_MAIN, S_LAYOUT, S_WIDGET, S_PANEL, S_APPS, S_NEWS, S_MORE }; // the first ones, in their places below
static const struct { const char *id, *title[2]; const Row *rows; int count, style, in; const char *note[2]; } SECTIONS[] = { // style: whose page it is. in: the page it is on
	{"main", {"Home Screen", "Schermata principale"}, 0, 0, -1, -1, {0, 0}},
	{"layout", {"Change Layout", "Cambio layout"}, LOOK, 2, -1, S_MAIN, {0, 0}},
	{"widget", {"LiveArea Widgets", "Widget LiveArea"}, CORNER_ROWS, 4, -1, S_MAIN, {"In the corners of the Vita's own home screen. With Android they go on the dashboards: hold Square there, then Put a widget here.",
		"Negli angoli della schermata principale della Vita. Con Android stanno nelle dashboard: lì tieni premuto Quadrato, poi Metti un widget qui."}},
	{"panel", {"Quick Panel", "Quick Panel"}, PANEL_ROWS, 5, -1, S_MAIN, {"Drag it down with a finger from the top of the home screen, or press SELECT + Down; drag it back up to close it. In a game: hold PS, then the same.",
		"Trascinalo giù col dito dal bordo alto della schermata principale, o premi SELECT + Giù; trascinalo su per chiuderlo. In un gioco: tieni premuto PS, poi lo stesso."}},
	{"apps", {"System Applications", "App di sistema"}, 0, 0, -1, S_MAIN, {"Open them from here, or hide their bubbles. What is hidden leaves no hole: the other bubbles of the page move up. No folder is needed.",
		"Aprile da qui, o nascondi le loro bolle. Chi è nascosto non lascia buchi: le altre bolle della pagina si avvicinano. Non servono cartelle."}},
	{"news", {"Vita Discover", "Vita Discover"}, NEWS_ROWS, 1 + FEEDS + FEEDS_OWN, -1, S_MAIN, {0, 0}},
	{"more", {"Preferences", "Preferenze"}, MORE_ROWS, 7, -1, S_MAIN, {"The parts of the plugin that are in use. Turn off those you do not need. For Vita Discover: its first switch.",
		"Le parti del plugin in uso. Spegni quelle che non ti servono. Per Vita Discover: il suo primo interruttore."}},
	{"android", {"Android Area", "Android Area"}, ANDROID_ROWS, 5, STYLE_ANDROID, S_LAYOUT, {0, 0}},
	{"flix", {"VitaFlix", "VitaFlix"}, FLIX_ROWS, 3, STYLE_FLIX, S_LAYOUT, {0, 0}},
	{"bbn", {"PSVBBN", "PSVBBN"}, BBN_ROWS, 3, STYLE_BBN, S_LAYOUT, {0, 0}},
	{"osd", {"OSDPS2", "OSDPS2"}, OSD_ROWS, 1, STYLE_OSD, S_LAYOUT, {0, 0}},
	{"app", {"Custom LiveArea", "Custom LiveArea"}, APP_ROWS, 1, STYLE_APP, S_LAYOUT, {0, 0}},
	{"get", {"Downloads", "Scaricamenti"}, GET_ROWS, 4, -1, S_NEWS, {0, 0}},
};
// Their pictures, white on a tile: tex_rla_i_<the first six letters of the section>
const struct Symbol SYMBOL[SYMBOLS] = {{"i_main", G_STYLE, 70, 90, 200}, {"i_layout", G_BOX, 105, 70, 200}, {"i_widget", G_PLUS, 20, 140, 160}, {"i_panel", G_SUN, 230, 160, 20}, {"i_apps", G_GEAR, 90, 100, 115}, {"i_news", G_NEWS, 215, 110, 30},
	{"i_more", G_TOOLS, 60, 130, 90}, {"i_androi", G_STYLE, 70, 165, 80}, {"i_flix", G_FILM, 200, 30, 40}, {"i_bbn", G_GLOBE, 40, 110, 190}, {"i_osd", G_PAD, 40, 50, 130}, {"i_app", G_PLAY, 150, 80, 170}, {"i_get", G_DOWN, 30, 125, 200},
	{"i_intro", G_NOTE, 190, 60, 130}};
char pictures_said[200];
#define SECTION_COUNT ((int)(sizeof SECTIONS / sizeof *SECTIONS))

// ---- small strings ----
static int len(const char *s) { int n = 0; while (s[n]) n++; return n; }
static const char *after(const char *s, const char *start) { while (*start) if (*s++ != *start++) return 0; return s; }
static bool eq(const char *a, const char *b) { a = after(a, b); return a && !*a; }
static int number(const char *s) { // the whole of s, -1 if it isn't one
	int n = 0;
	if (!*s || len(s) > 3) return -1;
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
	char s[4];
	int n = 0;
	if (v > 99) s[n++] = (char)('0' + v / 100);
	if (v > 9) s[n++] = (char)('0' + v / 10 % 10);
	s[n++] = (char)('0' + v % 10);
	s[n] = 0;
	put(o, s);
}

// ---- the rows ----
// Ids: rla_t_<key> title, rla_h_<key> hint, rla_i_<key>x<n> item, rla_s_<section>. Two lists with the
// same item ids crash Settings (Engram's finding), so the key is part of them.
static void list(Out *o, const char *key, int count, const char *icon) {
	if (count == TYPED) { // no hint: Sony's rows of this kind have none
		if (eq(key, "own1")) put(o, "<label id=\"rla_n_own\" title=\"rla_n_own\"/>");
		const char *const parts[] = {"<text_field id=\"rla_", key, "\" title=\"rla_t_", key, "\" icon=\"", icon, "\" key=\"/CONFIG/RTLA/", key, "\" keyboard_type=\"basic_latin\" max_length=\"183\"/>"};
		for (unsigned i = 0; i < sizeof parts / sizeof *parts; i++) put(o, parts[i]);
		return;
	}
	const char *const open[4] = {"<list id=\"rla_", "\" title=\"rla_t_", "\" hint=\"rla_h_", "\" key=\"/CONFIG/RTLA/"};
	if (!count) put(o, "<toggle_switch id=\"rla_");
	for (int i = 0; i < 4; i++) {
		if (i == 2) { put(o, "\" icon=\""); put(o, icon); }
		if (i || count) put(o, open[i]);
		put(o, key);
	}
	if (!count) { put(o, "\"/>"); return; }
	put(o, "\">");
	bool style = eq(key, "style");
	static const uint8_t SHOWN[] = {STYLE_ORIGINAL, STYLE_ANDROID, STYLE_FLIX, STYLE_BBN, STYLE_OSD, STYLE_APP}; // Custom and PSP2XMB are no longer offered
	for (int k = 0; k < (style ? (int)sizeof SHOWN : count); k++) {
		int i = style ? SHOWN[k] : k;
		put(o, "<list_item id=\"rla_i_");
		for (int part = 0; part < 2; part++) {
			put(o, key);
			put(o, "x");
			put_number(o, i);
			put(o, part ? "\" value=\"" : "\" title=\"rla_i_");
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
	for (int i = 0; i < apps_count; i++) {
		const char *id = apps[i].id, *tex = apps_icons ? "tex_rla_" : "tex_spanner", *mine = apps_icons ? id : "";
		const char *const parts[] = {"<setting_list id=\"rla_app_", id, "\" title=\"rla_a_", id, "\" icon=\"", tex, mine,
			"\"><toggle_switch id=\"rla_open_", id, "\" title=\"rla_t_open\" icon=\"", tex, mine, "\" hint=\"rla_h_open\" key=\"/CONFIG/RTLA/open", id, "\"/>"};
		for (unsigned k = 0; k < sizeof parts / sizeof *parts; k++) put(o, parts[k]);
		if (!eq(id, SETTINGS_ID)) {
			put(o, "<toggle_switch id=\"rla_hide_"); put(o, id);
			put(o, "\" title=\"rla_t_hide\" icon=\""); put(o, tex); put(o, mine); put(o, "\" hint=\"rla_h_hide\" key=\"/CONFIG/RTLA/hide"); put(o, id); put(o, "\"/>");
		}
		put(o, "</setting_list>");
	}
}

// ---- the apps that can take the place of the home screen ----
int launchers_count;
AppId launchers[LAUNCHERS_MAX];
static char launcher_names[LAUNCHERS_MAX][40];
void launchers_load(const char *t, int size) { // "PCSE00001 Name" and a line break
	launchers_count = 0;
	for (int p = 0; p < size && launchers_count < LAUNCHERS_MAX;) {
		int end = p;
		while (end < size && t[end] != '\n') end++;
		if (end - p > ID_SIZE && t[p + ID_SIZE - 1] == ' ') {
			for (int i = 0; i < ID_SIZE; i++) launchers[launchers_count].id[i] = i < ID_SIZE - 1 ? t[p + i] : 0;
			int n = 0;
			for (int i = p + ID_SIZE; i < end && n < 39; i++) launcher_names[launchers_count][n++] = t[i];
			while (n && end - p - ID_SIZE > 39 && (launcher_names[launchers_count][n - 1] & 0xC0) == 0x80) n--; // not half a letter
			launcher_names[launchers_count++][n] = 0;
		}
		p = end + 1;
	}
}

int style_now;
static int section_of(const char *id) { // of one of our rows: rla_<key>
	for (int s = 0; s < SECTION_COUNT; s++)
		for (int r = 0; r < SECTIONS[s].count; r++) if (eq(id, SECTIONS[s].rows[r].key)) return s;
	return -1;
}
bool row_belongs(const char *id, int style) {
	if (!id || !(id = after(id, "rla_"))) return true;
	int s = section_of(id);
	return s < 0 || SECTIONS[s].style < 0 || SECTIONS[s].style == style;
}
static const char *state_of(int s, int l) { // the first line of a style's page
	if (SECTIONS[s].style != style_now) return l ? "Non è lo stile in uso: sceglilo prima in Stile LiveArea." : "Not the style in use: choose it first in LiveArea Style.";
	if (style_now == STYLE_APP && !launchers_count) return l ? "L'elenco non c'è ancora: torna alla schermata principale per un minuto." : "The list isn't there yet: go back to the home screen for a minute.";
	return l ? "È lo stile in uso." : "This is the style in use.";
}

static void icon_of(const char *id, char *out) { // tex_rla_i_<id>
	const char *t = apps_icons ? "tex_rla_i_" : "tex_spanner";
	int n = 0;
	while (*t) out[n++] = *t++;
	for (int i = 0; apps_icons && i < 6 && id[i]; i++) out[n++] = id[i];
	out[n] = 0;
}
static void section(Out *o, int s) {
	char icon[24], own[24];
	const char *id = SECTIONS[s].id;
	icon_of(id, icon);
	put(o, "<setting_list id=\""); put(o, s ? "rla_l_" : "rtlivearea_settings"); if (s) put(o, id);
	put(o, "\" title=\"rla_s_"); put(o, id);
	put(o, "\" icon=\""); put(o, icon); put(o, "\">");
	if (SECTIONS[s].style >= 0 || SECTIONS[s].note[0]) { put(o, "<label id=\"rla_n_"); put(o, id); put(o, "\" title=\"rla_n_"); put(o, id); put(o, "\"/>"); }
	for (int r = 0; r < SECTIONS[s].count; r++) {
		const Row *row = &SECTIONS[s].rows[r];
		bool first = eq(row->key, "intro");
		if (first) icon_of("intro", own);
		if (row->count != LAUNCHERS_MAX) list(o, row->key, row->count, first ? own : icon);
		else if (launchers_count) list(o, row->key, launchers_count, icon);
	}
	if (s == S_APPS) app_rows(o);
	for (int k = s + 1; k < SECTION_COUNT; k++) if (SECTIONS[k].in == s && (k != S_APPS || apps_count)) section(o, k);
	if (s == S_MORE) put(o, "<label id=\"rla_n_state\" title=\"rla_n_state\"/>");
	put(o, "</setting_list>");
}
int settings_rows(char *out, int size) {
	Out o = {out, 0, size, false};
	section(&o, S_MAIN);
	return o.full ? 0 : o.n;
}

const char *text_for(const char *id) {
	int l = text_language ? 1 : 0;
	if (!(id = after(id, "rla_"))) return 0;
	const char *key = after(id, "a_");
	if (key) {
		for (int i = 0; i < apps_count; i++) if (eq(key, apps[i].id)) return app_names[i];
		return 0;
	}
	if (eq(id, "t_open")) return l ? "Apri ora" : "Open Now";
	if (eq(id, "h_open")) return l ? "Si apre subito, anche se è nascosta dalla home. L'interruttore torna spento da solo." : "It opens at once, even when hidden from the home screen. The switch goes back by itself.";
	if (eq(id, "t_hide")) return l ? "Nascondi dalla home" : "Hide from the Home Screen";
	if (eq(id, "h_hide")) return l ? "Non viene disinstallata: spegni l'interruttore per rivederla dov'era. Sulla sua pagina le altre bolle occupano il suo posto." : "It isn't uninstalled: turn this off to see it again where it was. The other bubbles of its page take its place.";
	key = after(id, "s_");
	if (key) {
		for (int s = 0; s < SECTION_COUNT; s++) if (eq(key, SECTIONS[s].id)) return SECTIONS[s].title[l];
		return 0;
	}
	key = after(id, "n_");
	if (key && eq(key, "own")) return l ? "Le tue fonti: scrivi l'indirizzo di un feed RSS o Atom, o Nome|indirizzo. Per toglierne una, cancella il testo." : "Your own sources: type the address of an RSS or Atom feed, or Name|address. To remove one, empty it.";
	key = after(id, "t_own");
	if (key && key[0] > '0' && key[0] <= '0' + FEEDS_OWN && !key[1] && own_feeds[key[0] - '1'].name[0]) return own_feeds[key[0] - '1'].name;
	key = after(id, "n_");
	if (key) {
		for (int s = 0; s < SECTION_COUNT; s++) if (eq(key, SECTIONS[s].id)) return SECTIONS[s].style >= 0 ? state_of(s, l) : SECTIONS[s].note[l];
		if (eq(key, "state")) return pictures_said[0] ? pictures_said : l ? "Icone: ancora nessuna notizia dalla schermata principale." : "Icons: nothing heard from the home screen yet.";
		return 0;
	}
	const char *t = after(id, "t_"), *h = after(id, "h_"), *item = after(id, "i_");
	key = t ? t : h ? h : item;
	if (!key) return 0;
	for (int s = 0; s < SECTION_COUNT; s++)
		for (int r = 0; r < SECTIONS[s].count; r++) {
			const Row *row = &SECTIONS[s].rows[r];
			if (item) {
				const char *x = after(item, row->key);
				int n = x && *x == 'x' ? number(x + 1) : -1;
				if (n >= 0 && row->count == LAUNCHERS_MAX) return n < launchers_count ? launcher_names[n] : 0;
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
