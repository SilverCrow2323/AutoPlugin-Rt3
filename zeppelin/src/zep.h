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

enum { B_UP = 1, B_DOWN = 2, B_LEFT = 4, B_RIGHT = 8, B_X = 16, B_O = 32, B_SQUARE = 64, B_TRI = 128, B_L = 256, B_R = 512, B_START = 1024 };

// one line of config.txt that names a plugin
typedef struct {
	char path[PATH_LEN], section[16];
	int at;                 // offset of its line in the file
	uint8_t on, was, skip, kernel, after;
} Line;

// one load written in the log
typedef struct {
	char path[PATH_LEN];
	int id, ret, start;
	uint8_t kernel, ended, skipped;
} Entry;

typedef struct {
	Entry e[LINES];
	int n, done, exists, bad, open;   // open: index of the load that never came back, or -1
	char mount[40];
} Log;

typedef struct {
	Line line[LINES];
	int n, len, first;                // first: 1 when Pit-Stop is in *KERNEL before the others
	char file[40];
} Config;

enum { SKIP_NONE, SKIP_ALL, SKIP_KEEP };
enum { UX0_AUTO, UX0_CARD, UX0_INTERNAL, UX0_SD, UX0_USB, UX0_COUNT };
enum { WHY_KEYS, WHY_STUCK, WHY_LOOP };

extern Config cfg;
extern Log prev, view;
extern char text[TEXT_MAX], text2[TEXT_MAX];
extern int skip_mode, ux0_choice, lang, prev2_done, tui;

// core.c
int str_len(const char *s);
int str_same(const char *a, const char *b);                     // ignores case
const char *file_of(const char *path);
void copy(char *to, const char *from, int max);
int put(char *buf, int at, int max, const char *s);
int put_hex(char *buf, int at, int max, unsigned v);
int put_int(char *buf, int at, int max, int v);
void settings_read(void);
int config_read(void);
int config_save(void);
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

// ui.c
extern uint32_t *screen;
int menu_run(int why);                                          // 0 go on, 1 the console is going off
