/* UMAO! bridge - a game is mounted twice: once to load its eboot, once as its app0:. A folder can be mounted only once,
 * so the second time the game gets the drive of the first. Which drives are given to whom, and who is the last to leave.
 * Free of kernel calls so that it can be tested on a PC. GPL-3.0 */
#ifndef SHARE_H
#define SHARE_H
#define SHARES 8
#define DRIVE_LEN 16
typedef struct { char drive[DRIVE_LEN], target[32], stub[DRIVE_LEN] /* that of the stand-in, for the eboot */; int refs; } Share;

/* "PD" and up to 13 more signs, closed by a zero: the only names that are ever written over */
int drive_ok(const char *drive);
/* The folder has been mounted as this drive. 0, or -1 when there is no room to remember it */
int share_new(Share *s, const char *target, const char *drive);
void share_stub(Share *s, const char *drive, const char *stub);
/* Another name of the same kind, for a drive of ours */
void own_name(char *drive);
/* The drive that the folder has now, or 0 */
Share *share_of(Share *s, const char *target);
Share *share_drive(Share *s, const char *drive);
/* Somebody leaves the drive. 1: nobody is left, or it is not one of ours: it is really closed. 0: others are still in */
int share_leave(Share *s, const char *drive);
#endif
