// Explorer: the pages, on Paf, inside the Settings app. GPL-3.0: how the lists, the menu and the keyboard page are used
// follows File Manager by WolffsRoom, which has been tried on consoles; it follows NetStream by GrapheneCt.
//
// Three rules keep it standing. Widgets are touched only by Paf's own thread. A page is never closed from inside one of
// its widgets' functions: later() does it on the next frame. Files are touched only by a thread of ours, one task at a time.
#define private public
#define protected public
#include <sdk_compat.h>
#include <paf.h>
#undef private
#undef protected
#include <psp2/kernel/sysmem.h>
#include <new>
#include "core.h"
#include "words.h"
#include "ids.h"
using namespace paf;

void *operator new(std::size_t n) { return sce_paf_malloc(n); }
void *operator new[](std::size_t n) { return sce_paf_malloc(n); }
void operator delete(void *p) noexcept { sce_paf_free(p); }
void operator delete[](void *p) noexcept { sce_paf_free(p); }
void operator delete(void *p, std::size_t) noexcept { sce_paf_free(p); }
void operator delete[](void *p, std::size_t) noexcept { sce_paf_free(p); }
extern "C" void *memset(void *d, int v, std::size_t n) { return sceClibMemset(d, v, n); }
extern "C" void *memcpy(void *d, const void *s, std::size_t n) { return sceClibMemcpy(d, s, n); }
extern "C" void __cxa_pure_virtual() { sceKernelExitProcess(0); }

#define PLUGIN "rtexplorer_plugin"
#define POOL (1024 * 1024)       // for pictures: twelve icons, one background
#define PICK (256 * 1024)
#define SCENES 24
#define LIVE 32
enum { TASK_NONE, TASK_READ, TASK_JOB, TASK_TEXT };
enum { ACT_COPY, ACT_MOVE, ACT_PASTE, ACT_DELETE, ACT_RENAME, ACT_MARK, ACT_DETAILS, ACT_MORE, ACT_NEW, ACT_ALL, ACT_NONE, ACT_SORT, ACT_CLOSE, ACT_BY };
typedef void (*Then)(void);

struct Big {                     // one block of memory, taken once
	Folder f;
	char clip[PICK];             // what was copied or cut: paths, one after the other
	union { char pick[PICK]; char text[PICK]; };
	int at[LINES_MAX + 1];
	Job job;
	char where[PATH_MAX_], base[PATH_MAX_], start[PATH_MAX_], focus_on[NAME_MAX_], file[PATH_MAX_];
	char said[900], line[600];
};
struct Ui {
	Big *b;
	Plugin *plugin;
	ui::Scene *files, *menu, *ask, *write, *text;
	ui::ListView *list, *lines;
	int cells, focus, line_cells, language, sort, system, marks;
	int clip_count, clip_move, task, wait, ask_progress, drawn, menu_count;
	uint8_t menu_do[16];
	volatile int done, result;
	SceUID thread;
	bool closing, loading, cut_text;
	Then yes, no;
	void (*written)(const char *);
	ui::Scene *hidden[SCENES];
	int hidden_count, console, reopen;
	ui::Widget *live[LIVE];
	struct { void (*f)(int); int arg; } queue[16];
	int queued;
	intrusive_ptr<graph::Surface> icon[12];
};
static Ui *u;

static void log_line(const char *what, int code) {
	char s[128];
	SceUID f = sceIoOpen(DIR "/log.txt", SCE_O_WRONLY | SCE_O_CREAT | SCE_O_APPEND, 0666);
	if (f < 0) return;
	sceIoWrite(f, s, sceClibSnprintf(s, sizeof s, "%s %08X\n", what, (unsigned)code));
	sceIoClose(f);
}
static bool object(const void *p) { uintptr_t v = (uintptr_t)p; return v >= 0x80000000u && v < 0xF0000000u && !(v & 3); }
static const char *say(int w) { return word(w, u->language); }
static void set(ui::Widget *w, const char *utf8) {
	if (!w) return;
	paf::wstring s;
	common::Utf8ToUtf16(utf8, &s);
	w->SetString(s);
}
static void later(void (*f)(int), int arg = 0) { if (u->queued < 16) { u->queue[u->queued].f = f; u->queue[u->queued++].arg = arg; } }
static void show(ui::Widget *w, bool on) { if (!w) return; if (on) w->Show(common::transition::Type_Reset); else w->Hide(common::transition::Type_Reset); }
static bool busy() { return u->task != TASK_NONE || u->queued || u->closing; }
static bool covered() { return u->menu || u->ask || u->write || u->text; }

typedef void (*Press)(int32_t, ui::Handler *, ui::Event *, void *);
static void on(ui::Scene *page, uint32_t id, uint32_t key, Press f) {
	ui::Widget *w = page->FindChild(id);
	if (!w) { log_line("no widget", (int)id); return; }
	if (key) w->SetKeycode(key);
	w->AddEventCallback(ui::Button::CB_BTN_DECIDE, f, NULL);
}
static ui::Scene *page_open(uint32_t id, bool over) {
	Plugin::PageOpenParam p;
	p.graphics_flag = 0x80;
	p.overwrite_draw_priority = over ? 8 : 7;
	ui::Scene *s = u->plugin->PageOpen(id, p);
	if (!object(s)) { log_line("page not opened", (int)id); return NULL; }
	return s;
}
static void page_close(uint32_t id) {
	Plugin::PageCloseParam p;
	p.fade = false;
	p.fade_time_ms = 0.0f;
	u->plugin->PageClose(id, p);
}
static void under(bool active) { // what a small page covers: the text if it is open, or the files
	if (u->text) u->text->SetActivate(active); else if (u->files) u->files->SetActivate(active);
}

