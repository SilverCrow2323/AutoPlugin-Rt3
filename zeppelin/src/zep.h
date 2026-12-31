// Tai Zeppelin - shared by the kernel plugin and by the tests on a PC. MIT licence.
#pragma once
#include <stdint.h>
#include <stddef.h>

#define DIR "ur0:tai/zeppelin/"
#define SELF "taizeppelin.skprx"
#define TEXT_MAX 0x10000
#define LINES 200
#define PATH_LEN 112
#define KEEP 5

// platform: kernel.c on the console, host.c in the tests
int io_read(const char *path, char *buf, int max);              // length, or < 0
int io_write(const char *path, const char *buf, int len, int append);
int io_rename(const char *from, const char *to);
int io_remove(const char *path);
unsigned plat_buttons(void);
void plat_show(void);                                           // back buffer to the screen
void plat_delay(int ms);
void plat_off(int restart);
const char *plat_firmware(void);
void plat_clock(char out[20]);                                  // "28.12.2026 08:01:02", empty when there is no clock
typedef struct { char name[100]; int64_t size; uint8_t dir; } Item;
int io_list(const char *dir, Item *out, int max);               // how many, or < 0
int64_t io_size(const char *path);                              // -1: a folder, -2: not there
int io_mkdir(const char *path);
int io_rmdir(const char *path);
int io_copy(const char *from, const char *to);                  // one file, read back in size
int io_exists(const char *path);
void *plat_memory(int which, int size);                         // 0 the file manager, 1 the editor, 2 know.txt, 3 the menu; size zero: gives it back. NULL: there is none
int plat_sector(uint8_t b[512], int write);                     // the first one of the SD in the game slot
int plat_usb(int which, int on);                                // a memory (UX0_..., 5 is ur0:) as a USB drive

enum { B_UP = 1, B_DOWN = 2, B_LEFT = 4, B_RIGHT = 8, B_X = 16, B_O = 32, B_SQUARE = 64, B_TRI = 128, B_L = 256, B_R = 512, B_START = 1024, B_SELECT = 2048 };

// one line of config.txt that names a plugin
typedef struct {
	char path[PATH_LEN], section[16];
	int at;                 // offset of its line in the file; the place where it goes is cfg.slot[]
	uint8_t on, was, skip, kernel, after;
} Line;

// one load written in the log
typedef struct {
	char path[PATH_LEN], hour[9];
	int id, ret, start;
	uint8_t kernel, ended, skipped;
} Entry;

typedef struct {
	Entry e[LINES];
	int n, done, exists, bad, open;   // open: index of the load that never came back, or -1
	int still;                        // everything had loaded, and the picture on the screen never changed after
	char mount[40], day[20];
} Log;

typedef struct {
	Line line[LINES];
	int slot[LINES];                  // the places of the plugins in the file, in order: line[k] is written at slot[k]
	int n, len, first;                // first: 1 when Pit-Stop is in *KERNEL before the others
	char file[40];
} Config;

// settings.txt
typedef struct { unsigned graphic, text; int ux0, wait, fix; } Options;   // buttons of the two menus (0: off), ux0: for every start, seconds, repairs by itself
enum { SKIP_NONE, SKIP_ALL, SKIP_KEEP };
enum { UX0_AUTO, UX0_CARD, UX0_INTERNAL, UX0_SD, UX0_USB, UX0_COUNT };
enum { WHY_KEYS, WHY_STUCK, WHY_LOOP, WHY_STILL, WHY_BAD, WHY_HUNT };

extern Config cfg;
extern Log prev, view;
extern char text[TEXT_MAX], text2[TEXT_MAX], *fresh;            // fresh: only while the menu is open
int work_open(void);                                            // the memory that only the menu needs
void work_close(void);
extern Options opt;
extern int skip_mode, ux0_choice, lang, prev2_done, tui;
extern int restart_for;                                         // something was written that taiHEN reads only at the next start

