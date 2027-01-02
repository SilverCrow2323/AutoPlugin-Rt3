/* UMAO! bridge - umo0:, a drive that only reads, made of what is on uma0:.
 *
 * An encrypted game is mounted from uma0: without errors, and still it closes with C1-2758-2. The same game starts when
 * its files come from a drive that is not one of the console's own (app0stream). So games are not given uma0:, but this
 * drive, and every read is done on uma0:.
 *
 * A read of the game may be carried out by the system's own thread for that storage: asking uma0: in the usual way from
 * there could wait for itself. So names and sizes are read before the mount, and files are read with the functions that
 * do not go through the queue.
 *
 * PFS covers the folder it mounts and does not take it twice, while a game is mounted twice. Below the root there is
 * a folder M<number> for every mount, and all of them are uma0:. So each one is another folder for the system.
 *
 * That a drive below PFS works, and what it has to answer were found by shoui520 (app0stream,
 * where the files come from a PC). This is a separate implementation. GPL-3.0 */
#include <psp2kern/kernel/sysmem.h>
#include <psp2kern/kernel/threadmgr.h>
#include <psp2kern/kernel/iofilemgr.h>
#include <psp2kern/vfs.h>
#include <taihen.h>
#include <stdio.h>
#include <string.h>
#include "drive.h"

#define E_NOENT   ((int)0x80010002)
#define E_NOMEM   ((int)0x8001000C)
#define E_BUSY    ((int)0x80010010)
#define E_EXIST   ((int)0x80010011)
#define E_NOTDIR  ((int)0x80010014)
#define E_ISDIR   ((int)0x80010015)
#define E_INVAL   ((int)0x80010016)
#define E_ROFS    ((int)0x8001001E)
#define E_NOSUP   ((int)0x80010030)
#define E_LONG    ((int)0x8001005B)
#define FS_NAME   "umao_uma0"
#define LONGEST   400
#define EVERYBODY 0x186 /* who may read: every program */
#define A_DIR     0x10
#define A_FILE    0x20
#define MOST      12000 /* files of one game */
#define LISTS     4
#define NID_MNTLIST 0xC20C621C /* vfsGetMntList */
#define NID_OPEN    0x0E518FA9 /* vfsOpen */
#define NID_PREAD   0x0B54F9E0 /* vfsPread */
#define NID_CLOSE   0x1AE14011 /* vfsClose */
#define LIB_IO      0x40FD29C7 /* SceIofilemgrForDriver */

int module_get_export_func(SceUID pid, const char *modname, uint32_t libnid, uint32_t funcnid, uintptr_t *func);

typedef struct { SceIoStat st; SceUInt64 id; int dir, len; char path[]; } Node; /* path on uma0; the root has none */
/* what there is in the folder of a game */
typedef struct One { struct One *next; SceUInt64 id, in; SceOff size; SceDateTime time; int dir; char name[]; } One;
typedef struct { char target[32]; int users, many; One *first; } List;
typedef struct { One *at; SceUInt64 in; } Reading;

static Node root;
static SceUID heap = -1;
static int made, turn;
static List lists[LISTS];
static SceUID (*io_open)(SceVfsOpenArgs *); static SceSSize (*io_pread)(SceVfsPreadArgs *); static int (*io_close)(SceVfsCloseArgs *); /* all three or none */
static Said said;
static int said_guard;
static void said_enter(void) { while (__sync_lock_test_and_set(&said_guard, 1)) {} }
static void said_leave(void) { __sync_lock_release(&said_guard); }