// ---- the thread for files
static int worker(SceSize, void *) {
	Big *b = u->b;
	int r = 0;
	if (u->task == TASK_READ) r = b->where[0] ? folder_read(&b->f, b->where, u->sort) : folder_places(&b->f, u->system != 0);
	else if (u->task == TASK_JOB) r = job_run(&b->job);
	else if (u->task == TASK_TEXT) r = file_read(b->file, b->text, PICK - 1);
	u->result = r;
	u->done = 1;
	return sceKernelExitDeleteThread(0);
}
static bool run(int task) {
	u->task = task;
	u->done = 0;
	SceUID t = sceKernelCreateThread("rtexplorer", worker, 0x10000100, 128 * 1024, 0, 0, NULL);
	int r = t < 0 ? t : sceKernelStartThread(t, 0, NULL);
	if (r >= 0) return true;
	if (t >= 0) sceKernelDeleteThread(t);
	log_line("no thread", r);
	u->task = TASK_NONE;
	return false;
}

// ---- small pages: a question, a job on its way, a name to type, a menu
static void ask_shut() { if (!u->ask) return; page_close(page_ask); u->ask = NULL; u->ask_progress = 0; under(true); }
static void ask_answer(int yes) {
	if (!u->ask) return;
	if (u->ask_progress) { u->b->job.stop = true; return; } // it closes when the job has really stopped
	Then f = yes ? u->yes : u->no;
	ask_shut();
	if (f) f();
}
static void ask_open(const char *title, const char *text, const char *yes, const char *no, Then f, bool progress = false, Then g = NULL) {
	if (u->ask) ask_shut();
	if (!(u->ask = page_open(page_ask, true))) return;
	under(false);
	u->yes = f;
	u->no = g;
	u->ask_progress = progress;
	u->drawn = -1;
	set(u->ask->FindChild(ask_title), title);
	set(u->ask->FindChild(ask_text), text);
	show(u->ask->FindChild(ask_bar), progress);
	ui::Widget *a = u->ask->FindChild(ask_yes), *b = u->ask->FindChild(ask_no);
	set(b, no);
	b->SetKeycode(inputdevice::pad::Data::PAD_ESCAPE);
	b->AddEventCallback(ui::Button::CB_BTN_DECIDE, [](int32_t, ui::Handler *, ui::Event *, void *) { later(ask_answer, 0); }, NULL);
	if (yes) {
		set(a, yes);
		a->AddEventCallback(ui::Button::CB_BTN_DECIDE, [](int32_t, ui::Handler *, ui::Event *, void *) { later(ask_answer, 1); }, NULL);
	} else {
		show(a, false);
		a->SetActivate(false);
		b->SetPos(0.0f, -154.0f, 0.0f);
	}
}
static void tell(const char *title, const char *text) { ask_open(title, text, NULL, say(W_OK), NULL); }
static void failed(const char *title, int r) {
	static const uint8_t WHY[] = {0, W_R_STOPPED, W_R_INSIDE, W_R_ROOM, W_R_LONG, W_R_SYSTEM, W_R_VITAL, W_R_NAME, W_R_TAKEN};
	if (r < 0 && r > -9) { tell(title, say(WHY[-r])); return; }
	sceClibSnprintf(u->b->said, sizeof u->b->said, "%s (%08X)", say(W_R_FAILED), (unsigned)r);
	tell(title, u->b->said);
}

static void write_done(int ok) {
	if (!u->write) return;
	static char typed[NAME_MAX_ * 3];
	typed[0] = 0;
	if (ok) {
		paf::wstring w;
		paf::string s;
		u->write->FindChild(write_box)->GetString(w);
		common::Utf16ToUtf8(w, &s);
		text_copy(typed, sizeof typed, s.c_str());
	}
	page_close(page_write);
	u->write = NULL;
	under(true);
	if (ok && typed[0] && u->written) u->written(typed);
}
static void write_open(const char *title, const char *now, void (*f)(const char *)) {
	if (!(u->write = page_open(page_write, true))) return;
	under(false);
	u->written = f;
	set(u->write->FindChild(write_title), title);
	ui::TextBox *box = static_cast<ui::TextBox *>(u->write->FindChild(write_box));
	set(box, now);
	box->AddEventCallback(ui::TextBox::CB_TEXT_BOX_ENTER_PRESSED, [](int32_t, ui::Handler *, ui::Event *, void *) { later(write_done, 1); }, NULL);
	on(u->write, write_cancel, inputdevice::pad::Data::PAD_ESCAPE, [](int32_t, ui::Handler *, ui::Event *, void *) { later(write_done, 0); });
	box->SetFocusedState(true);
	box->BeginEdit();
}

