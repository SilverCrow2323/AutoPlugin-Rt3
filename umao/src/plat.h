#ifndef PLAT_H
#define PLAT_H
#include <stdint.h>
enum { P_UP = 1, P_DOWN = 2, P_LEFT = 4, P_RIGHT = 8, P_OK = 16, P_BACK = 32, P_TRI = 64, P_SQ = 128, P_L = 256, P_R = 512, P_START = 1024, P_SELECT = 2048, P_TOUCH = 4096 };
typedef struct Tex Tex;
int plat_init(void);
int plat_italian(void);
void gfx_begin(void); void gfx_end(void);
void gfx_rect(float x, float y, float w, float h, unsigned abgr);
Tex *gfx_tex(const unsigned char *rgba, int w, int h);
void gfx_tex_free(Tex *t);
void gfx_draw(Tex *t, float x, float y, float w, float h, unsigned tint);
void gfx_part(Tex *t, float sx, float sy, float sw, float sh, float x, float y, float w, float h, unsigned tint); /* only a piece of it */
void gfx_text(float x, float base, int size, unsigned abgr, const char *s);
int gfx_text_w(int size, const char *s);
int font_set(const char *path); /* a TTF, or 0 for the letters of the system. 1 if it is in use */
void sys_text(float x, float base, int size, unsigned abgr, const char *s); int sys_text_w(int size, const char *s);
void gfx_tex_put(Tex *t, int x, int y, int w, int h, const unsigned char *rgba);
void gfx_wait(void); /* until what was drawn is on the screen */
int plat_input(int *tx, int *ty); /* what was pressed since the last time */
int plat_keyboard(const char *title, char *text, int size);
extern int plat_mount_code; int plat_mount(const char *app, char mp[32]); void plat_umount(const char *mp);
int plat_promote(const char *folder); /* gives a prepared folder to the system, that makes the bubble */
int plat_launch(const char *id);      /* does not come back if it works */
int plat_bridge(void);                /* is the plugin running? */
int plat_bridge_old(void);            /* is the one of 0.2 and before running? */
int plat_bridge_load(const char *path);
int plat_battery(void);               /* percent, 100 on mains */
void plat_busy(int on);               /* no standby, no PS button */
unsigned plat_now(void);
void plat_exit(void);
#endif
