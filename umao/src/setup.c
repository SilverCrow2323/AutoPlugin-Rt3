/* UMA Diver - puts the plugin in taiHEN's config.txt. One step at a time, each one read again before the next:
 * copy of the plugin, copy of the config, new config = old one with a single line more. Nothing is removed, ever. GPL-3.0 */
#include <ctype.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "io.h"
#include "plat.h"
#include "setup.h"
static const char *const CONF[] = {"ux0:tai/config", "ur0:tai/config"}; /* taiHEN takes the first; before the card is mounted, the second */

static int line_is(const char *s, const char *e, const char *w) { /* without spaces around, upper or lower case, one or no slash after the colon */
  while (s < e && isspace((unsigned char)*s)) s++;
  while (e > s && isspace((unsigned char)e[-1])) e--;
  for (; *w; w++, s++) { if (s < e && *s == '/' && s[-1] == ':') s++; if (s >= e || tolower((unsigned char)*s) != tolower((unsigned char)*w)) return 0; }
  return s == e;
}
static int has_name(const char *s, const char *e) { static const char w[] = "umabridge.skprx"; int n = sizeof w - 1; while (s < e && isspace((unsigned char)*s)) s++; if (s < e && *s == '#') return 0; for (; e - s >= n; s++) { int i = 0; while (i < n && tolower((unsigned char)s[i]) == w[i]) i++; if (i == n) return 1; } return 0; }

char *config_add(const char *old, int n, int *len, int *already) {
  int kernel = 0, seen = 0, sections = 0, put = -1, crlf = 0; *already = 0;
  for (int i = 0; i < n; i++) if (!old[i]) return 0;
  for (int i = 0; i < n;) {
    int e = i; while (e < n && old[e] != '\n') e++;
    int next = e < n ? e + 1 : n, k = i; if (e > i && old[e - 1] == '\r') crlf = 1;
    while (k < e && isspace((unsigned char)old[k])) k++;
    if (k < e && old[k] == '*') { sections++; kernel = !seen && line_is(old + i, old + e, "*KERNEL"); if (kernel) { seen = 1; put = next; } }
    else if (k < e && has_name(old + i, old + e)) *already = 1;
    else if (kernel && k < e && old[k] != '#') put = next; /* after the last plugin: the storage drivers stay first */
    i = next;
  }
  if (!sections) return 0;
  const char *nl = crlf ? "\r\n" : "\n"; char add[96]; if (put < 0) put = n;
  snprintf(add, sizeof add, "%s%s" PLUGIN_DST "%s", put && old[put - 1] != '\n' ? nl : "", seen ? "" : crlf ? "*KERNEL\r\n" : "*KERNEL\n", nl);
  int a = strlen(add); char *o = malloc(n + a + 1); if (!o) return 0;
  memcpy(o, old, put); memcpy(o + put, add, a); memcpy(o + put + a, old + put, n - put); o[n + a] = 0; *len = n + a; return o;
}
static int listed(const char *path) { int n, l, y = 0; char *b = io_load(path, 1 << 18, &n); if (!b) return 0; free(config_add(b, n, &l, &y)); free(b); return y; }
static int in_config(void) {
  int any = 0; char p[64];
  for (int i = 0; i < 2; i++) { snprintf(p, sizeof p, "%s.txt", CONF[i]); if (io_stat(p, 0) != 1) continue; if (!listed(p)) return 0; any = 1; }
  return any && io_stat(PLUGIN_DST, 0) == 1;
}
static int same_file(const char *a, const char *b) { int n, m; char *x = io_load(a, 1 << 20, &n), *y = io_load(b, 1 << 20, &m); int k = x && y && n == m && !memcmp(x, y, n); free(x); free(y); return k; }
int setup_installed(void) { return in_config() && same_file(PLUGIN_SRC, PLUGIN_DST); }
int setup_old(void) { return in_config() && io_stat(PLUGIN_SRC, 0) == 1 && !same_file(PLUGIN_SRC, PLUGIN_DST); }
/* the game got its files from uma0, and not only its eboot: either the first drive was shared, or it was mounted twice */
/* the log cannot tell a game that plays from one that stops right after: only who holds the console can */
#define WORKS "ur0:data/umadiver/works.txt"
int setup_proved(void) { return io_stat(WORKS, 0) == 1; }
void setup_works(const char *id) { io_save(WORKS, id, strlen(id)); }

/* how encrypted games are read: 1, from the drive of the plugin; 2, from uma0 itself. The plugin reads it at every start */
#define WAY "ur0:data/umadiver/way.txt"
int setup_way(void) { int n; char *b = io_load(WAY, 8, &n); int w = b && n && b[0] == '2' ? 2 : 1; free(b); return w; }
int setup_way_set(int w) { io_mkdirs("ur0:data/umadiver"); return io_save(WAY, w == 2 ? "2" : "1", 1); }