static void act(int what);
static void menu_answer(int i) {
	if (!u->menu) return;
	page_close(page_menu);
	u->menu = NULL;
	under(true);
	if (i >= 0 && i < u->menu_count) act(u->menu_do[i]);
}
static void menu_open(const uint8_t *what, const uint8_t *words, int n) {
	if (u->menu || !n || !(u->menu = page_open(page_menu, true))) return;
	under(false);
	u->menu_count = n;
	on(u->menu, menu_close, inputdevice::pad::Data::PAD_ESCAPE | inputdevice::pad::Data::PAD_MENU, [](int32_t, ui::Handler *, ui::Event *, void *) { later(menu_answer, -1); });
	ui::Widget *plane = u->menu->FindChild(menu_plane);
	const float high = n > 7 ? 468.0f / n : 60.0f;
	if (!plane) { later(menu_answer, -1); return; }
	plane->SetSize(414.0f, high * n + 12.0f, 0.0f);
	for (int i = 0; i < n; i++) {
		u->menu_do[i] = what[i];
		Plugin::TemplateOpenParam p;
		int had = plane->GetChildrenNum();
		u->plugin->TemplateOpen(plane, n == 1 ? template_menu_single : !i ? template_menu_top : i == n - 1 ? template_menu_bottom : template_menu_middle, p);
		if (plane->GetChildrenNum() <= had) break;
		ui::Widget *w = plane->GetChild(had);
		w->SetName((uint32_t)i + 1);
		w->SetSize(402.0f, high, 0.0f);
		w->SetPos(0.0f, high * (n - 1) / 2.0f - high * i, 0.0f);
		set(w, say(words[i]));
		w->AddEventCallback(ui::Button::CB_BTN_DECIDE, [](int32_t, ui::Handler *self, ui::Event *, void *) { later(menu_answer, (int)static_cast<ui::Widget *>(self)->GetName().GetIDHash() - 1); }, NULL);
	}
	plane->Show(common::transition::Type_Popup4);
}

// ---- the rows
static int place_word(const char *p) {
	static const struct { const char *path; uint8_t w; } P[] = {{"ux0:", W_UX0}, {"ur0:", W_UR0}, {"uma0:", W_UMA0}, {"imc0:", W_IMC0}, {"xmc0:", W_XMC0}, {"grw0:", W_GRW0}, {"gro0:", W_GRO0},
		{"ux0:data", W_DATA}, {"ur0:tai", W_TAI}, {"ux0:picture", W_PICTURES}, {"ux0:music", W_MUSIC}, {"ux0:pspemu", W_PSP}};
	for (unsigned i = 0; i < sizeof P / sizeof *P; i++) if (text_same(p, P[i].path)) return P[i].w;
	return W_LOCKED;
}
static char comma() { return u->language == ENGLISH ? '.' : ','; }
static void row_icon(ui::Widget *button, const Entry *e) {
	static const uint32_t TEX[12] = {tex_folder, tex_file, tex_text, tex_image, tex_sound, tex_video, tex_archive, tex_package, tex_plugin, tex_memory, tex_locked, tex_marked};
	int k = e->marked ? 11 : e->kind;
	if (!u->icon[k].get()) u->icon[k] = u->plugin->GetTexture(TEX[k]);
	if (u->icon[k].get()) button->SetTexture(u->icon[k]);
}
static void row_fill(ui::Widget *item, int i) {
	Big *b = u->b;
	if (!item || i < 0 || i >= b->f.count) return;
	ui::Widget *button = item->FindChild(row_button);
	if (!button) return;
	const Entry *e = &b->f.e[i];
	ui::Widget *bar = button->FindChild(row_bar);
	char size[32], when[32];
	bool memory = !b->where[0], full = memory && e->when.year;
	item->SetName((uint32_t)i + 1);
	set(button->FindChild(row_name), memory ? say(place_word(e->name)) : e->name);
	size_text(size, sizeof size, e->size, comma());
	if (memory) sceClibSnprintf(b->line, sizeof b->line, full ? "%s   %s %s" : "%s", e->name, size, say(W_FREE_OF));
	else { when_text(when, sizeof when, &e->when); sceClibSnprintf(b->line, sizeof b->line, "%s%s%s", e->dir ? "" : size, e->dir || !when[0] ? "" : "   ", when); }
	set(button->FindChild(row_info), b->line);
	set(button->FindChild(row_dots), memory ? "" : "...");
	show(bar, full);
	if (full && bar) {
		float used = (e->when.year - 1) / 1000.0f;
		ui::Widget *fill = bar->FindChild(row_bar_fill);
		if (fill) { fill->SetSize(200.0f * used, 8.0f, 0.0f); if (used > 0.9f) fill->SetColor(1.0f, 0.4f, 0.35f, 1.0f); else fill->SetColor(0.35f, 0.72f, 1.0f, 1.0f); }
	}
	row_icon(button, e);
}
static int row_of(ui::Widget *button) { // which one a button belongs to, -1 if it is of no use now
	ui::Widget *item = button ? button->GetParent() : NULL;
	int i = item ? (int)item->GetName().GetIDHash() - 1 : -1;
	return u->files && i >= 0 && i < u->b->f.count && i < u->cells ? i : -1;
}
// Those in sight, as the list says it uses them. Never looked for among its children: that is its own business
static void live_drop(ui::Widget *button) { for (int i = 0; i < LIVE; i++) if (u->live[i] == button) u->live[i] = NULL; }
static void live_add(ui::Widget *button) {
	if (!button) return;
	live_drop(button);
	for (int i = 0; i < LIVE; i++) if (!u->live[i]) { u->live[i] = button; return; }
}
static void rows_again() {
	for (int i = 0; i < LIVE; i++) { int n = row_of(u->live[i]); if (n >= 0) row_icon(u->live[i], &u->b->f.e[n]); }
}
static void headline() {
	Big *b = u->b;
	set(u->files->FindChild(files_title), b->where[0] ? b->where : entry_name(u->console));
	char *o = b->line;
	int left = sizeof b->line;
	*o = 0;
#define ADD(...) do { int n = sceClibSnprintf(o, left, __VA_ARGS__); if (n > 0 && n < left) { o += n; left -= n; } } while (0)
	if (b->where[0] && may_write(b->where) != MAY) ADD("%s", say(W_LOCKED));
	if (b->f.cut) { if (o != b->line) ADD("   "); ADD(say(W_TOO_MANY), b->f.count); }
	if (u->marks) { if (o != b->line) ADD("   "); ADD("%d %s", u->marks, say(W_MARKED)); }
	if (u->clip_count) { if (o != b->line) ADD("   "); ADD("%d %s", u->clip_count, say(u->clip_move ? W_READY_MOVE : W_READY_COPY)); }
#undef ADD
	set(u->files->FindChild(files_under), b->line);
}
static void open_entry(int i);
static void options(int i);
static void mark(int i) {
	if (i < 0 || i >= u->b->f.count || !u->b->where[0]) return;
	Entry *e = &u->b->f.e[i];
	e->marked = !e->marked;
	u->marks += e->marked ? 1 : -1;
	rows_again();
	headline();
}
class Rows : public ui::listview::ItemFactory {
public:
	ui::ListItem *Create(CreateParam &p) override {
		if (!u->files || p.cell_index < 0 || p.cell_index >= u->b->f.count) return new ui::ListItem(p.parent, 0);
		Plugin::TemplateOpenParam t;
		int had = p.parent->GetChildrenNum();
		u->plugin->TemplateOpen(p.parent, template_row, t);
		if (p.parent->GetChildrenNum() <= had) return new ui::ListItem(p.parent, 0);
		ui::Widget *item = p.parent->GetChild(p.parent->GetChildrenNum() - 1), *button = item->FindChild(row_button);
		row_fill(item, p.cell_index);
		if (!button) return static_cast<ui::ListItem *>(item);
		live_add(button);
		button->AddEventCallback(ui::Handler::CB_STATE_TERM, [](int32_t, ui::Handler *self, ui::Event *, void *) { live_drop(static_cast<ui::Widget *>(self)); }, NULL);
		button->AddEventCallback(ui::Button::CB_BTN_DECIDE, [](int32_t, ui::Handler *self, ui::Event *, void *) {
			int i = row_of(static_cast<ui::Widget *>(self));
			if (i >= 0 && !busy() && !covered()) { u->focus = i; later(u->marks ? mark : open_entry, i); }
		}, NULL);
		button->AddEventCallback(ui::Handler::CB_FOCUS_IN, [](int32_t, ui::Handler *self, ui::Event *, void *) { int i = row_of(static_cast<ui::Widget *>(self)); if (i >= 0) u->focus = i; }, NULL);
		ui::Widget *more = button->FindChild(row_more);
		if (more) more->AddEventCallback(ui::Button::CB_BTN_DECIDE, [](int32_t, ui::Handler *self, ui::Event *, void *) {
			int i = row_of(static_cast<ui::Widget *>(self)->GetParent());
			if (i >= 0 && !busy() && !covered()) { u->focus = i; later(options, i); }
		}, NULL);
		return static_cast<ui::ListItem *>(item);
	}
	void Start(StartParam &p) override { show(p.list_item, true); if (u->files) { row_fill(p.list_item, p.cell_index); live_add(p.list_item->FindChild(row_button)); } } // rows are used again
	void Stop(StopParam &p) override { live_drop(p.list_item->FindChild(row_button)); }
};

