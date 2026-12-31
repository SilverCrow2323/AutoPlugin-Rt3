#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "bubble.h"
#include "core.h"
#include "plat.h"
#include "setup.h"
void host_root(const char *); extern int fail_after;
static void put(const char *p, const char *s) { char d[200]; strcpy(d, p); *strrchr(d, strchr(d, '/') ? '/' : ':') = 0; if (strchr(p, '/')) io_mkdirs(d); assert(!io_save(p, s, strlen(s))); }
static char *get(const char *p) { int n; return io_load(p, 1 << 20, &n); }
static void config(const char *in, const char *want) { int n, y; char *o = config_add(in, strlen(in), &n, &y); if (!want) { assert(!o); return; } assert(o && !y); if (strcmp(o, want)) { printf("got:\n%s\nwant:\n%s\n", o, want); abort(); } char *p = config_add(o, n, &n, &y); assert(p && y); free(p); free(o); }
static Item *who(const char *title) { for (int i = 0; i < nitems; i++) if (!strcmp(items[i].title, title)) return &items[i]; printf("no %s\n", title); abort(); }
static int stop(const char *f, int64_t a, int64_t b) { (void)f; (void)b; return a > 100000; }
int main(int c, char **v) {
  (void)c; host_root(v[1]);
#define LINE "ur0:tai/umabridge.skprx"
  config("*KERNEL\nur0:tai/a.skprx\n*main\nur0:x\n", "*KERNEL\nur0:tai/a.skprx\n" LINE "\n*main\nur0:x\n");
  config("# c\r\n*KERNEL\r\nur0:tai/a.skprx\r\n\r\n#ur0:tai/off.skprx\r\n*main\r\n", "# c\r\n*KERNEL\r\nur0:tai/a.skprx\r\n" LINE "\r\n\r\n#ur0:tai/off.skprx\r\n*main\r\n");
  config("*main\nur0:x", "*main\nur0:x\n*KERNEL\n" LINE "\n"); config("*KERNEL", "*KERNEL\n" LINE "\n"); config("*KERNEL\nur0:a.skprx", "*KERNEL\nur0:a.skprx\n" LINE "\n");
  config("*KERNEL\nur0:a\n*KERNEL\nur0:b\n", "*KERNEL\nur0:a\n" LINE "\n*KERNEL\nur0:b\n"); config("*kernel \n#" LINE "\nur0:b\n", "*kernel \n#" LINE "\nur0:b\n" LINE "\n");
  config("", 0); config("hello\n", 0);
  /* a write that breaks at any byte of any file: the config is always the old one or the new one */
  static const char old[] = "*KERNEL\nur0:tai/storagemgr.skprx\nur0:tai/nonpdrm.skprx\n*main\nur0:tai/shell.suprx\n", new[] = "*KERNEL\nur0:tai/storagemgr.skprx\nur0:tai/nonpdrm.skprx\n" LINE "\n*main\nur0:tai/shell.suprx\n";
  int64_t z; io_stat(PLUGIN_SRC, &z); int seen[8] = {0};
  for (int f = z - 3; f < z + 260; f++) {
    put("ur0:tai/config.txt", old); fail_after = f; int64_t was; int had = io_stat(PLUGIN_DST, &was); if (had) { int h = io_open(PLUGIN_DST, IO_NEW); fail_after = -1; io_write(h, "x", 1); io_close(h); fail_after = f; }
    int r = setup_install(); fail_after = -1; char *now = get("ur0:tai/config.txt"); assert(now); seen[-r]++;
    if (r == S_OK) { assert(!strcmp(now, new)); assert(setup_installed()); } else { assert(r != S_WRITE); assert(!strcmp(now, old)); }
    free(now);
  }
  printf("config: %d ok, backup failed %d, plugin failed %d, put back %d\n", seen[0], seen[3], seen[4], seen[6]); assert(seen[0] && seen[3] && seen[4] && seen[6]);
  put("ur0:tai/config.txt", old); setenv("BATT", "5", 1); assert(setup_install() == S_BATTERY); unsetenv("BATT"); put("ux0:tai/config.txt", "nonsense"); assert(setup_install() == S_STRANGE); char *k = get("ur0:tai/config.txt"); assert(!strcmp(k, old)); free(k);
  put("ux0:tai/config.txt", old); assert(setup_install() == S_OK && setup_installed() && setup_install() == S_ALREADY); k = get("ux0:tai/config.txt"); assert(!strcmp(k, new)); free(k);
  assert(!setup_proved()); put("ur0:data/umadiver/log-2.txt", "PCSE90001 app: uma0 00000000 PD1\nPCSE90001 app: shared 00000000 PD1\n"); assert(!setup_proved()); setup_works("PCSE90001"); assert(setup_proved());
  assert(setup_installed() && !setup_old()); put(PLUGIN_DST, "SCE old"); assert(!setup_installed() && setup_old()); assert(setup_update() == S_OK && setup_installed() && !setup_old());

  { char id[12], ln[420];
#define L31 "bridge on 0.51 00000000 -\n"
    put("ur0:data/umadiver/log-2.txt", "old\n"); setup_started("PCSE90001"); assert(setup_what(id, ln, 420) == W_DEAD && !strcmp(id, "PCSE90001") && !setup_alive());
    static const struct { const char *t; int w; } c[] = {{"", W_UNSEEN}, {"PCSE90002 app: ux0 00000000 PD0\n", W_UNSEEN}, {"PCSE90001 app: ux0 00000000 PD0\n", W_UX0}, {"PCSE90001 app: uma0 00000000 PD0\n", W_HALF}, {"PCSE90001 app: uma0 80010010 PD0\n", W_BUSY}, {"PCSE90001 app gone 80010002 -\n", W_GONE}, {"PCSE90001 app: uma0 00000000 PD0\nPCSE90001 approve 0 PD0\nPCSE90001 app: shared 00000000 PD0\n", W_SHARED}, {"PCSE90001 app: uma0 00000000 PD0\nPCSE90001 app: uma0 00000000 PD1\n", W_SHARED}};
    for (int i = 0; i < 8; i++) { char all[900]; put("ur0:data/umadiver/log-2.txt", L31 "PCSE90001 app: shared 00000000 PD9\n"); setup_started("PCSE90001"); assert(!setup_told(1) && setup_told(0)); snprintf(all, 900, L31 "PCSE90001 app: shared 00000000 PD9\n%s", c[i].t); put("ur0:data/umadiver/log-2.txt", all); int w = setup_what(id, ln, 420); if (w != c[i].w) printf("%d: %d\n", i, w); assert(w == c[i].w && setup_alive()); }
    char big[9000] = L31; for (int i = 0; i < 200; i++) strcat(big, "PCSE90001 app: ux0 00000000 PD1234\n"); put("ur0:data/umadiver/log-2.txt", big); setup_what(id, ln, 420); int nl = 0; for (char *q = ln; *q; q++) nl += *q == '\n'; assert(nl == 9 && !strncmp(ln, "PCSE", 4)); put("ur0:data/umadiver/last.txt", "-\n"); setup_what(id, ln, 420); nl = 0; for (char *q = ln; *q; q++) nl += *q == '\n'; assert(nl == 9 && !strncmp(ln, "PCSE", 4));
  }
  scan_begin(); while (scan_step()); assert(nitems == 14); int64_t before = tree_size("uma0:");
  assert(who("Copper Sky")->type == T_PSP && who("Moss Kingdom")->type == T_PSP && who("Velvet Circuit")->type == T_PS1 && who("Sand Clock")->type == T_PSP && who("Pixel Forge")->type == T_HB);
  for (int i = 0; i < nitems; i++) if (strcmp(items[i].title, "broken.iso")) for (int q = 0; q < 2; q++) { int n; unsigned char *p = item_picture(&items[i], "ib"[q], &n); assert(p || (q && items[i].kind == K_DIR)); free(p); }
  put("ux0:temp/app/mine.txt", "keep"); Item *it = who("Neon Meridian"); setenv("FREE", "1000", 1); assert(vita_bubble(it, 0, 0) == E_SPACE); unsetenv("FREE"); assert(vita_bubble(it, 0, stop) == E_STOP && !io_stat("ux0:app/PCSE90001", 0) && it->bubble == B_NONE);
  setenv("REFUSE", "1", 1); assert(vita_bubble(it, 0, 0) == E_SYSTEM && (unsigned)last_code == 0x80AA0001 && !io_stat("ux0:app/PCSE90001", 0)); unsetenv("REFUSE");
  assert(!io_stat("ux0:temp/app", 0) && io_stat("ux0:data/umadiver/work/temp-1/app/mine.txt", 0) == 1 && io_stat("ux0:data/umadiver/work/PCSE90001-2/eboot.bin", 0) == 1);
  assert(vita_bubble(it, 0, 0) == OK && !bubble_notes && it->bubble == B_LINK && vita_bubble(it, 0, 0) == E_EXISTS);
  assert(io_stat("ux0:app/PCSE90001/umadiver.txt", 0) == 1 && io_stat("ux0:patch/PCSE90001/umadiver.txt", 0) == 1 && io_stat("ux0:app/PCSE90001/sce_pfs/files.db", 0) == 1 && !io_stat("ux0:app/PCSE90001/data", 0) && !io_stat("ux0:patch/PCSE90001/data", 0));
  assert(io_stat("ux0:user/00/savedata/PCSE90001/save.dat", 0) == 1 && io_stat("ux0:addcont/PCSE90001/DLC1/x.bin", 0) == 1 && io_stat("ux0:license/app/PCSE90001/a.rif", 0) == 1);
  { char m[600]; snprintf(m, 600, "%s/ux0/app/PCSE90001/umadiver.txt", v[1]); if (remove(m)) { perror(m); abort(); } item_refresh(it); assert(it->bubble == B_REAL && bubble_unmarked(it) && !bubble_mark(it) && it->bubble == B_LINK); }
  { Check c; it = who("Neon Meridian"); assert(game_check(it, &c) == V_UNKNOWN && c.pfs && c.same_eboot == 1 && c.same_pfs == 1 && c.licence && c.work && c.patch == 3);
    char q[600]; snprintf(q, 600, "%s/dec0/PCSE90001/eboot.bin", v[1]); FILE *f = fopen(q, "wb"); fwrite("SCE\0game", 1, 8, f); fclose(f); assert(game_check(it, &c) == V_GOOD && c.head == 0x00454353);
    f = fopen(q, "wb"); fwrite("garbage!", 1, 8, f); fclose(f); assert(game_check(it, &c) == V_GAME); f = fopen(q, "wb"); fwrite("SCE\0game", 1, 8, f); fclose(f);
    put("ux0:app/PCSE90001/eboot.bin", "short"); int64_t was = tree_size("ux0:user"); assert(game_check(it, &c) == V_BUBBLE && bubble_again(it, 0) == OK && game_check(it, &c) == V_GOOD && it->bubble == B_LINK && was == tree_size("ux0:user"));
    it = who("Pixel Forge"); assert(bubble_again(it, 0) == E_EXISTS); }
  it = who("Dust Harbour"); assert(vita_bubble(it, 0, 0) == OK); k = get("ux0:user/00/savedata/PCSB90002/save.dat"); assert(!strcmp(k, "NEW")); free(k);
  it = who("Tiny Player"); assert(vita_bubble(it, 0, 0) == OK && !io_stat("ux0:app/HBRW00001/sce_sys/package/work.bin", 0) && io_stat("ux0:app/HBRW00001/sce_sys/package/head.bin", 0) == 1);
  it = who("Pixel Forge"); assert(vita_bubble(it, 1, 0) == OK && it->bubble == B_REAL && !bubble_unmarked(it) && io_stat("ux0:app/HBRW00002/data/big.bin", 0) == 1);
  it = who("Glass Runner"); assert(psp_bubble(it) == OK && !strcmp(it->bubble_id, "PSPEMU001") && psp_bubble(it) == E_EXISTS); it = who("Velvet Circuit"); assert(psp_bubble(it) == OK && !strcmp(it->bubble_id, "PSPEMU002"));
  assert(psp_launch(who("Moss Kingdom")) == OK); int n; unsigned char *b = io_load("ux0:app/RETROLNCR/data/boot.bin", 999, &n); assert(n == 320 && !strcmp((char *)b + 64, "uma0:pspemu/ISO/RPG/Moss Kingdom.cso")); free(b);
  b = io_load("ux0:app/PSPEMU002/sce_sys/param.sfo", 9999, &n); char t[128]; sfo_str(b, n, "TITLE", t, 128); assert(!strcmp(t, "Velvet Circuit")); sfo_str(b, n, "TITLE_ID", t, 128); assert(!strcmp(t, "PSPEMU002")); free(b);
  assert(tree_size("uma0:") == before); puts("all ok"); return 0;
}
