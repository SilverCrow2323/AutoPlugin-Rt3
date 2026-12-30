#!/usr/bin/env python3
"""The order of the icons, on databases made like the Vita's, with the triggers that number its pages. gcc and sqlite3 on a PC."""
import ctypes as C, os, random, re, sqlite3, subprocess, tempfile, unittest
HERE = os.path.dirname(os.path.abspath(__file__)); TMP = tempfile.mkdtemp()
open(TMP + '/host.c', 'w').write('''#include "rla.h"
#include "sql.h"
#include <stdio.h>
static uint8_t memory[ORDER_MEMORY] __attribute__((aligned(16)));
int t_apply(const char *path, const char *config, int size, const Places *was, Places *now, Report *r) { Config c; config_parse(&c, config, size); sqlite3 *db; if (sqlite3_open(path, &db)) return -1; int ok = order_apply(db, &c, was, now, r, memory); return sqlite3_close(db) ? -2 : ok; }
static int at(void *f, uint32_t o, void *out, int n) { fseek(f, o, 0); return (int)fread(out, 1, n, f); }
int t_apps(const char *path, char *out, int size) { FILE *f = fopen(path, "rb"); int n = apps_list(at, f, out, size); fclose(f); return n; }
''')
subprocess.run(['gcc', '-std=gnu17', '-Wall', '-Wextra', '-Werror', '-fsanitize=undefined', '-fno-sanitize-recover', '-shared', '-fPIC', '-I' + HERE + '/../src', TMP + '/host.c', *(HERE + f'/../src/{f}.c' for f in ('order', 'apps', 'page')), '-lsqlite3', '-o', TMP + '/h.so'], check=True)
L = C.CDLL(TMP + '/h.so'); L.page_text.restype = L.page_place.restype = C.c_char_p
class Place(C.Structure): _fields_ = [('key', C.c_uint32), *((n, C.c_int32) for n in ('page', 'pos', 'to_page', 'to_pos'))]
class Places(C.Structure): _fields_ = [('magic', C.c_uint32), ('count', C.c_uint32), ('list', Place * 1200)]
class Report(C.Structure): _fields_ = [*((n, C.c_int) for n in ('hidden', 'back', 'moved', 'left', 'changed')), ('why', C.c_char_p)]
S = 'NPXS1%04d'
MORE = 'themeFile TEXT, bgColor INT, texWidth INT, texHeight INT, imageWidth INT, imageHeight INT, reserved01, reserved02, reserved03, reserved04, reserved05'
def database(homes, folders={}, zero='row', unique=True):
    """homes: a list of pages, each {slot: titleId or 'F-1000001'}; folders: {-1000001: [titleId]}"""
    p = tempfile.mktemp(dir=TMP); d = sqlite3.connect(p); d.execute('PRAGMA page_size=4096')
    d.execute(f'CREATE TABLE tbl_appinfo_page(pageId INTEGER PRIMARY KEY, pageNo INT, {MORE})')
    d.execute('CREATE TABLE tbl_appinfo_icon(pageId INT, pos INT, iconPath TEXT, title TEXT COLLATE NOCASE, type TEXT, command TEXT, titleId TEXT, icon0Type TEXT, parentalLockLv INT, status INT, reserved01 INT, reserved02, reserved03, reserved04, reserved05 BLOB' + (', PRIMARY KEY(pageId, pos)' if unique else '') + ')')
    d.execute('CREATE TRIGGER t1 AFTER INSERT ON tbl_appinfo_page WHEN new.pageNo>=0 BEGIN UPDATE tbl_appinfo_page SET pageNo=pageNo+1 WHERE pageNo>=new.pageNo AND pageId<>new.pageId; END')
    if zero == 'row': d.execute('INSERT INTO tbl_appinfo_page(pageId,pageNo) VALUES(0,-100000000)')
    if zero == 'other': d.execute('INSERT INTO tbl_appinfo_page(pageId,pageNo) VALUES(77,-100000000)')
    def icon(page, pos, t):
        if t[0] == 'F': d.execute("INSERT INTO tbl_appinfo_icon(pageId,pos,title,type,reserved01,reserved05) VALUES(?,?,?,'5',?,?)", (page, pos, 'Cartella', int(t[1:]), b'D' * 16600))
        else: d.execute("INSERT INTO tbl_appinfo_icon(pageId,pos,iconPath,title,type,titleId) VALUES(?,?,?,?,'0',?)", (page, pos, 'vs0:app/%s/sce_sys/icon0.png' % t, 'Nome ' + t, t))
    if zero != 'none': icon(0 if zero == 'row' else 77, 0, S % 77)
    for no, inside in folders.items():
        k = d.execute('INSERT INTO tbl_appinfo_page(pageNo) VALUES(?)', (no,)).lastrowid
        for i, t in enumerate(inside): icon(k, i, t)
    for no, page in enumerate(homes):
        k = d.execute('INSERT INTO tbl_appinfo_page(pageNo,bgColor) VALUES(?,?)', (no, no)).lastrowid
        for pos, t in page.items(): icon(k, pos, t)
    d.commit(); d.close(); return p
