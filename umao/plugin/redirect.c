/* UMA Diver bridge - path logic. GPL-3.0 */
#include "redirect.h"

static const char *skip(const char *s, const char *word) {
  while (*word)
    if (*s++ != *word++) return 0;
  return s;
}

int parse_mount_path(const char *path, char id[10]) {
  const char *p, *q;
  int kind, i;

  if (!path || !(p = skip(path, "ux0:"))) return -1;
  if (*p == '/') p++;
  if ((q = skip(p, "app/"))) kind = KIND_APP;
  else if ((q = skip(p, "patch/"))) kind = KIND_PATCH;
  else return -1;

  for (i = 0; i < 9; i++) {
    char c = q[i];
    if (!((c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9'))) return -1;
    id[i] = c;
  }
  id[9] = 0;
  q += 9;
  if (*q == '/') q++;
  return *q ? -1 : kind;
}

int build_target(int kind, const char *id, char *out, int size) {
  const char *head = kind == KIND_PATCH ? "uma0:/patch/" : "uma0:/app/";
  int n = 0;
  while (*head) {
    if (n >= size - 1) return -1;
    out[n++] = *head++;
  }
  while (*id) {
    if (n >= size - 1) return -1;
    out[n++] = *id++;
  }
  out[n] = 0;
  return n;
}