// ---- going from folder to folder
static void empty_list() {
	if (u->cells) u->list->DeleteCell(0, 0, u->cells);
	u->cells = 0;
	for (int i = 0; i < LIVE; i++) u->live[i] = NULL; // gone, whether each one said so or not
}
static void go(const char *folder, const char *focus) {
	Big *b = u->b;
	if (folder != b->where) text_copy(b->where, sizeof b->where, folder);
	text_copy(b->focus_on, sizeof b->focus_on, focus);
	u->list->SetActivate(false);
	empty_list();
	u->marks = 0;
	u->focus = -1;
	folder_clear(&b->f);
	show(u->files->FindChild(files_empty), false);
	headline();
	static_cast<ui::BusyIndicator *>(u->files->FindChild(files_busy))->Start();
	if (!run(TASK_READ)) { u->result = R_LONG; u->task = TASK_READ; u->done = 1; }
}
static void arrived() {
	Big *b = u->b;
	static_cast<ui::BusyIndicator *>(u->files->FindChild(files_busy))->Stop();
	int i = 0;
	for (int k = 0; b->focus_on[0] && k < b->f.count; k++) if (text_same(b->f.e[k].name, b->focus_on)) { i = k; break; }
	u->list->SetActivate(true);
	if (b->f.count) {
		u->cells = b->f.count;
		u->list->InsertCell(0, 0, u->cells);
		u->focus = i;
		u->list->SetFocus(0, i, i ? ui::ListView::FOCUS_ALIGN_TYPE_CENTER : ui::ListView::FOCUS_ALIGN_TYPE_HEAD, NULL);
	} else show(u->files->FindChild(files_empty), true);
	headline();
	if (u->result < 0) failed(b->where, u->result);
}
static void refresh(const char *focus) { char t[NAME_MAX_]; text_copy(t, sizeof t, focus); go(u->b->where, t); }

static void shut();
static void back(int) {
	Big *b = u->b;
	if (u->marks) { for (int i = 0; i < b->f.count; i++) b->f.e[i].marked = 0; u->marks = 0; rows_again(); headline(); return; }
	if (!b->where[0] || (text_same(b->where, b->base) && b->start[0])) { shut(); return; }
	char from[PATH_MAX_];
	text_copy(from, sizeof from, b->where);
	if (text_same(b->where, b->base)) { b->base[0] = 0; go("", from); return; } // back to the memories
	bool more = path_up(b->where);
	if (!more || !b->where[0]) { go("", from); return; }
	go(b->where, path_name(from));
}
static void text_open();
static void open_entry(int i) {
	Big *b = u->b;
	if (i < 0 || i >= b->f.count) return;
	Entry *e = &b->f.e[i];
	char to[PATH_MAX_];
	if (!b->where[0]) { text_copy(to, sizeof to, e->name); text_copy(b->base, sizeof b->base, to); go(to, ""); return; }
	if (!path_join(to, sizeof to, b->where, e->name)) { failed(e->name, R_LONG); return; }
	if (e->dir) { go(to, ""); return; }
	if (e->kind != KIND_TEXT && e->kind != KIND_FILE) { tell(e->name, say(W_NOT_HERE)); return; }
	text_copy(b->file, sizeof b->file, to);
	u->cut_text = e->size > PICK - 1;
	u->list->SetActivate(false);
	static_cast<ui::BusyIndicator *>(u->files->FindChild(files_busy))->Start();
	if (!run(TASK_TEXT)) { u->result = R_LONG; u->task = TASK_TEXT; u->done = 1; }
}