/* ---- on uma0. The system lends 8 KB of stack to who reads, and PFS has used some: these take their own */
typedef struct { int what, fd, size, res; const char *path; void *p; SceOff at; } Job;
enum { J_OPEN, J_READ, J_CLOSE };
static int job_do(void *arg) {
  Job *j = arg;
  if (j->what == J_OPEN) { SceVfsOpenArgs a = {j->path, SCE_O_RDONLY, 0}; j->res = io_open ? io_open(&a) : ksceIoOpen(j->path, SCE_O_RDONLY, 0); }
  else if (j->what == J_READ) { SceVfsPreadArgs a = {j->fd, j->p, j->size, 0, j->at}; j->res = io_open ? io_pread(&a) : ksceIoPread(j->fd, j->p, j->size, j->at); }
  else { SceVfsCloseArgs a = {j->fd}; j->res = io_open ? io_close(&a) : ksceIoClose(j->fd); }
  return 0;
}
static int job(int what, const char *path, int fd, void *p, int size, SceOff at) {
  Job j = {what, fd, size, E_NOMEM, path, p, at};
  int r = ksceKernelRunWithStack(0x3000, job_do, &j);
  return r < 0 ? r : j.res;
}
static void wrong(const Node *n, int code) { /* only remembered: the log is written elsewhere */
  int k = n->len > (int)sizeof(said.name) - 1 ? n->len - (int)sizeof(said.name) + 1 : 0;
  said_enter(); said.errors++; said.last = code; memcpy(said.name, n->path + k, n->len - k + 1); said_leave();
}
static void opened(const Node *n) { /* the last one that went well is worth knowing too */
  int k = n->len > (int)sizeof(said.name) - 1 ? n->len - (int)sizeof(said.name) + 1 : 0;
  said_enter(); said.opens++; if (!said.errors) memcpy(said.name, n->path + k, n->len - k + 1); said_leave();
}
void drive_said(Said *s) { if (!s) return; said_enter(); *s = said; memset(&said, 0, sizeof(said)); said_leave(); }

/* ---- the lists */
#define SEED 14695981039346656037ULL
static SceUInt64 mark(SceUInt64 id, const char *s, int len) { for (int i = 0; i < len; i++) id = (id ^ (unsigned char)s[i]) * 1099511628211ULL; return id; }
static SceUInt64 below(SceUInt64 in, const char *name) { char t[256]; int used, n = name_plain(name, t, sizeof(t), &used); return mark(mark(in, "/", 1), t, n < 255 ? n : 255); }
typedef struct { List *l; char path[LONGEST + 1]; SceIoDirent e; int res; } Walk;
static int add(List *l, SceUInt64 in, const char *name, const SceIoStat *st) {
  int n = strlen(name); One *o;
  if (l->many >= MOST) return E_NOMEM;
  if (!(o = ksceKernelAllocHeapMemory(heap, sizeof(*o) + n + 1))) return E_NOMEM;
  o->in = in; o->id = below(in, name); o->dir = SCE_S_ISDIR(st->st_mode) != 0; o->size = o->dir ? 0 : st->st_size; o->time = st->st_mtime; memcpy(o->name, name, n + 1);
  o->next = l->first; l->first = o; l->many++; return o->dir;
}
static void walk_in(Walk *w, int len, SceUInt64 in, int deep) {
  int r, dir, fd = ksceIoDopen(w->path);
  if (fd < 0) { w->res = fd; return; }
  while (w->res >= 0 && (r = ksceIoDread(fd, &w->e)) != 0) {
    if (r < 0) { w->res = r; break; }
    int n = 0; while (n < (int)sizeof(w->e.d_name) - 1 && w->e.d_name[n]) n++;
    if (!n || (w->e.d_name[0] == '.' && (n == 1 || (n == 2 && w->e.d_name[1] == '.')))) continue;
    if ((dir = add(w->l, in, w->e.d_name, &w->e.d_stat)) < 0) { w->res = dir; break; }
    if (!dir) continue;
    if (deep >= 16 || len + 1 + n > LONGEST) { w->res = E_LONG; break; }
    w->path[len] = '/'; memcpy(w->path + len + 1, w->e.d_name, n + 1);
    walk_in(w, len + 1 + n, w->l->first->id, deep + 1); w->path[len] = 0;
  }
  ksceIoDclose(fd);
}
static SceUInt64 id_of(const char *target) { /* the same that node_new comes to, piece by piece */
  SceUInt64 id = mark(SEED, "uma0:", 5); const char *p = target + 6;
  while (*p) { char t[32]; int k = 0; while (p[k] && p[k] != '/' && k < 31) { t[k] = p[k]; k++; } t[k] = 0; id = below(id, t); p += k; if (*p == '/') p++; }
  return id;
}
static int walk_do(void *arg) { Walk *w = arg; walk_in(w, strlen(w->path), id_of(w->path), 0); return 0; }
static void empty(List *l) { while (l->first) { One *o = l->first; l->first = o->next; ksceKernelFreeHeapMemory(heap, o); } memset(l, 0, sizeof(*l)); }
static List *list_of(const char *target) { for (int i = 0; i < LISTS; i++) if (lists[i].users && !strcmp(lists[i].target, target)) return &lists[i]; return NULL; }
/* called by who holds the lock of the plugin */
int drive_list(const char *target) { /* uma0:/app/ID. The files there are, or an error */
  List *l = list_of(target);
  if (l) { l->users++; return l->many; }
  for (int i = 0; i < LISTS && !l; i++) if (!lists[i].users) l = &lists[i];
  if (!l) return E_BUSY;
  Walk *w = ksceKernelAllocHeapMemory(heap, sizeof(*w));
  if (!w) return E_NOMEM;
  memset(w, 0, sizeof(*w)); w->l = l; strncpy(w->path, target, LONGEST); strncpy(l->target, target, sizeof(l->target) - 1);
  int r = ksceKernelRunWithStack(0x4000, walk_do, w); if (r >= 0) r = w->res;
  ksceKernelFreeHeapMemory(heap, w);
  if (r < 0) { empty(l); return r; }
  l->users = 1; return l->many;
}
void drive_drop(const char *target) { List *l = list_of(target); if (l && !--l->users) empty(l); }

