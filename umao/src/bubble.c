/* UMAO! - bubbles. Everything is prepared in a folder of ours on ux0 and then given to the system,
 * the way VitaShell does. Nothing that is already there is written over. GPL-3.0 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "bubble.h"
#include "headbin.h"
#include "img.h"
#include "plat.h"
int last_code, bubble_notes;
#define WORK DATA "/work"

int64_t tree_size(const char *path) {
  int64_t t = 0; int k = io_stat(path, &t); if (k != 2) return k ? t : 0;
  Ent e; char p[600]; int h = io_opendir(path); if (h < 0) return 0;
  for (t = 0; io_readdir(h, &e);) { if (snprintf(p, sizeof p, "%s/%s", path, e.name) >= (int)sizeof p) continue; t += e.dir ? tree_size(p) : e.size; }
  io_closedir(h); return t;
}

static int64_t did, total; static Progress tell; static unsigned char *block;
#define BLOCK (256 << 10)
static int empty_licence(const char *p) { /* as VPKs have: the system must not find it */
  int n; if (!strstr(p, "/package/work.bin")) return 0;
  char *w = io_load(p, 512, &n); int y = w != 0; for (int i = 0; w && i < n; i++) if (w[i]) y = 0;
  free(w); return y;
}
static int copy_file(const char *from, const char *to) {
  int64_t size, got, at = 0; int a, b, r, bad = OK; if (io_stat(from, &size) != 1) return E_READ;
  if ((a = io_open(from, IO_READ)) < 0) return E_READ;
  if ((b = io_open(to, IO_NEW)) < 0) { io_close(a); return E_WRITE; }
  while (at < size) {
    if (tell && tell(strrchr(from, '/') + 1, did, total)) { bad = E_STOP; break; }
    if ((r = io_read(a, block, BLOCK)) <= 0) { bad = E_READ; break; }
    if (io_write(b, block, r) != r) { bad = E_WRITE; break; }
    at += r; did += r;
  }
  io_close(a); io_close(b);
  if (!bad && (io_stat(to, &got) != 1 || got != size)) bad = E_WRITE;
  return bad;
}
static int copy_tree(const char *from, const char *to) {
  if (io_stat(from, 0) == 1) return empty_licence(from) ? OK : copy_file(from, to);
  Ent e; char a[600], b[600]; int h, r = OK; if (io_mkdirs(to)) return E_WRITE; if ((h = io_opendir(from)) < 0) return E_READ;
  while (!r && io_readdir(h, &e)) {
    if (snprintf(a, sizeof a, "%s/%s", from, e.name) >= (int)sizeof a || snprintf(b, sizeof b, "%s/%s", to, e.name) >= (int)sizeof b) r = E_READ;
    else r = copy_tree(a, b);
  }
  io_closedir(h); return r;
}

