// What main.c and settings.c share on the console
#pragma once
#include "rla.h"
void paf_every_frame(void (*f)(void *), bool on);
void paf_buttons(bool on);
void *take_memory(const char *name, int size, int *block);
int read_file(const char *path, char *out, int size);
void write_file(const char *path, const char *text, int n);
bool exists(const char *path);
void find_language(void);
void settings_start(void);
void settings_stop(void);
