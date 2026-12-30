// The page in Settings: rows, words in English and Italian, and what is chosen.
#include "rla.h"
#define CATEGORY "/CONFIG/RTLA"
int page_language, page_error, page_code;
Config page_config;
State page_state;
int app_count;
static char ids[APPS_MAX][ID_SIZE], names[APPS_MAX][64];

static int len(const char *s) { int n = 0; while (s[n]) n++; return n; }
static const char *after(const char *s, const char *start) { while (*start) if (*s++ != *start++) return 0; return s; }
static bool eq(const char *a, const char *b) { a = after(a, b); return a && !*a; }

// ---- what is chosen
bool config_hidden(const Config *c, const char *id) { for (int i = 0; i < c->count; i++) if (eq(c->hide[i], id)) return true; return false; }
void config_hide(Config *c, const char *id, bool hide) {
	int i = 0;
	while (i < c->count && !eq(c->hide[i], id)) i++;
	if (hide && i == c->count && c->count < APPS_MAX && len(id) == ID_SIZE - 1 && !eq(id, SETTINGS_ID)) { for (int k = 0; k < ID_SIZE; k++) c->hide[c->count][k] = id[k]; c->count++; }
	if (!hide && i < c->count) { c->count--; for (int k = 0; k < ID_SIZE; k++) c->hide[i][k] = c->hide[c->count][k]; }
}
void config_parse(Config *c, const char *t, int size) {
	*c = (Config){.on = 1, .mode = MODE_GROUP};
	for (int p = 0; p < size;) {
		char line[24];
		int n = 0;
		for (; p < size && t[p] != '\n'; p++) if (n < 23 && t[p] > ' ') line[n++] = t[p];
		line[n] = 0;
		p++;
		const char *id = after(line, "hide=");
		if (eq(line, "on=0")) c->on = 0;
		if (eq(line, "mode=1")) c->mode = MODE_PLACE;
		if (id) config_hide(c, id, true);
	}
}
typedef struct { char *out; int n, size; bool full; } Out;
static void put(Out *o, const char *s) {
	int n = len(s);
	if (o->n + n >= o->size) { o->full = true; return; }
	while (*s) o->out[o->n++] = *s++;
	o->out[o->n] = 0;
}
int config_print(const Config *c, char *out, int size) {
	Out o = {out, 0, size, false};
	put(&o, c->on ? "on=1\n" : "on=0\n");
	put(&o, c->mode == MODE_PLACE ? "mode=1\n" : "mode=0\n");
	for (int i = 0; i < c->count; i++) { put(&o, "hide="); put(&o, c->hide[i]); put(&o, "\n"); }
	return o.full ? 0 : o.n;
}

