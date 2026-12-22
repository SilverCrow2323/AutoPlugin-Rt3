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
#define VT_SET_STRING_OF (0x118 / 4) // of one of the things a widget draws
#define VT_SET_TEXTURE (0x100 / 4)
#define VT_DRAW_OBJ 62
#define FINGER (ui::EV_POINT | ui::EV_TOUCH | ui::EV_GESTURE_SINGLE | ui::EV_GESTURE_MULTI)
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

extern "C" int text_buffer(void *self, const uint16_t **buf, unsigned *len) asm("_ZN3paf5graph7TextObj15GetStringBufferERPKwRj");
extern "C" int text_type(const void *self) asm("_ZNK3paf5graph7TextObj14GetDrawObjTypeEv");
extern "C" void *default_pool(void) asm("_ZN3paf5gutil21GetDefaultSurfacePoolEv");
extern "C" void surface_load(void **out, void *pool, void *buf, long long size, void *option) asm("_ZN3paf5graph7Surface4LoadEPNS0_11SurfacePoolEPvxPNS1_10LoadOptionE");
extern "C" void surface_release(void *self) asm("_ZN3paf5graph7Surface7ReleaseEv");
typedef void (*PadHandler)(inputdevice::pad::Data *);
extern "C" PadHandler set_pad_handler(PadHandler f) asm("_ZN3paf11inputdevice3pad16SetDeviceHandlerEPFvPNS1_4DataEE");

// Where an import leads, once Paf is there: movw r12 / movt r12 / bx r12
static uint32_t import_target(const void *stub) {
	const uint32_t *w = (const uint32_t *)((uintptr_t)stub & ~(uintptr_t)1);
	if ((w[0] & 0x0FF00000) != 0x03000000 || (w[1] & 0x0FF00000) != 0x03400000) return 0;
	return ((w[1] >> 4 & 0xF000) | (w[1] & 0xFFF)) << 16 | (w[0] >> 4 & 0xF000) | (w[0] & 0xFFF);
}
// The text a widget draws as its k-th thing, the way Engram (badmanwazzy37, MIT) finds a button's label
static void *text_of(ui::Widget *w, int k) {
	static uint32_t wanted;
	if (!wanted && !(wanted = import_target((const void *)text_type))) return 0;
	const uint32_t *vt = *(const uint32_t **)w;
	if (!object(vt) || vt[VT_DRAW_OBJ] < 0x80000000u) return 0;
	void *o = ((void *(*)(ui::Widget *, int))vt[VT_DRAW_OBJ])(w, k);
	if (!object(o)) return 0;
	const uint32_t *ovt = *(const uint32_t **)o;
	for (int i = 0; object(ovt) && i < 40; i++) if (ovt[i] == wanted) return o;
	return 0;
}
static bool same_name(const uint16_t *s, unsigned len, const Name *n) { // spaces and line breaks aside
	unsigned i = 0;
	int k = 0, same = 0;
	while (i < len && k < n->len) {
		if (s[i] <= ' ') { i++; continue; }
		if (n->text[k] <= ' ') { k++; continue; }
		if (s[i] != n->text[k]) return false;
		i++; k++; same++;
	}
	return same > 0;
}
static ui::Widget *title_widget(ui::Widget *w, const Name *name, int depth, int *k) {
	for (int i = 0; i < 8; i++) {
		void *o = text_of(w, i);
		const uint16_t *s = 0;
		unsigned len = 0;
		if (o && text_buffer(o, &s, &len) >= 0 && s && len && len < 256 && same_name(s, len, name)) { *k = i; return w; }
	}
	int n = depth < 3 ? w->GetChildrenNum() : 0;
	for (int i = 0; i < n && n <= 16; i++) {
		ui::Widget *c = w->GetChild(i);
		if (object(c) && (c = title_widget(c, name, depth + 1, k))) return c;
	}
	return 0;
}
static void say_tree(ui::Widget *w, int depth) { // what a bubble is made of, once, in the log
	const float *s = (float *)&w->m_size, *p = (float *)&w->m_pos;
	int texts = 0, n = w->GetChildrenNum();
	for (int i = 0; i < 8; i++) if (text_of(w, i)) texts |= 1 << i;
	log_line("  %d: %08X %dx%d at %d,%d texts %x children %d\n", depth, (unsigned)w_id((Widget *)w), (int)s[0], (int)s[1], (int)p[0], (int)p[1], (unsigned)texts, n);
	for (int i = 0; depth < 3 && i < n && n <= 16; i++) if (object(w->GetChild(i))) say_tree(w->GetChild(i), depth + 1);
}

