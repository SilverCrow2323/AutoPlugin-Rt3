// The page: rows, words in English and Italian, where it goes, and which rows are grey.
#include "sd.h"
int values[V_COUNT] = {[V_ENSO] = 1, [V_FS] = 7, [V_APPS] = 1, 1, 1, 1, 1, 1, 1, 1, 1, 1};
int page_language;

static const char *const KEYS[V_COUNT] = {"target", "enso", "storage", "fs", "armed", "accept", "accept2",
	"a_shell", "a_store", "a_psp", "a_tls", "a_shark", "p_syscall", "p_kubridge", "p_fdfix", "p_download", "p_shell"};
// The names they have in AutoPlugin Rt:3, which downloads and installs them
static const char *const WANTED[V_COUNT - V_APPS] = {"app VITASHELL", "app NEOVITADB", "app PSPEMUCFW", "app SKGTLSE12", "app SHRKBR33D",
	"plugin INSTALLP_DESC_SYSCALL6", "plugin INSTALLP_DESC_KUBRIDGE", "plugin INSTALLP_DESC_FDFIX", "plugin INSTALLP_DESC_DENABLER", "plugin INSTALLP_DESC_PSVSHELL"};
enum { LIST, END, BUTTON, LABEL, CHOICE, ITEM, SWITCH };
typedef struct { int kind; const char *id, *title[2], *hint[2]; int value; } Row; // value: of an item
#define SAME(s) {s, s}
#define NONE {0, 0}
static const Row ROWS[] = {
	{LIST, "main", SAME("Settings Deploy"), NONE, 0},
	{LABEL, "s0", SAME("Settings Deploy"), NONE, 0},
	{LABEL, "s1", {"Built on VitaDeploy, SKGleba's groundbreaking work.", "Basato su VitaDeploy, il lavoro rivoluzionario di SKGleba."}, NONE, 0},
	{LABEL, "s2", {"Without it, none of this would be possible.", "Senza, nulla di tutto questo sarebbe possibile."}, NONE, 0},
	{SWITCH, "armed", {"I know what I'm doing: turn the tools on", "So cosa sto facendo: abilita i tool"}, {"Until it is on, what can change the console stays grey.", "Finché è spento, le voci che modificano la console restano grigie."}, 0},
	{BUTTON, "why", {"? Read this first", "? Leggi prima"}, {"What can go wrong, and who answers for it.", "Cosa può andare storto e chi ne risponde."}, DO_WHY},
	{BUTTON, "credits", {"? Credits", "? Crediti"}, {"Who made what is in here.", "Chi ha fatto quello che c'è qui dentro."}, DO_CREDITS},
	{BUTTON, "files", {"File Manager", "File browser"}, SAME("VitaShell"), DO_FILES},
	{BUTTON, "henkaku", {"Start HENkaku Web Installer", "Lancia HENkaku Web Installer"}, {"Opens the browser at jailbreak.psp2.dev. With Enso it is not needed.", "Apre il browser su jailbreak.psp2.dev. Con Ensō non serve."}, DO_HENKAKU},
	{LIST, "fw", {"Install Firmware", "Installa firmware"}, NONE, 0},
	{LIST, "quick", {"Quick Install: 3.65 with Enso", "Installazione rapida: 3.65 con Ensō"}, NONE, 0},
	{LABEL, "q1", {"1. Checks: battery, first firmware of the console, free space", "1. Controlli: batteria, primo firmware della console, spazio"}, NONE, 0},
	{LABEL, "q2", {"2. Copies ur0:tai to ux0:data/settingsdeploy", "2. Copia ur0:tai in ux0:data/settingsdeploy"}, NONE, 0},
	{LABEL, "q3", {"3. Downloads Sony's 3.65 from SKGleba's server and checks it", "3. Scarica il 3.65 di Sony dal server di SKGleba e lo controlla"}, NONE, 0},
	{LABEL, "q4", {"4. Prepares HENkaku and the essential plugins", "4. Prepara HENkaku e i plugin essenziali"}, NONE, 0},
	{LABEL, "q5", {"5. Installs 3.65 and Enso, then restarts", "5. Installa 3.65 ed Ensō, poi riavvia"}, NONE, 0},
	{SWITCH, "accept", {"I have read it: turn on the button", "Ho letto: abilita il tasto"}, NONE, 0},
	{BUTTON, "quick", {"Install", "Procedi"}, NONE, DO_QUICK},
	{END, 0, NONE, NONE, 0},
	{LIST, "custom", {"Custom Installation", "Installazione personalizzata"}, NONE, 0},
	{CHOICE, "target", SAME("Firmware"), {"Sony's own files, from the server of VitaDeploy by SKGleba.", "File originali Sony, dal server di VitaDeploy di SKGleba."}, 0},
	{ITEM, "target", {"3.65, recommended", "3.65, consigliato"}, NONE, 0}, {ITEM, "target", SAME("3.60"), NONE, 1}, {ITEM, "target", {"3.68, without Enso", "3.68, senza Ensō"}, NONE, 2}, {ITEM, "target", SAME("ud0:PSP2UPDATE/PSP2UPDAT.PUP"), NONE, 3},
	{END, 0, NONE, NONE, 0},
	{SWITCH, "enso", {"Install Enso", "Installa Ensō"}, {"Only for 3.60 and 3.65.", "Solo per 3.60 e 3.65."}, 0},
	{SWITCH, "accept2", {"I have read it: turn on the button", "Ho letto: abilita il tasto"}, NONE, 0},
	{BUTTON, "install", {"Install", "Procedi"}, NONE, DO_INSTALL},
	{END, 0, NONE, NONE, 0},
	{BUTTON, "clean", {"Clean the Update Partition", "Pulisci la partizione aggiornamenti"}, {"Formats ud0: and restarts.", "Formatta ud0: e riavvia."}, DO_CLEAN},
	{END, 0, NONE, NONE, 0},
	{LIST, "apps", {"Applications", "Applicazioni"}, NONE, 0},
	{LABEL, "a0", {"The few that are really needed. What is there already is left as it is.", "Le poche che servono davvero. Quello che c'è già resta com'è."}, NONE, 0},
	{SWITCH, "a_shell", SAME("VitaShell"), {"Files, USB to the PC and FTP. The first one to have.", "File, USB col PC e FTP. La prima da avere."}, 0},
	{SWITCH, "a_store", SAME("NeoVitaDB Downloader"), {"The homebrew catalogue, on the console.", "Il catalogo degli homebrew, sulla console."}, 0},
	{SWITCH, "a_psp", SAME("Adrenaline 8"), {"The whole PSP. Open it once to finish.", "La PSP intera. Aprila una volta per finire."}, 0},
	{SWITCH, "a_tls", SAME("iTLS-Enso"), {"Today's secure sites, for the browser and the apps. Open it once to finish.", "I siti sicuri di oggi, per browser e app. Aprila una volta per finire."}, 0},
	{SWITCH, "a_shark", SAME("ShaRKBR33D"), {"Sony's shader compiler, which most game ports ask for. Open it once to finish.", "Il compilatore di shader di Sony, richiesto da quasi tutti i port. Aprila una volta per finire."}, 0},
	{BUTTON, "apps", {"Install the Chosen Ones", "Installa quelle scelte"}, {"Opens AutoPlugin Rt:3, which downloads them. Wi-Fi is needed.", "Apre AutoPlugin Rt:3, che le scarica. Serve il Wi-Fi."}, DO_APPS},
	{END, 0, NONE, NONE, 0},
	{LIST, "plugs", {"Recommended Plugins", "Plugin consigliati"}, NONE, 0},
	{LABEL, "p0", {"Five, no themes and nothing outdated. Fewer plugins, fewer troubles.", "Cinque, niente temi e niente di superato. Meno plugin, meno guai."}, NONE, 0},
	{SWITCH, "p_syscall", SAME("0syscall6"), {"Starts games and apps made for a later firmware.", "Avvia giochi e app fatti per un firmware più recente."}, 0},
	{SWITCH, "p_kubridge", SAME("Kubridge"), {"Without it the game ports from Android do not start.", "Senza, i port dei giochi Android non partono."}, 0},
	{SWITCH, "p_fdfix", SAME("FdFix"), {"Homebrew apps keep their files open after standby.", "Gli homebrew tengono i file aperti dopo lo standby."}, 0},
	{SWITCH, "p_download", SAME("Download Enabler"), {"The browser downloads any file.", "Il browser scarica qualsiasi file."}, 0},
	{SWITCH, "p_shell", SAME("PSVshell"), {"Speed of the processor, for each game. SELECT + Up.", "Velocità del processore, gioco per gioco. SELECT + Su."}, 0},
	{BUTTON, "plugs", {"Install the Chosen Ones", "Installa quelli scelti"}, {"Opens AutoPlugin Rt:3, which checks for conflicts and writes config.txt. Then restart.", "Apre AutoPlugin Rt:3, che controlla i conflitti e scrive config.txt. Poi riavvia."}, DO_PLUGINS},
	{END, 0, NONE, NONE, 0},
	{LIST, "tools", {"Tools", "Strumenti"}, NONE, 0},
	{BUTTON, "grw0", {"Mount SD2Vita on grw0:", "Monta SD2Vita su grw0:"}, {"Until the Vita is turned off.", "Finché non si spegne la Vita."}, DO_GRW0},
	{LIST, "format", {"Format a Memory", "Formatta una memoria"}, NONE, 0},
	{CHOICE, "storage", {"Memory", "Memoria"}, NONE, 0},
	{ITEM, "storage", SAME("SD2Vita"), NONE, 0}, {ITEM, "storage", SAME("PSVSD"), NONE, 1}, {ITEM, "storage", SAME("USB"), NONE, 2}, {ITEM, "storage", {"Internal memory", "Memoria interna"}, NONE, 3}, {ITEM, "storage", {"Sony memory card", "Memory card Sony"}, NONE, 4},
	{END, 0, NONE, NONE, 0},
	{CHOICE, "fs", {"File System", "File system"}, {"TexFAT is the one Sony uses.", "TexFAT è quello che usa Sony."}, 0},
	{ITEM, "fs", SAME("TexFAT"), NONE, 7}, {ITEM, "fs", SAME("FAT16"), NONE, 6}, {ITEM, "fs", SAME("FAT32"), NONE, 5},
	{END, 0, NONE, NONE, 0},
	{BUTTON, "format", {"Format", "Formatta"}, {"Erases the chosen memory at once.", "Cancella subito la memoria scelta."}, DO_FORMAT},
	{END, 0, NONE, NONE, 0},
	{BUTTON, "battery", {"Reset the Battery Controller", "Azzera il controllore della batteria"}, {"For a wrong percentage. The console turns off at once.", "Per una percentuale sbagliata. La console si spegne subito."}, DO_BATTERY},
	{BUTTON, "avls", {"Automatic Volume Limit On / Off", "Limite automatico del volume sì / no"}, {"On consoles that force it.", "Sulle console che lo impongono."}, DO_AVLS},
	{BUTTON, "idu", {"Turn Demo Mode Off (IDU)", "Disattiva la modalità demo (IDU)"}, {"For shop consoles. Restart afterwards.", "Per le console da esposizione. Poi riavvia."}, DO_IDU},
	{BUTTON, "product", {"Turn Manufacturing Mode Off", "Disattiva la modalità produzione"}, {"For consoles left in it by a repair. Restart afterwards.", "Per console rimaste così dopo una riparazione. Poi riavvia."}, DO_PRODUCT},
	{BUTTON, "engine", {"Test: start our engine", "Prova: avvia il nostro motore"}, {"Changes nothing. A dark screen with some lines, Circle closes it. Once for each start.", "Non modifica nulla. Uno schermo scuro con alcune righe, Cerchio chiude. Una volta per accensione."}, DO_ENGINE},
	{END, 0, NONE, NONE, 0},
	{LABEL, "about", SAME("Settings Deploy " VERSION " - SPDW Factory"), NONE, 0},
	{END, 0, NONE, NONE, 0},
	// the second page, the last entry of Settings
	{LIST, "power", {"End Session", "Termina sessione"}, NONE, 0},
	{LABEL, "w0", {"Save your game first: what is open is closed.", "Prima salva la partita: ciò che è aperto si chiude."}, NONE, 0},
	{BUTTON, "suspend", {"Standby", "Standby"}, {"The console sleeps, and what is open stays there.", "La console dorme, e ciò che è aperto resta lì."}, DO_SUSPEND},
	{BUTTON, "reboot", {"Restart", "Riavvia"}, {"Plugins are loaded again.", "I plugin vengono caricati di nuovo."}, DO_REBOOT},
	{BUTTON, "off", {"Turn Off", "Spegni"}, {"Really off, not in standby.", "Spenta davvero, non in standby."}, DO_OFF},
	{BUTTON, "screen", {"Turn Off the Screen Only", "Spegni solo lo schermo"}, {"Music and downloads go on. A button turns it on again.", "Musica e download continuano. Un tasto lo riaccende."}, DO_SCREEN},
	{BUTTON, "close", {"Close the Open Applications", "Chiudi le applicazioni aperte"}, {"Games and apps, without asking. What is not saved is lost.", "Giochi e app, senza chiedere. Quello che non è salvato si perde."}, DO_CLOSE},
	{END, 0, NONE, NONE, 0},
};
#define ROW_COUNT ((int)(sizeof ROWS / sizeof *ROWS))

