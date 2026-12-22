// The only file that touches Paf, with the headers of ScePaf-RE (GrapheneCt).
#include <limits>
#define private public
#define protected public
#include <paf.h>
#undef private
#undef protected
#include <psp2/kernel/clib.h>
#include "rla.h"
using namespace paf;

#define HOME_PAGE 0x5E9535B3u // sha1("page_top")
#define VT_SET_STRING (0x11C / 4)
#define PARENT_OFFSET 0x168

static inline ui::Widget *W(Widget *w) { return (ui::Widget *)w; }
static bool object(const void *p) {
	uintptr_t v = (uintptr_t)p;
	return v >= 0x80000000u && v < 0xF0000000u && !(v & 3);
}
static Widget *checked(const void *p) { return object(p) ? (Widget *)p : 0; }

struct IdHolder { uint32_t raw[(sizeof(IDParam) + 3) / 4]; };
static char none[1];
static const IDParam &make_id(IdHolder *h, uint32_t hash) {
	sceClibMemset(h, 0, sizeof *h);
	IDParam *id = (IDParam *)h;
	id->m_id.ptr = none;
	id->m_id.count = 0;
	id->m_idhash = hash;
	return *id;
}

extern "C" {
Widget *w_home(void) {
	Plugin *plugin = Plugin::Find("topmenu_plugin");
	if (!object(plugin)) return 0;
	const uint32_t *v = (const uint32_t *)&plugin->draw_order; // data, size, capacity
	DrawOrderElement *pages = (DrawOrderElement *)v[0];
	if (!object(pages) || v[1] > 64) return 0;
	for (uint32_t i = 0; i < v[1]; i++) {
		ui::Scene *s = pages[i].page;
		if (object(s) && w_id((Widget *)s) == HOME_PAGE) return (Widget *)s;
	}
	return 0;
}
Widget *w_child(Widget *w, int i) { return checked(W(w)->GetChild(i)); }
Widget *w_parent(Widget *w) { return checked(*(void **)((char *)w + PARENT_OFFSET)); }
int w_count(Widget *w) { return W(w)->GetChildrenNum(); }
uint32_t w_id(Widget *w) { return W(w)->GetName().GetIDHash(); }
bool w_visible(Widget *w) { return W(w)->IsVisible(); }
bool w_focused(Widget *w) { return W(w)->IsFocused(); }
const float *w_pos(Widget *w) { return (float *)&W(w)->m_pos; }
const float *w_scale(Widget *w) { return (float *)&W(w)->m_scale; }
const float *w_size(Widget *w) { return (float *)&W(w)->m_size; }
uint32_t w_busy(Widget *w) {
	return (W(w)->FindAnim(ui::Widget::ANIM_MOVE) ? BUSY_POS : 0) | (W(w)->FindAnim(ui::Widget::ANIM_SCALE) ? BUSY_SCALE : 0) |
		(W(w)->FindAnim(ui::Widget::ANIM_COLOR) ? BUSY_COLOR : 0);
}
void w_set_pos(Widget *w, float x, float y) { const float *p = w_pos(w); W(w)->SetPos(math::v4(x, y, p[2], p[3])); }
void w_set_scale(Widget *w, float x, float y) { const float *p = w_scale(w); W(w)->SetScale(math::v4(x, y, p[2], p[3])); }
void w_set_size(Widget *w, float x, float y) { W(w)->SetSize(math::v4(x, y, 0.0f, 0.0f)); }
void w_set_alpha(Widget *w, float a) { W(w)->SetMetaAlpha(a); }
void w_set_color(Widget *w, float r, float g, float b, float a) { W(w)->SetColor(math::v4(r, g, b, a)); }
void w_set_text(Widget *w, const uint16_t *text, int len) {
	struct { const uint16_t *ptr; uint32_t count; void *alloc; } s = {text, (uint32_t)len, 0}; // paf::wstring, only read
	typedef int (*SetString)(void *, const void *);
	((SetString)(*(void ***)w)[VT_SET_STRING])(w, &s);
}
Widget *w_new(Widget *parent, const char *type, uint32_t id, uint32_t style) {
	Plugin *plugin = Plugin::Find("topmenu_plugin");
	if (!object(plugin)) return 0;
	IdHolder a, b;
	return checked(plugin->CreateWidget(W(parent), type, make_id(&a, id), make_id(&b, style)));
}
void paf_every_frame(void (*f)(void *), bool on) {
	if (on) common::MainThreadCallList::Register(f, 0);
	else common::MainThreadCallList::Unregister(f, 0);
}
}
static_assert(__builtin_offsetof(ui::Widget, m_parent) == PARENT_OFFSET, "Widget's layout");
