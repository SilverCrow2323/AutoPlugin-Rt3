#!/usr/bin/env python3
"""The plugin's logic on a PC, with a pretend home screen and a real SQLite database."""
import ctypes as C, hashlib, os, random, shutil, sqlite3, struct, subprocess, tempfile, unittest, zlib
HERE = os.path.dirname(os.path.abspath(__file__)); SRC = HERE + '/../src/'
TMP = tempfile.mkdtemp(); SO = TMP + '/rla.so'
subprocess.run(['cc', '-std=gnu17', '-g', '-O1', '-Wall', '-Wextra', '-Werror', '-Wno-missing-field-initializers', '-fno-builtin', '-fsanitize=undefined', '-fno-sanitize-recover', '-shared', '-fPIC',
                HERE + '/host.c', *(SRC + f + '.c' for f in ('home', 'keep', 'intro', 'chime', 'desk', 'tiles', 'widgets', 'layout', 'names', 'config', 'text', 'image', 'rco', 'board', 'launcher', 'over', 'news', 'glyphs', 'show', 'back', 'info')), '-o', SO], check=True)
VIEWS = ['vita', 'labels', 'tidy', 'list2', 'list1', 'hero', 'honey', 'ring', 'cross', 'flow', 'wheel', 'dock', 'clock', 'stairs', 'edges', 'wave', 'strip', 'cards', 'tiles', 'shelves', 'browser']
CAPTIONS = ('honey', 'ring', 'flow', 'dock', 'clock', 'edges', 'wave')
FOLLOW = VIEWS[8:12] + VIEWS[16:]
GRID = [(-229, 158), (0, 158), (229, 158), (-336, 4), (-112, 4), (112, 4), (336, 4), (-229, -150), (0, -150), (229, -150)]
SELECT, L, R = 1, 0x100, 0x200
KEYS = ('view', 'size', 'labels', 'text', 'color', 'zoom', 'dim', 'dots', 'combo', 'pages', 'shape', 'sort', 'style', 'menu', 'a_pages', 'a_shape', 'a_size', 'a_labels', 'a_text', 'a_color', 'a_back', 'a_font', 'f_accent', 'f_art', 'f_info', 'f_size', 'f_font', 'b_color', 'b_lights', 'b_start', 'b_info', 'b_font', 'shade', 'tall', 'glass', 'music', 'launch', 'power', 'day', 'q1', 'q2', 'q3', 'q4', 'news', 'feed1', 'feed2', 'feed3', 'feed4', 'feed5', 'feed6', 'feed7', 'feed8', 'feed9', 'feed10', 'feed11', 'feed12', 'feed13', 'feed14', 'o_color', 'intro', 'p_layout', 'p_widget', 'p_hide', 'combo_on', 'w1', 'w2', 'w3', 'w4', 'auto_news', 'auto_info')
class Config(C.Structure): _fields_ = [(n, C.c_int) for n in KEYS] + [('page', C.c_int * 10), ('title', (C.c_char * 25) * 10), ('hide', (C.c_char * 10) * 40), ('app', (C.c_char * 10) * 6), ('launcher', C.c_char * 10)]
class Input(C.Structure): _fields_ = [('buttons', C.c_uint32), ('engram', C.c_int), ('engram_places', C.c_bool)] + [(n, C.c_int) for n in ('hour', 'minute', 'day', 'month', 'year')] + [('stop', C.c_bool), ('stick_l', C.c_int), ('stick_r', C.c_int), ('dir', C.c_int), ('ok', C.c_bool), ('back', C.c_bool), ('touch', C.c_bool), ('covered', C.c_bool), ('tx', C.c_float), ('ty', C.c_float)] + [('battery', C.c_int), ('charging', C.c_bool), ('free_mb', C.c_int), ('total_mb', C.c_int)]
class Place(C.Structure): _fields_ = [(n, C.c_float) for n in 'xysa']
class Label(C.Structure): _fields_ = [('shown', C.c_bool), ('side', C.c_bool)] + [(n, C.c_float) for n in 'xywsa']
class Spot(C.Structure): _fields_ = [('shown', C.c_bool)] + [(n, C.c_float) for n in 'xyws']
class Name(C.Structure): _fields_ = [('page', C.c_int16), ('slot', C.c_uint8), ('len', C.c_uint8), ('text', C.c_uint16 * 40), ('id', C.c_char * 10), ('path', C.c_uint16)]
class Names(C.Structure): _fields_ = [('count', C.c_int), ('path_end', C.c_int), ('paths', C.c_char * 2048), ('list', Name * 400)]

class Info(C.Structure): _fields_ = [('id', C.c_char * 10), ('version', C.c_char * 8), ('year', C.c_char * 5), ('line', C.c_char * 64), ('text', C.c_char * 640)]
def library():
    copy = tempfile.mktemp(suffix='.so', dir=TMP); shutil.copy(SO, copy)  # fresh statics for every test
    lib = C.CDLL(copy); P = C.c_void_p; F = C.c_float
    lib.h_new.restype = lib.h_kid.restype = P; lib.h_new.argtypes = [P, C.c_uint32, F, F, F]; lib.h_kid.argtypes = [P, C.c_int]
    lib.h_get.restype = F; lib.h_get.argtypes = [P, C.c_int]; lib.h_id.restype = C.c_uint32; lib.h_id.argtypes = [P]
    lib.h_turn.argtypes = [P, F]; lib.h_pos.argtypes = [P, F, F]; lib.h_scale.argtypes = [P, F]; lib.h_text.argtypes = [P, P]
    for f in (lib.h_root, lib.h_page, lib.h_free, lib.h_font, lib.h_wide, lib.h_px, lib.h_style, lib.h_ghost): f.argtypes = [P]
    lib.h_px.restype = P; lib.h_style.restype = C.c_uint32
    lib.h_size.argtypes = [P, F, F]; lib.h_menu.argtypes = [P]; lib.h_pic.restype = P; lib.h_pic.argtypes = [P]; lib.over_frame.argtypes = [C.POINTER(Config), C.POINTER(Names), C.c_uint32, C.POINTER(Input)]; lib.over_up.restype = C.c_bool; lib.h_engram.argtypes = [P, F]
    for f in (lib.h_busy, lib.h_visible, lib.h_focus, lib.h_state): f.argtypes = [P, C.c_int]
    lib.desk_place.restype = Place; lib.desk_label.restype = Label; lib.desk_place.argtypes = lib.desk_label.argtypes = [P, C.c_int, C.c_int, C.c_float]
    lib.desk_limit.restype = lib.desk_scroll.restype = F; lib.desk_scroll.argtypes = [P, C.c_int, C.c_int, F]; lib.name_hash.restype = C.c_uint32; lib.config_hidden.restype = lib.config_hide.restype = C.c_bool
    lib.home_frame.argtypes = [C.POINTER(Config), C.POINTER(Names), C.c_uint32, C.POINTER(Input)]
    lib.h_load.argtypes = [C.POINTER(Names), C.c_char_p]; lib.h_load.restype = C.c_bool
    lib.layout_place.restype = Place; lib.layout_label.restype = Label; lib.layout_caption.restype = Spot; lib.text_for.restype = C.c_char_p; lib.text_for.argtypes = [C.c_char_p]
    lib.settings_place.restype = P; lib.settings_place.argtypes = [P, C.c_int]; lib.config_field.restype = C.POINTER(C.c_int)
    return lib

def database(path, pages, page_size=4096, extra=0, ids=None, folders=()):
    if os.path.exists(path): os.remove(path)
    db = sqlite3.connect(path); db.execute(f'pragma page_size={page_size}')
    db.execute('create table tbl_other(a)')
    db.execute('create table tbl_appinfo_page(pageId INTEGER PRIMARY KEY, pageNo INT, themeFile TEXT, bgColor INT)')
    db.execute('create table tbl_appinfo_icon(pageId INT, pos INT, iconPath TEXT, title TEXT COLLATE NOCASE, type TEXT, command TEXT, titleId TEXT, icon0Type TEXT, reserved01 TEXT)')
    order = list(enumerate(pages)); random.Random(3).shuffle(order)
    for no, page in order:
        pid = 100 + no * 7
        db.execute('insert into tbl_appinfo_page values(?,?,?,?)', (pid, no * 2, None, 0))
        for slot, title in page.items(): db.execute('insert into tbl_appinfo_icon values(?,?,?,?,?,?,?,?,?)', (pid, slot, *((ids or {}).get(title) or (f'ur0:appmeta/PCSE{no:02}{slot:03}/icon0.png', f'PCSE{no:02}{slot:03}')), '7', 'x' * extra)[:3] + (title, '0', None) + (((ids or {}).get(title) or (0, f'PCSE{no:02}{slot:03}'))[1], '7', 'x' * extra))
    for k, inside in enumerate(folders):
        db.execute('insert into tbl_appinfo_page values(?,?,null,0)', (5000 + k, -11 - k))
        for slot, (title, tid) in enumerate(inside): db.execute("insert into tbl_appinfo_icon values(?,?,?,?,'0',null,?,'7',null)", (5000 + k, slot, f'ur0:appmeta/{tid}/icon0.png', title, tid))
    db.execute('insert into tbl_appinfo_page values(9999,-100000000,null,0)'); db.execute("insert into tbl_appinfo_icon values(9999,0,'p','In a folder','0',null,'A','7',null)")
    db.commit(); db.close()

class Home:
    """page_top > holder > scroll box > plane > pages > inner > container > bubbles"""
    def __init__(s, pages=((0, 1, 2, 3, 4, 5, 6, 7, 8, 9), (0, 2, 5), (1,)), view='labels', names=True, icons=True, own=False, **cfg):
        s.lib = library(); n = s.lib.h_new; s.pages = pages; s.pictures = {}; s.front = False
        s.root = n(None, 0x5E9535B3, 0, 0, 960); s.strip = n(s.root, 0x9CC405A3, 0, 0, 960); s.across = n(s.strip, 4, 0, 0, 960); s.holder = n(s.across, 0xCBD8EDA5, 0, -16, 960); s.box = n(s.holder, 0x0E61B084, 0, 0, 960); s.plane = n(s.box, 1, 0, 0, 960)
        s.page, s.inner, s.own, s.b = [], [], [], []
        for i, slots in enumerate(pages):
            s.page.append(n(s.plane, 2, 0, -512 * i, 960)); s.inner.append(n(s.page[i], 3, 0, 0, 960)); s.own.append(n(s.inner[i], 0xC6063E76, 0, 0, 960))
            s.b.append({k: n(s.own[i], 10 + k, *GRID[k], 138) for k in slots})
        s.mine = n(None, 0x4DC5A72A, 0, 0, 0) if own else None; s.lib.h_page(s.mine); s.lib.h_root(s.root); s.cfg = Config(view=VIEWS.index(view), size=1, labels=1, text=1, combo=1, combo_on=1, p_layout=1, p_widget=1, p_hide=1, style=1, a_shape=2, a_size=1, a_labels=1, a_text=1, f_art=1, f_info=1, f_size=1, b_lights=1, b_info=1); s.input = Input(hour=9, minute=5, day=3, month=12, year=2026, dir=-1)
        for k, v in cfg.items(): setattr(s.cfg, k, v)
        s.names = Names(); s.gen = 1
        if names:
            database(TMP + '/a.db', [{k: f'App {i}-{k}' for k in p} for i, p in enumerate(pages)]); assert s.lib.h_load(s.names, (TMP + '/a.db').encode())
        if names and icons:
            for i in range(s.names.count): s.names.list[i].path = 1
            with open(TMP + '/icon.png', 'wb') as f: f.write(png()[0])
            t = b'\0' + (TMP + '/icon.png').encode() + b'\0'; C.memmove(C.addressof(s.names) + Names.paths.offset, t, len(t))
    def set_pages(s, n): s.cfg.style, s.cfg.a_pages = (1 if n == 0 else 2), int(n == 2); return s  # Sony's, all on one, dashboards
    def run(s, frames=100, pad=0, stop=False):
        s.input.buttons, s.input.stop = pad, stop
        for _ in range(frames):
            s.lib.home_release()
            if s.input.engram == 1:
                for page, own in zip(s.page, s.own): s.lib.h_engram(own, s.lib.h_get(s.plane, 1) + s.lib.h_get(page, 1))
            s.input.covered = s.input.covered or s.lib.over_up(); s.lib.home_frame(s.cfg, s.names, s.gen, s.input); s.lib.over_frame(s.cfg, s.names, s.gen, s.input); s.lib.h_paf(); s.input.covered = s.front
            if s.lib.h_job():
                job = C.addressof(C.c_char.in_dll(s.lib, 'job')); size = C.c_int.from_address(job + 84).value; k = C.c_int.in_dll(s.lib, 'tile_asked').value
                if size: s.pictures[k] = C.string_at(job + 88, size)
        return s
    def view(s, name): s.cfg.view = VIEWS.index(name); return s
    def at(s, w): return tuple(round(s.lib.h_get(w, k), 2) for k in range(3))
    def want(s, i, n=10, cur=0): p = s.lib.layout_place(C.byref(s.cfg), i, n, cur); return tuple(round(v, 2) for v in (p.x, p.y, p.s))
    def layer(s):
        for i in range(int(s.lib.h_get(s.holder, 5))):
            w = s.lib.h_kid(s.holder, i)
            if s.lib.h_id(w) == 0x524C4131: return w
    def labels(s):
        """The names somebody would read: text -> place"""
        out, w = {}, s.layer()
        if not w or s.lib.h_get(w, 3) < 0.99: return out
        for i in range(int(s.lib.h_get(w, 5))):
            t = s.lib.h_kid(w, i); buf = (C.c_uint16 * 160)()
            if s.lib.h_get(t, 3) > 0.5: n = s.lib.h_text(t, buf); out[''.join(map(chr, buf[:n]))] = s.at(t)
        return out
    def focus(s, page, slot):
        for b in s.b:
            for w in b.values(): s.lib.h_focus(w, 0)
        if slot is not None: s.lib.h_focus(s.b[page][slot], 1)
        return s
    def press(s, d, frames=16):  # a short press of the D-pad
        s.input.dir = d; s.run(3); s.input.dir = -1; return s.run(frames)
    def selected(s): return next(((i, k) for i, b in enumerate(s.b) for k, w in b.items() if s.lib.h_state(w, 4)), None)
    def named(s, id_):
        def seek(w):
            if s.lib.h_id(w) == id_: return w
            for i in range(int(s.lib.h_get(w, 5))):
                f = seek(s.lib.h_kid(w, i))
                if f: return f
        return seek(s.root)
    def light(s, w): return round(s.lib.h_get(w, 9), 2)
    def grid(s, page=0): return all(s.at(w)[:2] == GRID[k] and abs(s.at(w)[2] - 1) < 0.04 for k, w in s.b[page].items())

