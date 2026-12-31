/* UMA Diver on the console. GPL-3.0. Promotion follows VitaShell (TheFloW). */
#include <psp2/apputil.h>
#include <psp2/appmgr.h>
#include <psp2/common_dialog.h>
#include <psp2/ctrl.h>
#include <psp2/ime_dialog.h>
#include <psp2/io/devctl.h>
#include <psp2/io/dirent.h>
#include <psp2/io/fcntl.h>
#include <psp2/io/stat.h>
#include <psp2/kernel/processmgr.h>
#include <psp2/power.h>
#include <psp2/promoterutil.h>
#include <psp2/shellutil.h>
#include <psp2/sysmodule.h>
#include <psp2/system_param.h>
#include <psp2/touch.h>
#include <psp2/vshbridge.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <taihen.h>
#include <vita2d.h>
#include "io.h"
#include "plat.h"
int _newlib_heap_size_user = 96 * 1024 * 1024;
unsigned int sceUserMainThreadStackSize = 1024 * 1024;

/* The C library brings the calls that delete along, even if nobody uses them. Taking their names here
 * keeps them out of the program: eboot.bin has no import that can delete a file or a folder. */
int sceIoRemove(const char *p) { (void)p; return -1; }
int sceIoRmdir(const char *p) { (void)p; return -1; }

int io_stat(const char *p, int64_t *size) { SceIoStat s; memset(&s, 0, sizeof s); if (sceIoGetstat(p, &s) < 0) return 0; if (size) *size = s.st_size; return SCE_S_ISDIR(s.st_mode) ? 2 : 1; }
int io_open(const char *p, int m) { return sceIoOpen(p, m == IO_READ ? SCE_O_RDONLY : m == IO_NEW ? SCE_O_WRONLY | SCE_O_CREAT | SCE_O_TRUNC : SCE_O_WRONLY, 0666); }
int io_read(int h, void *p, int n) { return sceIoRead(h, p, n); }
int io_write(int h, const void *p, int n) { return sceIoWrite(h, p, n); }
int io_seek(int h, int64_t at) { return sceIoLseek(h, at, SCE_SEEK_SET) == at ? 0 : -1; }
void io_close(int h) { sceIoSyncByFd(h, 0); sceIoClose(h); }
int io_opendir(const char *p) { return sceIoDopen(p); }
int io_readdir(int h, Ent *e) { SceIoDirent d; memset(&d, 0, sizeof d); if (sceIoDread(h, &d) <= 0) return 0; snprintf(e->name, sizeof e->name, "%s", d.d_name); e->dir = SCE_S_ISDIR(d.d_stat.st_mode); e->size = d.d_stat.st_size; return 1; }
void io_closedir(int h) { sceIoDclose(h); }
int io_mkdir(const char *p) { return sceIoMkdir(p, 0777); }
int io_move(const char *a, const char *b) { return io_stat(b, 0) ? -1 : sceIoRename(a, b); }
int64_t io_free(const char *dev) { SceIoDevInfo i; memset(&i, 0, sizeof i); return sceIoDevctl(dev, 0x3001, 0, 0, &i, sizeof i) < 0 ? 0 : i.free_size; }

