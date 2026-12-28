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
#define VT_SET_TEXTURE (0x100 / 4)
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

extern "C" void *paf_new(unsigned size) asm("_Znwj");
extern "C" void paf_delete(void *p) asm("_ZdlPv");
// What Paf's SharedPtr is: the object, and who counts its holders. A function that gives one back writes it where its
// first argument points; one that takes it is handed its address
struct Counter { void *object; int holders, weak; void (*end)(void *); };
struct Shared { void *object; Counter *count; };
extern "C" void memory_file(Shared *out, const void *bytes, unsigned size, int *error) asm("_ZN3paf7MemFile4OpenEPKvjPi");
extern "C" void surface_load(void **out, void *pool, const Shared *file, void *option) asm("_ZN3paf5graph7Surface4LoadEPNS0_11SurfacePoolENS_6common9SharedPtrINS_4FileEEEPNS1_10LoadOptionE");
extern "C" int surface_hold(void *self) asm("_ZN3paf5graph7Surface6AddRefEv");
extern "C" int plane_texture(void *self, void **surface, int obj, unsigned index) asm("_ZN3paf2ui5Plane10SetTextureERKNS_13intrusive_ptrINS_5graph7SurfaceEEEij");
extern "C" int text_style(void *self, int what, unsigned from, unsigned len, int value) asm("_ZN3paf2ui4Text17SetStyleAttributeENS_5graph18TextStyleAttributeEjji");
extern "C" int text_layout(void *self, int what, bool value) asm("_ZN3paf2ui4Text18SetLayoutAttributeENS_5graph19TextLayoutAttributeEb");
extern "C" void *default_pool(void) asm("_ZN3paf5gutil21GetDefaultSurfacePoolEv");
extern "C" void pool_ctor(void *self, void *memory, int size, const char *name, const void *option, int type) asm("_ZN3paf5graph11SurfacePoolC1EPviPKcPKNS_6memory13HeapAllocator6OptionENS1_10MemoryTypeE");
extern "C" void surface_release(void *self) asm("_ZN3paf5graph7Surface7ReleaseEv");
typedef void (*PadHandler)(inputdevice::pad::Data *);
extern "C" PadHandler set_pad_handler(PadHandler f) asm("_ZN3paf11inputdevice3pad16SetDeviceHandlerEPFvPNS1_4DataEE");

