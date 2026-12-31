#pragma once
#include <stdint.h>
#include <stddef.h>
typedef int SceUID; typedef size_t SceSize; typedef uint32_t SceUInt32; typedef uint64_t SceUInt64; typedef int64_t SceInt64; typedef struct{int x;} SceIoStat; typedef struct{char drive_id[16];} ScePfsRndDriveId; typedef uintptr_t tai_hook_ref_t;
#define SCE_O_WRONLY 0
#define SCE_O_CREAT 0
#define SCE_O_APPEND 0
#define SCE_O_RDONLY 0
#define KERNEL_PID 0
#define SCE_KERNEL_START_SUCCESS 0
#define SCE_KERNEL_START_FAILED 1
#define SCE_KERNEL_STOP_SUCCESS 0
#define SCE_KERNEL_STOP_CANCEL 1
int real(int which,int n,const void*a,const void*b); 
#define TAI_CONTINUE(t,r,...) ((t)CALL(r,__VA_ARGS__))
#define CALL(r,...) (((int(*)())(void*)(r))(__VA_ARGS__))
int ksceKernelLockMutex(int,int,void*),ksceKernelUnlockMutex(int,int),ksceKernelCreateMutex(const char*,int,int,void*),ksceKernelDeleteMutex(int),ksceIoGetstat(const char*,SceIoStat*),ksceIoOpen(const char*,int,int),ksceIoWrite(int,const void*,int),ksceIoClose(int),ksceIoRead(int,void*,int),ksceIoMkdir(const char*,int);
SceInt64 ksceKernelGetSystemTimeWide(void); SceUID taiHookFunctionExportForKernel(int,tai_hook_ref_t*,const char*,uint32_t,uint32_t,const void*); int taiHookReleaseForKernel(SceUID,tai_hook_ref_t);
