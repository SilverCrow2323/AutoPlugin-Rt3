/* UMAO! - the screens. GPL-3.0 */
#include <ctype.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "bubble.h"
#include "core.h"
#include "img.h"
#include "plat.h"
#include "setup.h"

#define RGBA(r, g, b, a) ((unsigned)(a) << 24 | (b) << 16 | (g) << 8 | (r))
#define BG RGBA(7, 10, 20, 255)
#define PANEL RGBA(8, 14, 30, 200)
#define EDGE RGBA(0, 255, 204, 70)
#define ACCENT RGBA(255, 122, 61, 255)
#define LIT RGBA(0, 255, 204, 48)
#define AMBER RGBA(255, 178, 60, 255)
#define WHITE RGBA(240, 246, 255, 255)
#define SOFT RGBA(158, 174, 204, 255)
#define GREEN RGBA(60, 226, 140, 255)
#define RED RGBA(255, 92, 92, 255)
#define CYAN RGBA(0, 255, 204, 255)
#define MAGENTA RGBA(255, 60, 200, 255)
#define VIOLET RGBA(140, 123, 255, 255)
static unsigned glass(unsigned c, float a) { a = a < 0 ? 0 : a > 1 ? 1 : a; return (c & 0xFFFFFF) | (unsigned)(a * 255) << 24; }
static int ita; /* English, until Italian is chosen in the menu */
#define L(i, e) (ita ? (i) : (e))
static const unsigned TYPE_COLOR[] = {CYAN, GREEN, VIOLET, MAGENTA};
static const char *type_name(int t) { static const char *n[] = {"PS Vita", "Homebrew", "PSP", "PS1"}; return n[t]; }

static int tab, sel, top, sort, list_view; static char find[64];
static int *view, nview;

static int wrap_most; /* lines that wrap may write, 0: all */
/* ---- text. The sizes in this file are for 100; the person chooses how much bigger */
static const int SIZES[] = {90, 100, 115, 130}; static int size_now = 2, font_now = 1;
static const char *const FONTS[] = {0, "app0:/fonts/Rubik.ttf", "app0:/fonts/Exo2.ttf", "app0:/fonts/JetBrainsMono.ttf"}, *const FONT_NAMES[] = {"PS Vita", "Rubik", "Exo 2", "JetBrains Mono"};
static int Z(int n) { return (n * SIZES[size_now] + 50) / 100; }
static int tw(int size, const char *s) { return gfx_text_w(Z(size), s); }
static void text(float x, float y, int size, unsigned c, const char *s) { gfx_text(x, y, Z(size), c, s); }
static void text_fit(float x, float y, int size, unsigned c, const char *s, int w) {
  char b[400]; snprintf(b, sizeof b, "%s", s); if (tw(size, b) <= w) { text(x, y, size, c, b); return; }
  int n = strlen(b), dots = tw(size, "..."); while (n && (b[n] = 0, tw(size, b) + dots > w)) do n--; while (n && ((unsigned char)b[n] & 0xC0) == 0x80);
  strcpy(b + n, "..."); text(x, y, size, c, b);
}
static int wrap(float x, float y, int size, unsigned c, const char *s, int w, int draw) { /* gives the height */
  char line[512]; int n = 0, h = Z(size) + 7, y0 = y, rows = 0; const char *p = s;
  while (*p) {
    if (wrap_most && ++rows > wrap_most) break;
    while (*p == ' ') p++;
    n = 0; line[0] = 0; const char *last = p; int cut = 0;
    while (*p && *p != '\n' && n < 500) { line[n++] = *p++; line[n] = 0; if (*p == ' ' || !*p || *p == '\n') { if (tw(size, line) > w && last != p && cut) { p = last; n = cut; break; } last = p; cut = n; } }
    line[n] = 0; if (draw) text_fit(x, y + Z(size), size, c, line, w + 2);
    y += h; if (*p == '\n') p++;
  }
  return y - y0;
}
static void outline(float x, float y, float w, float h, unsigned c) { gfx_rect(x, y, w, 1, c); gfx_rect(x, y + h - 1, w, 1, c); gfx_rect(x, y + 1, 1, h - 2, c); gfx_rect(x + w - 1, y + 1, 1, h - 2, c); }
static void frame(float x, float y, float w, float h, unsigned fill, unsigned edge) { gfx_rect(x, y, w, h, fill); outline(x, y, w, h, edge); gfx_rect(x, y, 4, h, CYAN); } /* a plate with a light on its edge */
static void chosen(float x, float y, float w, float h) { gfx_rect(x, y, w, h, LIT); gfx_rect(x, y, 4, h, CYAN); }
static void human(int64_t n, char *o, int size) { if (n < 0) snprintf(o, size, "-"); else if (n < 1 << 20) snprintf(o, size, "%d KB", (int)((n + 1023) >> 10)); else if (n < 1LL << 30) snprintf(o, size, "%.1f MB", n / 1048576.); else snprintf(o, size, "%.2f GB", n / 1073741824.); }

/* ---- pictures, one read at each frame */
#define SLOTS 48
static struct { char path[320]; Tex *t; int w, h, tried; unsigned used; } slot[SLOTS]; static unsigned tick; static int read_now;
static int picture(const Item *it) {
  int old = 0; for (int i = 0; i < SLOTS; i++) { if (slot[i].tried && !strcmp(slot[i].path, it->path)) { slot[i].used = tick; return i; } if (slot[i].used < slot[old].used) old = i; }
  if (read_now) return -1;
  read_now = 1; if (slot[old].t) gfx_tex_free(slot[old].t);
  int n, w = 0, h = 0; unsigned char *f = item_picture(it, 'i', &n), *px = f ? img_load(f, n, &w, &h) : 0; free(f);
  strcpy(slot[old].path, it->path); slot[old].tried = 1; slot[old].used = tick; slot[old].t = 0;
  if (px && w <= 1024 && h <= 1024) { slot[old].t = gfx_tex(px, w, h); slot[old].w = w; slot[old].h = h; }
  free(px); return old;
}
static void icon(const Item *it, float x, float y, float s) {
  int i = picture(it); gfx_rect(x, y, s, s, RGBA(20, 28, 46, 255));
  if (i >= 0 && slot[i].t) { float k = slot[i].w > slot[i].h ? s / slot[i].w : s / slot[i].h, w = slot[i].w * k, h = slot[i].h * k; gfx_draw(slot[i].t, x + (s - w) / 2, y + (s - h) / 2, w, h, ~0u); return; }
  const char *t = type_name(it->type); int z = s / 6; text(x + (s - tw(z, t)) / 2, y + s / 2 + z / 3, z, TYPE_COLOR[it->type], t);
}

/* ---- the pictures of the program: the title and the horse */
enum { O_TITLE, O_HORSE, O_BACK, O_ICONS, O_PADS, OWN };
static struct { Tex *t; int w, h; } own[OWN];
enum { IC_START, IC_VITA, IC_OPTIONS, IC_MEMORY, IC_LANGUAGE, IC_NETWORK, IC_GAMES, IC_REFRESH, IC_SEARCH, IC_WARNING, IC_SIZE, IC_FONT, IC_MUSIC, IC_CHECK, IC_BOX, IC_USB, IC_IMAGE, IC_PLUS, IC_BLUETOOTH, IC_SORT, IC_EXIT, IC_LOG, IC_SYSTEM };
static void small(int i, float x, float y) { if (own[O_ICONS].t) gfx_part(own[O_ICONS].t, i * 28, 0, 28, 28, x, y, 28, 28, ~0u); }
enum { PAD_O, PAD_X, PAD_TRI, PAD_SQ, PAD_L = 6, PAD_R, PAD_SELECT, PAD_START };
static int pad(int i, float x, float y) { int big = i >= PAD_SELECT, sx = big ? 160 + (i - PAD_SELECT) * 35 : i * 20; if (own[O_PADS].t) gfx_part(own[O_PADS].t, sx, big ? 0 : 2, big ? 35 : 20, big ? 25 : 20, x, y + (big ? 0 : 3), big ? 35 : 20, big ? 25 : 20, ~0u); return big ? 35 : 20; }
static void own_load(int i, const char *path) { int n; unsigned char *f = io_load(path, 1 << 20, &n), *p = f ? img_load(f, n, &own[i].w, &own[i].h) : 0; free(f); if (p) own[i].t = gfx_tex(p, own[i].w, own[i].h); free(p); }
static void ground(void) { gfx_rect(0, 0, 960, 544, BG); if (own[O_BACK].t) gfx_draw(own[O_BACK].t, 0, 0, 960, 544, ~0u); }
/* the bar at the top, with the name of the page on a plate, and what is on its right. Where the plate ends */
static float head(int ic, const char *title) {
  gfx_rect(0, 0, 960, 44, PANEL); gfx_rect(0, 44, 960, 2, EDGE); int w = tw(23, title); frame(8, 5, w + 62, 34, LIT, EDGE); small(ic, 19, 8); text(54, 22 + Z(23) * .36f, 23, WHITE, title); return w + 84;
}
static void toggle(float right, float y, int on) { const char *t = on ? "ON" : "OFF"; int w = tw(16, t) + 34; gfx_rect(right - w, y, w, 24, on ? RGBA(16, 92, 48, 255) : RGBA(44, 50, 66, 255)); outline(right - w, y, w, 24, on ? GREEN : SOFT); gfx_rect(on ? right - 13 : right - w + 3, y + 3, 10, 18, on ? GREEN : SOFT); text(on ? right - w + 9 : right - w + 20, y + 12 + Z(16) * .36f, 16, WHITE, t); }
/* the bar at the bottom: buttons and what they do, the last ones on the right. Too long: smaller letters, then fewer */
typedef struct { int pad; const char *what; int right; } Key;
static void keys_bar(const Key *k, int n) {
  int keep = size_now, w; gfx_rect(0, 506, 960, 38, PANEL); gfx_rect(0, 506, 960, 2, EDGE);
  for (;; size_now--) { w = 24; for (int i = 0; i < n; i++) w += (k[i].pad >= PAD_SELECT ? 35 : 20) + 8 + tw(20, k[i].what) + 22; if (w <= 956 || !size_now) break; }
  float x = 14, e = 950, b = 526 + Z(20) * .36f;
  for (int i = 0; i < n; i++) if (!k[i].right) { x += pad(k[i].pad, x, 513) + 8; text(x, b, 20, WHITE, k[i].what); x += tw(20, k[i].what) + 22; }
  for (int i = n - 1; i >= 0; i--) if (k[i].right) { e -= k[i].pad >= PAD_SELECT ? 35 : 20; pad(k[i].pad, e, 513); e -= 8 + tw(20, k[i].what); text(e, b, 20, WHITE, k[i].what); e -= 20; }
  size_now = keep;
}
static void name(float x, float y, int z) { if (own[O_TITLE].t) { float k = z * 1.5f / own[O_TITLE].h; gfx_draw(own[O_TITLE].t, x, y - z * 1.15f, own[O_TITLE].w * k, own[O_TITLE].h * k, ~0u); return; } text(x, y, z, WHITE, "UMA"); text(x + tw(z, "UMA") + 1, y, z, ACCENT, "O!"); }

