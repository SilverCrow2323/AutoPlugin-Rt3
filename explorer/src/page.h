// The entry in Settings, as XML. Builds on a PC too
#pragma once
#include <stdbool.h>
#define CATEGORY "/CONFIG/RTXP"
enum { PRESS_NONE = -1, PRESS_ALL, PRESS_DATA, PRESS_TAI };
extern int page_console;                            // the console's language, by its own number
extern int page_error;                              // a word, for the last button that did nothing
extern unsigned page_code;                          // and the number the console gave
int page_rows(char *out, int size);                 // 0 if it does not fit
const char *page_text(const char *id);              // 0 if the id is not ours
int page_press(const char *id);
const char *page_place(const char *xml, int size);  // last in the first page of Settings, 0 anywhere else
