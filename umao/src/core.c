/* UMA Diver - what is on uma0. GPL-3.0 */
#include <ctype.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "core.h"
#include "bubble.h"
#include "plat.h"
#include "stb_image.h"

Item *items; int nitems, scan_total, scan_done;
static int room;
typedef struct { char path[320]; int kind; } Todo;
static Todo *todo; static int ntodo, rtodo;
typedef struct { char id[12], path[256]; } Bub;
static Bub *bub; static int nbub;

void *io_load(const char *path, int max, int *len) {
  int64_t size; if (io_stat(path, &size) != 1 || size > max) return 0;
  int h = io_open(path, IO_READ); if (h < 0) return 0;
  unsigned char *p = malloc(size + 1); int at = 0, r = 0;
  while (p && at < size && (r = io_read(h, p + at, size - at)) > 0) at += r;
  io_close(h);
  if (!p || at != size) { free(p); return 0; }
  p[at] = 0; if (len) *len = at; return p;
}
static int write_all(const char *path, const void *p, int n, int mode) {
  int h = io_open(path, mode), at = 0, r = 0; if (h < 0) return -1;
  while (at < n && (r = io_write(h, (const char *)p + at, n - at)) > 0) at += r;
  io_close(h); return at == n ? 0 : -1;
}
static int same_file(const char *path, const void *p, int n) {
  int l; char *b = io_load(path, n, &l); int ok = b && l == n && !memcmp(b, p, n); free(b); return ok;
}
int io_save(const char *path, const void *p, int n) { return !write_all(path, p, n, IO_NEW) && same_file(path, p, n) ? 0 : -1; }
int io_mkdirs(const char *path) {
  char b[400]; size_t n = 0; while (n < sizeof b && path[n]) n++; if (n == sizeof b) return -1; memcpy(b, path, n + 1); char *c = strchr(b, ':'); if (!c) return -1;
  for (c++; *c; c++) if (*c == '/' && c[-1] != ':') { *c = 0; io_mkdir(b); *c = '/'; }
  io_mkdir(b); return io_stat(b, 0) == 2 ? 0 : -1;
}

static unsigned u16(const unsigned char *p) { return p[0] | p[1] << 8; }
static unsigned u32(const unsigned char *p) { return p[0] | p[1] << 8 | p[2] << 16 | (unsigned)p[3] << 24; }

static const unsigned char *sfo_find(const unsigned char *s, int n, const char *key) {
  if (n < 20 || memcmp(s, "\0PSF", 4)) return 0;
  unsigned kt = u32(s + 8), dt = u32(s + 12), c = u32(s + 16), i, un = n;
  for (i = 0; i < c && 20 + 16 * (i + 1) <= un; i++) {
    const unsigned char *e = s + 20 + 16 * i; unsigned k = kt + u16(e), d = dt + u32(e + 12);
    if (kt > un || dt > un || k >= un || !memchr(s + k, 0, un - k) || d > un || u32(e + 8) > un - d || u32(e + 4) > u32(e + 8)) continue;
    if (!strcmp((const char *)s + k, key)) return e;
  }
  return 0;
}
int sfo_str(const unsigned char *s, int n, const char *key, char *out, int size) {
  const unsigned char *e = sfo_find(s, n, key); out[0] = 0; if (!e || e[3] == 4) return 0;
  int l = u32(e + 4), i = 0; const char *v = (const char *)s + u32(s + 12) + u32(e + 12);
  while (i < l && i < size - 1 && v[i]) { out[i] = v[i]; i++; }
  if (i == size - 1 && i < l && ((unsigned char)v[i] & 0xC0) == 0x80) { while (i && ((unsigned char)out[i - 1] & 0xC0) == 0x80) i--; if (i) i--; } /* no half letter */
  out[i] = 0; return i > 0;
}
int sfo_set(unsigned char *s, int n, const char *key, const char *val) {
  unsigned char *e = (unsigned char *)sfo_find(s, n, key); if (!e || e[3] == 4) return -1;
  unsigned max = u32(e + 8), l = strlen(val); if (l + 1 > max) { l = max - 1; while (l && ((unsigned char)val[l] & 0xC0) == 0x80) l--; }
  unsigned char *v = s + u32(s + 12) + u32(e + 12);
  memset(v, 0, max); memcpy(v, val, l); l++; e[4] = l; e[5] = l >> 8; e[6] = l >> 16; e[7] = l >> 24; return 0;
}
void one_line(char *s) { char *d = s, *b = s; for (; *s; s++) if (*s == '\n' || *s == '\r' || *s == '\t') { if (d != b && d[-1] != ' ') *d++ = ' '; } else *d++ = *s; *d = 0; }
int same_path(const char *a, const char *b) {
  for (;;) {
    if (*a == ':' && *b == ':') { a++; b++; while (*a == '/') a++; while (*b == '/') b++; continue; }
    if (tolower((unsigned char)*a) != tolower((unsigned char)*b)) return 0;
    if (!*a) return 1;
    a++; b++;
  }
}

