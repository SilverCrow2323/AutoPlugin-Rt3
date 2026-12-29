"""The entry of Esplora Risorse, on a PC: python3 test_explorer.py"""
import ctypes as C, os, subprocess, unittest, xml.etree.ElementTree as X
H = os.path.dirname(os.path.abspath(__file__)); S = '/tmp/rtexplorer.so'
PAGE = b'<system_settings version="1.0" plugin="system_settings_plugin"><setting_list id="s" title="t"><setting_list id="q" title="t"></setting_list><link id="a"/></setting_list><setting_list id="z"/></system_settings>'
class Explorer(unittest.TestCase):
    @classmethod
    def setUpClass(k): subprocess.run(['cc', '-std=gnu17', '-Wall', '-Wextra', '-Werror', '-fPIC', '-shared', '-o', S, H + '/../src/page.c'], check=True); k.l = l = C.CDLL(S); l.page_text.restype = C.c_char_p; l.page_place.restype = C.c_void_p; l.page_place.argtypes = [C.c_char_p, C.c_int]
    def test_entry(s):
        b = C.create_string_buffer(9000); s.assertGreater(s.l.page_rows(b, 9000), 300); s.assertEqual(s.l.page_rows(b, 90), 0); r = X.fromstring(b.value); ids = [e.get('id') for e in r.iter()]; s.assertEqual(len(ids), len(set(ids)))
        for c in range(20):
            C.c_int.in_dll(s.l, 'page_console').value = c
            for e in r.iter():
                for a in ('title', 'hint', 'error_dialog_message'):
                    if e.get(a): t = s.l.page_text(e.get(a).encode()).decode(); s.assertTrue(0 < len(t) < 300)
        s.assertEqual([s.l.page_press(i) for i in (b'rtxp_b_files', b'rtxp_b_shell', b'x', None)], [0, 1, -1, -1]); s.assertIsNone(s.l.page_text(b'msg_x')); s.assertIsNone(s.l.page_text(None))
        buf = C.create_string_buffer(PAGE); at = s.l.page_place(buf, len(PAGE)) - C.addressof(buf); whole = PAGE[:at] + b.value + PAGE[at:]; s.assertEqual(X.fromstring(whole)[0][-1].get('id'), 'rtxp_list'); s.assertIsNone(s.l.page_place(whole, len(whole))); s.assertIsNone(s.l.page_place(b'', 0))
if __name__ == '__main__': unittest.main()