/* ---- the package header, for folders that have none */
static void sha1(const unsigned char *d, int n, unsigned char out[20]) {
  uint32_t h[5] = {0x67452301, 0xEFCDAB89, 0x98BADCFE, 0x10325476, 0xC3D2E1F0}, w[80]; int all = (n + 8) / 64 * 64 + 64;
  for (int o = 0; o < all; o += 64) {
    for (int i = 0; i < 16; i++) { w[i] = 0; for (int k = 0; k < 4; k++) { int q = o + 4 * i + k; unsigned v = q < n ? d[q] : q == n ? 0x80 : q >= all - 4 ? ((uint32_t)n * 8 >> (8 * (all - 1 - q))) & 255 : 0; w[i] = w[i] << 8 | v; } }
#define R(x, k) ((x) << (k) | (x) >> (32 - (k)))
    for (int i = 16; i < 80; i++) { uint32_t x = w[i - 3] ^ w[i - 8] ^ w[i - 14] ^ w[i - 16]; w[i] = R(x, 1); }
    uint32_t a = h[0], b = h[1], c = h[2], e = h[3], f = h[4];
    for (int i = 0; i < 80; i++) { uint32_t g = i < 20 ? ((b & c) | (~b & e)) + 0x5A827999 : i < 40 ? (b ^ c ^ e) + 0x6ED9EBA1 : i < 60 ? ((b & c) | (b & e) | (c & e)) + 0x8F1BBCDC : (b ^ c ^ e) + 0xCA62C1D6; g += R(a, 5) + f + w[i]; f = e; e = c; c = R(b, 30); b = a; a = g; }
    h[0] += a; h[1] += b; h[2] += c; h[3] += e; h[4] += f;
  }
  for (int i = 0; i < 20; i++) out[i] = h[i / 4] >> (24 - 8 * (i % 4));
}
static void seal(const unsigned char *d, int n, unsigned char *to) {
  unsigned char s[20], b[64] = {0}; sha1(d, n, s);
  memcpy(b, s + 4, 8); memcpy(b + 8, s + 4, 8); memcpy(b + 16, s + 12, 4); b[20] = s[16]; b[21] = s[1]; b[22] = s[2]; b[23] = s[3]; memcpy(b + 24, b + 16, 8);
  sha1(b, 64, s); memcpy(to, s, 16);
}
static uint32_t be(const unsigned char *p) { return (uint32_t)p[0] << 24 | p[1] << 16 | p[2] << 8 | p[3]; }
static int head_bin(const char *dir) {
  char p[400], id[12], content[49]; int n; snprintf(p, sizeof p, "%s/sce_sys/package/head.bin", dir); if (io_stat(p, 0) == 1) return OK;
  snprintf(p, sizeof p, "%s/sce_pfs", dir); if (io_stat(p, 0) == 2) return OK; /* an encrypted game: a header made here is one it does not have. VitaShell makes none either when it refreshes the LiveArea */
  snprintf(p, sizeof p, "%s/sce_sys/param.sfo", dir); unsigned char *s = io_load(p, 1 << 20, &n); if (!s) return E_READ;
  sfo_str(s, n, "TITLE_ID", id, sizeof id); if (!sfo_str(s, n, "CONTENT_ID", content, sizeof content)) snprintf(content, sizeof content, "EP9000-%.9s_00-0000000000000000", id);
  free(s);
  unsigned char *h = malloc(sizeof head_template); if (!h) return E_WRITE; memcpy(h, head_template, sizeof head_template); memset(h + 0x30, 0, 48); memcpy(h + 0x30, content, strlen(content));
  uint32_t l = be(h + 0xD0); seal(h, l, h + l); uint32_t o = be(h + 8), m = be(h + 0x10), t = be(h + 0xD4); seal(h + o, m - 64, h + t); l = be(h + 0xE8); seal(h, l, h + l);
  snprintf(p, sizeof p, "%s/sce_sys/package", dir); io_mkdirs(p); strcat(p, "/head.bin"); int r = io_save(p, h, sizeof head_template); free(h); return r ? E_WRITE : OK;
}

/* a folder of ours that nobody has used: what an attempt that failed left behind stays where it is */
static int work_dir(char *out, int size, const char *id) {
  for (int i = 1; i < 1000; i++) { snprintf(out, size, WORK "/%s-%d", id, i); if (!io_stat(out, 0)) return io_mkdirs(out) ? E_WRITE : OK; }
  return E_WRITE;
}