/* ---- what is remembered */
#define CONFIG DATA "/settings.txt"
static void remember(void) {
  int room = 4096 + nitems * 360, n; char *b = malloc(room); if (!b) return; n = snprintf(b, room, "sort %d\nlist %d\nlang %d\nsize %d\nfont %d\n", sort, list_view, ita, size_now, font_now);
  for (int i = 0; i < nitems; i++) if (items[i].fav || items[i].recent) n += snprintf(b + n, room - n, "item %d %u %s\n", items[i].fav, items[i].recent, items[i].path);
  io_mkdirs(DATA); io_save(CONFIG, b, n); free(b);
}
static void recall(int just_view) {
  int n; char *b = io_load(CONFIG, 1 << 20, &n), *p = b; if (!b) return;
  while (p && *p) {
    char *e = strchr(p, '\n'); if (e) *e++ = 0;
    int f, at; unsigned r;
    if (just_view) { sscanf(p, "sort %d", &sort); sscanf(p, "list %d", &list_view); sscanf(p, "lang %d", &ita); sscanf(p, "size %d", &size_now); sscanf(p, "font %d", &font_now); if (size_now < 0 || size_now > 3) size_now = 2; if (font_now < 0 || font_now > 3) font_now = 1; sort = sort < 0 || sort > 3 ? 0 : sort; }
    else if (sscanf(p, "item %d %u %n", &f, &r, &at) == 2) for (int i = 0; i < nitems; i++) if (!strcmp(items[i].path, p + at)) { items[i].fav = f; items[i].recent = r; }
    p = e;
  }
  free(b);
}

/* the places on the screen */
#define COLS 4
#define ROWS 2
#define CELL 134
#define CROW 204
#define GX 14
#define GY 96
#define LROWS 7
#define LROW 58
#define CX 566
#define CW 386
enum { TAB_ALL, TAB_VITA, TAB_HB, TAB_PSP, TAB_PS1, TAB_FAV, TABS };
static int in_tab(const Item *it, int t) { return t == TAB_ALL || (t == TAB_FAV ? it->fav : it->type == t - 1); }
static int found(const char *s) { int n = strlen(find); if (!n) return 1; for (; *s; s++) { int i = 0; while (i < n && tolower((unsigned char)s[i]) == tolower((unsigned char)find[i])) i++; if (i == n) return 1; } return 0; }
static int cmp_name(const Item *a, const Item *b) { const unsigned char *x = (void *)a->title, *y = (void *)b->title; while (*x && tolower(*x) == tolower(*y)) x++, y++; int r = tolower(*x) - tolower(*y); return r ? r : strcmp(a->path, b->path); }
static int cmp(const void *p, const void *q) {
  const Item *a = &items[*(const int *)p], *b = &items[*(const int *)q]; int64_t d = 0;
  if (sort == 1) d = (int64_t)b->recent - a->recent;
  if (sort == 2) d = a->type - b->type;
  if (sort == 3) d = b->size - a->size;
  return d ? d < 0 ? -1 : 1 : cmp_name(a, b);
}
static void rebuild(const char *keep) {
  free(view); view = malloc((nitems + 1) * sizeof *view); nview = 0; for (int i = 0; i < nitems; i++) if (in_tab(&items[i], tab) && (found(items[i].title) || found(items[i].id))) view[nview++] = i;
  qsort(view, nview, sizeof *view, cmp); sel = 0; top = 0; if (keep) for (int i = 0; i < nview; i++) if (!strcmp(items[view[i]].path, keep)) sel = i;
}

static const char *state_text(const Item *it, unsigned *c) {
  *c = SOFT;
  if (it->bubble == B_LINK) { *c = GREEN; return it->kind == K_DIR ? L("Bolla pronta, il gioco resta su uma0", "Bubble ready, the game stays on uma0") : L("Bolla pronta", "Bubble ready"); }
  if (it->bubble == B_REAL) { *c = CYAN; return L("Installato anche su ux0", "Installed on ux0 too"); }
  return L("Senza bolla", "No bubble");
}
/* ---- the card on the right: what is known of the game that is chosen. It is looked at once the choice rests */
#define LOOKS 32
static struct { char path[320]; Check c; int v; unsigned used; } looks[LOOKS]; static unsigned moved_at; static int moved_to = -1;
static int look_of(const Item *it) { for (int i = 0; i < LOOKS; i++) if (looks[i].used && !strcmp(looks[i].path, it->path)) return i; return -1; }
static void look_forget(void) { memset(looks, 0, sizeof looks); }
static void look_later(void) { /* between a frame and the next; true files are read, so not while one is moving */
  if (!nview) return;
  Item *it = &items[view[sel]]; if (moved_to != view[sel]) { moved_to = view[sel]; moved_at = plat_now(); return; }
  if (it->kind != K_DIR || look_of(it) >= 0 || plat_now() - moved_at < 350) return;
  int old = 0; for (int i = 0; i < LOOKS; i++) if (looks[i].used < looks[old].used) old = i;
  strcpy(looks[old].path, it->path); looks[old].v = game_look(it, &looks[old].c); looks[old].used = ++tick;
}
static const char *verdict(int v, unsigned *c) {
  *c = v == V_GOOD ? GREEN : v == V_BUBBLE || v == V_LICENCE ? AMBER : v == V_REFUSED ? CYAN : v == V_GAME ? RED : SOFT;
  switch (v) {
    case V_GAME: return L("Il gioco su uma0 non si legge: la copia è rovinata o incompleta, o la licenza non è la sua. Ricopialo su uma0.", "The game on uma0 cannot be read: the copy is broken or not whole, or its licence is another one. Copy it to uma0 again.");
    case V_BUBBLE: return L("Il gioco è sano, ma la sua bolla su ux0 è diversa: va riscritta.", "The game is sound, but its bubble on ux0 is not like it: write it again.");
    case V_LICENCE: return L("Il gioco è sano, ma su ux0 manca la sua licenza.", "The game is sound, but its licence is not on ux0.");
    case V_REFUSED: return L("Gioco cifrato: da uma0 parte con il plugin acceso. Se non parte: menu, Giochi cifrati, oppure Azioni, Copia tutto su ux0.", "Encrypted game: it starts from uma0 with the plugin on. If it does not: menu, Encrypted games, or Actions, Copy it all to ux0.");
    case V_UNKNOWN: return L("La Vita non mi fa aprire questo gioco: non so dire se la copia è sana.", "The Vita does not let me open this game: I cannot say if the copy is sound.");
  }
  return L("Il gioco, la bolla e la licenza sono a posto.", "The game, its bubble and its licence are fine.");
}
static const char *in_short(int v) {
  switch (v) {
    case V_GAME: return L("La copia su uma0 non si legge", "The copy on uma0 cannot be read"); case V_BUBBLE: return L("Bolla da riscrivere", "Its bubble has to be written again"); case V_LICENCE: return L("Manca la licenza su ux0", "Its licence is not on ux0");
    case V_REFUSED: return L("Pronto, con il plugin acceso", "Ready, with the plugin on"); case V_UNKNOWN: return L("Non so dire se è sano", "I cannot say if it is sound");
  }
  return L("Tutto a posto", "All fine");
}
static const char *where(int bits) { return bits == 3 ? "ux0, uma0" : bits == 2 ? "uma0" : bits ? "ux0" : "no"; }
static float data(float y, const char *k, unsigned c, const char *v) {
  int h = Z(20) + 15, kw = tw(19, k), room = CW - 44 - kw; text(CX + 16, y + h / 2 + Z(19) * .36f, 19, SOFT, k); int w = tw(20, v); if (w > room) w = room; text_fit(CX + CW - 14 - w, y + h / 2 + Z(20) * .36f, 20, c, v, room + 1);
  gfx_rect(CX + 14, y + h - 1, CW - 28, 1, RGBA(0, 255, 204, 26)); return y + h;
}