// ---- a text
class Lines : public ui::listview::ItemFactory {
	static void fill(ui::Widget *item, int i) {
		Big *b = u->b;
		if (!item || i < 0 || i >= u->line_cells) return;
		int from = b->at[i], to = b->at[i + 1], n = 0;
		while (to > from && (b->text[to - 1] == '\n' || b->text[to - 1] == '\r')) to--;
		for (int k = from; k < to && n < (int)sizeof b->line - 5; k++) if (b->text[k] == '\t') { for (int t = 0; t < 4; t++) b->line[n++] = ' '; } else b->line[n++] = (uint8_t)b->text[k] < 32 ? ' ' : b->text[k];
		b->line[n] = 0;
		set(item->FindChild(line_button), b->line);
	}
public:
	ui::ListItem *Create(CreateParam &p) override {
		Plugin::TemplateOpenParam t;
		int had = p.parent->GetChildrenNum();
		if (u->text) u->plugin->TemplateOpen(p.parent, template_line, t);
		if (p.parent->GetChildrenNum() <= had) return new ui::ListItem(p.parent, 0);
		ui::Widget *item = p.parent->GetChild(p.parent->GetChildrenNum() - 1);
		fill(item, p.cell_index);
		return static_cast<ui::ListItem *>(item);
	}
	void Start(StartParam &p) override { show(p.list_item, true); if (u->text) fill(p.list_item, p.cell_index); }
	void Stop(StopParam &) override {}
};
static void text_shut(int) {
	if (!u->text) return;
	u->lines->SetActivate(false);
	if (u->line_cells) u->lines->DeleteCell(0, 0, u->line_cells);
	u->line_cells = 0;
	page_close(page_text);
	u->text = NULL;
	u->lines = NULL;
	under(true);
}
static void text_jump(int end) { if (u->text && u->line_cells) u->lines->SetFocus(0, end ? u->line_cells - 1 : 0, end ? ui::ListView::FOCUS_ALIGN_TYPE_TAIL : ui::ListView::FOCUS_ALIGN_TYPE_HEAD, NULL); }
static void text_open() {
	Big *b = u->b;
	static_cast<ui::BusyIndicator *>(u->files->FindChild(files_busy))->Stop();
	u->list->SetActivate(true);
	int n = u->result;
	const char *name = path_name(b->file);
	if (n < 0) { failed(name, n); return; }
	if (!text_is(b->text, n)) { tell(name, say(W_NOT_TEXT)); return; }
	b->text[n] = 0;
	int lines = text_lines(b->text, n, 76, b->at, LINES_MAX);
	b->at[lines] = n;
	if (lines == LINES_MAX) for (int k = b->at[lines - 1]; k < n; k++) if (b->text[k] == '\n') { b->at[lines] = k; u->cut_text = true; break; }
	if (!(u->text = page_open(page_text, true))) return;
	u->files->SetActivate(false);
	set(u->text->FindChild(text_title), name);
	set(u->text->FindChild(text_under), u->cut_text ? say(W_CUT_TEXT) : "");
	on(u->text, text_back_button, inputdevice::pad::Data::PAD_ESCAPE, [](int32_t, ui::Handler *, ui::Event *, void *) { later(text_shut); });
	on(u->text, text_l, inputdevice::pad::Data::PAD_L, [](int32_t, ui::Handler *, ui::Event *, void *) { later(text_jump, 0); });
	on(u->text, text_r, inputdevice::pad::Data::PAD_R, [](int32_t, ui::Handler *, ui::Event *, void *) { later(text_jump, 1); });
	u->lines = static_cast<ui::ListView *>(u->text->FindChild(text_list));
	u->lines->SetItemFactory(new Lines());
	u->lines->InsertSegment(0, 1);
	u->lines->SetCellSizeDefault(0, math::v4(960.0f, 30.0f));
	u->lines->SetSegmentLayoutType(0, ui::ListView::LAYOUT_TYPE_LIST);
	u->line_cells = lines;
	if (lines) { u->lines->InsertCell(0, 0, lines); text_jump(0); }
}

