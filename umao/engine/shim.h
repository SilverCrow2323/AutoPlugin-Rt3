/* What the sources of UMAO! need of the C library, inside a program that has its own. GPL-3.0 */
#ifndef SHIM_H
#define SHIM_H
#include <ctype.h>
#include <stdarg.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#undef isspace
#undef tolower
#undef snprintf
#undef sscanf
static inline int shim_space(int c) { return c == ' ' || (c >= 9 && c <= 13); }
static inline int shim_lower(int c) { return c >= 'A' && c <= 'Z' ? c + 32 : c; }
#define isspace shim_space
#define tolower shim_lower
int shim_print(char *o, size_t n, const char *f, ...) __attribute__((format(printf, 3, 4)));
int shim_scan(const char *s, const char *f, char *id, long long *at); /* "%9s %lld" and nothing else */
#define snprintf shim_print
#define sscanf shim_scan
#define STBI_ASSERT(x) ((void)0)
#define STBIW_ASSERT(x) ((void)0)
#define STBI_NO_THREAD_LOCALS
#define STBI_NO_HDR
#define STBI_NO_LINEAR
#endif