/* ---- the main screen */
static void draw_card(void) {
  char b[128]; frame(CX, GY - 4, CW, 408, PANEL, EDGE); if (!nview) return;
  const Item *it = &items[view[sel]]; unsigned c; const char *s; int i = it->kind == K_DIR ? look_of(it) : -1; float y = GY + 118;
  icon(it, CX + 14, GY + 6, 104); wrap_most = Z(22) > 26 ? 2 : 3; wrap(CX + 130, GY, 22, WHITE, it->title, CW - 142, 1); wrap_most = 0;
  text(CX + 130, GY + 108, 19, TYPE_COLOR[it->type], type_name(it->type)); if (it->kind == K_DIR && tw(19, it->id) + tw(19, type_name(it->type)) < CW - 160) text(CX + CW - 14 - tw(19, it->id), GY + 108, 19, SOFT, it->id);
  human(it->size, b, 40); if (it->ver[0] || it->size >= 0) { char v[80]; snprintf(v, sizeof v, "%s%s%s", it->ver, it->ver[0] && it->size >= 0 ? "  " : "", it->size >= 0 ? b : ""); y = data(y, L("Versione", "Version"), WHITE, v); }
  s = it->bubble == B_LINK ? L("collegata a uma0", "linked to uma0") : it->bubble == B_REAL ? L("tutto su ux0", "all on ux0") : L("non c'è", "none"); c = it->bubble == B_LINK ? GREEN : it->bubble == B_REAL ? CYAN : SOFT;
  if (i >= 0 && it->bubble == B_LINK && looks[i].v == V_BUBBLE) s = L("diversa", "not like it"), c = AMBER;
  y = data(y, L("Bolla", "Bubble"), c, s);
  if (it->kind != K_DIR) { int r = psp_ready(); y = data(y, "Adrenaline", r ? AMBER : GREEN, r == E_LAUNCHER ? L("manca la bolla di avvio", "no launch bubble") : r ? L("manca un modulo", "a module is missing") : L("pronto", "ready")); wrap_most = 4; wrap(CX + 16, y + 10, 18, SOFT, it->path, CW - 32, 1); wrap_most = 0; return; }
  if (i < 0) { text(CX + 16, y + Z(20) + 12, 19, SOFT, L("Controllo il gioco...", "Checking the game...")); return; }
  const Check *k = &looks[i].c; int v = looks[i].v;
  y = data(y, L("Cifrato", "Encrypted"), WHITE, !k->pfs ? "no" : k->mount ? L("sì, serve il plugin", "yes, needs the plugin") : L("sì", "yes"));
  if (k->pfs || k->work || k->licence) y = data(y, L("Licenza", "Licence"), k->licence ? GREEN : AMBER, k->licence ? L("su ux0", "on ux0") : k->work ? L("solo nel gioco", "only in the game") : L("manca", "missing"));
  y = data(y, "Patch", WHITE, where(k->patch)); if (k->repatch && y < GY + 318) y = data(y, "rePatch", WHITE, where(k->repatch));
  s = in_short(verdict(v, &c) ? v : 0); float vy = GY + 398 - (Z(20) + 7) * 2 - 6; gfx_rect(CX + 10, vy, CW - 20, GY + 398 - vy, glass(c, .12f)); gfx_rect(CX + 10, vy, 4, GY + 398 - vy, c); int one = tw(20, s) <= CW - 44; wrap_most = 2; wrap(CX + 24, vy + (one ? (GY + 398 - vy - Z(20)) / 2 - 3 : 1), 20, c, s, CW - 42, 1); wrap_most = 0;
}
static void marks(const Item *it, float x, float y) { /* on its picture: bubble, favourite */
  if (it->bubble) { gfx_rect(x + 98, y, 20, 20, BG); gfx_rect(x + 101, y + 3, 14, 14, it->bubble == B_LINK ? GREEN : CYAN); }
  if (it->fav) { gfx_rect(x, y, 20, 20, BG); gfx_rect(x + 3, y + 3, 14, 14, ACCENT); }
}
static void draw_main(void) {
  char b[128]; float x; read_now = 0; tick++; ground();
  gfx_rect(0, 0, 960, 44, PANEL); gfx_rect(0, 44, 960, 2, EDGE); frame(8, 3, 206, 38, LIT, EDGE); if (own[O_HORSE].t) gfx_draw(own[O_HORSE].t, 14, 2, 40, 40, ~0u); name(62, 32, 25);
  int on = plat_bridge(); toggle(948, 10, on); x = 948 - tw(16, on ? "ON" : "OFF") - 34 - 12 - tw(19, "Plugin"); text(x, 22 + Z(19) * .36f, 19, on ? WHITE : SOFT, "Plugin");
  snprintf(b, sizeof b, L("%d su uma0", "%d on uma0"), nitems); text_fit(232, 22 + Z(19) * .36f, 19, CYAN, b, x - 250);
  /* tabs, L and R at the ends */
  const char *names[TABS] = {L("Tutti", "All"), "PS Vita", "Homebrew", "PSP", "PS1", L("Preferiti", "Favourites")}; int keep = size_now, sum; for (;; size_now--) { sum = 0; for (int i = 0; i < TABS; i++) { int n = 0; for (int k = 0; k < nitems; k++) n += in_tab(&items[k], i); snprintf(b, sizeof b, "%s %d", names[i], n); sum += tw(20, b) + 26; } if (sum <= 870 || !size_now) break; }
  pad(PAD_L, 12, 56); pad(PAD_R, 928, 56); x = 480 - sum / 2.f;
  for (int i = 0; i < TABS; i++) { int n = 0; for (int k = 0; k < nitems; k++) n += in_tab(&items[k], i); snprintf(b, sizeof b, "%s %d", names[i], n); int w = tw(20, b); if (i == tab) { gfx_rect(x, 52, w + 26, 34, LIT); gfx_rect(x, 84, w + 26, 2, CYAN); } text(x + 13, 69 + Z(20) * .36f, 20, i == tab ? CYAN : SOFT, b); x += w + 26; }
  size_now = keep;
  int row = list_view ? sel : sel / COLS, rows = list_view ? LROWS : ROWS; if (row < top) top = row; if (row >= top + rows) top = row - rows + 1;
  if (!nview) { frame(GX, 180, 536, 40 + (Z(22) + 7) * (nitems ? 1 : 4), PANEL, EDGE); wrap(GX + 24, 194, 22, WHITE, nitems ? L("Qui non c'è niente.", "Nothing here.") : L("Su uma0 non ho trovato giochi.\nCerco in uma0:app, uma0:pspemu/ISO e uma0:pspemu/PSP/GAME.", "No games found on uma0.\nI look in uma0:app, uma0:pspemu/ISO and uma0:pspemu/PSP/GAME."), 490, 1); }
  if (list_view) for (int r = 0; r < LROWS && top + r < nview; r++) {
    const Item *it = &items[view[top + r]]; float y = GY - 2 + r * LROW; if (top + r == sel) chosen(GX, y, 536, LROW - 4); else gfx_rect(GX, y, 536, LROW - 4, RGBA(8, 14, 30, 150));
    icon(it, GX + 10, y + 4, 46); const char *t = type_name(it->type); int w = tw(18, t); float my = y + LROW / 2 - 2; text_fit(GX + 68, my + Z(22) * .36f, 22, WHITE, it->title, 536 - 68 - w - 62); text(GX + 536 - 48 - w, my + Z(18) * .36f, 18, TYPE_COLOR[it->type], t);
    if (it->bubble) gfx_rect(GX + 512, my - 15, 13, 13, it->bubble == B_LINK ? GREEN : CYAN);
    if (it->fav) gfx_rect(GX + 512, my + 3, 13, 13, ACCENT);
  } else for (int i = top * COLS; i < (top + ROWS) * COLS && i < nview; i++) {
    const Item *it = &items[view[i]]; float cx = GX + (i % COLS) * CELL, cy = GY - 4 + (i / COLS - top) * CROW; int s = i == sel;
    gfx_rect(cx, cy, CELL - 4, CROW - 4, RGBA(8, 14, 30, 150)); if (s) { gfx_rect(cx, cy, CELL - 4, CROW - 4, LIT); outline(cx, cy, CELL - 4, CROW - 4, CYAN); gfx_rect(cx, cy, 4, CROW - 4, CYAN); }
    icon(it, cx + 6, cy + 6, 118); gfx_rect(cx + 6, cy + 124, 118, 3, TYPE_COLOR[it->type]); marks(it, cx + 6, cy + 6);
    wrap_most = 72 / (Z(19) + 7); wrap(cx + 7, cy + 128, 19, s ? WHITE : SOFT, it->title, CELL - 16, 1); wrap_most = 0;
  }
  int all = list_view ? nview : (nview + COLS - 1) / COLS; if (all > rows) { gfx_rect(CX - 11, GY - 4, 4, 404, EDGE); gfx_rect(CX - 11, GY - 4 + 404.f * top / all, 4, 404.f * rows / all, CYAN); }
  draw_card();
  Key k[] = {{PAD_X, L("Avvia", "Start"), 0}, {PAD_TRI, L("Azioni", "Actions"), 0}, {PAD_SQ, L("Preferito", "Favourite"), 0}, {PAD_SELECT, list_view ? L("Griglia", "Grid") : L("Elenco", "List"), 1}, {PAD_START, "Menu", 1}}; keys_bar(k, 5);
  if (find[0]) { snprintf(b, sizeof b, L("Cerca: %s", "Search: %s"), find); int w = tw(20, b) + 28; if (w > 520) w = 520; gfx_rect(GX, 470, w, 32, BG); frame(GX, 470, w, 32, LIT, ACCENT); text_fit(GX + 14, 486 + Z(20) * .36f, 20, ACCENT, b, w - 24); }
}

