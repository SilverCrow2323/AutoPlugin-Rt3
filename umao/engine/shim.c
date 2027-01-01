/* GPL-3.0. Plain C, so that the tests on a PC use it too */
#include "shim.h"
int shim_print(char *o, size_t n, const char *f, ...) { /* %s %.9s %.*s %d %u %X %08X %03d %lld %% */
  va_list v; size_t k = 0; va_start(v, f);
#define PUT(c) do { char q_ = (c); if (k + 1 < n) o[k] = q_; k++; } while (0)
  for (; *f; f++) {
    if (*f != '%') { PUT(*f); continue; }
    int zero = 0, wide = 0, most = -1, l = 0; f++;
    if (*f == '0') { zero = 1; f++; }
    while (*f >= '0' && *f <= '9') wide = wide * 10 + *f++ - '0';
    if (*f == '.') { f++; most = 0; if (*f == '*') { most = va_arg(v, int); f++; } else while (*f >= '0' && *f <= '9') most = most * 10 + *f++ - '0'; }
    while (*f == 'l') { l++; f++; }
    if (*f == 's') { const char *s = va_arg(v, const char *); for (int i = 0; (most < 0 || i < most) && s[i]; i++) PUT(s[i]); }
    else if (*f == 'd' || *f == 'u' || *f == 'X') {
      int base = *f == 'X' ? 16 : 10, minus = 0, i = 0; char t[24]; unsigned long long x;
      if (*f == 'd') { long long y = l > 1 ? va_arg(v, long long) : l ? va_arg(v, long) : va_arg(v, int); minus = y < 0; x = minus ? 0ull - (unsigned long long)y : (unsigned long long)y; }
      else x = l > 1 ? va_arg(v, unsigned long long) : l ? va_arg(v, unsigned long) : va_arg(v, unsigned);
      do { t[i++] = "0123456789ABCDEF"[x % base]; x /= base; } while (x);
      int pad = wide - i - minus; if (!zero) for (; pad > 0; pad--) PUT(' ');
      if (minus) PUT('-');
      for (; pad > 0; pad--) PUT('0');
      while (i) PUT(t[--i]);
    } else if (*f) PUT(*f); else break;
  }
#undef PUT
  va_end(v); if (n) o[k < n ? k : n - 1] = 0; return (int)k;
}
int shim_scan(const char *s, const char *f, char *id, long long *at) {
  int i = 0, minus = 0; long long x = 0; (void)f; while (shim_space(*s)) s++;
  while (*s && !shim_space(*s) && i < 9) id[i++] = *s++;
  id[i] = 0; if (!i) return 0;
  while (shim_space(*s)) s++;
  if (*s == '-') { minus = 1; s++; }
  if (*s < '0' || *s > '9') return 1;
  while (*s >= '0' && *s <= '9') x = x * 10 + *s++ - '0';
  *at = minus ? -x : x; return 2;
}
