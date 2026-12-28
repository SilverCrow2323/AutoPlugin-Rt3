// RtLiveArea: other ways to show the PS Vita home screen.
// layout.c, names.c, config.c, text.c and home.c know nothing about Paf: they also build on a PC (tests/).
#pragma once
#include <stdint.h>
#include <stdbool.h>
#ifdef __cplusplus
extern "C" {
#endif

#define RLA_VERSION "2.2.1"
#define DIR "ur0:data/rtlivearea"
#define CONFIG_PATH DIR "/config.txt"
#define LOG_PATH DIR "/log.txt"
#define BOOTING_PATH DIR "/booting"   // there until the home has run for 30 s
#define DISABLED_PATH DIR "/disabled" // written after two starts that never got that far, or by Settings
#define TRYING_PATH DIR "/trying"     // there while the first pictures are loaded: a crash there costs only the shapes
#define APPS_PATH DIR "/apps.txt"     // Sony's apps, written by the home screen for Settings
#define PAGE_PATH DIR "/page.rco"     // our own page, written from what is in the plugin
#define PAGING_PATH DIR "/paging"     // there while that page is opened: if the Vita stops there, the next start does without
#define STATUS_PATH DIR "/status.txt" // how the pictures are doing, in words, for the page in Settings
#define VERSION_PATH DIR "/version"   // the one that started last: a new one gets a clean try
#define OPEN_PATH DIR "/open"         // an app Settings wants open
#define BOARD_PATH DIR "/desk.txt"   // the dashboards
#define ICONS_DIR DIR "/icons"
#define APPDB_PATH "ur0:shell/db/app.db"

// ---- config.c ----
enum { VIEW_VITA, VIEW_LABELS, VIEW_TIDY, VIEW_LIST2, VIEW_LIST1, VIEW_HERO, VIEW_HONEY, VIEW_RING,
	VIEW_CROSS, VIEW_FLOW, VIEW_WHEEL, VIEW_DOCK, VIEW_CLOCK, VIEW_STAIRS, VIEW_EDGES, VIEW_WAVE,
	VIEW_STRIP, VIEW_CARDS, VIEW_TILES, VIEW_SHELVES, VIEW_BROWSER, VIEW_COUNT,
	VIEW_PACK = VIEW_COUNT }; // the Vita's own places, without the holes of the hidden apps
#define PAGE_VIEWS 10
#define TITLE_SIZE 25
#define CONFIG_TEXT 3072
#define ID_SIZE 10
#define HIDES 40
#define SHADE_APPS 6
#define SETTINGS_ID "NPXS10015" // the one app that can't be hidden
enum { SHAPE_VITA, SHAPE_SQUARE, SHAPE_ROUND, SHAPE_CIRCLE, SHAPE_HEX, SHAPE_CUT, SHAPE_COUNT };
// A style is a whole home screen. Original is Sony's, untouched; Android, VitaFlix, PSVBBN and OSDPS2 are pages of ours;
// with App an app of the user's choice takes its place. 5 was PSP2XMB until 2.0: now it is only a plugin of its own.
// Custom, our places and shapes for Sony's bubbles, is no longer offered since 1.4: Android draws with what is left of
// it, and the tests still go through it. The numbers are in people's files, so they stay
enum { STYLE_ORIGINAL, STYLE_CUSTOM, STYLE_ANDROID, STYLE_FLIX, STYLE_BBN, STYLE_OLD_XMB, STYLE_APP, STYLE_OSD, STYLE_COUNT };
enum { PAGES_SONY, PAGES_ONE, PAGES_BOARD, PAGES_FLIX, PAGES_BBN, PAGES_APP, PAGES_OSD }; // pages: not in the file, it follows from the style
typedef struct {
	int view, size, labels, text, color, zoom, dim, dots, combo, pages, shape, sort; // Custom's own, but for combo and sort
	int style, menu; // menu: our two buttons in the quick menu
	int a_pages, a_shape, a_size, a_labels, a_text, a_color, a_back, a_font; // Android
	int f_accent, f_art, f_info, f_size, f_font;                              // VitaFlix
	int b_color, b_lights, b_start, b_info, b_font;                           // PS2 BBN
	int shade, tall, glass, music, launch, power, day, q1, q2, q3, q4;    // the panel from above
	int news, feed1, feed2, feed3, feed4, feed5, feed6, feed7, feed8, feed9, feed10, feed11, feed12, feed13, feed14;                   // Vita Discover
	int o_color, intro; // OSDPS2; the animation and the sound a style starts with
	int p_layout, p_widget, p_hide, combo_on; // Preferences: the parts that are in use
	int w1, w2, w3, w4; // the corners of the Vita's own home screen: CORNER_
	int auto_news, auto_info; // AutoPlugin Rt downloads them by itself when it is open
	int page[PAGE_VIEWS]; // 0 as the others, else a view + 1
	char title[PAGE_VIEWS][TITLE_SIZE];
	char hide[HIDES][ID_SIZE]; // apps left out of the home screen, "" where free
	char app[SHADE_APPS][ID_SIZE]; // the panel's own, "" where free
	char launcher[ID_SIZE]; // the app in place of the home screen
} Config;
enum { CORNER_NONE, CORNER_CLOCK, CORNER_DATE, CORNER_BATTERY, CORNER_SPACE, CORNER_COUNT };
typedef struct { const char *key; int offset, most; } Field;
int style_next(int style, int step); // round the styles that can change while the home screen is there
extern const Field FIELDS[];
extern const int FIELD_COUNT;
extern const char *const VIEW_KEYS[VIEW_COUNT];
void config_defaults(Config *c);
void config_parse(Config *c, const char *text, int len);
int config_print(const Config *c, char *out, int size); // the length
int *config_field(Config *c, const char *key, int *most);
void config_style(const Config *c, Config *out); // what the home screen has to follow, with the options of its style in the common fields
bool config_hidden(const Config *c, const char *id);
bool config_hide(Config *c, const char *id, bool hide);

// ---- layout.c ----
#define SLOTS 10
#define PAGE_H 512.0f
typedef struct { float x, y, s, a; } Place;
typedef struct { bool shown, side; float x, y, w, s, a; } Label; // side: text starts at the left. x, y: from its bubble
typedef struct { bool shown; float x, y, w, s; } Spot;
int grid_slot(float x, float y); // 0..9, -1 off the grid
void grid_pos(int slot, float *x, float *y);
bool view_packs(int view);       // closes the holes of a page
bool view_across(int view);      // turns left and right
bool view_follows(int view);     // turns around the selected bubble
Place layout_place(const Config *c, int index, int count, int cursor);
Label layout_label(const Config *c, int index, int count, int cursor);
Spot layout_caption(const Config *c); // the name of the selected bubble
enum { DIR_NONE = -1, DIR_UP, DIR_DOWN, DIR_LEFT, DIR_RIGHT };
int nav_next(const Config *c, uint32_t have, int count, int cursor, int dir); // -1 at the edge
// All the apps on one page
enum { DESK_GRID, DESK_LIST1, DESK_LIST2, DESK_FOLLOW };
int desk_style(const Config *c);
Place desk_place(const Config *c, int index, int cursor, float scroll);
Label desk_label(const Config *c, int index, int cursor, float scroll);
void desk_range(const Config *c, int total, int cursor, float scroll, int *first, int *last); // last: not included
float desk_scroll(const Config *c, int total, int cursor, float scroll); // in rows, so that the cursor is in sight
float desk_limit(const Config *c, int total);
float desk_pitch(const Config *c);
int desk_next(const Config *c, int total, int cursor, int dir);
float fsin(float x);

// ---- names.c ----
// The channels of PS2 BBN and the rows of VitaFlix
enum { GROUP_GAMES, GROUP_HOMEBREW, GROUP_VIDEO, GROUP_MUSIC, GROUP_PHOTO, GROUP_NET, GROUP_SYSTEM, GROUP_COUNT };
#define NAME_MAX 40
#define NAMES_MAX 400
#define PATHS_SIZE 2048
// page: -1 in a folder. id: "" for what isn't an app. path: 0 for ur0:appmeta/<id>/icon0.png
typedef struct { int16_t page; uint8_t slot, len; uint16_t text[NAME_MAX]; char id[ID_SIZE]; uint16_t path; } Name;
typedef struct { int count, path_end; char paths[PATHS_SIZE]; Name list[NAMES_MAX]; } Names;
typedef int (*ReadAt)(void *file, uint32_t offset, void *out, int size);
bool names_load(Names *n, ReadAt read, void *file);
const Name *names_find(const Names *n, int page, int slot);
float text_width(uint16_t letter); // about, at 20 px
int names_fit(const Name *n, float width, uint16_t *out); // cut with "..." at that many px of 20 px text
int names_apps(const Names *n, const Config *c, uint16_t *order, int most); // every app once, in the order of the home screen
int name_group(const Name *a);
void name_icon(const Names *n, const Name *name, char *out, int size);
int utf16_to_8(const uint16_t *s, int len, char *out, int size);
int utf8_to_16(const char *s, int len, uint16_t *out, int most);

// ---- image.c: an app's icon, cut to a shape ----
#define ICON_SIDE 128 // the largest taken
#define IMAGE_WORK (96 * 1024 + (ICON_SIDE * 4 + 1) * ICON_SIDE + 1024)
#define TILE_SIDE 80  // of a square one. Four bytes a point on the console, like every picture there that is known to work
#define ROUND_SIDE 72 // of the others
#define TILE_FILE (57 + 780 + 268 + (TILE_SIDE + 1) * TILE_SIDE + 11 + 12 + 12)
#define GIM_SIDE 80
#define GIM_FILE 7632
// file: a PNG in work[], which is also used to work. Returns the size, 0 if it can't be done.
int image_tile(uint8_t *work, int file, int shape, uint8_t *png); // TILE_FILE
int image_panel(int w, int h, float radius, const uint8_t colour[4], uint8_t *png); // a plain one with round corners
// A large picture (pic0.png), read a piece at a time, made w x h, fading into colour at the left and below
int image_wide(ReadAt read, void *file, uint8_t *work, int w, int h, const uint8_t colour[3], uint32_t *out); // 1, 0 if it can't be done
#define WIDE_W 192
#define WIDE_H 108
#define PLAIN_FILE ((WIDE_W * 4 + 1) * WIDE_H + 128)
int image_plain(const uint8_t *px, int w, int h, uint8_t *png); // the only kind Paf reads: four bytes a point, no palette
int image_light(uint8_t *png);
int image_glyph(int glyph, const uint8_t colour[3], uint8_t *png);              // one of ours, 32 x 32
int image_gim(uint8_t *work, int file, uint8_t *gim);             // GIM_FILE, for Settings
int image_symbol(int glyph, uint8_t r, uint8_t g, uint8_t b, uint8_t *gim); // one of ours, the same way

enum { G_MUTE, G_AWAKE, G_TORCH, G_NEWS, G_GEAR, G_PLAY, G_MOON, G_CAMERA, G_PAUSE, G_PREV, G_NEXT, G_RESTART, G_POWER, G_VOLUME, G_SUN, G_PLUS, G_CLOSE,
	G_PAD, G_NOTE, G_FILM, G_GLOBE, G_TOOLS, G_BOX, G_STYLE, G_DOWN, G_COUNT };
extern const uint8_t GLYPHS[G_COUNT][512];

// ---- news.c: Vita Discover's articles, from RSS and Atom ----
#define FEEDS 14    // built in, a switch each
#define FEEDS_OWN 6 // from feeds.txt: "Name|address"
#define FEEDS_PATH DIR "/feeds.txt"
#define FEEDS_NEW DIR "/feeds/new"    // AutoPlugin Rt has downloaded them: to be read again, without the network
#define NEWS_WHEN DIR "/when_news"    // of AutoPlugin Rt: without it the next ones come at once
#define NEWS_PATH DIR "/news.bin"
#define NEWS_MAX 48
#define NEWS_EACH 8 // of a source
typedef struct { char name[24], url[160]; } Feed;
extern const Feed FEED[FEEDS];
typedef struct { uint32_t when; char title[160], text[320], link[200], source[24]; } Article; // when: minutes, 0 unknown
typedef struct { uint32_t magic; int count; Article a[NEWS_MAX]; } News;
#define NEWS_MAGIC 0x31574E52u
void news_parse(News *n, const char *xml, int size, const char *source); // adds, the latest first
int news_feeds(const Config *c, const char *own, int len, Feed *out);      // those in use, FEEDS + FEEDS_OWN at most
// The user's own, as Settings shows them: a place each, which stays its own while the page is there. "" is a free one
#define OWN_TEXT 192 // "Name|address"
extern Feed own_feeds[FEEDS_OWN];
void own_load(const char *text, int len);
bool own_set(int place, const char *typed);   // an address, with a name before it if one is wanted; empty: away. false: not an address
void own_value(int place, char *out, int size); // as it is to be written again
int own_print(char *out, int size);             // the whole file
uint32_t minutes_of(int year, int month, int day, int hour, int minute);

// ---- info.c: what there is to know about an app ----
#define INFO_DIR DIR "/info" // <title id>.txt, by AutoPlugin or by hand: a short line, then the description
typedef struct { char id[ID_SIZE], version[8], year[5], line[64], text[640]; } Info;
void info_read(Info *i, const char *id, const uint8_t *sfo, int size, const char *text, int len);
// One at a time: the home screen asks, the worker thread answers
typedef struct { volatile int state; char id[ID_SIZE]; bool art; Info info; bool has_art; uint32_t px[WIDE_W * WIDE_H]; uint8_t back[3]; } Card;
extern Card card;

// ---- rco.c: Settings' own pictures, and ours ----
uint32_t name_hash(const char *name); // the first 4 bytes of its SHA-1
typedef struct { char id[ID_SIZE]; } AppId;
#define RCO_MOST (SYMBOLS + APPS_MAX)
int rco_pack(const uint8_t *in, int size, uint8_t *out);
int rco_add(const uint8_t *in, int size, uint8_t *out, int most, const AppId *apps, int count, bool (*gim)(const char *id, uint8_t *out));

// ---- chime.c ----
#define CHIME_FRAMES (48000 * 3)
bool chime(int style, uint32_t at, int16_t *out, int frames);

// ---- keep.c: an app in place of the home screen ----
enum { KEEP_CALM = 600, KEEP_FIRST = 1500, KEEP_LAUNCH = 6000, KEEP_AGAIN = 12000, KEEP_GOOD = 8000 }; // milliseconds
// front: the app on the screen, "" for the home screen. covered: something is above it. held: L is down
typedef struct { uint32_t now; char app[ID_SIZE], front[ID_SIZE]; bool covered, held, app_alive, other_alive; } Seen;
typedef struct { char app[ID_SIZE], other[ID_SIZE]; bool hide, free, in_front, was_app, opened; int tries, falls; uint32_t asked, home_since, front_since; } Keep;
void keep_forget(Keep *k);
bool keep_step(Keep *k, const Seen *s);
#define LAUNCHERS_PATH DIR "/launchers.txt" // the apps to choose from, written by the home screen for Settings
#define WANT_PATH DIR "/want_"               // and "news" or "info": Settings asks AutoPlugin Rt to download them now

// ---- text.c: the Settings page ----
#define LAUNCHERS_MAX 120
extern int launchers_count;
extern AppId launchers[LAUNCHERS_MAX];
void launchers_load(const char *text, int len);
extern int style_now;                           // for the words that depend on it
bool row_belongs(const char *id, int style);    // false: a row of a style that isn't this one
#define APPS_MAX 40
extern int apps_count;
extern AppId apps[APPS_MAX];
extern bool apps_icons; // Settings has our pictures of them
#define SYMBOLS 14
extern const struct Symbol { char id[ID_SIZE]; uint8_t glyph, r, g, b; } SYMBOL[SYMBOLS]; // and of our pages: tex_rla_<id>
extern char pictures_said[200]; // STATUS_PATH
void apps_load(const char *text, int len);
extern int text_language; // 0 English, 1 Italian
const char *text_for(const char *id);           // NULL if the id isn't ours
int settings_rows(char *out, int size);         // the XML of our page, 0 if it doesn't fit
const char *settings_place(const char *xml, int size); // where our page goes in Theme & Background

// ---- home.c: once a frame on Paf's main thread ----
typedef struct Widget Widget;
// How Engram is there: not at all; run by us, between home_release and home_frame; or on its own, out of our reach
enum { ENGRAM_NONE, ENGRAM_INSIDE, ENGRAM_LOOSE };
typedef struct { uint32_t buttons; int engram; bool engram_places; int hour, minute, day, month, year; bool stop;
	int stick_l, stick_r;  // up 1, down -1
	int dir; bool ok, back, touch, covered; float tx, ty;
	int battery; bool charging; int free_mb, total_mb; } Input; // dir: D-pad or left stick. tx, ty: from the middle of the screen, y up
void home_frame(Config *c, const Names *names, uint32_t names_gen, const Input *in);
void corners_frame(const Config *c, const Input *in, bool on); // widgets.c
void home_release(void); // before Engram, or before home_frame: the bubbles as the others left them
extern int home_config_changed; // the buttons changed the view: save it
extern bool home_showing;       // the home screen is in front
extern char home_open[ID_SIZE]; // the app to open
extern bool home_ours;          // a page of ours covers Sony's: Engram has nothing to move
extern bool home_page;          // our own page is the one in use
Widget *home_host(void);        // where the panel, the news and the start animation go
extern bool home_front;         // it has the buttons and the finger
extern bool home_hide;          // with an app in its place: black instead of the bubbles

// ---- intro.c ----
#define INTRO_END 180 // frames
void intro_frame(const Config *c, const Input *in, bool fresh_start);
bool intro_going(void);
extern bool intro_sound;

// ---- over.c: the panel from above and Vita Discover ----
typedef struct { int bright, volume, battery, free_mb; bool charging, awake, playing, track; char ip[16], title[64], artist[64], game[ID_SIZE]; } Sys;
extern Sys sys; // as the worker thread last saw it
enum { ASK_NONE, ASK_BRIGHT, ASK_VOLUME, ASK_PLAY, ASK_NEXT, ASK_PREV, ASK_AWAKE, ASK_SLEEP, ASK_RESTART, ASK_OFF, ASK_NEWS, ASK_LINK };
void sys_ask(int what, int value);
enum { NEWS_IDLE, NEWS_BUSY, NEWS_NO_NET, NEWS_NO_TLS, NEWS_FAILED, NEWS_NO_FEEDS, NEWS_BLOCKED };
extern volatile int news_code; // of the last source that did not answer
extern volatile int news_state;
extern News news_shown;          // what is on the screen
extern volatile int news_gen;    // a new one in news_ready
extern News news_ready;
extern char news_link[200];      // for ASK_LINK
void over_frame(Config *c, const Names *names, uint32_t names_gen, const Input *in);
void over_toast(const char *s); // a few words at the bottom, for a moment
extern const char *const STYLE_NAMES[2][STYLE_COUNT];
bool over_up(void); // it has the buttons and the finger

extern bool over_asked;
Widget *w_quick(void); // the quick menu's contents while it is open
Widget *w_new_quick(Widget *parent, const char *type, uint32_t id, uint32_t style);
// What Paf gets to see of the buttons (its own bits): these taken away, these added
enum { PAF_UP = 1, PAF_DOWN = 2, PAF_LEFT = 4, PAF_RIGHT = 8, PAF_DPAD = 15, PAF_CROSS = 0x10, PAF_CIRCLE = 0x20, PAF_L = 0x400, PAF_R = 0x800 };
extern volatile uint32_t pad_strip, pad_inject;
extern bool home_no_pictures;
// The dashboards: read once, before the first frame, and to be written when they have changed
extern char board_text[4096];
extern volatile int board_changed;
// One icon at a time goes to the worker thread and comes back as a PNG
enum { JOB_NONE, JOB_ASKED, JOB_DONE, JOB_FAILED };
typedef struct { volatile int state; char path[64], id[ID_SIZE]; int shape, size; uint8_t png[TILE_FILE]; } Job;
extern Job job;
typedef struct { int asked, made, unread, no_room, pool, free_kb; unsigned code; } Pictures; // pool: 1 our page's, 2 one we made, 3 only SceShell's
extern Pictures pics;

// ---- glue.cpp (Paf), or tests/host.c ----
enum { BUSY_POS = 1, BUSY_SCALE = 2, BUSY_COLOR = 4 };
Widget *w_home(void); // the home page, NULL if it isn't there
// A page of our own above it, with memory for pictures of its own. Opened once, while SceShell starts
bool w_page_open(void);      // main.c, from the hook
Widget *w_page(void);        // what its widgets hang from, NULL if it could not be opened
void w_page_show(bool on);
void w_away(Widget *w, bool away); // SceShell's: neither seen, touched nor selected
extern const int page_rco_size;
extern const uint8_t page_rco[];
Widget *w_child(Widget *w, int i);
Widget *w_parent(Widget *w);
int w_count(Widget *w);
uint32_t w_id(Widget *w);
bool w_visible(Widget *w);
bool w_focused(Widget *w);
const float *w_pos(Widget *w);
const float *w_scale(Widget *w);
const float *w_size(Widget *w);
const float *w_rot(Widget *w);
void w_set_rot(Widget *w, const float *r);
uint32_t w_busy(Widget *w); // SceShell's own animations
void w_set_pos(Widget *w, float x, float y);
void w_set_scale(Widget *w, float x, float y);
void w_set_size(Widget *w, float x, float y);
void w_set_alpha(Widget *w, float a); // with everything inside
void w_set_color(Widget *w, float r, float g, float b, float a);
void w_set_text(Widget *w, const uint16_t *text, int len);
float w_alpha(Widget *w);
void w_focus_on(Widget *w, bool on);
bool w_focus_is_on(Widget *w);
uint32_t w_deaf(Widget *w);                 // no more touches for it: what it had
void w_hear(Widget *w, uint32_t had);
void w_overlay_none(void);
bool w_overlay(void);                       // quick menu, start screen or keyboard above the home screen
void w_ghost(Widget *w, bool on); // the finger goes through it
bool w_reuse(Widget *w, uint32_t key); // the picture kept under that key, if there is one
bool w_keep(Widget *w, uint32_t key, const uint8_t *png, int size);
bool w_picture(Widget *w, const uint8_t *png, int size); // one of image.c's; NULL: none
bool w_full(Widget *w, const uint32_t *px, int width, int height); // 8 bits each: red first
void w_font(Widget *w, int family, int len); // after its text
Widget *w_new(Widget *parent, const char *type, uint32_t id, uint32_t style);
void *paf_memory(unsigned size); // from the heap SceShell shares with Paf
void *take_memory(const char *name, int size, int *block);
void *take_gpu_memory(const char *name, int size, int *block); // what the CPU writes there the GPU sees at once
void log_line(const char *fmt, ...) __attribute__((format(printf, 1, 2)));

#ifdef __cplusplus
}
#endif