/* ---- the drive */
static int fs_mount(SceVfsOpMountArgs *a) { root.dir = 1; a->mnt->data = &root; a->mnt->available_entry_num = 0x40; return 0; }
static int fs_umount(SceVfsOpUmountArgs *a) { (void)a; return E_BUSY; } /* it stays until the console is turned off */
static int fs_nothing_sync(SceVfsOpSyncArgs *a) { (void)a; return 0; }
static int fs_nothing_init(SceVfsOpInitArgs *a) { (void)a; return 0; }
static int fs_nothing_fini(SceVfsOpFiniArgs *a) { (void)a; return 0; }
static int fs_root(SceVfsOpSetRootArgs *a) {
  SceVfsVnode *v = a->vp;
  vfsLockVnode(v);
  v->core.node_data = &root; v->core.mnt = a->mnt; v->core.dd = NULL;
  v->core.type = SCE_VNODE_TYPE_ROOTDIR; v->core.state = SCE_VNODE_STATE_ACTIVE;
  v->core.acl_data[0] = A_DIR; v->core.acl_data[1] = 0; v->core.fid[0] = v->core.fid[1] = 0; v->core.size = 0;
  vfsUnlockVnode(v);
  return 0;
}
static int fs_devctl(SceVfsOpDevctlArg *a) { /* PFS asks how big it is, and does not mount without an answer */
  SceIoDevInfo *i = a->buf;
  if (a->cmd != 0x3001) return E_NOSUP;
  if (!i || (a->buf_len != 0x18 && a->buf_len != 0x28)) return E_INVAL;
  memset(i, 0, a->buf_len); i->max_size = 1ULL << 40; i->cluster_size = 0x8000;
  return 0;
}
static int fs_name(SceVfsOpDecodePathElemArgs *a) {
  int used, n;
  *a->decode_len = 0;
  if (!a->path || !a->buf || !a->buf_len) return E_INVAL;
  n = name_plain(a->path, a->buf, a->buf_len, &used);
  if (n >= (int)a->buf_len) return E_LONG;
  *a->path2 = a->path; *a->path3 = a->path + used; *a->decode_len = n;
  return 0;
}

