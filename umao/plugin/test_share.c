#include <assert.h>
#include <stdio.h>
#include <string.h>
#include "share.h"
int main(void) {
  Share s[SHARES]; memset(s, 0, sizeof s); const char *a = "uma0:/app/PCSE00001", *b = "uma0:/patch/PCSE00001", *d1 = "PD001122334455d", *d2 = "PDffeeddccbbaad";
  assert(drive_ok(d1) && !drive_ok(0) && !drive_ok("") && !drive_ok("PD") && !drive_ok("ux0:") && !drive_ok("PD001122334455dd") && !drive_ok("PD00:"));
  assert(!share_of(s, a) && share_leave(s, d1) == 1 && share_leave(s, 0) == 1);          /* not ours: really closed */
  assert(!share_new(s, a, d1) && !share_new(s, b, d2) && share_new(s, a, "ux0:") == -1);
  assert(share_of(s, a) == share_drive(s, d1) && share_of(s, b) == share_drive(s, d2));
  share_of(s, a)->refs++;                                                                 /* the game comes in */
  assert(share_leave(s, d1) == 0 && share_of(s, a) && share_leave(s, d1) == 1 && !share_of(s, a) && share_of(s, b));
  assert(!share_new(s, a, d1) && !share_new(s, a, d2) && !strcmp(share_of(s, a)->drive, d2) && !share_drive(s, d1));  /* mounted again: the old one is over */
  memset(s, 0, sizeof s); char t[32], d[16]; for (int i = 0; i < SHARES + 1; i++) { snprintf(t, 32, "uma0:/app/PCSE%05d", i); snprintf(d, 16, "PD%013d", i); assert(share_new(s, t, d) == (i < SHARES ? 0 : -1)); }
  puts("ok"); return 0;
}
