// Explorer: everything that is not a screen. Builds on a PC too (tests/)
#pragma once
#include <stddef.h>
#include "rx.h"
#ifdef __cplusplus
extern "C" {
#endif
enum { KIND_FOLDER, KIND_FILE, KIND_TEXT, KIND_IMAGE, KIND_SOUND, KIND_VIDEO, KIND_ARCHIVE, KIND_PACKAGE, KIND_PLUGIN, KIND_MEMORY, KIND_LOCKED };
enum { SORT_NAME, SORT_DATE, SORT_SIZE, SORT_KIND, SORTS };
typedef struct { const char *name; uint64_t size; When when; uint8_t kind, marked, dir; } Entry;
#define ENTRIES_MAX 4000
#define NAMES_SIZE (384 * 1024)
typedef struct { Entry e[ENTRIES_MAX]; char names[NAMES_SIZE]; int count, used; bool cut; } Folder; // cut: there is more than fits

void folder_clear(Folder *f);
bool folder_add(Folder *f, const Item *i);
int folder_read(Folder *f, const char *path, int sort);     // below 0: the console's error
int folder_places(Folder *f, bool system);                  // the memories that are there, and the ways in
void folder_sort(Folder *f, int sort);
int kind_of(const char *name, bool dir);
int natural(const char *a, const char *b);                  // "2" before "10", capitals or not

int text_len(const char *s);
bool text_same(const char *a, const char *b);
void text_copy(char *out, int size, const char *s);
bool path_join(char *out, int size, const char *folder, const char *name);
bool path_up(char *path);                                   // false if it was the root of a memory
const char *path_name(const char *path);
bool path_inside(const char *path, const char *folder);     // the folder itself counts
bool name_good(const char *name);                           // FAT's rules
void size_text(char *out, int size, uint64_t bytes, char comma);
void when_text(char *out, int size, const When *w);

enum { MAY, IS_SYSTEM, IS_VITAL };
int may_write(const char *folder);                          // MAY or IS_SYSTEM
int may_take(const char *path);                             // delete, move or rename: also IS_VITAL
bool is_delicate(const char *path);                         // it may be done, with a louder question

enum { DO_COPY, DO_MOVE, DO_DELETE, DO_COUNT_ };
enum { R_STOPPED = -1, R_INSIDE = -2, R_ROOM = -3, R_LONG = -4, R_SYSTEM = -5, R_VITAL = -6, R_NAME = -7, R_TAKEN = -8 }; // else the console's error
typedef struct {
	int what, count;                                        // paths, one after the other, each with its zero
	const char *paths, *to;
	volatile bool stop;
	volatile uint64_t done, total;                          // bytes
	volatile int files, all;                                // files and folders
	char now[NAME_MAX_];                                    // the one it is at
	char last[NAME_MAX_];                                   // the name the last one got
	int result;
	char path[PATH_MAX_], other[PATH_MAX_];
} Job;
int job_run(Job *j);
int make_folder(const char *folder, const char *name);
int give_name(const char *path, const char *name);
int file_read(const char *path, char *out, int max);

#define LINES_MAX 6000
int text_lines(const char *text, int size, int wide, int *at, int max); // where each line begins
bool text_is(const char *text, int size);                   // false: not made to be read
#ifdef __cplusplus
}
#endif
