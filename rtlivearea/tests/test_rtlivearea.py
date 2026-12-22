#!/usr/bin/env python3
"""The plugin's logic on a PC, with a pretend home screen and a real SQLite database."""
import ctypes as C, os, random, shutil, sqlite3, subprocess, tempfile, unittest
HERE = os.path.dirname(os.path.abspath(__file__)); SRC = HERE + '/../src/'
TMP = tempfile.mkdtemp(); SO = TMP + '/rla.so'
subprocess.run(['cc', '-std=gnu17', '-g', '-O1', '-Wall', '-Wextra', '-Werror', '-Wno-missing-field-initializers', '-fno-builtin', '-fsanitize=undefined', '-fno-sanitize-recover', '-shared', '-fPIC',
                HERE + '/host.c', *(SRC + f + '.c' for f in ('home', 'layout', 'names', 'config', 'text')), '-o', SO], check=True)
VIEWS = ['vita', 'labels', 'tidy', 'list2', 'list1', 'hero', 'honey', 'ring', 'cross', 'flow', 'wheel', 'dock', 'clock', 'stairs', 'edges', 'wave']
FOLLOW = VIEWS[8:12]
GRID = [(-229, 158), (0, 158), (229, 158), (-336, 4), (-112, 4), (112, 4), (336, 4), (-229, -150), (0, -150), (229, -150)]
SELECT, L, R = 1, 0x100, 0x200
KEYS = ('view', 'size', 'labels', 'text', 'color', 'anim', 'zoom', 'dim', 'scroll', 'idle', 'tilt', 'dots', 'combo')
class Config(C.Structure): _fields_ = [(n, C.c_int) for n in KEYS] + [('page', C.c_int * 10), ('title', (C.c_char * 25) * 10)]
class Input(C.Structure): _fields_ = [('buttons', C.c_uint32), ('tilt_x', C.c_float), ('tilt_y', C.c_float)] + [(n, C.c_int) for n in ('hour', 'minute', 'day', 'month', 'year')] + [('stop', C.c_bool)]
class Place(C.Structure): _fields_ = [(n, C.c_float) for n in 'xysa']
class Label(C.Structure): _fields_ = [('shown', C.c_bool), ('side', C.c_bool)] + [(n, C.c_float) for n in 'xywsa']
class Spot(C.Structure): _fields_ = [('shown', C.c_bool)] + [(n, C.c_float) for n in 'xyws']
class Name(C.Structure): _fields_ = [('page', C.c_int16), ('slot', C.c_uint8), ('len', C.c_uint8), ('text', C.c_uint16 * 40)]
class Names(C.Structure): _fields_ = [('count', C.c_int), ('list', Name * 300)]

def library():
    copy = tempfile.mktemp(suffix='.so', dir=TMP); shutil.copy(SO, copy)  # fresh statics for every test
    lib = C.CDLL(copy); P = C.c_void_p; F = C.c_float
    lib.h_new.restype = lib.h_kid.restype = P; lib.h_new.argtypes = [P, C.c_uint32, F, F, F]; lib.h_kid.argtypes = [P, C.c_int]
    lib.h_get.restype = F; lib.h_get.argtypes = [P, C.c_int]; lib.h_id.restype = C.c_uint32; lib.h_id.argtypes = [P]
    lib.h_pos.argtypes = [P, F, F]; lib.h_scale.argtypes = [P, F]; lib.h_text.argtypes = [P, P]
    for f in (lib.h_root, lib.h_free): f.argtypes = [P]
    lib.h_size.argtypes = [P, F, F]
    for f in (lib.h_busy, lib.h_visible, lib.h_focus): f.argtypes = [P, C.c_int]
    lib.home_frame.argtypes = [C.POINTER(Config), C.POINTER(Names), C.c_uint32, C.POINTER(Input)]
    lib.h_load.argtypes = [C.POINTER(Names), C.c_char_p]; lib.h_load.restype = C.c_bool
    lib.layout_place.restype = Place; lib.layout_label.restype = Label; lib.layout_caption.restype = Spot; lib.text_for.restype = C.c_char_p; lib.text_for.argtypes = [C.c_char_p]
    lib.settings_place.restype = P; lib.settings_place.argtypes = [P, C.c_int]; lib.config_field.restype = C.POINTER(C.c_int)
    return lib