/* ---- windows */
static int ask(const char *title, const char *body, const char *const *opt, int n, int cur) { /* the choice, -1 to go back */
  int w = 780, z = 22, h, hb, H, x = (960 - w) / 2, y, tx, ty, rh, keep = size_now; wrap_most = 0;
  for (;;) { rh = Z(22) + 20; h = wrap(0, 0, z, 0, body, w - 56, 0); hb = body[0] ? h + 14 : 0; H = 60 + hb + n * rh + 14; if (H <= 498) break; if (z > 17) z--; else if (size_now) size_now--; else break; }
  int size = size_now; size_now = keep; y = (506 - H) / 2; if (y < 2) y = 2;
  for (;;) {
    gfx_begin(); draw_main(); gfx_rect(0, 0, 960, 506, RGBA(2, 5, 14, 200)); size_now = size; gfx_rect(x, y, w, H, RGBA(7, 12, 26, 250)); outline(x, y, w, H, RGBA(0, 255, 204, 130)); gfx_rect(x, y, 5, H, MAGENTA); gfx_rect(x, y, w, 46, LIT); gfx_rect(x, y + 46, w, 1, EDGE); text_fit(x + 24, y + 23 + Z(24) * .36f, 24, CYAN, title, w - 48); if (body[0]) wrap(x + 28, y + 54, z, WHITE, body, w - 56, 1);
    for (int i = 0; i < n; i++) { float oy = y + 56 + hb + i * rh; if (i == cur) chosen(x + 16, oy, w - 32, rh - 3); text_fit(x + 34, oy + rh / 2 - 1 + Z(22) * .36f, 22, i == cur ? WHITE : SOFT, opt[i], w - 68); }
    size_now = keep; Key ks[] = {{PAD_X, L("Scegli", "Choose"), 0}, {PAD_O, L("Indietro", "Back"), 0}}; gfx_rect(0, 506, 960, 38, BG); keys_bar(ks, 2);
    gfx_end(); int k = plat_input(&tx, &ty);
    if (k & P_UP) cur = (cur + n - 1) % n;
    if (k & P_DOWN) cur = (cur + 1) % n;
    if (k & P_OK) return cur;
    if (k & P_BACK) return -1;
    if (k & P_TOUCH) for (int i = 0; i < n; i++) { float oy = y + 56 + hb + i * rh; if (tx > x && tx < x + w && ty >= oy && ty < oy + rh) return i; }
  }
}
static void wait_box(const char *s) { int w = tw(24, s) + 70; gfx_rect(0, 0, 960, 544, RGBA(2, 5, 14, 200)); gfx_rect(480 - w / 2, 236, w, 70, RGBA(7, 12, 26, 250)); frame(480 - w / 2, 236, w, 70, LIT, EDGE); text(480 - w / 2 + 35, 271 + Z(24) * .36f, 24, WHITE, s); }
static void tell(const char *title, const char *body) { const char *o[] = {"OK"}; ask(title, body, o, 1, 0); }
static int yes(const char *title, const char *body, const char *go) { const char *o[] = {L("Annulla", "Cancel"), go}; return ask(title, body, o, 2, 0) == 1; }
static void progress_box(const char *title, const char *file, int64_t a, int64_t b) {
  char t[80], u[24], v[24]; gfx_begin(); draw_main(); gfx_rect(0, 0, 960, 506, RGBA(2, 5, 14, 200)); gfx_rect(150, 160, 660, 210, RGBA(7, 12, 26, 250)); outline(150, 160, 660, 210, RGBA(0, 255, 204, 130)); gfx_rect(150, 160, 5, 210, MAGENTA); text_fit(182, 160 + 14 + Z(24), 24, CYAN, title, 600); text_fit(182, 252, 20, SOFT, file, 600);
  int p = b > 0 ? (int)(a * 100 / b) : 0; if (p > 100) p = 100;
  gfx_rect(182, 272, 596, 20, BG); outline(182, 272, 596, 20, EDGE); gfx_rect(184, 274, 5.92f * p, 16, CYAN); human(a, u, 24); human(b, v, 24); snprintf(t, sizeof t, "%d%%   %s / %s", p, u, v); text(182, 304 + Z(22), 22, WHITE, t);
  Key k = {PAD_O, L("Interrompi", "Stop"), 0}; gfx_rect(0, 506, 960, 38, BG); keys_bar(&k, 1); gfx_end();
}
static const char *doing; static unsigned last_draw;
static int on_progress(const char *file, int64_t a, int64_t b) { int x, y; if (a < b && plat_now() - last_draw < 60) return 0; last_draw = plat_now(); progress_box(doing, file, a, b); return plat_input(&x, &y) & P_BACK; }

static const char *why(int r) {
  static char b[256];
  switch (r) {
    case E_SPACE: return L("Su ux0 non c'è abbastanza spazio.", "Not enough space on ux0.");
    case E_EXISTS: return L("Su ux0 c'è già qualcosa con lo stesso nome: non lo tocco.", "ux0 already has something with this name: I leave it alone.");
    case E_READ: return L("Un file su uma0 non si legge.", "A file on uma0 cannot be read.");
    case E_WRITE: return L("La scrittura su ux0 non è riuscita.", "Writing on ux0 failed.");
    case E_STOP: return L("Interrotto. La bolla non è stata creata.", "Stopped. The bubble was not made.");
    case E_LAUNCHER: return L("Per PSP e PS1 serve la bolla di avvio di RetroFlow oppure di Vita Launcher (RetroFlow Adrenaline Launcher o Adrenaline Launcher). Installane una e riprova.", "PSP and PS1 need the launch bubble of RetroFlow or Vita Launcher (RetroFlow Adrenaline Launcher or Adrenaline Launcher). Install one and try again.");
    case E_MODULE: return L("In Adrenaline manca AdrBubbleBooter. Apri una volta RetroFlow o Adrenaline Bubble Manager: lo installano loro.", "Adrenaline lacks AdrBubbleBooter. Open RetroFlow or Adrenaline Bubble Manager once: they install it.");
    case E_NOID: return L("Non ci sono più nomi liberi per le bolle.", "No free names left for bubbles.");
    case E_GAME: return L("Al gioco manca eboot.bin, oppure il percorso è troppo lungo.", "The game has no eboot.bin, or its path is too long.");
    case E_SYSTEM: snprintf(b, sizeof b, L("La Vita ha rifiutato la bolla (codice %08X). I file del gioco su uma0 non sono stati toccati.", "The Vita refused the bubble (code %08X). The game's files on uma0 were not touched."), (unsigned)last_code); return b;
  }
  return "";
}

