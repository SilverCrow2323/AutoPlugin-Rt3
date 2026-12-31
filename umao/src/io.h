/* Files, the only way this program touches them. There is no function that deletes: on purpose. */
#ifndef IO_H
#define IO_H
#include <stdint.h>
enum { IO_READ, IO_NEW /* create or empty */, IO_KEEP /* write over, never cut */ };
typedef struct { char name[256]; int dir; int64_t size; } Ent;
int io_stat(const char *path, int64_t *size); /* 0 nothing, 1 file, 2 folder */
int io_open(const char *path, int mode);
int io_read(int h, void *p, int n);
int io_write(int h, const void *p, int n);
int io_seek(int h, int64_t at);
void io_close(int h);
int io_opendir(const char *path);
int io_readdir(int h, Ent *e); /* 1 while there is one */
void io_closedir(int h);
int io_mkdir(const char *path);
int io_move(const char *from, const char *to); /* only where there is nothing */
int64_t io_free(const char *dev);
/* made of the above, in core.c */
void *io_load(const char *path, int max, int *len); /* free() it; a 0 is put after the end */
int io_save(const char *path, const void *p, int n); /* writes, then reads it again to compare */
int io_mkdirs(const char *path);
#endif