def database(path, pages, page_size=4096, extra=0):
    if os.path.exists(path): os.remove(path)
    db = sqlite3.connect(path); db.execute(f'pragma page_size={page_size}')
    db.execute('create table tbl_other(a)')
    db.execute('create table tbl_appinfo_page(pageId INTEGER PRIMARY KEY, pageNo INT, themeFile TEXT, bgColor INT)')
    db.execute('create table tbl_appinfo_icon(pageId INT, pos INT, iconPath TEXT, title TEXT COLLATE NOCASE, type TEXT, command TEXT, titleId TEXT, icon0Type TEXT, reserved01 TEXT)')
    order = list(enumerate(pages)); random.Random(3).shuffle(order)
    for no, page in order:
        pid = 100 + no * 7
        db.execute('insert into tbl_appinfo_page values(?,?,?,?)', (pid, no * 2, None, 0))
        for slot, title in page.items(): db.execute('insert into tbl_appinfo_icon values(?,?,?,?,?,?,?,?,?)', (pid, slot, f'ur0:appmeta/X/{slot}.png', title, '0', None, 'PCSE00001', '7', 'x' * extra))
    db.execute('insert into tbl_appinfo_page values(9999,-100000000,null,0)'); db.execute("insert into tbl_appinfo_icon values(9999,0,'p','In a folder','0',null,'A','7',null)")
    db.commit(); db.close()