static const char *const parts[] = {"sce_sys", "sce_pfs", "eboot.bin"};
static int64_t part_size(const char *dir) { int64_t t = 0; char p[400]; for (int i = 0; i < 3; i++) { snprintf(p, sizeof p, "%s/%s", dir, parts[i]); t += tree_size(p); } return t; }
static const char *const extra[] = {"addcont/%s", "license/addcont/%s", "license/app/%s", "user/00/savedata/%s"};
static int wanted(int i, const char *id, char *from, char *to) { /* only what ux0 does not have */
  char r[64]; snprintf(r, sizeof r, extra[i], id); snprintf(from, 80, "uma0:%s", r); snprintf(to, 80, "ux0:%s", r); return io_stat(from, 0) == 2 && !io_stat(to, 0);
}
static int has_patch(const char *id, char *from, char *to) {
  char p[100]; snprintf(from, 80, "uma0:patch/%s", id); snprintf(to, 80, "ux0:patch/%s", id); snprintf(p, sizeof p, "%s/sce_sys/param.sfo", from); return io_stat(p, 0) == 1 && !io_stat(to, 0);
}
int vita_stub_size(const Item *it, int full, int64_t *size) {
  char a[80], b[80]; *size = full ? tree_size(it->path) : part_size(it->path);
  if (has_patch(it->id, a, b)) *size += full ? tree_size(a) : part_size(a);
  for (int i = 0; i < 4; i++) if (wanted(i, it->id, a, b)) *size += tree_size(a);
  return OK;
}
static int prepare(const char *from, const char *to, int full) {
  char a[400], b[400]; int r = OK;
  if (full) r = copy_tree(from, to);
  else for (int i = 0; i < 3 && !r; i++) { int na = snprintf(a, sizeof a, "%s/%s", from, parts[i]), nb = snprintf(b, sizeof b, "%s/%s", to, parts[i]); if (na < 0 || (size_t)na >= sizeof a || nb < 0 || (size_t)nb >= sizeof b) { r = E_WRITE; break; } if (io_stat(a, 0)) r = copy_tree(a, b); }
  if (!r) r = head_bin(to);
  return r;
}
/* an encrypted game without work.bin: the licence that is in its place on the card is the same file */
static int own_licence(const char *dir, const char *id) {
  char p[512], d[80], from[400]; int64_t z; Ent e; int n = snprintf(p, sizeof p, "%s/sce_pfs", dir); if (n < 0 || (size_t)n >= sizeof p) return E_WRITE; if (io_stat(p, 0) != 2) return OK;
  n = snprintf(p, sizeof p, "%s/sce_sys/package/work.bin", dir); if (n < 0 || (size_t)n >= sizeof p) return E_WRITE; if (io_stat(p, 0)) return OK;
  for (int i = 0; i < 2; i++) {
    n = snprintf(d, sizeof d, "%s:license/app/%s", i ? "ux0" : "uma0", id); if (n < 0 || (size_t)n >= sizeof d) continue; int h = io_opendir(d), found = 0; if (h < 0) continue;
    while (!found && io_readdir(h, &e)) if (!e.dir && strlen(e.name) > 4 && !strcmp(e.name + strlen(e.name) - 4, ".rif")) { n = snprintf(from, sizeof from, "%s/%s", d, e.name); if (n < 0 || (size_t)n >= sizeof from) continue; found = io_stat(from, &z) == 1 && z == 512; }
    io_closedir(h);
    if (found) { char up[512]; n = snprintf(up, sizeof up, "%s/sce_sys/package", dir); if (n < 0 || (size_t)n >= sizeof up) return E_WRITE; return io_mkdirs(up) ? E_WRITE : copy_file(from, p); }
  }
  return OK;
}
/* The system takes games, updates and the rest only from folders with these names: from another one it answers 80AF5500.
 * Whatever was in there is moved aside, not deleted. If it refuses, the folder comes back to where it was prepared */
static int promote(const char *dir, const char *slot) {
  char old[64], to[80]; if (io_mkdirs("ux0:temp")) return -1;
  if (io_stat(slot, 0)) { if (work_dir(old, sizeof old, "temp")) return -1; snprintf(to, sizeof to, "%s/%s", old, strrchr(slot, '/') + 1); if (io_move(slot, to)) return -1; }
  if (io_move(dir, slot)) return -1;
  int r = plat_promote(slot); if (io_stat(slot, 0)) io_move(slot, dir);
  return r;
}
static int mark(const char *dir) { char p[128]; static const char t[] = "UMAO!: this folder is only the bubble, the game is on uma0\n"; snprintf(p, sizeof p, "%s/" MARKER, dir); return io_save(p, t, sizeof t - 1); }
static void register_save_id(const char *id) {
  char p[128]; int n;
  if (io_mkdirs("ux0:data/AUTOPLUGRT/umao-saves")) return;
  n = snprintf(p, sizeof p, "ux0:data/AUTOPLUGRT/umao-saves/%s.txt", id);
  if (n > 0 && (size_t)n < sizeof p) io_save(p, id, strlen(id));
}
static void register_emulated_save_id(const char *kind, const char *id) {
  char dir[128], p[160]; int n;
  if (!kind || !id || !id[0] || (strcmp(kind, "psp") && strcmp(kind, "ps1"))) return;
  for (const char *s = id; *s; s++)
    if (!((*s >= 'A' && *s <= 'Z') || (*s >= 'a' && *s <= 'z') || (*s >= '0' && *s <= '9') || *s == '_' || *s == '-')) return;
  if (io_mkdirs("ux0:data/AUTOPLUGRT/umao-saves")) return;
  n = snprintf(dir, sizeof dir, "ux0:data/AUTOPLUGRT/umao-saves/%s", kind);
  if (n <= 0 || (size_t)n >= sizeof dir || io_mkdirs(dir)) return;
  n = snprintf(p, sizeof p, "%s/%s.txt", dir, id);
  if (n > 0 && (size_t)n < sizeof p && io_stat(p, 0) != 1) io_save(p, id, strlen(id));
}
void bubble_register_emulated_save_id(const char *kind, const char *id) {
  register_emulated_save_id(kind, id);
}

