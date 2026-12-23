// Runs the menu on a PC: files in a folder, buttons from the command line. host ROOT MEMORIES KEYS, or host ROOT undo
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "../src/bb.h"
extern uint32_t *screen;
static char root[256];
static const char *keys, *mem;
static uint32_t px[960 * 544];
static int polls, no_write;
static const char *real(const char *p) { static char b[512]; snprintf(b, 512, "%s/%s", root, p); return b; }
int io_read(const char *p, char *b, int m) { FILE *f = fopen(real(p), "rb"); if (!f) return -1; int n = (int)fread(b, 1, m, f); fclose(f); return n; }
int io_write(const char *p, const char *b, int n) { if (no_write && strstr(p, "storage_config")) return -1; FILE *f = fopen(real(p), "wb"); if (!f) return -1; int r = (int)fwrite(b, 1, n, f); fclose(f); return r; }
int io_remove(const char *p) { return remove(real(p)); }
int plat_has(int m) { return mem[m] == '1'; }
void plat_delay(int ms) { (void)ms; }
unsigned plat_buttons(void) { // X is down when the menu opens, as on the console
	static const char id[] = "udxos"; static const unsigned v[] = { B_UP, B_DOWN, B_X, B_O, B_SQUARE };
	polls++;
	if (polls < 5) return B_X;
	if (polls & 1) return 0;
	if (*keys == '.') return 0;
	if (!*keys) { printf("END\n"); exit(0); }
	const char *k = strchr(id, *keys++);
	return k ? v[k - id] : 0;
}
void plat_show(void) {
	const char *f = getenv("SHOT");
	if (!f) return;
	FILE *o = fopen(f, "wb"); fprintf(o, "P6 960 544 255\n");
	for (int i = 0; i < 960 * 544; i++) { unsigned char c[3] = { px[i], px[i] >> 8, px[i] >> 16 }; fwrite(c, 1, 3, o); }
	fclose(o);
}
int main(int c, char **v) {
	snprintf(root, sizeof root, "%s", v[1]);
	if (c == 3) { printf("undo=%d\n", undo()); return 0; }
	mem = v[2]; keys = v[3]; screen = px; no_write = getenv("NOWRITE") != NULL;
	state_read();
	printf("by=%d ux0=%d zeppelin=%d recovery=%d\n", st.by, st.ux0, st.zeppelin, st.recovery);
	printf("go=%d", menu_run()); printf(" undo_later=%d\n", undo_later);
}
