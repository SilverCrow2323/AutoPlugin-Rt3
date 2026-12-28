// The page: rows, words in English and Italian, and where it goes. The entries are those of VitaDeploy 1.2.3.
#include "sd.h"
int values[V_COUNT] = {[V_TARGET] = 2, [V_TAICFG] = 3, [V_ENSO] = 1, [V_FS] = 7};
int page_language;

static const char *const KEYS[V_COUNT] = {"target", "taicfg", "enso", "backup", "storage", "fs", "armed",
	"vshl", "vdbd", "itls", "yens", "yamt", "adre", "pkgj", "save", "thme", "batf", "rege", "vidr"};
enum { LIST, END, BUTTON, LABEL, CHOICE, ITEM, SWITCH };
typedef struct { int kind; const char *id, *title[2], *hint[2]; int value; } Row; // value: of an item
#define SAME(s) {s, s}
#define NONE {0, 0}
static const Row ROWS[] = {
	{LIST, "main", SAME("VitaDeploy"), NONE, 0},
	{BUTTON, "henkaku", {"Install HENkaku", "Installa HENkaku"}, {"Opens the browser at jailbreak.psp2.dev. With Enso the console already starts with HENkaku.", "Apre il browser su jailbreak.psp2.dev. Con Ensō la console parte già con HENkaku."}, DO_HENKAKU},
	{BUTTON, "files", {"File Manager", "Gestore file"}, {"VitaShell. Without it, the one inside VitaDeploy.", "VitaShell. Se manca, quello dentro VitaDeploy."}, DO_FILES},
	{BUTTON, "get", {"Get VitaDeploy", "Scarica VitaDeploy"}, {"Only for: another OS, App Downloader, internal memory card, near. The rest works without it. It is among the tools of AutoPlugin Rt.", "Serve solo per: altro firmware, Scarica app, memory card interna, near. Il resto funziona senza. È tra gli strumenti di AutoPlugin Rt."}, DO_GET},
	{LIST, "fw", {"Install a Different OS", "Installa un altro firmware"}, NONE, 0},
	{SWITCH, "armed", {"I Know What I Am Doing", "So cosa sto facendo"}, {"The entries marked with ! work only while this is on. It goes off after each one.", "Le voci con ! funzionano solo se è acceso. Dopo ognuna si spegne."}, 0},
	{BUTTON, "quick", {"! Quick 3.65 Install", "! Installa subito 3.65"}, {"Downloads 3.65, with Enso and the recommended plugins, and installs it at once. ur0:tai is replaced.", "Scarica 3.65, con Ensō e i plugin consigliati, e lo installa subito. ur0:tai viene sostituita."}, DO_QUICK},
	{CHOICE, "target", {"Firmware", "Firmware"}, {"The one that Install Selected uses.", "Quello che usa Installa la scelta."}, 0},
	{ITEM, "target", SAME("ud0:PSP2UPDATE/PSP2UPDAT.PUP"), NONE, 0}, {ITEM, "target", {"Download 3.60", "Scarica 3.60"}, NONE, 1}, {ITEM, "target", {"Download 3.65", "Scarica 3.65"}, NONE, 2}, {ITEM, "target", {"Download 3.68", "Scarica 3.68"}, NONE, 3},
	{END, 0, NONE, NONE, 0},
	{CHOICE, "taicfg", {"Plugins to Start With", "Plugin di partenza"}, {"What ur0:tai will hold afterwards.", "Cosa ci sarà poi in ur0:tai."}, 0},
	{ITEM, "taicfg", SAME("ud0:ur0-patch.zip"), NONE, 0}, {ITEM, "taicfg", {"None", "Nessuno"}, NONE, 1}, {ITEM, "taicfg", {"HENkaku only", "Solo HENkaku"}, NONE, 2}, {ITEM, "taicfg", {"Recommended", "Consigliati"}, NONE, 3}, {ITEM, "taicfg", {"Recommended and YAMT", "Consigliati e YAMT"}, NONE, 4},
	{END, 0, NONE, NONE, 0},
	{SWITCH, "enso", {"Install Enso", "Installa Ensō"}, {"Only for 3.60 and 3.65.", "Solo per 3.60 e 3.65."}, 0},
	{BUTTON, "install", {"! Install Selected", "! Installa la scelta"}, {"Installs the firmware chosen above. Keep the battery well charged.", "Installa il firmware scelto qui sopra. Tieni la batteria ben carica."}, DO_INSTALL},
	{BUTTON, "clean", {"! Clean the Update Partition", "! Pulisci la partizione aggiornamenti"}, {"Formats ud0: and restarts.", "Formatta ud0: e riavvia."}, DO_CLEAN},
	{END, 0, NONE, NONE, 0},
	{LIST, "apps", {"App Downloader", "Scarica app"}, NONE, 0},
	{BUTTON, "apps", {"Download the Selected Apps", "Scarica le app scelte"}, {"VitaDeploy opens, downloads and installs them.", "VitaDeploy si apre, le scarica e le installa."}, DO_APPS},
	{SWITCH, "vshl", SAME("VitaShell"), {"File manager.", "Gestore file."}, 0}, {SWITCH, "vdbd", SAME("VitaDB Downloader"), {"A catalogue of homebrew.", "Un catalogo di homebrew."}, 0},
	{SWITCH, "itls", SAME("iTLS-Enso"), {"TLS 1.2 on older firmwares.", "TLS 1.2 sui firmware vecchi."}, 0}, {SWITCH, "yens", {"Enso Installer", "Installer di Ensō"}, {"Permanent HENkaku on 3.60 and 3.65.", "HENkaku permanente su 3.60 e 3.65."}, 0},
	{SWITCH, "yamt", SAME("YAMT"), {"Driver and manager for SD2Vita.", "Driver e gestore per SD2Vita."}, 0}, {SWITCH, "adre", SAME("Adrenaline"), {"PSP and PS1.", "PSP e PS1."}, 0},
	{SWITCH, "pkgj", SAME("PKGj"), {"Installs PKG files on the console.", "Installa file PKG sulla console."}, 0}, {SWITCH, "save", SAME("vita-savemgr"), {"Copies of the saves.", "Copie dei salvataggi."}, 0},
	{SWITCH, "thme", SAME("Custom Themes Manager"), {"Themes.", "Temi."}, 0}, {SWITCH, "batf", SAME("batteryFixer"), {"For batteries that report the wrong charge.", "Per batterie che segnano la carica sbagliata."}, 0},
	{SWITCH, "rege", SAME("Registry Editor"), {"For experts.", "Per esperti."}, 0}, {SWITCH, "vidr", SAME("PSVident"), {"Facts about the console.", "Informazioni sulla console."}, 0},
	{END, 0, NONE, NONE, 0},
	{LIST, "misc", {"Miscellaneous", "Varie"}, NONE, 0},
	{SWITCH, "armed", {"I Know What I Am Doing", "So cosa sto facendo"}, {"The entries marked with ! work only while this is on. It goes off after each one.", "Le voci con ! funzionano solo se è acceso. Dopo ognuna si spegne."}, 0},
	{SWITCH, "backup", {"Use the Backup Server", "Usa il server di riserva"}, {"If downloads fail.", "Se i download falliscono."}, 0},
	{BUTTON, "grw0", {"Mount SD2Vita on grw0:", "Monta SD2Vita su grw0:"}, {"Until the Vita is turned off.", "Finché non si spegne la Vita."}, DO_GRW0},
	{BUTTON, "avls", {"Automatic Volume Limit On / Off", "Limite automatico del volume sì / no"}, {"AutoAVLS, on consoles that force it.", "AutoAVLS, sulle console che lo impongono."}, DO_AVLS},
	{LIST, "format", {"Format a Storage Device", "Formatta una memoria"}, NONE, 0},
	{SWITCH, "armed", {"I Know What I Am Doing", "So cosa sto facendo"}, {"Everything on the chosen memory is erased.", "Tutto quello che c'è sulla memoria scelta viene cancellato."}, 0},
	{CHOICE, "storage", {"Memory", "Memoria"}, NONE, 0},
	{ITEM, "storage", SAME("SD2Vita"), NONE, 0}, {ITEM, "storage", SAME("PSVSD"), NONE, 1}, {ITEM, "storage", SAME("USB"), NONE, 2}, {ITEM, "storage", {"Internal memory", "Memoria interna"}, NONE, 3}, {ITEM, "storage", {"Sony memory card", "Memory card Sony"}, NONE, 4},
	{END, 0, NONE, NONE, 0},
	{CHOICE, "fs", {"File System", "File system"}, {"TexFAT is the one Sony uses.", "TexFAT è quello che usa Sony."}, 0},
	{ITEM, "fs", SAME("TexFAT"), NONE, 7}, {ITEM, "fs", SAME("FAT16"), NONE, 6}, {ITEM, "fs", SAME("FAT32"), NONE, 5},
	{END, 0, NONE, NONE, 0},
	{BUTTON, "format", {"! Format", "! Formatta"}, {"Erases the chosen memory.", "Cancella la memoria scelta."}, DO_FORMAT},
	{END, 0, NONE, NONE, 0},
	{BUTTON, "card", {"! Create an Internal Memory Card", "! Crea una memory card interna"}, {"For the Vita 1000 and PS TV: takes part of the console's own memory, and restarts.", "Per Vita 1000 e PS TV: usa una parte della memoria della console, e riavvia."}, DO_CARD},
	{BUTTON, "battery", {"! Reset the Battery Controller", "! Azzera il controllore della batteria"}, {"For a wrong percentage. The console turns off at once.", "Per una percentuale sbagliata. La console si spegne subito."}, DO_BATTERY},
	{BUTTON, "near", {"! Put VitaDeploy in Place of near", "! Metti VitaDeploy al posto di near"}, {"Writes to vs0: and the bubbles' layout is lost. VitaDeploy asks again.", "Scrive in vs0: e si perde la disposizione delle bolle. VitaDeploy chiede ancora conferma."}, DO_NEAR},
	{BUTTON, "idu", {"! Turn Demo Mode Off (IDU)", "! Disattiva la modalità demo (IDU)"}, {"For shop consoles. Restart afterwards.", "Per le console da esposizione. Poi riavvia."}, DO_IDU},
	{BUTTON, "product", {"! Turn Manufacturing Mode Off", "! Disattiva la modalità produzione"}, {"For consoles left in it by a repair. Restart afterwards.", "Per console rimaste così dopo una riparazione. Poi riavvia."}, DO_PRODUCT},
	{END, 0, NONE, NONE, 0},
	{BUTTON, "reboot", {"Restart", "Riavvia"}, NONE, DO_REBOOT},
	{LABEL, "about", {"SettingsDeploy " VERSION ". The entries are those of VitaDeploy, by SKGleba.", "SettingsDeploy " VERSION ". Le voci sono quelle di VitaDeploy, di SKGleba."}, NONE, 0},
	{END, 0, NONE, NONE, 0},
};
#define ROW_COUNT ((int)(sizeof ROWS / sizeof *ROWS))

