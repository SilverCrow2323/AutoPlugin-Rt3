"""The plugins that add a page to the Vita's Settings, all together and in any order. gcc on a PC."""
import ctypes as C, itertools, os, subprocess, tempfile, unittest, xml.etree.ElementTree as X
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
XML = b'<?xml version="1.0"?>\n<system_settings version="1.0" plugin="system_settings_plugin">\n<setting_list id="system_settings" title="m">%s<setting_list id="network" title="n"><label id="q"/></setting_list></setting_list>\n</system_settings>'
MAKES = {'settingsdeploy': ('page.c',), 'explorer': ('page.c',), 'rtlivearea': ('page.c',)}
class Together(unittest.TestCase):
    @classmethod
    def setUpClass(k):
        d = tempfile.mkdtemp(); k.libs = {}
        for n, f in MAKES.items():
            so = f'{d}/{n}.so'; subprocess.run(['cc', '-std=gnu17', '-w', '-shared', '-fPIC', '-o', so, *(f'{ROOT}/{n}/src/{x}' for x in f)], check=True); L = k.libs[n] = C.CDLL(so); L.page_place.restype = C.c_void_p
            if n == 'settingsdeploy': L.page_power_place.restype = C.c_void_p
        t = '\n'.join('NPXS1%04d App %d' % (n, n) for n in range(40)).encode() + b'\n'; k.libs['rtlivearea'].page_apps(t, len(t))
    def test_every_order(s):
        for start in (XML % b'', XML % b'<link id="henkaku_settings" title="h"/>'):
            for order in itertools.permutations(MAKES):
                x = start
                for n in order:
                    L = s.libs[n]; p = C.create_string_buffer(x); at = L.page_place(p, len(x)); s.assertTrue(at, (order, n)); at -= C.addressof(p)
                    room = {'settingsdeploy': 10240, 'explorer': 4096, 'rtlivearea': 4096 + 40 * 512}[n]; b = C.create_string_buffer(room); got = L.page_rows(b, room); s.assertGreater(got, 0, n); x = x[:at] + b.raw[:got] + x[at:]
                    if n == 'settingsdeploy':
                        p = C.create_string_buffer(x); at = L.page_power_place(p, len(x)) - C.addressof(p); b = C.create_string_buffer(3072); more = L.page_power(b, 3072); s.assertGreater(more, 0); s.assertLess(got + more, 10240); x = x[:at] + b.raw[:more] + x[at:]
                    s.assertFalse(L.page_place(C.create_string_buffer(x), len(x)), 'only once')
                r = X.fromstring(x)[0]; s.assertEqual([e.get('id') for e in r][-1], 'sdpl_l_power', order); ids = [e.get('id') for e in r.iter() if e.get('id')]; s.assertEqual(len(ids), len(set(ids))); s.assertEqual([e.get('id') for e in r if e.get('id') and 'l_main' in e.get('id')].__len__() >= 2, True, order)
                top = [e.get('id') for e in r]
                if b'henkaku' in start: s.assertEqual(top[top.index('henkaku_settings'):][:3], ['henkaku_settings', 'sdpl_l_main', 'rtla_l_main'], order)
                s.assertEqual(top.index('rtla_l_main'), top.index('sdpl_l_main') + 1, order)
    def test_the_room_is_what_the_sources_take(s):
        for n, f, what in (('settingsdeploy', 'main.c', 'room = 10 * 1024'), ('explorer', 'entry.c', 'room = 4 * 1024'), ('rtlivearea', 'main.c', 'room = 4 * 1024 + app_count * 512')): s.assertIn(what, open(f'{ROOT}/{n}/src/{f}').read())
if __name__ == '__main__': unittest.main()
