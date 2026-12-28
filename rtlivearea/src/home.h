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
#define BACK_LAYER 0x524C4138u
#define BACK_ID 0x524C4900u
#define SHOW_LAYER 0x524C4139u
#define SHOW_ID 0x524C4A00u
#define PILL_LAYER 0x524C413Au
#define PILL_ID 0x524C4B00u
#define OVER_LAYER 0x524C4137u
#define OVER_ID 0x524C4800u
#define INTRO_LAYER 0x524C413Bu
#define INTRO_ID 0x524C4C00u
#define CORNER_LAYER 0x524C413Cu
#define CORNER_ID 0x524C4D00u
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

// How tall a text's box is, which also tells place_text its style. Sony's centred styles write 0.65 of the letters'
// size under the middle of the box, and what is out of the box is cut: seen on a console, 22 December 2026
#define TALL_CENTRE 105.0f
#define TALL_QUICK 129.0f
#define TALL_LEFT 80.0f
#define TALL_BIG 120.0f
enum { SHAPE_DOT, SHAPE_DISC, SHAPE_PLATE, SHAPE_GLYPH }; // white pictures that many planes share, see w_keep
bool dress_in(Widget *w, int shape, int glyph);

extern int text_font; // the family of what is written, see w_font

// back.c: what lies behind a page of ours
#define ORBS 5
void back_ready(Widget *holder); // under everything else of ours
void back_frame(const Config *c, Widget *holder, bool on, float ox, float oy);
bool back_art(const char *id, float x, float y, float w, float h, float a); // the large picture of that app, when it is the one on the card
void back_forget(void);

// show.c: VitaFlix and PS2 BBN
void show_frame(const Config *c, const Names *names, uint32_t gen, const Input *in, Widget *holder, bool on, bool front, float ox, float oy);
void show_forget(void);
int launcher_recent(const Names *names, uint32_t gen, const Name **out, int most); // opened lately, the last first
void launcher_opened(const char *id);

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
int tiles_missing(void); // wanted on this frame, and without their picture yet
extern int tile_asked;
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