/* ---- PSP discs: ISO, CSO 1 and 2, ZSO */
typedef struct { int h, kind, ver, shift; unsigned block, count; int64_t size; int64_t have; unsigned char *buf, *raw; } Img;
static int at(int h, int64_t off, void *p, int n) { int r = 0, k = 0; if (io_seek(h, off) < 0) return -1; while (k < n && (r = io_read(h, (char *)p + k, n - k)) > 0) k += r; return k; }
static int lz4(const unsigned char *s, int n, unsigned char *d, int m) {
  const unsigned char *e = s + n; int o = 0;
  while (s < e && o < m) {
    int t = *s++, l = t >> 4, b; if (l == 15) do { if (s >= e) return -1; b = *s++; l += b; } while (b == 255);
    if (l > e - s || l > m - o) return -1;
    memcpy(d + o, s, l); s += l; o += l; if (s >= e || o >= m) break;
    if (e - s < 2) return -1;
    int back = s[0] | s[1] << 8; s += 2; if (!back || back > o) return -1;
    l = t & 15; if (l == 15) do { if (s >= e) return -1; b = *s++; l += b; } while (b == 255);
    for (l += 4; l-- && o < m; o++) d[o] = d[o - back];
  }
  return o;
}
static int img_open(Img *g, const char *path) {
  unsigned char x[24]; memset(g, 0, sizeof *g); g->have = -1;
  if ((g->h = io_open(path, IO_READ)) < 0) return -1;
  if (at(g->h, 0, x, 24) != 24) goto bad;
  if (!memcmp(x, "CISO", 4) || !memcmp(x, "ZISO", 4)) {
    g->kind = x[0]; g->ver = x[20]; g->shift = x[21]; g->block = u32(x + 16); g->size = u32(x + 8);
    if (g->block < 512 || g->block > 1 << 20 || g->shift > 16) goto bad;
    g->count = (g->size + g->block - 1) / g->block; g->buf = malloc(g->block); g->raw = malloc(g->block * 2 + 64);
    if (!g->buf || !g->raw) goto bad;
  }
  return 0;
bad: io_close(g->h); free(g->buf); free(g->raw); return -1;
}
static void img_close(Img *g) { io_close(g->h); free(g->buf); free(g->raw); }
static int img_read(Img *g, int64_t off, void *p, int n) {
  if (!g->kind) return at(g->h, off, p, n) == n ? 0 : -1;
  while (n > 0) {
    int64_t b = off / g->block; int in = off % g->block, k = g->block - in; if (k > n) k = n;
    if (b >= g->count) return -1;
    if (b != g->have) {
      unsigned char x[8]; g->have = -1; if (at(g->h, 24 + 4 * b, x, 8) != 8) return -1;
      unsigned a = u32(x), z = u32(x + 4); int64_t from = (int64_t)(a & 0x7FFFFFFF) << g->shift, to = (int64_t)(z & 0x7FFFFFFF) << g->shift, len = to - from;
      int top = a >> 31, plain = g->ver >= 2 ? len >= g->block : top, l4 = g->kind == 'Z' || (g->ver >= 2 && top), r;
      if (len <= 0 || len > g->block * 2 + 64) return -1;
      if (plain) len = g->block;
      if ((r = at(g->h, from, g->raw, len)) <= 0) return -1;
      if (plain) memcpy(g->buf, g->raw, g->block);
      else if ((l4 ? lz4(g->raw, r, g->buf, g->block) : stbi_zlib_decode_noheader_buffer((char *)g->buf, g->block, (char *)g->raw, r)) < 1) return -1;
      g->have = b;
    }
    memcpy(p, g->buf + in, k); p = (char *)p + k; off += k; n -= k;
  }
  return 0;
}
static unsigned char *iso_file(Img *g, const char *name, int max, int *len) { /* a file of PSP_GAME */
  unsigned char s[2048]; if (img_read(g, 16 * 2048, s, 2048) || memcmp(s + 1, "CD001", 5)) return 0;
  unsigned lba = u32(s + 158), size = u32(s + 166); const char *want = "PSP_GAME";
  for (int level = 0; level < 2; level++, want = name) {
    int found = 0;
    for (unsigned o = 0; o < size && o < 64 * 2048 && !found; o += 2048) {
      if (img_read(g, ((int64_t)lba) * 2048 + o, s, 2048)) return 0;
      for (int i = 0; i + 33 < 2048 && s[i] >= 34 && i + s[i] <= 2048; i += s[i]) {
        int n = s[i + 32], w = strlen(want); if (i + 33 + n > 2048) break;
        if (n >= w && !memcmp(s + i + 33, want, w) && (n == w || s[i + 33 + w] == ';')) { lba = u32(s + i + 2); size = u32(s + i + 10); found = 1; break; }
      }
    }
    if (!found) return 0;
  }
  if (!size || size > (unsigned)max) return 0;
  unsigned char *p = malloc(size); if (p && img_read(g, ((int64_t)lba) * 2048, p, size)) { free(p); p = 0; }
  if (len) *len = size;
  return p;
}
static unsigned char *pbp_part(const char *path, int part, int max, int *len, unsigned *off) {
  unsigned char x[40]; int h = io_open(path, IO_READ); unsigned char *p = 0; if (h < 0) return 0;
  if (at(h, 0, x, 40) == 40 && !memcmp(x, "\0PBP", 4)) {
    unsigned a = u32(x + 8 + 4 * part), b = part < 7 ? u32(x + 12 + 4 * part) : a + 16; if (off) *off = a;
    if (b > a && b - a <= (unsigned)max && (p = malloc(b - a))) { if (at(h, a, p, b - a) != (int)(b - a)) { free(p); p = 0; } else if (len) *len = b - a; }
  }
  io_close(h); return p;
}

