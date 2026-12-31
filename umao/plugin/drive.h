/* UMAO! bridge - the drive that encrypted games are read from. See drive.c. GPL-3.0 */
#ifndef DRIVE_H
#define DRIVE_H
#define DRIVE_NAME "umo0:"
typedef struct { unsigned opens, reads, errors, kb; int last; char name[48]; } Said; /* what was read since the last time, for the log */
typedef struct { int ux0, uma0; } Kinds; /* the kind of storage of the two, -1 if it is not known */

void drive_kinds(Kinds *k);
int drive_ready(int kind);                                     /* makes the drive the first time. < 0: it cannot be */
int drive_made(void);
int drive_path(const char *target, char *out, int size);       /* uma0:/app/ID -> umo0:/M7/app/ID, another number each time */
void drive_said(Said *s);
int drive_direct(const char *file);                            /* 1: files are read without the queue of the system */
int drive_list(const char *target);                            /* reads the names in uma0:/app/ID. How many, < 0: an error */
void drive_drop(const char *target);                           /* one mount less */

/* free of kernel calls */
int name_plain(const char *path, char *out, int size, int *used); /* one piece of a path in capitals, as exFAT compares it. The length it needs */
int name_number(const char *name, int len);                    /* "M7": 7, or -1 */
#endif