/* ---- the plugin */
/* the plugin of 0.2 let a game open and then left it without its files: two of them together would fight */
static const char *what_text(int w) {
  switch (w) {
    case W_SHARED: return L("Il plugin gli ha dato i file di uma0 tutte e due le volte.", "The plugin gave it the files on uma0 both times.");
    case W_HALF: return L("Il plugin gli ha dato la cartella di uma0 una volta, senza errori. Se si è fermato, è successo dopo.", "The plugin gave it the folder on uma0 once, without errors. If it stopped, that came later.");
    case W_BUSY: return L("La Vita non ha potuto aprire la cartella su uma0.", "The Vita could not open the folder on uma0.");
    case W_GONE: return L("Su uma0 il gioco non c'era.", "The game was not on uma0.");
    case W_UX0: return L("Alla sua bolla manca il segno di UMAO!, quindi il plugin l'ha lasciato su ux0.", "Its bubble lacks the mark of UMAO!, so the plugin left it on ux0.");
    case W_UNSEEN: return L("Il plugin è acceso ma non l'ha visto partire.", "The plugin is on but did not see it start.");
    case W_DEAD: return L("Il plugin non si è mai acceso davvero.", "The plugin never really came on.");
  }
  return L("Nessun gioco avviato da qui.", "No game started from here.");
}
static int on_progress(const char *file, int64_t a, int64_t b); static const char *why(int r); static const char *doing;
/* the game itself: can the system open it, is the bubble like it, is there its licence */
static void check_page(Item *it) {
  Check c; char b[1500], m[12]; gfx_begin(); draw_main(); wait_box(L("Controllo il gioco...", "Checking the game...")); gfx_end();
  item_refresh(it); plat_busy(1); int v = game_check(it, &c); plat_busy(0); snprintf(m, sizeof m, "%08X", (unsigned)c.mount);
#define YN(x) ((x) > 0 ? L("sì", "yes") : (x) == 0 ? "no" : "-")
  unsigned vc; const char *t = verdict(v, &vc); look_forget();
  int n = snprintf(b, sizeof b, "%s\n\n%s   UMAO! 1.0\neboot %08X, %s %08X, mount %s, sce_pfs %s\n", t, it->id, (unsigned)c.raw, L("aperto", "opened"), (unsigned)c.head, m, YN(c.pfs));
  n += snprintf(b + n, sizeof b - n, L("bolla uguale: eboot %s, sce_pfs %s, param %s\n", "same bubble: eboot %s, sce_pfs %s, param %s\n"), YN(c.same_eboot), YN(c.same_pfs), YN(c.same_sfo));
  n += snprintf(b + n, sizeof b - n, L("licenza su ux0 %s, nel gioco %s, uguali %s\n", "licence on ux0 %s, in the game %s, same %s\n"), YN(c.licence), YN(c.work), YN(c.same_licence));
  snprintf(b + n, sizeof b - n, "patch %s%s%s, rePatch %s%s%s", c.patch & 1 ? "ux0 " : "", c.patch & 2 ? "uma0" : "", c.patch ? "" : "no", c.repatch & 1 ? "ux0 " : "", c.repatch & 2 ? "uma0" : "", c.repatch ? "" : "no");
#undef YN
  if (v == V_BUBBLE && it->bubble == B_LINK) {
    const char *o[] = {L("Lascia così", "Leave it"), L("Riscrivi la bolla", "Write the bubble again")}; if (ask(it->title, b, o, 2, 0) != 1) return;
    doing = L("Riscrivo la bolla", "Writing the bubble again"); progress_box(doing, "", 0, 1); int r = bubble_again(it, on_progress); tell(it->title, r ? why(r) : L("Fatto. I salvataggi non sono stati toccati. Riprova ad avviarlo.", "Done. The saves have not been touched. Try to start it again.")); return;
  }
  tell(it->title, b);
}
static Item *by_id(const char *id) { for (int i = 0; i < nitems; i++) if (items[i].kind == K_DIR && !strcmp(items[i].id, id)) return &items[i]; return 0; }
/* everything that is needed to understand, on one page: to be photographed */
static void diagnosis(void) {
  char id[12], log[700], b[1700], p[80]; int64_t a = 0, z = 0; int w = setup_what(id, log, sizeof log);
  int n = snprintf(b, sizeof b, L("UMAO! 1.0   plugin %s, %s, %s\n%s%s%s\n", "UMAO! 1.0   plugin %s, %s, %s\n%s%s%s\n"), plat_bridge() ? L("acceso", "on") : L("spento", "off"), setup_alive() ? L("ha scritto", "it wrote") : L("non ha scritto", "it wrote nothing"), setup_installed() ? L("permanente", "for good") : setup_old() ? L("vecchio in ur0:tai", "old one in ur0:tai") : L("non permanente", "not for good"), id, id[0] ? ": " : "", what_text(w));
  if (id[0]) {
    snprintf(p, sizeof p, "ux0:app/%s/umadiver.txt", id); int m = io_stat(p, 0) == 1; snprintf(p, sizeof p, "ux0:app/%s/eboot.bin", id); io_stat(p, &a); snprintf(p, sizeof p, "uma0:app/%s/eboot.bin", id); io_stat(p, &z);
    snprintf(p, sizeof p, "uma0:app/%s/sce_pfs", id); n += snprintf(b + n, sizeof b - n, L("segno %s, eboot ux0 %lld, uma0 %lld, sce_pfs %s\n", "mark %s, eboot ux0 %lld, uma0 %lld, sce_pfs %s\n"), m ? L("sì", "yes") : "no", (long long)a, (long long)z, io_stat(p, 0) ? L("sì", "yes") : "no");
  }
  { char last[200] = ""; Ent e; int h = io_opendir("ux0:data"); /* what the system writes when a program stops: the names hold the time */
    if (h >= 0) { while (io_readdir(h, &e)) if (!strncmp(e.name, "psp2core-", 9) && strcmp(e.name, last) > 0) snprintf(last, sizeof last, "%.190s", e.name); io_closedir(h); }
    if (last[0]) n += snprintf(b + n, sizeof b - n, "ux0:data/%s\n", last); }
  snprintf(b + n, sizeof b - n, "%s", log[0] ? log : L("log-2.txt non c'è", "there is no log-2.txt")); tell(L("Diagnosi", "Diagnosis"), b);
  Item *it = id[0] ? by_id(id) : 0; if (it) check_page(it);
}
/* once, when the app opens again after a game */
static void after_a_game(void) {
  char id[12], log[8], b[700]; int w = setup_what(id, log, sizeof log); if (w == W_NONE || setup_told(1)) return;
  if (w == W_SHARED || w == W_HALF) {
    char p[64], *d; int m; snprintf(p, sizeof p, "uma0:app/%s/sce_pfs", id); int pfs = io_stat(p, 0) == 2; d = io_load("ur0:data/umadiver/works.txt", 64, &m); int fine = d && !strncmp(d, id, 9); free(d); /* homebrew that works says nothing of the encrypted ones */
    if (setup_installed() && (!pfs || fine)) return;
    const char *o[] = {L("No, si è fermato", "No, it stopped"), L("Sì, funziona", "Yes, it works")};
    if (ask(id, L("Il plugin gli ha dato i file di uma0 senza errori.\nIl gioco è partito davvero, oltre la prima immagine?", "The plugin gave it the files on uma0 without errors.\nDid the game really start, past its first picture?"), o, 2, 0) == 1) { setup_works(id); tell(id, setup_installed() ? L("Bene.", "Good.") : L("Bene. Dal menu (START) ora puoi installare il plugin in modo permanente.", "Good. From the menu (START) you can now install the plugin for good.")); }
    else {
      diagnosis();
      if (pfs && setup_way() == 1 && yes(id, L("È un gioco cifrato. Vuoi provare il Metodo B?\nVale dal prossimo avvio del gioco, senza riavviare. Si cambia anche dal menu.", "It is an encrypted game. Try Method B?\nIt counts from the next time the game starts, without a restart. The menu changes it too."), L("Usa il Metodo B", "Use Method B"))) setup_way_set(2);
    }
    return;
  }
  snprintf(b, sizeof b, "%s\n%s", what_text(w), L("Apri START, Diagnosi, e manda una foto.", "Open START, Diagnosis, and send a photo.")); tell(id, b);
}
static int old_bridge(void) {
  int here = setup_old(); if (!here && !plat_bridge_old()) return 0;
  if (!here) { tell(L("Riavvia la console", "Restart the console"), L("È ancora acceso il plugin della versione precedente, quello con cui i giochi si fermavano alla prima immagine. Riavvia la console, poi apri di nuovo UMAO!.", "The plugin of the previous version is still on, the one with which games stopped at their first picture. Restart the console, then open UMAO! again.")); return 1; }
  if (!yes(L("Aggiorno il plugin?", "Update the plugin?"), L("In ur0:tai c'è quello della versione precedente, con cui i giochi si fermavano alla prima immagine. Metto quello nuovo al suo posto: config.txt non cambia.\nPoi riavvia la console.", "The one in ur0:tai is from the previous version, with which games stopped at their first picture. I put the new one in its place: config.txt does not change.\nThen restart the console."), L("Aggiorna", "Update"))) return 1;
  tell("Plugin", setup_update() == S_OK ? L("Fatto e verificato. Riavvia la console prima di avviare un gioco.", "Done and checked. Restart the console before starting a game.") : L("La copia in ur0:tai non è riuscita. Riprova.", "Copying to ur0:tai failed. Try again.")); return 1;
}
static int start_bridge(void) {
  if (old_bridge()) return 0;
  if (plat_bridge() && setup_alive()) return 1;
  if (!yes(L("Accendo il plugin?", "Turn the plugin on?"), L("Serve per i giochi Vita che restano su uma0. Lo accendo solo fino al prossimo riavvio: la configurazione della console non cambia.\nSe qualcosa va storto basta riavviare.", "Vita games that stay on uma0 need it. It stays on only until the next restart: the console's configuration does not change.\nIf anything goes wrong, just restart."), L("Accendi", "Turn on"))) return 0;
  int r = plat_bridge_load(PLUGIN_SRC); if (plat_bridge() && setup_alive()) return 1;
  char b[200]; snprintf(b, sizeof b, L("Il plugin non si è acceso (codice %08X). Controlla che in Impostazioni HENkaku siano attivi gli homebrew non sicuri.", "The plugin did not start (code %08X). Check that unsafe homebrew is enabled in HENkaku Settings."), (unsigned)r); tell(L("Plugin", "Plugin"), b); return 0;
}
static void install_plugin(void) {
  if (old_bridge()) return;
  if (setup_installed()) { tell("Plugin", L("È già installato in modo permanente.", "It is already installed for good.")); return; }
  if (!setup_proved()) { tell(L("Prima una prova", "A test first"), L("Per sicurezza installo il plugin solo dopo che un gioco è partito da uma0 almeno una volta.\n1. Crea la bolla di un gioco Vita piccolo.\n2. Avvialo da qui, con il plugin acceso.\n3. Torna qui e ripeti l'installazione.", "To be safe, the plugin is installed only after a game has started from uma0 at least once.\n1. Make the bubble of a small Vita game.\n2. Start it from here, with the plugin on.\n3. Come back and install.")); return; }
  if (!yes(L("Installo il plugin?", "Install the plugin?"), L("Fallo solo se un gioco di uma0 è partito davvero, oltre la prima immagine.\nLe bolle funzioneranno anche dopo un riavvio.\nCopio umabridge.skprx in ur0:tai, faccio una copia di sicurezza di config.txt e aggiungo una sola riga. Non tolgo niente.\nPer toglierlo dovrai farlo a mano.", "Only if a game of uma0 has really started, past its first picture.\nIts bubbles will work after a restart too.\nI copy umabridge.skprx to ur0:tai, make a safety copy of config.txt and add a single line. Nothing is removed.\nRemoving it is up to you, by hand."), L("Installa", "Install"))) return;
  int r = setup_install(); const char *t;
  switch (r) {
    case S_OK: t = L("Fatto e verificato. Vale dal prossimo riavvio.\nLa copia di sicurezza è accanto a config.txt e si chiama config.umadiver-1.txt (o il primo numero libero).\nSe un giorno la console non si avvia, tieni premuto L all'accensione.", "Done and checked. It counts from the next restart.\nThe safety copy is next to config.txt, named config.umadiver-1.txt (or the first free number).\nIf one day the console does not start, hold L while turning it on."); break;
    case S_ALREADY: t = L("Era già nella configurazione: non ho cambiato niente.", "It was already in the configuration: nothing changed."); break;
    case S_NOCONFIG: t = L("Non trovo il config.txt di taiHEN in ux0:tai o ur0:tai. Non ho cambiato niente.", "I cannot find taiHEN's config.txt in ux0:tai or ur0:tai. Nothing changed."); break;
    case S_STRANGE: t = L("Il config.txt non ha la forma che conosco, quindi non lo tocco.", "config.txt does not look as I expect, so I leave it alone."); break;
    case S_BACKUP: t = L("La copia di sicurezza non è riuscita: mi sono fermato prima di toccare config.txt.", "The safety copy failed: I stopped before touching config.txt."); break;
    case S_PLUGIN: t = L("La copia del plugin in ur0:tai non è riuscita. config.txt non è cambiato.", "Copying the plugin to ur0:tai failed. config.txt has not changed."); break;
    case S_BATTERY: t = L("Batteria sotto il 15%: collega il caricatore e riprova.", "Battery under 15%: plug the charger in and try again."); break;
    case S_RESTORED: t = L("La scrittura non è riuscita e ho rimesso il config.txt di prima, verificato.", "Writing failed and I put the previous config.txt back, checked."); break;
    default: t = L("ATTENZIONE: la scrittura di config.txt non è riuscita. NON riavviare: con VitaShell copia config.umadiver-1.txt (il numero più alto) sopra config.txt.", "WARNING: writing config.txt failed. Do NOT restart: with VitaShell copy config.umadiver-1.txt (the highest number) over config.txt.");
  }
  tell("Plugin", t);
}

