/* What PFS and SceIofilemgr do with a drive below them, on a PC: every game is mounted twice, names are asked in capitals,
 * files are read in pieces by many threads, the card goes away in the middle. The real uma0: is a folder. */
#define _GNU_SOURCE
#include <assert.h>
#include <stdio.h>
#include <string.h>
#include <dirent.h>
#include <fcntl.h>
#include <pthread.h>
#include <stdint.h>
#include <stdlib.h>
#include <strings.h>
#include <sys/stat.h>
#include <unistd.h>
#undef st_atime
#undef st_mtime
#undef st_ctime
#include "../../plugin/drive.c"
#undef bool
static const char *disk; static int nodes, locks, fds, stack, noheap, standby; static SceVfsInfo *added; static SceVfsMount mnt, m_ux0, m_uma0; static SceVfsVnode rootv; static SceVfsMountData dux = {"ux0:"}, duma = {"uma0:"};
static pthread_mutex_t big = PTHREAD_MUTEX_INITIALIZER;
/* --- exFAT: capitals or not is the same */
static int real_path(const char *p, char *out) {
  assert(!strncmp(p, "uma0:", 5)); p += 5; strcpy(out, disk);
  while (*p) { while (*p == '/') p++; char n[256]; int k = 0; while (*p && *p != '/') n[k++] = *p++; n[k] = 0; if (!k) break; DIR *d = opendir(out); if (!d) return -1; struct dirent *e; int ok = 0; while ((e = readdir(d))) if (!strcasecmp(e->d_name, n)) { strcat(out, "/"); strcat(out, e->d_name); ok = 1; break; } closedir(d); if (!ok) return -1; }
  return 0;
}
int ksceIoGetstat(const char *p, SceIoStat *s) { assert(stack); char r[900]; struct stat t; if (real_path(p, r) || stat(r, &t)) return E_NOENT; memset(s, 0, sizeof *s); s->st_mode = S_ISDIR(t.st_mode) ? SCE_S_IFDIR : SCE_S_IFREG; s->st_size = t.st_size; return 0; }
static __thread int playing;
int ksceIoOpen(const char *p, int f, SceMode m) { assert(!playing); assert(stack && f == SCE_O_RDONLY); char r[900]; if (real_path(p, r)) return E_NOENT; int fd = open(r, O_RDONLY); assert(fd >= 0); __sync_fetch_and_add(&fds, 1); return fd; }
static int pread2(SceUID fd, void *b, SceSize n, SceOff at) { assert(stack); if (standby && fd < standby) return (int)0x80010013; return pread(fd, b, n, at); }
int ksceIoPread(SceUID fd, void *b, SceSize n, SceOff at) { assert(!playing); return pread2(fd, b, n, at); }
int ksceIoClose(SceUID fd) { assert(!playing); assert(stack); __sync_fetch_and_sub(&fds, 1); return close(fd); }
static DIR *dd[8]; SceUID ksceIoDopen(const char *p) { char r[900]; if (real_path(p, r)) return E_NOENT; for (int i = 0; i < 8; i++) if (!dd[i]) { dd[i] = opendir(r); fds++; return i; } abort(); }
int ksceIoDread(SceUID fd, SceIoDirent *d) { struct dirent *e; do e = readdir(dd[fd]); while (e && e->d_name[0] == '.'); assert(!playing); if (!e) return 0; memset(d, 0, sizeof *d); strcpy(d->d_name, e->d_name); { struct stat t; fstatat(dirfd(dd[fd]), e->d_name, &t, 0); d->d_stat.st_size = t.st_size; } d->d_stat.st_mode = e->d_type == DT_DIR ? SCE_S_IFDIR : SCE_S_IFREG; return 1; }
int ksceIoDclose(SceUID fd) { closedir(dd[fd]); dd[fd] = 0; fds--; return 0; }
int ksceKernelRunWithStack(SceSize n, int (*f)(void *), void *a) { __sync_fetch_and_add(&stack, 1); int r = f(a); __sync_fetch_and_sub(&stack, 1); return r; }
SceUID ksceKernelCreateHeap(const char *n, SceSize s, SceKernelHeapCreateOpt *o) { return 7; } int ksceKernelDeleteHeap(SceUID u) { return 0; }
void *ksceKernelAllocHeapMemory(SceUID u, SceSize n) { if (noheap) return 0; __sync_fetch_and_add(&nodes, 1); return malloc(n); } int ksceKernelFreeHeapMemory(SceUID u, void *p) { assert(p); __sync_fetch_and_sub(&nodes, 1); free(p); return 0; }
static int bad, noqueue; /* while a game reads, the usual functions are forbidden: they would wait for themselves */ static SceUID v_open(SceVfsOpenArgs *a) { noqueue++; int q = playing; playing = 0; int r = ksceIoOpen(a->filename, a->flags, a->mode); playing = q; return r; } static SceSSize v_pread(SceVfsPreadArgs *a) { int r = pread2(a->fd, a->data, a->size, a->offset); if (bad && r > 0) *(char *)a->data ^= 1; return r; } static int v_close(SceVfsCloseArgs *a) { __sync_fetch_and_sub(&fds, 1); return close(a->fd); }
static int list(SceIoMount *l, SceSize n, SceSize *c) { memset(l, 0, sizeof *l * 3); l[0].mnt = &m_ux0; strcpy(l[0].assign_name, "ux0:"); l[2].mnt = &m_uma0; strcpy(l[2].assign_name, "uma0:"); *c = 3; return 0; }
static int nolist; int module_get_export_func(SceUID p, const char *m, uint32_t l, uint32_t f, uintptr_t *o) { if (nolist) return -1; *o = f == NID_OPEN ? (uintptr_t)v_open : f == NID_PREAD ? (uintptr_t)v_pread : f == NID_CLOSE ? (uintptr_t)v_close : (uintptr_t)list; return 0; }
/* --- the system */
int vfsLockVnode(SceVfsVnode *v) { assert(!v->vdlock.recursive_count); v->vdlock.recursive_count = 1; __sync_fetch_and_add(&locks, 1); return 0; } int vfsUnlockVnode(SceVfsVnode *v) { assert(v->vdlock.recursive_count == 1); v->vdlock.recursive_count = 0; __sync_fetch_and_sub(&locks, 1); return 0; }
static int full; int vfsGetNewVnode(SceVfsMount *m, SceVopTable *o, int u, SceVfsVnode **v) { assert(m == &mnt && o == &files); if (full) return -9; *v = calloc(1, sizeof **v); (*v)->core.ops = o; return 0; } int vfsFreeVnode(SceVfsVnode *v) { free(v); return 0; }
int ksceVfsAddVfs(SceVfsInfo *i) { assert(!added && strlen(i->vfs_name) + 1 == i->vfs_name_len); added = i; SceVfsOpInitArgs a = {i}; return i->vfs_ops->vfs_init(&a); }
static int refuse; int vfsMount(SceVfsMountParam *p) { if (refuse) return -5; assert(added && !strcmp(p->vfs_name, added->vfs_name)); mnt.opt = p->opt; mnt.mnt_vfs_inf = added; SceVfsOpMountArgs a = {&mnt}; assert(!added->vfs_ops->vfs_mount(&a)); SceVfsOpSetRootArgs r = {&mnt, 0, &rootv}; return added->vfs_ops->vfs_set_root(&r); }
/* --- like a path that is opened: every piece decoded, looked up, unlocked */
static int walk(const char *path, SceVfsVnode **out) {
  assert(!strncmp(path, DRIVE_NAME, 5)); path += 5; SceVfsVnode *at = &rootv;
  for (;;) {
    while (*path == '/') path++; if (!*path) break;
    char name[256]; const char *a, *b; SceSize len; SceVfsOpDecodePathElemArgs d = {&mnt, path, &a, &b, name, 256, &len}; int r = mnt.mnt_vfs_inf->vfs_ops->vfs_decode_path_elem(&d); assert(!r && a == path && strlen(name) == len); path = b;
    SceVfsPath p = {name, len, name}; SceVfsVnode *v; SceVopLookupArgs l = {at, &v, &p, 0}; r = files.vop_lookup(&l); if (r) { *out = at; return r; } assert(v->core.ref_count == 1 && v->core.dd == at); vfsUnlockVnode(v); at = v;
  }
  *out = at; return 0;
}
static void drop(SceVfsVnode *v) { while (v && v != &rootv) { SceVfsVnode *up = v->core.dd; SceVopInactiveArgs a = {v}; files.vop_inactive(&a); assert(!v->core.node_data); free(v); v = up; } }
static void same(const char *drive, const char *name, const char *on_disk) {
  char p[600]; SceVfsVnode *v; snprintf(p, 600, "%s/%s", drive, name); int r = walk(p, &v); assert(!r); snprintf(p, 600, "%s/%s", disk, on_disk); FILE *f = fopen(p, "rb"); assert(f); struct stat s; fstat(fileno(f), &s); assert(v->core.size == (SceUInt64)s.st_size && v->core.type == SCE_VNODE_TYPE_REG);
  SceVfsFile fi; memset(&fi, 0, sizeof fi); SceVopOpenArgs o = {v, 0, SCE_O_RDONLY, &fi}; assert(!files.vop_open(&o)); unsigned char a[70000], b[70000]; SceIoStat st; SceVopFgetstatArgs fs = {v, &fi, &st}; files.vop_fgetstat(&fs); assert(st.st_size == s.st_size && SCE_S_ISREG(st.st_mode));
  for (int i = 0; i < 60; i++) { SceOff at = rand() % (s.st_size + 200); int n = rand() % 70000; SceVopPreadArgs pr = {v, &fi, a, n, at}; int g = files.vop_pread(&pr), w = pread(fileno(f), b, n, at); assert(g == w && (g <= 0 || !memcmp(a, b, g))); assert(!fi.position); }
  long tot = 0; for (;;) { SceVopReadArgs rd = {v, &fi, a, 4096 + rand() % 60000}; int g = files.vop_read(&rd); assert(g >= 0); if (!g) break; assert((int)fread(b, 1, g, f) == g && !memcmp(a, b, g)); tot += g; } assert(tot == s.st_size);
  SceVopLseekArgs sk = {v, &fi, -3, SCE_SEEK_END}; assert(files.vop_lseek(&sk) == s.st_size - 3); sk.offset = -s.st_size; sk.whence = SCE_SEEK_CUR; assert(files.vop_lseek(&sk) == E_INVAL);
  /* without an open file, as PFS may do */ SceVopPreadArgs pr = {v, 0, a, 100, 5}; assert(files.vop_pread(&pr) == pread(fileno(f), b, 100, 5) && !memcmp(a, b, 100));
  SceVopCloseArgs c = {v, &fi}; files.vop_close(&c); files.vop_close(&c); fclose(f); drop(v);
}
static char d1[48], d2[48]; static void *worker(void *x) { playing = 1; for (int i = 0; i < 15; i++) { same(d1, "media/日本.DAT", "app/PCSB01075/Media/日本.dat"); same(d2, "eboot.bin", "app/PCSB01075/eboot.bin"); } return 0; }
int main(int c, char **v) {
  disk = v[1]; m_ux0.opt = 0x202; m_ux0.mnt_data = &dux; m_uma0.opt = 0x501; m_uma0.mnt_data = &duma; Kinds k; SceVfsVnode *a, *b;
  drive_kinds(&k); assert(k.ux0 == 0x202 && k.uma0 == 0x501); nolist = 1; drive_kinds(&k); assert(k.ux0 == -1 && k.uma0 == -1); nolist = 0; assert(!nodes);
  refuse = 1; assert(drive_ready(0x202) == -5 && !drive_made()); refuse = 0; added = 0; assert(!drive_ready(0x202) && drive_made() && mnt.opt == 0x202 && !drive_ready(0x202));
  assert(drive_path("uma0:/app/PCSB01075", d1, 48) > 0 && drive_path("uma0:/app/PCSB01075", d2, 48) > 0); puts(d1); assert(!strcmp(d1, "umo0:/M1/app/PCSB01075") && !strcmp(d2, "umo0:/M2/app/PCSB01075")); char s[8]; assert(drive_path("uma0:/app/PCSB01075", s, 8) == -1);
  assert(walk(d1, &a) == E_NOENT); drop(a); /* nothing is there before its list */
  bad = 1; assert(!drive_direct("uma0:/app/PCSB01075/sce_sys/param.sfo") && !io_open); bad = 0; nolist = 1; assert(!drive_direct("uma0:/app/PCSB01075/sce_sys/param.sfo")); nolist = 0; assert(drive_direct("uma0:/app/PCSB01075/sce_sys/param.sfo") && drive_direct("x") && noqueue && !fds);
  noheap = 1; assert(drive_list("uma0:/app/PCSB01075") == E_NOMEM); noheap = 0; assert(drive_list("uma0:/app/NOTHING00") == E_NOENT && !nodes);
  int many = drive_list("uma0:/app/PCSB01075"); printf("%d files\n", many); assert(many == atoi(v[2]) && drive_list("uma0:/app/PCSB01075") == many); assert(drive_list("uma0:/patch/PCSB01075") == 1); int kept = nodes; playing = 1;
  assert(!walk("umo0:/M3/PATCH/PCSB01075/eboot.bin", &a)); drop(a); assert(walk("umo0:/M3/patch/PCSB01075/Media", &a) == E_NOENT); drop(a);
  assert(!walk(d1, &a) && !walk(d2, &b) && a != b && a->core.dd->core.dd != b->core.dd->core.dd && a->core.type == SCE_VNODE_TYPE_DIR); drop(a); drop(b);
  assert(walk("umo0:/app/PCSB01075", &a) == E_NOENT && a == &rootv); assert(walk("umo0:/M1/app/PCSB01075/nothing", &a) == E_NOENT); drop(a);
  SceIoDevInfo in; SceVfsOpDevctlArg da = {&mnt, 0, 0x3001, 0, 0, &in, 0x18}; assert(!added->vfs_ops->vfs_devctl(&da) && in.max_size > 0); da.buf_len = 4; assert(added->vfs_ops->vfs_devctl(&da) == E_INVAL);
  same(d1, "EBOOT.BIN", "app/PCSB01075/eboot.bin"); same(d2, "sce_sys/param.sfo", "app/PCSB01075/sce_sys/param.sfo");
  { SceVfsVnode *x; char p[60]; snprintf(p, 60, "%s/Media", d1); assert(!walk(p, &x)); SceVfsFile f; memset(&f, 0, sizeof f); SceVopOpenArgs o = {x, 0, 1, &f}; assert(files.vop_open(&o) == E_ISDIR); SceVopDopenAgrs dop = {x, 0, &f}; assert(!files.vop_dopen(&dop)); SceIoDirent e; SceVopDreadArgs dr = {x, &f, &e}; int n = 0; while (files.vop_dread(&dr) == 1) { assert(SCE_S_ISREG(e.d_stat.st_mode)); n++; } assert(n == 1 && !strcmp(e.d_name, "日本.dat") && e.d_stat.st_size == 777777); SceVopDcloseArgs dc = {x, &f}; files.vop_dclose(&dc); drop(x);
    snprintf(p, 60, "%s/eboot.bin", d1); assert(!walk(p, &x)); o.vp = x; o.flags = SCE_O_RDWR; assert(files.vop_open(&o) == E_ROFS); /* standby in the middle of a file */ o.flags = 1; assert(!files.vop_open(&o)); int stale = (int)f.fd - 1; int filler[32], nf = 0, hold = open("/dev/null", O_RDONLY); assert(hold >= 0); while (hold <= stale) { assert(nf < 32); filler[nf++] = hold; hold = open("/dev/null", O_RDONLY); assert(hold >= 0); } standby = stale + 1; char q[16], w[16]; SceVopPreadArgs pr = {x, &f, q, 16, 32}; int g = files.vop_pread(&pr); assert(hold > stale && g == 16); int h = open(p, O_RDONLY); (void)h; standby = 0; pr.buf = w; files.vop_pread(&pr); assert(!memcmp(q, w, 16)); close(hold); for (int i = 0; i < nf; i++) close(filler[i]); SceVopCloseArgs cl = {x, &f}; files.vop_close(&cl); drop(x);
    noheap = 1; assert(walk(d1, &x) == E_NOMEM); noheap = 0; full = 1; assert(walk(d1, &x) == -9); full = 0; }
  char longest[900]; memset(longest, 'a', 899); longest[899] = 0; SceVfsVnode *r; assert(!walk("umo0:/M5", &r)); SceVfsPath lp = {longest, 890, longest}; SceVopLookupArgs la = {r, &a, &lp, 0}; assert(files.vop_lookup(&la) == E_LONG); drop(r);
  assert(nodes == kept && !locks && !fds); pthread_t t[6]; for (int i = 0; i < 6; i++) pthread_create(&t[i], 0, worker, 0); for (int i = 0; i < 6; i++) pthread_join(t[i], 0);
  assert(nodes == kept && !locks && !fds); drive_drop("uma0:/app/PCSB01075"); assert(nodes == kept); drive_drop("uma0:/app/PCSB01075"); drive_drop("uma0:/patch/PCSB01075"); drive_drop("uma0:/patch/PCSB01075"); assert(!nodes); assert(walk(d1, &a) == E_NOENT); drop(a); Said q; drive_said(&q); printf("%u files %u reads %u KB %u errors %s\n", q.opens, q.reads, q.kb, q.errors, q.name); assert(q.opens && q.reads && q.kb && !q.errors); drive_said(&q); assert(!q.opens); puts("drive ok"); }