static int len(const char *s) { int n = 0; while (s[n]) n++; return n; }
static const char *after(const char *s, const char *start) { while (*start) if (*s++ != *start++) return 0; return s; }
static bool eq(const char *a, const char *b) { a = after(a, b); return a && !*a; }

int *value_of(const char *name) {
	for (int i = 0; name && i < V_COUNT; i++) if (eq(name, KEYS[i])) return &values[i];
	return 0;
}
int press_of(const char *id) {
	id = id ? after(id, "sdpl_b_") : 0;
	for (int i = 0; id && i < ROW_COUNT; i++) if (ROWS[i].kind == BUTTON && eq(id, ROWS[i].id)) return ROWS[i].value;
	return DO_NOTHING;
}
bool needs_arming(int what) {
	for (int i = 0; i < ROW_COUNT; i++) if (ROWS[i].kind == BUTTON && ROWS[i].value == what) return ROWS[i].title[0][0] == '!';
	return false;
}

typedef struct { char *out; int n, size; bool full; } Out;
static void put(Out *o, const char *s) {
	int n = len(s);
	if (o->n + n >= o->size) { o->full = true; return; }
	while (*s) o->out[o->n++] = *s++;
	o->out[o->n] = 0;
}
// Ids: sdpl_<kind>_<id>; words: sdpl_t_<number of the row>, sdpl_h_ for its hint. Each id is there once: two
// alike crash Settings, so the repeated switch has its row's number in it.
static void put_row(Out *o, int i, const char *what) {
	char n[4] = {(char)('0' + i / 100), (char)('0' + i / 10 % 10), (char)('0' + i % 10), 0};
	put(o, what); put(o, n);
}
int page_rows(char *out, int size) {
	Out o = {out, 0, size, false};
	int open[8], depth = 0;
	for (int i = 0; i < ROW_COUNT; i++) {
		const Row *r = &ROWS[i];
		static const char *const TAG[] = {"<setting_list id=\"sdpl_l_", "", "<button id=\"sdpl_b_", "<label id=\"sdpl_x_", "<list id=\"", "<list_item id=\"", "<toggle_switch id=\""};
		if (r->kind == END) { depth--; put(&o, open[depth] == LIST ? "</setting_list>" : "</list>"); continue; }
		put(&o, TAG[r->kind]);
		if (r->kind <= LABEL) put(&o, r->id); else put_row(&o, i, "sdpl_r_");
		put(&o, "\" title=\""); put_row(&o, i, "sdpl_t_"); put(&o, "\"");
		if (r->kind == ITEM) { char v[2] = {(char)('0' + r->value), 0}; put(&o, " value=\""); put(&o, v); put(&o, "\"/>"); continue; }
		if (r->kind != LABEL) put(&o, r->kind == BUTTON ? " icon=\"tex_format\"" : r->kind == SWITCH ? " icon=\"tex_system\"" : " icon=\"tex_spanner\"");
		if (r->hint[0]) { put(&o, " hint=\""); put_row(&o, i, "sdpl_h_"); put(&o, "\""); }
		if (r->kind == CHOICE || r->kind == SWITCH) { put(&o, " key=\"" CATEGORY "/"); put(&o, r->id); put(&o, "\""); }
		if (r->kind == BUTTON) {
			put(&o, " error_dialog_message=\"sdpl_error\"");
			if (r->value == DO_GRW0 || r->value == DO_AVLS || r->value == DO_FORMAT || r->value == DO_IDU || r->value == DO_PRODUCT) put(&o, " success_dialog_message=\"sdpl_done\"");
		}
		if (r->kind == LIST || r->kind == CHOICE) { put(&o, ">"); open[depth++] = r->kind; } else put(&o, "/>");
	}
	return o.full || depth ? 0 : o.n;
}

