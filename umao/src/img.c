/* Pictures of the bubbles. GPL-3.0 */
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include "img.h"
#define STBI_ONLY_PNG
#define STBI_NO_STDIO
#define STBI_MAX_DIMENSIONS 4096
#define STB_IMAGE_IMPLEMENTATION
#include "stb_image.h"
#define STBI_WRITE_NO_STDIO
#define STB_IMAGE_WRITE_IMPLEMENTATION
#include "stb_image_write.h"

unsigned char *img_load(const unsigned char *d, int n, int *w, int *h) { int c; return stbi_load_from_memory(d, n, w, h, &c, 4); }

static void sample(const unsigned char *s, int w, int h, float x0, float y0, float x1, float y1, float out[4]) { /* mean of an area, or bilinear when it is under a pixel */
  if (x1 - x0 < 1.f) { float c = (x0 + x1) / 2 - .5f; x0 = c; x1 = c + 1; }
  if (y1 - y0 < 1.f) { float c = (y0 + y1) / 2 - .5f; y0 = c; y1 = c + 1; }
  float t = 0; out[0] = out[1] = out[2] = out[3] = 0;
  int ya = y0 < 0 ? (int)y0 - 1 : (int)y0, xa = x0 < 0 ? (int)x0 - 1 : (int)x0;
  for (int y = ya; y < y1; y++) for (int x = xa; x < x1; x++) {
    float l = x > x0 ? x : x0, r = x + 1 < x1 ? x + 1 : x1, u = y > y0 ? y : y0, b = y + 1 < y1 ? y + 1 : y1, k = (r - l) * (b - u); if (r <= l || b <= u) continue;
    int cx = x < 0 ? 0 : x >= w ? w - 1 : x, cy = y < 0 ? 0 : y >= h ? h - 1 : y; const unsigned char *p = s + 4 * (cy * w + cx); float a = p[3] / 255.f * k;
    out[0] += p[0] * a; out[1] += p[1] * a; out[2] += p[2] * a; out[3] += a; t += k;
  }
  if (out[3] > 0) for (int i = 0; i < 3; i++) out[i] /= out[3];
  out[3] = t > 0 ? out[3] / t : 0;
}
static void put(unsigned char *d, int dw, int dh, int x, int y, int w, int h, const unsigned char *s, int sw, int sh, float sx, float sy, float k, int dim) {
  for (int j = 0; j < h; j++) for (int i = 0; i < w; i++) {
    int X = x + i, Y = y + j; if (X < 0 || Y < 0 || X >= dw || Y >= dh) continue;
    float c[4]; sample(s, sw, sh, sx + i * k, sy + j * k, sx + (i + 1) * k, sy + (j + 1) * k, c); unsigned char *p = d + 4 * (Y * dw + X);
    for (int q = 0; q < 3; q++) { float v = c[q] * dim / 256.f * c[3] + p[q] * (1 - c[3]) + .5f; p[q] = v > 255 ? 255 : v; }
    p[3] = 255;
  }
}
void img_cover(unsigned char *d, int dw, int dh, const unsigned char *s, int sw, int sh, int dim) {
  float a = (float)sw / dw, b = (float)sh / dh, k = a < b ? a : b; put(d, dw, dh, 0, 0, dw, dh, s, sw, sh, (sw - dw * k) / 2, (sh - dh * k) / 2, k, dim);
}
void img_fit(unsigned char *d, int dw, int dh, int x, int y, int w, int h, const unsigned char *s, int sw, int sh) {
  float a = (float)sw / w, b = (float)sh / h, k = a > b ? a : b; int rw = sw / k + .5f, rh = sh / k + .5f; put(d, dw, dh, x + (w - rw) / 2, y + (h - rh) / 2, rw, rh, s, sw, sh, 0, 0, k, 256);
}