int bubble_unmarked(const Item *it) { /* on ux0 there is a folder without our mark, and a part of the game is missing in it */
  Ent e; char p[600]; int h = io_opendir(it->path), miss = 0; if (h < 0) return 0;
  while (!miss && io_readdir(h, &e)) { if (e.name[0] == '.' || !strcmp(e.name, MARKER)) continue; snprintf(p, sizeof p, "ux0:app/%s/%s", it->id, e.name); miss = !io_stat(p, 0); }
  io_closedir(h); return miss;
}
int bubble_mark(Item *it) { char p[64]; snprintf(p, sizeof p, "ux0:app/%s", it->id); int r = mark(p); if (!r) register_save_id(it->id); item_refresh(it); return r; }

int vita_bubble(Item *it, int full, Progress f) {
  char home[64], a[400], from[80], to[80], more[4][64] = {{0}}; int r; bubble_notes = last_code = 0;
  snprintf(home, sizeof home, "ux0:app/%s", it->id); if (io_stat(home, 0)) return E_EXISTS;
  snprintf(a, sizeof a, "%s/eboot.bin", it->path); if (io_stat(a, 0) != 1) return E_GAME;
  vita_stub_size(it, full, &total); if (io_free("ux0:") < total + (32 << 20)) return E_SPACE;
  if (!(block = malloc(BLOCK))) return E_WRITE;
  tell = f; did = 0; plat_busy(1);
  if ((r = work_dir(a, 200, it->id))) goto end;
  if ((r = prepare(it->path, a, full)) || (r = own_licence(a, it->id))) goto end;
  /* saves, add-ons and licences first: if one of them fails the bubble is not made */
  for (int i = 0; i < 4 && !r; i++) if (wanted(i, it->id, from, to)) { char n[24]; snprintf(n, sizeof n, "%s-extra", it->id); if (!(r = work_dir(more[i], sizeof more[i], n))) r = copy_tree(from, more[i]); }
  if (r) goto end;
  for (int i = 0; i < 4 && !r; i++) if (more[i][0] && wanted(i, it->id, from, to)) { /* whole or not at all: half a save would be worse than none */
    char up[80]; strcpy(up, to); *strrchr(up, '/') = 0; if (io_mkdirs(up) || io_move(more[i], to)) r = E_WRITE;
  }
  if (r) goto end;
  if (tell) tell("LiveArea", total, total);
  if ((last_code = promote(a, "ux0:temp/app")) < 0) { r = E_SYSTEM; goto end; }
  if (io_stat(home, 0) != 2) { r = E_SYSTEM; goto end; }
  if (!full && mark(home)) { r = E_WRITE; goto end; } /* only now: while the system works on it, it must be a folder like any other */
  register_save_id(it->id); /* full copies and link bubbles both own saves under the same title ID */
  if (has_patch(it->id, from, to)) {
    char id[24]; snprintf(id, sizeof id, "patch-%s", it->id); bubble_notes = 1;
    if (!work_dir(a, 200, id) && !prepare(from, a, full) && promote(a, "ux0:temp/patch") >= 0 && io_stat(to, 0) == 2 && (full || !mark(to))) bubble_notes = 0;
  }
end:
  free(block); block = 0; plat_busy(0); item_refresh(it); return r;
}

