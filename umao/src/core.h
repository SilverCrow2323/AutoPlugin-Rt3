#ifndef CORE_H
#define CORE_H
#include "io.h"
enum { T_VITA, T_HB, T_PSP, T_PS1 };
enum { K_DIR, K_ISO, K_PBP };
enum { B_NONE, B_LINK /* bubble that starts from uma0 */, B_REAL /* a whole copy is on ux0 */ };
typedef struct {
  int type, kind, bubble, fav; unsigned recent; int64_t size;
  char id[12], bubble_id[12], ver[10], title[128], path[320];
} Item;
extern Item *items; extern int nitems;
#define DATA "ux0:data/umadiver"
#define MARKER "umadiver.txt"
void scan_begin(void);
int scan_step(void); /* 1 while there is more */
extern int scan_total, scan_done;
void item_refresh(Item *it);
/* pictures as they are in the game: 'i' icon, 'b' background */
unsigned char *item_picture(const Item *it, char what, int *len);
int sfo_str(const unsigned char *s, int n, const char *key, char *out, int size);
int sfo_set(unsigned char *s, int n, const char *key, const char *val);
void one_line(char *s);
int same_path(const char *a, const char *b);
#endif
