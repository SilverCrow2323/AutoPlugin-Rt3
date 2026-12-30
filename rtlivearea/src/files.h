// Files, for the plugin and for order.suprx. Each has its own copy
#pragma once
#include <stdarg.h>
#include <psp2/io/fcntl.h>
#include <psp2/io/stat.h>
#include <psp2/kernel/clib.h>
#include "rla.h"
#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wunused-function"
static void log_line(const char *fmt, ...) {
	char line[200];
	va_list a;
	va_start(a, fmt);
	int n = sceClibVsnprintf(line, sizeof line, fmt, a);
	va_end(a);
	SceUID f = sceIoOpen(LOG_PATH, SCE_O_WRONLY | SCE_O_CREAT | SCE_O_APPEND, 0666);
	if (f < 0) return;
	sceIoWrite(f, line, n < (int)sizeof line ? n : (int)sizeof line - 1);
	sceIoClose(f);
}
static bool exists(const char *path) { SceIoStat s; return sceIoGetstat(path, &s) >= 0; }
static int read_file(const char *path, void *out, int size) {
	SceUID f = sceIoOpen(path, SCE_O_RDONLY, 0);
	if (f < 0) return -1;
	int n = sceIoRead(f, out, size);
	sceIoClose(f);
	return n;
}
static bool write_file(const char *path, const void *from, int size) {
	SceUID f = sceIoOpen(path, SCE_O_WRONLY | SCE_O_CREAT | SCE_O_TRUNC, 0666);
	if (f < 0) return false;
	bool ok = sceIoWrite(f, from, size) == size && sceIoSyncByFd(f, 0) >= 0;
	return sceIoClose(f) >= 0 && ok;
}
static uint32_t crc(uint32_t c, const uint8_t *p, int n) {
	c = ~c;
	while (n--) { c ^= *p++; for (int k = 0; k < 8; k++) c = c >> 1 ^ (0xEDB88320u & -(c & 1)); }
	return ~c;
}
static void state_set(int what, int code, int hidden) { State s = {what, code, hidden}; write_file(STATE_PATH, &s, sizeof s); }
static State state_get(void) { State s; return read_file(STATE_PATH, &s, sizeof s) == sizeof s ? s : (State){0, 0, 0}; }
// A change that SQLite has not finished: the file alone says nothing, it may be kept with its first bytes blank
static bool unfinished(void) { uint8_t h[4] = {0}; return read_file(APPDB "-journal", h, 4) == 4 && h[0] == 0xD9; }
typedef struct { uint32_t size, crc; } Sum;
static uint8_t buffer[32 * 1024];
static bool sum_of(const char *path, Sum *s) {
	*s = (Sum){0, 0};
	SceUID f = sceIoOpen(path, SCE_O_RDONLY, 0);
	if (f < 0) return false;
	int n;
	while ((n = sceIoRead(f, buffer, sizeof buffer)) > 0) { s->crc = crc(s->crc, buffer, n); s->size += n; }
	sceIoClose(f);
	return n == 0 && s->size >= 4096;
}
static bool same_sum(const Sum *a, const Sum *b) { return a->size == b->size && a->crc == b->crc; }
static bool copy(const char *from, const char *to, Sum *s) { // and reads it again
	SceUID i = sceIoOpen(from, SCE_O_RDONLY, 0), o = i < 0 ? -1 : sceIoOpen(to, SCE_O_WRONLY | SCE_O_CREAT | SCE_O_TRUNC, 0666);
	int n = -1;
	*s = (Sum){0, 0};
	if (o >= 0) while ((n = sceIoRead(i, buffer, sizeof buffer)) > 0) {
		if (sceIoWrite(o, buffer, n) != n) { n = -1; break; }
		s->crc = crc(s->crc, buffer, n);
		s->size += n;
	}
	if (i >= 0) sceIoClose(i);
	if (o >= 0) { if (sceIoSyncByFd(o, 0) < 0) n = -1; if (sceIoClose(o) < 0) n = -1; }
	Sum back;
	return n == 0 && s->size >= 4096 && sum_of(to, &back) && same_sum(s, &back);
}
#pragma GCC diagnostic pop