int setup_alive(void) { int n; char *b = io_load(LOG_FILE, 1 << 22, &n); int y = b && strstr(b, "bridge on 0.51 "); free(b); return y; }
void setup_started(const char *id) {
  int64_t at = 0; char t[64]; io_stat(LOG_FILE, &at); io_mkdirs("ur0:data/umadiver"); int n = snprintf(t, sizeof t, "%s %lld\n", id, (long long)at); io_save(LAST_FILE, t, n);
}
int setup_what(char id[12], char *lines, int size) {
  int n = 0, m; long long at = 0; id[0] = lines[0] = 0; char *l = io_load(LAST_FILE, 200, &m), *b = io_load(LOG_FILE, 1 << 22, &n); int w = W_NONE;
  if (l && sscanf(l, "%9s %lld", id, &at) == 2 && at >= 0) {
    if (!b || !strstr(b, "bridge on 0.51 ")) w = W_DEAD;
    else if (at > n) w = W_UNSEEN;
    else {
      char k[40]; const char *t = b + at;
#define SAID(x) (snprintf(k, sizeof k, "%s " x, id), strstr(t, k))
      const char *one = SAID("app: uma0 00000000"), *two = one ? strstr(one + 1, k) : 0;
      w = SAID("app: shared 00000000") || two ? W_SHARED : SAID("app gone") ? W_GONE : SAID("app: uma0 8") ? W_BUSY : one ? W_HALF : SAID("app: ux0") ? W_UX0 : W_UNSEEN;
#undef SAID
    }
  } else id[0] = 0;
  if (b) { /* what was written from that start on; without one, the end */
    const char *p = b + n; int k = 0, o = 0;
    if (id[0] && at < n) p = b + at; else while (p > b) { if (p[-1] == '\n' && p != b + n && ++k == 9) break; p--; }
    for (k = 0; *p && k < 9 && o < size - 1; p++) { lines[o++] = *p; k += *p == '\n'; }
    lines[o] = 0;
  }
  free(l); free(b); return w;
}

int setup_told(int now) {
  int n; char t[80], *l = io_load(LAST_FILE, 60, &n); int y = l && strstr(l, "told"); if (l && now && !y) io_save(LAST_FILE, t, snprintf(t, sizeof t, "%.*stold\n", n, l)); free(l); return y;
}
static int put_file(const char *path, const void *p, int n, int mode) { int h = io_open(path, mode), at = 0, r = 0; if (h < 0) return -1; while (at < n && (r = io_write(h, (const char *)p + at, n - at)) > 0) at += r; io_close(h); return at == n ? 0 : -1; }
static int check(const char *path, const void *p, int n) { int l; char *b = io_load(path, n, &l); int y = b && l == n && !memcmp(b, p, n); free(b); return y; }

static int one_config(const char *name) {
  char path[64], copy[64]; int n, m, y, i, r = S_OK; snprintf(path, sizeof path, "%s.txt", name);
  char *old = io_load(path, 1 << 18, &n), *now; if (!old) return S_STRANGE;
  now = config_add(old, n, &m, &y); if (!now) { free(old); return S_STRANGE; }
  if (y) { free(old); free(now); return S_ALREADY; }
  for (i = 1; i < 1000; i++) { snprintf(copy, sizeof copy, "%s.umadiver-%d.txt", name, i); if (!io_stat(copy, 0)) break; }
  if (i == 1000 || io_save(copy, old, n)) r = S_BACKUP; /* the config has not been touched yet */
  else if (put_file(path, now, m, IO_KEEP) || !check(path, now, m)) r = !put_file(path, old, n, IO_NEW) && check(path, old, n) ? S_RESTORED : S_WRITE; /* the new one is longer: written over, the file is never empty */
  free(old); free(now); return r;
}
int setup_update(void) {
  int n; void *s = io_load(PLUGIN_SRC, 1 << 20, &n); if (!s) return S_PLUGIN;
  int r = !memcmp(s, "SCE\0", 4) && !io_save(PLUGIN_DST, s, n) && check(PLUGIN_DST, s, n) ? S_OK : S_PLUGIN; free(s); return r;
}
int setup_install(void) {
  int have[2], n, r = S_ALREADY; char p[64];
  for (int i = 0; i < 2; i++) {
    snprintf(p, sizeof p, "%s.txt", CONF[i]); have[i] = io_stat(p, 0) == 1; if (!have[i]) continue;
    int l, m, y; char *b = io_load(p, 1 << 18, &l), *t = b ? config_add(b, l, &m, &y) : 0; free(b); if (!t) return S_STRANGE; free(t); /* both are looked at before anything is written */
  }
  if (!have[0] && !have[1]) return S_NOCONFIG;
  if (plat_battery() < 15) return S_BATTERY;
  void *s = io_load(PLUGIN_SRC, 1 << 20, &n); if (!s) return S_PLUGIN;
  if (memcmp(s, "SCE\0", 4) || (!check(PLUGIN_DST, s, n) && io_save(PLUGIN_DST, s, n))) { free(s); return S_PLUGIN; }
  free(s); plat_busy(1);
  for (int i = 0; i < 2; i++) if (have[i]) { int k = one_config(CONF[i]); if (k < 0) { r = k; break; } if (k == S_OK) r = S_OK; }
  plat_busy(0); return r;
}