static int len(const char *s) { int n = 0; while (s[n]) n++; return n; }
static const char *after(const char *s, const char *start) { while (*start) if (*s++ != *start++) return 0; return s; }
static bool eq(const char *a, const char *b) { a = after(a, b); return a && !*a; }
static int second(void) { int i = 0; while (i < ROW_COUNT && !(ROWS[i].kind == LIST && eq(ROWS[i].id, "power"))) i++; return i; } // where the second page starts

int *value_of(const char *name) {
	for (int i = 0; name && i < V_COUNT; i++) if (eq(name, KEYS[i])) return &values[i];
	return 0;
}
int press_of(const char *id) {
	id = id ? after(id, "sdpl_b_") : 0;
	for (int i = 0; id && i < ROW_COUNT; i++) if (ROWS[i].kind == BUTTON && eq(id, ROWS[i].id)) return ROWS[i].value;
	return DO_NOTHING;
}
// What a row waits for: the switch at the top for those that can change the console, one more for the two that install a firmware
int row_switch(const char *id) {
	const char *b = id ? after(id, "sdpl_b_") : 0, *l = id ? after(id, "sdpl_l_") : 0;
	if (b && (eq(b, "why") || eq(b, "credits") || eq(b, "files") || press_of(id) >= DO_SUSPEND || // these change nothing
		 press_of(id) == DO_NOTHING)) return -1;
	if (b) return eq(b, "quick") ? V_ACCEPT : eq(b, "install") ? V_ACCEPT2 : V_ARMED;
	return l && (eq(l, "fw") || eq(l, "apps") || eq(l, "plugs") || eq(l, "tools")) ? V_ARMED : -1;
}
bool allowed(const char *id) {
	int v = row_switch(id);
	return v < 0 || (values[V_ARMED] && values[v]);
}

