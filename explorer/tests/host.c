// The kernel part, on a PC: ux0: and the others are folders of ROOT
#include "../src/core.h"
#undef DIR
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>
char root[256];
int calls, fail_at = -1, fail_with, stop_at = -1;
uint64_t room = 1ull << 40;
Job *stop_job;
static DIR *dirs[64];
static char open_path[64][1024];
static const char *real(const char *p, char *o) {
	const char *c = strchr(p, ':');
	if (!c) return "/nowhere";
	snprintf(o, 1024, "%s/%.*s/%s", root, (int)(c - p), p, c + 1);
	return o;
}
static int bad(void) { return (int)(0x80010000u | (unsigned)errno); }
static void fill(Item *i, struct stat *s) { struct tm t; localtime_r(&s->st_mtime, &t); i->size = (uint64_t)s->st_size; i->dir = S_ISDIR(s->st_mode); if (i->dir) i->size = 0; i->when = (When){(uint16_t)(t.tm_year + 1900), (uint16_t)(t.tm_mon + 1), (uint16_t)t.tm_mday, (uint16_t)t.tm_hour, (uint16_t)t.tm_min, (uint16_t)t.tm_sec}; }
int rxCall(int what, const Call *c) {
	char a[1024], b[1024];
	struct stat s;
	calls++;
	if (calls == fail_at) { if (what == K_UNLIST) { closedir(dirs[c->a]); dirs[c->a] = 0; } if (what == K_CLOSE) close(c->a); return fail_with; } // closed anyway
	if (calls == stop_at && stop_job) stop_job->stop = true;
	if (c->path) real(c->path, a);
	if (c->to) real(c->to, b);
	switch (what) {
	case K_LIST: { DIR *d = opendir(a); if (!d) return bad(); for (int i = 0; i < 64; i++) if (!dirs[i]) { dirs[i] = d; strcpy(open_path[i], a); return i; } abort(); }
	case K_NEXT: { struct dirent *e; do if (!(e = readdir(dirs[c->a]))) return 0; while (!strcmp(e->d_name, ".") || !strcmp(e->d_name, "..")); Item *i = c->out; memset(i, 0, sizeof *i); snprintf(i->name, sizeof i->name, "%s", e->d_name); char p[2048]; snprintf(p, sizeof p, "%s/%s", open_path[c->a], e->d_name); if (stat(p, &s) < 0) return bad(); fill(i, &s); return 1; }
	case K_UNLIST: closedir(dirs[c->a]); dirs[c->a] = 0; return 0;
	case K_STAT: if (stat(a, &s) < 0) return bad(); memset(c->out, 0, sizeof(Item)); fill(c->out, &s); return 0;
	case K_OPEN: { int f = open(a, O_RDONLY); return f < 0 ? bad() : f; }
	case K_CREATE: { int f = open(a, O_WRONLY | O_CREAT | O_EXCL, 0666); return f < 0 ? bad() : f; }
	case K_READ: return (int)read(c->a, c->out, (size_t)c->b);
	case K_PIPE: { static char t[1000]; int n = (int)read(c->a, t, sizeof t); return n > 0 ? (int)write(c->b, t, (size_t)n) : n; }
	case K_CLOSE: return close(c->a);
	case K_MKDIR: return mkdir(a, 0777) < 0 ? bad() : 0;
	case K_RMDIR: return rmdir(a) < 0 ? bad() : 0;
	case K_REMOVE: return unlink(a) < 0 ? bad() : 0;
	case K_RENAME: return rename(a, b) < 0 ? bad() : 0;
	case K_SPACE: *(Space *)c->out = (Space){1ull << 41, room}; return 0;
	}
	return -1;
}
int open_folders(void) { int n = 0; for (int i = 0; i < 64; i++) n += dirs[i] != 0; return n; }
static Folder folder;
static Job job;
int read_folder(const char *p, int sort) { return p[0] ? folder_read(&folder, p, sort) : folder_places(&folder, sort); }
int entries(void) { return folder.count; }
Entry *entry(int i) { return &folder.e[i]; }
int do_job(int what, const char *paths, int count, const char *to) { memset(&job, 0, sizeof job); job.what = what; job.paths = paths; job.count = count; job.to = to; stop_job = &job; return job_run(&job); }
Job *the_job(void) { return &job; }