typedef struct { int from, to; } Cut;
static uint32_t *hist; static uint16_t *keys;
static int axis; static int by_axis(const void *a, const void *b) { return ((*(const uint16_t *)a >> axis) & 31) - ((*(const uint16_t *)b >> axis) & 31); }
static int widest(const Cut *c, int *ax) {
  int best = -1; for (int s = 0; s <= 10; s += 5) { int lo = 31, hi = 0; for (int i = c->from; i < c->to; i++) { int v = keys[i] >> s & 31; if (v < lo) lo = v; if (v > hi) hi = v; } if (hi - lo > best) { best = hi - lo; *ax = s; } }
  return best;
}
static void be32(unsigned char *p, uint32_t v) { p[0] = v >> 24; p[1] = v >> 16; p[2] = v >> 8; p[3] = v; }
static unsigned char *chunk(unsigned char *o, const char *name, const void *d, int n) {
  be32(o, n); memcpy(o + 4, name, 4); if (n) memcpy(o + 8, d, n); uint32_t c = ~0u;
  for (int i = 4; i < n + 8; i++) { c ^= o[i]; for (int k = 0; k < 8; k++) c = c >> 1 ^ (c & 1 ? 0xEDB88320u : 0); }
  be32(o + 8 + n, ~c); return o + 12 + n;
}
unsigned char *img_png8(const unsigned char *px, int w, int h, int *len) {
  int n = w * h, nk = 0, nc = 1, z = 0; Cut c[256]; unsigned char pal[768] = {0}, *raw = malloc((w + 1) * h), *zip = 0, *out = 0; int64_t *sum = calloc(256 * 4, 8); unsigned char *of = malloc(32768);
  hist = calloc(32768, 4); keys = malloc(65536);
  if (!raw || !sum || !of || !hist || !keys) goto end;
#define KEY(p) ((p)[0] >> 3 | (p)[1] >> 3 << 5 | (p)[2] >> 3 << 10)
  for (int i = 0; i < n; i++) hist[KEY(px + 4 * i)]++;
  for (int i = 0; i < 32768; i++) if (hist[i]) keys[nk++] = i;
  c[0].from = 0; c[0].to = nk;
  while (nc < 256) { /* median cut: the box with the most pixels times its width */
    int64_t top = 0; int who = -1, ax = 0;
    for (int i = 0; i < nc; i++) { int a, r = widest(&c[i], &a); int64_t t = 0; if (r < 1) continue; for (int k = c[i].from; k < c[i].to; k++) t += hist[keys[k]]; t *= r; if (t > top) { top = t; who = i; ax = a; } }
    if (who < 0) break;
    Cut *b = &c[who]; axis = ax; qsort(keys + b->from, b->to - b->from, 2, by_axis);
    int64_t all = 0, half = 0; int k; for (k = b->from; k < b->to; k++) all += hist[keys[k]];
    for (k = b->from; k < b->to - 1; k++) { half += hist[keys[k]]; if (half * 2 >= all) { k++; break; } }
    if (k >= b->to) k = b->to - 1;
    c[nc].from = k; c[nc].to = b->to; b->to = k; nc++;
  }
  for (int i = 0; i < nc; i++) for (int k = c[i].from; k < c[i].to; k++) of[keys[k]] = i;
  for (int i = 0; i < n; i++) { const unsigned char *p = px + 4 * i; int64_t *s = sum + 4 * of[KEY(p)]; s[0] += p[0]; s[1] += p[1]; s[2] += p[2]; s[3]++; }
  for (int i = 0; i < nc; i++) for (int q = 0; q < 3; q++) if (sum[4 * i + 3]) pal[3 * i + q] = sum[4 * i + q] / sum[4 * i + 3];
  for (int y = 0; y < h; y++) { raw[y * (w + 1)] = 0; for (int x = 0; x < w; x++) raw[y * (w + 1) + 1 + x] = of[KEY(px + 4 * (y * w + x))]; }
  if (!(zip = stbi_zlib_compress(raw, (w + 1) * h, &z, 8)) || !(out = malloc(z + 1024))) goto end;
  unsigned char hd[13], *o = out; be32(hd, w); be32(hd + 4, h); hd[8] = 8; hd[9] = 3; hd[10] = hd[11] = hd[12] = 0;
  memcpy(o, "\x89PNG\r\n\x1a\n", 8); o = chunk(o + 8, "IHDR", hd, 13); o = chunk(o, "PLTE", pal, 768); o = chunk(o, "IDAT", zip, z); o = chunk(o, "IEND", 0, 0); *len = o - out;
end: free(raw); free(sum); free(of); free(hist); free(keys); free(zip); return out;
}
