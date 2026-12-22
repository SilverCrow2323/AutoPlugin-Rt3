// What home.c, desk.c and tiles.c share
#pragma once
#include "rla.h"
#define TEXT_LAYER 0x524C4131u // ours
#define TILE_LAYER 0x524C4132u
#define DESK_LAYER 0x524C4133u
#define TEXT_ID 0x524C4200u
#define TILE_ID 0x524C4300u
#define DESK_ID 0x524C4400u
#define STYLE_PLANE 0x03C69492u  // styles of topmenu_plugin
#define STYLE_CENTRE 0xDA7DB816u // 26 px
#define STYLE_LEFT 0x19CBEC9Cu   // 20 px, with a 20 px margin of its own
#define STYLE_BIG 0x6CD0050Bu    // 42.7 px, centred
#define KIDS_MAX 64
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
bool tile_show(int k, const Names *names, const Name *name, int shape, float x, float y, float s, float a); // false: no picture yet
void tiles_end(void);
void tiles_forget(void);

// desk.c
void desk_frame(const Config *c, const Names *names, uint32_t gen, const Input *in, Widget *holder, bool on, bool front, float ox, float oy);
void desk_forget(void);