/* ---- files and folders */
static int node_new(const Node *in, const char *name, int len, Node **out) {
  int top = in == &root, drive = !top && in->len == 5, head = top ? 0 : in->len + !drive; SceUInt64 id = 0; const One *o = NULL; char t[256];
  Node *n;
  if (len <= 0) return E_NOENT;
  if (len > 255) return E_LONG;
  if (top && name_number(name, len) < 0) return E_NOENT;
  for (int i = 0; i < len; i++) if (!name[i] || name[i] == '/') return E_NOENT;
  if (top) len = 5;
  if (head + len > LONGEST) return E_LONG;
  if (!top) { /* app and patch, the game below them, then what is in the list */
    memcpy(t, name, len); t[len] = 0; id = drive ? below(mark(SEED, "uma0:", 5), t) : below(in->id, t);
    int known = 0;
    for (int i = 0; i < LISTS && !known; i++) if (lists[i].users) {
      const char *g = lists[i].target + 6; int k = 0; while (g[k] && g[k] != '/') k++;
      char up[32]; memcpy(up, g, k); up[k] = 0; SceUInt64 one = below(mark(SEED, "uma0:", 5), up), two = below(one, g + k + 1);
      if (id == one || id == two) { known = 1; break; }
      for (o = lists[i].first; o && o->id != id; o = o->next) ;
      if (o) known = 1;
    }
    if (!known) return E_NOENT;
  }
  if (!(n = ksceKernelAllocHeapMemory(heap, sizeof(*n) + head + len + 1))) return E_NOMEM;
  memset(n, 0, sizeof(*n)); n->len = head + len; n->id = id; n->dir = !o || o->dir;
  if (top) { memcpy(n->path, "uma0:", 6); *out = n; return 0; }
  if (o) { n->st.st_size = o->size; n->st.st_mtime = n->st.st_ctime = n->st.st_atime = o->time; }
  memcpy(n->path, in->path, in->len); if (!drive) n->path[in->len] = '/';
  memcpy(n->path + head, name, len); n->path[n->len] = 0;
  *out = n; return 0;
}
static void stat_of(const Node *n, SceIoStat *st) {
  memset(st, 0, sizeof(*st));
  st->st_mode = (n->dir ? SCE_S_IFDIR : SCE_S_IFREG) | EVERYBODY; st->st_attr = n->dir ? A_DIR : A_FILE; st->st_size = n->dir ? 0 : n->st.st_size;
  st->st_ctime = n->st.st_ctime; st->st_atime = n->st.st_atime; st->st_mtime = n->st.st_mtime;
}
static int f_lookup(SceVopLookupArgs *a) {
  const Node *in = a->dvp->core.node_data; Node *n; SceVfsVnode *v = NULL; int r;
  if (!in || !in->dir) return E_NOTDIR;
  if ((r = node_new(in, a->path->name, a->path->name_length, &n)) < 0) return r;
  if ((r = vfsGetNewVnode(a->dvp->core.mnt, (SceVopTable *)a->dvp->core.mnt->mnt_vfs_inf->default_vops, 0, &v)) < 0) { ksceKernelFreeHeapMemory(heap, n); return r; }
  if ((r = vfsLockVnode(v)) < 0) { vfsFreeVnode(v); ksceKernelFreeHeapMemory(heap, n); return r; }
  /* it is given back locked, with one user */
  SceUInt64 id = n->id;
  v->core.node_data = n; v->core.mnt = a->dvp->core.mnt; v->core.dd = a->dvp; v->core.state = SCE_VNODE_STATE_ACTIVE;
  v->core.type = n->dir ? SCE_VNODE_TYPE_DIR : SCE_VNODE_TYPE_REG; v->core.size = n->dir ? 0 : n->st.st_size;
  v->core.acl_data[0] = n->dir ? A_DIR : A_FILE; v->core.acl_data[1] = 0; v->core.fid[0] = (SceUInt32)id; v->core.fid[1] = (SceUInt32)(id >> 32); v->core.ref_count = 1;
  *a->vpp = v; return 0;
}
/* an open file is kept as its number on uma0 plus one, so that zero is none */
static int f_open(SceVopOpenArgs *a) {
  const Node *n = a->vp->core.node_data; int fd;
  if (!n) return E_NOENT;
  if (a->flags & (SCE_O_WRONLY | SCE_O_TRUNC | SCE_O_APPEND)) return E_ROFS;
  if (n->dir) return E_ISDIR;
  if ((fd = job(J_OPEN, n->path, 0, NULL, 0, 0)) < 0) { wrong(n, fd); return fd; }
  a->file->fd = (SceUInt32)fd + 1; opened(n);
  return 0;
}
static int f_close(SceVopCloseArgs *a) { SceUInt32 fd = a->file->fd; a->file->fd = 0; if (fd) job(J_CLOSE, NULL, (int)fd - 1, NULL, 0, 0); return 0; }
static int read_at(SceVfsVnode *v, SceVfsFile *f, void *buf, SceSize size, SceOff at) {
  const Node *n = v->core.node_data; int fd, r;
  if (!n || n->dir) return E_ISDIR;
  if (at < 0) return E_INVAL;
  if (at >= n->st.st_size || !size) return 0;
  if ((SceOff)size > n->st.st_size - at) size = (SceSize)(n->st.st_size - at);
  r = f && f->fd ? job(J_READ, NULL, (int)f->fd - 1, buf, size, at) : -1;
  if (r < 0) { /* after standby the card may be another one for the system: the file is opened again, once */
    if ((fd = job(J_OPEN, n->path, 0, NULL, 0, 0)) < 0) { wrong(n, fd); return fd; }
    r = job(J_READ, NULL, fd, buf, size, at); job(J_CLOSE, NULL, fd, NULL, 0, 0);
  }
  if (r < 0) wrong(n, r); else { said_enter(); said.reads++; said.kb += (unsigned)(r + 1023) >> 10; said_leave(); }
  return r;
}
static SceSSize f_read(SceVopReadArgs *a) { int r = read_at(a->vp, a->file, a->buf, a->nbyte, a->file->position); if (r > 0) a->file->position += r; return r; }
static SceSSize f_pread(SceVopPreadArgs *a) { return read_at(a->vp, a->file, a->buf, a->nbyte, a->offset); }
static SceOff f_seek(SceVopLseekArgs *a) {
  SceOff p = a->offset;
  if (a->whence == SCE_SEEK_CUR) p += a->file->position; else if (a->whence == SCE_SEEK_END) p += a->vp->core.size; else if (a->whence != SCE_SEEK_SET) return E_INVAL;
  if (p < 0) return E_INVAL;
  return a->file->position = p;
}
/* a folder being read: where it has come to in the list */
static Reading reads[16];
static int f_dopen(SceVopDopenAgrs *a) {
  const Node *n = a->vp->core.node_data;
  if (!n) return E_NOENT;
  if (!n->dir) return E_NOTDIR;
  if (n->len <= 5) return E_NOSUP;
  for (int i = 0; i < 16; i++) if (__sync_bool_compare_and_swap(&reads[i].in, 0, n->id)) {
    reads[i].at = NULL; for (int k = 0; k < LISTS; k++) if (lists[k].users) for (One *o = lists[k].first; o && !reads[i].at; o = o->next) if (o->in == n->id) reads[i].at = o;
    a->file->fd = i + 1; return 0;
  }
  return E_NOMEM;
}
static int f_dclose(SceVopDcloseArgs *a) { SceUInt32 fd = a->file->fd; a->file->fd = 0; if (fd && fd <= 16) __sync_lock_test_and_set(&reads[fd - 1].in, 0); return 0; }
static int f_dread(SceVopDreadArgs *a) {
  SceUInt32 fd = a->file->fd; if (!fd || fd > 16) return E_INVAL;
  Reading *r = &reads[fd - 1]; One *o = r->at; if (!o) return 0;
  Node n; memset(&n, 0, sizeof(n)); n.dir = o->dir; n.st.st_size = o->size; n.st.st_mtime = n.st.st_ctime = n.st.st_atime = o->time;
  memset(a->dir, 0, sizeof(*a->dir)); stat_of(&n, &a->dir->d_stat); strncpy(a->dir->d_name, o->name, sizeof(a->dir->d_name) - 1);
  for (o = o->next; o && o->in != r->in; o = o->next) ;
  r->at = o; return 1;
}
static int f_stat(SceVopGetstatArgs *a) { const Node *n = a->vp->core.node_data; if (!n) return E_NOENT; stat_of(n, a->stat); return 0; }
static int f_fstat(SceVopFgetstatArgs *a) { const Node *n = a->vp->core.node_data; if (!n) return E_NOENT; stat_of(n, a->stat); return 0; }
static int f_gone(SceVopInactiveArgs *a) { Node *n = a->vp->core.node_data; a->vp->core.node_data = NULL; if (n && n != &root) ksceKernelFreeHeapMemory(heap, n); return 0; }
static int f_ioctl(SceVopIoctlArgs *a) { (void)a; return E_NOSUP; }
static int f_sync(SceVopSyncArgs *a) { (void)a; return 0; }
static int f_cleanup(SceVopCleanupArgs *a) { (void)a; return 0; }

