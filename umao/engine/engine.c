/* UMAO! without its pages: the same sources, asked through files by AUTOPLUGIN Rt:3, whose pages are in Lua.
 *   ask.txt     "ask" and a number, name, one argument for each line, END
 *   answer.txt  number, result, more lines, END
 *   now.txt     while it works: number, done, all, file, END
 *   stop.txt    "stop" and the number of the work to stop
 * GPL-3.0 */
#include "engine.h"
#include "bubble.h"
#include "core.h"
#include "plat.h"
#include "setup.h"
#define HOME "ux0:data/AUTOPLUGRT/uma0"
static char arg[6][400]; static int narg; static long long now_n; static unsigned drawn;
static char out[6000]; static int nout;
#define SAY(...) do { int k_ = snprintf(out + nout, sizeof out - nout, __VA_ARGS__); nout += k_; if (nout > (int)sizeof out - 1) nout = sizeof out - 1; } while (0)

static void put(const char *name, const char *text, int n) { char p[80]; snprintf(p, sizeof p, HOME "/%s", name); io_save(p, text, n); }
static void tell_now(const char *file, int64_t a, int64_t b) { char t[500]; int n = snprintf(t, sizeof t, "%lld\n%lld\n%lld\n%.200s\nEND\n", now_n, (long long)a, (long long)b, file); put("now.txt", t, n); }
static int progress(const char *file, int64_t a, int64_t b) {
  int n, stop = 0; if (a < b && plat_now() - drawn < 200) return 0;
  drawn = plat_now(); tell_now(file, a, b); char *s = io_load(HOME "/stop.txt", 64, &n); if (s) { char id[12]; long long x = 0; /* "stop 12" */ stop = sscanf(s, "%9s %lld", id, &x) == 2 && x == now_n; free(s); }
  return stop;
}
static Item *item(const char *path) { for (int i = 0; i < nitems; i++) if (!strcmp(items[i].path, path)) return &items[i]; return 0; }

static int scan(void) {
  scan_begin(); while (scan_step()) progress("", scan_done, scan_total);
  int room = 64 + nitems * 640, n = 0; char *b = malloc(room); if (!b) return E_WRITE;
  for (int i = 0; i < nitems; i++) { const Item *t = &items[i]; n += snprintf(b + n, room - n, "%d\t%d\t%d\t%s\t%s\t%s\t%lld\t%s\t%s\n", t->type, t->kind, t->bubble, t->bubble_id, t->id, t->ver, (long long)t->size, t->path, t->title); }
  n += snprintf(b + n, room - n, "END\n"); int r = io_save(HOME "/list.txt", b, n); free(b); return r ? E_WRITE : nitems;
}
static int picture(const Item *it, const char *to) { int n; unsigned char *b = item_picture(it, 'i', &n); if (!b) return E_READ; int r = io_save(to, b, n); free(b); return r ? E_WRITE : OK; }
static int check(const Item *it, int quick) {
  Check c; int v = (quick ? game_look : game_check)(it, &c);
  SAY("pfs %d\nmount %d\nraw %d\nhead %d\nsame_eboot %d\nsame_pfs %d\nsame_sfo %d\nlicence %d\nwork %d\nsame_licence %d\npatch %d\nrepatch %d\n", c.pfs, c.mount, c.raw, c.head, c.same_eboot, c.same_pfs, c.same_sfo, c.licence, c.work, c.same_licence, c.patch, c.repatch);
  return v;
}
static int is(const char *s) { return !strcmp(arg[0], s); }
static int work(void) {
  int r = E_READ, n; int64_t z; Item *it = narg > 1 ? item(arg[1]) : 0; drawn = plat_now() - 1000; last_code = 0;
  if (is("state")) {
    const char *l = psp_launcher();
    SAY("bridge %d\nold %d\nalive %d\nup %u\npsp %d\nlauncher %s\nway %d\nproved %d\n", plat_bridge(), plat_bridge_old(), setup_alive(), plat_up(), psp_ready(), l ? l : "-", setup_way(), setup_proved()); return OK;
  }
  if (is("scan")) return scan();
  if (is("way")) return setup_way_set(arg[1][0] == '2' ? 2 : 1);
  if (is("on")) { r = plat_bridge_load(arg[1]); SAY("bridge %d\nalive %d\n", plat_bridge(), setup_alive()); return r; }
  if (is("started")) { setup_started(arg[1]); return OK; }
  if (is("works")) { setup_works(arg[1]); return OK; }
  if (is("told")) return setup_told(arg[1][0] == '1');
  if (is("what")) { char id[12], log[1200]; r = setup_what(id, log, sizeof log); SAY("id %s\n", id[0] ? id : "-"); SAY("log\n%s", log); return r; }
  if (!it) return E_READ;
  if (is("look") || is("check")) return check(it, is("look"));
  if (is("size")) { vita_stub_size(it, arg[2][0] == '1', &z); SAY("size %lld\nfree %lld\n", (long long)z, (long long)io_free("ux0:")); return OK; }
  if (is("picture")) return picture(it, arg[2]);
  if (is("bubble")) { r = it->kind == K_DIR ? vita_bubble(it, arg[2][0] == '1', progress) : psp_bubble(it); n = it->kind == K_DIR && !r ? bubble_notes : 0; SAY("note %d\n", n); }
  else if (is("again")) r = bubble_again(it, progress);
  else if (is("mark")) r = bubble_mark(it);
  else if (is("unmarked")) return bubble_unmarked(it);
  else if (is("launch")) r = psp_launch(it); /* only boot.bin: the program itself is closed by who asked */
  else if (is("refresh")) { item_refresh(it); r = OK; }
  SAY("code %08X\nbubble %d\nbubble_id %s\n", (unsigned)last_code, it->bubble, it->bubble_id[0] ? it->bubble_id : "-"); return r;
}
/* 1 when there was something to do */
int engine_turn(void) {
  static long long last = -1; int n; char id[12] = "", *b = io_load(HOME "/ask.txt", 4000, &n); long long k = -1; if (!b) return 0;
  if (n < 5 || strcmp(b + n - 4, "END\n") || sscanf(b, "%9s %lld", id, &k) != 2 || k == last) { free(b); return 0; } /* "ask 12" */
  last = now_n = k; narg = 0; memset(arg, 0, sizeof arg);
  char *p = strchr(b, '\n'); while (p && narg < 6) { p++; char *e = strchr(p, '\n'); if (!e) break; *e = 0; if (!strcmp(p, "END")) break; snprintf(arg[narg++], sizeof arg[0], "%s", p); p = e; }
  free(b); nout = 0; int r = work(); char *t = malloc(sizeof out + 100); if (!t) return 1;
  n = snprintf(t, sizeof out + 100, "%lld\n%d\n%s\nEND\n", k, r, out); if (!nout) n = snprintf(t, 100, "%lld\n%d\nEND\n", k, r);
  put("answer.txt", t, n); free(t); return 1;
}
void engine_hello(void) { io_mkdirs(HOME); put("engine.txt", "1\n", 2); }
