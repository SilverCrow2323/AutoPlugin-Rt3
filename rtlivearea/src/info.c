// What there is to know about an app: its param.sfo, and a description that AutoPlugin downloads or the user writes.
#include "rla.h"

static uint32_t le32(const uint8_t *p) { return p[0] | p[1] << 8 | p[2] << 16 | (uint32_t)p[3] << 24; }
static void copy(char *to, const char *from, int len, int size) {
	int n = 0;
	for (; n < len && n < size - 1 && from[n]; n++) to[n] = from[n];
	while (n && n < len && (from[n] & 0xC0) == 0x80) n--; // not half a letter
	to[n] = 0;
}
static const char *value(const uint8_t *s, int size, const char *key, int *len) {
	if (size < 20 || s[0] || s[1] != 'P' || s[2] != 'S' || s[3] != 'F') return 0;
	uint32_t keys = le32(s + 8), data = le32(s + 12), n = le32(s + 16), room = (uint32_t)size;
	if (n > 128 || 20 + n * 16 > room || keys >= room || data >= room) return 0;
	for (uint32_t i = 0; i < n; i++) {
		const uint8_t *e = s + 20 + i * 16;
		uint32_t k = keys + (e[0] | e[1] << 8), at = data + le32(e + 12), long_ = le32(e + 4), c = 0;
		while (key[c] && k + c < room && s[k + c] == (uint8_t)key[c]) c++;
		if (key[c] || k + c >= room || s[k + c] || at >= room || long_ > room - at) continue;
		*len = (int)long_;
		return (const char *)s + at;
	}
	return 0;
}
void info_read(Info *i, const char *id, const uint8_t *sfo, int size, const char *t, int len) {
	*i = (Info){0};
	copy(i->id, id, ID_SIZE, ID_SIZE);
	int n = 0;
	const char *v = value(sfo, size, "APP_VER", &n);
	if (v) copy(i->version, v[0] == '0' ? v + 1 : v, v[0] == '0' ? n - 1 : n, sizeof i->version); // 01.00
	v = value(sfo, size, "PUBTOOLINFO", &n);
	for (int k = 0; v && k + 11 < n; k++) if (v[k] == 'c' && v[k + 1] == '_' && v[k + 2] == 'd' && v[k + 6] == '=' && v[k + 7] == '2') { copy(i->year, v + k + 7, 4, sizeof i->year); break; }
	if (len <= 0) return;
	int end = 0;
	while (end < len && t[end] != '\n') end++;
	copy(i->line, t, end > 0 && t[end - 1] == '\r' ? end - 1 : end, sizeof i->line);
	if (end + 1 < len) copy(i->text, t + end + 1, len - end - 1, sizeof i->text);
}
