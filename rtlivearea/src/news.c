// RSS and Atom, read without trusting them: whatever is in there, a list of articles comes out.
#include "rla.h"

const Feed FEED[FEEDS] = {
	{"ANSA", "https://www.ansa.it/sito/ansait_rss.xml"},
	{"Multiplayer.it", "https://multiplayer.it/feed/rss/articoli/"},
	{"Eurogamer", "https://www.eurogamer.net/feed"},
	{"BBC News", "https://feeds.bbci.co.uk/news/rss.xml"},
	{"BBC Technology", "https://feeds.bbci.co.uk/news/technology/rss.xml"},
	{"Wololo", "https://wololo.net/feed/"},
	{"BiteYourConsole", "https://www.biteyourconsole.net/feed/"},
	{"PSX-Place", "https://www.psx-place.com/forums/-/index.rss"},
	{"GBAtemp", "https://gbatemp.net/forums/-/index.rss"},
	{"AnimeClick", "https://www.animeclick.it/rss"},
	{"Anime News Network", "https://www.animenewsnetwork.com/all/rss.xml"},
	{"Siliconera", "https://www.siliconera.com/feed/"},
	{"Il Post", "https://www.ilpost.it/feed/"},
	{"HDblog", "https://www.hdblog.it/feed/"},
};

int news_feeds(const Config *c, const char *own, int len, Feed *out) {
	const int on[FEEDS] = {c->feed1, c->feed2, c->feed3, c->feed4, c->feed5, c->feed6, c->feed7, c->feed8, c->feed9, c->feed10, c->feed11, c->feed12, c->feed13, c->feed14};
	int n = 0, mine = 0;
	for (int i = 0; i < FEEDS; i++) if (on[i]) out[n++] = FEED[i];
	for (int p = 0; p < len && mine < FEEDS_OWN;) {
		int end = p, bar = -1;
		while (end < len && own[end] != '\n') { if (own[end] == '|' && bar < 0) bar = end; end++; }
		int last = end;
		while (last > p && (own[last - 1] == '\r' || own[last - 1] == ' ')) last--;
		int size = last - bar - 1;
		if (bar > p && size > 8 && size < (int)sizeof out->url && own[bar + 1] == 'h' && own[p] != '#') {
			Feed *f = &out[n++];
			int k = 0;
			for (; k < (int)sizeof f->name - 1 && p + k < bar; k++) f->name[k] = own[p + k];
			while (k && p + k < bar && (own[p + k] & 0xC0) == 0x80) k--;
			f->name[k] = 0;
			for (k = 0; k < size; k++) f->url[k] = own[bar + 1 + k];
			f->url[k] = 0;
			mine++;
		}
		p = end + 1;
	}
	return n;
}

