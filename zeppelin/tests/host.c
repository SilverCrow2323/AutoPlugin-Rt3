// Runs the menu on a PC: files in a folder, buttons from the command line, a picture for every page.
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include "../src/zep.h"
static char root[256];
static const char *keys;
static int shots, gone, fail_rename;
static uint32_t px[960 * 544];
static const char *real(const char *p) { static char b[2][512]; static int k; k ^= 1; snprintf(b[k], 512, "%s/%s", root, p); return b[k]; }
int io_read(const char *p, char *b, int m) { FILE *f = fopen(real(p), "rb"); if (!f) return -1; int n = fread(b, 1, m, f); fclose(f); return n; }
int io_write(const char *p, const char *b, int n, int a) { FILE *f = fopen(real(p), a ? "ab" : "wb"); if (!f) return -1; int r = fwrite(b, 1, n, f); fclose(f); return r; }
int io_rename(const char *a, const char *b) { return fail_rename ? -1 : rename(real(a), real(b)); }
int io_remove(const char *p) { return remove(real(p)); }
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
	if (why >= 0) menu_run(why);
	printf("mode=%d ux0=%d gone=%d\n", skip_mode, ux0_choice, gone);
	for (int i = 0; i < cfg.n; i++) printf("%s %s %s on=%d skip=%d\n", must_skip(cfg.line[i].path) ? "SKIP" : "LOAD", cfg.line[i].section, cfg.line[i].path, cfg.line[i].on, cfg.line[i].skip);
}
