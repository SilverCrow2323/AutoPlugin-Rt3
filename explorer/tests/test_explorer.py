"""Explorer's rules and copies, on a PC: python3 test_explorer.py"""
import ctypes as C, os, re, shutil, subprocess, tempfile, unittest, xml.etree.ElementTree as X
H = os.path.dirname(os.path.abspath(__file__)); S = '/tmp/rtexplorer.so'
COPY, MOVE, DELETE, COUNT = range(4)
STOPPED, INSIDE, ROOM, LONG, SYSTEM, VITAL, NAME, TAKEN = range(-1, -9, -1)
class When(C.Structure): _fields_ = [(k, C.c_uint16) for k in ('year', 'month', 'day', 'hour', 'minute', 'second')]
class Entry(C.Structure): _fields_ = [('name', C.c_char_p), ('size', C.c_uint64), ('when', When), ('kind', C.c_uint8), ('marked', C.c_uint8), ('dir', C.c_uint8)]
class Job(C.Structure): _fields_ = [('what', C.c_int), ('count', C.c_int), ('paths', C.c_char_p), ('to', C.c_char_p), ('stop', C.c_bool), ('done', C.c_uint64), ('total', C.c_uint64), ('files', C.c_int), ('all', C.c_int), ('now', C.c_char * 256), ('last', C.c_char * 256)]
class Explorer(unittest.TestCase):
    @classmethod
    def setUpClass(k):
        subprocess.run(['cc', '-std=gnu17', '-D_GNU_SOURCE', '-Wall', '-Wextra', '-Werror', '-Wno-format-truncation', '-fPIC', '-shared', '-g', '-o', S] + [H + '/' + f for f in ('host.c', '../src/core.c', '../src/page.c', '../src/words.c')], check=True)
        k.l = l = C.CDLL(S); l.entry.restype = C.POINTER(Entry); l.the_job.restype = C.POINTER(Job); l.page_text.restype = C.c_char_p; l.page_place.restype = C.c_void_p; l.word.restype = C.c_char_p; l.entry_name.restype = C.c_char_p
        for f in ('path_join', 'path_up', 'path_inside', 'name_good', 'is_delicate', 'text_is', 'folder_add'): getattr(l, f).restype = C.c_bool
        l.path_name.restype = C.c_char_p; l.size_text.argtypes = [C.c_char_p, C.c_int, C.c_uint64, C.c_char]
    def setUp(s):
        s.t = tempfile.mkdtemp(); (C.c_char * 256).in_dll(s.l, 'root').value = s.t.encode()
        for d in ('ux0/data/a/deep/er', 'ux0/app/PCSA00001', 'ur0/tai', 'uma0/x', 'vs0/app'): os.makedirs(s.p(d))
        s.w('ux0/data/a/one.txt', b'1' * 5000); s.w('ux0/data/a/deep/two.bin', b'2' * 2500); s.w('ux0/data/a/deep/er/three', b''); s.w('ur0/tai/config.txt', b'*KERNEL\n'); s.w('vs0/app/sony', b'sony')
        s.set('fail_at', -1); s.set('stop_at', -1); s.set('calls', 0); C.c_uint64.in_dll(s.l, 'room').value = 1 << 40
    def tearDown(s): s.assertEqual(s.l.open_folders(), 0); shutil.rmtree(s.t)
    def p(s, x): return os.path.join(s.t, x)
    def w(s, x, b): open(s.p(x), 'wb').write(b)
    def set(s, k, v): C.c_int.in_dll(s.l, k).value = v
    def tree(s, d=''): return {os.path.relpath(os.path.join(a, x), s.p(d)): (open(os.path.join(a, x), 'rb').read() if x in f else None) for a, b, f in os.walk(s.p(d)) for x in b + f}
    def job(s, what, paths, to=''): return s.l.do_job(what, C.create_string_buffer(b''.join(x.encode() + b'\0' for x in paths)), len(paths), to.encode())
    def names(s, p, sort=0): s.assertEqual(s.l.read_folder(p.encode(), sort), 0); return [s.l.entry(i).contents.name.decode() for i in range(s.l.entries())]

    def test_copy(s):
        was = s.tree('ux0/data/a'); s.assertEqual(s.job(COPY, ['ux0:data/a'], 'uma0:x'), 0); s.assertEqual(s.tree('uma0/x/a'), was); s.assertEqual(s.tree('ux0/data/a'), was)
        j = s.l.the_job().contents; s.assertEqual((j.done, j.total, j.files, j.all), (7500, 7500, 6, 6)) if j.all == 6 else s.assertEqual((j.done, j.total, j.files), (7500, 7500, j.all))
        s.assertEqual(s.job(COPY, ['ux0:data/a', 'ux0:data/a/one.txt'], 'uma0:x'), 0); s.assertEqual(sorted(os.listdir(s.p('uma0/x'))), ['a', 'a (2)', 'one.txt']) # nothing is written over
        s.assertEqual(s.job(COPY, ['ux0:data/a/one.txt'], 'ux0:data/a'), 0); s.assertEqual(s.l.the_job().contents.last, b'one (2).txt'); s.assertEqual(s.tree('ux0/data/a')['one (2).txt'], b'1' * 5000)
        s.w('ux0/data/.hidden', b'h'); s.job(COPY, ['ux0:data/.hidden'], 'ux0:data'); s.assertIn('.hidden (2)', os.listdir(s.p('ux0/data')))
    def test_move(s):
        was = s.tree('ux0/data/a'); s.assertEqual(s.job(MOVE, ['ux0:data/a'], 'uma0:x'), 0); s.assertEqual(s.tree('uma0/x/a'), was); s.assertFalse(os.path.exists(s.p('ux0/data/a')))
        s.assertEqual(s.job(MOVE, ['uma0:x/a/deep'], 'uma0:x'), 0); s.assertTrue(os.path.exists(s.p('uma0/x/deep/er/three'))); s.assertFalse(os.path.exists(s.p('uma0/x/a/deep')))
        t = s.tree(); s.assertEqual(s.job(MOVE, ['uma0:x/deep'], 'uma0:x'), 0); s.assertEqual(s.tree(), t) # where it already is
    def test_a_move_that_fails_loses_nothing(s):
        was = s.tree('ux0/data/a'); n = 1
        while True:
            shutil.rmtree(s.p('uma0/x')); os.makedirs(s.p('uma0/x')); s.set('calls', 0); s.set('fail_at', n); s.set('fail_with', -2147418107); r = s.job(MOVE, ['ux0:data/a'], 'uma0:x')
            now, there = s.tree('ux0/data/a') if os.path.exists(s.p('ux0/data/a')) else {}, s.tree('uma0/x')
            for k, v in was.items(): # each file is whole on one side at least
                if v is not None: s.assertTrue(now.get(k) == v or there.get('a/' + k) == v, (n, k))
            s.assertFalse([k for k, v in there.items() if v is not None and k.endswith('.rxpart') and now.get(k[2:-7]) is None], n)
            shutil.rmtree(s.p('ux0/data')); [os.makedirs(os.path.dirname(s.p('ux0/data/a/' + k)), exist_ok=True) or (os.makedirs(s.p('ux0/data/a/' + k), exist_ok=True) if v is None else s.w('ux0/data/a/' + k, v)) for k, v in sorted(was.items())]
            if C.c_int.in_dll(s.l, 'calls').value < n: s.assertEqual(r, 0); break
            n += 1
        s.assertGreater(n, 40)
    def test_stop(s):
        for n in range(1, 60):
            s.set('calls', 0); s.set('stop_at', n); r = s.job(COPY, ['ux0:data/a'], 'uma0:x'); s.assertIn(r, (0, STOPPED)); s.assertFalse([k for k in s.tree('uma0') if k.endswith('.rxpart')], n)
            for k, v in s.tree('uma0/x').items():
                if v is not None: s.assertEqual(v, s.tree('ux0/data')[re.sub(r'^a( \(\d+\))?', 'a', k)])
    def test_delete(s):
        s.assertEqual(s.job(DELETE, ['ux0:data/a']), 0); s.assertEqual(s.tree('ux0/data'), {})
        for i in range(300): s.w('uma0/x/f%d' % i, b'x')
        s.assertEqual(s.job(DELETE, ['uma0:x']), 0); s.assertFalse(os.path.exists(s.p('uma0/x')))
    def test_what_cannot_be_done(s):
        t = s.tree()
        for what, a, to, r in ((COPY, 'ux0:data/a', 'ux0:data/a/deep', INSIDE), (MOVE, 'ux0:data/a', 'ux0:data/a', INSIDE), (COPY, 'ux0:data/a', 'vs0:app', SYSTEM), (DELETE, 'vs0:app/sony', '', SYSTEM), (MOVE, 'vs0:app/sony', 'ux0:data', SYSTEM),
                (DELETE, 'ux0:app', '', VITAL), (DELETE, 'ux0:/app/', '', VITAL), (DELETE, 'UX0:App', '', VITAL), (DELETE, 'ux0:', '', VITAL), (MOVE, 'ur0:tai', 'ux0:', VITAL), (DELETE, 'ur0:tai/config.txt', '', VITAL), (DELETE, 'ur0:tai/boot_config.txt', '', VITAL), (DELETE, 'ur0:shell/db/app.db', '', VITAL)):
            s.assertEqual(s.job(what, ['uma0:x', a] if what == DELETE else [a], to), r, (what, a, to)); s.assertEqual(s.tree(), t, 'something changed before the answer')
        C.c_uint64.in_dll(s.l, 'room').value = 1 << 20; s.assertEqual(s.job(COPY, ['ux0:data/a'], 'uma0:x'), ROOM); s.assertEqual(s.tree(), t); s.assertEqual(s.job(MOVE, ['ux0:data/a/deep'], 'ux0:data'), 0) # the same memory needs no room
        s.assertEqual(s.job(COPY, ['vs0:app/sony'], 'ux0:data'), ROOM); C.c_uint64.in_dll(s.l, 'room').value = 1 << 40; s.assertEqual(s.job(COPY, ['vs0:app/sony'], 'ux0:data'), 0)
        for p in ('ux0:app/PCSA00001', 'ur0:tai/old.suprx', 'uma0:data', 'ux0:games'): s.assertEqual(s.l.may_take(p.encode()), 0, p)
        for p, d in (('ur0:tai/old.suprx', 1), ('ux0:app/PCSA00001', 1), ('ux0:data/a', 0), ('uma0:x', 0)): s.assertEqual(s.l.is_delicate(p.encode()), bool(d), p)
    def test_names(s):
        for n, r in (('new', 0), ('new', TAKEN), ('a', TAKEN), ('', NAME), ('a/b', NAME), ('a:b', NAME), ('end.', NAME), (' x', NAME), ('città', 0)): s.assertEqual(s.l.make_folder(b'ux0:data', n.encode()), r, n)
        s.assertEqual(s.l.make_folder(b'vs0:', b'x'), SYSTEM); s.assertEqual(s.l.give_name(b'ux0:data/new', b'New'), 0); s.assertEqual(s.l.give_name(b'ux0:data/New', b'a'), TAKEN); s.assertEqual(s.l.give_name(b'ux0:app', b'b'), VITAL); s.assertEqual(s.l.give_name(b'ux0:data/New', b'../x'), NAME)
        s.assertEqual(s.l.make_folder(b'ux0:' + b'd' * 505, b'long'), LONG)
    def test_order(s):
        os.makedirs(s.p('uma0/o/Zeta')); os.makedirs(s.p('uma0/o/alfa'))
        for i, n in enumerate(('file 10.txt', 'file 2.txt', 'File 1.txt', 'b.png', 'a.zip')): s.w('uma0/o/' + n, b'x' * (10 - i)); os.utime(s.p('uma0/o/' + n), (10 ** 9 + i * 100,) * 2)
        s.assertEqual(s.names('uma0:o'), ['alfa', 'Zeta', 'a.zip', 'b.png', 'File 1.txt', 'file 2.txt', 'file 10.txt']); s.assertEqual(s.names('uma0:o', 1)[2:4], ['a.zip', 'b.png']); s.assertEqual(s.names('uma0:o', 2)[2], 'file 10.txt'); s.assertEqual(s.names('uma0:o', 3)[-1], 'a.zip')
        s.assertLess(s.l.read_folder(b'uma0:none', 0), 0)
    def test_too_many(s):
        os.makedirs(s.p('uma0/m')); [s.w('uma0/m/%05d' % i, b'') for i in range(4100)]; s.assertEqual(len(s.names('uma0:m')), 4000)
    def test_places(s):
        s.assertEqual(s.names('', 0), ['ux0:', 'ur0:', 'uma0:', 'ux0:data', 'ur0:tai']); s.assertEqual(s.names('', 1)[-1], 'vs0:'); s.assertEqual(s.l.entry(0).contents.when.year, 501)
    def test_paths(s):
        b = C.create_string_buffer(512); s.l.path_join(b, 512, b'ux0:', b'data'); s.assertEqual(b.value, b'ux0:data'); s.l.path_join(b, 512, b, b'x'); s.assertEqual(b.value, b'ux0:data/x')
        s.assertTrue(s.l.path_up(b)); s.assertEqual(b.value, b'ux0:data'); s.assertTrue(s.l.path_up(b)); s.assertEqual(b.value, b'ux0:'); s.assertFalse(s.l.path_up(b))
        for p, f, r in (('ux0:data/x', 'ux0:data', 1), ('ux0:/data', 'ux0:data', 1), ('ux0:database', 'ux0:data', 0), ('ur0:data', 'ux0:data', 0), ('ux0:data', 'ux0:', 1), ('ux0:', 'ux0:data', 0)): s.assertEqual(s.l.path_inside(p.encode(), f.encode()), bool(r), (p, f))
        for v, t in ((0, '0 B'), (1023, '1023 B'), (1024, '1 KB'), (1536, '1,5 KB'), (1 << 20, '1 MB'), (512 << 20, '512 MB'), (64 * 10 ** 9, '59,6 GB')): s.l.size_text(b, 40, v, b','); s.assertEqual(b.value.decode(), t)
    def test_text(s):
        a = (C.c_int * 100)(); f = lambda t, w=10: [t[a[i]:(a[i + 1] if i + 1 < n else len(t))].decode() for n in [s.l.text_lines(t, len(t), w, a, 100)] for i in range(n)]
        s.assertEqual(f(b'one\r\n\ntwo'), ['one\r\n', '\n', 'two']); s.assertEqual(f(b'aaaa bbbb cccc'), ['aaaa bbbb ', 'cccc']); s.assertEqual(f('àèìòùàèìòùx'.encode()), ['àèìòùàèìòù', 'x']); s.assertEqual(f(b''), []); s.assertEqual(f(b'\xef\xbb\xbfhi'), ['hi'])
        s.assertTrue(s.l.text_is(b'hello\n', 6)); s.assertFalse(s.l.text_is(b'SCE\0', 4))
    def test_words(s):
        names = re.findall(r'X\((\w+)\)', open(H + '/../src/words.h').read()); names.remove('w') if 'w' in names else None
        for i in range(len(names)):
            w = [s.l.word(i, k).decode() for k in range(6)]; s.assertTrue(all(w), names[i]); s.assertEqual(len({(x.count('%d'), x.count('%s')) for x in w}), 1, names[i]); s.assertTrue(all(len(x.encode()) < 600 for x in w))
        s.assertEqual(s.l.entry_name(5).decode(), 'Esplora Risorse'); s.assertTrue(all(s.l.entry_name(i) for i in range(20))); s.assertEqual(s.l.entry_name(99), b'File Explorer')
    def test_entry(s):
        b = C.create_string_buffer(8192); n = s.l.page_rows(b, 8192); r = X.fromstring(b.value); ids = [e.get('id') for e in r.iter()]; s.assertEqual(len(ids), len(set(ids)), 'two alike crash Settings'); s.assertEqual(s.l.page_rows(b, 100), 0)
        for l in range(20):
            C.c_int.in_dll(s.l, 'page_console').value = l
            for e in r.iter():
                for a in ('title', 'hint', 'error_dialog_message'):
                    if e.get(a): s.assertTrue(s.l.page_text(e.get(a).encode()), e.get(a))
        C.c_int.in_dll(s.l, 'page_console').value = 5; s.assertEqual(s.l.page_text(b'rtxp_t_name').decode(), 'Esplora Risorse'); s.assertIn('Risorse 1.0,', s.l.page_text(b'rtxp_t_about').decode()); C.c_uint.in_dll(s.l, 'page_code').value = 0x80010002; s.assertTrue(s.l.page_text(b'rtxp_error').decode().endswith('(80010002)'))
        for i in ('msg_x', 'rtxp_', 'rtxp_t_zzz', 'sdpl_t_001', ''): s.assertIsNone(s.l.page_text(i.encode()))
        x = b'<system_settings plugin="system_settings_plugin"><setting_list id="s"><setting_list id="t"><button id="b"/></setting_list><link id="a"/></setting_list></system_settings>'; q = C.create_string_buffer(x); s.l.page_rows(b, 8192); at = s.l.page_place(q, len(x)) - C.addressof(q); y = x[:at] + b.value + x[at:]; s.assertEqual(X.fromstring(y)[0][-1].get('id'), 'rtxp_list')
        for z in (y, x.replace(b'system_settings_plugin', b'theme_settings_plugin'), b''): s.assertIsNone(s.l.page_place(C.create_string_buffer(z), len(z)))
if __name__ == '__main__': unittest.main()