// ---- what the menu does
static int gather(char *out) { // the marked ones, or the one in focus. -1: more than fits
	Big *b = u->b;
	int n = 0, count = 0;
	for (int i = 0; i < b->f.count; i++) {
		if (u->marks ? !b->f.e[i].marked : i != u->focus) continue;
		char p[PATH_MAX_];
		if (!path_join(p, sizeof p, b->where, b->f.e[i].name)) return -1;
		int len = text_len(p) + 1;
		if (n + len > PICK) return -1;
		sceClibMemcpy(out + n, p, len);
		n += len;
		count++;
	}
	return count;
}
static void job_open(int what, const char *paths, int count, const char *to) {
	Job *j = &u->b->job;
	j->what = what;
	j->paths = paths;
	j->count = count;
	j->to = to;
	j->stop = false;
	j->done = j->total = 0;
	j->files = j->all = 0;
	j->now[0] = j->last[0] = 0;
	ask_open(say(what == DO_COPY ? W_DOING_COPY : what == DO_MOVE ? W_DOING_MOVE : what == DO_DELETE ? W_DOING_DELETE : W_DETAILS), say(W_COUNTING), NULL, say(W_STOP), NULL, true);
	if (!run(TASK_JOB)) { ask_shut(); failed(say(W_R_FAILED), R_LONG); }
}
static void job_draw() {
	Job *j = &u->b->job;
	int part = j->total && j->what != DO_DELETE ? (int)(j->done * 100 / j->total) : j->all ? j->files * 100 / j->all : 0;
	if (part > 100) part = 100;
	if (!u->ask || !j->now[0] || j->what == DO_COUNT_) return;
	static int last;
	int now = part * 100000 + j->files;
	if (now == u->drawn && ++last < 30) return;
	last = 0;
	u->drawn = now;
	char name[80];
	text_copy(name, sizeof name, j->now);
	sceClibSnprintf(u->b->line, sizeof u->b->line, "%d%%\n%d / %d\n%s", part, j->files, j->all, name);
	set(u->ask->FindChild(ask_text), u->b->line);
	ui::Widget *f = u->ask->FindChild(ask_fill_bar);
	if (f) f->SetSize(6.0f * part, 8.0f, 0.0f);
}
static void details_say() {
	Big *b = u->b;
	Job *j = &b->job;
	char size[32], when[32], bytes[40];
	const Entry *e = u->focus >= 0 && u->focus < b->f.count ? &b->f.e[u->focus] : NULL;
	bool one = j->count == 1 && e;
	size_text(size, sizeof size, j->total, comma());
	sceClibSnprintf(bytes, sizeof bytes, j->total >= 1024 ? " (%llu B)" : "", (unsigned long long)j->total);
	when[0] = 0;
	if (one) when_text(when, sizeof when, &e->when);
	sceClibSnprintf(b->said, sizeof b->said, "%s: %s\n%s: %s%s\n%s: %d%s%s%s%s", say(W_IN), b->where, say(W_SIZE), size, bytes, say(W_HOLDS), j->all, when[0] ? "\n" : "", when[0] ? say(W_CHANGED) : "", when[0] ? ": " : "", when);
	char title[NAME_MAX_];
	if (one) text_copy(title, sizeof title, e->name); else sceClibSnprintf(title, sizeof title, "%d %s", j->count, say(W_MARKED));
	tell(title, b->said);
}
static void job_over() {
	Job *j = &u->b->job;
	int r = u->result, what = j->what;
	ask_shut();
	if (what == DO_COUNT_) { if (r >= 0) details_say(); else if (r != R_STOPPED) failed(say(W_DETAILS), r); return; }
	if (what == DO_MOVE && (r >= 0 || r == R_STOPPED || r < -100)) u->clip_count = 0; // some may have gone already
	char focus[NAME_MAX_];
	text_copy(focus, sizeof focus, what == DO_DELETE ? "" : j->last);
	if (r != R_INSIDE && r != R_ROOM && r != R_SYSTEM && r != R_VITAL) refresh(focus);
	if (r < 0) failed(say(what == DO_COPY ? W_COPY : what == DO_MOVE ? W_MOVE : W_DELETE), r);
}
static void delete_yes() { job_open(DO_DELETE, u->b->pick, u->b->job.count, ""); }
static void renamed(const char *name) {
	Big *b = u->b;
	char p[PATH_MAX_];
	if (u->focus < 0 || u->focus >= b->f.count || !path_join(p, sizeof p, b->where, b->f.e[u->focus].name)) return;
	int r = give_name(p, name);
	if (r < 0) failed(say(W_RENAME), r); else refresh(name);
}
static void made(const char *name) { int r = make_folder(u->b->where, name); if (r < 0) failed(say(W_NEW_FOLDER), r); else refresh(name); }
static void clip(bool move) {
	Big *b = u->b;
	int n = gather(b->clip);
	if (n < 0) { u->clip_count = 0; failed(say(move ? W_MOVE : W_COPY), R_LONG); headline(); return; }
	const char *p = b->clip;
	for (int k = 0; move && k < n; k++, p += text_len(p) + 1) { // said now, not at the end
		int m = may_take(p);
		if (m) { u->clip_count = 0; headline(); failed(path_name(p), m == IS_SYSTEM ? R_SYSTEM : R_VITAL); return; }
	}
	u->clip_count = n;
	u->clip_move = move;
	for (int i = 0; i < b->f.count; i++) b->f.e[i].marked = 0;
	u->marks = 0;
	rows_again();
	headline();
}
static void options_more() {
	static const uint8_t D[] = {ACT_NEW, ACT_ALL, ACT_NONE, ACT_SORT, ACT_CLOSE}, W[] = {W_NEW_FOLDER, W_MARK_ALL, W_MARK_NONE, W_SORT, W_CLOSE};
	uint8_t d[5], w[5];
	int n = 0;
	for (int i = 0; i < 5; i++) {
		if ((D[i] == ACT_NEW && may_write(u->b->where) != MAY) || (D[i] == ACT_NONE && !u->marks) || (D[i] == ACT_ALL && u->marks == u->b->f.count)) continue;
		d[n] = D[i]; w[n++] = W[i];
	}
	menu_open(d, w, n);
}
static void options(int i) {
	uint8_t d[8], w[8];
	int n = 0;
	Big *b = u->b;
	if (!b->where[0]) { d[0] = ACT_CLOSE; w[0] = W_CLOSE; menu_open(d, w, 1); return; }
	bool ours = may_write(b->where) == MAY, some = i >= 0 && i < b->f.count;
#define ITEM(a, t) (d[n] = (a), w[n++] = (t))
	if (u->clip_count && ours) ITEM(ACT_PASTE, W_PASTE);
	if (some || u->marks) {
		ITEM(ACT_COPY, W_COPY);
		if (ours) { ITEM(ACT_MOVE, W_MOVE); ITEM(ACT_DELETE, W_DELETE); if (!u->marks) ITEM(ACT_RENAME, W_RENAME); }
		if (some) ITEM(ACT_MARK, b->f.e[i].marked ? W_UNMARK : W_MARK);
		ITEM(ACT_DETAILS, W_DETAILS);
	}
	if (!n) { options_more(); return; }
	ITEM(ACT_MORE, W_MORE);
#undef ITEM
	menu_open(d, w, n);
}
static void act(int what) {
	Big *b = u->b;
	int n;
	switch (what) {
	case ACT_COPY: case ACT_MOVE: clip(what == ACT_MOVE); break;
	case ACT_PASTE: job_open(u->clip_move ? DO_MOVE : DO_COPY, b->clip, u->clip_count, b->where); break;
	case ACT_DELETE: {
		if ((n = gather(b->pick)) <= 0) { if (n < 0) failed(say(W_DELETE), R_LONG); break; }
		bool delicate = false;
		const char *p = b->pick;
		for (int k = 0; k < n; k++, p += text_len(p) + 1) {
			int m = may_take(p);
			if (m) { failed(path_name(p), m == IS_SYSTEM ? R_SYSTEM : R_VITAL); return; }
			delicate = delicate || is_delicate(p);
		}
		b->job.count = n;
		char title[NAME_MAX_];
		if (n == 1) text_copy(title, sizeof title, path_name(b->pick)); else sceClibSnprintf(title, sizeof title, "%d %s", n, say(W_MARKED));
		ask_open(title, say(delicate ? W_ASK_DELICATE : W_ASK_DELETE), say(W_YES_DELETE), say(W_CANCEL), delete_yes);
		break;
	}
	case ACT_RENAME: if (u->focus >= 0 && u->focus < b->f.count) write_open(say(W_RENAME), b->f.e[u->focus].name, renamed); break;
	case ACT_NEW: write_open(say(W_NEW_FOLDER), "", made); break;
	case ACT_MARK: mark(u->focus); break;
	case ACT_DETAILS: if ((n = gather(b->pick)) > 0) job_open(DO_COUNT_, b->pick, n, ""); else if (n < 0) failed(say(W_DETAILS), R_LONG); break;
	case ACT_MORE: options_more(); break;
	case ACT_ALL: case ACT_NONE: for (int i = 0; i < b->f.count; i++) b->f.e[i].marked = what == ACT_ALL; u->marks = what == ACT_ALL ? b->f.count : 0; rows_again(); headline(); break;
	case ACT_SORT: { static const uint8_t D[] = {ACT_BY, ACT_BY + 1, ACT_BY + 2, ACT_BY + 3}, W[] = {W_BY_NAME, W_BY_DATE, W_BY_SIZE, W_BY_KIND}; menu_open(D, W, 4); break; }
	case ACT_CLOSE: shut(); break;
	default: if (what >= ACT_BY && what < ACT_BY + SORTS) { u->sort = what - ACT_BY; refresh(u->focus >= 0 && u->focus < b->f.count ? b->f.e[u->focus].name : ""); }
	}
}