// ---- the apps
void page_apps(const char *t, int size) {
	app_count = 0;
	for (int p = 0; p < size && app_count < APPS_MAX;) {
		int end = p, n = 0;
		while (end < size && t[end] != '\n') end++;
		if (end - p > ID_SIZE && t[p + ID_SIZE - 1] == ' ') {
			for (int i = 0; i < ID_SIZE; i++) ids[app_count][i] = i < ID_SIZE - 1 ? t[p + i] : 0;
			for (int i = p + ID_SIZE; i < end && n < 63; i++) names[app_count][n++] = t[i];
			names[app_count++][n] = 0;
		}
		p = end + 1;
	}
}
// What they do. Which is which: the table of Engram (MIT)
static const struct { const char *id, *what[2]; } WHAT[] = {
	{"NPXS10000", {"Players around you and their gifts. Its servers are off.", "I giocatori vicini e i loro regali. I server sono spenti."}},
	{"NPXS10001", {"Voice and text chat with your friends, also while you play.", "Chat vocale e scritta con gli amici, anche mentre giochi."}},
	{"NPXS10002", {"Sony's store: your purchases and downloads.", "Il negozio di Sony: acquisti e scaricamenti."}},
	{"NPXS10003", {"The web browser. HENkaku's page opens with it.", "Il browser web. La pagina di HENkaku si apre con questo."}},
	{"NPXS10004", {"Camera, pictures and screenshots.", "Fotocamera, immagini e screenshot."}},
	{"NPXS10006", {"Your PlayStation Network friends and their profiles.", "I tuoi amici di PlayStation Network e i loro profili."}},
	{"NPXS10007", {"Small games to learn how the console works.", "Piccoli giochi per imparare a usare la console."}},
	{"NPXS10008", {"All the trophies you have won.", "Tutti i trofei che hai vinto."}},
	{"NPXS10009", {"Plays the music that is on the memory card.", "Riproduce la musica che c'è sulla memoria."}},
	{"NPXS10010", {"Plays the videos that are on the memory card.", "Riproduce i video che ci sono sulla memoria."}},
	{"NPXS10012", {"Plays your PS3 from the Vita.", "Gioca con la tua PS3 dalla Vita."}},
	{"NPXS10013", {"Plays your PS4 from the Vita, or is its second screen.", "Gioca con la tua PS4 dalla Vita, o le fa da secondo schermo."}},
	{"NPXS10014", {"Messages with your PlayStation Network friends.", "I messaggi con gli amici di PlayStation Network."}},
	{"NPXS10026", {"Copies games, saves and media to a PC or a PS3.", "Copia giochi, salvataggi e file su un PC o una PS3."}},
	{"NPXS10072", {"Your e-mail.", "La tua posta elettronica."}},
	{"NPXS10091", {"Appointments, also from an online account.", "Gli appuntamenti, anche da un account online."}},
	{"NPXS10094", {"Limits for children: ages, time and purchases.", "I limiti per i bambini: età, tempo e acquisti."}},
};