/* what would write is not there: the system answers no by itself */
static const SceVopTable files = {.vop_open = f_open, .vop_close = f_close, .vop_lookup = f_lookup, .vop_read = f_read, .vop_lseek = f_seek, .vop_ioctl = f_ioctl, .vop_dopen = f_dopen, .vop_dclose = f_dclose, .vop_dread = f_dread, .vop_getstat = f_stat, .vop_pread = f_pread, .vop_inactive = f_gone, .vop_sync = f_sync, .vop_fgetstat = f_fstat, .vop_cleanup = f_cleanup};
static const SceVfsOpTable system_ = {.vfs_mount = fs_mount, .vfs_umount = fs_umount, .vfs_set_root = fs_root, .vfs_sync = fs_nothing_sync, .vfs_init = fs_nothing_init, .vfs_fini = fs_nothing_fini, .vfs_devctl = fs_devctl, .vfs_decode_path_elem = fs_name};
static SceVfsInfo info = {.vfs_ops = &system_, .vfs_name = FS_NAME, .vfs_name_len = sizeof(FS_NAME), .type = SCE_VFS_TYPE_FS, .default_vops = &files};
/* a drive wants a device below: tty0: is always there and is never touched */
static SceVfsMountData data = {.assign_name = DRIVE_NAME, .fs_name = FS_NAME, .blockdev_name = "tty0:", .mnt_id = 0x7E10};

