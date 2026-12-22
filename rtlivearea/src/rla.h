// RtLiveArea: other ways to show the PS Vita home screen.
// layout.c, names.c, config.c, text.c and home.c know nothing about Paf: they also build on a PC (tests/).
#pragma once
#include <stdint.h>
#include <stdbool.h>
#ifdef __cplusplus
extern "C" {
#endif

#define RLA_VERSION "1.0"
#define DIR "ur0:data/rtlivearea"
#define CONFIG_PATH DIR "/config.txt"
#define LOG_PATH DIR "/log.txt"
#define BOOTING_PATH DIR "/booting"   // there until the home has run for 30 s
#define DISABLED_PATH DIR "/disabled" // written after two starts that never got that far, or by Settings
#define APPDB_PATH "ur0:shell/db/app.db"

// ---- config.c ----
enum { VIEW_VITA, VIEW_LABELS, VIEW_TIDY, VIEW_LIST2, VIEW_LIST1, VIEW_HERO, VIEW_HONEY, VIEW_RING,
	VIEW_CROSS, VIEW_FLOW, VIEW_WHEEL, VIEW_DOCK, VIEW_CLOCK, VIEW_STAIRS, VIEW_EDGES, VIEW_WAVE, VIEW_COUNT };
#define PAGE_VIEWS 10
#define TITLE_SIZE 25
#define CONFIG_TEXT 1024
typedef struct {
	int view, size, labels, text, color, anim, zoom, dim, scroll, idle, tilt, dots, combo;
	int page[PAGE_VIEWS]; // 0 as the others, else a view + 1
	char title[PAGE_VIEWS][TITLE_SIZE];
} Config;
typedef struct { const char *key; int offset, most; } Field;
extern const Field FIELDS[];
extern const int FIELD_COUNT;
extern const char *const VIEW_KEYS[VIEW_COUNT];
#define PRESET_COUNT 8
void config_defaults(Config *c);
void config_parse(Config *c, const char *text, int len);
int config_print(const Config *c, char *out, int size); // the length
int *config_field(Config *c, const char *key, int *most);
void config_preset(Config *c, int preset); // 1..PRESET_COUNT
int config_which_preset(const Config *c);  // 0: none of them

// ---- layout.c ----
#define SLOTS 10
#define PAGE_H 512.0f
typedef struct { float x, y, s, a; } Place;
typedef struct { bool shown, side; float x, y, w, s, a; } Label; // side: text starts at the left. x, y: from its bubble
typedef struct { bool shown; float x, y, w, s; } Spot;
int grid_slot(float x, float y); // 0..9, -1 off the grid
void grid_pos(int slot, float *x, float *y);
bool view_packs(int view);       // closes the holes of a page
bool view_follows(int view);     // turns around the selected bubble
Place layout_place(const Config *c, int index, int count, int cursor);
Label layout_label(const Config *c, int index, int count, int cursor);
Spot layout_caption(const Config *c); // the name of the selected bubble
void layout_scroll(int effect, float progress, int index, Place *p);
float fsin(float x);

// ---- names.c ----
#define NAME_MAX 40
#define NAMES_MAX 300
typedef struct { int16_t page; uint8_t slot, len; uint16_t text[NAME_MAX]; } Name;
typedef struct { int count; Name list[NAMES_MAX]; } Names;
typedef int (*ReadAt)(void *file, uint32_t offset, void *out, int size);
bool names_load(Names *n, ReadAt read, void *file);
const Name *names_find(const Names *n, int page, int slot);
int names_fit(const Name *n, float width, uint16_t *out); // cut with "..." at that many px of 20 px text
int utf8_to_16(const char *s, int len, uint16_t *out, int most);

// ---- text.c: the Settings page ----
extern int text_language; // 0 English, 1 Italian
const char *text_for(const char *id);           // NULL if the id isn't ours
int settings_rows(char *out, int size);         // the XML of our page, 0 if it doesn't fit
const char *settings_place(const char *xml, int size); // where our page goes in Theme & Background

// ---- home.c: once a frame on Paf's main thread ----
typedef struct Widget Widget;
typedef struct { uint32_t buttons; float tilt_x, tilt_y; int hour, minute, day, month, year; bool stop; } Input;
void home_frame(Config *c, const Names *names, uint32_t names_gen, const Input *in);
extern int home_config_changed; // the buttons changed the view: save it
extern bool home_showing;       // the home screen is in front

// ---- glue.cpp (Paf), or tests/host.c ----
enum { BUSY_POS = 1, BUSY_SCALE = 2, BUSY_COLOR = 4 };
Widget *w_home(void); // the home page, NULL if it isn't there
Widget *w_child(Widget *w, int i);
Widget *w_parent(Widget *w);
int w_count(Widget *w);
uint32_t w_id(Widget *w);
bool w_visible(Widget *w);
bool w_focused(Widget *w);
const float *w_pos(Widget *w);
const float *w_scale(Widget *w);
const float *w_size(Widget *w);
uint32_t w_busy(Widget *w); // SceShell's own animations
void w_set_pos(Widget *w, float x, float y);
void w_set_scale(Widget *w, float x, float y);
void w_set_size(Widget *w, float x, float y);
void w_set_alpha(Widget *w, float a); // with everything inside
void w_set_color(Widget *w, float r, float g, float b, float a);
void w_set_text(Widget *w, const uint16_t *text, int len);
Widget *w_new(Widget *parent, const char *type, uint32_t id, uint32_t style);
void log_line(const char *fmt, ...) __attribute__((format(printf, 1, 2)));

#ifdef __cplusplus
}
#endif