Feed own_feeds[FEEDS_OWN];
static bool alike(const char *a, const char *b) { while (*a && *a == *b) a++, b++; return *a == *b; }
void own_load(const char *text, int len) {
	static const Config none;
	static Feed found[FEEDS + FEEDS_OWN];
	int n = news_feeds(&none, text, len, found);
	for (int i = 0; i < FEEDS_OWN; i++) own_feeds[i] = i < n ? found[i] : (Feed){0};
}
static void host_of(const char *url, char *out, int size) { // "https://www.site.it/feed" -> "site.it"
	while (*url && *url != '/') url++;
	while (*url == '/') url++;
	if (url[0] == 'w' && url[1] == 'w' && url[2] == 'w' && url[3] == '.') url += 4;
	int n = 0;
	while (n < size - 1 && url[n] && url[n] != '/' && url[n] != ':' && url[n] != '?') { out[n] = url[n]; n++; }
	out[n] = 0;
}
// The name of each is the name of its file: no two the same
static void only_name(int place, char *name, int size) {
	int len = 0;
	while (name[len]) len++;
	for (int k = 1; k < 10; k++) {
		bool taken = false;
		if (k > 1) { int at = len < size - 3 ? len : size - 3; while (at && (name[at] & 0xC0) == 0x80) at--; name[at] = ' '; name[at + 1] = (char)('0' + k); name[at + 2] = 0; }
		for (int i = 0; i < FEEDS; i++) taken |= alike(FEED[i].name, name);
		for (int i = 0; i < FEEDS_OWN; i++) taken |= i != place && alike(own_feeds[i].name, name);
		if (!taken) return;
	}
}
bool own_set(int place, const char *s) {
	if (place < 0 || place >= FEEDS_OWN) return false;
	Feed f = {0};
	int bar = -1, end = 0, n = 0;
	while (*s == ' ') s++;
	for (; s[end]; end++) if (s[end] == '|' && bar < 0) bar = end;
	if (!end) { own_feeds[place] = f; return true; }
	int p = bar + 1;
	while (s[p] == ' ') p++;
	while (end > p && s[end - 1] == ' ') end--;
	bool scheme = false, dot = false;
	for (int i = p; i + 2 < end; i++) scheme |= s[i] == ':' && s[i + 1] == '/' && s[i + 2] == '/';
	if (!scheme) for (const char *h = "https://"; *h; h++) f.url[n++] = *h;
	for (; p < end; p++) {
		if (n >= (int)sizeof f.url - 1 || (uint8_t)s[p] <= ' ' || (uint8_t)s[p] > '~' || s[p] == '|') return false;
		f.url[n++] = s[p];
	}
	if (f.url[0] != 'h' || f.url[1] != 't' || f.url[2] != 't' || f.url[3] != 'p' || !(f.url[4] == ':' || (f.url[4] == 's' && f.url[5] == ':'))) return false;
	char host[64];
	host_of(f.url, host, sizeof host);
	for (int i = 1; host[0] && host[0] != '.' && host[i]; i++) dot |= host[i] == '.' && host[i + 1];
	if (!dot) return false;
	n = 0;
	for (int i = 0; i < bar && n < (int)sizeof f.name - 1; i++) if (s[i] != '#' && s[i] != '\n' && s[i] != '\r') f.name[n++] = s[i];
	while (n && (f.name[n - 1] == ' ' || (n == (int)sizeof f.name - 1 && (f.name[n - 1] & 0x80)))) f.name[--n] = 0;
	if (!n) for (; n < (int)sizeof f.name - 1 && host[n]; n++) f.name[n] = host[n];
	only_name(place, f.name, sizeof f.name);
	own_feeds[place] = f;
	return true;
}
static int add_text(char *out, int n, int size, const char *s) { while (*s && n < size - 1) out[n++] = *s++; out[n] = 0; return n; }
void own_value(int place, char *out, int size) {
	if (size < 1) return;
	out[0] = 0;
	if (place < 0 || place >= FEEDS_OWN || !own_feeds[place].url[0]) return;
	const Feed *f = &own_feeds[place];
	char host[sizeof f->name];
	host_of(f->url, host, sizeof host);
	int n = 0;
	if (!alike(host, f->name)) { n = add_text(out, n, size, f->name); n = add_text(out, n, size, "|"); }
	add_text(out, n, size, f->url);
}
int own_print(char *out, int size) {
	int n = 0;
	out[0] = 0;
	for (int i = 0; i < FEEDS_OWN; i++) if (own_feeds[i].url[0]) {
		n = add_text(out, n, size, own_feeds[i].name);
		n = add_text(out, n, size, "|");
		n = add_text(out, n, size, own_feeds[i].url);
		n = add_text(out, n, size, "\n");
	}
	return n;
}

uint32_t minutes_of(int y, int m, int d, int hour, int minute) { // since 2000, near enough to tell which is later and how old it is
	static const int BEFORE[12] = {0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334};
	if (y < 2000 || y > 2099 || m < 1 || m > 12 || d < 1 || d > 31) return 0;
	int days = (y - 2000) * 365 + (y - 2000 + 3) / 4 + BEFORE[m - 1] + (m > 2 && y % 4 == 0) + d - 1;
	return (uint32_t)(days * 1440 + hour * 60 + minute);
}

typedef struct { const char *p, *end; } Cut;
static bool begins(const char *s, const char *end, const char *w) { while (*w) if (s >= end || *s++ != *w++) return false; return true; }
static const char *find_in(const char *s, const char *end, const char *w) { for (; s < end; s++) if (*s == *w && begins(s, end, w)) return s; return 0; }
static bool ends_name(char c) { return c == '>' || c == ' ' || c == '/' || c == '\n' || c == '\r' || c == '\t'; }
// The first <name ...> in s; what is inside it, and its own attributes
static bool tag(Cut s, const char *name, Cut *in, Cut *own) {
	int n = 0;
	while (name[n]) n++;
	for (const char *p = s.p; p + n + 2 < s.end; p++) {
		if (*p != '<') continue;
		if (begins(p, s.end, "<![CDATA[")) { p = find_in(p, s.end, "]]>"); if (!p) return false; continue; }
		if (!begins(p + 1, s.end, name) || !ends_name(p[1 + n])) continue;
		const char *close = p + 1 + n;
		while (close < s.end && *close != '>') close++;
		if (close >= s.end) return false;
		*own = (Cut){p + 1 + n, close};
		*in = (Cut){close + 1, close + 1};
		if (close[-1] == '/') return true;
		const char *q = close + 1;
		for (; q < s.end; q++) {
			if (*q != '<') continue;
			if (begins(q, s.end, "<![CDATA[")) { q = find_in(q, s.end, "]]>"); if (!q) return false; continue; }
			if (q + 2 + n < s.end && q[1] == '/' && begins(q + 2, s.end, name) && ends_name(q[2 + n])) { in->end = q; return true; }
		}
		return false;
	}
	return false;
}
static bool attribute(Cut own, const char *name, Cut *v) {
	const char *p = find_in(own.p, own.end, name);
	if (!p) return false;
	while (p < own.end && *p != '"' && *p != '\'') p++;
	if (p >= own.end) return false;
	char q = *p++;
	const char *e = p;
	while (e < own.end && *e != q) e++;
	*v = (Cut){p, e};
	return true;
}

