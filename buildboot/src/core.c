// Build Boot - which driver there is, and its settings for one start. MIT licence.
#include "bb.h"

int lang, undo_later;
State st;
static char text[TEXT_MAX], out[TEXT_MAX + 64];
static const char *const MGR_NAME[MEM_COUNT] = { "GCD", "MCD", "INT" };
static const char YAMT_NAME[MEM_COUNT] = { '1', '2', '3' };

int put(char *buf, int at, int max, const char *s) {
	while (*s && at < max - 1) buf[at++] = *s++;
	buf[at] = 0;
	return at;
}
static char low(char c) { return c >= 'A' && c <= 'Z' ? c + 32 : c; }
static int len_of(const char *s) { int n = 0; while (s[n]) n++; return n; }
// The n characters at s, whatever their case
static int is(const char *s, int n, const char *word) {
	for (int i = 0; i < n; i++) if (!word[i] || low(s[i]) != low(word[i])) return 0;
	return !word[n];
}
static int ends(const char *s, int n, const char *word) { int w = len_of(word); return n >= w && is(s + n - w, w, word) && (n == w || s[n - w - 1] == '/' || s[n - w - 1] == ':'); }
// The next line of a text, without spaces around it
static int next_line(const char *t, int len, int *at, const char **line) {
	if (*at >= len) return -1;
	int a = *at, b = a;
	while (b < len && t[b] != '\n') b++;
	*at = b + 1;
	while (a < b && (t[a] == ' ' || t[a] == '\t')) a++;
	while (b > a && (t[b - 1] == ' ' || t[b - 1] == '\t' || t[b - 1] == '\r')) b--;
	*line = t + a;
	return b - a;
}

// "GCD=ux0": which memory, and its place. 0 if it is something else
static int mgr_line(const char *s, int n, int *memory, const char **place, int *place_len) {
	int e = 0;
	while (e < n && s[e] != '=') e++;
	if (e == n || !e || s[0] == '#') return 0;
	*memory = MEM_NONE;
	for (int m = 0; m < MEM_COUNT; m++) if (is(s, e, MGR_NAME[m])) *memory = m;
	*place = s + e + 1;
	*place_len = n - e - 1;
	return 1;
}

void state_read(void) {
	const char *s, *place;
	char b[4] = "";
	int n, len, at = 0, kernel = 0, seen = 0, helper = 0, place_len, memory;
	st = (State){ .ux0 = MEM_NONE };
	lang = 0;
	if (io_read(DIR "lang.txt", b, 2) == 2) {
		static const char *const id[] = { "en", "it", "fr", "de", "es", "pt" };
		for (int i = 0; i < 6; i++) if (is(b, 2, id[i])) lang = i;
	}
	if ((len = io_read("ux0:tai/config.txt", text, TEXT_MAX)) < 0) len = io_read("ur0:tai/config.txt", text, TEXT_MAX);
	while ((n = next_line(text, len, &at, &s)) >= 0) {
		if (!n || s[0] == '#') continue;
		if (s[0] == '*') { kernel = is(s, n, "*KERNEL"); continue; }
		if (!kernel) continue;
		if (ends(s, n, SELF)) seen = 1;
		if (ends(s, n, "storagemgr.skprx")) { if (seen) st.by = BY_MGR; }
		if (ends(s, n, "yamt_helper.skprx")) helper = 1;
		if (ends(s, n, "taizeppelin.skprx")) st.zeppelin = 1;
		if (ends(s, n, "boot_recovery.skprx")) st.recovery = 1;
	}
	if (st.by == BY_NOBODY) {
		len = io_read("ur0:tai/boot_config.txt", text, TEXT_MAX);
		for (at = 0; (n = next_line(text, len, &at, &s)) >= 0;) if (n && s[0] == '-' && ends(s, n, "yamt.skprx")) st.by = helper ? BY_YAMT_FULL : BY_YAMT;
	}
	for (int m = 0; m < MEM_COUNT; m++) st.has[m] = plat_has(m);
	if (st.by == BY_MGR) {
		len = io_read(MGR_CFG, text, TEXT_MAX);
		for (at = 0; (n = next_line(text, len, &at, &s)) >= 0;) if (mgr_line(s, n, &memory, &place, &place_len) && is(place, place_len, "ux0")) st.ux0 = memory;
	} else if (st.by == BY_YAMT) {
		char c[4] = { '4', '1', '1', '2' }; // what YAMT Lite does without a file
		if (io_read(YAMT_CFG, c, 4) != 4) { c[1] = '1'; c[2] = '1'; }
		for (int m = 0; m < MEM_COUNT; m++) if (c[1] == '1' && c[2] == YAMT_NAME[m]) st.ux0 = m;
	}
}