/* the functions without a queue, if on this firmware they are the ones I know: they have to read the same as the usual ones */
int drive_direct(const char *file) {
  static char a[64], b[64]; uintptr_t o = 0, p = 0, c = 0; int fd, n, m;
  if (io_open) return 1;
  io_pread = NULL; io_close = NULL; /* a failed probe must leave the trio entirely disabled */
  if (module_get_export_func(KERNEL_PID, "SceIofilemgr", LIB_IO, NID_OPEN, &o) < 0 || module_get_export_func(KERNEL_PID, "SceIofilemgr", LIB_IO, NID_PREAD, &p) < 0 || module_get_export_func(KERNEL_PID, "SceIofilemgr", LIB_IO, NID_CLOSE, &c) < 0 || !o || !p || !c) return 0;
  if ((fd = job(J_OPEN, file, 0, NULL, 0, 0)) < 0) return 0;
  n = job(J_READ, NULL, fd, a, sizeof(a), 16); job(J_CLOSE, NULL, fd, NULL, 0, 0);
  io_pread = (void *)p; io_close = (void *)c; io_open = (void *)o;
  if ((fd = job(J_OPEN, file, 0, NULL, 0, 0)) < 0) { io_open = NULL; io_pread = NULL; io_close = NULL; return 0; }
  m = job(J_READ, NULL, fd, b, sizeof(b), 16); job(J_CLOSE, NULL, fd, NULL, 0, 0);
  if (n <= 0 || n != m || memcmp(a, b, n)) { io_open = NULL; io_pread = NULL; io_close = NULL; return 0; }
  return 1;
}

