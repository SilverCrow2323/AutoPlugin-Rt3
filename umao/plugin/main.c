/* UMAO! bridge: Vita apps start from uma0 while ux0 stays where it is.
 *
 * The system mounts ux0:app/ID with ScePfsMgr when an app starts. If that folder holds
 * umadiver.txt it is only a small stand-in, and the mount is given uma0:/app/ID instead.
 * Licences, saves and add-on content stay on ux0. Every other app is left alone.
 *
 * It does so twice: to load the eboot, and to give the game its app0:. PFS covers the folder it
 * mounts, and the second time it answers EBUSY. For an app of ux0 the system finds the first mount
 * by its path and shares it; here the path has changed, so the sharing is done by us: the second
 * mount is given the drive of the first, and the drive is closed when the last one leaves.
 *
 * Then the kernel checks the eboot, and the kind of place that it comes from counts: ux0:app is one, uma0: is another.
 * So the eboot is not taken from uma0: the stand-in, that has the same one, is mounted too, as the system would have
 * done, and its record is left as it is. The game is given the drive of uma0 for its app0:. 0.3.2 changed the answer of
 * the kernel instead, and the console restarted.
 *
 * All this is enough for homebrew. An encrypted game (mode 2) is mounted from uma0: without errors and then closes with
 * C1-2758-2, so it gets a drive of ours instead: see drive.c. There are two ways, that way.txt chooses: with 1 its eboot
 * comes from our drive too, with 2 it comes from the stand-in on ux0:.
 *
 * That the mount can be redirected this way, and why the second one fails, come from app0stream
 * (shoui520). This is a separate implementation. GPL-3.0 */
#include <psp2kern/kernel/modulemgr.h>
#include <psp2kern/kernel/threadmgr.h>
#include <psp2kern/kernel/sysmem.h>
#include <psp2kern/io/fcntl.h>
#include <psp2kern/io/stat.h>
#include <psp2common/pfsmgr.h>
#include <taihen.h>
#include <stdio.h>
#include <string.h>
#include "redirect.h"
#include "share.h"
#include "drive.h"

#define LIB_PFSMGR     0xA067B56F /* ScePfsMgrForKernel */
#define NID_MOUNT      0xA772209C /* kscePfsMount */
#define NID_UNMOUNT    0x680BC384 /* kscePfsUnmount */
#define NID_APPROVE    0xD8D0FEE5 /* kscePfsApprove */
#define NID_DISAPPROVE 0x2D67D8CA /* kscePfsDisapprove */
#define BUSY           ((int)0x80010010)
#define MODE_GAME      2 /* encrypted, with a licence */
#define RECORD         292 /* path is SceAppMgr's own record of the mount, this long */
#define MEMORY_CARD    0x202 /* the kind of ux0:, if it cannot be read */
#define METHOD         "ur0:data/umadiver/way.txt"
#define MODE_CHECK     0x28 /* a mount that only checks: nothing to redirect */
#define GONE           ((int)0x80010002)
#define LOG_DIR        "ur0:data/umadiver"
#define LOG_PATH       LOG_DIR "/log-2.txt"

typedef ScePfsRndDriveId Drive;
static tai_hook_ref_t ref[4];
static SceUID hook[4] = {-1, -1, -1, -1}, lock = -1;
static Share shares[SHARES];

static void enter(void) { ksceKernelLockMutex(lock, 1, NULL); }
static void leave(void) { ksceKernelUnlockMutex(lock, 1); }

static int exists(const char *path) {
  SceIoStat st;
  return ksceIoGetstat(path, &st) >= 0;
}

static void write_log(const char *id, const char *what, int result, const char *drive, unsigned mode) {
  char line[220]; /* id, what, answer, drive, mode, seconds since the console was turned on */
  int n = snprintf(line, sizeof(line), "%s %s %08X %s m%X t%u\n", id, what, (unsigned)result, drive_ok(drive) ? drive : "-", mode, (unsigned)(ksceKernelGetSystemTimeWide() / 1000000));
  SceUID fd = ksceIoOpen(LOG_PATH, SCE_O_WRONLY | SCE_O_CREAT | SCE_O_APPEND, 0666);
  if (fd < 0) return;
  ksceIoWrite(fd, line, n);
  ksceIoClose(fd);
}