// ---- the rows. Ids: rtla_<kind>_<what>; each is there once, two alike crash Settings
// Settings' own pictures, those of the entries of its first page: they are there for sure, ours would not be
static const char *app_icon(const char *id) {
	static const char *const ICON[][2] = {
		{"NPXS10000", "tex_location_information_service"},
		{"NPXS10001", "tex_sound_display"},
		{"NPXS10002", "tex_psn"},
		{"NPXS10003", "tex_network"},
		{"NPXS10004", "tex_themes"},
		{"NPXS10006", "tex_accessibility"},
		{"NPXS10007", "tex_language"},
		{"NPXS10008", "tex_psn"},
		{"NPXS10009", "tex_sound_display"},
		{"NPXS10010", "tex_sound_display"},
		{"NPXS10012", "tex_accessories"},
		{"NPXS10013", "tex_accessories"},
		{"NPXS10014", "tex_notification"},
		{"NPXS10026", "tex_format"},
		{"NPXS10072", "tex_notification"},
		{"NPXS10091", "tex_time_date"},
		{"NPXS10094", "tex_security"},
	};
	for (unsigned i = 0; i < sizeof ICON / sizeof *ICON; i++) if (eq(id, ICON[i][0])) return ICON[i][1];
	return "tex_system";
}
static void row(Out *o, const char *tag, const char *id, const char *title, const char *hint, const char *key, const char *end) {
	put(o, tag); put(o, " id=\"rtla_"); put(o, id); put(o, "\" title=\"rtla_"); put(o, title); put(o, "\"");
	if (hint) { put(o, " hint=\"rtla_"); put(o, hint); put(o, "\""); }
	if (key) { put(o, " key=\"" CATEGORY "/"); put(o, key); put(o, "\""); }
	put(o, end);
}
static const char *join(char *to, const char *a, const char *b) { int n = 0; while (*a) to[n++] = *a++; while (*b) to[n++] = *b++; to[n] = 0; return to; }
int page_rows(char *out, int size) {
	Out o = {out, 0, size, false};
	row(&o, "<setting_list", "l_main", "t_main", 0, 0, " icon=\"tex_system\">");
	row(&o, "<label", "x_1", "t_about1", 0, 0, "/>");
	row(&o, "<label", "x_2", "t_about2", 0, 0, "/>");
	row(&o, "<toggle_switch", "r_on", "t_on", "h_on", "on", " icon=\"tex_system\"/>");
	row(&o, "<list", "r_mode", "t_mode", "h_mode", "mode", " icon=\"tex_spanner\">");
	row(&o, "<list_item", "i_0", "t_mode0", 0, 0, " value=\"0\"/>");
	row(&o, "<list_item", "i_1", "t_mode1", 0, 0, " value=\"1\"/>");
	put(&o, "</list>");
	row(&o, "<button", "b_apply", "t_apply", "h_apply", 0, " icon=\"tex_spanner\" error_dialog_message=\"rtla_error\"/>");
	row(&o, "<label", "x_5", "t_state", 0, 0, "/>");
	row(&o, "<label", "x_3", app_count ? "t_apps" : "t_none", 0, 0, "/>");
	for (int i = 0; i < app_count; i++) {
		char a[24], b[24], k[24];
		row(&o, "<setting_list", join(a, "l_", ids[i]), join(b, "a_", ids[i]), 0, 0, " icon=\"");
		put(&o, app_icon(ids[i])); put(&o, "\">");
		row(&o, "<label", join(a, "d_", ids[i]), join(b, "d_", ids[i]), 0, 0, "/>");
		row(&o, "<button", join(a, "o_", ids[i]), "t_open", 0, 0, " icon=\"");
		put(&o, app_icon(ids[i])); put(&o, "\" error_dialog_message=\"rtla_error\"/>");
		row(&o, "<toggle_switch", join(a, "s_", ids[i]), "t_hide", "h_hide", join(k, "hide", ids[i]), " icon=\"tex_spanner\"/>");
		put(&o, "</setting_list>");
	}
	row(&o, "<label", "x_4", "t_end", 0, 0, "/>");
	put(&o, "</setting_list>");
	return o.full ? 0 : o.n;
}
// The name of the page in the languages of the Vita, by Sony's numbers
static const char *const TITLE[20] = {"システムアプリ", "System Applications", "Applications système", "Aplicaciones del sistema", "Systemanwendungen", "Applicazioni di Sistema", "Systeemapplicaties",
	"Aplicações do sistema", "Системные приложения", "시스템 앱", "系統應用程式", "系统应用程序", "Järjestelmäsovellukset", "Systemprogram", "Systemprogrammer", "Systemprogrammer", "Aplikacje systemowe",
	"Aplicativos do sistema", "System Applications", "Sistem uygulamaları"};