static int put_letter(char *o, uint32_t c) { // UTF-8
	if (c < 0x80) { o[0] = (char)c; return 1; }
	if (c < 0x800) { o[0] = (char)(0xC0 | c >> 6); o[1] = (char)(0x80 | (c & 63)); return 2; }
	if (c > 0xFFFF) { o[0] = ' '; return 1; }
	o[0] = (char)(0xE0 | c >> 12); o[1] = (char)(0x80 | (c >> 6 & 63)); o[2] = (char)(0x80 | (c & 63));
	return 3;
}
// "&amp;" and the like, at p: its letter, and how long it was
static uint32_t entity(const char *p, const char *end, int *used) {
	static const struct { const char *name; uint16_t c; } NAMES[] = {{"&amp;", '&'}, {"&lt;", '<'}, {"&gt;", '>'}, {"&quot;", '"'}, {"&apos;", '\''}, {"&nbsp;", ' '},
		{"&agrave;", 0xE0}, {"&egrave;", 0xE8}, {"&eacute;", 0xE9}, {"&igrave;", 0xEC}, {"&ograve;", 0xF2}, {"&ugrave;", 0xF9}, {"&Egrave;", 0xC8},
		{"&rsquo;", '\''}, {"&lsquo;", '\''}, {"&ldquo;", '"'}, {"&rdquo;", '"'}, {"&hellip;", 0x2026}, {"&ndash;", '-'}, {"&mdash;", '-'}, {"&laquo;", 0xAB}, {"&raquo;", 0xBB}, {"&euro;", 0x20AC}};
	for (unsigned i = 0; i < sizeof NAMES / sizeof *NAMES; i++) if (begins(p, end, NAMES[i].name)) { *used = 0; while (NAMES[i].name[*used]) ++*used; return NAMES[i].c; }
	*used = 1;
	if (p + 3 >= end || p[1] != '#') return '&';
	bool hex = p[2] == 'x' || p[2] == 'X';
	uint32_t v = 0;
	int i = hex ? 3 : 2, first = i;
	for (; p + i < end && i < 10 && p[i] != ';'; i++) {
		int d = p[i] >= '0' && p[i] <= '9' ? p[i] - '0' : hex && (p[i] | 32) >= 'a' && (p[i] | 32) <= 'f' ? (p[i] | 32) - 'a' + 10 : -1;
		if (d < 0) return '&';
		v = v * (hex ? 16 : 10) + (uint32_t)d;
	}
	if (p + i >= end || p[i] != ';' || i == first) return '&';
	*used = i + 1;
	return v < 32 || v == 0xFFFE || v == 0xFFFF || (v >= 0xD800 && v < 0xE000) ? ' ' : v;
}
// One pass: entities and CDATA; with `strip`, tags become spaces. Texts are often HTML inside XML: two passes
static int plain(const char *p, const char *end, char *out, int size, bool strip, bool latin) {
	int n = 0;
	bool space = true;
	while (p < end && n < size - 4) {
		uint32_t c = (uint8_t)*p;
		int used = 1;
		if (begins(p, end, "<![CDATA[")) { p += 9; continue; }
		if (begins(p, end, "]]>")) { p += 3; continue; }
		if (strip && c == '<' && p + 1 < end && (p[1] == '/' || p[1] == '!' || (p[1] | 32) >= 'a')) {
			const char *q = p;
			while (q < end && *q != '>') q++;
			p = q < end ? q + 1 : end;
			c = ' ';
			used = 0;
		} else if (c == '&') c = entity(p, end, &used);
		else if (c >= 0x80 && !latin) { out[n++] = (char)c; space = false; p++; continue; }
		p += used;
		if (c <= ' ') { if (!space) out[n++] = ' '; space = true; continue; }
		space = false;
		n += put_letter(out + n, c);
	}
	while (n && out[n - 1] == ' ') n--;
	out[n] = 0;
	return n;
}
static void whole_letters(char *s, int size) { // no half letters at the end, no broken ones inside
	int o = 0;
	for (int i = 0; s[i];) {
		uint8_t c = (uint8_t)s[i];
		int len = c < 0x80 ? 1 : c >= 0xC2 && c < 0xE0 ? 2 : c >= 0xE0 && c < 0xF0 ? 3 : c >= 0xF0 && c < 0xF5 ? 4 : 0, k = 1;
		while (k < len && (s[i + k] & 0xC0) == 0x80) k++;
		if (!len || k < len) { i++; continue; }
		if (o + len >= size) break;
		for (k = 0; k < len; k++) s[o++] = s[i++];
	}
	s[o] = 0;
}
static void text_of(Cut c, char *out, int size, bool latin) {
	static char half[4096];
	int n = plain(c.p, c.end, half, sizeof half, true, latin);
	plain(half, half + n, out, size, true, false);
	whole_letters(out, size);
}