/* For two minutes after one of our games has started, what else is mounted is written down (saves, add-ons): it says
 * how far the game has come. Only written: nothing is changed */
static volatile SceInt64 watch;
static int other_mount(const char *path, Drive *drive, SceUInt64 authid, const void *key, SceUInt32 mode) {
  char say[64]; int n = 0;
  if (!watch || !path || ksceKernelGetSystemTimeWide() > watch) return TAI_CONTINUE(int, ref[0], path, drive, authid, key, mode);
  for (; n < (int)sizeof(say) - 1 && path[n]; n++) say[n] = path[n] > 32 && path[n] < 127 ? path[n] : '?';
  say[n] = 0;
  int res = TAI_CONTINUE(int, ref[0], path, drive, authid, key, mode);
  write_log("bridge", say, res, drive ? drive->drive_id : "", mode);
  return res;
}

static int second_way(void) {
  char c = 0; SceUID fd = ksceIoOpen(METHOD, SCE_O_RDONLY, 0);
  if (fd < 0) return 0;
  if (ksceIoRead(fd, &c, 1) != 1) c = 0;
  ksceIoClose(fd); return c == '2';
}

/* An encrypted game from our drive. 1: done, 0: it is not possible */
static int mount_drive(const char *path, const char *id, const char *target, int kind, Drive *drive, SceUInt64 authid, const void *key, SceUInt32 mode) {
  char ours[64], say[64]; Kinds k; Drive own; int res, card, many, direct, second = -1, way = second_way() ? 2 : 1;
  drive_kinds(&k); card = k.ux0 >= 0 ? k.ux0 : MEMORY_CARD;
  if ((res = drive_ready(card)) < 0) { write_log(id, "no drive", res, "", mode); return 0; }
  snprintf(ours, sizeof(ours), "%s/sce_sys/param.sfo", target); direct = drive_direct(ours);
  if (!direct && (k.uma0 < 0 || k.uma0 == card)) { write_log(id, "no direct", 0, "", mode); return 0; } /* a read could wait for itself */
  enter(); many = drive_list(target); leave();
  snprintf(say, sizeof(say), "way %d ux0 %X uma0 %X direct %d files", way, (unsigned)k.ux0, (unsigned)k.uma0, direct); write_log(id, say, many, "", mode);
  if (many < 0) return 0;
  res = drive_path(target, ours, 32) < 0 ? -1 : TAI_CONTINUE(int, ref[0], ours, drive, authid, key, mode);
  enter(); int kept = res >= 0 && share_new(shares, ours, drive->drive_id) == 0; if (res < 0) drive_drop(target); leave();
  write_log(id, res < 0 ? "drive" : kind == KIND_PATCH ? "patch: uma0" : "app: uma0", res, drive->drive_id, mode);
  if (res < 0) return 0;
  if (way == 2 && kept) {
    memcpy(&own, drive, sizeof(own)); own_name(own.drive_id);
    second = TAI_CONTINUE(int, ref[0], path, &own, authid, key, mode); write_log(id, "eboot: ux0", second, own.drive_id, mode);
    if (second >= 0) { enter(); share_stub(shares, drive->drive_id, own.drive_id); leave(); }
  }
  /* the eboot is opened through this record */
  if (second < 0) strncpy((char *)path, ours, RECORD - 1);
  return 1;
}
/* umo0:/M7/app/ID was closed: its list of files is not needed by it any more */
static void drop(const char *ours) { char t[40]; const char *p = ours + 6; while (*p && *p != '/') p++; snprintf(t, sizeof(t), "uma0:%s", p); enter(); drive_drop(t); leave(); }
static void write_read(void) { /* what the game has read from our drive */
  char say[120]; Said s; drive_said(&s);
  if (!s.opens && !s.errors) return;
  snprintf(say, sizeof(say), "read %u files %u times %u KB, %u errors %s", s.opens, s.reads, s.kb, s.errors, s.name[0] ? s.name : "-");
  write_log("bridge", say, s.last, "", 0);
}

