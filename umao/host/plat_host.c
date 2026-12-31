/* The console, played by a PC: folders under $ROOT, a picture for every "shot" in $KEYS */
#include <dirent.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>
#include "bubble.h"
#include "core.h"
#include "plat.h"
#include "img.h"
unsigned char *stbi_write_png_to_mem(const unsigned char *, int, int, int, int, int *);
#define STB_TRUETYPE_IMPLEMENTATION
#include "../src/stb_truetype.h"
static const char *root; static char *keys; static FILE *fh[64]; static DIR *dh[64]; static char dp[64][700]; int fail_after = -1; static int bridge; static unsigned clk;
static const char *px(const char *p) { static char b[4][900]; static int i; i = (i + 1) % 4; char *o = b[i]; int n = snprintf(o, 900, "%s/", root); for (; *p && n < 890; p++) if (*p == ':') { if (p[1] != '/') o[n++] = '/'; } else o[n++] = *p; o[n] = 0; return o; }
int io_stat(const char *p, int64_t *z) { struct stat s; if (stat(px(p), &s)) return 0; if (z) *z = s.st_size; return S_ISDIR(s.st_mode) ? 2 : 1; }
int io_open(const char *p, int m) { for (int i = 0; i < 64; i++) if (!fh[i]) return (fh[i] = fopen(px(p), m == IO_READ ? "rb" : m == IO_NEW ? "wb" : "rb+")) ? i : -1; return -1; }
int io_read(int h, void *p, int n) { return fread(p, 1, n, fh[h]); }
int io_write(int h, const void *p, int n) { if (fail_after >= 0) { if (fail_after < n) { n = fail_after; fail_after = -1; if (n) fwrite(p, 1, n, fh[h]); return -1; } fail_after -= n; } return fwrite(p, 1, n, fh[h]); }
int io_seek(int h, int64_t a) { return fseeko(fh[h], a, SEEK_SET); }
void io_close(int h) { fclose(fh[h]); fh[h] = 0; }
int io_opendir(const char *p) { for (int i = 0; i < 64; i++) if (!dh[i]) { snprintf(dp[i], 700, "%s", p); return (dh[i] = opendir(px(p))) ? i : -1; } return -1; }
int io_readdir(int h, Ent *e) { struct dirent *d; do d = readdir(dh[h]); while (d && d->d_name[0] == '.' && (!d->d_name[1] || d->d_name[1] == '.')); if (!d) return 0; char b[1000]; snprintf(b, 1000, "%s/%s", dp[h], d->d_name); snprintf(e->name, 256, "%s", d->d_name); e->size = 0; e->dir = io_stat(b, &e->size) == 2; return 1; }
void io_closedir(int h) { closedir(dh[h]); dh[h] = 0; }
int io_mkdir(const char *p) { return mkdir(px(p), 0777); }
int io_move(const char *a, const char *b) { if (io_stat(b, 0)) return -1; return rename(px(a), px(b)); }
int64_t io_free(const char *d) { (void)d; return getenv("FREE") ? atoll(getenv("FREE")) : 9LL << 30; }

