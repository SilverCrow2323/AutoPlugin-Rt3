#include "page.h"
#include "rx.h"
#include "words.h"
int page_console = 1, page_error = W_E_LOAD;
unsigned page_code;

// Ids are there once: two alike crash Settings
static const char ROWS[] =
	"<setting_list id=\"rtxp_list\" title=\"rtxp_t_name\" icon=\"tex_spanner\">"
	"<button id=\"rtxp_b_all\" title=\"rtxp_t_all\" hint=\"rtxp_h_all\" icon=\"tex_system\" error_dialog_message=\"rtxp_error\"/>"
	"<button id=\"rtxp_b_data\" title=\"rtxp_t_data\" hint=\"rtxp_h_data\" icon=\"tex_format\" error_dialog_message=\"rtxp_error\"/>"
	"<button id=\"rtxp_b_tai\" title=\"rtxp_t_tai\" hint=\"rtxp_h_tai\" icon=\"tex_format\" error_dialog_message=\"rtxp_error\"/>"
	"<toggle_switch id=\"rtxp_s_system\" title=\"rtxp_t_system\" hint=\"rtxp_h_system\" icon=\"tex_system\" key=\"" CATEGORY "/system\"/>"
	"<label id=\"rtxp_x_about\" title=\"rtxp_t_about\"/>"
	"</setting_list>";

static bool eq(const char *a, const char *b) { while (*a && *a == *b) a++, b++; return *a == *b; }
int page_rows(char *out, int size) {
	int n = (int)sizeof ROWS - 1;
	if (n >= size) return 0;
	for (int i = 0; i <= n; i++) out[i] = ROWS[i];
	return n;
}
int page_press(const char *id) {
	return !id ? PRESS_NONE : eq(id, "rtxp_b_all") ? PRESS_ALL : eq(id, "rtxp_b_data") ? PRESS_DATA : eq(id, "rtxp_b_tai") ? PRESS_TAI : PRESS_NONE;
}
const char *page_text(const char *id) {
	static const struct { const char *id; int word; } T[] = {{"rtxp_t_all", W_ALL}, {"rtxp_h_all", W_ALL_HINT}, {"rtxp_h_data", W_DATA_HINT}, {"rtxp_h_tai", W_TAI_HINT},
		{"rtxp_t_system", W_SYSTEM}, {"rtxp_h_system", W_SYSTEM_HINT}};
	int l = words_for(page_console);
	if (!id || id[0] != 'r' || id[1] != 't' || id[2] != 'x' || id[3] != 'p' || id[4] != '_') return 0;
	if (eq(id, "rtxp_t_name")) return entry_name(page_console);
	if (eq(id, "rtxp_t_data")) return "ux0:data";
	if (eq(id, "rtxp_t_tai")) return "ur0:tai";
	for (unsigned i = 0; i < sizeof T / sizeof *T; i++) if (eq(id, T[i].id)) return word(T[i].word, l);
	bool error = eq(id, "rtxp_error");
	if (!error && !eq(id, "rtxp_t_about")) return 0;
	static char said[2][320];
	char *o = said[error];
	for (const char *s = word(error ? page_error : W_ABOUT, l); *s && o < said[error] + 290; s++)
		if (*s == '%') { for (const char *v = VERSION; *v;) *o++ = *v++; s++; } else *o++ = *s;
	if (error && page_code) {
		*o++ = ' '; *o++ = '(';
		for (int i = 28; i >= 0; i -= 4) *o++ = "0123456789ABCDEF"[page_code >> i & 15];
		*o++ = ')';
	}
	*o = 0;
	return said[error];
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