/* ---- is the game sound? */
#define SCE_HEAD 0x00454353
static int first4(const char *p) { int v = 0, h = io_open(p, IO_READ); if (h < 0) return -1; if (io_read(h, &v, 4) != 4) v = -1; io_close(h); return v; }
static int alike_quick; /* only the size, the beginning and the end: for the card */
static int alike(const char *a, const char *b) {
  int64_t x, y; int f = -1, g = -1, n, r = 0; if (io_stat(a, &x) != 1 || io_stat(b, &y) != 1) return -1; if (x != y) return 0;
  char *p = malloc(2 * BLOCK); if (!p) return -1;
  if ((f = io_open(a, IO_READ)) >= 0 && (g = io_open(b, IO_READ)) >= 0) { r = 1; if (alike_quick && x > 4 * 65536) { for (int i = 0; i < 2 && r; i++) { int64_t at = i ? x - 65536 : 0; io_seek(f, at); io_seek(g, at); r = io_read(f, p, 65536) == 65536 && io_read(g, p + BLOCK, 65536) == 65536 && !memcmp(p, p + BLOCK, 65536); } } else while (r && (n = io_read(f, p, BLOCK)) > 0) r = io_read(g, p + BLOCK, n) == n && !memcmp(p, p + BLOCK, n); }
  if (f >= 0) io_close(f);
  if (g >= 0) io_close(g);
  free(p); return r;
}
static int rif_of(const char *dev, const char *id, char *out, int size) {
  char d[80]; Ent e; int64_t z; int h, got = 0; snprintf(d, sizeof d, "%s:license/app/%s", dev, id); if ((h = io_opendir(d)) < 0) return 0;
  while (!got && io_readdir(h, &e)) if (!e.dir && strlen(e.name) > 4 && !strcmp(e.name + strlen(e.name) - 4, ".rif")) { snprintf(out, size, "%s/%s", d, e.name); got = io_stat(out, &z) == 1 && z == 512; }
  io_closedir(h); return got;
}
int game_look(const Item *it, Check *c) { alike_quick = 1; int r = game_check(it, c); alike_quick = 0; return r; }
int game_check(const Item *it, Check *c) {
  char a[420], b[420], mp[32]; int64_t z = 0; memset(c, 0, sizeof *c);
  snprintf(a, sizeof a, "%s/eboot.bin", it->path); c->raw = first4(a); snprintf(b, sizeof b, "ux0:app/%s/eboot.bin", it->id); c->same_eboot = alike(a, b);
  snprintf(a, sizeof a, "%s/sce_sys/param.sfo", it->path); snprintf(b, sizeof b, "ux0:app/%s/sce_sys/param.sfo", it->id); c->same_sfo = alike(a, b);
  static const char *const db[] = {"files.db", "unicv.db", "icv.db"}; c->same_pfs = -1;
  for (int i = 0; i < 3; i++) { snprintf(a, sizeof a, "%s/sce_pfs/%s", it->path, db[i]); snprintf(b, sizeof b, "ux0:app/%s/sce_pfs/%s", it->id, db[i]); if (io_stat(a, 0) == 1) { int r = alike(a, b); if (c->same_pfs) c->same_pfs = r == 1; } }
  snprintf(a, sizeof a, "%s/sce_pfs", it->path); c->pfs = io_stat(a, 0) == 2;
  snprintf(a, sizeof a, "%s/sce_sys/package/work.bin", it->path); c->work = io_stat(a, &z) == 1 && z == 512; c->licence = rif_of("ux0", it->id, b, sizeof b); c->same_licence = c->work && c->licence ? alike(a, b) : -1;
  c->head = -1; int m = plat_mount(it->path, mp); c->mount = plat_mount_code; if (!m) { snprintf(a, sizeof a, "%s/eboot.bin", mp); c->head = first4(a); plat_umount(mp); }
  for (int i = 0; i < 2; i++) { snprintf(a, sizeof a, "%s:patch/%s", i ? "uma0" : "ux0", it->id); if (io_stat(a, 0) == 2) c->patch |= 1 << i; snprintf(a, sizeof a, "%s:rePatch/%s", i ? "uma0" : "ux0", it->id); if (io_stat(a, 0) == 2) c->repatch |= 1 << i; }
  if (c->pfs ? c->head != SCE_HEAD : c->raw != SCE_HEAD) return c->pfs && c->head == -1 && c->mount == (int)0x80010016 && c->raw != SCE_HEAD ? V_REFUSED : c->pfs && c->raw == SCE_HEAD ? V_GAME /* already open, but sce_pfs says that it is not */ : c->pfs && c->head == -1 ? V_UNKNOWN : V_GAME;
  if (c->same_eboot == 0 || c->same_pfs == 0) return V_BUBBLE;
  return c->pfs && !c->licence ? V_LICENCE : V_GOOD;
}
int bubble_again(Item *it, Progress f) {
  char a[420], b[420]; int r = OK; item_refresh(it); if (it->kind != K_DIR || it->bubble != B_LINK) return E_EXISTS;
  if (!(block = malloc(BLOCK))) return E_WRITE;
  tell = f; did = 0; total = part_size(it->path); plat_busy(1);
  for (int i = 0; i < 3 && !r; i++) { snprintf(a, sizeof a, "%s/%s", it->path, parts[i]); snprintf(b, sizeof b, "ux0:app/%s/%s", it->id, parts[i]); if (io_stat(a, 0)) r = copy_tree(a, b); }
  free(block); block = 0; plat_busy(0); item_refresh(it); return r;
}

