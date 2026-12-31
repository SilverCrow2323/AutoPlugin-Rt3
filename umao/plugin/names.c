/* UMAO! bridge - names. The list of the files of an encrypted game (sce_pfs/files.db) is searched by names in capitals,
 * the way exFAT turns them, so the drive has to turn them in the same way. GPL-3.0 */
#include "drive.h"
static unsigned capital(unsigned c) {
  if (c < 0x80) return c >= 'a' && c <= 'z' ? c - 32 : c;
  if (c < 0x100) return c == 0xFF ? 0x178 : c == 0xB5 ? 0x39C : c >= 0xE0 && c != 0xF7 ? c - 32 : c;
  if (c < 0x180) { /* one capital, one small, one capital... In two stretches the capital is the odd one */
    if (c == 0x130 || c == 0x131 || c == 0x138 || c == 0x149 || c == 0x178 || c == 0x17F) return c;
    int odd = (c >= 0x139 && c <= 0x148) || c >= 0x179;
    return odd ? (c & 1 ? c : c - 1) : c & ~1u;
  }
  if (c >= 0x3B1 && c <= 0x3CB) return c == 0x3C2 ? 0x3A3 : c - 32;
  if (c == 0x3AC) return 0x386;
  if (c >= 0x3AD && c <= 0x3AF) return c - 37;
  if (c == 0x3CC) return 0x38C;
  if (c == 0x3CD || c == 0x3CE) return c - 63;
  if (c >= 0x430 && c <= 0x44F) return c - 32;
  if (c >= 0x450 && c <= 0x45F) return c - 80;
  if (c >= 0xFF41 && c <= 0xFF5A) return c - 32; /* the wide letters of Japanese names */
  return c;
}
int name_plain(const char *path, char *out, int size, int *used) {
  const unsigned char *p = (const unsigned char *)path; int i = 0, n = 0;
  while (p[i] && p[i] != '/') {
    unsigned c = p[i], v; char t[3]; int len = 1, k = 1;
    if (c >= 0xC2 && c < 0xE0 && (p[i + 1] & 0xC0) == 0x80) { len = 2; c = (c & 31) << 6 | (p[i + 1] & 63); }
    else if (c >= 0xE0 && c < 0xF0 && (p[i + 1] & 0xC0) == 0x80 && (p[i + 2] & 0xC0) == 0x80) { len = 3; c = (c & 15) << 12 | (p[i + 1] & 63) << 6 | (p[i + 2] & 63); }
    v = len == 1 && c >= 0x80 ? c : capital(c);
    if (len == 1 || v < 0x80) t[0] = (char)v;
    else if (v < 0x800) { t[0] = (char)(0xC0 | v >> 6); t[1] = (char)(0x80 | (v & 63)); k = 2; }
    else { t[0] = (char)(0xE0 | v >> 12); t[1] = (char)(0x80 | (v >> 6 & 63)); t[2] = (char)(0x80 | (v & 63)); k = 3; }
    for (int j = 0; j < k; j++, n++) if (n < size - 1) out[n] = t[j];
    i += len;
  }
  if (size > 0) out[n < size ? n : size - 1] = 0;
  *used = i; return n;
}
int name_number(const char *s, int len) {
  int v = 0; if (len < 2 || len > 9 || (s[0] | 32) != 'm') return -1;
  for (int i = 1; i < len; i++) { if (s[i] < '0' || s[i] > '9') return -1; v = v * 10 + s[i] - '0'; }
  return v;
}