static vita2d_pvf *font; static int lang = SCE_SYSTEM_PARAM_LANG_ENGLISH_US;
int plat_init(void) {
  SceAppUtilInitParam a; SceAppUtilBootParam b; memset(&a, 0, sizeof a); memset(&b, 0, sizeof b); sceAppUtilInit(&a, &b); sceAppUtilSystemParamGetInt(SCE_SYSTEM_PARAM_ID_LANG, &lang);
  SceCommonDialogConfigParam c; sceCommonDialogConfigParamInit(&c); c.language = lang; sceCommonDialogSetConfigParam(&c);
  vita2d_init(); vita2d_set_clear_color(0xFF140B08); font = vita2d_load_default_pvf(); sceShellUtilInitEvents(0);
  sceCtrlSetSamplingMode(SCE_CTRL_MODE_ANALOG); sceTouchSetSamplingState(SCE_TOUCH_PORT_FRONT, SCE_TOUCH_SAMPLING_STATE_START); return font ? 0 : -1;
}
int plat_italian(void) { return lang == SCE_SYSTEM_PARAM_LANG_ITALIAN; }
void gfx_begin(void) { vita2d_start_drawing(); vita2d_clear_screen(); }
void gfx_end(void) { vita2d_end_drawing(); vita2d_common_dialog_update(); vita2d_swap_buffers(); }
void gfx_rect(float x, float y, float w, float h, unsigned c) { if (w > 0 && h > 0) vita2d_draw_rectangle(x, y, w, h, c); }
Tex *gfx_tex(const unsigned char *p, int w, int h) {
  vita2d_texture *t = vita2d_create_empty_texture(w, h); if (!t) return 0; unsigned s = vita2d_texture_get_stride(t); char *d = vita2d_texture_get_datap(t);
  for (int y = 0; y < h; y++) memcpy(d + y * s, p + y * w * 4, w * 4);
  vita2d_texture_set_filters(t, SCE_GXM_TEXTURE_FILTER_LINEAR, SCE_GXM_TEXTURE_FILTER_LINEAR); return (Tex *)t;
}
void gfx_tex_put(Tex *t, int x, int y, int w, int h, const unsigned char *p) { vita2d_texture *v = (vita2d_texture *)t; unsigned s = vita2d_texture_get_stride(v); char *d = vita2d_texture_get_datap(v); for (int j = 0; j < h; j++) memcpy(d + (y + j) * s + x * 4, p + j * w * 4, w * 4); }
void gfx_wait(void) { vita2d_wait_rendering_done(); }
/* called while a frame is being drawn: the texture may still be in use, so it goes two frames later */
static vita2d_texture *late[2][8]; static int nlate[2];
static void free_late(void) { if (nlate[1]) { vita2d_wait_rendering_done(); for (int i = 0; i < nlate[1]; i++) vita2d_free_texture(late[1][i]); } memcpy(late[1], late[0], sizeof late[0]); nlate[1] = nlate[0]; nlate[0] = 0; }
void gfx_tex_free(Tex *t) { if (nlate[0] < 8) late[0][nlate[0]++] = (vita2d_texture *)t; }
void gfx_draw(Tex *t, float x, float y, float w, float h, unsigned c) { vita2d_texture *v = (vita2d_texture *)t; vita2d_draw_texture_tint_scale(v, x, y, w / vita2d_texture_get_width(v), h / vita2d_texture_get_height(v), c); }
#define SCALE(z) ((z) / 17.f)
void gfx_part(Tex *t, float sx, float sy, float sw, float sh, float x, float y, float w, float h, unsigned c) { vita2d_draw_texture_tint_part_scale((vita2d_texture *)t, x, y, sx, sy, sw, sh, w / sw, h / sh, c); }
void sys_text(float x, float y, int z, unsigned c, const char *s) { vita2d_pvf_draw_text(font, x, y, c, SCALE(z), s); }
int sys_text_w(int z, const char *s) { return s[0] ? vita2d_pvf_text_width(font, SCALE(z), s) : 0; }

unsigned plat_now(void) { return sceKernelGetProcessTimeWide() / 1000; }
int plat_input(int *tx, int *ty) {
  static const struct { unsigned b; int k; } K[] = {{SCE_CTRL_UP, P_UP}, {SCE_CTRL_DOWN, P_DOWN}, {SCE_CTRL_LEFT, P_LEFT}, {SCE_CTRL_RIGHT, P_RIGHT}, {SCE_CTRL_CROSS, P_OK}, {SCE_CTRL_CIRCLE, P_BACK}, {SCE_CTRL_TRIANGLE, P_TRI}, {SCE_CTRL_SQUARE, P_SQ}, {SCE_CTRL_LTRIGGER | SCE_CTRL_L1, P_L}, {SCE_CTRL_RTRIGGER | SCE_CTRL_R1, P_R}, {SCE_CTRL_START, P_START}, {SCE_CTRL_SELECT, P_SELECT}};
  static int old = -1, touched; static unsigned next; SceCtrlData d; int k = 0; memset(&d, 0, sizeof d); d.lx = d.ly = 128; sceCtrlPeekBufferPositive(0, &d, 1); free_late();
  for (unsigned i = 0; i < sizeof K / sizeof *K; i++) if (d.buttons & K[i].b) k |= K[i].k;
  if (d.ly < 50) k |= P_UP;
  if (d.ly > 205) k |= P_DOWN;
  if (d.lx < 50) k |= P_LEFT;
  if (d.lx > 205) k |= P_RIGHT;
  if (old < 0) old = k; /* what was held when the app opened does not count */
  int hit = k & ~old, move = k & 15; unsigned now = plat_now(); if (hit) next = now + 350; else if (move && (int)(now - next) >= 0) { hit = move; next = now + 90; }
  old = k; SceTouchData t; memset(&t, 0, sizeof t); sceTouchPeek(SCE_TOUCH_PORT_FRONT, &t, 1); *tx = *ty = 0;
  if (t.reportNum && !touched) { *tx = t.report[0].x / 2; *ty = t.report[0].y / 2; hit |= P_TOUCH; }
  touched = t.reportNum > 0; return hit;
}
int plat_keyboard(const char *title, char *text, int size) {
  static SceWChar16 wt[64], first[128], out[SCE_IME_DIALOG_MAX_TEXT_LENGTH + 1]; int i = 0, ok = 0; for (; title[i] && i < 63; i++) wt[i] = title[i]; wt[i] = 0;
  first[0] = 0; memset(out, 0, sizeof out); sceSysmoduleLoadModule(SCE_SYSMODULE_IME); SceImeDialogParam p; sceImeDialogParamInit(&p); p.supportedLanguages = 0; p.type = SCE_IME_TYPE_DEFAULT; p.title = wt; p.maxTextLength = 20; p.initialText = first; p.inputTextBuffer = out;
  if (sceImeDialogInit(&p) < 0) return 0;
  while (sceImeDialogGetStatus() == SCE_COMMON_DIALOG_STATUS_RUNNING) { gfx_begin(); gfx_end(); }
  SceImeDialogResult r; memset(&r, 0, sizeof r); sceImeDialogGetResult(&r); if (r.button == SCE_IME_DIALOG_BUTTON_ENTER) { int o = 0; ok = 1; for (i = 0; out[i] && o < size - 4; i++) { unsigned c = out[i]; if (c < 0x80) text[o++] = c; else if (c < 0x800) { text[o++] = 0xC0 | c >> 6; text[o++] = 0x80 | (c & 63); } else { text[o++] = 0xE0 | c >> 12; text[o++] = 0x80 | (c >> 6 & 63); text[o++] = 0x80 | (c & 63); } } text[o] = 0; }
  sceImeDialogTerm(); return ok;
}
int plat_mount_code;
int plat_mount(const char *app, char mp[32]) {
  char rif[200]; memset(mp, 0, 32); if ((plat_mount_code = sceAppMgrGameDataMount(app, 0, 0, mp)) >= 0) return 0;
  snprintf(rif, sizeof rif, "%s/sce_sys/package/work.bin", app); memset(mp, 0, 32); int r = sceAppMgrGameDataMount(app, 0, rif, mp); if (r >= 0) plat_mount_code = 1; return r >= 0 ? 0 : -1;
}
void plat_umount(const char *mp) { sceAppMgrUmount(mp); }