static int mount_patched(const char *path, Drive *drive, SceUInt64 authid, const void *key, SceUInt32 mode) {
  char id[10], file[64], target[32], first[DRIVE_LEN] = "";
  int kind = mode == MODE_CHECK ? -1 : parse_mount_path(path, id), len, res, shared = 0, known = 0;

  if (kind < 0 || !drive || (len = build_target(kind, id, target, sizeof(target))) < 0)
    return other_mount(path, drive, authid, key, mode);

  snprintf(file, sizeof(file), "ux0:%s/%s/" MARKER, kind == KIND_PATCH ? "patch" : "app", id);
  if (!exists(file)) { /* not one of ours. Written down all the same: it says that the plugin sees what starts */
    res = TAI_CONTINUE(int, ref[0], path, drive, authid, key, mode);
    write_log(id, kind == KIND_PATCH ? "patch: ux0" : "app: ux0", res, drive->drive_id, mode);
    return res;
  }

  /* From here on an error is given back as it is: with the stand-in in its place the game would open and stay
   * at its first picture, looking for files that are not there */
  snprintf(file, sizeof(file), "%s/sce_sys/param.sfo", target);
  if (!exists(file)) { /* the card is out, or the game is gone */
    write_log(id, kind == KIND_PATCH ? "patch gone" : "app gone", GONE, "", mode);
    return GONE;
  }

  if (mode == MODE_GAME && mount_drive(path, id, target, kind, drive, authid, key, mode)) { watch = ksceKernelGetSystemTimeWide() + 120000000; return 0; }
  res = TAI_CONTINUE(int, ref[0], target, drive, authid, key, mode);
  if (res >= 0) {
    enter(); known = share_new(shares, target, drive->drive_id) == 0; leave();
  } else if (res == BUSY && drive_ok(drive->drive_id)) {
    enter();
    Share *s = share_of(shares, target);
    if (s) { s->refs++; memcpy(first, s->drive, DRIVE_LEN); }
    leave();
    if (s) {
      /* the program that asks is let into the drive. The answer is only written down: the same one may be in already */
      int let = TAI_CONTINUE(int, ref[2], (const Drive *)first, authid);
      write_log(id, "approve", let, first, mode);
      memcpy(drive->drive_id, first, DRIVE_LEN);
      res = 0; shared = 1;
    }
  }
  write_log(id, kind == KIND_PATCH ? (shared ? "patch: shared" : "patch: uma0") : (shared ? "app: shared" : "app: uma0"), res, drive->drive_id, mode);
  if (res < 0) return res;
  watch = ksceKernelGetSystemTimeWide() + 120000000;
  if (shared) return res;
  /* the stand-in, for the eboot. Its drive is known only here */
  Drive own; int second = -1;
  if (known && mode != MODE_GAME) { /* one that cannot be remembered would never be closed */
    memcpy(&own, drive, sizeof(own)); own_name(own.drive_id);
    second = TAI_CONTINUE(int, ref[0], path, &own, authid, key, mode);
    write_log(id, "eboot: ux0", second, own.drive_id, mode);
  }
  if (second >= 0) { enter(); share_stub(shares, drive->drive_id, own.drive_id); leave(); return res; }
  /* without it the eboot is opened on uma0: path is SceAppMgr's own record of the mount (292 bytes) */
  memcpy((char *)path, target, len + 1);
  return res;
}