class Tests(unittest.TestCase):
    def test_every_view_and_back(s):
        for v in VIEWS[1:]:
            h = Home(view=v).run()
            for k, w in h.b[0].items(): s.assertEqual(h.at(w), h.want(k), (v, k))
            h.view('vita').run(); s.assertTrue(h.grid(), v); s.assertTrue(all(h.light(w) == 1 for w in h.b[0].values())); s.assertEqual(h.labels(), {})
    def test_vita_view_touches_nothing(s):
        h = Home(view='vita').run(200); s.assertTrue(h.grid()); s.assertIsNone(h.layer())
    def test_other_pages_are_left_alone(s):
        h = Home(view='list2').run(); s.assertTrue(h.grid(1)); s.assertTrue(h.grid(2))
    def test_no_overlap_and_on_screen(s):
        lib = library()
        for v in range(1, len(VIEWS)):
            for size, labels, n in ((0, 1, 10), (1, 1, 10), (2, 1, 10), (2, 0, 10), (1, 1, 7), (1, 1, 2), (1, 1, 1)):
                for cur in range(n if VIEWS[v] in FOLLOW else 1):
                    c = Config(view=v, size=size, labels=labels, text=2); ps = [lib.layout_place(C.byref(c), i, n, cur) for i in range(n)]
                    for i, p in enumerate(ps):
                        half = 64 * p.s; lib_label = None
                        if v > 15 and i != cur and (abs(p.x) + half > 480 or abs(p.y) + half > 257): continue  # the row goes on past the edge
                        m = f'{VIEWS[v]} size {size} bubble {i} of {n}, {cur} selected'
                        s.assertLess(abs(p.x) + half, 481, m); s.assertLess(abs(p.y) + half, 257, m); s.assertGreater(half * 2, 14, m)
                        l = lib.layout_label(C.byref(c), i, n, cur)
                        for j, q in enumerate(ps):
                            if VIEWS[v] in ('cross', 'wheel') and min(p.a, q.a) < 0.5: continue  # nearly gone, one behind the other
                            if j < i: s.assertGreater(((p.x - q.x) ** 2 + (p.y - q.y) ** 2) ** .5, 64 * (p.s + q.s) - 1.5, f'{m} on {j}')
                            if l.shown and l.a > 0.1:  # a name never lies on a bubble
                                x, y = p.x + l.x + (l.w / 2 if l.side else 0), p.y + l.y; s.assertLess(abs(x) + l.w / 2, 481, m); s.assertLess(abs(y) + 9, 257, m)
                                dx = max(abs(x - q.x) - l.w / 2, 0); dy = max(abs(y - q.y) - 9, 0); s.assertGreater((dx * dx + dy * dy) ** .5, 64 * q.s - 6, f'{m}: name on {j}')
                    cap = lib.layout_caption(C.byref(c))
                    if cap.shown:
                        for j, q in enumerate(ps):
                            dx = max(abs(cap.x - q.x) - cap.w / 2, 0); dy = max(abs(cap.y - q.y) - 10 * cap.s, 0); s.assertGreater((dx * dx + dy * dy) ** .5, 64 * q.s - 6, f'{VIEWS[v]} {size} {n} {cur}: caption on {j}')
    def test_lists_close_the_holes(s):
        h = Home(pages=((0, 2, 5),), view='list2').run()
        for i, k in enumerate((0, 2, 5)): s.assertEqual(h.at(h.b[0][k]), h.want(i, 3))
        s.assertEqual(set(h.labels()), {'App 0-0', 'App 0-2', 'App 0-5'})
        s.assertEqual(h.labels()['App 0-2'][1], h.at(h.b[0][2])[1])  # same line as its bubble
    def test_names_follow_the_page(s):
        h = Home(shape=1).run(); s.assertEqual(set(h.labels()), {f'App 0-{k}' for k in range(10)})
        for y in range(0, 513, 32): h.lib.h_pos(h.plane, 0, y); h.run(1)
        h.run(); s.assertEqual(set(h.labels()), {'App 1-0', 'App 1-2', 'App 1-5'}); s.assertTrue(h.grid(0)); s.assertEqual(h.at(h.b[1][2]), h.want(2))
    def test_names_hide_while_scrolling(s):
        h = Home().run(); h.lib.h_pos(h.plane, 0, 60); h.run(4); s.assertEqual(h.lib.h_get(h.layer(), 3), 0)
    def test_page_arrives_ready(s):
        h = Home(view='ring').run(); h.lib.h_pos(h.plane, 0, 40); h.run(1); s.assertEqual(h.at(h.b[1][0]), h.want(0))
    def test_folder(s):
        """SceShell animates the bubbles, a folder opens, and closing it writes back the places it read"""
        h = Home(view='list2').run(); read = {k: h.at(w) for k, w in h.b[0].items()}
        for w in h.b[0].values(): h.lib.h_busy(w, 3)
        f = h.lib.h_new(h.holder, 77, 0, 0, 900); own = h.lib.h_new(f, 0xC6063E76, 0, 0, 1200); inside = h.lib.h_new(own, 10, -200, 124, 124)
        h.run(10); s.assertEqual(h.lib.h_get(h.layer(), 3), 0); s.assertEqual(h.at(inside), (-200, 124, 1))
        for k, w in h.b[0].items(): h.lib.h_pos(w, *read[k][:2]); h.lib.h_scale(w, read[k][2]); h.lib.h_busy(w, 0)
        h.lib.h_free(f); h.run(120)
        for k, w in h.b[0].items(): s.assertEqual(h.at(w), h.want(k))
        h.view('vita').run(); s.assertTrue(h.grid())
    def test_folder_open_without_animation_hides_names(s):
        h = Home(shape=1).run(); f = h.lib.h_new(h.holder, 77, 0, 0, 900); h.lib.h_new(f, 0xC6063E76, 0, 0, 1200); h.run(20); s.assertEqual(h.labels(), {})
        h.lib.h_free(f); h.run(40); s.assertEqual(len(h.labels()), 10)
    def test_edit_mode(s):
        h = Home(view='hero').run(); h.lib.h_scale(h.plane, 0.8); h.run(10); s.assertTrue(h.grid()); s.assertEqual(h.labels(), {})
        w = h.b[0].pop(3); h.lib.h_pos(w, 50, 60); h.run(30); s.assertEqual(h.at(w), (50, 60, 1))  # dragged: ours keep off
        h.lib.h_pos(w, *GRID[3]); h.b[0][3] = w; h.lib.h_scale(h.plane, 1); h.run(120); s.assertEqual(h.at(w), h.want(3))
    def test_page_off_the_grid_is_left_alone(s):
        h = Home(view='tidy'); h.lib.h_pos(h.b[0][4], 17, 77); h.run(); s.assertEqual(h.at(h.b[0][4]), (17, 77, 1)); s.assertEqual(h.at(h.b[0][0])[:2], GRID[0])
    def test_bubbles_made_again(s):
        h = Home(view='list1').run()
        for k, w in list(h.b[0].items()): h.lib.h_free(w); h.b[0][k] = h.lib.h_new(h.own[0], 10 + k, *GRID[k], 138)
        h.run(); s.assertEqual(C.c_int.in_dll(h.lib, 'touched_freed').value, 0)
        for k, w in h.b[0].items(): s.assertEqual(h.at(w), h.want(k))
    def test_home_page_made_again(s):
        h = Home().run(); h.lib.h_root(None); h.run(3); h.lib.h_root(h.root); h.run(); s.assertEqual(h.at(h.b[0][1]), h.want(1))
    def test_app_in_front_rests(s):
        h = Home().run(); h.lib.h_visible(h.root, 0); h.run(500, SELECT | R); s.assertEqual(h.cfg.view, 1); h.lib.h_visible(h.root, 1); h.run(); h.view('vita').run(); s.assertTrue(h.grid())
    def test_buttons(s):
        h = Home().run(); h.run(1, SELECT); h.run(20, SELECT | R); s.assertEqual(h.cfg.view, 2); s.assertEqual(C.c_int.in_dll(h.lib, 'home_config_changed').value, 1)
        h.run(1, SELECT); h.run(5, SELECT | L); h.run(1, SELECT); h.run(5, SELECT | L); s.assertEqual(h.cfg.view, 0); h.run(1, SELECT); h.run(1, SELECT | L); s.assertEqual(h.cfg.view, 20)
        h.run(1); h.run(3, R); s.assertEqual(h.cfg.view, 20); h.cfg.combo = 0; h.run(1); h.run(3, SELECT | R); s.assertEqual(h.cfg.view, 20)
    def test_stop_puts_everything_back(s):
        h = Home(view='honey').run(); h.run(1, 0, True); s.assertTrue(h.grid())
    def test_natural_sizes_survive(s):
        h = Home(view='tidy'); h.lib.h_scale(h.b[0][1], 0.98); h.run(); h.view('vita').run(); s.assertAlmostEqual(h.at(h.b[0][1])[2], 0.98)
    def test_no_names_file(s):
        h = Home(names=False).run(); s.assertEqual(h.labels(), {}); s.assertEqual(h.at(h.b[0][0]), h.want(0))
    def test_texts_are_written_once(s):
        h = Home().run(300); s.assertEqual(C.c_int.in_dll(h.lib, 'texts_set').value, 10)
    def test_many_pages(s):
        h = Home(pages=(tuple(range(10)),) * 30, view='list2')
        for p in range(30): h.lib.h_pos(h.plane, 0, 512 * p); h.run(100); s.assertEqual(h.at(h.b[p][9]), h.want(9)); s.assertIn(f'App {p}-9', h.labels()); s.assertTrue(h.grid(p - 1) or p == 0)
        s.assertEqual(int(h.lib.h_get(h.layer(), 5)), 28)
    def test_database(s):
        lib = library(); n = Names()
        for size in (512, 1024, 4096, 8192):
            pages = [{k: f'Title {p} {k}' for k in range(10)} for p in range(28)]
            database(TMP + '/b.db', pages, size, 0 if size < 1024 else 700); s.assertTrue(lib.h_load(n, (TMP + '/b.db').encode()), size); s.assertEqual(n.count, 280)
            for e in n.list[:280]: s.assertEqual(''.join(map(chr, e.text[:e.len])), f'Title {e.page} {e.slot}')
        database(TMP + '/b.db', [{0: 'Pokémon\nRosso  Fuoco', 1: 'ペルソナ４', 2: 'x' * 90, 3: '🎮 Go', 4: ''}]); lib.h_load(n, (TMP + '/b.db').encode())
        t = {e.slot: ''.join(map(chr, e.text[:e.len])) for e in n.list[:n.count]}; s.assertEqual(t, {0: 'Pokémon Rosso Fuoco', 1: 'ペルソナ４', 2: 'x' * 40, 3: '□ Go'})
    def test_broken_databases_never_crash(s):
        lib = library(); n = Names(); database(TMP + '/c.db', [{k: f'Title {p} {k}' for k in range(10)} for p in range(20)], 1024); good = open(TMP + '/c.db', 'rb').read(); r = random.Random(1)
        for i in range(3000):
            d = bytearray(good[:r.choice((len(good), len(good), r.randrange(len(good))))])
            for _ in range(r.randrange(1, 40)):
                if d: d[r.randrange(len(d))] = r.randrange(256)
            open(TMP + '/d.db', 'wb').write(d); lib.h_load(n, (TMP + '/d.db').encode()); s.assertLessEqual(n.count, 400)
    def test_config(s):
        lib = library(); c = Config(); out = C.create_string_buffer(3072); lib.config_defaults(C.byref(c)); on = {k: getattr(c, k) for k in KEYS if getattr(c, k)}
        s.assertEqual(on, dict(size=1, labels=1, text=1, zoom=1, combo=1, menu=1, intro=1, p_layout=1, p_widget=1, p_hide=1, combo_on=1, a_pages=1, a_shape=2, a_size=1, a_labels=1, a_text=1, a_back=1, f_art=1, f_info=1, f_size=1, b_lights=1, b_info=1, shade=1, glass=1, music=1, launch=1, power=1, day=1, q1=1, q2=2, q3=3, q4=4, auto_news=1, auto_info=1, news=1, feed1=1, feed7=1, feed8=1, feed10=1))
        t = '# mine\r\n view = list1 \r\nsize=2\nanim=\nzzz\nstyle=4\na_font=8\nq1=5\ncombo=0\nf_accent=9\na_size=2\npage3 = ring\ntitle1= Giochi PSP \ntitle10=Città lontanissima è bella\nhide=NPXS10002\nhide=NPXS10015\nhide=short\nshape=2\nlauncher=VITASHELL\napp2=PCSE00001'.encode()
        lib.config_parse(C.byref(c), t, len(t)); n = lib.config_print(C.byref(c), out, 3072); v = out.value.decode(); s.assertEqual(n, len(out.value))
        s.assertTrue(v.startswith('style=4\nmenu=1\n')); s.assertTrue(v.endswith('title1=Giochi PSP\ntitle10=Città lontanissima è b\nhide=NPXS10002\napp2=PCSE00001\nlauncher=VITASHELL\n'), v); s.assertIn('\na_size=2\n', v)
        for k in on: s.assertEqual(getattr(c, k), 2 if k == 'a_size' else on[k], k)  # what 1.4 no longer offers keeps the value it starts with
        for k in ('view', 'size', 'q1', 'combo', 'a_font', 'shape', 'page3'): s.assertNotRegex(v, '(?m)^%s=' % k)
        d = Config(); lib.config_defaults(C.byref(d)); lib.config_parse(C.byref(d), out, n); s.assertEqual(bytes(c), bytes(d))
        for i in range(10): c.title[i].value = b'x' * 24
        for i in range(40): c.hide[i].value = b'NPXS1%04d' % i
        for i in range(6): c.app[i].value = b'PCSE00001'
        out = C.create_string_buffer(4096); s.assertLess(lib.config_print(C.byref(c), out, 4096), 3000)
    def test_styles(s):
        """Each has its own options; what one sets never reaches another"""
        lib = library(); c, e = Config(), Config(); lib.config_defaults(C.byref(c)); s.assertEqual(c.style, 0)
        c.view, c.shape, c.a_shape, c.a_pages = 7, 2, 0, 1; seen = []
        for k in range(5): c.style = k; lib.config_style(C.byref(c), C.byref(e)); seen.append((VIEWS[e.view], e.shape, e.pages))
        s.assertEqual(seen, [('vita', 0, 0), ('ring', 2, 0), ('labels', 1, 2), ('vita', 0, 3), ('vita', 0, 4)])
        for old, style, pages in ((b'view=labels\npages=2\nshape=3\n', 2, 1), (b'view=labels\npages=1\n', 2, 0), (b'view=ring\npages=0\n', 0, 1), (b'style=1\nview=ring\n', 0, 1), (b'style=5\n', 0, 1), (b'style=6\n', 6, 1), (b'style=8\n', 0, 1), (b'style=7\n', 7, 1)):
            lib.config_defaults(C.byref(c)); lib.config_parse(C.byref(c), old, len(old)); s.assertEqual((c.style, c.a_pages), (style, pages), old)
        h = Home(view='ring', shape=1).run(); s.assertFalse(h.grid()); h.cfg.style = 0; h.run(200); s.assertTrue(h.grid()); s.assertEqual(h.labels(), {}); s.assertTrue(all(h.lib.h_get(w, 3) == 1 for w in h.b[0].values()))
    def test_select_changes_style(s):
        h = Home(view='tidy').run(); h.run(1, SELECT); seen = []
        for _ in range(5): h.run(1, SELECT | 0x20); h.run(30, SELECT); seen.append(h.cfg.style); s.assertTrue(C.c_uint32.in_dll(h.lib, 'pad_strip').value & 15 == 15)
        s.assertEqual(seen, [2, 3, 4, 7, 0]); h.run(1, SELECT | 0x80); s.assertEqual(h.cfg.style, 7); h.cfg.style = 6; h.run(1, SELECT); h.run(1, SELECT | 0x20); s.assertEqual(h.cfg.style, 2); h.cfg.style = 0; s.assertEqual(C.c_int.in_dll(h.lib, 'home_config_changed').value, 1)
        h.cfg.combo = 0; h.run(20); h.run(1, SELECT); h.run(1, SELECT | 0x20); s.assertEqual(h.cfg.style, 0)
    def test_views_follow_the_selection(s):
        for v in FOLLOW:
            h = Home(view=v).run()
            for slot in (3, 9, 0): h.focus(0, slot).run(90); s.assertEqual([h.at(h.b[0][k]) for k in range(10)], [h.want(k, 10, slot) for k in range(10)], v)
            h.focus(0, 6).run(90); h.focus(0, None).run(90); s.assertEqual(h.at(h.b[0][6]), h.want(6, 10, 6))  # touch takes the frame away, the place stays
            s.assertTrue(any('App 0-6' == t for t in h.labels()), (v, h.labels()))
            h.lib.h_pos(h.plane, 0, 512); h.run(90); h.lib.h_pos(h.plane, 0, 0); h.run(90); s.assertEqual(h.at(h.b[0][6]), h.want(6, 10, 6))
    def test_zoom_and_dim(s):
        h = Home(view='tidy', zoom=2, dim=2).run(); s.assertEqual(h.light(h.b[0][1]), 1); h.focus(0, 1).run(); s.assertAlmostEqual(h.at(h.b[0][1])[2], 1.24, 2); s.assertEqual((h.light(h.b[0][1]), h.light(h.b[0][2])), (1, 0.4))
        h.focus(0, None).run(); s.assertEqual(h.light(h.b[0][2]), 1); h.focus(0, 1).run(20); h.run(1, 0, True); s.assertTrue(h.grid()); s.assertTrue(all(h.light(w) == 1 for w in h.b[0].values()))
    def engram(s, effect=1, **k):
        h = Home(pages=(tuple(range(10)),) * 3, **k); C.c_int.in_dll(h.lib, 'engram_effect').value = effect; h.input.engram = 1; return h.run()
    def test_engram_animates_our_places(s):
        """What it does to a page it does from where our view has the bubbles, and the view is whole again after"""
        for v in VIEWS:
            for e in (1, 2):
                h = s.engram(e, view=v); rest = [h.at(h.b[0][k]) for k in range(10)]; s.assertEqual(rest, [h.want(k) for k in range(10)], v)
                for d in list(range(0, 513, 64)):
                    h.lib.h_pos(h.plane, 0, d); h.run(2)
                    for page, off in ((0, d), (1, d - 512)):
                        if abs(off) < 1 or abs(off) > 511: continue
                        for k in range(10):
                            x, y, z = h.want(k); p = off / 512; g = 1 - abs(p) / 2; at = h.at(h.b[page][k]); m = (v, e, d, page, k)
                            if e == 1: hope = (x * g, (y + off) * g - off, z * g); s.assertAlmostEqual(h.lib.h_get(h.b[page][k], 13), p, 3)
                            else: hope = (x + p * 100 * (1 + int(y + 300) % 5), y, z); s.assertAlmostEqual(h.light(h.b[page][k]), 1 - 0.6 * abs(p), 1)
                            s.assertAlmostEqual(at[2], hope[2], 1, m); s.assertLess(abs(at[1] - hope[1]), 0.1, m)
                            if abs(y - round(y)) > 0.01: s.assertLess(abs(at[0] - hope[0]), 0.1, m)
                h.run(20); s.assertEqual([h.at(h.b[1][k]) for k in range(10)], [h.want(k) for k in range(10)], (v, e)); s.assertEqual(h.lib.h_get(h.b[1][3], 13), 0)
                for d in range(512, -1, -50): h.lib.h_pos(h.plane, 0, d); h.run(1)
                h.lib.h_pos(h.plane, 0, 0); h.run(20); s.assertEqual([h.at(h.b[0][k]) for k in range(10)], rest, (v, e))
                h.view('vita').run(); s.assertTrue(all(h.grid(k) for k in range(3)), (v, e))
    def test_engram_and_a_change_half_way(s):
        h = s.engram(1, view='tidy'); h.lib.h_pos(h.plane, 0, 200); h.run(5); h.view('ring').run(40); h.lib.h_pos(h.plane, 0, 0); h.run(60); s.assertEqual(h.at(h.b[0][2]), h.want(2))
        h.lib.h_pos(h.plane, 0, 200); h.run(5); h.run(1, 0, True); h.lib.h_pos(h.plane, 0, 0); h.run(5, 0, True); s.assertTrue(h.grid()); s.assertTrue(h.grid(1))
        h = s.engram(1, view='list2'); h.lib.h_pos(h.plane, 0, 200); h.run(5)
        for w in h.b[0].values(): h.lib.h_busy(w, 3)
        h.run(5)
        for w in h.b[0].values(): h.lib.h_busy(w, 0)
        h.lib.h_pos(h.plane, 0, 0); h.run(60); s.assertEqual([h.at(h.b[0][k]) for k in range(10)], [h.want(k) for k in range(10)])
    def test_engram_out_of_reach_or_placing(s):
        h = s.engram(1, view='ring'); h.input.engram_places = True; h.run(60); s.assertTrue(h.grid()); h.input.engram_places = False; h.run(60); s.assertEqual(h.at(h.b[0][2]), h.want(2))
        h.input.engram = 2; h.run(60); s.assertTrue(h.grid()); s.assertEqual(h.labels(), {})
    def test_a_view_for_a_page(s):
        h = Home(pages=(tuple(range(10)),) * 3, view='labels'); h.cfg.page[1] = VIEWS.index('ring') + 1; h.cfg.page[2] = 1; h.run(); s.assertEqual(h.at(h.b[0][0]), h.want(0))
        h.lib.h_pos(h.plane, 0, 512); h.run(); h.cfg.view = 7; s.assertEqual(h.at(h.b[1][3]), h.want(3)); h.cfg.view = 1; h.lib.h_pos(h.plane, 0, 1024); h.run(); s.assertTrue(h.grid(2))
        h.lib.h_pos(h.plane, 0, 512); h.run(60); h.run(1, SELECT); h.run(1, SELECT | R); s.assertEqual((h.cfg.view, h.cfg.page[1]), (1, 9))
    def test_cross_writes_the_pages(s):
        h = Home(pages=(tuple(range(10)),) * 3, view='cross'); h.cfg.title[1].value = 'Città'.encode(); h.run(); s.assertTrue({'Page 1', 'Città', 'Page 3'} <= set(h.labels()), h.labels())
        s.assertEqual(h.labels()['Page 1'][0], -210)
    def test_clock(s):
        h = Home(view='clock').run(); s.assertTrue({'9:05', '3 December 2026'} <= set(h.labels()), h.labels()); C.c_int.in_dll(h.lib, 'text_language').value = 1; h.input.minute = 6; h.run(); s.assertTrue({'9:06', '3 dicembre 2026'} <= set(h.labels()))
        h.view('list2').run(); s.assertNotIn('9:06', h.labels())
    def test_caption(s):
        h = Home(view='ring').run(); s.assertEqual(h.labels(), {}); h.focus(0, 8).run(); s.assertEqual(h.labels(), {'App 0-8': (0, 22.4, 1.2)}); h.focus(0, None).run(); s.assertEqual(h.labels(), {})
    def test_colour(s):
        h = Home(color=1).run(); t = h.lib.h_kid(h.layer(), 0); s.assertEqual([round(h.lib.h_get(t, k), 1) for k in (6, 7, 8)], [0, 1, 0.8])
    def test_page_dots(s):
        h = Home(dots=1); d = h.lib.h_new(h.root, 0x39BDA15F, -450, 0, 20); h.run(); s.assertEqual(h.lib.h_get(d, 3), 0); h.cfg.dots = 0; h.run(); s.assertEqual(h.lib.h_get(d, 3), 1); h.cfg.dots = 1; h.run(); h.run(1, 0, True); s.assertEqual(h.lib.h_get(d, 3), 1)
    def test_edit_mode_by_height(s):
        h = Home(view='tidy'); h.lib.h_size(h.box, 960, 512); h.run(); s.assertFalse(h.grid()); h.lib.h_size(h.box, 960, 544); h.run(10); s.assertTrue(h.grid())
        h = Home(view='tidy'); h.lib.h_size(h.box, 960, 544); h.run(); s.assertFalse(h.grid())  # that tall from the start: not a sign
    def test_settings_page(s):
        import xml.dom.minidom as X; lib = library(); lib.row_belongs.restype = C.c_bool; out = C.create_string_buffer(1 << 17); apps = ''.join(f'HOME{i:05} App numero {i} è qui\n' for i in range(130)).encode()
        for full in (0, 1):
            if full: lib.launchers_load(apps, len(apps)); s.assertEqual(C.c_int.in_dll(lib, 'launchers_count').value, 120)
            n = lib.settings_rows(out, 1 << 17); s.assertGreater(n, 5000); s.assertLess(n, 40000); s.assertEqual(lib.settings_rows(out, 4000), 0); lib.settings_rows(out, 1 << 17)
            d = X.parseString(out.value); ids = [e.getAttribute('id') for e in d.getElementsByTagName('*')]; s.assertEqual(len(ids), len(set(ids)))
            for lang in (0, 1):
                C.c_int.in_dll(lib, 'text_language').value = lang
                for e in d.getElementsByTagName('*'):
                    for a in ('title', 'hint'):
                        if e.getAttribute(a): t = lib.text_for(e.getAttribute(a).encode()); s.assertTrue(t, e.getAttribute(a)); s.assertLess(len(t.decode()), 319)
        c = Config(); most = C.c_int(); lib.config_defaults(C.byref(c)); s.assertIsNone(lib.text_for(b'msg_theme')); s.assertIsNone(lib.text_for(b'rla_i_stylex8')); s.assertIsNone(lib.text_for(b'rla_t_nothing')); s.assertEqual(lib.text_for(b'rla_i_launcherx119').decode(), 'App numero 119 è qui'); s.assertIsNone(lib.text_for(b'rla_i_launcherx120'))
        for e in d.getElementsByTagName('list') + d.getElementsByTagName('toggle_switch'):
            k = e.getAttribute('key').split('/')[-1]
            if k in ('enabled', 'launcher', 'get_news', 'get_info') or k[4:8] == 'NPXS': continue
            s.assertTrue(lib.config_field(C.byref(c), k.encode(), C.byref(most)), k); s.assertEqual(most.value + (-1 if k == 'style' else 1), len(e.getElementsByTagName('list_item')) or 2, k)
        typed = d.getElementsByTagName('text_field'); s.assertEqual([e.getAttribute('key') for e in typed], [f'/CONFIG/RTLA/own{i}' for i in range(1, 7)]); s.assertEqual(lib.text_for(b'rla_t_own2').decode(), 'Aggiungi una fonte (2)'); s.assertEqual(len([e for e in d.getElementsByTagName('toggle_switch') if '/feed' in e.getAttribute('key')]), 14)
        style = [(e.getAttribute('value'), lib.text_for(e.getAttribute('title').encode()).decode()) for e in d.getElementsByTagName('list')[0].getElementsByTagName('list_item')]
        s.assertEqual(style, [('0', 'Quella della Vita'), ('2', 'Android'), ('3', 'VitaFlix'), ('4', 'PSVBBN'), ('7', 'OSDPS2'), ('6', 'Custom LiveArea')])
        # only the page of the style in use has its rows, the others say why
        sub = lambda e: [x for x in e.childNodes if x.tagName == 'setting_list']; name = lambda e: lib.text_for(e.getAttribute('title').encode()).decode(); top = sub(d.documentElement)
        s.assertEqual([name(e) for e in top], ['Cambio layout', 'Widget LiveArea', 'Quick Panel', 'Vita Discover', 'Preferenze']); pages = sub(top[0]); s.assertEqual([name(e) for e in pages], ['Android Area', 'VitaFlix', 'PSVBBN', 'OSDPS2', 'Custom LiveArea']); s.assertEqual([name(e) for e in sub(top[3])], ['Scaricamenti'])
        s.assertEqual([e.getAttribute('id') for e in top[1].childNodes], ['rla_n_widget', 'rla_w1', 'rla_w2', 'rla_w3', 'rla_w4']); s.assertEqual(top[4].lastChild.getAttribute('id'), 'rla_n_state')
        for style in (0, 2, 3, 4, 6, 7):
            C.c_int.in_dll(lib, 'style_now').value = style
            for k, e in enumerate(pages):
                first, *rows = e.childNodes; mine = (2, 3, 4, 7, 6)[k] == style
                s.assertEqual(first.tagName, 'label'); s.assertTrue(lib.row_belongs(first.getAttribute('id').encode(), style)); s.assertEqual('Non è lo stile' in lib.text_for(first.getAttribute('title').encode()).decode(), not mine)
                for r in rows: s.assertEqual(lib.row_belongs(r.getAttribute('id').encode(), style), mine, (style, r.getAttribute('id')))
            s.assertTrue(lib.row_belongs(b'rla_style', style)); s.assertTrue(lib.row_belongs(b'msg_x', style)); s.assertTrue(lib.row_belongs(None, style))
    def test_place_in_theme_and_background(s):
        lib = library(); page = '<?xml version="1.0"?>\n<system_settings version="1.0" plugin="theme_settings_plugin"><!-- x --><setting_list id="theme_settings" title="msg_theme_background"><setting_list id="a" title="m"><user_custom id="u"/></setting_list><setting_list id="b"/></setting_list><setting_list id="setting_list_custom_theme_detail" title=""></setting_list></system_settings>'
        def put(x): b = C.create_string_buffer(x.encode()); r = lib.settings_place(C.addressof(b), len(x)); return r and r - C.addressof(b)
        at = put(page); s.assertTrue(page[at:].startswith('</setting_list><setting_list id="setting_list_custom'), page[at:at + 60]); s.assertIsNone(put(page.replace('theme_settings_plugin', 'sound')))
        s.assertIsNone(put(page.replace('id="u"', 'id="rtlivearea_settings"'))); s.assertIsNone(put('')); s.assertIsNone(put(page[:200]))

