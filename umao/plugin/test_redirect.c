#include <assert.h>
#include <stdio.h>
#include <string.h>
#include "redirect.h"

int main(void) {
  char id[10], out[32], small[12];
  assert(parse_mount_path("ux0:app/PCSE00001", id) == KIND_APP && !strcmp(id, "PCSE00001"));
  assert(parse_mount_path("ux0:/app/PCSE00001/", id) == KIND_APP);
  assert(parse_mount_path("ux0:patch/PCSB00245", id) == KIND_PATCH && !strcmp(id, "PCSB00245"));
  const char *no[] = {"ux0:app/PCSE0000", "ux0:app/PCSE00001/x", "ux0:app/PCSE000012", "ux0:app/pcse00001", "ux0:addcont/PCSE00001",
                      "ux0:user/00/savedata/PCSE00001", "gro0:app/PCSE00001", "uma0:app/PCSE00001", "ux0:", "", 0};
  for (int i = 0; no[i]; i++) assert(parse_mount_path(no[i], id) == -1);
  assert(parse_mount_path(0, id) == -1);
  assert(build_target(KIND_APP, "PCSE00001", out, sizeof out) == 19 && !strcmp(out, "uma0:/app/PCSE00001"));
  assert(build_target(KIND_PATCH, "PCSE00001", out, sizeof out) == 21 && !strcmp(out, "uma0:/patch/PCSE00001"));
  assert(build_target(KIND_APP, "PCSE00001", small, sizeof small) == -1);
  puts("ok");
  return 0;
}
