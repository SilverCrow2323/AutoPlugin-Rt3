/* UMAO! bridge - see share.h. GPL-3.0 */
#include "share.h"
static int same(const char *a, const char *b, int n) {
  for (int i = 0; i < n; i++) { if (a[i] != b[i]) return 0; if (!a[i]) return 1; }
  return 1;
}
static void put(char *to, const char *from, int n) { int i = 0; for (; i < n - 1 && from[i]; i++) to[i] = from[i]; for (; i < n; i++) to[i] = 0; }
int drive_ok(const char *d) {
  int n = 0; if (!d || d[0] != 'P' || d[1] != 'D') return 0;
  while (n < DRIVE_LEN && d[n]) { char c = d[n]; if (!((c >= '0' && c <= '9') || (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z'))) return 0; n++; }
  return n > 2 && n < DRIVE_LEN;
}
Share *share_of(Share *s, const char *t) { for (int i = 0; i < SHARES; i++) if (s[i].refs > 0 && same(s[i].target, t, 32)) return &s[i]; return 0; }
Share *share_drive(Share *s, const char *d) { for (int i = 0; i < SHARES; i++) if (s[i].refs > 0 && same(s[i].drive, d, DRIVE_LEN)) return &s[i]; return 0; }
int share_new(Share *s, const char *t, const char *d) {
  if (!drive_ok(d)) return -1;
  Share *p = share_of(s, t); /* it could be mounted, so what was remembered is over */
  for (int i = 0; i < SHARES && !p; i++) if (s[i].refs <= 0) p = &s[i];
  if (!p) return -1;
  put(p->target, t, 32); put(p->drive, d, DRIVE_LEN); put(p->stub, "", DRIVE_LEN); p->refs = 1; return 0;
}
void share_stub(Share *s, const char *d, const char *stub) { Share *p = share_drive(s, d); if (p && drive_ok(stub)) put(p->stub, stub, DRIVE_LEN); }
void own_name(char *d) { if (drive_ok(d)) for (int i = 4; i < 9 && d[i] && d[i + 1]; i++) d[i] = "0123456789abcdef"[(d[i] * 7 + i) & 15] == d[i] ? '7' : "0123456789abcdef"[(d[i] * 7 + i) & 15]; }
int share_leave(Share *s, const char *d) { Share *p = d ? share_drive(s, d) : 0; if (!p) return 1; return --p->refs <= 0; }
