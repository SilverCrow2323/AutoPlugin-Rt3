// RtLiveArea Shin (3.0): Sony's own apps, hidden from the home screen from a page of Settings.
// Nothing is drawn or moved on the screen: what changes is where the icons are written, in a copy of the home
// screen's database that takes its place at the next start. order.c, apps.c and page.c build on a PC too (tests/).
#pragma once
#include <stdint.h>
#include <stdbool.h>
#define VERSION "3.0 test 5"
#define NAME "RtLiveArea Shin " VERSION
#define DIR "ur0:data/rtlivearea"
#define CONFIG_PATH DIR "/apps.cfg"
#define APPS_PATH DIR "/system.txt"   // Sony's apps and their names, from the home screen
#define PLACES_PATH DIR "/places.dat" // where the moved icons were
#define LOG_PATH DIR "/log.txt"
#define APPDB "ur0:shell/db/app.db"
// Settings asks, the part in the home screen's process does: only that one surely reaches the database
#define ASK_PATH DIR "/ask"           // a copy, please
#define WORK_PATH DIR "/work.db"      // the copy that is changed
#define COPIED_PATH DIR "/copied"     // how it went: the error, -1 for none, and its number
#define NEW_PATH DIR "/new.db"        // checked, to be put in at the next start
#define NEW_PLACES DIR "/places.new"
#define GO_PATH DIR "/go"             // size and crc of new.db
#define BEFORE_PATH DIR "/before.db"  // the database as it was
#define BEFORE_PLACES DIR "/places.old"
#define TRIAL_PATH DIR "/trial"       // starts since then that did not get to 30 seconds
#define STATE_PATH DIR "/state"       // how the last time went, for the page
#define OPEN_PATH DIR "/open"         // an app to be opened

#define ID_SIZE 10
#define SETTINGS_ID "NPXS10015"       // the one that is never hidden: the way back is in it
#define APPS_MAX 48
#define SLOTS 10
#define PARKED 1000                   // our slots on Sony's page without bubbles start here

// config.c is in page.c: "on=1", "mode=0", "hide=NPXS10000"
enum { MODE_GROUP, MODE_PLACE };
typedef struct { int on, mode, count; char hide[APPS_MAX][ID_SIZE]; } Config;
void config_parse(Config *c, const char *t, int size);
int config_print(const Config *c, char *out, int size);
bool config_hidden(const Config *c, const char *id);
void config_hide(Config *c, const char *id, bool hide);

// order.c
typedef struct { uint32_t key; int32_t page, pos, to_page, to_pos; } Place; // where it was, where we put it
#define PLACES_MAGIC 0x33414C52u
#define PLACES_MAX 1200
typedef struct { uint32_t magic, count; Place list[PLACES_MAX]; } Places;
typedef struct { int hidden, back, moved, left, changed; const char *why; } Report; // left: no room for them, still hidden
struct sqlite3;
bool order_apply(struct sqlite3 *db, const Config *c, const Places *was, Places *now, Report *r, void *memory);
#define ORDER_MEMORY (128 * 1024)

// apps.c: Sony's apps in the database, read straight from the file
typedef int (*ReadAt)(void *file, uint32_t offset, void *out, int size);
int apps_list(ReadAt read, void *file, char *out, int size); // "NPXS10000 near" and a line break each; below 0 when it can't be read

extern int apps_parked; // of those, how many are hidden by us

// page.c
// What the page says about the last time. An error on the way: S_ERROR + its E_ number
enum { S_NONE, S_READY, S_IN, S_NOT_USED, S_HIDDEN, S_SHOWN_AGAIN, S_FELL_BACK, S_COUNT, S_ERROR = 100 };
typedef struct { int what, code, hidden; } State;
extern State page_state;
extern int page_language; // Sony's number: 1 English, 5 Italian
extern Config page_config;
extern int page_error, page_code;
enum { E_FAILED, E_NO_SHELL, E_COPY, E_SQL, E_ORDER, E_NOTHING, E_WRITE, E_COUNT };
void page_apps(const char *t, int size);
extern int app_count;
int page_rows(char *out, int size);
const char *page_place(const char *xml, int size);
const char *page_text(const char *id);
int page_get(const char *name);
bool page_set(const char *name, int value); // true: something to save
enum { DO_NOTHING, DO_APPLY, DO_OPEN };
int page_press(const char *id, const char **app);