struct Tex { unsigned char *p; int w, h; }; static unsigned char fb[960 * 544 * 4]; static stbtt_fontinfo font;
static void dot(int x, int y, unsigned c, float k) { if (x < 0 || y < 0 || x >= 960 || y >= 544) return; unsigned char *p = fb + 4 * (y * 960 + x); float a = (c >> 24) / 255.f * k; for (int i = 0; i < 3; i++) p[i] = p[i] * (1 - a) + (c >> 8 * i & 255) * a + .5f; p[3] = 255; }
int plat_init(void) { return 0; }
int plat_italian(void) { return !getenv("EN"); }
void gfx_begin(void) { memset(fb, 0, sizeof fb); }
void gfx_end(void) { clk += 16; }
void gfx_rect(float x, float y, float w, float h, unsigned c) { for (int j = y; j < y + h; j++) for (int i = x; i < x + w; i++) dot(i, j, c, 1); }
Tex *gfx_tex(const unsigned char *r, int w, int h) { Tex *t = malloc(sizeof *t); t->w = w; t->h = h; t->p = malloc(w * h * 4); memcpy(t->p, r, w * h * 4); return t; }
void gfx_tex_free(Tex *t) { free(t->p); free(t); }
void gfx_part(Tex *t, float sx, float sy, float sw, float sh, float x, float y, float w, float h, unsigned c) { for (int j = 0; j < h; j++) for (int i = 0; i < w; i++) { unsigned v; int a = sx + i * sw / w, b = sy + j * sh / h; if (a >= t->w || b >= t->h || a < 0 || b < 0) continue; memcpy(&v, t->p + 4 * (b * t->w + a), 4); unsigned q = v & 0xFF000000; for (int n = 0; n < 24; n += 8) q |= (v >> n & 255) * (c >> n & 255) / 255 << n; dot(x + i, y + j, q, (c >> 24) / 255.f); } }
void gfx_draw(Tex *t, float x, float y, float w, float h, unsigned c) { gfx_part(t, 0, 0, t->w, t->h, x, y, w, h, c); }
static int next(const char **s) { const unsigned char *p = (void *)*s; int c = *p++, n = c >= 0xF0 ? 3 : c >= 0xE0 ? 2 : c >= 0xC0 ? 1 : 0; if (n) c &= 0x3F >> n; while (n-- && *p) c = c << 6 | (*p++ & 63); *s = (void *)p; return c; }
static float walk(float x, float y, int size, unsigned c, const char *s, int draw) { float k = stbtt_ScaleForMappingEmToPixels(&font, size); while (*s) { int g = next(&s), adv, l; stbtt_GetCodepointHMetrics(&font, g, &adv, &l); if (draw) { int w, h, a, b; unsigned char *m = stbtt_GetCodepointBitmap(&font, k, k, g, &w, &h, &a, &b); for (int j = 0; j < h; j++) for (int i = 0; i < w; i++) if (m[j * w + i]) dot(x + a + i, y + b + j, c, m[j * w + i] / 255.f); stbtt_FreeBitmap(m, 0); } x += adv * k; } return x; }
void gfx_tex_put(Tex *t, int x, int y, int w, int h, const unsigned char *p) { for (int j = 0; j < h; j++) memcpy(t->p + 4 * ((y + j) * t->w + x), p + j * w * 4, w * 4); } void gfx_wait(void) {}
void sys_text(float x, float y, int z, unsigned c, const char *s) { walk(x, y, z, c, s, 1); }
int sys_text_w(int z, const char *s) { return walk(0, 0, z, 0, s, 0) + .5f; }
int ui_run(void);
int plat_input(int *x, int *y) {
  static const struct { const char *n; int k; } K[] = {{"up", 1}, {"down", 2}, {"left", 4}, {"right", 8}, {"ok", 16}, {"back", 32}, {"tri", 64}, {"sq", 128}, {"L", 256}, {"R", 512}, {"start", 1024}, {"select", 2048}};
  char w[80]; int n; *x = *y = 0; if (!keys || sscanf(keys, "%79s%n", w, &n) != 1) plat_exit();
  keys += n; if (!strcmp(w, ".")) return 0;
  if (!strncmp(w, "shot:", 5)) { char b[200]; int l; snprintf(b, 200, "%s.png", w + 5); unsigned char *z = stbi_write_png_to_mem(fb, 960 * 4, 960, 544, 4, &l); FILE *f = fopen(b, "wb"); fwrite(z, 1, l, f); fclose(f); free(z); return 0; }
  if (!strncmp(w, "tap:", 4)) { sscanf(w + 4, "%d,%d", x, y); return P_TOUCH; }
  for (int i = 0; i < 12; i++) if (!strcmp(w, K[i].n)) return K[i].k;
  printf("key? %s\n", w); exit(2);
}
int plat_keyboard(const char *t, char *s, int n) { (void)t; snprintf(s, n, "%s", getenv("TYPE") ? getenv("TYPE") : ""); return 1; }
int plat_mount_code;
int plat_mount(const char *a, char m[32]) { char p[200]; plat_mount_code = getenv("REFUSED") ? (int)0x80010016 : 0; snprintf(p, 200, "dec0:%.20s", strrchr(a, '/') + 1); if (!io_stat(p, 0)) return -1; snprintf(m, 32, "%s", p); return 0; }
void plat_umount(const char *m) { (void)m; }
int plat_promote(const char *f) { /* what the system does, more or less: checks, then moves the folder */
  char p[400], id[12], cat[8], to[64]; int n; if (getenv("REFUSE")) return 0x80AA0001;
  snprintf(p, 400, "%s/sce_sys/param.sfo", f); unsigned char *s = io_load(p, 1 << 20, &n); if (!s) return -2; sfo_str(s, n, "TITLE_ID", id, 12); sfo_str(s, n, "CATEGORY", cat, 8); free(s);
  snprintf(p, 400, "%s/sce_sys/package/head.bin", f); char q[400]; snprintf(q, 400, "%s/sce_pfs", f); if (io_stat(p, 0) != 1 && io_stat(q, 0) != 2) return -3; if (strcmp(f, "ux0:temp/app") && strcmp(f, "ux0:temp/patch")) return 0x80AF5500; snprintf(p, 400, "%s/eboot.bin", f); if (io_stat(p, 0) != 1) return -4;
  snprintf(p, 400, "%s/" MARKER, f); if (io_stat(p, 0)) return -5;
  snprintf(to, 64, "ux0:%s/%s", !strcmp(cat, "gp") ? "patch" : "app", id); if (io_stat(to, 0)) return -6; printf("promote %s\n", to); return rename(px(f), px(to));
}
int plat_launch(const char *id) { printf("launch %s\n", id); return 0; }
int plat_bridge(void) { return bridge; }
int plat_bridge_old(void) { return getenv("OLD") != 0; }
int plat_bridge_load(const char *p) { printf("load %s\n", p); bridge = 1; return 0; }
int plat_battery(void) { return getenv("BATT") ? atoi(getenv("BATT")) : 80; }
void plat_busy(int on) { (void)on; }
unsigned plat_now(void) { return clk += 7; }
void plat_exit(void) { exit(0); }
#ifndef TEST
int main(void) { root = getenv("ROOT"); keys = getenv("KEYS"); FILE *f = fopen("/usr/share/fonts/truetype/dejavu/DejaVuSansCondensed.ttf", "rb"); unsigned char *d = malloc(4 << 20); if (!fread(d, 1, 4 << 20, f)) return 1; stbtt_InitFont(&font, d, 0); return ui_run(); }
#else
void host_root(const char *r) { root = r; }
#endif