// Where an import leads, once Paf is there: movw r12 / movt r12 / bx r12
static uint32_t import_target(const void *stub) {
	const uint32_t *w = (const uint32_t *)((uintptr_t)stub & ~(uintptr_t)1);
	if ((w[0] & 0x0FF00000) != 0x03000000 || (w[1] & 0x0FF00000) != 0x03400000) return 0;
	return ((w[1] >> 4 & 0xF000) | (w[1] & 0xFFF)) << 16 | (w[0] >> 4 & 0xF000) | (w[0] & 0xFFF);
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
void *paf_memory(unsigned size) { return paf_new(size); }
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
// Not there for the finger, which goes on to what is under it: without this one of ours with no events of its own
// still stops it. As vtatheme does, on a console
void w_ghost(Widget *w, bool on) {
	static uint32_t detect, look;
	static bool known;
	if (!known) { detect = W(w)->m_hit_detect_mode; look = W(w)->m_hit_find_mode; known = true; }
	W(w)->m_hit_detect_mode = on ? ui::Widget::HIT_DETECT_ALWAYSFAIL : detect;
	W(w)->m_hit_find_mode = on ? ui::Widget::HIT_FIND_WO_CHILDREN : look;
	if (on) w_deaf(w);
}
void w_hear(Widget *w, uint32_t had) { W(w)->m_event_enable |= had & FINGER; }

// Pages in sight of the plugins that can cover the home screen. How many there are when nothing does is
// the least ever seen; the start screen has ids of its own (mkd-ps5shell)
static int least[3] = {99, 99, 99}, now_seen[3];
void w_overlay_none(void) { for (int k = 0; k < 3; k++) least[k] = now_seen[k]; } // what is there now is there always
bool w_overlay(void) {
	static const char *const NAMES[3] = {"impose_plugin", "power_manage_plugin", "ime_plugin"};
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

// Pictures. A console on 3.65 doesn't show a Surface made here and filled from its points (psp2xmb's notes from the console:
// no holders, Copy refused; ours were white squares). What it does show is a PNG that Paf reads from a File, with red, green,
// blue and alpha for each point, never a palette: so the points become one, in memory, and Paf makes the Surface.
// Without our page there is no pool of ours, and SceShell's own has 15 to 47 KB left (measured by originalflava for
// psp2xmb): one on a block of memory of ours, mapped for the GPU, as animbubble (badmanwazzy37) makes it on a console
static void *made_pool(void) {
	static void *pool;
	static bool tried;
	if (tried) return pool;
	tried = true;
	int block;
	void *base = take_gpu_memory("rtlivearea_pool", 512 * 1024, &block);
	int r = base ? sceGxmMapMemory(base, 512 * 1024, (SceGxmMemoryAttribFlags)3) : -1; // read and write
	void *p = r >= 0 ? paf_new(0x100) : 0;
	if (object(p)) {
		sceClibMemset(p, 0, 0x100);
		pool_ctor(p, base, 512 * 1024, "rtlivearea_pool", 0, 0);
		pool = p;
	}
	log_line("pictures: a pool of our own, %08X\n", (unsigned)r);
	return pool;
}
static int room_in(void *pool) { return object(*(void **)pool) ? (int)((graph::SurfacePool *)pool)->GetFreeSize() : 0; }
#define SPARE (24 * 1024) // of SceShell's: Paf stops the console when one is full
static int pools(void **out) { // the first is ours, unless pics.pool is 3
	static void *known[3];
	static int count = -1;
	if (count > 0) { for (int i = 0; i < count; i++) out[i] = known[i]; return count; }
	count = 0;
	Plugin *mine = Plugin::Find("rtlivearea_plugin");
	void *own = object(mine) && object(mine->surface_pool) ? (void *)mine->surface_pool : 0;
	pics.pool = own ? 1 : 2;
	if (!own) own = made_pool();
	if (own) known[count++] = own; else pics.pool = 3;
	void *first = default_pool();
	if (object(first) && first != known[0]) known[count++] = first;
	for (int i = 0; i < count; i++) log_line("pool %d: %d KB free\n", i, room_in(known[i]) / 1024);
	for (int i = 0; i < count; i++) out[i] = known[i];
	return count;
}
static void file_done(Shared *f) {
	Counter *c = f->count;
	if (!f->object || !c || __sync_fetch_and_sub(&c->holders, 1) != 1) return;
	c->end(c->object);
	if (__sync_fetch_and_sub(&c->weak, 1) == 1) paf_delete(c);
}
static void *surface(const void *px, int w, int h) {
	static uint8_t *file;
	void *pool[3];
	int n = pools(pool), code = -1, size = 0;
	if (!file && !object(file = (uint8_t *)paf_new(PLAIN_FILE))) { file = 0; return 0; }
	for (int i = 0; i < n; i++) {
		int room = room_in(pool[i]), need = w * h * 4 + 4096 + (i || pics.pool == 3 ? SPARE : 0);
		if (!i) pics.free_kb = room / 1024;
		if (room < need) continue;
		if (!size && !(size = image_plain((const uint8_t *)px, w, h, file))) return 0;
		Shared from = {0, 0};
		void *s = 0;
		code = 0;
		memory_file(&from, file, (unsigned)size, &code);
		if (code >= 0 && object(from.object) && object(from.count)) surface_load(&s, pool[i], &from, 0);
		file_done(&from);
		if (object(s)) return s;
	}
	pics.code = (unsigned)code;
	static int said;
	if (said < 12) { said++; log_line("picture %dx%d: no room, %08X, %d KB free\n", w, h, (unsigned)code, pics.free_kb); }
	return 0;
}
static uint32_t keep_as; // the next picture that is made is kept under this key
static struct { uint32_t key; void *s; } shared[40];
static bool dress(Widget *w, void *s) {
	static int said;
	int r = plane_texture(w, &s, 0, 0);
	if (keep_as && r >= 0) for (int i = 0; i < 40; i++) if (!shared[i].s) { shared[i].key = keep_as; shared[i].s = s; surface_hold(s); break; }
	if (said < 3 || r < 0) { if (said++ < 12) log_line("picture given: %08X\n", (unsigned)r); }
	surface_release(s); // the widget has its own hold on it
	return r >= 0;
}
// Few pictures for many planes: the same button, the same small picture, is in Paf's memory once. There are about
// 90 KB for all of it. `key` says what it is; the ones that no plane shows any more go when room is needed.
bool w_full(Widget *w, const uint32_t *px, int width, int height) {
	void *s = surface(px, width, height);
	return s && dress(w, s);
}
static int holders(void *s) { return ((graph::Surface *)s)->m_ref_count; }
static int make_room(void) {
	int n = 0;
	for (int i = 0; i < 40; i++) if (shared[i].s && holders(shared[i].s) <= 1) { surface_release(shared[i].s); shared[i].s = 0; shared[i].key = 0; n++; }
	return n;
}
bool w_reuse(Widget *w, uint32_t key) {
	for (int i = 0; i < 40; i++) if (shared[i].s && shared[i].key == key) return plane_texture(w, &shared[i].s, 0, 0) >= 0;
	return false;
}
static uint32_t be(const uint8_t *p) { return (uint32_t)p[0] << 24 | p[1] << 16 | p[2] << 8 | p[3]; }
bool w_picture(Widget *w, const uint8_t *png, int size) { // as image.c writes it: 256 colours, and the points as they are
	static uint32_t px[TILE_SIDE * TILE_SIDE];
	if (!png) { // a white point: the plane's own colour
		static const uint32_t WHITE[16] = {~0u, ~0u, ~0u, ~0u, ~0u, ~0u, ~0u, ~0u, ~0u, ~0u, ~0u, ~0u, ~0u, ~0u, ~0u, ~0u};
		void *s = surface(WHITE, 4, 4);
		return s && dress(w, s);
	}
	int wide = (int)be(png + 16), high = (int)be(png + 20);
	const uint8_t *colour = png + 41, *clear = png + 821, *at = png + 1096;
	if (size < 1100 || wide < 1 || high < 1 || wide * high > TILE_SIDE * TILE_SIDE || at + (wide + 1) * high > png + size) return false;
	for (int y = 0; y < high; y++) for (int x = 0; x < wide; x++) {
		int i = at[y * (wide + 1) + 1 + x];
		px[y * wide + x] = colour[i * 3] | colour[i * 3 + 1] << 8 | colour[i * 3 + 2] << 16 | (uint32_t)clear[i] << 24;
	}
	void *s = surface(px, wide, high);
	return s && dress(w, s);
}
bool w_keep(Widget *w, uint32_t key, const uint8_t *png, int size) {
	bool full = true;
	for (int i = 0; i < 40; i++) full = full && shared[i].s;
	if (full) make_room();
	keep_as = key;
	bool ok = w_picture(w, png, size);
	if (!ok && make_room()) ok = w_picture(w, png, size);
	keep_as = 0;
	return ok;
}
// The families of the fonts that Paf opens by itself: 0 is Sony's own, 2 to 9 are the others in vs0:data/external/font/pvf
void w_font(Widget *w, int family, int len) {
	static bool used;
	static int ok = -1;
	if (!len || (!family && !used)) return;
	used = true;
	if (ok < 0) ok = import_target((const void *)text_style) != 0;
	if (ok) text_style(w, 0, 0, (unsigned)len, family);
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
// ---- a page of our own ----
// As psp2xmb (originalflava) showed: a Paf plugin of ours, loaded while SceShell starts, opens a page above the home
// screen. Its widgets are nobody else's, and its pictures have a pool of their own. The code here is ours.
#define PAGE_PLUGIN "rtlivearea_plugin"
#define PAGE_POOL (768 * 1024) // SceShell has little to spare: 3 MB stopped it in psp2xmb's trials, 512 KB went well
#define ID_PAGE 0x68B41A51u   // name_hash() of the names in page/rtlivearea.xml
#define ID_ROOT 0x4DC5A72Au
static Plugin *page_plugin;
static ui::Scene *page_scene;
static Widget *page_root;
static bool page_shown;

static void set_name(paf::string *s, const char *text) { // Paf copies it: nothing of ours is given away
	uint32_t *v = (uint32_t *)s;
	v[0] = (uint32_t)(uintptr_t)text;
	v[1] = (uint32_t)sceClibStrnlen(text, 64);
}
static void page_param(Plugin::InitParam2 *p) { // draw priority, size of the pool, ...
	uint32_t *v = (uint32_t *)p;
	log_line("page: priority %d, %u KB for pictures by itself\n", (int)v[0], (unsigned)v[1] / 1024);
	v[1] = PAGE_POOL;
}
static void page_started(Plugin *plugin) {
	if (!object(plugin)) { log_line("page: no plugin\n"); return; }
	page_plugin = plugin;
	static uint32_t raw[(sizeof(Plugin::PageOpenParam) + 64) / 4];
	Plugin::PageOpenParam *param = new (raw) Plugin::PageOpenParam;
	IdHolder h;
	const IDParam &id = make_id(&h, ID_PAGE);
	set_name((paf::string *)&id.m_id, "rla_page");
	ui::Scene *scene = plugin->PageOpen(id, *param);
	if (!object(scene)) { log_line("page: not opened\n"); return; }
	int n = scene->GetChildrenNum();
	for (int i = 0; i < n && i < 8; i++) {
		ui::Widget *w = scene->GetChild(i);
		if (object(w) && w_id((Widget *)w) == ID_ROOT) page_root = (Widget *)w;
	}
	page_scene = scene;
	scene->Hide();
	if (page_root) { W(page_root)->SetSize(math::v4(0.0f, 0.0f, 0.0f, 0.0f)); w_ghost(page_root, true); }
	log_line("page: %s, pool %s\n", page_root ? "open" : "without its root", object(plugin->surface_pool) ? "its own" : "none");
}
bool w_page_open(void) {
	static uint32_t raw[(sizeof(Plugin::InitParam) + 64) / 4];
	Plugin::InitParam *param = new (raw) Plugin::InitParam;
	set_name(&param->name, PAGE_PLUGIN);
	set_name(&param->caller_name, "__main__");
	set_name(&param->resource_file, PAGE_PATH);
	param->set_param_func = page_param;
	param->start_func = page_started;
	Plugin::LoadSync(*param);
	return page_root != 0;
}
Widget *w_page(void) { return page_root; }
void w_page_show(bool on) {
	if (!page_scene || on == page_shown) return;
	if (on) page_scene->Show(); else page_scene->Hide();
	page_shown = on;
}
void w_away(Widget *w, bool away) {
	if (away) W(w)->Hide(); else W(w)->Show();
	W(w)->SetActivate(!away);
}
static bool on_page(Widget *w) {
	for (int i = 0; w && page_root && i < 12; i++) { if (w == page_root) return true; w = w_parent(w); }
	return false;
}
static uint32_t page_style(uint32_t theirs) { // the same four, with nothing of Sony's in them
	return theirs == 0xDA7DB816u ? 0x1FA14A7Cu : theirs == 0x19CBEC9Cu ? 0xA95E38B0u : theirs == 0x6CD0050Bu ? 0x120C5443u : 0xB187E587u;
}
static Widget *made(const char *from, Widget *parent, const char *type, uint32_t id, uint32_t style) {
	Plugin *plugin = page_plugin && from[0] == 'r' ? page_plugin : Plugin::Find(from);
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
	bool ours = on_page(parent);
	Widget *w = made(ours ? PAGE_PLUGIN : "topmenu_plugin", parent, type, id, ours ? page_style(style) : style);
	if (w && ours && type[0] == 'p') w_set_color(w, 1, 1, 1, 1);
	if (w && type[0] == 't' && import_target((const void *)text_layout)) text_layout(w, 12, false); // one line: never broken in two
	static uint32_t told[4];
	for (int i = 0; w && type[0] == 't' && i < 4 && told[i] != style; i++) if (!told[i]) { // how this style places its words
		told[i] = style;
		log_line("text style %08X: %dx%d, align %d %d, origin %d %d, anchor %d\n", (unsigned)style, (int)w_size(w)[0], (int)w_size(w)[1], (int)W(w)->m_align_x, (int)W(w)->m_align_y, (int)W(w)->m_origin_x, (int)W(w)->m_origin_y, (int)W(w)->m_anchor_x);
		break;
	}
	return w;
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
