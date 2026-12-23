// SettingsDeploy: VitaDeploy's menu as a page of Sony's Settings. page.c builds on a PC too (tests/).
#pragma once
#include <stdint.h>
#include <stdbool.h>
#define VERSION "1.0"
#define CATEGORY "/CONFIG/SDPL"
#define DIR "ur0:data/settingsdeploy"
#define HELPER_PATH DIR "/vd.suprx"

// What the rows of the page keep. In memory only: nothing here has to outlive Settings
enum { V_TARGET, V_TAICFG, V_ENSO, V_BACKUP, V_STORAGE, V_FS, V_ARMED, V_APPS, V_COUNT = V_APPS + 12 };
extern int values[V_COUNT];
extern int page_language;                    // 0 English, 1 Italian
int *value_of(const char *name);
const char *page_text(const char *id);       // the words for our ids, NULL if it isn't ours
int page_rows(char *out, int size);          // the page's XML, 0 if it doesn't fit
const char *page_place(const char *xml, int size); // where it goes: last in the first page of Settings

enum { DO_NOTHING = -1, DO_FILES, DO_QUICK, DO_INSTALL, DO_CLEAN, DO_APPS, DO_NEAR, DO_GRW0, DO_FORMAT, DO_CARD, DO_BATTERY, DO_AVLS, DO_IDU, DO_PRODUCT, DO_REBOOT, DO_HENKAKU, DO_GET, DO_COUNT };
int press_of(const char *id);                // which of these, DO_NOTHING if it isn't ours
bool needs_arming(int what);                 // those that can cost data, or the console

// helper/vd.c: in a file of its own, since it needs VitaDeploy's kernel module to be there when it loads
#define HELPER_MAGIC 0x53445644u
typedef struct { uint32_t magic; int count; struct { int command; uint32_t arg; } c[8]; int *out; } Ask;
int format_device(const char *dev, int fs, bool whole); // format.c