static int paf(int on) {
  static uint32_t arg[] = {0x180000, -1, -1, 1, -1, -1}; int res = -1; SceSysmoduleOpt o; memset(&o, 0, sizeof o); if (!on) return sceSysmoduleUnloadModuleInternalWithArg(SCE_SYSMODULE_INTERNAL_PAF, 0, 0, &o);
  o.flags = sizeof o; o.result = &res; o.unused[0] = o.unused[1] = -1; return sceSysmoduleLoadModuleInternalWithArg(SCE_SYSMODULE_INTERNAL_PAF, sizeof arg, arg, &o);
}
int plat_promote(const char *folder) {
  int r = paf(1); if (r < 0) return r;
  if ((r = sceSysmoduleLoadModuleInternal(SCE_SYSMODULE_INTERNAL_PROMOTER_UTIL)) >= 0) { if ((r = scePromoterUtilityInit()) >= 0) { r = scePromoterUtilityPromotePkgWithRif(folder, 1); scePromoterUtilityExit(); } sceSysmoduleUnloadModuleInternal(SCE_SYSMODULE_INTERNAL_PROMOTER_UTIL); }
  paf(0); return r;
}
int plat_launch(const char *id) {
  char u[64]; snprintf(u, sizeof u, "psgm:play?titleid=%s", id); sceAppMgrDestroyOtherApp(); int r = sceAppMgrLaunchAppByUri(0xFFFFF, u); if (r < 0) return r;
  sceKernelDelayThread(10000); sceKernelExitProcess(0); return 0;
}
int plat_bridge(void) { static int on; static unsigned last; int u[2]; if (on) return 1; if (last && plat_now() - last < 500) return 0; last = plat_now(); return on = _vshKernelSearchModuleByName("umabridge7", u) >= 0; }
int plat_bridge_old(void) { int u[2] = {0}; return _vshKernelSearchModuleByName("umabridge", u) >= 0 || _vshKernelSearchModuleByName("umabridge2", u) >= 0 || _vshKernelSearchModuleByName("umabridge3", u) >= 0 || _vshKernelSearchModuleByName("umabridge4", u) >= 0 || _vshKernelSearchModuleByName("umabridge5", u) >= 0 || _vshKernelSearchModuleByName("umabridge6", u) >= 0; }
int plat_bridge_load(const char *path) { tai_module_args_t a; memset(&a, 0, sizeof a); a.size = sizeof a; a.pid = KERNEL_PID; int r = taiLoadStartKernelModuleForUser(path, &a); sceKernelDelayThread(600000); return r; }
int plat_battery(void) { return scePowerIsPowerOnline() ? 100 : scePowerGetBatteryLifePercent(); }
static volatile int busy; static int tick_thread(SceSize n, void *p) { (void)n; (void)p; for (;;) { if (busy) sceKernelPowerTick(SCE_KERNEL_POWER_TICK_DISABLE_AUTO_SUSPEND); sceKernelDelayThread(5000000); } return 0; }
void plat_busy(int on) {
  static int made; if (!made) { SceUID t = sceKernelCreateThread("awake", tick_thread, 0x10000100, 0x1000, 0, 0, 0); if (t >= 0) sceKernelStartThread(t, 0, 0); made = 1; }
  if (on == busy) return;
  busy = on; int m = SCE_SHELL_UTIL_LOCK_TYPE_PS_BTN | SCE_SHELL_UTIL_LOCK_TYPE_QUICK_MENU | SCE_SHELL_UTIL_LOCK_TYPE_USB_CONNECTION; if (on) sceShellUtilLock(m); else sceShellUtilUnlock(m);
}
void plat_exit(void) { sceKernelExitProcess(0); }
int ui_run(void);
int main(void) { plat_init(); ui_run(); vita2d_wait_rendering_done(); plat_exit(); return 0; }