/* ---- actions */
static int64_t need(const Item *it, int full) { int64_t z; gfx_begin(); draw_main(); wait_box(L("Calcolo lo spazio...", "Measuring...")); gfx_end(); vita_stub_size(it, full, &z); return z; }
static int make_bubble(Item *it, int full) {
  char b[700], z[24], f[24]; int r;
  if (it->bubble) { tell(L("C'è già", "Already there"), it->bubble == B_REAL ? L("Questo gioco è installato su ux0 e ha già la sua bolla.", "This game is installed on ux0 and has its bubble.") : L("La bolla c'è già nella LiveArea.", "The bubble is already in the LiveArea.")); return 0; }
  if (it->kind == K_DIR) {
    human(need(it, full), z, 24); human(io_free("ux0:"), f, 24);
    if (full) snprintf(b, sizeof b, L("Copio tutto il gioco su ux0 e lo installo lì: %s, liberi %s. Su uma0 resta com'è.", "I copy the whole game to ux0 and install it there: %s, free %s. On uma0 it stays as it is."), z, f);
    else snprintf(b, sizeof b, L("Creo la bolla originale del gioco, con la sua icona e la sua LiveArea. Su ux0 occupa %s (liberi %s), il gioco resta su uma0.\nSalvataggi, DLC e licenze che ux0 non ha vengono copiati da uma0. I salvataggi nuovi vanno su ux0.\nSe un giorno elimini la bolla, la Vita elimina anche i salvataggi su ux0.", "I make the game's own bubble, with its icon and LiveArea. It takes %s on ux0 (free %s), the game stays on uma0.\nSaves, add-ons and licences that ux0 lacks are copied from uma0. New saves go to ux0.\nIf you ever delete the bubble, the Vita deletes the saves on ux0 too."), z, f);
    if (!yes(it->title, b, full ? L("Copia e installa", "Copy and install") : L("Crea la bolla", "Make the bubble"))) return 0;
    doing = full ? L("Copio il gioco", "Copying the game") : L("Preparo la bolla", "Preparing the bubble"); progress_box(doing, "", 0, 1); r = vita_bubble(it, full, on_progress);
  } else {
    if ((r = psp_ready())) { tell(L("Manca un pezzo", "Something is missing"), why(r)); return 0; }
    if (!yes(it->title, L("Creo una bolla che avvia direttamente questo gioco, con la sua icona e il suo sfondo. Il gioco resta dov'è.", "I make a bubble that starts this game directly, with its icon and background. The game stays where it is."), L("Crea la bolla", "Make the bubble"))) return 0;
    progress_box(L("Preparo la bolla", "Preparing the bubble"), it->title, 0, 1); r = psp_bubble(it);
  }
  if (r) { tell(L("Non è andata", "It did not work"), why(r)); return 0; }
  if (bubble_notes) tell(L("Bolla creata", "Bubble made"), L("L'aggiornamento del gioco però non è stato collegato: parte la versione base.", "The game's update was not linked, though: the base version starts."));
  return 1;
}
static void start(Item *it) {
  char b[128]; int r;
  if (it->kind != K_DIR) { it->recent = plat_now() | 1; unsigned m = 0; for (int i = 0; i < nitems; i++) if (&items[i] != it && items[i].recent > m) m = items[i].recent; it->recent = m + 1; remember(); if ((r = psp_launch(it))) tell(L("Non parte", "It does not start"), why(r)); return; }
  item_refresh(it); if (!it->bubble && !make_bubble(it, 0)) return;
  if (it->kind == K_DIR && it->bubble == B_REAL && bubble_unmarked(it) && yes(it->title, L("La copia su ux0 non è completa: mancano file che su uma0 ci sono. Se è una bolla fatta con UMAO!, le manca il segno e il gioco resta alla prima immagine.\nRimetto il segno? Aggiungo solo umadiver.txt nella sua cartella.", "The copy on ux0 is not whole: it lacks files that are on uma0. If it is a bubble made with UMAO!, its mark is missing and the game stays at its first picture.\nPut the mark back? I only add umadiver.txt to its folder."), L("Sì, è una bolla", "Yes, it is a bubble"))) {
    if (bubble_mark(it)) { tell(it->title, L("Non riesco a scrivere nella cartella su ux0.", "I cannot write to the folder on ux0.")); return; }
  }
  if (it->bubble == B_LINK && !start_bridge()) return;
  unsigned m = 0; for (int i = 0; i < nitems; i++) if (&items[i] != it && items[i].recent > m) m = items[i].recent;
  it->recent = m + 1; remember(); if (it->kind == K_DIR && it->bubble == B_LINK) setup_started(it->id);
  if ((r = plat_launch(it->id)) < 0) { snprintf(b, sizeof b, L("La Vita non lo avvia (codice %08X).", "The Vita does not start it (code %08X)."), (unsigned)r); tell(L("Non parte", "It does not start"), b); }
}
static void info(Item *it) {
  char b[900], z[24]; unsigned c; if (it->size < 0) { need(it, 0); it->size = tree_size(it->path); } human(it->size, z, 24);
  snprintf(b, sizeof b, L("%s   %s   versione %s\nDimensione: %s\n%s%s%s\n%s", "%s   %s   version %s\nSize: %s\n%s%s%s\n%s"), type_name(it->type), it->id, it->ver[0] ? it->ver : "-", z, state_text(it, &c), it->bubble_id[0] ? "  -  " : "", it->bubble_id, it->path); tell(it->title, b);
}
static void actions(Item *it) {
  item_refresh(it); const char *o[8]; int id[8], n = 0;
#define ADD(k, s) (id[n] = k, o[n++] = s)
  ADD(0, L("Avvia", "Start")); if (!it->bubble) ADD(1, L("Crea la bolla nella LiveArea", "Make its bubble in the LiveArea"));
  ADD(2, it->fav ? L("Togli dai preferiti", "Not a favourite any more") : L("Aggiungi ai preferiti", "Add to favourites")); if (it->kind == K_DIR && !it->bubble) ADD(3, L("Copia tutto su ux0 e installa", "Copy it all to ux0 and install")); if (it->kind == K_DIR) ADD(5, L("Controlla il gioco", "Check the game")); ADD(4, L("Informazioni", "Information"));
  int k = ask(it->title, "", o, n, 0); if (k < 0) return;
  switch (id[k]) { case 0: start(it); break; case 1: if (make_bubble(it, 0) && !bubble_notes) tell(L("Bolla creata", "Bubble made"), it->kind == K_DIR && !setup_installed() ? L("Avvialo da qui con X. Dalla LiveArea, finché il plugin non è installato in modo permanente, resta fermo alla prima immagine.", "Start it from here with X. From the LiveArea, until the plugin is installed for good, it stays at its first picture.") : L("La trovi nella LiveArea.", "It is in the LiveArea.")); break; case 2: it->fav = !it->fav; remember(); break; case 3: if (make_bubble(it, 1)) tell(L("Installato", "Installed"), L("Ora il gioco è anche su ux0 e non ha bisogno del plugin.", "The game is on ux0 too now and does not need the plugin.")); break; case 4: info(it); break; case 5: check_page(it); break; }
}
static void rescan(void) {
  gfx_begin(); gfx_end(); scan_begin(); unsigned t = plat_now(); char b[64];
  while (scan_step()) if (plat_now() - t > 50) { t = plat_now(); gfx_begin(); ground(); if (own[O_HORSE].t) gfx_draw(own[O_HORSE].t, 400, 110, 160, 160, ~0u); name(36, 320, 40); snprintf(b, sizeof b, L("Leggo uma0: %d di %d", "Reading uma0: %d of %d"), scan_done, scan_total); text(36, 380, 22, WHITE, b); gfx_rect(36, 400, 888, 8, PANEL); gfx_rect(36, 400, scan_total ? 888.f * scan_done / scan_total : 0, 8, CYAN); gfx_end(); }
  look_forget(); recall(0); rebuild(0);
}
/* ---- the menu: a page, in sections, with what is chosen on the right */
enum { M_PLUGIN, M_FOREVER, M_WAY, M_SEARCH, M_SORT, M_SCAN, M_FONT, M_SIZE, M_LANG, M_DIAG, M_ABOUT, M_EXIT, MENUS };
static int menu(void) { /* 1 to leave */
  static const struct { int id, ic; const char *hi, *he; } M[] = {{M_PLUGIN, IC_START, "Giochi su uma0", "Games on uma0"}, {M_FOREVER, IC_BOX, 0, 0}, {M_WAY, IC_GAMES, 0, 0}, {M_SEARCH, IC_SEARCH, "Elenco", "List"}, {M_SORT, IC_SORT, 0, 0}, {M_SCAN, IC_REFRESH, 0, 0}, {M_FONT, IC_FONT, "Aspetto", "Look"}, {M_SIZE, IC_SIZE, 0, 0}, {M_LANG, IC_LANGUAGE, 0, 0}, {M_DIAG, IC_LOG, "Aiuto", "Help"}, {M_ABOUT, IC_CHECK, 0, 0}, {M_EXIT, IC_EXIT, 0, 0}};
  static const int HI[] = {IC_VITA, IC_MEMORY, IC_IMAGE, IC_SYSTEM}; static int cur; float at = 0; int tx, ty, first = 1;
  for (;;) {
    const char *n[MENUS], *v[MENUS], *d[MENUS]; int on = plat_bridge(), inst = setup_installed(), way = setup_way();
    const char *sorts[] = {L("Nome", "Name"), L("Ultimi avviati", "Last started"), L("Tipo", "Type"), L("Dimensione", "Size")}, *sizes[] = {L("Piccolo", "Small"), L("Medio", "Medium"), L("Grande", "Large"), L("Molto grande", "Very large")};
#define ROW(i, a, b, c) (n[i] = a, v[i] = b, d[i] = c)
    ROW(M_PLUGIN, "Plugin", on ? "ON" : "OFF", on ? L("È acceso: i giochi con la bolla partono da uma0.", "It is on: the games with a bubble start from uma0.") : L("Lo accende fino al prossimo riavvio. config.txt non cambia.", "Turns it on until the next restart. config.txt does not change."));
    ROW(M_FOREVER, L("Installa in modo permanente", "Install for good"), inst ? L("Fatto", "Done") : "", L("Le bolle funzionano anche dopo un riavvio. Aggiunge una riga a config.txt, con una copia.", "Bubbles work after a restart too. Adds a line to config.txt, with a copy."));
    ROW(M_WAY, L("Giochi cifrati", "Encrypted games"), way == 2 ? L("Metodo B", "Method B") : L("Metodo A", "Method A"), way == 2 ? L("B: il programma dalla bolla su ux0, il resto da uma0.", "B: the program from the bubble on ux0, the rest from uma0.") : L("A: tutto da uma0. Se un gioco si ferma prova il B.", "A: everything from uma0. If a game stops, try B."));
    ROW(M_SEARCH, L("Cerca", "Search"), find, L("Per titolo o codice.", "By title or ID.")); ROW(M_SORT, L("Ordina", "Sort"), sorts[sort], L("In che ordine stanno i giochi.", "The order of the games.")); ROW(M_SCAN, L("Rileggi uma0", "Read uma0 again"), "", L("Dopo aver copiato giochi nuovi.", "After copying new games."));
    ROW(M_FONT, L("Carattere", "Font"), FONT_NAMES[font_now], L("Sinistra e destra per cambiarlo.", "Left and right to change it.")); ROW(M_SIZE, L("Dimensione del testo", "Text size"), sizes[size_now], L("Sinistra e destra per cambiarla.", "Left and right to change it.")); ROW(M_LANG, L("Lingua", "Language"), L("Italiano", "English"), L("Inglese o italiano.", "English or Italian."));
    ROW(M_DIAG, L("Diagnosi", "Diagnosis"), "", L("Cosa è successo con l'ultimo gioco. Da fotografare se qualcosa non va.", "What happened with the last game. Take a photo if something is wrong.")); ROW(M_ABOUT, L("Informazioni", "About"), "1.0", "SPDW Factory"); ROW(M_EXIT, L("Esci", "Leave"), "", L("Chiude UMAO!.", "Closes UMAO!."));
#undef ROW
    int rh = Z(22) + 20, sh = Z(20) + 26, y0 = 54, room = 384, total = MENUS * rh + 4 * sh; float pos[MENUS], p = 0; for (int i = 0; i < MENUS; i++) { if (M[i].hi) p += sh; pos[i] = p; p += rh; }
    float want = pos[cur] - room / 2.f + rh; if (want > total - room) want = total - room; if (want < 0) want = 0; at = first ? want : at + (want - at) * .25f; first = 0; if (want - at < 1 && at - want < 1) at = want;
    gfx_begin(); ground(); int sec = 0;
    for (int i = 0; i < MENUS; i++) {
      float y = y0 + pos[i] - at;
      if (M[i].hi) { const char *t = L(M[i].hi, M[i].he); float py = y - sh + 7; int w = tw(20, t) + 66, h = sh - 11; gfx_rect(14, py, w, h, RGBA(6, 12, 24, 235)); gfx_rect(14, py, w, h, LIT); outline(14, py, w, h, EDGE); gfx_rect(14, py, 5, h, MAGENTA); gfx_rect(14 + w - 3, py, 3, h, CYAN); gfx_rect(14 + w, py + h - 2, 918 - w, 2, EDGE); small(HI[sec++], 26, py + h / 2 - 14); text(62, py + h / 2.f + Z(20) * .36f, 20, CYAN, t); }
      if (i == cur) chosen(14, y, 922, rh - 2);
      small(M[i].ic, 32, y + rh / 2 - 15); text(76, y + rh / 2 - 1 + Z(22) * .36f, 22, WHITE, n[i]);
      if (i == M_PLUGIN) toggle(922, y + rh / 2 - 13, on); else if (v[i][0]) { int w = tw(20, v[i]), can = i == M_WAY || i == M_SORT || i == M_FONT || i == M_SIZE || i == M_LANG, most = 900 - 90 - tw(22, n[i]); if (w > most) w = most; float vx = 922 - w - (can ? 22 : 0); text_fit(vx, y + rh / 2 - 1 + Z(20) * .36f, 20, i == cur ? WHITE : CYAN, v[i], w + 1); if (can) { text(vx - 20, y + rh / 2 - 1 + Z(20) * .36f, 20, i == cur ? CYAN : EDGE, "<"); text(922 - 13, y + rh / 2 - 1 + Z(20) * .36f, 20, i == cur ? CYAN : EDGE, ">"); } }
    }
    gfx_rect(0, 0, 960, 46, BG); head(IC_OPTIONS, "Menu"); if (own[O_HORSE].t) gfx_draw(own[O_HORSE].t, 756, 2, 40, 40, ~0u); name(804, 32, 25);
    gfx_rect(0, 440, 960, 104, BG); if (own[O_BACK].t) gfx_part(own[O_BACK].t, 0, 440, 960, 104, 0, 440, 960, 104, ~0u); frame(14, 444, 922, 56, PANEL, EDGE); wrap_most = 2; int one = tw(19, d[cur]) <= 880; wrap(34, one ? 472 - Z(19) * .62f - 3 : 445, one ? 19 : 17, WHITE, d[cur], 890, 1); wrap_most = 0;
    if (total > room) { gfx_rect(948, y0, 4, room, EDGE); gfx_rect(948, y0 + room * at / total, 4, room * room / total, CYAN); }
    Key k[] = {{PAD_X, L("Scegli", "Choose"), 0}, {PAD_O, L("Indietro", "Back"), 0}}; keys_bar(k, 2); gfx_end();
    int b = plat_input(&tx, &ty), go = (b & P_RIGHT) ? 1 : (b & P_LEFT) ? -1 : 0, ok = b & P_OK;
    if (b & P_UP) cur = (cur + MENUS - 1) % MENUS;
    if (b & P_DOWN) cur = (cur + 1) % MENUS;
    if (b & (P_BACK | P_START)) return 0;
    if (b & P_TOUCH && ty > y0 && ty < 440) for (int i = 0; i < MENUS; i++) { float y = y0 + pos[i] - at; if (ty >= y && ty < y + rh) { if (cur == i) ok = 1; cur = i; } }
    if (!ok && !go) continue;
    if (ok) go = 1;
    switch (cur) {
      case M_WAY: setup_way_set(3 - way); continue;
      case M_SORT: sort = (sort + go + 4) % 4; rebuild(0); remember(); continue;
      case M_FONT: font_now = (font_now + go + 4) % 4; font_set(FONTS[font_now]); remember(); continue;
      case M_SIZE: size_now = (size_now + go + 4) % 4; remember(); continue;
      case M_LANG: ita = !ita; remember(); continue;
    }
    if (!ok) continue;
    switch (cur) {
      case M_PLUGIN: if (on && !setup_old()) tell("Plugin", L("Il plugin è acceso. Si spegne al riavvio, se non è installato in modo permanente.", "The plugin is on. A restart turns it off, unless it is installed for good.")); else start_bridge(); break;
      case M_FOREVER: install_plugin(); break;
      case M_SEARCH: if (plat_keyboard(L("Titolo o codice", "Title or ID"), find, sizeof find)) rebuild(0); return 0;
      case M_SCAN: rescan(); return 0;
      case M_DIAG: diagnosis(); break;
      case M_ABOUT: tell("UMAO! 1.0", L("SPDW Factory\nPlugin e bolle: idea del reindirizzamento da app0stream di shoui520, preparazione delle bolle da VitaShell di TheFloW, avvio PSP e PS1 con AdrBubbleBooter di LMAN. Caratteri Rubik, Exo 2 e JetBrains Mono.\nQuesta app non elimina nessun file.", "SPDW Factory\nPlugin and bubbles: the idea of redirecting comes from app0stream by shoui520, the preparation of bubbles from VitaShell by TheFloW, PSP and PS1 start with AdrBubbleBooter by LMAN. Fonts Rubik, Exo 2 and JetBrains Mono.\nThis app does not delete any file.")); break;
      case M_EXIT: return 1;
    }
  }
}
/* ---- the opening: the horse dances, the name comes, "O!" is stamped on it. Any button goes on */
static float ease(float v) { v = v < 0 ? 0 : v > 1 ? 1 : v; return v * v * (3 - 2 * v); }
static float spring(float v) { if (v <= 0) return 0; if (v >= 1) return 1; float u = v - 1; return 1 + 2.7f * u * u * u + 1.7f * u * u; } /* a little too far, then back */
static void opening(void) {
  static const char *const files[] = {"app0:/dance.png", "app0:/uma.png", "app0:/o.png", "app0:/wing.png"}; static const unsigned bars[] = {CYAN, MAGENTA, ACCENT, VIOLET};
  struct { Tex *t; int w, h; } p[4]; int ok = 1, x, y; memset(p, 0, sizeof p);
  for (int i = 0; i < 4; i++) { int n; unsigned char *f = io_load(files[i], 1 << 20, &n), *d = f ? img_load(f, n, &p[i].w, &p[i].h) : 0; free(f); if (d) p[i].t = gfx_tex(d, p[i].w, p[i].h); free(d); ok &= p[i].t != 0; }
  unsigned from = plat_now(); const float END = 5600; const int STAMP = 1750;
  while (ok) {
    float t = plat_now() - from, in = ease(t / 350), out = ease((END - t) / 350), a = in * out; if (t >= END) break;
    float hit = t - STAMP, shake = hit > 0 && hit < 260 ? (1 - hit / 260) * 9 * (((int)hit / 32) & 1 ? 1 : -1) : 0; int beat = (int)t % 534;
    gfx_begin(); ground();
    for (int i = 0; i < 24; i++) { float k = (float)(((i * 7919 + (int)t / 134 * 104729) >> 3) % 100) / 100, h = 26 + 118 * k * (1 - beat / 900.f); gfx_rect(i * 40 + 6, 366 - h, 28, h, glass(bars[i % 4], .16f * a)); }
    gfx_rect(0, 366, 960, 2, glass(CYAN, a)); gfx_rect(0, 368, 960, 138, glass(PANEL, .75f * a));
    if (hit > 0) { float k = spring(hit / 420), w = 250 * k, up = 6 * (1 - ease((beat < 267 ? beat : 534 - beat) / 267.f)); gfx_draw(p[3].t, 590 - w / 2, 180 - w / 2 - up + shake, w, w, glass(~0u, a)); } /* behind it, like a wing */
    int n = (int)(t / 1068 * 16) % 16, z = p[0].w / 8; float grow = 340 * (.9f + .1f * in); gfx_part(p[0].t, n % 8 * z, n / 8 * z, z, z, 480 - grow / 2 + shake, 378 - grow, grow, grow, glass(~0u, a));
    float k = .8f, wu = p[1].w * k, wo = p[2].w * k, X = 480 - (wu + wo - 54) / 2; /* the letters, one after the other */
    float hu = p[1].h / 3;
    for (int i = 0; i < 3; i++) { float u = (t - 500 - i * 230) / 380; if (u > 0) gfx_part(p[1].t, 0, i * hu, p[1].w, hu, X + shake, 368 + (1 - spring(u)) * 120, wu, hu * k, glass(~0u, ease(u * 2) * a)); }
    if (hit > -170) { float u = ease((hit + 170) / 170), s = k * (3.4f - 2.4f * u), cx = X + wu - 54 + wo / 2, cy = 368 + p[2].h * k / 2; if (hit > 0 && hit < 200) s = k * (1 + .1f * (1 - hit / 200)); /* from near the eyes down to the page */
      gfx_draw(p[2].t, cx - p[2].w * s / 2 + shake, cy - p[2].h * s / 2, p[2].w * s, p[2].h * s, glass(~0u, u * a)); }
    if (hit > 0 && hit < 420) { float u = hit / 420, r = 60 + 420 * ease(u), cx = X + wu - 54 + wo / 2; unsigned c = glass(ACCENT, (1 - u) * a); for (int i = -1; i < 2; i += 2) { gfx_rect(cx + i * r - 2, 443 - r / 6, 4, r / 3, c); gfx_rect(cx - r, 443 + i * r / 6, r * 2, 3, c); } gfx_rect(0, 0, 960, 544, glass(~0u, .28f * (1 - u * 2.4f))); }
    { static const char sub[] = "Dancing in the uma0!"; char b[40]; int m = (int)((t - 2350) / 42), all = sizeof sub - 1; if (m > all) m = all; if (m > 0) { memcpy(b, sub, m); b[m] = 0; float w = tw(26, sub), sx = 480 - w / 2; text(sx, 534, 26, glass(CYAN, a), b); if ((int)t / 200 % 2 && m < all) gfx_rect(sx + tw(26, b) + 3, 514, 10, 22, glass(CYAN, a)); } }
    gfx_end(); if (plat_input(&x, &y)) break;
  }
  for (int i = 0; i < 4; i++) if (p[i].t) gfx_tex_free(p[i].t);
}
int ui_run(void) {
  own_load(O_TITLE, "app0:/title.png"); own_load(O_HORSE, "app0:/horse.png"); own_load(O_BACK, "app0:/back.png"); own_load(O_ICONS, "app0:/icons.png"); own_load(O_PADS, "app0:/pads.png"); recall(1); if (!font_set(FONTS[font_now])) font_now = 0; opening(); rescan(); after_a_game(); int tx, ty;
  for (;;) {
    gfx_begin(); draw_main(); gfx_end(); int k = plat_input(&tx, &ty), old = tab; if (!k) { look_later(); continue; }
    if (k & P_START) { if (menu()) return 0; continue; }
    if (k & P_L) tab = (tab + TABS - 1) % TABS;
    if (k & P_R) tab = (tab + 1) % TABS;
    if (tab != old) { rebuild(0); continue; }
    if (k & P_SELECT) { list_view = !list_view; top = 0; remember(); }
    if (k & P_BACK && find[0]) { find[0] = 0; rebuild(nview ? items[view[sel]].path : 0); continue; }
    if (!nview) continue;
    int step = list_view ? 1 : COLS;
    if (k & P_LEFT) sel -= list_view ? LROWS : 1;
    if (k & P_RIGHT) sel += list_view ? LROWS : 1;
    if (k & P_UP && sel >= step) sel -= step;
    if (k & P_DOWN) { if (sel + step < nview) sel += step; else if (!list_view && sel / COLS < (nview - 1) / COLS) sel = nview - 1; }
    if (sel < 0) sel = 0;
    if (sel >= nview) sel = nview - 1;
    if (k & P_TOUCH) {
      int i = -1; if (tx < CX - 12 && ty >= GY && ty < 506) { if (list_view) i = top + (ty - GY) / LROW; else if ((tx - GX) >= 0 && (tx - GX) / CELL < COLS) i = (top + (ty - GY) / CROW) * COLS + (tx - GX) / CELL; }
      if (i >= 0 && i < nview) { if (i == sel) k |= P_OK; else sel = i; }
    }
    Item *it = &items[view[sel]]; char keep[320]; strcpy(keep, it->path);
    if (k & P_SQ) { it->fav = !it->fav; remember(); if (tab == TAB_FAV) rebuild(0); }
    if (k & P_TRI) { actions(it); look_forget(); rebuild(keep); }
    if (k & P_OK) { start(it); look_forget(); rebuild(keep); }
  }
}
