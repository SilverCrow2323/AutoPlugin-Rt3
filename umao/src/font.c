/* UMAO! - letters from a TTF file. Each one is drawn once and kept in a sheet; those that the file lacks come from the
 * system. The same on the console and on a PC. GPL-3.0 */
#include <stdlib.h>
#include <string.h>
#include "io.h"
#include "plat.h"
#define STB_TRUETYPE_IMPLEMENTATION
#define STBTT_STATIC
#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wunused-function"
#include "stb_truetype.h"
#pragma GCC diagnostic pop
#define SIDE 1024
#define KEPT 2048
typedef struct { unsigned key; short x, y, w, h, ox, oy; float adv; } Glyph; /* key: letter << 8 | size, 0 for none */
static unsigned char *file; static stbtt_fontinfo info; static Tex *sheet; static Glyph kept[KEPT]; static int px, py, ph, many;
static void blank(void) { memset(kept, 0, sizeof kept); px = py = ph = many = 0; }
int font_set(const char *path) { /* 0: the one of the system */
  int n; unsigned char *f = path ? io_load(path, 1 << 20, &n) : 0;
  if (f && !stbtt_InitFont(&info, f, stbtt_GetFontOffsetForIndex(f, 0))) { free(f); f = 0; }
  free(file); file = f; blank();
  if (file && !sheet) { unsigned char *z = calloc(SIDE * SIDE, 4); if (z) sheet = gfx_tex(z, SIDE, SIDE); free(z); if (!sheet) { free(file); file = 0; } }
  return file != 0;
}
static int next(const char **s) { const unsigned char *p = (const void *)*s; int c = *p++, n = c >= 0xF0 ? 3 : c >= 0xE0 ? 2 : c >= 0xC0 ? 1 : 0; if (n) c &= 0x3F >> n; while (n-- && *p) c = c << 6 | (*p++ & 63); *s = (const char *)p; return c; }
static Glyph *glyph(int c, int size) {
  unsigned key = (unsigned)c << 8 | (size & 255), h = key * 2654435761u >> 21; Glyph *g;
  while ((g = &kept[h % KEPT])->key) { if (g->key == key) return g; h++; }
  int i = stbtt_FindGlyphIndex(&info, c); if (!i) return 0;
  float k = stbtt_ScaleForMappingEmToPixels(&info, size); int a, l, x0, y0, x1, y1; stbtt_GetGlyphHMetrics(&info, i, &a, &l); stbtt_GetGlyphBitmapBox(&info, i, k, k, &x0, &y0, &x1, &y1);
  int w = x1 - x0, t = y1 - y0; if (w > 200 || t > 200) return 0;
  if (px + w + 2 > SIDE) { px = 0; py += ph + 2; ph = 0; }
  if (py + t + 2 > SIDE || many > KEPT * 3 / 4) { gfx_wait(); blank(); return glyph(c, size); } /* full: it starts again */
  if (w > 0 && t > 0) {
    unsigned char *m = malloc(w * t), *p = malloc(w * t * 4); if (!m || !p) { free(m); free(p); return 0; }
    stbtt_MakeGlyphBitmap(&info, m, w, t, w, k, k, i); for (int j = 0; j < w * t; j++) { p[j * 4] = p[j * 4 + 1] = p[j * 4 + 2] = 255; p[j * 4 + 3] = m[j]; }
    gfx_tex_put(sheet, px, py, w, t, p); free(m); free(p);
  }
  *g = (Glyph){key, px, py, w > 0 ? w : 0, t > 0 ? t : 0, x0, y0, a * k}; px += w + 2; if (t > ph) ph = t; many++; return g;
}
static float run(float x, float y, int size, unsigned c, const char *s, int draw) {
  float from = x;
  while (*s) {
    const char *at = s; int u = next(&s); Glyph *g = glyph(u, size);
    if (!g) { char t[8]; int n = s - at; if (n > 7) n = 7; memcpy(t, at, n); t[n] = 0; if (draw) sys_text(x, y, size, c, t); x += sys_text_w(size, t); continue; }
    if (draw && g->w) gfx_part(sheet, g->x, g->y, g->w, g->h, (int)(x + g->ox + .5f), (int)(y + g->oy + .5f), g->w, g->h, c);
    x += g->adv;
  }
  return x - from;
}
void gfx_text(float x, float y, int size, unsigned c, const char *s) { if (file) run(x, y, size, c, s, 1); else sys_text(x, y, size, c, s); }
int gfx_text_w(int size, const char *s) { return file ? (int)(run(0, 0, size, 0, s, 0) + .99f) : sys_text_w(size, s); }
