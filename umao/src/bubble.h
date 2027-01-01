#ifndef BUBBLE_H
#define BUBBLE_H
#include "core.h"
enum { OK, E_SPACE = -100, E_EXISTS, E_READ, E_WRITE, E_STOP, E_LAUNCHER, E_MODULE, E_NOID, E_SYSTEM, E_GAME };
extern int last_code; /* what the system said, for E_SYSTEM */
extern int bubble_notes; /* 1: the update was not linked */
typedef int (*Progress)(const char *file, int64_t done, int64_t all); /* not 0: stop */
int vita_stub_size(const Item *it, int full, int64_t *size);
int vita_bubble(Item *it, int full, Progress f); /* link to uma0, or with full a whole copy */
/* Can the game be read at all? Only reads. 1 for yes, 0 for no, -1 when there is nothing to look at */
typedef struct {
  int raw;       /* the first four bytes of eboot.bin on uma0: 00454353 when it is not encrypted */
  int pfs, head; /* is there sce_pfs; the first four bytes when the system opens the folder */
  int mount;     /* what the system answered */
  int same_eboot, same_pfs, same_sfo; /* is the bubble the same as the game */
  int licence, work, same_licence;    /* the licence on ux0, the one of the game, and are they one */
  int patch, repatch;                 /* 1 on ux0, 2 on uma0 */
} Check;
enum { V_GOOD, V_GAME /* the game on uma0 cannot be read */, V_BUBBLE /* the bubble is not like it */, V_LICENCE, V_UNKNOWN, V_REFUSED /* encrypted: the system does not open it on uma0 */ };
int game_look(const Item *it, Check *c); /* the same, faster: of long files only the size and the ends */
int game_check(const Item *it, Check *c);
int bubble_again(Item *it, Progress f); /* writes the parts of a bubble of ours again, over those that are there */
int bubble_unmarked(const Item *it); int bubble_mark(Item *it); /* a bubble of ours that lost its mark */
const char *psp_launcher(void); /* the bubble of RetroFlow or Vita Launcher, 0 if there is none */
int psp_ready(void);            /* OK, E_LAUNCHER, E_MODULE */
int psp_launch(const Item *it);
int psp_bubble(Item *it);
int64_t tree_size(const char *path);
void bubble_register_emulated_save_id(const char *kind, const char *id);
#endif