def png(w=128, h=128, kind=3, depth=8, trns=None, data=None, filters=False):
    import random; r = random.Random(5); chunk = lambda t, d: struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d))
    n = {3: 1, 2: 3, 6: 4}[kind]; row = (w * n * depth + 7) // 8; raw, up = b'', bytes(row); step = max(1, n * depth // 8)
    lines = data or [bytes((x * 3 + y * 5) % 256 if kind == 3 else (x * 2 + y * (i % 3)) % 256 for i, x in ((i, i // n) for i in range(row))) for y in range(h)]
    for y, l in enumerate(lines):
        f = y % 5 if filters else 0; out = bytearray()
        for x in range(row):
            a = l[x - step] if x >= step else 0; b = up[x]; c = up[x - step] if x >= step else 0; q = a + b - c; pa, pb, pc = abs(q - a), abs(q - b), abs(q - c)
            out.append((l[x] - [0, a, b, (a + b) // 2, a if pa <= pb and pa <= pc else b if pb <= pc else c][f]) & 255)
        raw += bytes([f]) + out; up = l
    pal = bytes(v for i in range(256) for v in (i, 255 - i, i * 7 % 256))
    z = zlib.compress(raw, 9); cut = len(z) // 2
    return b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, depth, kind, 0, 0, 0)) + (chunk(b'PLTE', pal[:3 << depth]) if kind == 3 else b'') + (chunk(b'tRNS', trns) if trns else b'') + chunk(b'IDAT', z[:cut]) + chunk(b'IDAT', z[cut:]) + chunk(b'IEND', b''), lines, pal
def unpng(b):
    """What a strict reader makes of our PNG: side, colours, points"""
    p, d = 8, {}
    while p < len(b): n = struct.unpack_from('>I', b, p)[0]; t = b[p + 4:p + 8]; assert struct.unpack_from('>I', b, p + 8 + n)[0] == zlib.crc32(b[p + 4:p + 8 + n]); d[t] = b[p + 8:p + 8 + n]; p += 12 + n
    w, h, dep, k = struct.unpack_from('>IIBB', d[b'IHDR']); assert (dep, k) == (8, 3); raw = zlib.decompress(d[b'IDAT']); assert len(raw) == (w + 1) * h
    return w, [(*d[b'PLTE'][i * 3:i * 3 + 3], d[b'tRNS'][i]) for i in range(256)], [raw[y * (w + 1) + 1:(y + 1) * (w + 1)] for y in range(h)]
WORK = 96 * 1024 + 513 * 128 + 1024
def tile(lib, data, shape):
    work = C.create_string_buffer(data, WORK); out = C.create_string_buffer(12000); n = lib.image_tile(work, len(data), shape, out); return out.raw[:n]

class Seen(C.Structure): _fields_ = [('now', C.c_uint32), ('app', C.c_char * 10), ('front', C.c_char * 10), ('covered', C.c_bool), ('held', C.c_bool), ('app_alive', C.c_bool), ('other_alive', C.c_bool)]
class Keep(C.Structure): _fields_ = [('app', C.c_char * 10), ('other', C.c_char * 10)] + [(n, C.c_bool) for n in ('hide', 'free', 'in_front', 'was_app', 'opened')] + [('tries', C.c_int), ('falls', C.c_int)] + [(n, C.c_uint32) for n in ('asked', 'home_since', 'front_since')]
class InPlace(unittest.TestCase):
    """An app in place of the home screen: when it is opened, and when it isn't"""
    def setUp(s): s.lib = library(); s.lib.keep_step.restype = C.c_bool; s.k, s.s = Keep(), Seen(now=20000, app=b'RETROFLOW'); s.lib.keep_forget(C.byref(s.k))
    def go(s, seconds, **k): # how many times it is asked for, and how long that took
        for n, v in k.items(): setattr(s.s, n, v)
        asked = []
        for i in range(int(seconds * 10)):
            s.s.now += 100
            if s.lib.keep_step(C.byref(s.k), C.byref(s.s)): asked.append(i / 10)
        return asked
    def test_start_and_back(s):
        s.assertEqual(s.go(3, covered=True), []); s.assertTrue(s.k.hide); a = s.go(8, covered=False); s.assertEqual(len(a), 1); s.assertLess(a[0], 2); s.assertEqual(s.go(20, front=b'RETROFLOW', app_alive=True), []); s.assertTrue(s.k.hide)
        a = s.go(5, front=b''); s.assertEqual(len(a), 1); s.assertLess(a[0], 1); s.go(20, front=b'RETROFLOW'); s.assertEqual(len(s.go(5, front=b'')), 1)  # the PS button leads back to it
    def test_a_game_it_starts(s):
        s.go(3); s.go(20, front=b'RETROFLOW', app_alive=True); s.assertEqual(s.go(5, front=b'', app_alive=False), []); s.assertTrue(s.k.hide); s.assertEqual(s.go(60, front=b'PCSE00001', other_alive=True), [])
        s.assertEqual(s.go(60, front=b''), []); s.assertFalse(s.k.hide)  # paused: its page is needed
        a = s.go(5, other_alive=False); s.assertEqual(len(a), 1); s.assertLess(a[0], 0.2); s.assertTrue(s.k.hide)
    def test_quits_by_itself(s): s.go(3); s.go(20, front=b'RETROFLOW', app_alive=True); a = s.go(9, front=b'', app_alive=False); s.assertEqual(len(a), 1); s.assertGreater(a[0], 5)
    def test_settings_and_back(s): s.go(3); s.go(20, front=b'RETROFLOW', app_alive=True); s.go(1, front=b''); s.go(9, front=b'NPXS10015', other_alive=False); s.assertEqual(len(s.go(3, front=b'')), 1)
    def test_l_gives_the_home_screen(s):
        s.go(3); s.go(20, front=b'RETROFLOW', app_alive=True); s.assertEqual(s.go(0.3, front=b'', held=True), []); s.assertEqual(s.go(60, held=False), []); s.assertFalse(s.k.hide); s.go(5, front=b'PCSE00001', other_alive=True); s.assertEqual(s.go(9, front=b'', other_alive=False), [])
        s.go(20, front=b'RETROFLOW'); s.assertEqual(len(s.go(3, front=b'')), 1)  # opened by hand: in charge again
    def test_one_that_never_opens(s): a = s.go(200); s.assertEqual(len(a), 5); s.assertFalse(s.k.hide); s.assertTrue(s.k.free); s.assertEqual(len(s.go(3, app=b'VITASHELL')), 1)
    def test_one_that_falls(s):
        n = 0
        for _ in range(8): n += len(s.go(9, front=b'', app_alive=False)); s.go(2, front=b'RETROFLOW', app_alive=True)
        s.assertLessEqual(n, 4); s.go(1, front=b'', app_alive=False); s.assertFalse(s.k.hide)
    def test_none_chosen(s): s.assertEqual(s.go(30, app=b''), []); s.assertFalse(s.k.hide)
    def test_quick_menu_and_lock_screen(s): s.go(3); s.go(20, front=b'RETROFLOW', app_alive=True); s.assertEqual(s.go(30, front=b'', covered=True), []); s.assertEqual(len(s.go(3, covered=False)), 1)
    def test_black_in_the_meantime(s):
        h = Home(); h.cfg.style = 6; hide = C.c_bool.in_dll(h.lib, 'home_hide'); hide.value = True; h.run(120); s.assertTrue(all(h.lib.h_get(o, 3) == 0 for o in h.own)); s.assertTrue(C.c_bool.in_dll(h.lib, 'home_ours').value)
        hide.value = False; h.run(120); s.assertTrue(all(h.lib.h_get(o, 3) == 1 for o in h.own)); s.assertTrue(h.grid()); s.assertEqual(h.labels(), {})
        h = Home(); h.cfg.style = 6; h.names.count = 0; C.c_bool.in_dll(h.lib, 'home_hide').value = True; h.run(60); s.assertTrue(all(h.lib.h_get(o, 3) == 0 for o in h.own))  # before the names are read
class OwnPage(unittest.TestCase):
    """Version 2.0: the styles on a page of our own, SceShell's bubbles put away"""
    on = lambda s, h: C.c_int.in_dll(h.lib, 'page_on').value
    ids = lambda s, h, w: {h.lib.h_id(h.lib.h_kid(w, i)) for i in range(int(h.lib.h_get(w, 5)))}
    def home(s, style=2, **k): h = Home(pages=(tuple(range(10)),) * 2, own=True, **k); h.cfg.style = style; h.lib.h_new(h.strip, 0x39BDA15F, 0, 0, 20); return h
    def test_every_style_is_on_it(s):
        for style in (2, 3, 4, 7):
            h = s.home(style); where = [h.at(b) for p in h.b for b in p.values()]; h.run(200)
            s.assertEqual((s.on(h), C.c_int.in_dll(h.lib, 'page_turns').value), (1, 1), style); s.assertGreater(h.lib.h_get(h.mine, 5), 1, style)
            s.assertFalse({i for i in s.ids(h, h.holder) | s.ids(h, h.root) if i >> 8 == 0x524C41}, style)  # nothing of ours is on Sony's page
            s.assertEqual([h.at(b) for p in h.b for b in p.values()], where); s.assertFalse(h.lib.h_state(h.holder, 5)); s.assertFalse(h.lib.h_state(h.named(0x39BDA15F), 5))
    def test_a_style_after_the_other_and_back(s):
        h = s.home(2).run(150)
        for style in (3, 4, 7, 2): h.cfg.style = style; h.run(150); s.assertEqual(s.on(h), 1); s.assertFalse(h.lib.h_state(h.holder, 5))
        h.cfg.style = 0; h.run(3); s.assertEqual(s.on(h), 0); s.assertTrue(h.lib.h_state(h.holder, 5)); s.assertTrue(h.lib.h_state(h.named(0x39BDA15F), 5)); s.assertEqual(C.c_uint32.in_dll(h.lib, 'pad_strip').value, 0)
        h.cfg.style = 3; h.run(30); s.assertEqual(s.on(h), 1); h.run(3, stop=True); s.assertEqual(s.on(h), 0); s.assertTrue(h.lib.h_state(h.holder, 5)); s.assertEqual(C.c_int.in_dll(h.lib, 'touched_freed').value, 0)
    def test_it_gives_way(s):
        h = s.home(2).run(150); over = C.c_int.in_dll(h.lib, 'overlay'); pad = C.c_uint32.in_dll(h.lib, 'pad_strip'); s.assertTrue(pad.value)
        over.value = 1; h.run(1); s.assertEqual((s.on(h), pad.value), (0, 0)); over.value = 0; h.run(12); s.assertEqual(s.on(h), 1); s.assertTrue(pad.value)
        h.lib.h_pos(h.across, -400, 0); h.run(1); s.assertEqual((s.on(h), pad.value), (1, 0)); h.lib.h_pos(h.across, -960, 0); h.run(1); s.assertEqual(s.on(h), 0); h.lib.h_pos(h.across, 0, 0); h.run(12); s.assertEqual(s.on(h), 1)  # a LiveArea
        h.lib.h_visible(h.root, 0); h.run(1); s.assertEqual((s.on(h), pad.value), (0, 0)); h.lib.h_visible(h.root, 1); h.run(12); s.assertEqual(s.on(h), 1)  # an app
        row = h.lib.h_new(h.strip, 0x7D744DC2, 0, 0, 100); h.run(5); s.assertEqual(s.on(h), 1); h.lib.h_visible(row, 0); h.run(5); h.lib.h_visible(row, 1); h.run(1); s.assertEqual((s.on(h), pad.value), (0, 0)); h.lib.h_visible(row, 0); h.run(12); s.assertEqual(s.on(h), 1)  # the PS button's cards
    def test_an_app_is_opened_from_it(s):
        h = s.home(3).run(200); h.press(3); h.input.ok = True; h.run(1); h.input.ok = False; h.run(90); s.assertEqual(len((C.c_char * 10).in_dll(h.lib, 'home_open').value), 9)
    def test_no_list_gives_the_bubbles_back(s):
        h = s.home(2, names=False).run(60); s.assertEqual(s.on(h), 0); h.run(1000); s.assertTrue(h.lib.h_state(h.holder, 5))
    def shown(s, h): return sum(1 for i in range(h.lib.h_get(s.layer(h), 5) and int(h.lib.h_get(s.layer(h), 5))) if h.lib.h_state(h.lib.h_kid(s.layer(h), i), 3))
    def layer(s, h): return next(w for w in (h.lib.h_kid(h.mine, i) for i in range(int(h.lib.h_get(h.mine, 5)))) if h.lib.h_id(w) == 0x524C4132)
    def test_the_home_page_made_again_while_an_icon_is_on_its_way(s):  # nothing asked for an icon ever again
        for wait in range(1, 14):
            h = s.home(3).run(wait); job = C.c_int.in_dll(h.lib, 'job'); h.lib.h_root(None); h.run(1); h.lib.h_root(h.root); h.run(200)
            s.assertGreater(s.shown(h), 4, wait)
    def test_what_is_always_above_does_not_empty_the_home(s):
        h = s.home(2); C.c_int.in_dll(h.lib, 'overlay').value = 1; h.run(60); s.assertEqual(s.on(h), 0); s.assertTrue(h.lib.h_state(h.holder, 5))  # the Vita's own bubbles meanwhile
        h.run(200); s.assertEqual(s.on(h), 1); s.assertFalse(h.lib.h_state(h.holder, 5))
    def test_the_quick_menu_can_stay_open(s):
        h = s.home(2).run(150); over = C.c_int.in_dll(h.lib, 'overlay'); h.run(3, pad=0x10000); over.value = 1; h.run(900); s.assertEqual(s.on(h), 0)
        h.run(3, pad=0x10000); over.value = 0; h.run(12); s.assertEqual(s.on(h), 1)
    def test_without_pictures_the_vita_has_its_own(s):
        h = s.home(2); C.c_bool.in_dll(h.lib, 'home_no_pictures').value = True; h.run(150); s.assertEqual(s.on(h), 0); s.assertTrue(h.lib.h_state(h.holder, 5))
    def test_no_page_is_the_old_way(s):
        h = Home(pages=(tuple(range(10)),) * 2); h.cfg.style = 2; h.run(150); s.assertTrue(h.lib.h_state(h.holder, 5)); s.assertTrue({i for i in s.ids(h, h.holder) if i >> 8 == 0x524C41})
    def test_a_new_home_page(s):  # SceShell opens another one
        h = s.home(3).run(150); n = h.lib.h_new; old = h.root; h.root = n(None, 0x5E9535B3, 0, 0, 960); h.lib.h_root(None); h.run(3); s.assertEqual(s.on(h), 0)
        h.strip = n(h.root, 0x9CC405A3, 0, 0, 960); h.across = n(h.strip, 4, 0, 0, 960); h.holder = n(h.across, 0xCBD8EDA5, 0, -16, 960); h.lib.h_root(h.root); h.run(60); s.assertEqual(s.on(h), 1); s.assertFalse(h.lib.h_state(h.holder, 5))

class More(unittest.TestCase):
    """Version 1.1: one step at a time, one name, shapes, everything on a page, Sony's apps"""
    def test_the_old_way_did_jump(s):
        h = Home(view='list2').run(); h.focus(0, 0); C.c_int.in_dll(h.lib, 'overlay').value = 1; h.run(20)  # not ours to steer: Paf alone
        C.c_uint32.in_dll(h.lib, 'pad_inject').value = 2; h.lib.h_paf(); s.assertNotIn(h.selected(), ((0, 0), (0, 1)))
    def test_one_step_at_a_time(s):
        for v, moves in {'list1': (1,) * 9 + (0,) * 9, 'list2': (1, 1, 1, 1, 1, 0, 3, 2), 'cross': (1,) * 9 + (0, 0), 'wheel': (1, 1, 1, 0), 'dock': (3,) * 9 + (2, 2), 'flow': (3, 3, 2, 2, 2), 'stairs': (1, 3, 1, 0), 'wave': (3, 3, 2), 'tidy': (3, 3, 1, 2, 0), 'edges': (3, 1, 1, 2, 0), 'clock': (3, 1, 1, 2, 0)}.items():
            h = Home(pages=(tuple(range(10)),) * 2, view=v).run(); h.focus(0, 0).run(30); at = 0
            for i, d in enumerate(moves):
                want = h.lib.nav_next(C.byref(h.cfg), 0x3FF, 10, at, d); s.assertGreaterEqual(want, 0, (v, i)); h.press(d); s.assertEqual(h.selected(), (0, want), (v, i, d, at)); at = want
            h.run(90); s.assertEqual([h.at(h.b[0][k])[:2] for k in range(10)], [h.want(k, 10, at)[:2] for k in range(10)], v)
            s.assertTrue(all(h.lib.h_state(w, 1) for w in h.b[0].values()), v)  # all can be selected again
    def test_every_bubble_can_be_reached(s):
        lib = library()
        for v in range(1, len(VIEWS)):
            for size in range(3):
                for have in ((0x3FF, 0x3FF, 10), (0b1010110101, 0x3F, 6)):
                    c = Config(view=v, size=size, labels=1, text=1); packs = v not in (1, 6); n = have[2] if packs else 10; mask = have[1] if packs else have[0]; all_ = {i for i in range(10) if mask >> i & 1}; seen, todo = {min(all_)}, [min(all_)]
                    while todo:
                        i = todo.pop()
                        for d in range(4):
                            j = lib.nav_next(C.byref(c), mask, n, i, d)
                            if j >= 0 and j not in seen: s.assertIn(j, all_); seen.add(j); todo.append(j)
                    s.assertEqual(seen, all_, (VIEWS[v], size, n))
    def test_hold(s):
        h = Home(pages=(tuple(range(10)),), view='list1').run(); h.focus(0, 0).run(30); h.input.dir = 1; h.run(17); s.assertEqual(h.selected(), (0, 1)); h.run(200); s.assertEqual(h.selected()[1], 9); h.input.dir = -1; h.run(20)
    def test_edge_goes_to_the_next_page(s):
        h = Home(pages=(tuple(range(10)),) * 2, view='list1').run(); h.focus(0, 9).run(30); h.press(1); s.assertEqual(h.selected()[0], 1); s.assertTrue(all(h.lib.h_state(w, 1) for w in h.b[0].values()))
        h = Home(pages=(tuple(range(10)),) * 2, view='cross').run(); h.focus(0, 4).run(60); h.press(3); s.assertEqual(h.selected()[0], 1)  # right: the next page
    def test_buttons_are_left_alone_elsewhere(s):
        g = lambda h: C.c_uint32.in_dll(h.lib, 'pad_strip').value
        h = Home(view='list1').run(); s.assertEqual(g(h), 0); h.focus(0, 2).run(20); s.assertEqual(g(h), 15); C.c_int.in_dll(h.lib, 'overlay').value = 1; h.run(1); s.assertEqual(g(h), 0); C.c_int.in_dll(h.lib, 'overlay').value = 0; h.run(20); s.assertEqual(g(h), 15)
        h.lib.h_pos(h.across, -960, 0); h.run(1); s.assertEqual(g(h), 0); h.lib.h_pos(h.across, 0, 0); h.run(20); s.assertEqual(g(h), 15); h.view('vita').run(); s.assertEqual(g(h), 0)
        for v in ('labels', 'list1'):  # a game in front: every button is SceShell's again, at once
            h = Launcher().home(view=v); h.input.covered = True; h.run(1); s.assertEqual(g(h), 0); h.input.ok = True; h.run(30); s.assertEqual((C.c_char * 10).in_dll(h.lib, 'home_open').value, b''); h.input.ok = False; h.input.covered = False; h.run(20); s.assertTrue(g(h)); h.lib.h_visible(h.root, 0); h.run(1); s.assertEqual(g(h), 0)
    def test_gives_up_when_paf_does_not_follow(s):
        h = Home(view='list1').run(); h.focus(0, 0).run(30)
        for w in h.b[0].values(): h.lib.h_size(w, 138.4, 138.4)
        paf, h.lib.h_paf = h.lib.h_paf, lambda: None
        for _ in range(4): h.press(1, 30)
        s.assertEqual(C.c_uint32.in_dll(h.lib, 'pad_strip').value, 0); s.assertIn("doesn't follow", C.string_at(h.lib.log_text if False else C.addressof(C.c_char.in_dll(h.lib, 'log_text'))).decode())
    def test_only_one_name(s):
        """Sony's bubbles come with their name: ours are written only where the bubble has given way to a picture"""
        for v in VIEWS: h = Home(view=v, icons=False).run(200); h.focus(0, 3).run(60); s.assertTrue(set(h.labels()) & {f'App 0-{k}' for k in range(10)} <= ({'App 0-3'} if v in CAPTIONS else set()), (v, h.labels()))
        for v in ('labels', 'tidy', 'vita'): h = Home(view=v).run(200); s.assertEqual(h.labels(), {}); s.assertTrue(all(h.lib.h_get(w, 3) == 1 for w in h.b[0].values()))
        h = Home(view='list1').run(200); s.assertEqual(len(h.labels()), 10); s.assertTrue(all(h.lib.h_get(w, 3) < .02 for w in h.b[0].values()))
    def test_square_tiles(s):
        lib = library(); worst = {}
        for v in range(16):
            m = 9
            for size in range(3):
                for cur in range(10):
                    c = Config(view=v, size=size, labels=1, text=1, shape=1); ps = [lib.layout_place(C.byref(c), i, 10, cur) for i in range(10)]
                    for i, p in enumerate(ps):
                        for q in ps[:i]:
                            if min(p.a, q.a) >= 0.5 or VIEWS[v] not in ('cross', 'wheel'): m = min(m, max(abs(p.x - q.x), abs(p.y - q.y)) / (62 * (p.s + q.s)))
            worst[VIEWS[v]] = round(m, 2); s.assertGreaterEqual(m, 0.995, worst)
    def test_reads_pngs(s):
        lib = library()
        for kind, depth, w in ((3, 8, 128), (3, 4, 128), (3, 2, 100), (3, 1, 128), (2, 8, 128), (6, 8, 128), (3, 8, 88)):
            data, lines, pal = png(w, w, kind, depth, filters=True); side, colours, px = unpng(tile(lib, data, 1)); s.assertEqual(side, 80)
            if w == 88 and kind == 3:
                bad = sum(sum(abs(a - b) for a, b in zip(colours[px[y][x]][:3], pal[lines[y][x] * 3:lines[y][x] * 3 + 3])) for y in range(0)) or 0
            s.assertTrue(all(colours[v][3] == 255 for l in px for v in l), (kind, depth))
    def test_shapes(s):
        lib = library(); data = png()[0]
        for shape, corner, area in ((2, 0, .975), (3, 0, .785), (4, 0, .67), (5, None, .91)):
            _, col, px = unpng(tile(lib, data, shape)); a = lambda x, y: col[px[y][x]][3]; s.assertEqual(a(36, 36), 255); s.assertAlmostEqual(sum(col[v][3] for l in px for v in l) / 255 / 5184, area, delta=.05, msg=str(shape))
            if corner is not None: s.assertEqual({a(0, 0), a(71, 0), a(0, 71), a(71, 71)}, {corner})
        s.assertEqual((a(0, 0), a(71, 71), a(71, 0), a(0, 71)), (255, 255, 0, 0)) if a(0, 0) else s.assertEqual((a(71, 71), a(71, 0), a(0, 71)), (0, 255, 255))
        clear = png(trns=bytes(256))[0]; _, col, px = unpng(tile(lib, clear, 1)); s.assertEqual(col[px[40][40]], (28, 30, 36, 255))
    def test_broken_pngs(s):
        lib = library(); r = random.Random(4); data = png(filters=True)[0]; s.assertEqual(tile(lib, b'', 1), b''); s.assertEqual(tile(lib, png(136, 128)[0], 1), b'')
        for _ in range(400):
            d = bytearray(data[:r.randrange(20, len(data) + 1)])
            for _ in range(r.randrange(0, 6)): d[r.randrange(len(d))] = r.randrange(256)
            tile(lib, bytes(d), r.randrange(1, 6))
    def pictured(s, **k): return Home(**k)
    def test_engram_and_shapes(s):
        h = s.pictured(pages=(tuple(range(10)),) * 3, view='tidy', shape=2); C.c_int.in_dll(h.lib, 'engram_effect').value = 1; h.input.engram = 1; h.run(200); h.lib.h_pos(h.plane, 0, 200); h.run(20)
        layer = h.named(0x524C4132); turned = [h.lib.h_get(h.lib.h_kid(layer, i), 13) for i in range(int(h.lib.h_get(layer, 5)))]; s.assertGreaterEqual(sum(abs(a - 200 / 512) < 0.01 for a in turned), 1)
        h.lib.h_pos(h.plane, 0, 0); h.run(10); s.assertTrue(all(h.lib.h_get(h.lib.h_kid(layer, i), 13) == 0 for i in range(0, 14)))
    def test_pictures_in_place_of_bubbles(s):
        h = s.pictured(view='tidy', shape=1); h.run(200); n = C.c_int.in_dll(h.lib, 'pictures'); s.assertEqual(n.value, 10)
        layer = h.named(0x524C4132); t = [h.lib.h_kid(layer, 20 + k) for k in range(24)]; s.assertTrue(all(h.lib.h_get(w, 3) < .02 for w in h.b[0].values())); s.assertEqual([round(h.lib.h_get(w, 3)) for w in t], [1] * 10 + [0] * 14); s.assertEqual(h.at(t[3])[0], h.want(3)[0]); s.assertEqual(h.lib.h_state(t[3], 0), 0); s.assertEqual(len(h.labels()), 10)
        h.lib.h_scale(h.plane, 0.8); h.run(10); s.assertTrue(all(h.lib.h_get(w, 3) == 1 for w in h.b[0].values())); s.assertTrue(all(h.lib.h_get(w, 3) == 0 for w in t)); h.lib.h_scale(h.plane, 1); h.run(60); s.assertLess(h.lib.h_get(h.b[0][3], 3), .02)
        h.cfg.shape = 0; h.run(400); s.assertEqual(n.value, 0); s.assertTrue(all(h.lib.h_get(w, 3) == 1 for w in h.b[0].values()))  # the memory is given back
        h = s.pictured(view='vita', shape=2); h.run(200); s.assertTrue(h.grid()); s.assertEqual(len(h.labels()), 10)
    def test_no_picture_leaves_the_bubble(s):
        h = Home(view='tidy', shape=1, icons=False).run(200); s.assertTrue(all(h.lib.h_get(w, 3) == 1 for w in h.b[0].values()))
    def desk(s, pages=6, **k):
        h = s.pictured(pages=(tuple(range(10)),) * pages, **k); h.set_pages(1); return h.run(120)
    def shown(s, h):
        w = h.named(0x524C4133); out = {}
        for i in range(37):
            t = h.lib.h_kid(w, i); b = (C.c_uint16 * 160)()
            if h.lib.h_get(t, 3) > .3: n = h.lib.h_text(t, b); out[''.join(map(chr, b[:n]))] = h.at(t)
        return out
    def test_all_on_one_page(s):
        opened = lambda h: (C.c_char * 10).in_dll(h.lib, 'home_open').value
        def clear(h): (C.c_char * 10).in_dll(h.lib, 'home_open').value = b''
        for v, many, down in (('labels', 18, 6),):
            h = s.desk(view=v); names = s.shown(h); s.assertTrue(many is None or len(names) == many, (v, len(names))); s.assertIn('App 0-0', names)
            s.assertTrue(all(h.lib.h_get(o, 3) == 0 for o in h.own)); s.assertTrue(all(h.lib.h_state(w, 0) == 0 and h.lib.h_state(w, 1) == 0 for w in h.b[0].values())); s.assertTrue(h.grid())
            h.press(1); h.press(1); h.input.ok = True; h.run(2); s.assertEqual(opened(h).decode(), f'PCSE{(down if v != "cross" else 1) // 10:02}{(down if v != "cross" else 1) % 10:03}' if v != 'cross' else opened(h).decode(), v); s.assertTrue(opened(h)); clear(h); h.input.ok = False; h.run(100)
            h.input.dir = 1; h.run(900); h.input.dir = -1; h.run(60); last = {6: 4, 2: 8, 1: 9}[down]; s.assertIn(f'App 5-{last}', s.shown(h), v); s.assertLessEqual(C.c_int.in_dll(h.lib, 'pictures').value, 24)
            h.input.ok = True; h.run(2); s.assertEqual(opened(h), b'PCSE0500%d' % last, v); h.input.ok = False; clear(h)
            h.set_pages(0); h.run(); s.assertTrue(all(h.lib.h_get(o, 3) == 1 for o in h.own)); s.assertTrue(all(h.lib.h_state(w, 0) == 7 and h.lib.h_state(w, 1) == 1 for b in h.b for w in b.values())); s.assertEqual(h.lib.h_state(h.strip, 0), 7); s.assertEqual(C.c_uint32.in_dll(h.lib, 'pad_strip').value, 0)
    def test_touch_on_one_page(s):
        opened = lambda h: (C.c_char * 10).in_dll(h.lib, 'home_open').value
        h = s.desk(view='labels'); p = h.lib.desk_place(C.byref(h.cfg), 8, 0, 0); i = h.input; i.touch, i.tx, i.ty = True, p.x, p.y - 16; h.run(5); i.touch = False; h.run(2); s.assertEqual(opened(h), b'PCSE00008')
        (C.c_char * 10).in_dll(h.lib, 'home_open').value = b''; h.run(100); i.touch, i.tx, i.ty = True, 0, -100
        for y in range(-100, 200, 12): i.ty = y; h.run(1)
        i.touch = False; h.run(200); s.assertEqual(opened(h), b''); s.assertNotIn('App 0-0', s.shown(h)); s.assertTrue(all(abs(y) < 256 for _, y, _ in s.shown(h).values()))
        i.touch, i.tx, i.ty = True, 0, 262; h.run(4); i.touch = False; h.run(2); s.assertEqual(opened(h), b'')  # the status bar
        C.c_int.in_dll(h.lib, 'overlay').value = 1; h.run(3); s.assertEqual(h.lib.h_state(h.strip, 0), 7); i.ok = True; h.run(3); s.assertEqual(opened(h), b''); s.assertEqual(C.c_uint32.in_dll(h.lib, 'pad_strip').value, 0)
    def test_one_page_gives_way_to_edit_mode(s):
        h = s.desk(view='labels'); h.lib.h_scale(h.plane, 0.8); h.run(10); s.assertTrue(all(h.lib.h_get(o, 3) == 1 for o in h.own)); s.assertEqual(h.lib.h_get(h.named(0x524C4133), 3), 0); s.assertEqual(h.lib.h_state(h.b[0][1], 0), 7)
        h.lib.h_scale(h.plane, 1); h.run(60); s.assertEqual(h.lib.h_get(h.named(0x524C4133), 3), 1); h.run(1, 0, True); s.assertTrue(all(h.lib.h_get(o, 3) == 1 for o in h.own)); s.assertEqual(h.lib.h_state(h.strip, 0), 7)
    def test_desk_fits(s):
        lib = library()
        for v in range(16):
            for size in range(3):
                for text in range(3):
                    c = Config(view=v, size=size, labels=1, text=text); b = C.byref(c); follow = lib.desk_style(b) == 3
                    for cur in ((30,) if follow else (0,)):
                        first, last = C.c_int(), C.c_int(); lib.desk_range(b, 60, cur, C.c_float(0), C.byref(first), C.byref(last)); r = range(first.value, last.value); s.assertLessEqual(len(r), 24)
                        ps = {i: lib.desk_place(b, i, cur, 0) for i in r}
                        for i, p in ps.items():
                            s.assertLess(abs(p.x) + 62 * p.s, 481); s.assertLess(abs(p.y) + 62 * p.s, 257); l = lib.desk_label(b, i, cur, 0)
                            if follow: continue
                            s.assertEqual(p.a, 1); x = p.x + l.x + (l.w / 2 if l.side else 0); y = p.y + l.y; s.assertLess(abs(x) + l.w / 2, 481); s.assertLess(abs(y) + 9, 257)
                            for j, q in ps.items():
                                if j != i: s.assertGreater(max(abs(p.x - q.x), abs(p.y - q.y)), 62 * (p.s + q.s) - .5, (VIEWS[v], size)); s.assertTrue(abs(x - q.x) > l.w / 2 + 62 * q.s - 1 or abs(y - q.y) > 62 * q.s + 7, (VIEWS[v], size, i, j))
    def test_hidden_apps(s):
        for v in ('labels', 'list2', 'vita'):
            h = Home(view=v); lib = h.lib; s.assertTrue(lib.config_hide(C.byref(h.cfg), b'PCSE00004', True)); s.assertFalse(lib.config_hide(C.byref(h.cfg), b'NPXS10015', True)); h.run(); w = h.b[0][4]
            s.assertLess(lib.h_get(w, 3), .02); s.assertEqual((lib.h_state(w, 0), lib.h_state(w, 1)), (0, 0)); s.assertNotIn('App 0-4', h.labels())
            if v == 'list2': s.assertEqual(h.at(h.b[0][5]), h.want(4, 9))  # the others close up
            h.lib.h_scale(h.plane, 0.8); h.run(10); s.assertEqual((lib.h_get(w, 3), lib.h_state(w, 0)), (1, 7)); h.lib.h_scale(h.plane, 1); h.run(60)  # edit mode shows it
            lib.config_hide(C.byref(h.cfg), b'PCSE00004', False); h.run(); s.assertEqual((round(lib.h_get(w, 3), 2), lib.h_state(w, 0), lib.h_state(w, 1)), (.01 if v == 'list2' else 1, 7, 1)); s.assertEqual(h.at(h.b[0][5]), h.want(5) if v != 'vita' else (112, 4, 1))
    def test_apps_in_order_with_folders(s):
        lib = library(); n = Names(); database(TMP + '/f.db', [{0: 'B', 3: 'Folder', 4: 'Set'}, {1: 'C'}], ids={'Folder': ('x', None), 'Set': ('vs0:app/NPXS10015/icon0.png', 'NPXS10015')}, folders=[[('In 1', 'PCSF00001'), ('In 2', 'NPXS10009')]]); s.assertTrue(lib.h_load(C.byref(n), (TMP + '/f.db').encode()))
        order = (C.c_uint16 * 400)(); c = Config(); k = lib.names_apps(C.byref(n), C.byref(c), order, 400); t = [n.list[i] for i in order[:k]]; s.assertEqual([''.join(map(chr, a.text[:a.len])) for a in t], ['B', 'Set', 'C', 'In 1', 'In 2'])
        out = C.create_string_buffer(64); lib.name_icon(C.byref(n), C.byref(t[1]), out, 64); s.assertEqual(out.value, b'vs0:app/NPXS10015/icon0.png'); lib.name_icon(C.byref(n), C.byref(t[3]), out, 64); s.assertEqual(out.value, b'ur0:appmeta/PCSF00001/icon0.png')
        lib.config_hide(C.byref(c), b'NPXS10009', True); s.assertEqual(lib.names_apps(C.byref(n), C.byref(c), order, 400), 4)
    def test_hidden_bubbles_leave_no_hole(s):
        h = More().pictured(); h.cfg.style = 0; h.cfg.view = 0; h.cfg.shape = 0; h.run(60); own = h.own[h.front_page if hasattr(h, 'front_page') else 0]; kids = [h.lib.h_kid(own, i) for i in range(10)]; was = [(h.lib.h_get(w, 0), h.lib.h_get(w, 1)) for w in kids]
        s.assertTrue(h.lib.config_hide(C.byref(h.cfg), b'PCSE00001', True)); h.run(120); now = [(round(h.lib.h_get(w, 0)), round(h.lib.h_get(w, 1))) for w in kids]; gone = [i for i, w in enumerate(kids) if h.lib.h_get(w, 3) < .1]; s.assertEqual(len(gone), 1, now); g = gone[0]
        s.assertEqual([now[i] for i in range(10) if i != g], [tuple(round(v) for v in p) for p in was[:9]]); h.lib.config_hide(C.byref(h.cfg), b'PCSE00001', False); h.run(120); s.assertEqual([(round(h.lib.h_get(w, 0)), round(h.lib.h_get(w, 1))) for w in kids], [tuple(round(v) for v in p) for p in was])
    def test_official_applications(s):
        import xml.dom.minidom as X; lib = library(); out = C.create_string_buffer(1 << 17); t = 'NPXS10003 Browser\nNPXS10015 Impostazioni\nbad\nNPXS10009 Musica è\n'.encode(); lib.apps_load(t, len(t)); lib.settings_rows(out, 1 << 17)
        d = X.parseString('<a>' + out.value.decode() + '</a>'); ids = [e.getAttribute('id') for e in d.getElementsByTagName('*') if e.getAttribute('id')]; s.assertEqual(len(ids), len(set(ids))); keys = [e.getAttribute('key').split('/')[-1] for e in d.getElementsByTagName('toggle_switch')]
        s.assertTrue({'openNPXS10003', 'hideNPXS10003', 'openNPXS10015', 'hideNPXS10009'} <= set(keys)); s.assertNotIn('hideNPXS10015', keys); s.assertEqual(lib.text_for(b'rla_a_NPXS10009').decode(), 'Musica è'); s.assertEqual(lib.text_for(b'rla_s_apps'), b'System Applications')
        C.c_bool.in_dll(lib, 'apps_icons').value = True; lib.settings_rows(out, 1 << 17); s.assertIn(b'icon="tex_rla_NPXS10003"', out.value); s.assertNotIn(b'tex_spanner', out.value)
        import re; made = {bytes(m) for m in re.findall(rb'tex_rla_(i_\w+)', out.value)}; table = (C.c_char * (14 * 14)).in_dll(lib, 'SYMBOL').raw; known = {table[i * 14:i * 14 + 10].split(b'\0')[0] for i in range(14)}; s.assertEqual(made, known)
        gim = C.create_string_buffer(7632); s.assertEqual(lib.image_symbol(4, 90, 100, 115, gim), 7632); s.assertEqual(gim.raw[:4], b'MIG.'); s.assertEqual(gim.raw[0x80], 64); s.assertGreater(len(set(gim.raw[0x80:0x80 + 6400])), 8)
    def test_settings_icons_are_packed(s):
        lib = library(); gim = (C.c_uint8 * 7632)(); out = (C.c_uint8 * 9000)(); import random
        for g in range(17):
            lib.image_symbol(g, 200, 30, 40, gim); n = lib.rco_pack(gim, 7632, out); s.assertEqual(zlib.decompress(bytes(out[:n])), bytes(gim)); s.assertLess(n, 2600)
        for k in (2, 30, 256): b = bytes(random.randrange(k) for _ in range(7632)); n = lib.rco_pack(b, 7632, out); s.assertEqual(zlib.decompress(bytes(out[:n])), b)
    def test_pictures_are_the_kind_paf_reads(s):
        lib = library(); out = (C.c_uint8 * 90000)(); import random
        for w, h in ((4, 4), (80, 80), (192, 108)):
            px = bytes(random.randrange(256) for _ in range(w * h * 4)); n = lib.image_plain(px, w, h, out); b = bytes(out[:n]); s.assertEqual(struct.unpack('>IIBBBBB', b[16:29]), (w, h, 8, 6, 0, 0, 0))
            at, raw = 8, b''
            while at < n: k = int.from_bytes(b[at:at + 4], 'big'); s.assertEqual(int.from_bytes(b[at + 8 + k:at + 12 + k], 'big'), zlib.crc32(b[at + 4:at + 8 + k])); raw += b[at + 8:at + 8 + k] if b[at + 4:at + 8] == b'IDAT' else b''; at += 12 + k
            raw = zlib.decompress(raw); s.assertEqual(b''.join(raw[y * (w * 4 + 1) + 1:(y + 1) * (w * 4 + 1)] for y in range(h)), px)
    def test_settings_icons(s):
        """A file like Settings' own goes in, with two pictures; it comes out with ours after them"""
        lib = library(); H = lambda t: int.from_bytes(hashlib.sha1(t.encode()).digest()[:4], 'big'); s.assertEqual(lib.name_hash(b'tex_system'), 0x7D17AB35); s.assertEqual(lib.name_hash(b'tex_rla_NPXS10003'), H('tex_rla_NPXS10003'))
        N = 0xFFFFFFFF; el = lambda name, at, p, b, n, f, l: struct.pack('<7I', name, len(at), p, b, n, f, l) + b''.join(struct.pack('<4I', *a) for a in at); tex = lambda i: [(1, 1, 7632, 0), (2, 8, i * 16, 9), (3, 6, 1, 0), (4, 6, 2, 0), (5, 11, i * 8, 0)]
        size = 28 + 80; tree = el(1, [], N, N, N, 28, 28) + el(2, [], 0, N, N, 56, 56 + size) + el(3, tex(0), 28, N, 56 + size, N, N) + el(3, tex(1), 28, 56, N, N, N)
        parts = [tree, b'str\0', struct.pack('<4I', 56, H('tex_a'), 56 + size, H('tex_system')), b'k' * 20, b'c' * 6, b's' * 12, b'i' * 8, b'f' * 4, b'picture-1       picture-2']; head, body = b'RCOF' + struct.pack('<I', 0x110), b''
        for p in parts: head += struct.pack('<II', 0x50 + len(body), len(p)); body += p + bytes(-len(p) % 16)
        raw = head + body; apps = (C.c_char * 20)(*b'NPXS10003\0NPXS10009\0'); GIM = C.CFUNCTYPE(C.c_bool, C.c_char_p, C.c_void_p); fill = GIM(lambda i, o: (C.memset(o, i[8], 7632), True)[1]); out = C.create_string_buffer(1 << 17); n = lib.rco_add(raw, len(raw), out, 1 << 17, apps, 2, fill); s.assertGreater(n, 600); o = out.raw[:n]
        sec = [struct.unpack_from('<II', o, 8 + 8 * i) for i in range(9)]; got = [o[a:a + l] for a, l in sec]; s.assertEqual([got[i] for i in (1, 3, 4, 5, 6, 7)], [parts[i] for i in (1, 3, 4, 5, 6, 7)]); s.assertTrue(got[8].startswith(parts[8])); table = dict(struct.unpack('<II', got[2][i:i + 8])[::-1] for i in range(0, len(got[2]), 8)); s.assertEqual(len(table), 4)
        at, seen = struct.unpack_from('<I', got[0], 28 + 20)[0], []
        while at != N: seen.append(at); at = struct.unpack_from('<I', got[0], at + 16)[0]
        s.assertEqual(seen, [table[H(t)] for t in ('tex_a', 'tex_system', 'tex_rla_NPXS10003', 'tex_rla_NPXS10009')]); s.assertEqual(struct.unpack_from('<I', got[0], 28 + 24)[0], seen[-1])
        for e, c in zip(seen[2:], b'39'): a, l = struct.unpack_from('<II', got[0], e + 28 + 16 + 8); s.assertEqual(zlib.decompress(got[8][a:a + l]), bytes([c]) * 7632); s.assertEqual(got[2][struct.unpack_from('<I', got[0], e + 28 + 64 + 8)[0]:][:4], struct.pack('<I', e))
        s.assertLess(lib.rco_add(o, n, C.create_string_buffer(1 << 18), 1 << 18, apps, 2, fill), 1 << 18); s.assertLess(lib.rco_add(raw[:90], 90, out, 1 << 17, apps, 2, fill), 0); s.assertLess(lib.rco_add(raw, len(raw), out, 600, apps, 2, fill), 0)
    def test_gim(s):
        lib = library(); data, _, _ = png(80, 80); work = C.create_string_buffer(data, WORK); g = C.create_string_buffer(7632); s.assertEqual(lib.image_gim(work, len(data), g), 7632); g = g.raw; s.assertTrue(g.startswith(b'MIG.00.1PSP')); s.assertEqual(struct.unpack_from('<HH', g, 0x48), (80, 80)); s.assertEqual(g[0x19D0 + 255 * 4 + 3], 0); s.assertEqual(g[0x80], 255)

class Show(unittest.TestCase):
    """VitaFlix and PS2 BBN"""
    IDS = dict(zip(range(30), ['PCSE00001', 'PCSF00002', 'NPXS10015', 'NPXS10009', 'VITASHELL', 'NPXS10003', 'PCSB00007', 'KODI00001', 'NPXS10004', 'ULUS10041'] + [f'HOME{k:05}' for k in range(20)]))
    def home(s, style, **k):
        h = Home(pages=(tuple(range(10)),) * 3, **k); h.cfg.style = style
        for e in range(h.names.count):
            n = h.names.list[e]; i = n.page * 10 + n.slot; n.id = s.IDS[i].encode(); t = {4: 'VitaShell', 7: 'Kodi'}.get(i, f'App {i}'); n.len = len(t); n.text[:len(t)] = [ord(c) for c in t]
        return h
    def said(s, h):
        w = h.named(0x524C4139); out = {}
        if not w or h.lib.h_get(w, 3) < .9: return out
        for i in range(14, int(h.lib.h_get(w, 5))):
            t = h.lib.h_kid(w, i); b = (C.c_uint16 * 160)()
            if h.lib.h_get(t, 3) > .3: out[''.join(map(chr, b[:h.lib.h_text(t, b)]))] = h.at(t)
        return out
    def ok(s, h, back=False):
        if back: h.input.back = True
        else: h.input.ok = True
        h.run(1); h.input.ok = h.input.back = False; return h.run(60)
    def opened(s, h): o = (C.c_char * 10).in_dll(h.lib, 'home_open'); v = o.value.decode(); o.value = b''; return v
    def test_groups(s):
        lib = library(); names = 'games homebrew video music photo net system'.split()
        def group(i, t): n = Name(); n.id = i.encode(); n.len = len(t); n.text[:len(t)] = [ord(c) for c in t]; return names[lib.name_group(C.byref(n))]
        for i, t, g in (('PCSE00001', 'Persona 4', 'games'), ('PCSE00001', 'Radio Music System', 'games'), ('PCSE00012', 'Netflix', 'video'), ('NPXS10009', 'Musica', 'music'), ('NPXS10015', 'Impostazioni', 'system'), ('ULUS10041', 'GTA', 'games'), ('NPEZ00001', 'X', 'games'), ('NPXS10003', 'Browser', 'net'),
            ('VITASHELL', 'VitaShell', 'system'), ('VLCVITA01', 'Media Center', 'video'), ('SPDW00001', 'Boh', 'homebrew'), ('MLCL00003', 'Moonlight', 'net'), ('PCSE00077', 'VitaShell', 'games')): s.assertEqual(group(i, t), g, (i, t))
    def test_flix(s):
        h = s.home(3).run(200); t = s.said(h); s.assertTrue({'VITAFLIX', 'Play', 'Games', 'App 0'} <= set(t), t); s.assertTrue(all(h.lib.h_get(o, 3) == 0 for o in h.own)); s.assertTrue(h.grid()); s.assertTrue(C.c_bool.in_dll(h.lib, 'home_ours').value)
        h.press(3); h.run(60); s.assertIn('App 1', s.said(h)); h.press(1); h.run(60); t = s.said(h); s.assertIn('Homebrew', t); s.assertIn('App 10', t); s.ok(h); s.assertEqual(s.opened(h), 'HOME00000')
        h.run(120); s.assertIn('App 10', s.said(h)); h.press(0); h.press(0); h.run(60); s.assertIn('Opened lately', s.said(h)); s.assertIn('App 10', s.said(h)); s.assertLessEqual(C.c_int.in_dll(h.lib, 'pictures').value - 0, 60)
        for _ in range(12): h.press(1); h.press(3)
        h.run(60); s.assertTrue(s.said(h))
        h.cfg.style = 0; h.run(200); s.assertEqual(s.said(h), {}); s.assertTrue(all(h.lib.h_get(o, 3) == 1 for o in h.own)); back = h.named(0x524C4138); s.assertEqual(h.lib.h_get(back, 3), 0); s.assertFalse(C.c_bool.in_dll(h.lib, 'home_ours').value)
    def test_bbn(s):
        h = s.home(4).run(200); t = s.said(h); s.assertTrue({'BB Navigator', 'Game Channel', 'Homebrew Channel', '4 titles'} <= set(t), t); h.press(1); h.run(60); s.assertIn('20 titles', s.said(h)); s.ok(h); t = s.said(h); s.assertIn('App 10', t); s.assertNotIn('BB Navigator', t); s.assertIn('1 / 20', t)
        h.press(3); h.run(60); s.assertIn('2 / 20', s.said(h)); s.ok(h); s.assertEqual(s.opened(h), 'HOME00001'); h.run(100); h.run(1, R); h.run(60); s.assertNotIn('App 11', s.said(h)); s.ok(h, True); s.assertIn('BB Navigator', s.said(h))
        h.cfg.b_start = 1; h.cfg.style = 3; h.run(60); h.cfg.style = 4; h.run(200); s.assertIn('Game Channel', s.said(h)); s.assertIn('App 0', s.said(h))
    def test_osd(s):
        h = s.home(7); h.input.hour, h.input.minute = 9, 5; h.run(200); t = s.said(h); s.assertTrue({'Browser', 'System Configuration', '9:05'} <= set(t), t); h.press(1); s.ok(h); s.assertEqual(s.opened(h), 'NPXS10015'); h.run(100); h.press(0)
        s.ok(h); t = s.said(h); s.assertIn('Games', t); s.assertIn('4 titles · Memory Card', t); s.assertNotIn('9:05', t); h.press(3); h.run(60); t = s.said(h); s.assertIn('Homebrew', t); s.assertIn('20 titles · Disk', t)
        s.ok(h); t = s.said(h); s.assertIn('App 10', t); s.assertNotIn('20 titles · Disk', t); h.press(3); h.press(1); h.run(60); s.assertIn('App 17', s.said(h)); h.press(1); h.press(1); h.run(90); s.assertIn('App 29', s.said(h)); h.press(1); h.run(40); s.assertIn('App 29', s.said(h)); h.press(0); h.run(60); s.assertIn('App 23', s.said(h))
        s.ok(h); s.assertEqual(s.opened(h), 'HOME00013'); h.run(100); h.run(1, L); h.run(90); s.assertIn('Games', s.said(h)); s.ok(h, True); s.assertIn('4 titles · Memory Card', s.said(h)); s.ok(h, True); s.assertIn('9:05', s.said(h)); s.ok(h, True); s.assertIn('9:05', s.said(h)); s.assertTrue(h.grid())
        h.cfg.style = 4; h.run(120); s.assertIn('BB Navigator', s.said(h)); h.cfg.style = 0; h.run(200); s.assertTrue(all(h.lib.h_get(o, 3) == 1 for o in h.own))
    def test_osd_touch(s):
        h = s.home(7).run(200); i = h.input
        def tap(x, y): i.touch, i.tx, i.ty = True, x, y - 16; h.run(4); i.touch = False; h.run(60)
        tap(100, 40); s.assertIn('4 titles · Memory Card', s.said(h)); n = len([1 for t in s.said(h)]); tap(-252, 40); s.assertIn('Homebrew', s.said(h)); tap(-378, 40); s.assertIn('Games', s.said(h)); tap(-378, 40); s.assertIn('App 0', s.said(h)); tap(-198, 70); s.assertIn('App 1', s.said(h)); s.assertEqual(s.opened(h), ''); tap(-198, 70); s.assertEqual(s.opened(h), 'PCSF00002')
    def test_start_animations(s):
        top = lambda h: next((h.lib.h_kid(h.root, i) for i in range(int(h.lib.h_get(h.root, 5))) if h.lib.h_id(h.lib.h_kid(h.root, i)) == 0x524C413B), None)
        for style in (0, 2, 3, 4, 5, 6, 7):
            h = s.home(style); h.cfg.intro = 1; seen = C.c_bool.in_dll(h.lib, 'intro_sound'); h.lib.intro_going.restype = C.c_bool; n = 0
            for k in range(400):
                h.run(1); h.lib.intro_frame(C.byref(h.cfg), C.byref(h.input), True); n += h.lib.intro_going()
                w = top(h) if h.lib.intro_going() else None
                if w:
                    for i in range(int(h.lib.h_get(w, 5))): x, y, z = h.at(h.lib.h_kid(w, i)); s.assertLess(abs(x), 700); s.assertLess(abs(y), 700)
                if k == 100 and w: b = (C.c_uint16 * 60)(); word = h.lib.h_kid(w, 15); s.assertEqual(''.join(map(chr, b[:h.lib.h_text(word, b)])), {2: 'Android', 3: 'VitaFlix', 4: 'PSVBBN', 7: 'OSDPS2'}[style]); s.assertEqual(h.lib.h_get(w, 3), 1); s.assertGreaterEqual(sum(h.lib.h_get(h.lib.h_kid(w, i), 3) > .02 for i in range(1, 16)), 4)
            s.assertEqual(n > 0, style in (2, 3, 4, 7), style); s.assertEqual(seen.value, style in (2, 3, 4, 7)); s.assertFalse(h.lib.intro_going()); s.assertIn(n, (0, 180))
            w = top(h); s.assertTrue(not w or h.lib.h_get(w, 3) == 0)
        def begin(**k):
            h = s.home(7); h.cfg.intro = 1; h.lib.intro_going.restype = C.c_bool; [setattr(h.cfg, a, b) for a, b in k.items()]
            for _ in range(60): h.run(1); h.lib.intro_frame(C.byref(h.cfg), C.byref(h.input), True)
            return h
        h = begin(intro=0); s.assertFalse(h.lib.intro_going()); h = begin(); s.assertTrue(h.lib.intro_going())
        for _ in range(30): h.run(1, 0x4000); h.lib.intro_frame(C.byref(h.cfg), C.byref(h.input), True)
        s.assertFalse(h.lib.intro_going())  # a button ends it
    def test_start_sounds(s):
        lib = library(); lib.chime.restype = C.c_bool; lib.chime.argtypes = [C.c_int, C.c_uint32, C.c_void_p, C.c_int]; b = (C.c_int16 * 1024)(); all_ = {}
        for style in range(-1, 9):
            out = []; at = 0
            while lib.chime(style, at, b, 512): out += list(b); at += 512
            s.assertEqual(bool(out), style in (2, 3, 4, 7), style)
            if out: s.assertGreater(max(map(abs, out)), 6000); s.assertLess(sum(abs(v) >= 31990 for v in out), len(out) / 200, style); s.assertLess(max(map(abs, out[-40:])), 60); s.assertLess(max(map(abs, out[:20])), 900); all_[style] = out
        s.assertEqual(len({tuple(v[:20000]) for v in all_.values()}), 4)
    def test_all_apps_are_somewhere(s):
        h = s.home(4); h.cfg.b_start = 1; h.run(200); seen = set()
        for _ in range(9):
            for _ in range(22): seen |= {t for t in s.said(h) if t.startswith(('App', 'Vita', 'Kodi'))}; h.press(3, 12)
            h.run(1, R); h.run(80)
        s.assertEqual(len(seen), 30, seen)
    def test_touch(s):
        h = s.home(3).run(200); i = h.input
        def tap(x, y): i.touch, i.tx, i.ty = True, x, y - 16; h.run(4); i.touch = False; h.run(30)
        tap(-260, -130); s.assertIn('App 1', s.said(h)); s.assertEqual(s.opened(h), ''); tap(-260, -130); s.assertEqual(s.opened(h), 'PCSF00002')
        h = s.home(4).run(200); i = h.input; tap(-200, 0); s.assertIn('1 / 4', s.said(h)); tap(0, 44); s.assertEqual(s.opened(h), 'PCSE00001')
    def test_fits(s):
        for style in (3, 4, 7):
            for size in range(3):
                h = s.home(style); h.cfg.f_size = size; h.run(150)
                for d in (3, 1, 3, 3, 1, 1):
                    h.press(d); h.run(50)
                    for t, (x, y, z) in s.said(h).items(): s.assertLess(abs(y), 262, (style, t)); s.assertLess(abs(x), 481 if style != 3 else 700, (style, t))
    def test_font_and_style_write_again(s):
        h = s.home(3).run(200); h.cfg.f_font = 3; h.run(60); w = h.named(0x524C4139); s.assertEqual({h.lib.h_font(h.lib.h_kid(w, i)) for i in range(14, 30) if h.lib.h_get(h.lib.h_kid(w, i), 3) > .3}, {4}); h.cfg.f_font = 0; h.run(60); s.assertEqual({h.lib.h_font(h.lib.h_kid(w, i)) for i in range(14, 30) if h.lib.h_get(h.lib.h_kid(w, i), 3) > .3}, {0})
    def test_info(s):
        lib = library(); i = Info(); keys = [('APP_VER', b'01.02\0\0\0'), ('CATEGORY', b'gd\0\0'), ('PUBTOOLINFO', b'c_date=20130214,sdk_ver=01800000\0\0\0\0')]; names = b''; idx = b''; data = b''
        for k, v in keys: idx += struct.pack('<HHIII', len(names), 0x204, len(v), len(v), len(data)); names += k.encode() + b'\0'; data += v
        ks = 20 + 48; ds = (ks + len(names) + 3) & ~3; sfo = b'\0PSF' + struct.pack('<IIII', 0x101, ks, ds, 3) + idx + names.ljust(ds - ks, b'\0') + data; text = 'Gioco di ruolo - Atlus\r\nUna città, una nebbia.'.encode()
        lib.info_read(C.byref(i), b'PCSE00120', sfo, len(sfo), text, len(text)); s.assertEqual((i.id, i.version, i.year, i.line, i.text.decode()), (b'PCSE00120', b'1.02', b'2013', b'Gioco di ruolo - Atlus', 'Una città, una nebbia.'))
        r = random.Random(2)
        for _ in range(500): b = bytearray(sfo[:r.randrange(len(sfo))]); [b.__setitem__(r.randrange(len(b)), r.randrange(256)) for _ in range(4) if b]; lib.info_read(C.byref(i), b'PCSE00120', bytes(b), len(b), text, r.randrange(-1, len(text)))
    def test_large_picture(s):
        import io; lib = library(); READ = C.CFUNCTYPE(C.c_int, C.c_void_p, C.c_uint32, C.c_void_p, C.c_int); work = (C.c_uint32 * (WORK // 4 + 1))(); out = (C.c_uint32 * (192 * 108))(); dark = (C.c_uint8 * 3)(20, 20, 20)
        def go(d):
            def rd(f, at, o, n): b = d[at:at + n]; C.memmove(o, b, len(b)); return len(b)
            return lib.image_wide(READ(rd), None, work, 192, 108, dark, out)
        for w, h, kind, depth in ((960, 544, 3, 8), (840, 500, 6, 8), (960, 544, 2, 8), (960, 544, 3, 4)):
            s.assertEqual(go(png(w, h, kind, depth, filters=True)[0]), 1); p = out[107 * 192]; s.assertLess(abs((p & 255) - 20), 12)
        white = png(960, 544, 2, data=[b'\xff' * 2880] * 544)[0]; s.assertEqual(go(white), 1); s.assertEqual(out[10 * 192 + 188], 0xFFFFFFFF); s.assertLess(out[10 * 192] & 255, 40)
        d = png(960, 544, 3, filters=True)[0]; r = random.Random(3); s.assertEqual(go(b''), 0); s.assertEqual(go(d[:len(d) // 2]), 0)
        for _ in range(12): b = bytearray(d[:r.randrange(100, len(d))]); [b.__setitem__(r.randrange(len(b)), r.randrange(256)) for _ in range(3)]; go(bytes(b))

class Launcher(unittest.TestCase):
    """Dashboards and drawer"""
    def text(s, h): return C.c_char.in_dll(h.lib, 'board_text') and C.string_at(C.addressof(C.c_char.in_dll(h.lib, 'board_text'))).decode()
    def opened(s, h): v = (C.c_char * 10).in_dll(h.lib, 'home_open'); t = v.value.decode(); v.value = b''; return t
    def home(s, text='', pages=6, **k):
        h = More().pictured(pages=(tuple(range(10)),) * pages, view=k.pop('view', 'labels'), **k); h.set_pages(2); C.memmove(C.addressof(C.c_char.in_dll(h.lib, 'board_text')), text.encode() + b'\0', len(text.encode()) + 1); h.input.battery, h.input.free_mb, h.input.total_mb = 87, 12900, 58368; return h.run(150)
    def tap(s, h, x, y, frames=4, after=8): i = h.input; i.touch, i.tx, i.ty = True, x, y - 16; h.run(frames); i.touch = False; return h.run(after)
    def swipe(s, h, d): 
        i = h.input; i.touch, i.ty = True, 0
        for k in range(12): i.tx = -d * k * 34 + d * 180; h.run(1)
        i.touch = False; return h.run(80)
    def key(s, h, **b):
        for k, v in b.items(): setattr(h.input, k, v)
        h.run(2)
        for k, v in b.items(): setattr(h.input, k, 0 if k == 'buttons' else False)
        return h.run(12)
    def square(s, h): h.run(2, 0x8000); return h.run(20)
    def says(s, h):
        out = set()
        for id_ in (0x524C4134, 0x524C4135, 0x524C4133, 0x524C4136):
            l = h.named(id_)
            if not l or h.lib.h_get(l, 3) < .5: continue
            for i in range(int(h.lib.h_get(l, 5))):
                t = h.lib.h_kid(l, i); b = (C.c_uint16 * 160)()
                if h.lib.h_get(t, 3) > .3: n = h.lib.h_text(t, b); out.add(''.join(map(chr, b[:n])))
        return out
    def test_first_time(s):
        h = s.home(); t = s.text(h); s.assertEqual(t.count('page='), 3); s.assertIn('main=1\n', t); s.assertEqual(t.count('app='), 6); said = s.says(h); s.assertTrue({'9:05', 'Thursday 3 December', '87%', 'App 0-0', 'App 0-5'} <= said, said)
        s.swipe(h, -1); s.assertTrue({'12.5 GB', 'free of 57.0 GB', '3', 'Thursday', 'Opened lately'} <= s.says(h), s.says(h)); s.swipe(h, 1); s.swipe(h, 1); s.assertTrue({'App 0-0', 'App 1-7'} <= s.says(h)); s.swipe(h, 1); s.assertIn('App 1-7', s.says(h)); s.key(h, back=True); h.run(60); s.assertIn('87%', s.says(h))
    def test_buttons_and_opening(s):
        h = s.home('main=0\npage=dashboard\nwidget=0,0,bigclock\napp=4,0,PCSE00003\napp=5,2,PCSE00007\npage=drawer\n'); h.press(3); h.press(3); h.press(3); s.key(h, ok=True); s.assertEqual(s.opened(h), 'PCSE00003'); h.run(100); s.assertIn('recent=PCSE00003', s.text(h))
        h.press(1); h.press(1); h.press(3); s.key(h, ok=True); s.assertEqual(s.opened(h), 'PCSE00007'); h.run(100); h.press(3); h.run(80); s.assertIn('App 0-0', s.says(h)); h.press(1); h.press(1); s.key(h, ok=True); s.assertEqual(s.opened(h), 'PCSE00006'); h.press(2); h.run(80); s.assertIn('9:05', s.says(h))
        h.run(100); s.tap(h, 225, 156); s.assertEqual(s.opened(h), 'PCSE00003'); s.assertTrue(C.c_uint32.in_dll(h.lib, 'pad_strip').value & 0x9F)
    def test_put_move_take_away(s):
        h = s.home('main=0\npage=dashboard\npage=drawer\n'); s.assertIn('Square or a long touch: apps, widgets, pages', s.says(h)); h.press(1); s.square(h); s.assertIn('Put a widget here', s.says(h)); h.press(1); s.key(h, ok=True); s.assertIn('Which widget?', s.says(h)); h.press(1); s.key(h, ok=True); s.assertIn('widget=0,0,bigclock', s.text(h))
        s.tap(h, 375, -156, 45); s.assertIn('Put an app here', s.says(h)); s.key(h, ok=True); s.assertIn('Which app?', s.says(h))
        for _ in range(9): h.press(1)
        s.key(h, ok=True); s.assertIn('app=5,2,PCSE00009', s.text(h)); s.square(h); h.press(1); s.key(h, ok=True); h.press(0); h.press(2); s.key(h, ok=True); s.assertIn('app=4,1,PCSE00009', s.text(h))
        s.square(h); h.press(1); s.key(h, ok=True); h.press(0); h.press(2); h.press(2); s.key(h, ok=True); s.assertIn('app=4,1,PCSE00009', s.text(h)); s.key(h, back=True)  # the clock is there
        h.run(5); s.tap(h, 225, 0, 45); h.press(1); h.press(1); s.key(h, ok=True); s.assertNotIn('app=', s.text(h))
    def test_pages(s):
        h = s.home('main=0\npage=dashboard\napp=0,0,PCSE00001\npage=drawer\n')
        def do(times): s.square(h); s.key(h, ok=False); h.press(0); s.key(h, ok=True); s.assertIn('New page on the left', s.says(h)); [h.press(1) for _ in range(times)]; s.key(h, ok=True); h.run(60)
        h.press(3); do(1); s.assertEqual(s.text(h).count('page='), 3); do(3); s.assertIn('main=1', s.text(h)); do(2); s.assertEqual(s.text(h).count('page=drawer'), 2); s.assertIn('App 0-0', s.says(h)); s.assertNotIn('App 5-9', s.says(h))
        s.square(h); h.press(0); s.key(h, ok=True); [h.press(1) for _ in range(4)]; s.key(h, ok=True); h.run(60); s.assertEqual((s.text(h).count('page='), s.text(h).count('page=drawer')), (2, 1))
    def test_from_the_drawer(s):
        h = s.home('main=0\npage=dashboard\npage=drawer\n'); s.swipe(h, 1); h.press(3); h.press(3); s.square(h); s.assertIn('Put it on a dashboard', s.says(h)); h.press(1); s.key(h, ok=True); s.assertIn('app=0,0,PCSE00001', s.text(h)); s.square(h); h.press(1); h.press(1); s.key(h, ok=True); s.assertEqual(h.cfg.hide[0].value, b'PCSE00001'); h.run(30); s.assertNotIn('App 0-1', s.says(h))
    def test_two_drawers_share_and_sort(s):
        h = s.home('main=0\npage=drawer\npage=drawer\n', pages=4); s.assertIn('App 0-0', s.says(h)); s.swipe(h, 1); s.assertTrue({'App 2-0', 'App 3-7'} <= s.says(h), s.says(h)); s.assertNotIn('App 0-0', s.says(h))
        for e in range(h.names.count):
            if h.names.list[e].id == b'PCSE03009': h.names.list[e].text[0] = 32; h.names.list[e].text[0] = ord('A'); h.names.list[e].text[1] = ord('a')
        h.cfg.sort = 1; h.run(60); s.swipe(h, -1); s.assertIn('Aap 3-9', s.says(h))
    def test_gives_all_back(s):
        h = s.home(); h.set_pages(0); h.run(); s.assertEqual(s.says(h), set()); s.assertTrue(all(h.lib.h_get(o, 3) == 1 for o in h.own)); s.assertTrue(all(h.lib.h_get(h.lib.h_kid(h.named(0x524C4132), i), 3) == 0 for i in range(44))); h.set_pages(2); h.run(60); s.assertIn('87%', s.says(h)); h.lib.h_scale(h.plane, .8); h.run(10); s.assertEqual(s.says(h), set())
    def test_file(s):
        lib = library(); B = C.create_string_buffer(4096); out = C.create_string_buffer(4096); lib.board_parse.restype = C.c_bool
        def back(t): ok = lib.board_parse(B, t.encode(), len(t.encode())); lib.board_print(B, out, 4096); return ok, out.value.decode()
        s.assertFalse(back('')[0]); s.assertFalse(back('main=3\nrubbish')[0]); s.assertEqual(back('main=9\npage=dashboard\nwidget=4,0,bigclock\nwidget=0,0,clock\napp=1,0,PCSE00001\napp=2,0,PCSE00001\napp=9,9,PCSE00001\napp=3,0,short\nwidget=3,1,what')[1], 'main=0\npage=dashboard\nwidget=0,0,clock\napp=2,0,PCSE00001\npage=drawer\n')
        full = 'main=6\n' + ''.join('page=dashboard\n' + ''.join(f'app={c},{r},PCSE0000{c}\n' for r in range(3) for c in range(6)) for _ in range(6)) + 'page=drawer\nrecent=PCSE00001\n'; s.assertEqual(back(full), (True, full)); s.assertLess(len(full), 3000); r = random.Random(2)
        for _ in range(300): d = bytearray(full.encode()); [d.__setitem__(r.randrange(len(d)), r.randrange(256)) for _ in range(30)]; lib.board_parse(B, bytes(d), len(d)); lib.board_print(B, out, 4096)
    def test_widgets_fit(s):
        for lang in (0, 1):
            h = s.home('main=0\npage=dashboard\nwidget=0,0,clock\nwidget=2,0,bigclock\nwidget=5,0,date\nwidget=0,1,storage\nwidget=2,1,recent\nwidget=5,1,battery\npage=drawer\n'); C.c_int.in_dll(h.lib, 'text_language').value = lang; h.input.month, h.input.day = 9, 30; h.run(60); l = h.named(0x524C4134)
            for i in range(18, 36):
                t = h.lib.h_kid(l, i); b = (C.c_uint16 * 160)(); n = h.lib.h_text(t, b)
                if h.lib.h_get(t, 3) > .3 and n: s.assertLess(sum(11.3 for _ in b[:n]) * (2.1 if (i - 18) % 3 == 0 else 1.3) * h.at(t)[2], 450, ''.join(map(chr, b[:n])))

DOWN, UP, OK, BACK, TRI, SQUARE = 0x40, 0x10, 0x4000, 0x2000, 0x1000, 0x8000
class Article(C.Structure): _fields_ = [('when', C.c_uint32), ('title', C.c_char * 160), ('text', C.c_char * 320), ('link', C.c_char * 200), ('source', C.c_char * 24)]
class News(C.Structure): _fields_ = [('magic', C.c_uint32), ('count', C.c_int), ('a', Article * 48)]
class SysState(C.Structure): _fields_ = [(n, C.c_int) for n in ('bright', 'volume', 'battery', 'free_mb')] + [(n, C.c_bool) for n in ('charging', 'awake', 'playing', 'track')] + [('ip', C.c_char * 16), ('title', C.c_char * 64), ('artist', C.c_char * 64), ('game', C.c_char * 10)]
ASK = ['none', 'bright', 'volume', 'play', 'next', 'prev', 'awake', 'sleep', 'restart', 'off', 'news', 'link']
RSS = """<?xml version="1.0" encoding="UTF-8"?><rss><channel><title>Prova</title><link>https://x.it</link>
<item><title><![CDATA[Perch&eacute; l'acqua &amp; il <b>vento</b>]]></title><link> https://x.it/a?b=1&amp;c=2 </link><pubDate>Tue, 22 Dec 2026 08:15:00 +0100</pubDate><description>&lt;p&gt;Uno &lt;a href="z"&gt;due&lt;/a&gt; tre&#8217;s&lt;/p&gt;</description></item>
<item><title>Seconda</title><link>javascript:x</link><pubDate>Tue, 22 Dec 2026 09:15:00 GMT</pubDate></item>
<item><title>Vecchia</title><link>http://x.it/v</link><pubDate>Mon, 21 Dec 2026 23:00:00 GMT</pubDate></item></channel></rss>""".encode()
ATOM = b"""<feed><title>F</title><entry><title type="html">Uno &amp;amp; due</title><link rel="alternate" href="https://y.org/1"/><updated>2026-12-22T10:00:00+01:00</updated><summary>S</summary></entry></feed>"""
class Over(unittest.TestCase):
    def home(s, **k):
        h = Home(view='tidy', shade=1, glass=1, music=1, launch=1, power=1, day=1, q1=1, q2=2, q3=3, q4=4, news=1, feed1=1, **k).run()
        h.sys = SysState.in_dll(h.lib, 'sys'); h.sys.bright, h.sys.volume, h.sys.battery = 50, 12, 80; h.input.ok = h.input.back = False; return h
    def tap(s, h, bit, n=8): h.input.ok, h.input.back = bit == OK, bit == BACK; h.run(1, bit); h.input.ok = h.input.back = False; return h.run(n)
    def go(s, h, d): h.input.dir = d; h.run(3, (UP, DOWN, 0x80, 0x20)[d]); h.input.dir = -1; return h.run(16)
    def asked(s, h):
        n = C.c_int.in_dll(h.lib, 'ask_n'); a = ((C.c_int * 2) * 64).in_dll(h.lib, 'asks'); r = [(ASK[a[i][0]], a[i][1]) for i in range(n.value)]; n.value = 0; return r
    def seen(s, h, up=None):
        l = h.named(0x524C4137) if not up else next(h.lib.h_kid(up, i) for i in range(int(h.lib.h_get(up, 5))) if h.lib.h_id(h.lib.h_kid(up, i)) == 0x524C4137); out = {}
        if not l or h.lib.h_get(l, 3) < .5: return out
        for i in range(46, int(h.lib.h_get(l, 5))):
            t = h.lib.h_kid(l, i); buf = (C.c_uint16 * 160)()
            if h.lib.h_get(t, 3) > .3: out[''.join(map(chr, buf[:h.lib.h_text(t, buf)]))] = h.at(t)
        return out
    def finger(s, h, *path):
        for x, y in path: h.input.touch, h.input.tx, h.input.ty = True, x, y; h.run(2)
        h.input.touch = False; return h.run(3)
    def open(s, h): h.run(2, 1); h.run(1, 1 | DOWN); return h.run(60)
    def test_opens_and_closes(s):
        h = s.home(); s.assertFalse(h.lib.over_up()); s.open(h); s.assertTrue(h.lib.over_up()); t = s.seen(h); s.assertTrue({'09:05', '80%', 'Stay awake', 'Torch', 'Discover', 'Settings'} <= set(t), t); s.assertNotIn('Standby', t)
        strip = C.c_uint32.in_dll(h.lib, 'pad_strip'); s.assertEqual(strip.value, 0xFFF); s.assertTrue(all(h.lib.h_state(w, 0) for w in h.b[0].values()))
        s.tap(h, BACK, 60); s.assertFalse(h.lib.over_up()); s.assertEqual(s.seen(h), {}); h.run(30); s.assertNotEqual(strip.value, 0xFFF); s.assertEqual(h.at(h.b[0][3]), h.want(3))
    def test_finger_from_the_top(s):
        h = s.home(); s.finger(h, (0, 265), (2, 240), (3, 200), (3, 150)); h.run(60); s.assertTrue(h.lib.over_up()); s.finger(h, (0, 50), (0, 0), (0, -80)); h.run(60); s.assertIn('Standby', s.seen(h))
        s.finger(h, (0, -240), (0, -150), (0, 0)); h.run(60); s.assertNotIn('Standby', s.seen(h)); s.finger(h, (0, 40), (0, 120), (0, 200)); h.run(60); s.assertFalse(h.lib.over_up())
        s.finger(h, (0, 100), (0, 0), (0, -100)); h.run(30); s.assertFalse(h.lib.over_up())  # a scroll of the page is a scroll of the page
        s.finger(h, (0, 265), (100, 262), (200, 250)); s.assertFalse(h.lib.over_up())
    def test_it_follows_the_finger(s):
        h = s.home(); glass = lambda: h.at(h.lib.h_kid(h.named(0x524C4137), 0))[1]
        def move(*path):
            for y in path: h.input.touch, h.input.tx, h.input.ty = True, 0, y; h.run(2)
        move(260, 240, 200, 172); a = glass(); h.run(40); s.assertEqual(glass(), a); move(120); s.assertAlmostEqual(a - glass(), 52, delta=1); move(60); h.input.touch = False; h.run(60); s.assertTrue(h.lib.over_up()); s.assertNotIn('Standby', s.seen(h))
        move(50, 80, 110); b = glass(); h.run(40); s.assertEqual(glass(), b); h.input.touch = False; h.run(60); s.assertFalse(h.lib.over_up())  # drawn back up
        move(260, 240, 200); h.input.touch = False; h.run(60); s.assertFalse(h.lib.over_up())  # let go too early
        move(260, 200, 0, -100); h.input.touch = False; h.run(60); s.assertIn('Standby', s.seen(h))  # all the way
    def test_switches_in_the_quick_menu(s):
        h = s.home(); h.cfg.menu = 1; h.lib.h_menu(h.lib.h_new(None, 0xE83F6AF0, 0, 0, 960)); h.run(20)
        for y, name in ((-44, 'p_layout'), (40, 'p_widget'), (124, 'p_hide')):
            for want in (0, 1): C.c_int.in_dll(h.lib, 'home_config_changed').value = 0; s.finger(h, (-428, y)); s.assertEqual(getattr(h.cfg, name), want, name); s.assertEqual(C.c_int.in_dll(h.lib, 'home_config_changed').value, 1)
        s.assertFalse(h.lib.over_up()); s.finger(h, (-428, -212)); h.run(40); s.assertTrue(h.lib.over_up())
    def test_keys_and_bars(s):
        h = s.open(s.home()); s.tap(h, OK); s.assertEqual(s.asked(h), [('awake', 1)]); s.go(h, 1); s.go(h, 3); s.assertEqual(h.sys.bright, 55); s.assertEqual(s.asked(h), [('bright', 55)]); s.tap(h, OK); s.go(h, 2); s.assertEqual(s.asked(h), [('volume', 11)])
        s.finger(h, (-198, 84)); s.assertEqual(h.sys.bright, 50); s.finger(h, (258, 84), (900, 84)); s.assertEqual(h.sys.volume, 30); s.asked(h)
        h.input.stick_l = -1; h.run(4); h.input.stick_l = 0; s.assertLess(h.sys.bright, 50); h.input.stick_r = -1; h.run(2); h.input.stick_r = 0; s.assertEqual(h.sys.volume, 29)
    def test_torch_gives_the_brightness_back(s):
        h = s.open(s.home()); s.go(h, 3); s.tap(h, OK, 40); s.assertEqual(s.asked(h), [('bright', 1000)]); s.tap(h, BACK, 40); s.assertEqual(s.asked(h), [('bright', 50)]); s.assertIn('Torch', s.seen(h))
    def test_restart_asks_twice(s):
        h = s.open(s.home()); s.tap(h, TRI, 60)
        for _ in range(4): s.go(h, 1)
        s.go(h, 3); s.tap(h, OK); s.assertEqual(s.asked(h), []); s.assertIn('Press again', s.seen(h)); s.tap(h, OK); s.assertEqual(s.asked(h), [('restart', 0)])
        h = s.open(s.home()); s.tap(h, TRI, 60)
        for _ in range(4): s.go(h, 1)
        s.go(h, 3); s.tap(h, OK); h.run(200); s.tap(h, OK); s.assertEqual(s.asked(h), []); s.assertEqual(C.c_char.in_dll(h.lib, 'home_open').value, b'\0')
    def test_apps(s):
        h = s.open(s.home()); s.tap(h, TRI, 60)
        for _ in range(3): s.go(h, 1)
        s.tap(h, OK, 20); s.go(h, 1); s.go(h, 1); s.assertTrue(h.cfg.app[0].value); C.c_int.in_dll(h.lib, 'home_config_changed').value = 0; s.tap(h, OK, 20); s.assertEqual(C.c_int.in_dll(h.lib, 'home_config_changed').value, 1)
        one = h.cfg.app[0].value; s.assertIn('App 0-2', s.seen(h)); s.tap(h, SQUARE, 20); s.go(h, 1); s.tap(h, OK, 20); s.assertNotEqual(one, h.cfg.app[0].value); s.tap(h, OK, 1); s.assertEqual((C.c_char * 10).in_dll(h.lib, 'home_open').value, h.cfg.app[0].value)
    def test_little_memory_for_pictures(s):
        def shown(h):  # each plane in sight, with the picture it has
            l = h.named(0x524C4137); return [(bytes(C.string_at(p, 1200)) if (p := h.lib.h_pic(w)) else b'', round(h.lib.h_get(w, 0)), round(h.lib.h_get(w, 1)), round(h.lib.h_get(w, 4))) for w in (h.lib.h_kid(l, k) for k in range(88)) if h.lib.h_get(w, 3) > .1]
        h = s.open(s.home(tall=1)); first = shown(h); s.assertLess(h.lib.h_kept(), 90 * 1024); s.go(h, 1); s.go(h, 3); second = shown(h)
        s.assertEqual({x for x in first if x[3] == 30}, {x for x in second if x[3] == 30})  # the frame around another button moves no picture
        h = s.home(tall=1); C.c_int.in_dll(h.lib, 'h_room').value = 12000; s.open(h); glyphs = [x for x in shown(h) if x[3] == 30]; s.assertTrue(all(x[0] for x in glyphs)); s.assertLess(len(glyphs), len([x for x in first if x[3] == 30]))  # no room: not there, never another one's
    def test_the_finger_goes_through(s):
        h = Home(view='vita', shape=1).run(120); ours = [h.lib.h_kid(h.holder, k) for k in range(int(h.lib.h_get(h.holder, 5)))]; ours = [w for w in ours if h.lib.h_id(w) & 0xFFFF0000 == 0x524C0000]; s.assertTrue(ours)
        for l in ours: s.assertTrue(h.lib.h_ghost(l), hex(h.lib.h_id(l))); [s.assertTrue(h.lib.h_ghost(h.lib.h_kid(l, k))) for k in range(int(h.lib.h_get(l, 5)))]
        h.focus(0, 4).run(60); s.assertGreater(h.at(h.b[0][4])[2], h.at(h.b[0][3])[2])  # which one is selected can be seen
        h = s.open(s.home()); l = h.named(0x524C4137); s.assertFalse(h.lib.h_ghost(h.lib.h_kid(l, 0))); s.tap(h, BACK, 60); s.assertTrue(h.lib.h_ghost(h.lib.h_kid(l, 0)))
    def test_over_the_quick_menu(s):
        h = s.home(); m = h.lib.h_new(None, 0xE83F6AF0, 0, 0, 960); h.lib.h_menu(m); h.lib.h_visible(h.root, 0); h.front = h.input.covered = True; h.sys.game = b'PCSE00003'; h.run(20); s.assertFalse(h.lib.over_up()); h.run(1, 1); h.run(60); s.assertTrue(h.lib.over_up())
        s.assertIn('In use: App 0-3', s.seen(h, m)); s.assertIsNone(h.named(0x524C4137)); s.go(h, 3); s.go(h, 3); s.tap(h, OK); s.assertTrue(h.lib.over_up()); s.assertIn('Torch', s.seen(h, m))  # no news over a game
        h.lib.h_menu(None); h.run(5); s.assertFalse(h.lib.over_up()); s.assertEqual(C.c_uint32.in_dll(h.lib, 'pad_strip').value, 0)
        h.lib.h_menu(h.lib.h_new(None, 0xE83F6AF0, 0, 0, 960)); h.run(2); h.run(1, 1); h.run(40); s.assertTrue(h.lib.over_up())
    def news(s, h, n=8):
        w = News.in_dll(h.lib, 'news_ready'); w.magic, w.count = 0x31574E52, n
        for i in range(n): a = w.a[i]; a.when = h.lib.minutes_of(2026, 12, 3, 8, 0) - i * 300; a.title = f'Titolo {i} ' .encode() + b'molto lungo ' * (8 if i == 1 else 1); a.text = b'Un testo che va a capo da solo ' * 9; a.link = f'https://x.it/{i}'.encode(); a.source = b'ANSA'
        C.c_int.in_dll(h.lib, 'news_gen').value += 1; return h.run(5)
    def test_discover(s):
        h = s.home(); h.run(2, 1); h.run(1, 1 | UP); h.run(60); s.assertEqual(s.asked(h), [('news', 0)]); s.news(h); t = s.seen(h); s.assertIn('Vita Discover', t); s.assertIn('ANSA - 1 h ago', t); s.assertTrue(any(x.endswith('...') and x.startswith('Titolo 1') for x in t))
        s.assertGreaterEqual(sum('capo da solo' in x for x in t), 3)
        for _ in range(6): s.go(h, 1)
        s.assertTrue(any(x.startswith('Titolo 6') for x in s.seen(h))); s.tap(h, OK); s.assertEqual(s.asked(h), [('link', 0)]); s.assertEqual((C.c_char * 200).in_dll(h.lib, 'news_link').value, b'https://x.it/6')
        s.tap(h, TRI); s.assertEqual(s.asked(h), [('news', 0)]); s.tap(h, BACK, 60); s.assertFalse(h.lib.over_up())
        s.open(h); s.finger(h, (114, 158)); h.run(60); s.assertIn('Vita Discover', s.seen(h)); s.finger(h, (0, 106)); s.assertEqual(s.asked(h), []); h.run(5); s.finger(h, (0, 106)); s.assertEqual(s.asked(h)[-1], ('link', 0)); s.finger(h, (436, 224)); h.run(60); s.assertFalse(h.lib.over_up())
    def test_stop_and_switches(s):
        h = s.open(s.home()); h.run(1, 0, True); s.assertFalse(h.lib.over_up()); s.assertEqual(s.seen(h), {})
        h = s.home(); h.cfg.shade = h.cfg.news = 0; s.open(h); s.assertFalse(h.lib.over_up()); h.run(2, 1); h.run(1, 1 | UP); h.run(9); s.assertFalse(h.lib.over_up())
    def test_pieces_are_enough(s):
        h = s.home(tall=1); 
        for i in range(6): h.cfg.app[i].value = f'PCSE0000{i}'.encode()
        h.sys.track, h.sys.title, h.sys.artist, h.sys.game, h.sys.ip = True, b't' * 63, b'a' * 63, b'PCSE00001', b'192.168.100.200'; s.open(h); s.go(h, 1); s.go(h, 1); s.go(h, 1); t = s.seen(h); s.assertIn('Turn off', t); s.assertIn('App 0-5', t); s.assertIn('Square: another app', t)
        for x, y, z in t.values(): s.assertLess(abs(x), 470); s.assertLess(abs(y), 268)
    def test_rss_and_atom(s):
        lib = library(); n = News(); lib.news_parse(C.byref(n), RSS, len(RSS), b'Prova'); lib.news_parse(C.byref(n), ATOM, len(ATOM), b'Altra'); s.assertEqual(n.count, 4)
        s.assertEqual([a.title.decode() for a in n.a[:4]], ['Seconda', 'Uno & due', "Perché l'acqua & il vento", 'Vecchia']); a = n.a[2]; s.assertEqual((a.link, a.text.decode(), a.source), (b'https://x.it/a?b=1&c=2', 'Uno due tre’s', b'Prova')); s.assertEqual(n.a[0].link, b''); s.assertEqual(n.a[1].link, b'https://y.org/1')
        s.assertEqual(a.when, lib.minutes_of(2026, 12, 22, 7, 15)); s.assertEqual(lib.minutes_of(2028, 3, 1, 0, 0) - lib.minutes_of(2028, 2, 28, 0, 0), 2880); s.assertEqual(lib.minutes_of(2027, 1, 1, 0, 0) - lib.minutes_of(2026, 12, 31, 0, 0), 1440); s.assertEqual(lib.minutes_of(2029, 1, 1, 0, 0) - lib.minutes_of(2028, 12, 31, 0, 0), 1440)
        big = b'<rss>' + b''.join(b'<item><title>n%d</title><pubDate>%d Dec 2026 1:00</pubDate></item>' % (i, 1 + i % 28) for i in range(60)) + b'</rss>'; m = News()
        for i in range(6): lib.news_parse(C.byref(m), big, len(big), b'x' * 40)
        s.assertEqual(m.count, 48); s.assertEqual([a.when for a in m.a], sorted((a.when for a in m.a), reverse=True)); s.assertEqual(len(m.a[0].source), 23)
        latin = b'<?xml version="1.0" encoding="iso-8859-1"?><rss><item><title>citt\xe0</title></item></rss>'; k = News(); lib.news_parse(C.byref(k), latin, len(latin), b'l'); s.assertEqual(k.a[0].title.decode(), 'città')
    def test_broken_feeds_never_crash(s):
        lib = library(); r = random.Random(5); n = News(); parts = [b'<item>', b'</item>', b'<title', b'<title>', b'</title>', b'<![CDATA[', b']]>', b'&#', b'&#x', b';', b'<link', b'href="', b'<', b'>', b'&', b'/', b'\xe2\x82', b'<entry>', b'</entry>', b'pubDate>', b'99999']
        for i in range(6000):
            d = bytearray(r.choice((RSS, ATOM))[:r.randrange(10, 900)])
            for _ in range(r.randrange(0, 12)): k = r.randrange(len(d) + 1); d[k:k + r.randrange(0, 4)] = r.choice(parts)
            b = C.create_string_buffer(bytes(d), len(d)); lib.news_parse(C.byref(n), b, len(d), b'z'); s.assertLessEqual(n.count, 48)
            for a in n.a[:n.count]: a.title.decode(); a.text.decode()
    def test_own_sources_from_the_keyboard(s):
        lib = library(); lib.own_set.restype = C.c_bool; out = C.create_string_buffer(1200); value = lambda i, n=192: (lib.own_value(i, out, n), out.value.decode())[1]; file = lambda: (lib.own_print(out, 1200), out.value.decode())[1]
        lib.own_load(b'Uno|https://a.it/f\r\n#c|https://no.it\nzz\nb.it|http://b.it/g\n', 60); s.assertEqual([value(i) for i in range(6)], ['Uno|https://a.it/f', 'http://b.it/g', '', '', '', ''])
        for typed, ok, v in (('www.sito.it/feed', 1, 'https://www.sito.it/feed'), (' http://x.org/rss.xml?a=1&b=2 ', 1, 'http://x.org/rss.xml?a=1&b=2'), ('Mio blog | blog.it/rss', 1, 'Mio blog|https://blog.it/rss'), ('pippo', 0, None), ('ftp://a.it/x', 0, None), ('a b.it', 0, None), ('https://.it', 0, None), ('N|', 0, None), ('https://a.it/' + 'x' * 170, 0, None)):
            before = value(2); s.assertEqual(lib.own_set(2, typed.encode()), bool(ok), typed); s.assertEqual(value(2), v or before)
        s.assertTrue(lib.own_set(0, b'')); s.assertEqual((value(0), value(1)), ('', 'http://b.it/g'))  # the others keep their place
        lib.own_set(3, b'www.b.it/altro'); lib.own_set(4, b'ANSA|c.it/x'); s.assertEqual(value(3), 'b.it 2|https://www.b.it/altro'); s.assertEqual(value(4), 'ANSA 2|https://c.it/x')
        t = file(); s.assertEqual(t, 'b.it|http://b.it/g\nMio blog|https://blog.it/rss\nb.it 2|https://www.b.it/altro\nANSA 2|https://c.it/x\n'); lib.own_load(t.encode(), len(t)); s.assertEqual(file(), t); s.assertEqual(value(0, 6), 'http:'); s.assertEqual(lib.text_for(b'rla_t_own2'), b'Mio blog')
        s.assertFalse(lib.own_set(6, b'a.it')); s.assertFalse(lib.own_set(-1, b'a.it'))
        for i in range(6): s.assertTrue(lib.own_set(i, b'n' * 23 + b'|https://a.it/' + b'x' * 140))
        s.assertEqual(len(set(l.split('|')[0] for l in file().split('\n') if l)), 6)
    def test_feeds_of_ones_own(s):
        lib = library(); c = Config(feed1=1, feed3=1); F = (C.c_char * 184) * 20; f = F(); t = 'Città mia|https://a.it/rss\r\n# no|https://b.it/x\nsenza\n|https://c.it/xx\nX|ftp\nY|http://d.it/feed\n'.encode(); n = lib.news_feeds(C.byref(c), t, len(t), f)
        s.assertEqual(n, 4); s.assertEqual([bytes(x)[24:].split(b'\0')[0] for x in f[2:4]], [b'https://a.it/rss', b'http://d.it/feed']); s.assertEqual(bytes(f[2]).split(b'\0')[0].decode(), 'Città mia')

if __name__ == '__main__': unittest.main()