typedef struct { char *out; int n, size; bool full; } Out;
static void put(Out *o, const char *s);
int page_wanted(int first, char *out, int size) {
	Out o = {out, 0, size, false};
	for (int i = first; i < first + 5; i++) if (values[i]) { put(&o, WANTED[i - V_APPS]); put(&o, "\n"); }
	return o.full ? 0 : o.n;
}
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
static int rows(char *out, int size, int from, int to) {
	Out o = {out, 0, size, false};
	int open[8], depth = 0;
	for (int i = from; i < to; i++) {
		const Row *r = &ROWS[i];
		static const char *const TAG[] = {"<setting_list id=\"sdpl_l_", "", "<button id=\"sdpl_b_", "<label id=\"sdpl_x_", "<list id=\"", "<list_item id=\"", "<toggle_switch id=\""};
		if (r->kind == END) { depth--; put(&o, open[depth] == LIST ? "</setting_list>" : "</list>"); continue; }
		put(&o, TAG[r->kind]);
		if (r->kind <= LABEL) put(&o, r->id); else put_row(&o, i, "sdpl_r_");
		put(&o, "\" title=\""); put_row(&o, i, "sdpl_t_"); put(&o, "\"");
		if (r->kind == ITEM) { char v[2] = {(char)('0' + r->value), 0}; put(&o, " value=\""); put(&o, v); put(&o, "\"/>"); continue; }
		if (r->kind != LABEL) put(&o, r->kind == LIST && i == second() ? " icon=\"tex_power_save\"" : r->kind == BUTTON ? i > second() ? " icon=\"tex_power_save\"" : " icon=\"tex_format\"" : r->kind == SWITCH ? " icon=\"tex_system\"" : " icon=\"tex_spanner\"");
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
int page_rows(char *out, int size) { return rows(out, size, 0, second()); }
int page_power(char *out, int size) { return rows(out, size, second(), ROW_COUNT); }

// The name of the page in the languages of the Vita, by Sony's numbers
static const char *const NAME[20] = {"本体セットアップ", "Settings Deploy", "Préparer la console", "Preparar la consola", "Konsole einrichten", "Prepara la console", "Console instellen",
	"Preparar a consola", "Подготовка консоли", "본체 설정 도구", "主機部署", "主机部署", "Konsolin käyttöönotto", "Förbered konsolen", "Klargør konsollen", "Klargjør konsollen", "Przygotuj konsolę",
	"Preparar o console", "Settings Deploy", "Konsolu hazırla"};
static const char *const POWER[20] = {"セッションを終了", "End Session", "Terminer la session", "Terminar sesión", "Sitzung beenden", "Termina sessione", "Sessie beëindigen", "Terminar sessão", "Завершить сеанс", "세션 종료", "結束工作階段", "结束会话", "Lopeta istunto", "Avsluta sessionen", "Afslut session", "Avslutt økten", "Zakończ sesję", "Encerrar sessão", "End Session", "Oturumu kapat"};
int page_error, page_code; // why the last button did nothing, and the number the console gave
const char *page_text(const char *id) {
	static const char *const ERRORS[][2] = {
		{"It did not work.", "Non ha funzionato."},
		{"First turn on the switch above.", "Prima accendi la spunta qui sopra."},
		{"The kernel part did not start. Install Settings Deploy again and restart the Vita.", "La parte kernel non è partita. Reinstalla Settings Deploy e riavvia la Vita."},
		{"VitaShell is not installed.", "VitaShell non è installato."},
		{"These tools change the system of the console. Formatting erases a memory. A firmware installation that stops halfway can leave the console unusable, and there is no way back. Charge the battery, copy your data to a PC, and turn plugins off first. No warranty: from here on you decide, and you answer for it.",
		 "Questi strumenti modificano il sistema della console. Formattare cancella una memoria. Un'installazione del firmware che si ferma a metà può rendere la console inutilizzabile, senza rimedio. Prima carica la batteria, copia i dati su un PC e spegni i plugin. Nessuna garanzia: da qui in poi decidi tu e ne rispondi tu."},
		{"This is a test version: the firmware is not installed yet. Nothing was changed.", "Questa è una versione di prova: il firmware non si installa ancora. Non è cambiato nulla."},
		{"Settings Deploy is based on VitaDeploy, the groundbreaking work of SKGleba: without it none of this would be possible. From him come the way to install a firmware, the kernel tools and the server the firmwares are downloaded from. The files are Sony's originals. Thanks also to TheFloW (modoru) and to Team molecule (HENkaku, taiHEN, Enso). Settings Deploy is by sirpips, SPDW Factory.",
		 "Settings Deploy si basa su VitaDeploy, il lavoro rivoluzionario di SKGleba: senza, nulla di tutto questo sarebbe possibile. Sono suoi il modo di installare un firmware, gli strumenti kernel e il server da cui si scaricano i firmware. I file sono gli originali di Sony. Grazie anche a TheFloW (modoru) e al Team molecule (HENkaku, taiHEN, Ensō). Settings Deploy è di sirpips, SPDW Factory."},
		{"This needs AutoPlugin Rt:3, which is not installed.", "Serve AutoPlugin Rt:3, che non è installato."},
		{"Nothing is chosen.", "Non hai scelto nulla."},
	};
	int l = page_language == 5 ? 1 : 0;
	if (!(id = after(id, "sdpl_"))) return 0;
	if (eq(id, "error")) {
		static char said[640];
		Out o = {said, 0, sizeof said, false};
		put(&o, ERRORS[page_error >= 0 && page_error < E_COUNT ? page_error : 0][l]);
		if (page_code) {
			char n[12] = " (00000000)";
			for (int i = 0; i < 8; i++) n[2 + i] = "0123456789ABCDEF"[(uint32_t)page_code >> (28 - 4 * i) & 15];
			put(&o, n);
		}
		return said;
	}
	if (eq(id, "t_000")) return page_language >= 0 && page_language < 20 ? NAME[page_language] : NAME[1];
	if (eq(id, "done")) return l ? "Fatto." : "Done.";
	if ((id[0] != 't' && id[0] != 'h') || id[1] != '_') return 0;
	int n = 0;
	for (int k = 2; k < 5; k++) { if (id[k] < '0' || id[k] > '9') return 0; n = n * 10 + id[k] - '0'; }
	if (id[5] || n >= ROW_COUNT || ROWS[n].kind == END) return 0;
	if (id[0] == 't' && n == second()) return POWER[page_language >= 0 && page_language < 20 ? page_language : 1];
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
static const char *last(const char *p, const char *end) { // where the first page of Settings closes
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
const char *page_place(const char *xml, int size) {
	const char *end = xml + size, *p = seek(xml, end, "<setting_list"), *head = seek(xml, end, "plugin=\"system_settings_plugin\"");
	if (!p || !head || head > p || seek(xml, end, "sdpl_l_main")) return 0;
	const char *henkaku = seek(p, end, "<link id=\"henkaku_settings\""), *over = henkaku ? seek(henkaku, end, "/>") : 0;
	if (over) return over + 2; // right below HENkaku's own settings. Without them, last
	const char *apps = seek(p, end, "<setting_list id=\"rtla_l_main\"");
	return apps ? apps : last(p, end); // and always above RtLiveArea's page
}
const char *page_power_place(const char *xml, int size) {
	const char *end = xml + size, *p = seek(xml, end, "<setting_list");
	return p && !seek(xml, end, "sdpl_l_power") ? last(p, end) : 0;
}
