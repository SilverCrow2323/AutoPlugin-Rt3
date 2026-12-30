// What the plugin gives to order.suprx, and what it gets back
#pragma once
#include "rla.h"
typedef struct { int error, code; } Answer; // error: -1 for none
typedef struct { const Config *config; Answer *answer; } Order;
#define ORDER_PATH DIR "/order.suprx"