// core.c
int str_len(const char *s);
int str_same(const char *a, const char *b);                     // ignores case
const char *file_of(const char *path);
void copy(char *to, const char *from, int max);
int put(char *buf, int at, int max, const char *s);
int put_hex(char *buf, int at, int max, unsigned v);
int put_int(char *buf, int at, int max, int v);
void settings_read(void);
int settings_write(void);
unsigned keys_next(unsigned now, unsigned other, int way);      // the next choice of buttons, never the one of the other menu
void keys_name(unsigned keys, char *out, int max, int nice);
int keys_which(unsigned held);                                  // 1 graphic, 2 text, 0 none
int is_core(const char *path);                                  // henkaku, taihen: never turned off
int clashes(uint8_t (*out)[3], int max);                        // pairs of lines that are on and should not be together; [2]: 1 certain, 0 possible
int storage_driver(const char *file);
enum { SD_NONE, SD_GOOD, SD_DIRTY, SD_PART, SD_OTHER };
int sd_judge(const uint8_t *sector);
void report_write(const Log *l, const char *path);
const char *text_of(int s);
void entry_text(char *out, int max, const Entry *e);
int config_read(void);
int config_save(void);
int config_store(int n);                                        // writes the n bytes of `fresh` over config.txt; the old one goes to config.bak
int config_put_back(const char *path);                          // a copy takes the place of config.txt
void config_good(void);                                         // this start went well: a copy of the config.txt it used
int config_changed(void);
int line_move(int at, int way);                                 // within its section: where it is now
int safe_write(const char *path, const char *bak, const char *data, int n);   // copy, new file beside, read back, and only then the change
void config_again(void);                                        // reads it again, what is left out this time stays left out
void log_read(Log *l, const char *path);
void log_name(char *out, int back);
void log_rotate(void);
void log_begin(int id, int kernel, const char *path);
void log_end(int id, int ret, int start);
void log_note(const char *kind, const char *value);
int must_skip(const char *path);
void skip_path(const char *path);
int kernel_after(void);
int is_kernel_line(const char *path);
int entry_bad(const Entry *e);
int is_trouble(const Line *l);                                 // on in config.txt, and it stopped the last start or gave an error
int troubles(void);
int troubles_off(void);                                        // turns them off in config.txt
int entry_reason(const Entry *e);
int stuck_times(const char *path);                              // how many of the starts that were kept it stopped
unsigned bad_mark(void);                                        // a number for the set of plugins with an error, 0 none

// ---- lines of a text in memory: b, *n its length, max the room
int doc_lines(const char *b, int n);
int doc_at(const char *b, int n, int line, int *end);           // offset of a line; *end is before its \r\n
int doc_set(char *b, int *n, int max, int line, const char *s);
int doc_insert(char *b, int *n, int max, int line, const char *s);
void doc_delete(char *b, int *n, int line);
void doc_swap(char *b, int n, int line);                        // with the one below
void doc_get(const char *b, int n, int line, char *out, int max);
int doc_toggle(char *b, int *n, int max, int line);             // puts or takes away its #

// check.c: what AutoPlugin knows (know.txt): P file, title, firmware, pstv, needs, section, text
enum { K_TITLE = 2, K_FW, K_TV, K_NEEDS, K_WHERE, K_TEXT };
typedef struct { const char *a, *b, *why; int sure; } Pair;
void know_open(void);
void know_close(void);
const char *known(const char *file, int what);                  // "" when it is not known
int pair_get(int i, Pair *p);                                   // 0 after the last one; a is NULL for a number to pass over
int cause(char *out, int max, const char *path, const Entry *e);        // why it happened

// what is wrong in the files and in the last start
enum { I_STUCK, I_ERROR, I_MISSING, I_SUSPECT, I_BYTES, I_BROKEN, I_NOTE, I_SECTION, I_LINE, I_NOSECTION, I_KERNEL, I_USER, I_TWICE, I_HENKAKU, I_FIRST, I_LAST, I_ABOVE, I_BOTH, I_BOOTMISS, I_CLASH };
typedef struct { uint8_t kind, safe; short line, to; int why; char file[72], more[48], section[16]; } Issue;   // safe: repaired without asking
#define ISSUES 48
extern Issue *issue;
extern int issues;
int issues_find(const char *b, int n);                          // of a config.txt in memory
void issues_read(void);                                         // of the one that is on the console
void issue_text(char *out, int max, const Issue *x);           // what is wrong, in a few words
void issue_why(char *out, int max, const Issue *x);            // and why, and what the repair does
int issue_repair(int which);                                    // one, or -1 all that need no choice, -2 only the safe ones. How many, < 0 not written
int config_clean(int *n);                                       // `fresh` as taiHEN can read it: how many repairs
int boot_line(const char *b, int n, int line, char path[PATH_LEN]);   // boot_config.txt: 1 a plugin of the user, 2 the same and off, 0 it belongs to the system
int boot_save(const char *b, int n);                            // only if every line of the system is as it was
#define BOOT_FILE "ur0:tai/boot_config.txt"

// the search for the plugin that gives trouble: half of them at every start
int hunt_on(void);
int hunt_begin(void);
int hunt_next(int fine, char found[PATH_LEN]);                  // how many are left; 1: it is `found`, 0: none of them
void hunt_end(void);

// ui.c
extern uint32_t *screen;
void files_page(void);
void edit_page(const char *path);
int menu_run(int why);                                          // 0 go on, 1 the console is going off