static int unmount_patched(const Drive *drive) {
  int last, ours, res = 0; char name[DRIVE_LEN] = "", from[32] = ""; Drive own; Share *s;
  memset(&own, 0, sizeof(own));
  enter();
  s = drive ? share_drive(shares, drive->drive_id) : 0; ours = s != 0;
  if (ours) { memcpy(name, drive->drive_id, DRIVE_LEN); memcpy(own.drive_id, s->stub, DRIVE_LEN); memcpy(from, s->target, sizeof(from)); }
  last = share_leave(shares, drive ? drive->drive_id : 0);
  leave();
  if (last) res = TAI_CONTINUE(int, ref[1], drive);
  write_read();
  if (last && ours && !strncmp(from, DRIVE_NAME, 5)) drop(from);
  if (last && ours && own.drive_id[0]) write_log("bridge", "eboot closed", TAI_CONTINUE(int, ref[1], &own), own.drive_id, 0);
  if (ours) write_log("bridge", last ? "closed" : "left", res, name, 0);
  return res;
}

/* who is let into the drive of the game is let into the stand-in too, and the same when it goes */
static int stub_of(const Drive *drive, Drive *own, int *others) {
  Share *s; int is;
  memset(own, 0, sizeof(*own));
  enter();
  s = drive ? share_drive(shares, drive->drive_id) : 0; is = s && s->stub[0];
  if (is) memcpy(own->drive_id, s->stub, DRIVE_LEN);
  *others = s && s->refs > 1;
  leave();
  return is;
}
static int approve_patched(const Drive *drive, SceUInt64 authid) {
  Drive own; int others;
  if (stub_of(drive, &own, &others)) TAI_CONTINUE(int, ref[2], &own, authid);
  return TAI_CONTINUE(int, ref[2], drive, authid);
}
/* while two are in the same drive, one that leaves must not lock the other out */
static int disapprove_patched(const Drive *drive, SceUInt64 authid) {
  Drive own; int others, is = stub_of(drive, &own, &others);
  if (others) return 0;
  if (is) TAI_CONTINUE(int, ref[3], &own, authid);
  return TAI_CONTINUE(int, ref[3], drive, authid);
}

static void release(void) { for (int i = 3; i >= 0; i--) if (hook[i] >= 0) { taiHookReleaseForKernel(hook[i], ref[i]); hook[i] = -1; } }

void _start() __attribute__((weak, alias("module_start")));
int module_start(SceSize argc, const void *args) {
  static const struct { unsigned nid; const void *f; } H[4] = {{NID_MOUNT, mount_patched}, {NID_UNMOUNT, unmount_patched}, {NID_APPROVE, approve_patched}, {NID_DISAPPROVE, disapprove_patched}};
  (void)argc; (void)args;
  ksceIoMkdir("ur0:data", 0777);
  ksceIoMkdir(LOG_DIR, 0777);
  if ((lock = ksceKernelCreateMutex("umabridge7", 0, 0, NULL)) < 0) return SCE_KERNEL_START_FAILED;
  /* the mount goes last: when it is redirected, all the rest is there */
  for (int i = 3; i >= 0; i--) {
    hook[i] = taiHookFunctionExportForKernel(KERNEL_PID, &ref[i], "ScePfsMgr", LIB_PFSMGR, H[i].nid, H[i].f);
    if (hook[i] < 0) { write_log("bridge", "hook", hook[i], "", 0); release(); ksceKernelDeleteMutex(lock); return SCE_KERNEL_START_FAILED; }
  }
  write_log("bridge", "on 0.51", 0, "", 0);
  return SCE_KERNEL_START_SUCCESS;
}

int module_stop(SceSize argc, const void *args) {
  (void)argc; (void)args;
  if (drive_made()) return SCE_KERNEL_STOP_CANCEL; /* the system keeps our drive */
  for (int i = 0; i < SHARES; i++) if (shares[i].refs > 0) return SCE_KERNEL_STOP_CANCEL; /* a game is in there */
  release(); ksceKernelDeleteMutex(lock);
  return SCE_KERNEL_STOP_SUCCESS;
}