int other_memory(int ux0) {
	static const int next[MEM_COUNT][2] = { { MEM_CARD, MEM_INTERNAL }, { MEM_SD, MEM_INTERNAL }, { MEM_SD, MEM_CARD } };
	for (int i = 0; i < 2; i++) if (st.has[next[ux0][i]]) return next[ux0][i];
	return MEM_NONE;
}

// ---- the settings of before, kept in a file of ours until they are back. Its first letter says of which file:
// "M" StorageMgr, "Y" YAMT, and "m" or "y" when there was none
#define OLD DIR "before.bin"
static int keep_old(char who, const char *path) {
	if (io_read(OLD, out, 1) == 1) return 0;                    // older still: that is the one to go back to
	int n = io_read(path, out + 1, TEXT_MAX);
	out[0] = n < 0 ? who + 32 : who;
	return io_write(OLD, out, n < 0 ? 1 : n + 1);
}
int undo(void) {
	int n = io_read(OLD, out, TEXT_MAX + 1), r = 0;
	if (n < 1) return 0;
	const char *path = low(out[0]) == 'm' ? MGR_CFG : low(out[0]) == 'y' ? YAMT_CFG : NULL;
	if (path) r = out[0] >= 'a' ? io_remove(path) : io_write(path, out + 1, n - 1);
	if (r >= 0 || out[0] >= 'a') io_remove(OLD);
	return r;
}

int choose(int ux0, int keep) {
	int uma0 = other_memory(ux0), n, at = 0, o = 0, memory, place_len, len;
	const char *s, *place;
	if (st.by == BY_MGR) {
		if (keep) io_remove(OLD);
		else if (keep_old('M', MGR_CFG) < 0) return -1;
		o = put(out, put(out, 0, sizeof out, MGR_NAME[ux0]), sizeof out, "=ux0\n");
		if (uma0 != MEM_NONE) o = put(out, put(out, o, sizeof out, MGR_NAME[uma0]), sizeof out, "=uma0\n");
		// what the file says of the others stays, when nobody has taken their place
		len = io_read(MGR_CFG, text, TEXT_MAX);
		while ((n = next_line(text, len, &at, &s)) >= 0) {
			if (!mgr_line(s, n, &memory, &place, &place_len) || n > 24) continue;
			if (memory == ux0 || (memory == uma0 && uma0 != MEM_NONE) || is(place, place_len, "ux0") || (is(place, place_len, "uma0") && uma0 != MEM_NONE)) continue;
			for (int i = 0; i < n && o < (int)sizeof out - 2; i++) out[o++] = s[i];
			out[o++] = '\n';
		}
		if (io_write(MGR_CFG, out, o) < 0) { undo(); return -1; }
		undo_later = !keep;
		return 0;
	}
	if (st.by == BY_YAMT) {
		if (keep) io_remove(OLD);
		else if (keep_old('Y', YAMT_CFG) < 0) return -1;
		char c[4] = { '4', '1', YAMT_NAME[ux0], uma0 == MEM_NONE ? '0' : YAMT_NAME[uma0] };
		if (io_write(YAMT_CFG, c, 4) < 0) { undo(); return -1; }
		return 1;                                                // YAMT comes before us: it reads this at the next start
	}
	return -1;
}