int drive_ready(int kind) {
  int r; SceKernelHeapCreateOpt opt;
  if (made) return 0;
  if (heap < 0) {
    memset(&opt, 0, sizeof(opt)); opt.size = sizeof(opt); opt.attr = SCE_KERNEL_HEAP_ATTR_HAS_AUTO_EXTEND;
    if ((heap = ksceKernelCreateHeap("UmaoHeap", 0x10000, &opt)) < 0) return heap;
  }
  if ((r = ksceVfsAddVfs(&info)) < 0 && r != E_EXIST) return r;
  SceVfsMountParam p; memset(&p, 0, sizeof(p));
  p.root_path = "/umo/uma0"; p.blockdev_name = "tty0:"; p.fs_type = SCE_VFS_FS_TYPE_FS; p.opt = (SceUInt16)kind;
  p.mnt_flags = SCE_VFS_MOUNT_TYPE_FSROOT | SCE_VFS_MOUNT_FLAG_RDONLY | SCE_VFS_MOUNT_FLAG_NOBUF; p.vfs_name = FS_NAME; p.misc = &data;
  made = -1; /* from here on the plugin cannot be taken out of memory */
  if ((r = vfsMount(&p)) < 0) { made = 0; return r; }
  made = 1; return 0;
}
int drive_made(void) { return made; }
int drive_path(const char *target, char *out, int size) {
  const char *p = target; while (*p && *p != ':') p++;
  if (*p) p++;
  if (*p == '/') p++;
  int n = snprintf(out, size, DRIVE_NAME "/M%d/%s", ++turn, p);
  return n < size ? n : -1;
}

/* ---- the kinds */
static SceVfsMount *mount_of(SceIoMount *l, int n, const char *name) {
  for (int i = 0; i < n; i++) if (l[i].mnt && !strncmp(l[i].assign_name, name, 8) && l[i].mnt->mnt_data && l[i].mnt->mnt_data->assign_name && !strncmp(l[i].mnt->mnt_data->assign_name, name, 8)) return l[i].mnt;
  return NULL;
}
void drive_kinds(Kinds *k) {
  int (*list)(SceIoMount *, SceSize, SceSize *) = NULL; SceSize n = 0; SceKernelHeapCreateOpt opt; SceUID h; uintptr_t f = 0;
  k->ux0 = k->uma0 = -1;
  if (module_get_export_func(KERNEL_PID, "SceIofilemgr", LIB_IO, NID_MNTLIST, &f) < 0 || !f) return;
  list = (void *)f; memset(&opt, 0, sizeof(opt)); opt.size = sizeof(opt);
  if ((h = ksceKernelCreateHeap("UmaoList", 0x4000, &opt)) < 0) return;
  SceIoMount *l = ksceKernelAllocHeapMemory(h, 64 * sizeof(*l));
  if (l) {
    memset(l, 0, 64 * sizeof(*l));
    if (list(l, 64, &n) >= 0 && n <= 64) { SceVfsMount *a = mount_of(l, n, "ux0:"), *b = mount_of(l, n, "uma0:"); if (a) k->ux0 = a->opt; if (b) k->uma0 = b->opt; }
    ksceKernelFreeHeapMemory(h, l);
  }
  ksceKernelDeleteHeap(h);
}