static const struct { const char *id, *text[2]; } WORDS[] = {
	{"t_about1", {"RtLiveArea hides Sony's apps that you don't use.", "RtLiveArea nasconde le app Sony che non usi."}},
	{"t_about2", {"Nothing is uninstalled: from here they always open.", "Non disinstalla nulla: da qui si aprono sempre."}},
	{"t_on", {"Hide the Selected Applications", "Nascondi applicazioni selezionate"}},
	{"h_on", {"Off: all of them come back. The choices are kept.", "Spento: tornano tutte. Le scelte restano."}},
	{"t_mode", {"Mode", "Modalità"}},
	{"h_mode", {"What happens to the space they leave.", "Cosa succede allo spazio che lasciano."}},
	{"t_mode0", {"Group and Hide: no gaps", "Raggruppa e nascondi: niente buchi"}},
	{"t_mode1", {"Hide in Place: the gap stays", "Nascondi sul posto: resta il buco"}},
	{"t_apply", {"Apply and Restart", "Applica e riavvia"}},
	{"h_apply", {"The choices are used at the next start. Close your game first.", "Le scelte valgono dal prossimo avvio. Prima chiudi il gioco."}},
	{"t_apps", {"Choose an app", "Scegli un'app"}},
	{"t_none", {"No list yet: go to the home screen for a minute.", "Elenco non ancora pronto: torna alla home per un minuto."}},
	{"t_open", {"Open the Application", "Avvia l'applicazione"}},
	{"t_hide", {"Hide from the LiveArea", "Nascondi dalla LiveArea"}},
	{"h_hide", {"Then Apply and Restart, on the page before.", "Poi Applica e riavvia, nella pagina prima."}},
	{"t_end", {NAME " - SPDW Factory", NAME " - SPDW Factory"}},
};
const char *page_text(const char *id) {
	static const char *const ERRORS[E_COUNT][2] = {
		{"It did not work. Nothing was changed.", "Non ha funzionato. Non è cambiato nulla."},
		{"The part in the home screen does not answer. Restart the Vita and try again. Nothing was changed.", "La parte nella schermata principale non risponde. Riavvia la Vita e riprova. Non è cambiato nulla."},
		{"The home screen is saving something. Try again in a minute. Nothing was changed.", "La schermata principale sta salvando qualcosa. Riprova tra un minuto. Non è cambiato nulla."},
		{"The database part did not start: ur0:data/rtlivearea/order.suprx. Install the plugin again. Nothing was changed.", "La parte del database non è partita: ur0:data/rtlivearea/order.suprx. Reinstalla il plugin. Non è cambiato nulla."},
		{"The check on the new order failed, so it is not used. Nothing was changed. Send ur0:data/rtlivearea/log.txt", "Il controllo sul nuovo ordine non è riuscito, quindi non viene usato. Non è cambiato nulla. Manda ur0:data/rtlivearea/log.txt"},
		{"The home screen is already like this: there is nothing to apply.", "La schermata principale è già così: non c'è niente da applicare."},
		{"There is no room in ur0:, or it can't be written. Nothing was changed.", "In ur0: non c'è spazio, o non si può scrivere. Non è cambiato nulla."},
	};
	int l = page_language == 5;
	if (!(id = after(id, "rtla_"))) return 0;
	if (eq(id, "t_main")) return TITLE[page_language >= 0 && page_language < 20 ? page_language : 1];
	if (eq(id, "error")) {
		static char said[400];
		Out o = {said, 0, sizeof said, false};
		put(&o, ERRORS[page_error >= 0 && page_error < E_COUNT ? page_error : 0][l]);
		if (page_code) {
			char n[12] = " (00000000)";
			for (int i = 0; i < 8; i++) n[2 + i] = "0123456789ABCDEF"[(uint32_t)page_code >> (28 - 4 * i) & 15];
			put(&o, n);
		}
		return said;
	}
	if (eq(id, "t_state")) { // how the last time went: it is read here, no file has to be taken off the console
		static const char *const STATE[S_COUNT][2] = {
			{"Last time: not used yet.", "Ultima volta: mai usato."},
			{"Last time: the new order is ready, it waits for the restart.", "Ultima volta: il nuovo ordine è pronto, aspetta il riavvio."},
			{"Last time: the new order is in, the home screen is being checked.", "Ultima volta: il nuovo ordine è al suo posto, controllo la schermata principale."},
			{"Last time: after the restart the new order was not accepted.", "Ultima volta: dopo il riavvio il nuovo ordine non è stato accettato."},
			{"Last time: all right. Hidden apps: ", "Ultima volta: tutto a posto. App nascoste: "},
			{"Last time: the home screen put the icons back by itself. Still hidden: ", "Ultima volta: la schermata principale ha rimesso le icone da sola. Ancora nascoste: "},
			{"Last time: three starts did not finish, the order of before is back.", "Ultima volta: tre avvii non finiti, è tornato l'ordine di prima."},
		};
		static char said[400];
		Out o = {said, 0, sizeof said, false};
		int w = page_state.what, e = w - S_ERROR;
		if (e >= 0 && e < E_COUNT) { put(&o, l ? "Ultima volta: " : "Last time: "); put(&o, ERRORS[e][l]); }
		else put(&o, STATE[w > 0 && w < S_COUNT ? w : 0][l]);
		if (w == S_HIDDEN || w == S_SHOWN_AGAIN) { char n[4] = {(char)('0' + page_state.hidden / 10 % 10), (char)('0' + page_state.hidden % 10), 0}; put(&o, page_state.hidden > 9 ? n : n + 1); }
		if (page_state.code) {
			char n[12] = " (00000000)";
			for (int i = 0; i < 8; i++) n[2 + i] = "0123456789ABCDEF"[(uint32_t)page_state.code >> (28 - 4 * i) & 15];
			put(&o, n);
		}
		return said;
	}
	for (unsigned i = 0; i < sizeof WORDS / sizeof *WORDS; i++) if (eq(id, WORDS[i].id)) return WORDS[i].text[l];
	const char *a = after(id, "a_"), *d = after(id, "d_");
	for (int i = 0; a && i < app_count; i++) if (eq(a, ids[i])) return names[i];
	for (unsigned i = 0; d && i < sizeof WHAT / sizeof *WHAT; i++) if (eq(d, WHAT[i].id)) return WHAT[i].what[l];
	return d ? l ? "Un'app del sistema di Sony." : "One of Sony's system apps." : 0;
}
int page_get(const char *name) {
	const char *id = name ? after(name, "hide") : 0;
	if (id) return config_hidden(&page_config, id);
	return name && eq(name, "on") ? page_config.on : name && eq(name, "mode") ? page_config.mode : 0;
}
bool page_set(const char *name, int value) {
	const char *id = name ? after(name, "hide") : 0;
	if (id) { config_hide(&page_config, id, value != 0); return true; }
	if (name && eq(name, "on")) { page_config.on = value != 0; return true; }
	if (name && eq(name, "mode") && value >= 0 && value <= MODE_PLACE) { page_config.mode = value; return true; }
	return false;
}
int page_press(const char *id, const char **app) {
	if (!id || !(id = after(id, "rtla_"))) return DO_NOTHING;
	if (eq(id, "b_apply")) return DO_APPLY;
	const char *o = after(id, "o_");
	for (int i = 0; o && i < app_count; i++) if (eq(o, ids[i])) { *app = ids[i]; return DO_OPEN; }
	return DO_NOTHING;
}

