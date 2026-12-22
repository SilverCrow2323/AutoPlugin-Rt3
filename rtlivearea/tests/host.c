// A home screen on a PC: just enough of Paf's widgets for home.c. Used by test_rtlivearea.py.
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "../src/rla.h"
struct Widget { uint32_t id, style; float pos[4], scale[4], size[4], alpha; int visible, busy, n, freed, focused; float color[4]; Widget *up, *kids[600]; uint16_t text[64]; int len; };
static Widget *root;
int touched_freed, texts_set;
char log_text[20000];
static Widget *ok(Widget *w) { if (w->freed) touched_freed++; return w; }
Widget *h_new(Widget *up, uint32_t id, float x, float y, float size) {
	Widget *w = calloc(1, sizeof *w);
	w->id = id; w->pos[0] = x; w->pos[1] = y; w->size[0] = w->size[1] = size;
	w->scale[0] = w->scale[1] = w->scale[2] = w->alpha = 1; w->visible = 1; for (int i = 0; i < 4; i++) w->color[i] = 1; w->up = up;
	if (up) up->kids[up->n++] = w;
	return w;
}
void h_root(Widget *w) { root = w; }
void h_free(Widget *w) { Widget *u = w->up; for (int i = 0; i < u->n; i++) if (u->kids[i] == w) { memmove(u->kids + i, u->kids + i + 1, (u->n - i - 1) * sizeof(Widget *)); u->n--; } w->freed = 1; }
void h_pos(Widget *w, float x, float y) { w->pos[0] = x; w->pos[1] = y; }
void h_scale(Widget *w, float s) { w->scale[0] = w->scale[1] = s; }
void h_busy(Widget *w, int b) { w->busy = b; }
void h_visible(Widget *w, int v) { w->visible = v; }
float h_get(Widget *w, int k) { return k == 0 ? w->pos[0] : k == 1 ? w->pos[1] : k == 2 ? w->scale[0] : k == 3 ? w->alpha : k == 4 ? w->size[0] : k == 5 ? (float)w->n : w->color[k - 6]; }
void h_focus(Widget *w, int f) { w->focused = f; }
void h_size(Widget *w, float x, float y) { w->size[0] = x; w->size[1] = y; }
Widget *h_kid(Widget *w, int i) { return i < w->n ? w->kids[i] : 0; }
uint32_t h_id(Widget *w) { return w->id; }
int h_text(Widget *w, uint16_t *out) { memcpy(out, w->text, w->len * 2); return w->len; }

Widget *w_home(void) { return root; }
Widget *w_child(Widget *w, int i) { return i >= 0 && i < ok(w)->n ? w->kids[i] : 0; }
Widget *w_parent(Widget *w) { return ok(w)->up; }
int w_count(Widget *w) { return ok(w)->n; }
uint32_t w_id(Widget *w) { return ok(w)->id; }
bool w_visible(Widget *w) { return ok(w)->visible && w->alpha > 0.02f; }
bool w_focused(Widget *w) { return ok(w)->focused; }
void w_set_color(Widget *w, float r, float g, float b, float a) { ok(w)->color[0] = r; w->color[1] = g; w->color[2] = b; w->color[3] = a; }
const float *w_pos(Widget *w) { return ok(w)->pos; }
const float *w_scale(Widget *w) { return ok(w)->scale; }
const float *w_size(Widget *w) { return ok(w)->size; }
uint32_t w_busy(Widget *w) { return ok(w)->busy; }
void w_set_pos(Widget *w, float x, float y) { h_pos(ok(w), x, y); }
void w_set_scale(Widget *w, float x, float y) { ok(w)->scale[0] = x; w->scale[1] = y; }
void w_set_size(Widget *w, float x, float y) { ok(w)->size[0] = x; w->size[1] = y; }
void w_set_alpha(Widget *w, float a) { ok(w)->alpha = a; }
void w_set_text(Widget *w, const uint16_t *t, int len) { memcpy(ok(w)->text, t, len * 2); w->len = len; texts_set++; }
Widget *w_new(Widget *p, const char *type, uint32_t id, uint32_t style) { (void)type; Widget *w = h_new(ok(p), id, 0, 0, 10); w->style = style; return w; }
void log_line(const char *f, ...) { va_list a; va_start(a, f); size_t n = strlen(log_text); vsnprintf(log_text + n, sizeof log_text - n, f, a); va_end(a); }

static int read_at(void *f, uint32_t off, void *out, int size) { if (fseek(f, off, SEEK_SET)) return -1; return (int)fread(out, 1, size, f); }
bool h_load(Names *n, const char *path) { FILE *f = fopen(path, "rb"); if (!f) return false; bool r = names_load(n, read_at, f); fclose(f); return r; }
