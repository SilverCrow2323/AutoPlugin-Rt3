#include "page.h"
int page_console = 1, page_error;

// Ids are there once: two alike crash Settings
static const char ROWS[] =
	"<setting_list id=\"rtxp_list\" title=\"rtxp_t_name\" icon=\"tex_spanner\">"
	"<button id=\"rtxp_b_files\" title=\"rtxp_t_files\" hint=\"rtxp_h_files\" icon=\"tex_system\" error_dialog_message=\"rtxp_error\"/>"
	"<button id=\"rtxp_b_shell\" title=\"rtxp_t_shell\" hint=\"rtxp_h_shell\" icon=\"tex_system\" error_dialog_message=\"rtxp_error\"/>"
	"<label id=\"rtxp_x_about\" title=\"rtxp_t_about\"/>"
	"</setting_list>";
enum { ENGLISH, ITALIAN, FRENCH, SPANISH, GERMAN, PORTUGUESE, LANGUAGES };
static const struct { const char *id, *word[LANGUAGES]; } TEXT[] = {
	{"rtxp_t_files", {"Open File Manager", "Apri File Manager", "Ouvrir File Manager", "Abrir File Manager", "File Manager öffnen", "Abrir File Manager"}},
	{"rtxp_h_files", {"All the memories, copy, move, pictures, music, video, archives, VPK, FTP. If it is not there, AutoPlugin Rt:3 downloads it.",
		"Tutte le memorie, copia, sposta, immagini, musica, video, archivi, VPK, FTP. Se non c'è, lo scarica AutoPlugin Rt:3.",
		"Toutes les mémoires, copier, déplacer, images, musique, vidéo, archives, VPK, FTP. S'il manque, AutoPlugin Rt:3 le télécharge.",
		"Todas las memorias, copiar, mover, imágenes, música, vídeo, archivos comprimidos, VPK, FTP. Si no está, lo descarga AutoPlugin Rt:3.",
		"Alle Speicher, kopieren, verschieben, Bilder, Musik, Video, Archive, VPK, FTP. Fehlt es, lädt AutoPlugin Rt:3 es herunter.",
		"Todas as memórias, copiar, mover, imagens, música, vídeo, arquivos compactados, VPK, FTP. Se faltar, o AutoPlugin Rt:3 baixa."}},
	{"rtxp_t_shell", {"Open VitaShell", "Apri VitaShell", "Ouvrir VitaShell", "Abrir VitaShell", "VitaShell öffnen", "Abrir VitaShell"}},
	{"rtxp_h_shell", {"The classic one, also for the system partitions.", "Quello classico, anche per le partizioni di sistema.", "Le classique, aussi pour les partitions système.", "El clásico, también para las particiones del sistema.",
		"Der Klassiker, auch für die Systempartitionen.", "O clássico, também para as partições do sistema."}},
	{"rtxp_t_about", {"Version " VERSION ", SPDW Factory. File Manager is by WolffsRoom.", "Versione " VERSION ", SPDW Factory. File Manager è di WolffsRoom.", "Version " VERSION ", SPDW Factory. File Manager est de WolffsRoom.",
		"Versión " VERSION ", SPDW Factory. File Manager es de WolffsRoom.", "Version " VERSION ", SPDW Factory. File Manager ist von WolffsRoom.", "Versão " VERSION ", SPDW Factory. File Manager é de WolffsRoom."}},
};
static const char *const ERRORS[][LANGUAGES] = {
	{"It did not open.", "Non si è aperto.", "Il ne s'est pas ouvert.", "No se abrió.", "Es ließ sich nicht öffnen.", "Não abriu."},
	{"File Manager is not installed, and AutoPlugin Rt:3, which would download it, is not either.", "File Manager non è installato, e non c'è nemmeno AutoPlugin Rt:3, che lo scaricherebbe.", "Ni File Manager ni AutoPlugin Rt:3 ne sont installés.",
		"No están instalados ni File Manager ni AutoPlugin Rt:3.", "Weder File Manager noch AutoPlugin Rt:3 sind installiert.", "Nem o File Manager nem o AutoPlugin Rt:3 estão instalados."},
	{"VitaShell is not installed.", "VitaShell non è installato.", "VitaShell n'est pas installé.", "VitaShell no está instalado.", "VitaShell ist nicht installiert.", "O VitaShell não está instalado."},
};
static const char *const NAME[] = {"ファイルエクスプローラー", "File Explorer", "Explorateur de fichiers", "Explorador de archivos", "Datei-Explorer", "Esplora Risorse", "Verkenner", "Explorador de ficheiros", "Проводник", "파일 탐색기", "檔案總管", "文件资源管理器", "Resurssienhallinta", "Utforskaren", "Stifinder", "Filutforsker", "Eksplorator plików", "Explorador de arquivos", "File Explorer", "Dosya Gezgini"};

static bool eq(const char *a, const char *b) { while (*a && *a == *b) a++, b++; return *a == *b; }
int page_rows(char *out, int size) {
	int n = (int)sizeof ROWS - 1;
	if (n >= size) return 0;
	for (int i = 0; i <= n; i++) out[i] = ROWS[i];
	return n;
}
int page_press(const char *id) { return !id ? PRESS_NONE : eq(id, "rtxp_b_files") ? PRESS_FILES : eq(id, "rtxp_b_shell") ? PRESS_SHELL : PRESS_NONE; }
const char *page_text(const char *id) {
	int c = page_console, l = c == 2 ? FRENCH : c == 3 ? SPANISH : c == 4 ? GERMAN : c == 5 ? ITALIAN : c == 7 || c == 17 ? PORTUGUESE : ENGLISH;
	if (!id) return 0;
	if (eq(id, "rtxp_t_name")) return NAME[c >= 0 && c < (int)(sizeof NAME / sizeof *NAME) ? c : 1];
	if (eq(id, "rtxp_error")) return ERRORS[page_error][l];
	for (unsigned i = 0; i < sizeof TEXT / sizeof *TEXT; i++) if (eq(id, TEXT[i].id)) return TEXT[i].word[l];
	return 0;
}

static const char *seek(const char *s, const char *end, const char *what) {
	for (; s < end; s++) {
		int i = 0;
		while (what[i] && s + i < end && s[i] == what[i]) i++;
		if (!what[i]) return s;
	}
	return 0;
}
const char *page_place(const char *xml, int size) { // as SettingsDeploy finds it
	const char *end = xml + size, *p = seek(xml, end, "<setting_list"), *head = seek(xml, end, "plugin=\"system_settings_plugin\"");
	if (!p || !head || head > p || seek(xml, end, "rtxp_list")) return 0;
	const char *power = seek(p, end, "<setting_list id=\"sdpl_l_power\"");
	if (power) return power; // Settings Deploy's "End session" stays the last one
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