def look(p):
    d = sqlite3.connect(p); homes, folders, parked = [], {}, []
    for k, no in d.execute('SELECT pageId, pageNo FROM tbl_appinfo_page ORDER BY pageNo').fetchall():
        c = {pos: t or 'F%d' % r for pos, t, r in d.execute('SELECT pos, titleId, reserved01 FROM tbl_appinfo_icon WHERE pageId=? ORDER BY pos', (k,))}
        if no >= 0: homes.append(c)
        elif no != -100000000: folders[no] = list(c.values())
    parked = [t or 'F%d' % r for t, r in d.execute('SELECT titleId, reserved01 FROM tbl_appinfo_icon WHERE pos>=1000 ORDER BY pos')]
    d.close(); return homes, folders, parked
def apply(p, was=None, hide=(), mode=0, on=1):
    now, r = Places(), Report(); c = f'on={on}\nmode={mode}\n'.encode() + b''.join(b'hide=%s\n' % h.encode() for h in hide)
    ok = L.t_apply(p.encode(), c, len(c), C.byref(was) if was else None, C.byref(now), C.byref(r)); return ok, now, r
A, B, D, E, SET = S % 0, S % 1, S % 2, S % 3, S % 15
G = lambda n: 'PCSE%05d' % n
class Order(unittest.TestCase):
    def one(s, p, was=None, **k):
        ok, now, r = apply(p, was, **k); s.assertEqual((ok, r.why), (1, None)); return now, r
    def test_group_leaves_no_gap(s):
        for zero in ('row', 'other', 'none'):
            p = database([{0: A, 1: B, 2: SET, 3: D, 4: G(1), 5: G(2)}, {0: G(3), 4: G(4)}], zero=zero); first = look(p)
            now, r = s.one(p, hide=[A, D]); s.assertEqual(look(p), ([{0: B, 1: SET, 2: G(1), 3: G(2)}, {0: G(3), 4: G(4)}], {}, [A, D])); s.assertEqual((r.hidden, r.left), (2, 0))
            again, r = s.one(p, now, hide=[A, D]); s.assertEqual(r.changed, 0); s.assertEqual(again.count, now.count)
            now, r = s.one(p, again, hide=[D]); s.assertEqual(look(p)[0][0], {0: A, 1: B, 2: SET, 3: G(1), 4: G(2)}); s.assertEqual(r.back, 1)
            now, r = s.one(p, now, on=0, hide=[D]); s.assertEqual(look(p), first); s.assertEqual(now.count, 0)
    def test_in_place(s):
        p = database([{0: A, 1: B, 2: SET, 3: D}]); first = look(p); now, r = s.one(p, hide=[A, B], mode=1); s.assertEqual(look(p), ([{2: SET, 3: D}], {}, [A, B]))
        now, r = s.one(p, now, hide=[A, B], mode=0); s.assertEqual(look(p)[0], [{0: SET, 1: D}]); now, r = s.one(p, now, hide=[A, B], mode=1); s.assertEqual(look(p)[0], [{2: SET, 3: D}]); s.one(p, now); s.assertEqual(look(p), first)
    def test_a_page_left_empty_goes_last(s):
        p = database([{0: G(9), 1: SET}, {k: S % (20 + k) for k in range(10)}, {0: G(1), 5: G(2)}, {3: G(3)}]); first = look(p)
        now, r = s.one(p, hide=[S % (20 + k) for k in range(10)]); s.assertEqual(look(p)[0], [{0: G(9), 1: SET}, {0: G(1), 5: G(2)}, {3: G(3)}, {}]); s.one(p, now); s.assertEqual(look(p), first)
    def test_folders(s):
        p = database([{0: SET, 1: 'F-1000001', 2: 'F-1000002', 3: G(1)}], {-1000001: [A, B], -1000002: [D, G(5), E]}); first = look(p)
        now, r = s.one(p, hide=[A, B, D]); h, f, k = look(p); s.assertEqual(h, [{0: SET, 1: 'F-1000002', 2: G(1)}]); s.assertEqual(f, {-1000001: [], -1000002: [G(5), E]}); s.assertEqual(sorted(k), sorted([A, B, D, 'F-1000001']))
        s.one(p, now); s.assertEqual(look(p), first)
    def test_moved_by_hand_and_new_ones_meanwhile(s):
        p = database([{0: A, 1: SET, 2: G(1)}, {k: G(10 + k) for k in range(10)}]); now, r = s.one(p, hide=[A])
        d = sqlite3.connect(p); d.execute("UPDATE tbl_appinfo_icon SET pos=9 WHERE titleId=?", (G(1),)); d.execute("INSERT INTO tbl_appinfo_icon(pageId,pos,title,type,titleId) SELECT pageId,2,'x','0','PCSE99999' FROM tbl_appinfo_page WHERE pageNo=0"); d.commit(); d.close()
        now, r = s.one(p, now); s.assertEqual(look(p)[0][0], {0: A, 1: SET, 2: 'PCSE99999', 9: G(1)})
    def test_no_room(s):
        p = database([{0: A, **{k: G(k) for k in range(1, 10)}}, {0: SET}]); now, r = s.one(p, hide=[A], mode=1)
        d = sqlite3.connect(p); d.execute("INSERT INTO tbl_appinfo_icon(pageId,pos,title,type,titleId) SELECT pageId,0,'x','0','PCSE99999' FROM tbl_appinfo_page WHERE pageNo=0"); d.commit(); d.close()
        now, r = s.one(p, now); s.assertEqual(look(p)[0][1], {0: SET, 1: A})
        full = [{k: G(100 * n + k) for k in range(10)} for n in range(10)]; full[0][0] = SET; full[9][9] = A; p = database(full); now, r = s.one(p, hide=[A])
        d = sqlite3.connect(p); d.execute("INSERT INTO tbl_appinfo_icon(pageId,pos,title,type,titleId) SELECT pageId,9,'x','0','PCSE99999' FROM tbl_appinfo_page WHERE pageNo=9"); d.commit(); d.close()
        now, r = s.one(p, now); s.assertEqual((r.left, look(p)[2]), (1, [A])); p2 = p
        d = sqlite3.connect(p); d.execute("DELETE FROM tbl_appinfo_icon WHERE titleId='PCSE99999'"); d.commit(); d.close(); now, r = s.one(p2, now); s.assertEqual((r.left, look(p2)[0][9][9]), (0, A))
    def test_a_new_page_when_all_are_full(s):
        full = [{k: G(100 * n + k) for k in range(10)} for n in range(3)]; full[0][0] = SET; full[2][9] = A; p = database(full); now, r = s.one(p, hide=[A])
        d = sqlite3.connect(p); d.execute("INSERT INTO tbl_appinfo_icon(pageId,pos,title,type,titleId) SELECT pageId,9,'x','0','PCSE99999' FROM tbl_appinfo_page WHERE pageNo=2"); d.commit(); d.close()
        s.one(p, now); h = look(p)[0]; s.assertEqual((len(h), h[3]), (4, {0: A}))
    def test_places_lost(s): # places.dat is gone, or the database was rebuilt
        p = database([{0: A, 1: SET, 2: G(1)}]); s.one(p, hide=[A]); s.one(p); s.assertEqual(look(p)[0], [{0: SET, 1: G(1), 2: A}]); s.assertEqual(look(p)[2], [])
        p = database([{0: A, 1: SET, 2: G(1)}]); now, r = s.one(p, hide=[A]); q = database([{0: G(1), 1: A, 2: SET}]); s.one(q, now); s.assertEqual(sorted(look(q)[0][0].values()), sorted([A, SET, G(1)]))
    def test_never(s): # Settings, games and what Sony shows nowhere stay
        p = database([{0: A, 1: SET, 2: G(1)}]); first = look(p); now, r = s.one(p, hide=[SET, G(1), S % 77]); s.assertEqual((look(p), r.changed), (first, 0))
        d = sqlite3.connect(p); s.assertEqual(d.execute('SELECT pageId, pos FROM tbl_appinfo_icon WHERE titleId=?', (S % 77,)).fetchall(), [(0, 0)]); d.close()
        d = sqlite3.connect(p); d.execute('DELETE FROM tbl_appinfo_icon WHERE titleId=?', (SET,)); d.commit(); d.close(); before = open(p, 'rb').read(); ok, now, r = apply(p, hide=[A]); s.assertEqual((ok, r.why), (0, b'Settings would be gone')); s.assertEqual(look(p)[0], [{0: A, 2: G(1)}])
    def test_not_a_database(s):
        p = TMP + '/bad'; open(p, 'wb').write(b'x' * 9000); s.assertEqual(apply(p, hide=[A])[0], 0); d = sqlite3.connect(TMP + '/none'); d.execute('CREATE TABLE a(b)'); d.commit(); d.close(); s.assertEqual(apply(TMP + '/none', hide=[A])[0], 0)
    def test_anything_goes_out_and_comes_back(s):
        for seed in range(400):
            R = random.Random(seed); sys_ = [S % n for n in R.sample(range(16, 99), R.randint(1, 26)) if n != 77] + [SET]; games = [G(n) for n in range(R.randint(0, 40))]; every = sys_ + games; R.shuffle(every); folders, homes = {}, []
            for f in range(R.randint(0, 4)): folders[-1000001 - f] = [every.pop() for _ in range(min(len(every) - 1, R.randint(1, 10))) if len(every) > 1]
            every += ['F%d' % f for f in folders]; R.shuffle(every)
            while every: n = min(len(every), R.randint(1, 10)); homes.append(dict(zip(sorted(R.sample(range(10), n)), [every.pop() for _ in range(n)])))
            if len(homes) > 10: continue
            p = database(homes, folders, R.choice(['row', 'other', 'none']), R.random() < .7); first = look(p); now = None
            for _ in range(R.randint(1, 5)):
                hide = R.sample(sys_, R.randint(0, len(sys_))); mode = R.randint(0, 1); now, r = s.one(p, now, hide=hide, mode=mode); h, f, k = look(p); shown = [x for c in h for x in c.values()] + [x for c in f.values() for x in c]
                s.assertEqual({x for x in k if x[0] != 'F'}, set(hide) - {SET}, seed); s.assertFalse(set(k) & set(shown))
                if mode == 0:
                    for c in h: s.assertTrue(c in homes or list(c) == list(range(len(c))) , (seed, c))
                    empty = [not c for c in h]; s.assertEqual(empty, sorted(empty), seed)
                else: s.assertTrue(all(x == homes[i][q] for i, c in enumerate(h) for q, x in c.items()), seed)
            s.one(p, now, on=R.randint(0, 1), hide=[]); s.assertEqual(look(p), first, seed)