/* ---- PSP and PS1: Adrenaline starts the game that boot.bin names */
const char *psp_launcher(void) {
  static const char *const id[] = {"RETROLNCR", "ADRLANCHR"}; char p[64];
  for (int i = 0; i < 2; i++) { snprintf(p, sizeof p, "ux0:app/%s/eboot.bin", id[i]); if (io_stat(p, 0) == 1) return id[i]; }
  return 0;
}
int psp_ready(void) { return !psp_launcher() ? E_LAUNCHER : io_stat("ux0:app/PSPEMUCFW/sce_module/adrbubblebooter.suprx", 0) != 1 ? E_MODULE : OK; }
static int boot_bin(const char *dir, const Item *it) {
  unsigned char b[320] = {'A', 'B', 'B'}; char p[200]; if (strlen(it->path) > 250) return E_GAME;
  b[12] = 1; memcpy(b + 0x2C, "BBD1", 4); strcpy((char *)b + 0x40, it->path);
  snprintf(p, sizeof p, "%s/data", dir); io_mkdirs(p); strcat(p, "/boot.bin"); return io_save(p, b, sizeof b) ? E_WRITE : OK;
}
int psp_launch(const Item *it) {
  int r = psp_ready(); if (r) return r;
  char d[32]; snprintf(d, sizeof d, "ux0:app/%s", psp_launcher()); if ((r = boot_bin(d, it))) return r;
  last_code = plat_launch(psp_launcher()); return last_code < 0 ? E_SYSTEM : OK;
}
static int save_png(const char *dir, const char *name, unsigned char *px, int w, int h) {
  char p[300]; int n; unsigned char *o = img_png8(px, w, h, &n); if (!o) return E_WRITE;
  snprintf(p, sizeof p, "%s/sce_sys/%s", dir, name); int r = io_save(p, o, n) ? E_WRITE : OK; free(o); return r;
}
static void fill(unsigned char *p, int w, int h, int type) { /* dark, with the colour of the console at the bottom */
  for (int y = 0; y < h; y++) for (int x = 0; x < w; x++, p += 4) { int k = 60 * y / h; p[0] = 10 + (type == T_PS1 ? k : k / 5); p[1] = 14 + (type == T_PS1 ? k / 6 : k / 2); p[2] = 26 + k; p[3] = 255; }
}
static int art(const char *dir, const Item *it) {
  int n, iw = 0, ih = 0, bw = 0, bh = 0, r = OK; unsigned char *f, *icon = 0, *back = 0, *px = malloc(840 * 500 * 4); char p[300]; if (!px) return E_WRITE;
  if ((f = item_picture(it, 'i', &n))) { icon = img_load(f, n, &iw, &ih); free(f); }
  if ((f = item_picture(it, 'b', &n))) { back = img_load(f, n, &bw, &bh); free(f); }
  snprintf(p, sizeof p, "%s/sce_sys/livearea/contents", dir); if (io_mkdirs(p)) r = E_WRITE;
  fill(px, 128, 128, it->type); if (icon) { img_cover(px, 128, 128, icon, iw, ih, 90); img_fit(px, 128, 128, 0, 0, 128, 128, icon, iw, ih); } if (!r) r = save_png(dir, "icon0.png", px, 128, 128);
  fill(px, 840, 500, it->type); if (back) img_cover(px, 840, 500, back, bw, bh, 256); if (!r) r = save_png(dir, "livearea/contents/bg0.png", px, 840, 500);
  fill(px, 280, 158, it->type); if (back) img_cover(px, 280, 158, back, bw, bh, 120); if (icon) img_fit(px, 280, 158, 20, 14, 240, 130, icon, iw, ih); if (!r) r = save_png(dir, "livearea/contents/startup.png", px, 280, 158);
  static const char x[] = "<?xml version=\"1.0\" encoding=\"utf-8\"?>\n<livearea style=\"a1\" format-ver=\"01.00\" content-rev=\"1\">\n  <livearea-background>\n    <image>bg0.png</image>\n  </livearea-background>\n  <gate>\n    <startup-image>startup.png</startup-image>\n  </gate>\n</livearea>\n";
  strcat(p, "/template.xml"); if (!r && io_save(p, x, sizeof x - 1)) r = E_WRITE;
  free(px); free(icon); free(back); return r;
}
int psp_bubble(Item *it) {
  char id[12], a[200], p[300], q[300], src[32]; int r = psp_ready(), n, i; last_code = 0; if (r) return r;
  item_refresh(it); if (it->bubble) return E_EXISTS;
  if (io_free("ux0:") < 8 << 20) return E_SPACE;
  for (i = 1; i < 1000; i++) { snprintf(id, sizeof id, "PSPEMU%03d", i); snprintf(p, sizeof p, "ux0:app/%s", id); snprintf(q, sizeof q, "ur0:appmeta/%s", id); if (!io_stat(p, 0) && !io_stat(q, 0)) break; }
  if (i == 1000) return E_NOID;
  if (!(block = malloc(BLOCK))) return E_WRITE;
  tell = 0; plat_busy(1); snprintf(src, sizeof src, "ux0:app/%s", psp_launcher()); if ((r = work_dir(a, sizeof a, id))) goto end;
  snprintf(p, sizeof p, "%s/eboot.bin", src); snprintf(q, sizeof q, "%s/eboot.bin", a); if ((r = copy_file(p, q))) goto end;
  snprintf(p, sizeof p, "%s/menucolor.bin", src); snprintf(q, sizeof q, "%s/menucolor.bin", a); if (io_stat(p, 0) == 1 && (r = copy_file(p, q))) goto end;
  if ((r = boot_bin(a, it)) || (r = art(a, it))) goto end;
  snprintf(p, sizeof p, "%s/sce_sys/param.sfo", src); unsigned char *s = io_load(p, 1 << 20, &n); if (!s) { r = E_READ; goto end; }
  char content[49]; snprintf(content, sizeof content, "HB0001-%s_00-0000000000000000", id);
  int bad = sfo_set(s, n, "TITLE_ID", id) | sfo_set(s, n, "TITLE", it->title) | sfo_set(s, n, "STITLE", it->title); sfo_set(s, n, "CONTENT_ID", content);
  snprintf(q, sizeof q, "%s/sce_sys/param.sfo", a); if (bad || io_save(q, s, n)) r = E_WRITE;
  free(s); if (r || (r = head_bin(a))) goto end;
  if ((last_code = promote(a, "ux0:temp/app")) < 0) r = E_SYSTEM;
  else {
    snprintf(p, sizeof p, "ux0:app/%s", id);
    if (io_stat(p, 0) != 2) r = E_SYSTEM;
    else register_emulated_save_id(it->type == T_PS1 ? "ps1" : "psp", it->id);
  }
end:
  free(block); block = 0; plat_busy(0); item_refresh(it); return r;
}