static int number(const char **p, const char *end) {
	while (*p < end && (**p < '0' || **p > '9')) ++*p;
	int v = 0;
	for (int i = 0; i < 4 && *p < end && **p >= '0' && **p <= '9'; i++) v = v * 10 + *(*p)++ - '0';
	return v;
}
static uint32_t date_of(Cut s) { // "Tue, 22 Dec 2026 09:15:00 +0100" or "2026-12-22T09:15:00+01:00": in UTC
	static const char MONTHS[] = "janfebmaraprmayjunjulaugsepoctnovdec";
	const char *p = s.p, *end = s.end;
	while (p < end && (*p < '0' || *p > '9')) p++;
	int a = number(&p, end), month = 0, day, year;
	if (a > 31) { year = a; month = number(&p, end); day = number(&p, end); }
	else {
		day = a;
		while (p < end && *p == ' ') p++;
		for (int m = 0; m < 12 && p + 3 <= end; m++) if ((p[0] | 32) == MONTHS[m * 3] && (p[1] | 32) == MONTHS[m * 3 + 1] && (p[2] | 32) == MONTHS[m * 3 + 2]) month = m + 1;
		year = number(&p, end);
		if (year < 100) year += 2000;
	}
	int hour = number(&p, end), minute = number(&p, end);
	if (hour > 23 || minute > 59) hour = minute = 0;
	uint32_t t = minutes_of(year, month, day, hour, minute);
	const char *z = p;
	while (z < end && *z != '+' && *z != '-') z++;
	if (t && z < end) {
		char sign = *z++;
		int v = number(&z, end), h = v, m = 0;
		if (v > 99) { h = v / 100; m = v % 100; } else if (z < end && *z == ':') m = number(&z, end);
		if (h < 15 && m < 60) t = sign == '+' ? t - (uint32_t)(h * 60 + m) : t + (uint32_t)(h * 60 + m);
	}
	return t;
}

void news_parse(News *n, const char *xml, int size, const char *source) {
	Cut all = {xml, xml + size}, in, own, v;
	const char *head = xml + (size < 200 ? size : 200);
	bool latin = find_in(xml, head, "8859") || find_in(xml, head, "1252");
	if (n->count < 0 || n->count > NEWS_MAX) n->count = 0;
	bool atom = !tag(all, "item", &in, &own);
	const char *name = atom ? "entry" : "item";
	for (int taken = 0; taken < NEWS_EACH && tag(all, name, &in, &own); all.p = in.end + 1) {
		static Article a;
		a = (Article){0};
		Cut item = in, at;
		if (!tag(item, "title", &in, &own)) { in = item; continue; }
		text_of(in, a.title, sizeof a.title, latin);
		if (tag(item, "description", &at, &own) || tag(item, "summary", &at, &own) || tag(item, "content", &at, &own)) text_of(at, a.text, sizeof a.text, latin);
		if (tag(item, "pubDate", &at, &own) || tag(item, "published", &at, &own) || tag(item, "updated", &at, &own) || tag(item, "dc:date", &at, &own)) a.when = date_of(at);
		if (tag(item, "link", &at, &own)) {
			if (at.end - at.p < 8 && attribute(own, "href", &v)) at = v;
			int len = plain(at.p, at.end, a.link, sizeof a.link, false, false);
			if (len >= (int)sizeof a.link - 4 || !begins(a.link, a.link + len, "http")) a.link[0] = 0; // one cut short leads nowhere
			for (int i = 0; a.link[i]; i++) if (a.link[i] <= ' ') a.link[0] = 0;
		}
		for (int i = 0; i < (int)sizeof a.source - 1 && source[i]; i++) a.source[i] = source[i];
		in = item;
		if (!a.title[0]) continue;
		taken++;
		int k = n->count;
		while (k && n->a[k - 1].when < a.when) k--;
		if (k >= NEWS_MAX) continue;
		if (n->count < NEWS_MAX) n->count++;
		for (int i = n->count - 1; i > k; i--) n->a[i] = n->a[i - 1];
		n->a[k] = a;
	}
	n->magic = NEWS_MAGIC;
}