int page_error, page_code; // why the last button did nothing, and the number the console gave
const char *page_text(const char *id) {
	static const char *const ERRORS[][2] = {
		{"It did not work.", "Non ha funzionato."},
		{"First turn on I Know What I Am Doing. If it looks on already, turn it off and on.", "Prima accendi So cosa sto facendo. Se sembra già acceso, spegnilo e riaccendilo."},
		{"This entry is done by the VitaDeploy app, which is not there. Open Get VitaDeploy: it is among the tools of AutoPlugin Rt.", "Questa voce la esegue l'app VitaDeploy, che non c'è. Apri Scarica VitaDeploy: è tra gli strumenti di AutoPlugin Rt."},
		{"This console came with a newer firmware than that one: it cannot go below it.", "Questa console è uscita con un firmware più nuovo di quello: non può scendere sotto."},
		{"The kernel part did not start. Install SettingsDeploy again from AutoPlugin Rt and restart the Vita.", "La parte kernel non è partita. Reinstalla SettingsDeploy da AutoPlugin Rt e riavvia la Vita."},
	};
	int l = page_language ? 1 : 0;
	if (!(id = after(id, "sdpl_"))) return 0;
	if (eq(id, "error")) {
		static char said[300];
		Out o = {said, 0, sizeof said, false};
		put(&o, ERRORS[page_error >= 0 && page_error < 5 ? page_error : 0][l]);
		if (page_code) {
			char n[12] = " (00000000)";
			for (int i = 0; i < 8; i++) n[2 + i] = "0123456789ABCDEF"[(uint32_t)page_code >> (28 - 4 * i) & 15];
			put(&o, n);
		}
		return said;
	}
	if (eq(id, "done")) return l ? "Fatto." : "Done.";
	if ((id[0] != 't' && id[0] != 'h') || id[1] != '_') return 0;
	int n = 0;
	for (int k = 2; k < 5; k++) { if (id[k] < '0' || id[k] > '9') return 0; n = n * 10 + id[k] - '0'; }
	if (id[5] || n >= ROW_COUNT || ROWS[n].kind == END) return 0;
	return id[0] == 't' ? ROWS[n].title[l] : ROWS[n].hint[l];
}

static const char *seek(const char *s, const char *end, const char *what) {
	int n = len(what);
	for (; s + n <= end; s++) {
		int i = 0;
		while (i < n && s[i] == what[i]) i++;
		if (i == n) return s;
	}
	return 0;
}
const char *page_place(const char *xml, int size) {
	const char *end = xml + size, *p = seek(xml, end, "<setting_list"), *head = seek(xml, end, "plugin=\"system_settings_plugin\"");
	if (!p || !head || head > p || seek(xml, end, "sdpl_l_main")) return 0;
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
