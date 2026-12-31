"""Vita JP Overlay: the page for the phone (docs/jp) and the key that goes from it into config.ini."""
import json, os, re, subprocess, sys, unittest, zipfile
sys.path.insert(0, os.path.dirname(__file__))
from vita_ui import App
ROOT = os.path.join(os.path.dirname(__file__), '..'); INI = 'ux0:data/VitaJPOverlay/config.ini'
SAMPLE = '; Vita JP Overlay settings.\n\n; Dictionary used for word lookups: jpdb | jiten\ndictionary = jiten\n\njpdb_api_key =\n\njiten_api_key =\n\ntoggle_button = l+r\nsubtitle_button = select+r\nocr_mode = auto\nanki_tags = vita-jp-overlay\n'
AK, HEX = 'ak_Zx9-qW_7tY4uIoP2', '0123456789abcdef0123456789ABCDEF'
class Key(unittest.TestCase):
    def app(self, ini=SAMPLE, **k):
        v = App('*KERNEL\n*main\nur0:tai/henkaku.suprx\n', **k); self.addCleanup(v.close)
        if ini is not None: v.write(INI, ini)
        return v
    def scan(self, v, what): v.g.WHAT = what; v.lua.execute('cam={scanqr=function(t,c) SEEN=t return WHAT or c end}'); v.msgs.clear(); v.play('jp_menu()', ['', 'down', 'down', 'accept', '', 'cancel'])
    def test_one_line_changes(self):
        for ini in (SAMPLE, SAMPLE.replace('\n', '\r\n')):
            v = self.app(ini); self.assertTrue(v.g.jp_take(' ' + AK + '\n')); self.assertEqual(open(v.path(INI), newline='').read(), ini.replace('jiten_api_key =', 'jiten_api_key = ' + AK))
            self.assertTrue(v.g.jp_take(HEX)); self.assertEqual((v.g.jp_get('jpdb_api_key'), v.g.jp_get('dictionary'), v.g.jp_get('jiten_api_key')), (HEX, 'jpdb', AK)); self.assertIn('; Dictionary used for word lookups', v.read(INI))
        v = self.app(None); self.assertTrue(v.g.jp_take(AK)); self.assertEqual(v.read(INI).split('\n')[:2], ['jiten_api_key = ' + AK, 'dictionary = jiten'])
    def test_camera(self):
        v = self.app(); self.scan(v, AK); self.assertEqual(v.g.jp_get('jiten_api_key'), AK); self.assertEqual(len(v.msgs), 2)
        for bad in (None, 'https://silvercrow2323.github.io/AutoPlugin-Rt3/jp/', 'hello', 'ak_', 'ak_x\ndictionary = evil', ''):
            v = self.app(); self.scan(v, bad); self.assertEqual(v.read(INI), SAMPLE, bad)
        v = self.app(); v.lua.execute('cam=nil'); v.play('jp_menu()', ['', 'down', 'down', 'accept', '', 'cancel']); self.assertEqual(v.read(INI), SAMPLE); self.assertEqual(v.msgs[-1], v.g.T('RT_JP_NOCAM'))
    def test_never_whole_on_the_screen(self):
        v = self.app(SAMPLE.replace('jiten_api_key =', 'jiten_api_key = ' + AK)); v.lua.execute('OUT={} local p=screen.print screen.print=function(x,y,t,...) OUT[#OUT+1]=tostring(t) return p(x,y,t,...) end'); v.play('jp_menu()', [''] * 3 + ['down', '', 'cancel']); self.assertFalse([t for t in v.g.OUT.values() if AK in t]); self.assertTrue([t for t in v.g.OUT.values() if 'ak_...' in t])
    def test_options(self):
        v = self.app(); v.play('jp_menu()', ['', 'down', 'down', 'down', 'down', 'accept', '', 'down', 'accept', '', 'down', 'accept', '', 'down', 'accept', '', 'cancel']); g = v.g.jp_get
        self.assertEqual((g('dictionary'), g('toggle_button'), g('subtitle_button'), g('ocr_mode'), g('anki_tags')), ('jpdb', 'select', 'select+l', 'on_press', 'vita-jp-overlay'))
        v = self.app(SAMPLE.replace('toggle_button = l+r', 'toggle_button = select+l')); v.play('jp_menu()', [''] + ['down'] * 5 + ['accept', '', 'cancel']); self.assertEqual(v.g.jp_get('toggle_button'), 'rear_double_tap')
    def test_in_the_card(self):
        v = self.app(); rec = next(p for p in v.g.plugins.values() if p.KEY == 'INSTALLP_DESC_VITAJPOVERLAY'); self.assertEqual(rec.setup, 'jp'); self.assertTrue(v.g.plugin_setup(rec)); self.assertIsNone(v.g.plugin_setup(v.g.plugins[1]))
        for l in os.listdir(ROOT + '/AUTOPLUG2/lang'):
            if l != 'Langdatabase.lua': self.assertEqual(len(re.findall(r'"RT_JP[_"]', open(ROOT + '/AUTOPLUG2/lang/' + l, encoding='utf-8').read())), 30, l)
class Page(unittest.TestCase):
    H = open(ROOT + '/docs/jp/index.html', encoding='utf-8').read()
    def test_nothing_leaves(self):
        self.assertIn("default-src 'none'", self.H); self.assertNotIn('connect-src', self.H); self.assertNotRegex(self.H, r'fetch\(|XMLHttp|localStorage|sendBeacon|<script src|<link|cookie'); self.assertEqual(self.H.count('../logo/'), 2)
        for f in re.findall(r'"\.\./(logo/[^"]+)"', self.H): self.assertTrue(os.path.exists(ROOT + '/docs/' + f))
        s = json.loads(re.search(r'const S=(\{.*\});', self.H)[1]); self.assertEqual(len(s), 11); self.assertEqual({len(x) for x in s.values()}, {14})
    def test_the_code_can_be_read(self):
        try: import cv2, numpy as np
        except ImportError: self.skipTest('no cv2')
        js = self.H[self.H.index('function qr('):self.H.index('const key=')]; keys = [AK, HEX, 'ak_' + 'Ab3-_x' * 7, 'ak_' + 'z9Q' * 28]
        out = json.loads(subprocess.run(['node', '-e', js + 'console.log(JSON.stringify(%s.map(k=>[good(k),qr(k)])))' % json.dumps(keys)], capture_output=True, text=True, check=True).stdout)
        for k, (ok, m) in zip(keys, out): self.assertTrue(ok); a = np.pad(np.array(m, np.uint8), 4); self.assertEqual(cv2.QRCodeDetector().detectAndDecode((np.kron(1 - a, np.ones((8, 8), np.uint8)) * 255).astype(np.uint8))[0], k)
if __name__ == '__main__': unittest.main()
