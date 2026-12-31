// Runs the menu on a PC: files in a folder, buttons from the command line, a picture for every page.
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <dirent.h>
#include <unistd.h>
#include "../src/zep.h"
static char root[256];
static const char *keys;
static int shots, gone, fail_rename;
static uint32_t px[960 * 544];
static const char *real(const char *p) { static char b[2][512]; static int k; k ^= 1; const char *c = strchr(p, ':'); if (c) snprintf(b[k], 512, "%s/%.*s/%s", root, (int)(c - p + 1), p, c + 1); else snprintf(b[k], 512, "%s/%s", root, p); return b[k]; }
int io_read(const char *p, char *b, int m) { FILE *f = fopen(real(p), "rb"); if (!f) return -1; int n = fread(b, 1, m, f); fclose(f); return n; }
int io_write(const char *p, const char *b, int n, int a) { FILE *f = fopen(real(p), a ? "ab" : "wb"); if (!f) return -1; int r = fwrite(b, 1, n, f); fclose(f); return r; }
int io_rename(const char *a, const char *b) { return fail_rename ? -1 : rename(real(a), real(b)); }
int io_remove(const char *p) { return remove(real(p)); }
// ---- files and the SD card: sd.bin in the root is its first sector
void plat_clock(char o[20]) { strcpy(o, getenv("NOCLOCK") ? "" : "28.12.2026 08:01:02"); }
int64_t io_size(const char *p) { struct stat s; if (stat(real(p), &s)) return -2; return S_ISDIR(s.st_mode) ? -1 : s.st_size; }
int io_exists(const char *p) { return io_size(p) != -2; }
int io_mkdir(const char *p) { return mkdir(real(p), 0777); }
int io_rmdir(const char *p) { return rmdir(real(p)); }
int io_list(const char *d, Item *o, int max) {
	struct __dirstream *h = opendir(real(d)); struct dirent *e; int n = 0;
	if (!h) return -1;
	while (n < max && (e = readdir(h))) if (strcmp(e->d_name, ".") && strcmp(e->d_name, "..") && strlen(e->d_name) < sizeof o->name) {
		char p[600]; struct stat s; snprintf(p, sizeof p, "%s%s%s", real(d), "/", e->d_name); stat(p, &s);
		strcpy(o[n].name, e->d_name); o[n].dir = S_ISDIR(s.st_mode); o[n++].size = s.st_size;
	}
	closedir(h); return n;
}
int io_copy(const char *a, const char *b) { static char t[1 << 20]; int n = io_read(a, t, sizeof t); return n < 0 ? -1 : io_write(b, t, n, 0) == n ? 0 : -1; }
void *plat_memory(int w, int n) { static void *p[4]; free(p[w]); p[w] = n && !getenv("NOMEM") ? malloc(n) : NULL; return p[w]; }
int plat_sector(uint8_t b[512], int w) { return w ? io_write("sd.bin", (char *)b, 512, 0) == 512 ? 0 : -1 : io_read("sd.bin", (char *)b, 512) == 512 ? 0 : -1; }
int plat_usb(int which, int on) { printf("USB %d %d\n", which, on); return which == UX0_CARD ? -1 : 0; }
const char *plat_firmware(void) { return "3.65"; }
static int polls;
unsigned plat_buttons(void) {        // every key is held for one reading and released for the next
	static const char id[] = "udlrxosta<>"; static const unsigned v[] = { B_UP, B_DOWN, B_LEFT, B_RIGHT, B_X, B_O, B_SQUARE, B_TRI, 0, B_L, B_R };
	if (++polls & 1) return 0;
	if (!*keys) { printf("END\n"); exit(0); }
	if (*keys == '.') { return 0; }
	const char *k = strchr(id, *keys++);
	return k ? v[k - id] : 0;
}
void plat_show(void) {
	const char *dir = getenv("SHOTS");
	if (!dir) return;
	char n[300]; snprintf(n, sizeof n, "%s/%03d.ppm", dir, shots++);
	FILE *f = fopen(n, "wb"); fprintf(f, "P6 960 544 255\n");
	for (int i = 0; i < 960 * 544; i++) { unsigned char c[3] = { px[i], px[i] >> 8, px[i] >> 16 }; fwrite(c, 1, 3, f); }
	fclose(f);
}
void plat_delay(int ms) {}
void plat_off(int r) { gone = r + 1; }
int main(int c, char **v) {          // host ROOT why keys
	char n[48];
	snprintf(root, sizeof root, "%s", v[1]); keys = v[3]; screen = px; fail_rename = getenv("NORENAME") != NULL; tui = getenv("TUI") != NULL;
	settings_read();
	log_name(n, 1); log_read(&view, n); prev2_done = !view.exists || view.done;
	log_name(n, 0); log_read(&prev, n); log_rotate(); config_read();
	int why = atoi(v[2]);
	printf("prev n=%d done=%d bad=%d open=%d p2=%d cfg=%d first=%d after=%d\n", prev.n, prev.done, prev.bad, prev.open, prev2_done, cfg.n, cfg.first, kernel_after());
	if (getenv("HELD")) { printf("which=%d\n", keys_which(strtoul(getenv("HELD"), 0, 0))); }
	if (getenv("REPORT")) { log_name(n, 1); log_read(&view, n); report_write(&view, "ur0:tai/zeppelin/frontbericht.txt"); }
	if (getenv("WHY")) {
		static char b[900];
		work_open(); know_open(); issues_read();
		for (int i = 0; i < issues; i++) { issue_text(b, sizeof b, &issue[i]); printf("%s (%s): %s\n", issue[i].file, issue[i].section, b); issue_why(b, sizeof b, &issue[i]); printf("   %s\n", b); }
		know_close(); work_close();
	}
	if (why >= 0) menu_run(why);
	if (getenv("GOOD")) config_good();
	printf("mode=%d ux0=%d gone=%d\n", skip_mode, ux0_choice, gone);
	for (int i = 0; i < cfg.n; i++) printf("%s %s %s on=%d skip=%d\n", must_skip(cfg.line[i].path) ? "SKIP" : "LOAD", cfg.line[i].section, cfg.line[i].path, cfg.line[i].on, cfg.line[i].skip);
}