// ---- Settings' own pages, under ours: put away while the explorer is open, or they would hear the same buttons.
// Hidden is enough: Paf counts nothing inside as active. SetActivate would go through all that is in them, and turn on
// again what Sony had turned off
static int scenes(ui::Scene **out, int max) {
	Framework *fw = Framework::Instance();
	if (!object(fw)) return 0;
	const uint32_t *v = (const uint32_t *)&fw->m_plugin_list; // where, how many
	int n = 0;
	for (uint32_t i = 0; object((void *)(uintptr_t)v[0]) && v[1] <= 64 && i < v[1]; i++) {
		Plugin *p = ((Plugin **)(uintptr_t)v[0])[i];
		if (!object(p) || p == u->plugin || p == fw->m_common_resource_plugin) continue;
		const uint32_t *d = (const uint32_t *)&p->draw_order;
		DrawOrderElement *e = (DrawOrderElement *)(uintptr_t)d[0];
		for (uint32_t k = 0; object(e) && d[1] <= 64 && k < d[1] && n < max; k++) if (object(e[k].page)) out[n++] = e[k].page;
	}
	return n;
}
static void theirs_away() {
	ui::Scene *s[SCENES];
	int n = scenes(s, SCENES);
	u->hidden_count = 0;
	for (int i = 0; i < n; i++) if (s[i]->IsVisible()) { u->hidden[u->hidden_count++] = s[i]; s[i]->Hide(); }
	log_line("pages of Settings put away", u->hidden_count);
}
static void theirs_back() {
	ui::Scene *s[SCENES];
	int n = scenes(s, SCENES);
	for (int i = 0; i < u->hidden_count; i++) for (int k = 0; k < n; k++) if (s[k] == u->hidden[i]) { // still there
		s[k]->Show();
		break;
	}
	u->hidden_count = 0;
}

