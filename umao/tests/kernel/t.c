#include "main.c"
#include <assert.h>
#include <stdlib.h>
static struct{char d[16],p[40];int in;} M[16]; static int locked; static char logs[90000]; static const char *mark="ux0:app/PCSB01075/umadiver.txt"; static int failstub;
static int m(const char*p,const ScePfsRndDriveId*d,uint64_t a,const void*k,unsigned mode){ assert(!locked); if(mode==0x28)return 0x14; if(failstub&&!strncmp(p,"ux0:",4))return 0x80010010; for(int i=0;i<16;i++)if(M[i].d[0]){ assert(strcmp(M[i].d,d->drive_id)); if(!strcmp(M[i].p,p))return 0x80010010;} for(int i=0;i<16;i++)if(!M[i].d[0]){strcpy(M[i].d,d->drive_id);strcpy(M[i].p,p);return 0;} abort(); }
static int find(const ScePfsRndDriveId*d){for(int i=0;i<16;i++)if(!strcmp(M[i].d,d->drive_id))return i; return -1;}
static int u(const ScePfsRndDriveId*d){assert(!locked);int i=find(d);if(i<0||!d->drive_id[0])return -1;M[i].d[0]=0;M[i].in=0;return 0;}
static int ap(const ScePfsRndDriveId*d,uint64_t a){int i=find(d);assert(i>=0);M[i].in++;return 0;} static int di(const ScePfsRndDriveId*d,uint64_t a){int i=find(d);assert(i>=0);M[i].in--;return 0;}
int ksceKernelLockMutex(int a,int b,void*c){assert(!locked);locked=1;return 0;} int ksceKernelUnlockMutex(int a,int b){assert(locked);locked=0;return 0;} int ksceKernelCreateMutex(const char*a,int b,int c,void*d){return 5;} int ksceKernelDeleteMutex(int a){return 0;}
int ksceIoGetstat(const char*p,SceIoStat*s){return !strcmp(p,mark)||!strcmp(p,"uma0:/app/PCSB01075/sce_sys/param.sfo")?0:-1;} static char way; int ksceIoOpen(const char*p,int a,int b){return strstr(p,"way.txt")?way?4:-1:3;} int ksceIoRead(int f,void*p,int n){*(char*)p=way;return 1;} int ksceIoWrite(int f,const void*p,int n){strncat(logs,p,n);return n;} int ksceIoClose(int f){return 0;} int ksceIoMkdir(const char*a,int b){return 0;}
SceInt64 ksceKernelGetSystemTimeWide(void){return 41000000;}
SceUID taiHookFunctionExportForKernel(int p,tai_hook_ref_t*r,const char*q,uint32_t l,uint32_t n,const void*f){*r=(tai_hook_ref_t)(n==NID_MOUNT?(void*)m:n==NID_UNMOUNT?(void*)u:n==NID_APPROVE?(void*)ap:(void*)di);return 1;} int taiHookReleaseForKernel(SceUID a,tai_hook_ref_t b){return 0;}
/* the drive itself has its own test */ static Kinds kk={0x202,0x203}; static int cannot,seq,mk,direct=1,users,many=31; static Said sd; void drive_kinds(Kinds*k){*k=kk;} int drive_ready(int k){assert(k==(kk.ux0<0?0x202:kk.ux0));if(cannot)return -7;mk=1;return 0;} int drive_made(void){return mk;} int drive_direct(const char*f){assert(!strcmp(f,"uma0:/app/PCSB01075/sce_sys/param.sfo"));return direct;} int drive_list(const char*t){assert(locked&&!strcmp(t,"uma0:/app/PCSB01075"));if(many>=0)users++;return many;} void drive_drop(const char*t){assert(locked&&!strcmp(t,"uma0:/app/PCSB01075")&&users>0);users--;} int drive_path(const char*t,char*o,int z){return snprintf(o,z,"umo0:/M%d%s",++seq,t+5);} void drive_said(Said*s){*s=sd;memset(&sd,0,sizeof sd);}
static int n(void){int c=0;for(int i=0;i<16;i++)c+=M[i].d[0]!=0;return c;}
int main(void){ assert(!module_start(0,0)); static char k[16];
 for(int r=0;r<20;r++){ char rec[292]="ux0:app/PCSB01075"; Drive d={"PD28b22f0ea117d"}; d.drive_id[3]='0'+r%10;
  assert(!mount_patched(rec,&d,1,k,0x14)); assert(!strcmp(rec,"ux0:app/PCSB01075")); assert(n()==2); assert(!strcmp(M[find(&d)].p,"uma0:/app/PCSB01075")); assert(module_stop(0,0)==1);
  assert(mount_patched(rec,&d,1,k,0x28)==0x14); approve_patched(&d,9); for(int i=0;i<16;i++)if(M[i].d[0])assert(M[i].in==1); disapprove_patched(&d,9);
  Drive s={"PDb14e05621bd0d"}; char sv[292]="ux0:/user/00/savedata/PCSB01075"; assert(!mount_patched(sv,&s,1,k,5)); assert(n()==3);
  /* a second one on the same folder */ Drive e={"PD99999f0ea117d"}; char rec2[292]="ux0:app/PCSB01075"; assert(!mount_patched(rec2,&e,1,k,0x14)); assert(!strcmp(e.drive_id,d.drive_id)&&n()==3); assert(!unmount_patched(&e)&&n()==3);
  assert(!unmount_patched(&d)); assert(n()==1); assert(!unmount_patched(&s)); assert(n()==0); }
 failstub=1; { char rec[292]="ux0:app/PCSB01075"; Drive d={"PD28b22f0ea117d"}; assert(!mount_patched(rec,&d,1,k,0x14)&&n()==1); assert(!strcmp(rec,"uma0:/app/PCSB01075")); assert(!unmount_patched(&d)&&n()==0);} failstub=0;
 { char rec[292]="ux0:app/VITASHELL"; Drive d={"PD28b22f0ea117d"}; assert(!mount_patched(rec,&d,1,k,0x14)&&n()==1&&!unmount_patched(&d)&&n()==0);}
 for(int i=0;i<99999;i++){ char a[16]; snprintf(a,16,"PD%08x%05d",i*2654435761u,i); char b[16]; strcpy(b,a); own_name(b); assert(drive_ok(b)&&strcmp(a,b)&&strlen(b)==strlen(a)); }
 assert(!module_stop(0,0)); logs[0]=0;
 for(int r=0;r<12;r++){ /* encrypted: each mount has a folder of its own, and the record follows. In the second way the eboot stays on ux0 */ char a[292]="ux0:app/PCSB01075",b[292]="ux0:app/PCSB01075",w[60]; Drive d={"PD28b22f0ea117d"},e={"PD99999f0ea117d"}; int q=seq; way=r%4==3?'2':r%2?'1':0; int two=way=='2';
  assert(!mount_patched(a,&d,1,k,2)); snprintf(w,60,"umo0:/M%d/app/PCSB01075",q+1); assert(!strcmp(M[find(&d)].p,w)&&!strcmp(a,two?"ux0:app/PCSB01075":w)&&n()==1+two&&users==1);
  approve_patched(&d,9); for(int i=0;i<16;i++)if(M[i].d[0])assert(M[i].in==1); disapprove_patched(&d,9);
  assert(!mount_patched(b,&e,1,k,2)&&users==2&&strcmp(d.drive_id,e.drive_id)); snprintf(w,60,"umo0:/M%d/app/PCSB01075",q+2); assert(!strcmp(M[find(&e)].p,w)&&!strcmp(b,w)); /* the stand-in is taken: the eboot comes from ours */
  sd=(Said){3,40,r==8,900,r==8?(int)0x80010016:0,"APP/PCSB01075/MEDIA/X.CPK"}; assert(!unmount_patched(&d)&&users==1&&!unmount_patched(&e)&&n()==0&&!users); assert(module_stop(0,0)==1); } way=0;
 for(int c=0;c<5;c++){ /* no drive, no list, no direct reads and one queue, uma0 as before */ cannot=c==0; many=c==1?-5:31; direct=c>2; if(c==2||c==4)kk=(Kinds){0x202,0x202}; if(c==3)kk=(Kinds){-1,-1}; int q=seq; char a[292]="ux0:app/PCSB01075"; Drive d={"PD28b22f0ea117d"}; assert(!mount_patched(a,&d,1,k,2)&&n()==1); assert((c>2)==(seq>q)&&(c>2||!strcmp(a,"uma0:/app/PCSB01075")));
  if(c<3){ char b[292]="ux0:app/PCSB01075"; Drive e={"PD99999f0ea117d"}; assert(!mount_patched(b,&e,1,k,2)&&n()==1&&!strcmp(d.drive_id,e.drive_id)&&!unmount_patched(&e)&&n()==1); } assert(!unmount_patched(&d)&&n()==0&&!users); }
 { char rec[292]="ux0:app/PCSG00291"; Drive d={"PD28b22f0ea117d"}; assert(!mount_patched(rec,&d,1,k,2)&&!strcmp(rec,"ux0:app/PCSG00291")&&!unmount_patched(&d)); } /* no mark */
 puts(logs); puts("plugin ok"); }