static int is_png(const unsigned char *p, int n) { return p && n > 33 && !memcmp(p, "\x89PNG\r\n\x1a\n", 8); }
unsigned char *item_picture(const Item *it, char what, int *len) {
  char p[400]; unsigned char *b = 0; int max = 4 << 20;
  if (it->kind == K_DIR) {
    const char *name = what == 'i' ? "icon0.png" : "pic0.png";
    snprintf(p, sizeof p, DATA "/icons/%s-%s", it->id, name); if ((b = io_load(p, max, len)) && is_png(b, *len)) return b;
    free(b);
    if (what == 'i') { snprintf(p, sizeof p, "ur0:appmeta/%s/icon0.png", it->id); if ((b = io_load(p, max, len)) && is_png(b, *len)) return b; free(b); }
    snprintf(p, sizeof p, "%s/sce_sys/%s", it->path, name); if ((b = io_load(p, max, len)) && is_png(b, *len)) return b;
    free(b); b = 0;
    char mp[32]; /* the game's files are encrypted: the system opens them */
    if (what == 'i' && !plat_mount(it->path, mp)) {
      snprintf(p, sizeof p, "%s/sce_sys/%s", mp, name); b = io_load(p, max, len);
      if (b && !is_png(b, *len)) { free(b); b = 0; }
      plat_umount(mp);
      if (b) { io_mkdirs(DATA "/icons"); snprintf(p, sizeof p, DATA "/icons/%s-%s", it->id, name); io_save(p, b, *len); }
    }
    return b;
  }
  if (it->kind == K_PBP) b = pbp_part(it->path, what == 'i' ? 1 : 4, max, len, 0);
  else { Img g; if (!img_open(&g, it->path)) { b = iso_file(&g, what == 'i' ? "ICON0.PNG" : "PIC1.PNG", max, len); img_close(&g); } }
  if (b && !is_png(b, *len)) { free(b); b = 0; }
  return b;
}

