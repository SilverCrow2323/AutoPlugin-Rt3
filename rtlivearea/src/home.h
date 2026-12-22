// What home.c, desk.c and tiles.c share
#pragma once
#include "rla.h"
#define TEXT_LAYER 0x524C4131u // ours
#define TILE_LAYER 0x524C4132u
#define DESK_LAYER 0x524C4133u
#define TEXT_ID 0x524C4200u
#define TILE_ID 0x524C4300u
#define DESK_ID 0x524C4400u
#define PANEL_ID 0x524C4500u
#define BOARD_LAYER 0x524C4134u // and the next one
#define MENU_LAYER 0x524C4136u
#define BOARD_ID 0x524C4600u
#define MENU_ID 0x524C4700u
#define STYLE_PLANE 0x03C69492u  // styles of topmenu_plugin
#define STYLE_CENTRE 0xDA7DB816u // 26 px
#define STYLE_LEFT 0x19CBEC9Cu   // 20 px, with a 20 px margin of its own
#define STYLE_BIG 0x6CD0050Bu    // 42.7 px, centred
#define KIDS_MAX 64
#define OVER_LAYER 0x524C4137u
#define OVER_ID 0x524C4800u
#define STYLE_QUICK_PLANE 0xE5AFF5EAu // styles of power_manage_plugin, as Engram (MIT) names them
#define STYLE_QUICK_TEXT 0x5628B4F8u  // 32 px, bold, centred
Widget *kid(Widget *w, uint32_t id);
void place_text(Widget *t, float x, float y, float s, float a);
void write_text(Widget *t, const Name *name, float width, float s, bool side, int color);
void write_plain(Widget *t, const char *s, float width, float height, int color);
char *digits(char *o, int v, int least);
void put_alpha(Widget *w, float a); // only when it changes
float absf(float v);
// Returns a direction when a press or a hold asks for a step
int steps(const Input *in, bool fresh);

// tiles.c
#define TILES 24
void tiles_layer(Widget *holder, bool make);
void tiles_begin(void);
#define PANELS 20 // plain ones, under the icons
Widget *panel(int k);
// k: which of them, -1 for any
bool tile_show(int k, const Names *names, const Name *name, int shape, float x, float y, float s, float a); // false: no picture yet
void tile_turn(const float *rotation); // the one just shown
void tiles_end(void);
void tiles_forget(void);

// desk.c
// As a drawer: which of the apps, and what the page around it has to know
typedef struct { int first, count, edge; bool cancel, held; } Part;
void desk_frame(const Config *c, const Names *names, uint32_t gen, const Input *in, Widget *holder, bool on, bool front, float ox, float oy, Part *part);
int desk_apps(const Config *c, const Names *names, uint32_t gen, const uint16_t **order); // all of them, how many
void desk_ready(Widget *holder); // its layer, under the menu's
int desk_chosen(void); // the index of a name, or -1

// launcher.c
void launcher_frame(Config *cfg, const Names *names, uint32_t gen, const Input *in, Widget *holder, bool on, bool front, float ox, float oy);
void launcher_forget(void);
void desk_forget(void);