class Home:
    """page_top > holder > scroll box > plane > pages > inner > container > bubbles"""
    def __init__(s, pages=((0, 1, 2, 3, 4, 5, 6, 7, 8, 9), (0, 2, 5), (1,)), view='labels', names=True, **cfg):
        s.lib = library(); n = s.lib.h_new; s.pages = pages
        s.root = n(None, 0x5E9535B3, 0, 0, 960); s.holder = n(s.root, 0xCBD8EDA5, 0, -16, 960); s.box = n(s.holder, 0x0E61B084, 0, 0, 960); s.plane = n(s.box, 1, 0, 0, 960)
        s.page, s.inner, s.own, s.b = [], [], [], []
        for i, slots in enumerate(pages):
            s.page.append(n(s.plane, 2, 0, -512 * i, 960)); s.inner.append(n(s.page[i], 3, 0, 0, 960)); s.own.append(n(s.inner[i], 0xC6063E76, 0, 0, 960))
            s.b.append({k: n(s.own[i], 10 + k, *GRID[k], 138) for k in slots})
        s.lib.h_root(s.root); s.cfg = Config(view=VIEWS.index(view), size=1, labels=1, text=1, anim=1, combo=1); s.input = Input(hour=9, minute=5, day=3, month=12, year=2026)
        for k, v in cfg.items(): setattr(s.cfg, k, v)
        s.names = Names(); s.gen = 1
        if names:
            database(TMP + '/a.db', [{k: f'App {i}-{k}' for k in p} for i, p in enumerate(pages)]); assert s.lib.h_load(s.names, (TMP + '/a.db').encode())
    def run(s, frames=100, pad=0, stop=False):
        s.input.buttons, s.input.stop = pad, stop
        for _ in range(frames): s.lib.home_frame(s.cfg, s.names, s.gen, s.input)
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
            t = s.lib.h_kid(w, i); buf = (C.c_uint16 * 64)()
            if s.lib.h_get(t, 3) > 0.5: n = s.lib.h_text(t, buf); out[''.join(map(chr, buf[:n]))] = s.at(t)
        return out
    def focus(s, page, slot):
        for b in s.b:
            for w in b.values(): s.lib.h_focus(w, 0)
        if slot is not None: s.lib.h_focus(s.b[page][slot], 1)
        return s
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
        for v in range(1, 16):
            for size, labels, n in ((0, 1, 10), (1, 1, 10), (2, 1, 10), (2, 0, 10), (1, 1, 7), (1, 1, 2), (1, 1, 1)):
                for cur in range(n if VIEWS[v] in FOLLOW else 1):
                    c = Config(view=v, size=size, labels=labels, text=2); ps = [lib.layout_place(C.byref(c), i, n, cur) for i in range(n)]
                    for i, p in enumerate(ps):
                        half = 64 * p.s; m = f'{VIEWS[v]} size {size} bubble {i} of {n}, {cur} selected'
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
        h = Home().run(); s.assertEqual(set(h.labels()), {f'App 0-{k}' for k in range(10)})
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
        h = Home().run(); f = h.lib.h_new(h.holder, 77, 0, 0, 900); h.lib.h_new(f, 0xC6063E76, 0, 0, 1200); h.run(20); s.assertEqual(h.labels(), {})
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
        h.run(1, SELECT); h.run(5, SELECT | L); h.run(1, SELECT); h.run(5, SELECT | L); s.assertEqual(h.cfg.view, 0); h.run(1, SELECT); h.run(1, SELECT | L); s.assertEqual(h.cfg.view, 15)
        h.run(1); h.run(3, R); s.assertEqual(h.cfg.view, 15); h.cfg.combo = 0; h.run(1); h.run(3, SELECT | R); s.assertEqual(h.cfg.view, 15)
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
            open(TMP + '/d.db', 'wb').write(d); lib.h_load(n, (TMP + '/d.db').encode()); s.assertLessEqual(n.count, 300)
    def test_config(s):
        lib = library(); c = Config(); out = C.create_string_buffer(1024); lib.config_defaults(C.byref(c)); s.assertEqual([getattr(c, k) for k in KEYS], [1, 1, 1, 1, 0, 1, 1, 0, 0, 0, 0, 0, 1])
        t = '# mine\r\n view = list1 \r\nsize=2\ntext=7\nlabels=0\nanim=\nzzz\ncombo=0\npage3 = ring\npage10=wave\npage11=ring\npage4=x\ntitle1= Giochi PSP \ntitle10=Città lontanissima è bella'.encode()
        lib.config_parse(C.byref(c), t, len(t)); n = lib.config_print(C.byref(c), out, 1024); v = out.value.decode()
        s.assertEqual(v, 'view=list1\nsize=2\nlabels=0\ntext=1\ncolor=0\nanim=1\nzoom=1\ndim=0\nscroll=0\nidle=0\ntilt=0\ndots=0\ncombo=0\npage3=ring\npage10=wave\ntitle1=Giochi PSP\ntitle10=Città lontanissima è b\n'); s.assertEqual(n, len(out.value))
        d = Config(); lib.config_defaults(C.byref(d)); lib.config_parse(C.byref(d), out, n); s.assertEqual(bytes(c), bytes(d))
        for i in range(10): c.title[i].value = b'x' * 24; c.page[i] = 16
        s.assertLess(lib.config_print(C.byref(c), out, 1024), 700)
    def test_presets(s):
        lib = library(); c = Config(); lib.config_defaults(C.byref(c)); seen = set()
        for p in range(1, 9): lib.config_preset(C.byref(c), p); s.assertEqual(lib.config_which_preset(C.byref(c)), p); seen.add(bytes(c)); s.assertEqual(c.combo, 1)
        s.assertEqual(len(seen), 8); c.size = 2; s.assertEqual(lib.config_which_preset(C.byref(c)), 0)
        for p in range(1, 9): h = Home(); h.lib.config_preset(C.byref(h.cfg), p); h.run(150); h.focus(0, 4).run(150); h.view('vita').run(200); s.assertTrue(h.grid(), p)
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
    def test_page_effects(s):
        for e in range(1, 7):
            h = Home(pages=(tuple(range(10)),) * 3, view='labels', scroll=e).run(); rest = h.at(h.b[0][3])
            h.lib.h_pos(h.plane, 0, 250); h.run(1); s.assertNotEqual((h.at(h.b[0][3]), h.light(h.b[0][3])), (rest, 1), e); s.assertGreater(h.light(h.b[1][3]), 0.01)
            h.lib.h_pos(h.plane, 0, 512); h.run(); s.assertTrue(h.grid(0)); s.assertTrue(all(h.light(w) == 1 for p in h.b for w in p.values())); s.assertEqual(h.at(h.b[1][3]), h.want(3))
    def test_animations(s):
        for a in range(4): h = Home(view='wave', anim=a).run(200); s.assertEqual(h.at(h.b[0][7]), h.want(7), a); h.view('vita').run(200); s.assertTrue(h.grid(), a)
    def test_floating_and_depth(s):
        h = Home(view='tidy', idle=2).run(); a = h.at(h.b[0][0]); h.run(20); s.assertNotEqual(a, h.at(h.b[0][0])); w = h.want(0); s.assertLess(abs(a[0] - w[0]) + abs(a[1] - w[1]), 15); s.assertEqual(len(h.labels()), 10); h.view('vita').run(); s.assertTrue(h.grid())
        h = Home(view='tidy', tilt=2); h.input.tilt_y = 0.2; h.run(); s.assertAlmostEqual(h.at(h.b[0][0])[0], h.want(0)[0] + 24, 1)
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
        h = Home(view='ring').run(); s.assertEqual(h.labels(), {}); h.focus(0, 8).run(); s.assertEqual(h.labels(), {'App 0-8': (0, 2, 1.2)}); h.focus(0, None).run(); s.assertEqual(h.labels(), {})
    def test_colour(s):
        h = Home(color=1).run(); t = h.lib.h_kid(h.layer(), 0); s.assertEqual([round(h.lib.h_get(t, k), 1) for k in (6, 7, 8)], [0, 1, 0.8])
    def test_page_dots(s):
        h = Home(dots=1); d = h.lib.h_new(h.root, 0x39BDA15F, -450, 0, 20); h.run(); s.assertEqual(h.lib.h_get(d, 3), 0); h.cfg.dots = 0; h.run(); s.assertEqual(h.lib.h_get(d, 3), 1); h.cfg.dots = 1; h.run(); h.run(1, 0, True); s.assertEqual(h.lib.h_get(d, 3), 1)
    def test_edit_mode_by_height(s):
        h = Home(view='tidy'); h.lib.h_size(h.box, 960, 512); h.run(); s.assertFalse(h.grid()); h.lib.h_size(h.box, 960, 544); h.run(10); s.assertTrue(h.grid())
        h = Home(view='tidy'); h.lib.h_size(h.box, 960, 544); h.run(); s.assertFalse(h.grid())  # that tall from the start: not a sign
    def test_settings_page(s):
        import xml.dom.minidom as X; lib = library(); out = C.create_string_buffer(1 << 17); n = lib.settings_rows(out, 1 << 17); s.assertGreater(n, 5000); s.assertEqual(lib.settings_rows(out, 4000), 0); lib.settings_rows(out, 1 << 17)
        d = X.parseString(out.value); ids = [e.getAttribute('id') for e in d.getElementsByTagName('*')]; s.assertEqual(len(ids), len(set(ids)))
        for lang in (0, 1):
            C.c_int.in_dll(lib, 'text_language').value = lang
            for e in d.getElementsByTagName('*'):
                for a in ('title', 'hint'):
                    if e.getAttribute(a): t = lib.text_for(e.getAttribute(a).encode()); s.assertTrue(t, e.getAttribute(a)); s.assertLess(len(t.decode()), 319)
        c = Config(); most = C.c_int(); lib.config_defaults(C.byref(c)); s.assertIsNone(lib.text_for(b'msg_theme')); s.assertIsNone(lib.text_for(b'rla_i_viewx16')); s.assertIsNone(lib.text_for(b'rla_t_nothing'))
        for e in d.getElementsByTagName('list') + d.getElementsByTagName('toggle_switch'):
            k = e.getAttribute('key').split('/')[-1]
            if k in ('preset', 'enabled'): continue
            s.assertTrue(lib.config_field(C.byref(c), k.encode(), C.byref(most)), k); s.assertEqual(most.value + 1, len(e.getElementsByTagName('list_item')) or 2, k)
    def test_place_in_theme_and_background(s):
        lib = library(); page = '<?xml version="1.0"?>\n<system_settings version="1.0" plugin="theme_settings_plugin"><!-- x --><setting_list id="theme_settings" title="msg_theme_background"><setting_list id="a" title="m"><user_custom id="u"/></setting_list><setting_list id="b"/></setting_list><setting_list id="setting_list_custom_theme_detail" title=""></setting_list></system_settings>'
        def put(x): b = C.create_string_buffer(x.encode()); r = lib.settings_place(C.addressof(b), len(x)); return r and r - C.addressof(b)
        at = put(page); s.assertTrue(page[at:].startswith('</setting_list><setting_list id="setting_list_custom'), page[at:at + 60]); s.assertIsNone(put(page.replace('theme_settings_plugin', 'sound')))
        s.assertIsNone(put(page.replace('id="u"', 'id="rtlivearea_settings"'))); s.assertIsNone(put('')); s.assertIsNone(put(page[:200]))
if __name__ == '__main__': unittest.main()