/* ---- the search */
static void add_todo(const char *path, int kind) {
  if (ntodo == rtodo) { int r = rtodo ? rtodo * 2 : 256; Todo *t = realloc(todo, r * sizeof *t); if (!t) return; todo = t; rtodo = r; }
  snprintf(todo[ntodo].path, sizeof todo->path, "%s", path); todo[ntodo++].kind = kind;
}
static int ends(const char *s, const char *e) { int a = strlen(s), b = strlen(e); if (a < b) return 0; for (s += a - b; *s; s++, e++) if (tolower((unsigned char)*s) != *e) return 0; return 1; }
static void look(const char *dir, int kind, int depth) {
  char p[640], q[700]; Ent e; int h = io_opendir(dir); if (h < 0) return;
  while (io_readdir(h, &e)) {
    if (e.name[0] == '.') continue;
    if (snprintf(p, sizeof p, "%s/%s", dir, e.name) >= 300) continue;
    if (kind == K_DIR) { snprintf(q, sizeof q, "%s/sce_sys/param.sfo", p); if (e.dir && io_stat(q, 0) == 1) add_todo(p, kind); }
    else if (kind == K_PBP) {
      if (!e.dir) continue;
      snprintf(q, sizeof q, "%s/EBOOT.PBP", p); if (io_stat(q, 0) == 1) add_todo(q, kind); else if (depth) look(p, kind, depth - 1);
    } else if (e.dir) { if (depth) look(p, kind, depth - 1); }
    else if (ends(e.name, ".iso") || ends(e.name, ".cso") || ends(e.name, ".zso") || ends(e.name, ".jso") || ends(e.name, ".dax")) add_todo(p, kind);
  }
  io_closedir(h);
}
static void read_bubbles(void) { /* those that already start a PSP or PS1 game, whoever made them */
  Ent e; char p[320]; free(bub); bub = 0; nbub = 0; int h = io_opendir("ux0:app"); if (h < 0) return;
  while (io_readdir(h, &e)) {
    if (!e.dir || strlen(e.name) != 9 || !strcmp(e.name, "RETROLNCR") || !strcmp(e.name, "ADRLANCHR")) continue;
    snprintf(p, sizeof p, "ux0:app/%s/data/boot.bin", e.name); int n; char *b = io_load(p, 4096, &n); if (!b) continue;
    Bub *t = n >= 320 && !memcmp(b, "ABB", 4) ? realloc(bub, (nbub + 1) * sizeof *t) : 0;
    if (t) { bub = t; snprintf(t[nbub].id, 12, "%.9s", e.name); snprintf(t[nbub].path, 256, "%.255s", b + 64); nbub++; }
    free(b);
  }
  io_closedir(h);
}
void item_refresh(Item *it) {
  char p[128]; it->bubble = B_NONE; it->bubble_id[0] = 0;
  if (it->kind == K_DIR) {
    snprintf(p, sizeof p, "ux0:app/%s", it->id); if (io_stat(p, 0) != 2) return;
    snprintf(p, sizeof p, "ux0:app/%s/" MARKER, it->id); it->bubble = io_stat(p, 0) == 1 ? B_LINK : B_REAL; strcpy(it->bubble_id, it->id);
  } else {
    read_bubbles();
    for (int i = 0; i < nbub; i++) if (same_path(bub[i].path, it->path)) {
      it->bubble = B_LINK; strcpy(it->bubble_id, bub[i].id);
      if (it->type == T_PS1) bubble_register_emulated_save_id("ps1", it->id);
      else if (it->type == T_PSP) bubble_register_emulated_save_id("psp", it->id);
    }
  }
}
void scan_begin(void) {
  nitems = ntodo = scan_done = 0; read_bubbles();
  look("uma0:app", K_DIR, 0); look("uma0:pspemu/ISO", K_ISO, 2); look("uma0:pspemu/PSP/GAME", K_PBP, 1);
  scan_total = ntodo;
}
int scan_step(void) {
  if (scan_done >= ntodo) return 0;
  Todo *t = &todo[scan_done++]; unsigned char *s = 0; int n = 0; Item x; memset(&x, 0, sizeof x); char p[400], cat[8];
  x.kind = t->kind; x.size = -1; strcpy(x.path, t->path);
  if (t->kind == K_DIR) { snprintf(p, sizeof p, "%s/sce_sys/param.sfo", t->path); s = io_load(p, 1 << 20, &n); }
  else if (t->kind == K_PBP) { s = pbp_part(t->path, 0, 1 << 20, &n, 0); io_stat(t->path, &x.size); }
  else { Img g; if (!img_open(&g, t->path)) { s = iso_file(&g, "PARAM.SFO", 1 << 20, &n); img_close(&g); } io_stat(t->path, &x.size); }
  if (s) {
    sfo_str(s, n, "TITLE", x.title, sizeof x.title); one_line(x.title);
    if (!sfo_str(s, n, "TITLE_ID", x.id, sizeof x.id)) sfo_str(s, n, "DISC_ID", x.id, sizeof x.id);
    if (!sfo_str(s, n, "APP_VER", x.ver, sizeof x.ver)) sfo_str(s, n, "DISC_VERSION", x.ver, sizeof x.ver);
    sfo_str(s, n, "CATEGORY", cat, sizeof cat);
  } else cat[0] = 0;
  free(s);
  char name[320]; snprintf(name, sizeof name, "%s", t->path); if (t->kind == K_PBP) *strrchr(name, '/') = 0;
  const char *base = strrchr(name, '/') + 1;
  if (!x.title[0]) snprintf(x.title, sizeof x.title, "%.127s", base);
  if (t->kind == K_DIR) {
    if (!x.id[0] || strcmp(x.id, base)) return 1; /* the folder must have the name of the game: otherwise it cannot start */
    x.type = !strncmp(x.id, "PCS", 3) || !strncmp(x.id, "NPXS", 4) ? T_VITA : T_HB; item_refresh(&x);
  } else {
    x.type = T_PSP;
    if (t->kind == K_PBP) { unsigned char *d = pbp_part(t->path, 7, 16, &n, 0); if (!strcmp(cat, "ME") || (d && (!memcmp(d, "PSISOIMG", 8) || !memcmp(d, "PSTITLEI", 8)))) x.type = T_PS1; free(d); }
    for (int i = 0; i < nbub; i++) if (same_path(bub[i].path, x.path)) { x.bubble = B_LINK; strcpy(x.bubble_id, bub[i].id); }
  }
  if (nitems == room) { int r = room ? room * 2 : 256; Item *q = realloc(items, r * sizeof *q); if (!q) return 1; items = q; room = r; }
  items[nitems++] = x; return 1;
}