static void files_open();
static void tick(void *) { // once a frame, on Paf's thread
	if (u->reopen && !--u->reopen) files_open();
	if (!u->files) return;
	int n = u->queued;
	struct { void (*f)(int); int arg; } now[16];
	for (int i = 0; i < n; i++) { now[i].f = u->queue[i].f; now[i].arg = u->queue[i].arg; }
	u->queued = 0;
	for (int i = 0; i < n && u->files; i++) now[i].f(now[i].arg);
	if (!u->files || !u->task) return;
	sceKernelPowerTick(SCE_KERNEL_POWER_TICK_DISABLE_AUTO_SUSPEND);
	if (u->task == TASK_JOB) job_draw();
	if (!u->done || (u->task == TASK_READ && covered())) return; // new rows would be awake under a question
	int task = u->task;
	u->task = TASK_NONE;
	if (task == TASK_READ) arrived(); else if (task == TASK_TEXT) text_open(); else job_over();
}
static void shut() {
	if (u->task) return;
	if (u->text) text_shut(0);
	u->list->SetActivate(false);
	empty_list();
	page_close(page_files);
	u->files = NULL;
	u->list = NULL;
	u->queued = 0;
	theirs_back();
}

static void files_open() {
	Big *b = u->b;
	if (u->files || !(u->files = page_open(page_files, false))) return;
	u->list = static_cast<ui::ListView *>(u->files->FindChild(files_list));
	if (!u->list) { log_line("no list", 0); page_close(page_files); u->files = NULL; return; }
	theirs_away();
	u->cells = 0;
	u->list->SetItemFactory(new Rows());
	u->list->InsertSegment(0, 1);
	u->list->SetCellSizeDefault(0, math::v4(960.0f, 80.0f));
	u->list->SetSegmentLayoutType(0, ui::ListView::LAYOUT_TYPE_LIST);
	set(u->files->FindChild(files_empty), say(W_EMPTY));
	on(u->files, files_back_button, inputdevice::pad::Data::PAD_ESCAPE, [](int32_t, ui::Handler *, ui::Event *, void *) { if (!busy() && !covered()) later(back); });
	on(u->files, files_options, 0, [](int32_t, ui::Handler *, ui::Event *, void *) { if (!busy() && !covered()) later(options, u->focus); });
	on(u->files, files_triangle, inputdevice::pad::Data::PAD_MENU, [](int32_t, ui::Handler *, ui::Event *, void *) { if (!busy() && !covered()) later(options, u->focus); });
	on(u->files, files_square, inputdevice::pad::Data::PAD_DISPLAY, [](int32_t, ui::Handler *, ui::Event *, void *) { if (!busy() && !covered()) later(mark, u->focus); });
	on(u->files, files_l, inputdevice::pad::Data::PAD_L, [](int32_t, ui::Handler *, ui::Event *, void *) { if (!busy() && !covered() && u->cells) u->list->SetFocus(0, 0, ui::ListView::FOCUS_ALIGN_TYPE_HEAD, NULL); });
	on(u->files, files_r, inputdevice::pad::Data::PAD_R, [](int32_t, ui::Handler *, ui::Event *, void *) { if (!busy() && !covered() && u->cells) u->list->SetFocus(0, u->cells - 1, ui::ListView::FOCUS_ALIGN_TYPE_TAIL, NULL); });
	text_copy(b->base, sizeof b->base, b->start);
	go(b->start, "");
}
static void started(Plugin *p) {
	u->loading = false;
	if (!object(p)) { log_line("resource not loaded", 0); return; }
	u->plugin = p;
	log_line("resource loaded", 0);
	files_open();
}
static void params(Plugin::InitParam2 *p) { ((uint32_t *)p)[1] = POOL; } // draw priority, size of the pool

static int open_pages(const char *folder, int console, int system) {
	if (!u) {
		void *base = NULL;
		SceUID id = sceKernelAllocMemBlock("rtexplorer", SCE_KERNEL_MEMBLOCK_TYPE_USER_RW, (sizeof(Big) + 0xFFF) & ~0xFFF, NULL);
		if (id < 0) return id;
		int r = sceKernelGetMemBlockBase(id, &base);
		void *m = r < 0 ? NULL : sce_paf_malloc(sizeof(Ui));
		if (!m) { sceKernelFreeMemBlock(id); return r < 0 ? r : (int)0x8001000C; }
		sceClibMemset(base, 0, sizeof(Big));
		sceClibMemset(m, 0, sizeof(Ui));   // an empty intrusive_ptr is all zeros
		u = static_cast<Ui *>(m);
		u->b = static_cast<Big *>(base);
		common::MainThreadCallList::Register(tick, NULL);
	}
	if (u->files || u->loading || u->reopen) return 0;
	u->console = console;
	u->language = words_for(console);
	u->system = system;
	text_copy(u->b->start, sizeof u->b->start, folder);
	if (u->plugin) { u->reopen = 10; return 0; } // not from inside Settings' button: some frames later
	u->loading = true;
	Plugin::InitParam p;
	p.name = PLUGIN;
	p.caller_name = "__main__";
	p.resource_file = DIR "/rtexplorer.rco";
	p.set_param_func = params;
	p.start_func = started;
	Plugin::LoadAsync(p);
	return 0;
}

extern "C" void (*__init_array_start[])(), (*__init_array_end[])();
extern "C" int module_start(SceSize n, const void *arg) {
	for (void (**f)() = __init_array_start; f < __init_array_end; f++) (*f)(); // Paf's headers have a string of their own
	const Start *s = static_cast<const Start *>(arg);
	if (n != sizeof *s || s->magic != START_MAGIC) return SCE_KERNEL_START_NO_RESIDENT;
	int r = rxCall(K_VERSION, NULL);
	if (r != K_READY) { log_line("kernel part says", r); return SCE_KERNEL_START_NO_RESIDENT; }
	*s->open = open_pages;
	return SCE_KERNEL_START_SUCCESS;
}
extern "C" int _start(SceSize n, const void *arg) __attribute__((weak, alias("module_start")));
extern "C" int module_stop(SceSize, const void *) { return SCE_KERNEL_STOP_SUCCESS; }
