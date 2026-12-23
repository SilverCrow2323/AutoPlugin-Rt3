// Build Boot - shared by the kernel plugin and by the tests on a PC. MIT licence.
#pragma once
#include <stdint.h>
#include <stddef.h>

#define VERSION "1.0"
#define DIR "ur0:tai/buildboot/"
#define SELF "buildboot.skprx"
#define MGR_CFG "ur0:tai/storage_config.txt"
#define YAMT_CFG "ur0:tai/yamt.cfg"
#define TEXT_MAX 0x8000

// platform: kernel.c on the console, host.c in the tests
int io_read(const char *path, char *buf, int max);              // length, or < 0
int io_write(const char *path, const char *buf, int len);
int io_remove(const char *path);
unsigned plat_buttons(void);
void plat_show(void);
void plat_delay(int ms);
void plat_off(int restart);
int plat_has(int memory);                                       // is it in the console now?

enum { B_UP = 1, B_DOWN = 2, B_LEFT = 4, B_RIGHT = 8, B_X = 16, B_O = 32, B_SQUARE = 64, B_TRI = 128, B_L = 256, B_R = 512, B_START = 1024 };
enum { MEM_SD, MEM_CARD, MEM_INTERNAL, MEM_COUNT, MEM_NONE = -1 };
// Who gives the memories their names: StorageMgr reads its file after us, YAMT has already read it when we start
enum { BY_NOBODY, BY_MGR, BY_YAMT, BY_YAMT_FULL };
typedef struct { int by, has[MEM_COUNT], zeppelin, recovery; int ux0; } State; // ux0: what it is now, MEM_NONE if unknown

extern int lang;
extern State st;
extern int undo_later;                                          // the old settings go back once StorageMgr has read ours

// core.c
int put(char *buf, int at, int max, const char *s);
void state_read(void);
int other_memory(int ux0);                                      // what becomes uma0: beside it
int choose(int ux0, int keep);                                  // 0 go on, 1 restart, < 0 it could not be written
int undo(void);                                                 // the settings from before a choice made for one start

// ui.c
enum { DO_GO, DO_RESTART, DO_OFF };
int menu_run(void);
