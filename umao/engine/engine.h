#ifndef ENGINE_H
#define ENGINE_H
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
int engine_turn(void);
void engine_hello(void); /* says that it is here */
unsigned plat_up(void);  /* seconds since the console was turned on */
#endif