static PadHandler pad_before;
static bool pad_ours;
static void pad_handler(inputdevice::pad::Data *d) { // each reading of the buttons, before Paf uses it
	static uint16_t rest[2] = {128, 128};
	if (d) {
		uint32_t strip = pad_strip;
		if (!strip && !pad_inject) { // the stick's middle, as Paf counts it
			if (d->lx > 100 && d->lx < 156) rest[0] = d->lx;
			if (d->ly > 100 && d->ly < 156) rest[1] = d->ly;
		}
		if (strip & PAF_DPAD) { d->lx = rest[0]; d->ly = rest[1]; }
		d->paddata = (d->paddata & ~strip) | pad_inject;
	}
	if (pad_before && pad_before != pad_handler) pad_before(d);
}

extern "C" {
void paf_buttons(bool on) {
	if (on == pad_ours) return;
	if (on) { pad_before = set_pad_handler(pad_handler); log_line("buttons: handler in, %s before it\n", pad_before ? "one" : "none"); }
	else { PadHandler now = set_pad_handler(pad_before); if (now != pad_handler) set_pad_handler(now); }
	pad_ours = on;
}
float w_alpha(Widget *w) { return W(w)->m_meta_alpha; }
void w_focus_on(Widget *w, bool on) { W(w)->EnableFocusEvent(on); }
bool w_focus_is_on(Widget *w) { return (W(w)->m_event_enable & ui::EV_FOCUS) != 0; }
uint32_t w_deaf(Widget *w) {
	uint32_t had = W(w)->m_event_enable & FINGER;
	if (had) W(w)->m_event_enable &= ~(uint32_t)FINGER;
	return had;
}
void w_hear(Widget *w, uint32_t had) { W(w)->m_event_enable |= had & FINGER; }

// Pages in sight of the plugins that can cover the home screen. How many there are when nothing does is
// the least ever seen; the start screen has ids of its own (mkd-ps5shell)
bool w_overlay(void) {
	static const char *const NAMES[3] = {"impose_plugin", "power_manage_plugin", "ime_plugin"};
	static int least[3] = {99, 99, 99};
	bool over = false;
	for (int k = 0; k < 3; k++) {
		Plugin *plugin = Plugin::Find(NAMES[k]);
		int seen = 0;
		if (object(plugin)) {
			const uint32_t *v = (const uint32_t *)&plugin->draw_order;
			DrawOrderElement *pages = (DrawOrderElement *)v[0];
			for (uint32_t i = 0; object(pages) && v[1] <= 64 && i < v[1]; i++) {
				ui::Scene *s = pages[i].page;
				if (!object(s) || !s->IsVisible()) continue;
				seen++;
				uint32_t id = w_id((Widget *)s);
				if (id == 0x2D42C31Cu || id == 0xA3C0A317u) over = true;
			}
		}
		if (seen < least[k]) least[k] = seen;
		if (seen > least[k]) over = true;
	}
	return over;
}

bool w_picture(Widget *w, const uint8_t *png, int size) {
	void *s = 0;
	if (png) {
		static uint8_t option[0x100] __attribute__((aligned(8))); // as SceShell fills it (mkd-ps5shell)
		sceClibMemset(option, 0, sizeof option);
		option[0x68] = 1;
		*(uint32_t *)(option + 0x6C) = 1;
		*(uint32_t *)(option + 0x84) = 0xFFFFFFFFu;
		void *pool = default_pool();
		if (!object(pool)) return false;
		surface_load(&s, pool, (void *)png, size, option);
		if (!object(s)) { log_line("picture: error %08X\n", *(unsigned *)(option + 0x0C)); return false; }
	}
	typedef int (*SetTexture)(void *, void **);
	((SetTexture)(*(void ***)w)[VT_SET_TEXTURE])(w, &s);
	if (s) surface_release(s); // the widget has its own hold on it
	return true;
}

#define IN_CHILD 0x100
int w_title_hide(Widget *w, const Name *name, int *where, uint16_t *text, int most) {
	static bool said;
	if (!name) return 0;
	int k = 0;
	ui::Widget *t = title_widget(W(w), name, 0, &k);
	if (!said) { said = true; log_line("a bubble, its name %s:\n", !t ? "not found" : t == W(w) ? "its own" : "in a child"); say_tree(W(w), 0); }
	if (!t) { if (!*where) *where = -1; return 0; }
	const uint16_t *s = 0;
	unsigned len = 0;
	text_buffer(text_of(t, k), &s, &len);
	int n = 0;
	for (; n < (int)len && n < most; n++) text[n] = s[n];
	if (t != W(w)) { *where = IN_CHILD; t->SetMetaAlpha(0.0f); return n; }
	*where = k + 1;
	struct { const uint16_t *ptr; uint32_t count; void *alloc; } empty = {(const uint16_t *)L"", 0, 0};
	typedef int (*SetStringOf)(void *, const void *, int);
	((SetStringOf)(*(void ***)w)[VT_SET_STRING_OF])(w, &empty, k);
	return n;
}
void w_title_show(Widget *w, const Name *name, int *where, const uint16_t *text, int len) {
	int k = 0;
	if (*where == IN_CHILD) {
		Name own;
		if (!name) { // from the text itself
			own.len = 0;
			for (int i = 0; i < len && own.len < NAME_MAX; i++) own.text[own.len++] = text[i];
			name = &own;
		}
		ui::Widget *t = title_widget(W(w), name, 0, &k);
		if (t && t != W(w)) t->SetMetaAlpha(1.0f);
	} else if (*where > 0) {
		const uint16_t *now = 0;
		unsigned n = 0;
		void *o = text_of(W(w), *where - 1);
		if (o && text_buffer(o, &now, &n) >= 0 && !n) { // unless SceShell has written it in the meantime
			struct { const uint16_t *ptr; uint32_t count; void *alloc; } s = {text, (uint32_t)len, 0};
			typedef int (*SetStringOf)(void *, const void *, int);
			((SetStringOf)(*(void ***)w)[VT_SET_STRING_OF])(w, &s, *where - 1);
		}
	}
	*where = 0;
}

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
#define QUICK_PLUGIN "power_manage_plugin" // the quick menu's page and what is on it while it is open, as Engram (MIT) found out
#define QUICK_PAGE 0xB4093C4Bu
#define QUICK_ROOT 0xE83F6AF0u
Widget *w_quick(void) {
	Plugin *plugin = Plugin::Find(QUICK_PLUGIN);
	if (!object(plugin)) return 0;
	const uint32_t *v = (const uint32_t *)&plugin->draw_order;
	DrawOrderElement *pages = (DrawOrderElement *)v[0];
	if (!object(pages) || v[1] > 64) return 0;
	for (uint32_t i = 0; i < v[1]; i++) {
		ui::Scene *s = pages[i].page;
		if (!object(s) || w_id((Widget *)s) != QUICK_PAGE || !s->IsVisible()) continue;
		int n = s->GetChildrenNum();
		for (int k = 0; k < n && n <= 8; k++) {
			ui::Widget *c = s->GetChild(k);
			if (object(c) && w_id((Widget *)c) == QUICK_ROOT) return (Widget *)c;
		}
	}
	return 0;
}
static Widget *made(const char *from, Widget *parent, const char *type, uint32_t id, uint32_t style) {
	Plugin *plugin = Plugin::Find(from);
	if (!object(plugin)) return 0;
	IdHolder a, b;
	return checked(plugin->CreateWidget(W(parent), type, make_id(&a, id), make_id(&b, style)));
}
Widget *w_new_quick(Widget *parent, const char *type, uint32_t id, uint32_t style) { return made(QUICK_PLUGIN, parent, type, id, style); }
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
const float *w_rot(Widget *w) { return (float *)&W(w)->m_rot; }
void w_set_rot(Widget *w, const float *r) { W(w)->SetRot(math::v4(r[0], r[1], r[2], r[3])); }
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
	return made("topmenu_plugin", parent, type, id, style);
}
void paf_every_frame_with(void (*f)(void *), void *arg, bool on) {
	if (on) common::MainThreadCallList::Register(f, arg);
	else common::MainThreadCallList::Unregister(f, arg);
}
void paf_every_frame(void (*f)(void *), bool on) {
	if (on) common::MainThreadCallList::Register(f, 0);
	else common::MainThreadCallList::Unregister(f, 0);
}
}
static_assert(__builtin_offsetof(ui::Widget, m_parent) == PARENT_OFFSET, "Widget's layout");
