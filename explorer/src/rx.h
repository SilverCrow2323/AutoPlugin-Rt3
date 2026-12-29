// Explorer ("Esplora Risorse"): a file manager inside Sony's Settings. What the three modules share.
//   rtexplorer.suprx   in config.txt: the entry in Settings, and nothing else until it is pressed
//   rtexplorer_k.skprx     loaded then: Settings may not look into most folders, the kernel can
//   rtexplorer_ui.suprx     loaded then: the pages, drawn by ScePaf as Sony's own are
#pragma once
#include <stdint.h>
#include <stdbool.h>
#define VERSION "1.0"
#define DIR "ur0:data/rtexplorer"
#define PATH_MAX_ 512
#define NAME_MAX_ 256

typedef struct { uint16_t year, month, day, hour, minute, second; } When;
typedef struct { char name[NAME_MAX_]; uint64_t size; When when; uint8_t dir; } Item;
typedef struct { uint64_t total, free; } Space;

// The one call of the kernel part. Numbers below zero are the console's own errors
enum { K_VERSION, K_LIST, K_NEXT, K_UNLIST, K_STAT, K_OPEN, K_CREATE, K_READ, K_PIPE, K_CLOSE, K_MKDIR, K_RMDIR, K_REMOVE, K_RENAME, K_SPACE };
#define K_READY 0x52580100
typedef struct { const char *path, *to; void *out; int a, b; } Call;
#ifdef __cplusplus
extern "C"
#endif
int rxCall(int what, const Call *c);

// What the entry in Settings hands to the pages, and what they give back
typedef struct { uint32_t magic; int (**open)(const char *folder, int language, int system); } Start;
#define START_MAGIC 0x52584531u