class Page(unittest.TestCase):
    def test_list(s):
        p = database([{0: A, 1: SET, 2: G(1)}, {0: 'F-1000001', 1: B}], {-1000001: [D]}); b = C.create_string_buffer(4000)
        names = lambda: (lambda n: sorted(b.raw[:n].decode().splitlines()))(L.t_apps(p.encode(), b, 4000)); s.assertEqual(names(), ['%s Nome %s' % (x, x) for x in (A, B, D)]); apply(p, hide=[A, D]); s.assertEqual(names(), ['%s Nome %s' % (x, x) for x in (A, B, D)])
    def test_rows(s):
        import xml.etree.ElementTree as X
        t = '\n'.join('%s Nome & <%d>' % (S % n, n) for n in range(40) if n != 15).encode() + b'\n'; L.page_apps(t, len(t)); b = C.create_string_buffer(160000); n = L.page_rows(b, 60000); s.assertGreater(n, 0); x = X.fromstring(b.value); ids = [e.get('id') for e in x.iter()]
        s.assertEqual(len(ids), len(set(ids)))
        for lang in (1, 5):
            C.c_int.in_dll(L, 'page_language').value = lang
            for e in x.iter():
                for k in ('title', 'hint', 'error_dialog_message'):
                    if e.get(k): w = L.page_text(e.get(k).encode()); s.assertTrue(w, e.get(k)); s.assertLess(len(w.decode()), 66 if k != 'error_dialog_message' else 400, w)
        s.assertEqual(L.page_text(b'rtla_t_main').decode(), 'Applicazioni di Sistema'); s.assertEqual(L.page_text(b'rtla_a_NPXS10003').decode(), 'Nome & <3>'); s.assertIsNone(L.page_text(b'other')); s.assertEqual(L.page_rows(b, 5000), 0)
        kinds = [(e.tag, e.get('key')) for e in x.find(".//setting_list[@id='rtla_l_NPXS10003']")]; s.assertEqual(kinds, [('label', None), ('label', None), ('button', None), ('toggle_switch', '/CONFIG/RTLA/hideNPXS10003')])
    def test_choices(s):
        L.page_set(b'hideNPXS10003', 1); s.assertEqual(L.page_get(b'hideNPXS10003'), 1); L.page_set(b'hideNPXS10015', 1); s.assertEqual(L.page_get(b'hideNPXS10015'), 0); L.page_set(b'hideNPXS10003', 0); s.assertEqual(L.page_get(b'hideNPXS10003'), 0); s.assertFalse(L.page_set(b'mode', 7) & 1)
if __name__ == '__main__': unittest.main()
