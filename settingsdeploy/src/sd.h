// Settings Deploy: the tools to set up a console, as a page of Sony's Settings. page.c builds on a PC too (tests/).
#pragma once
#include <stdint.h>
#include <stdbool.h>
#define VERSION "2.0 test 7"
#define CATEGORY "/CONFIG/SDPL"
#define DIR "ur0:data/settingsdeploy"
#define HELPER_PATH DIR "/vd.suprx"

// What the rows of the page keep. In memory only: the switches are off each time Settings starts
enum { V_TARGET, V_ENSO, V_STORAGE, V_FS, V_ARMED, V_ACCEPT, V_ACCEPT2,
	V_APPS, V_PLUGINS = V_APPS + 5, V_COUNT = V_PLUGINS + 5 }; // five of each, chosen from the start
extern int values[V_COUNT];
extern int page_language;                    // Sony's number: 1 English, 5 Italian
int *value_of(const char *name);
const char *page_text(const char *id);       // the words for our ids, NULL if it isn't ours
int page_rows(char *out, int size);          // the page's XML, 0 if it doesn't fit
int page_power(char *out, int size);         // the second page: standby, restart, off
const char *page_power_place(const char *xml, int size); // the last entry of Settings
const char *page_place(const char *xml, int size); // where it goes: in the first page of Settings, below HENkaku's

enum { DO_NOTHING = -1, DO_WHY, DO_CREDITS, DO_FILES, DO_HENKAKU, DO_QUICK, DO_INSTALL, DO_CLEAN, DO_GRW0, DO_FORMAT, DO_BATTERY, DO_AVLS, DO_IDU, DO_PRODUCT, DO_ENGINE, DO_APPS, DO_PLUGINS,
	DO_SUSPEND, DO_REBOOT, DO_OFF, DO_SCREEN, DO_CLOSE, DO_COUNT };
#define WANT_PATH DIR "/want.txt"
int page_wanted(int first, char *out, int size); // what is chosen from V_APPS or V_PLUGINS on, as AutoPlugin Rt:3 reads it
int press_of(const char *id);                // which of these, DO_NOTHING if it isn't ours
int row_switch(const char *id);              // the switch that a row waits for, -1 for none
bool allowed(const char *id);                // not grey
enum { E_FAILED, E_ARM, E_KERNEL, E_NO_SHELL, E_WHY, E_TEST, E_CREDITS, E_NO_APP, E_NOTHING, E_COUNT };
extern int page_error, page_code;            // the words of the next dialog, and the number the console gave

// helper/vd.c: in a file of its own, since it needs the kernel module to be there when it loads
#define HELPER_MAGIC 0x53445644u
typedef struct { uint32_t magic; int count; struct { int command; uint32_t arg; } c[8]; int *out; } Ask;
int format_device(const char *dev, int fs, bool whole); // format.c
