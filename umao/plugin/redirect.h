/* UMA Diver bridge - path logic, free of kernel calls so that it can be tested on a PC. GPL-3.0 */
#ifndef REDIRECT_H
#define REDIRECT_H

#define MARKER "umadiver.txt"

enum { KIND_APP, KIND_PATCH };

/* "ux0:app/ID", "ux0:/app/ID", "ux0:patch/ID", with or without a final slash.
 * Returns the kind and fills id, or -1 for every other path. */
int parse_mount_path(const char *path, char id[10]);

/* Writes the path on uma0. Returns its length, or -1 if it does not fit. */
int build_target(int kind, const char *id, char *out, int size);

#endif
