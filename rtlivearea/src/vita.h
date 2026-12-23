// What main.c and settings.c share on the console
#pragma once
void sys_chime(int style); // system.c: the sound a style starts with
#include "rla.h"
void paf_every_frame(void (*f)(void *), bool on);
void paf_every_frame_with(void (*f)(void *), void *arg, bool on);
void paf_buttons(bool on);
void *take_memory(const char *name, int size, int *block);
int read_file(const char *path, char *out, int size);
void write_file(const char *path, const char *text, int n);
bool exists(const char *path);
void find_language(void);
void sys_start(void);
void sys_step(const Config *c, const char *front); // front: the title id of the app in front, "" if none
bool sys_busy(void);
extern volatile bool link_ready;
void settings_start(void);
void settings_stop(void);
