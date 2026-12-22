#pragma once
#include "rla.h"
#define BOARD_PAGES 7
#define COLUMNS 6
#define ROWS 3
#define CELLS (COLUMNS * ROWS)
#define WIDGETS 6 // on a page
#define RECENT 8 // a widget shows the first three
#define BOARD_TEXT 4096
enum { W_APP, W_CLOCK, W_BIGCLOCK, W_DATE, W_BATTERY, W_STORAGE, W_RECENT, W_KINDS };
typedef struct { uint8_t kind, c, r; char id[ID_SIZE]; } Item;
typedef struct { bool drawer; int n; Item item[CELLS]; } Page;
typedef struct { int pages, main; Page page[BOARD_PAGES]; char recent[RECENT][ID_SIZE]; } Board;
extern const char *const WIDGET_KEYS[W_KINDS];
int item_width(int kind); // in cells
int board_at(const Page *p, int c, int r); // the item there, or -1
bool board_fits(const Page *p, int kind, int c, int r, int skip);
bool board_add(Page *p, int kind, int c, int r, const char *id);
bool board_add_free(Page *p, int kind, const char *id);
void board_remove(Page *p, int item);
bool board_new_page(Board *b, int at, bool drawer);
bool board_drop_page(Board *b, int at);
bool board_turn_page(Board *b, int at);
void board_part(const Board *b, int at, int total, int *first, int *count);
void board_recent(Board *b, const char *id);
void board_default(Board *b, const Names *names, const uint16_t *order, int total);
int board_print(const Board *b, char *out, int size);
bool board_parse(Board *b, const char *text, int len);