static const char *seek(const char *s, const char *end, const char *what) {
	int n = len(what);
	for (; s + n <= end; s++) { int i = 0; while (i < n && s[i] == what[i]) i++; if (i == n) return s; }
	return 0;
}
static const char *after_list(const char *p, const char *end) { // p is where a list opens: where it has closed
	for (int depth = 0;;) {
		const char *open = seek(p, end, "<setting_list"), *close = seek(p, end, "</setting_list>");
		if (!close) return 0;
		if (open && open < close) {
			const char *tag = seek(open, end, ">");
			if (tag && tag[-1] != '/') depth++;
			p = open + 13;
		} else {
			if (--depth <= 0) return close + 15;
			p = close + 15;
		}
	}
}
const char *page_place(const char *xml, int size) { // in the first page of Settings, below HENkaku's own; without it, last
	const char *end = xml + size, *p = seek(xml, end, "<setting_list"), *head = seek(xml, end, "plugin=\"system_settings_plugin\"");
	if (!p || !head || head > p || seek(xml, end, "rtla_l_main")) return 0;
	// HENkaku's settings, Settings Deploy, then this one: whichever plugin comes first
	const char *deploy = seek(p, end, "<setting_list id=\"sdpl_l_main\"");
	if (deploy) return after_list(deploy, end);
	const char *henkaku = seek(p, end, "<link id=\"henkaku_settings\""), *over = henkaku ? seek(henkaku, end, "/>") : 0;
	if (over) return over + 2;
	for (int depth = 0;;) {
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
}
