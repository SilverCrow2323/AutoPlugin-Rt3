/* Host-only subset of the Vita kernel I/O file-manager API used by drive.c.
 * The target plugin is built against the real VitaSDK headers. */
#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
/* Do not pull Vita's kernel libc prototypes into a host libc test build. */
#ifndef _PSP2KERN_KERNEL_SYSCLIB_H_
#define _PSP2KERN_KERNEL_SYSCLIB_H_
#endif
#pragma once

#include <psp2kern/types.h>
#include <psp2kern/vfs.h>
#include <psp2kern/io/stat.h>
#include <psp2kern/io/dirent.h>

#define _PSP2KERN_KERNEL_IOFILEMGR_H_

typedef struct SceVfsOpenArgs {
    const char *filename;
    int flags;
    SceMode mode;
} SceVfsOpenArgs;

typedef struct SceVfsPreadArgs {
    SceUID fd;
    void *data;
    SceSize size;
    SceUInt32 padding;
    SceOff offset;
} SceVfsPreadArgs;

typedef struct SceVfsCloseArgs {
    SceUID fd;
} SceVfsCloseArgs;

typedef struct SceIoMount {
    SceVfsMount *mnt;
    int vsh_mount_id;
    char assign_name[0x20];
    SceUInt32 open_entry_count;
    SceBool is_pfs_mount;
    void *implementation_data;
} SceIoMount;

SceUID ksceIoDopen(const char *path);
int ksceIoDread(SceUID fd, SceIoDirent *dir);
int ksceIoDclose(SceUID fd);
int ksceIoGetstat(const char *path, SceIoStat *stat);
SceUID ksceIoOpen(const char *path, int flags, SceMode mode);
SceSSize ksceIoPread(SceUID fd, void *data, SceSize size, SceOff offset);
int ksceIoClose(SceUID fd);
