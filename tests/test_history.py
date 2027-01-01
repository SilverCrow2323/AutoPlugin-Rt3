"""The time machine and the search: on a fake Vita."""
import os, re, sys, unittest
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from test_app import Base, BASE, ROOT
class TimeMachine(Base):
    def test_every_change_is_there(self):
        v = self.app(); a = self.cfg(v); v.g.history_start(); self.assertEqual(len(v.g.history_list()), 1)
        self.add(v, 'NOPOWERL'); self.cfg(v); self.assertEqual(len(v.g.history_list()), 2)
        names = list(v.g.history_list().values()); self.assertEqual(v.g.history_text(names[0]), v.read('ur0:data/AUTOPLUGRT/history/%s.txt' % names[0]))
        c = [(x.path, x.what) for x in v.g.config_changes(v.g.history_text(names[0]), v.g.history_text(names[1])).values()]; self.assertEqual(c, [('ur0:tai/nopowerlimits.skprx', '+')])
        # somebody else, while the app was closed
        v.write('ur0:tai/config.txt', a + '*KERNEL\nur0:tai/x.skprx\n'); v.lua.execute('tai.load()'); v.g.history_start(); names = list(v.g.history_list().values()); self.assertTrue(names[-1].endswith('-OUT'), names)
        v.g.history_start(); self.assertEqual(len(v.g.history_list()), 3)
        v.write('ur0:tai/zeppelin/config.good', v.g.history_text(names[1])); v.g.history_start(); self.assertIn(names[1], v.read('ur0:data/AUTOPLUGRT/history/proved.lst'))
        v.play('history_page()', ['', 'down', 'accept', '', 'accept', '', 'cancel', '', 'cancel']); self.assertIn('NoPowerLimits', self.cfg(v)); self.assertNotIn('x.skprx', self.cfg(v))
    def test_it_does_not_grow_for_ever(self):
        v = self.app(); v.g.history_start()
        for i in range(60): v.lua.execute('history_point() tai.raw[#tai.raw+1]="# %d" tai.sync()' % i)
        self.assertEqual(len(v.g.history_list()), v.g.HISTORY_MOST); names = list(v.g.history_list().values()); self.assertEqual(names, sorted(names)); self.assertIn('# 59', v.g.history_text(names[-1]))
        # a memory that takes nothing never stops a change
        v.lua.execute('history_add=function() error("full") end tai.raw[#tai.raw+1]="# end"'); self.assertTrue(v.lua.eval('tai.sync()')); self.assertIn('# end', v.read('ur0:tai/config.txt'))
class Finder(Base):
    def find(self, v, q): return [r.e.title for r in v.g.finder_search(v.g.IX, q.encode('utf-8').decode('latin-1')).values()]
    def test_it_finds(self):
        v = self.app(); v.lua.execute('IX=finder_index()'); utf = lambda t: t.encode('latin-1').decode('utf-8'); self.assertGreater(len(v.g.IX), 300)
        self.assertEqual(self.find(v, 'gravity rush')[0], 'Gravity Rush'); self.assertEqual(self.find(v, 'NOPOWER')[0], 'NoPowerLimits'); self.assertIn('Velocità delle memorie', [utf(t) for t in self.find(v, 'velocita')])
        self.assertIn('SD2Vita', self.find(v, 'microsd')); self.assertTrue(self.find(v, 'umao')[0].startswith('UMAO!')); self.assertEqual(self.find(v, 'qzxqzx'), []); self.assertEqual(self.find(v, '  '), [])
        self.assertEqual(self.find(v, 'xmb psp2')[0], 'PSP2XMB')      # the words in any order
        w = self.app(lang='RUSSIAN'); w.lua.execute('IX=finder_index()'); self.assertTrue(self.find(w, 'ВОЙ'.lower()) is not None and self.find(w, 'МАШИНА') == self.find(w, 'машина') != [])
    def test_everything_opens(self):
        v = self.app(); v.lua.execute('IX=finder_index() FROM={x=20,y=104,w=920,h=43,paint=ui.back} game.geticon0=function() end'); kinds = {}
        for i, e in v.g.IX.items():
            kinds[e.kind] = kinds.get(e.kind, 0) + 1
            if e.kind in (1, 2) and kinds[e.kind] > 6: continue
            if e.kind == 5 and kinds[5] > 3: continue
            with self.subTest(e.title): v.log.clear(); v.play('IX[%d].open(FROM)' % i, ['', '', 'cancel', '', 'cancel', '', 'cancel', '']); self.assertEqual([l for l in v.log if 'ERROR' in str(l)], [])
        self.assertEqual(set(kinds), set(range(1, 7)))
    def test_the_page(self):
        v = self.app(); v.g.OSK = 'nopower'; v.play('finder_page()', ['', 'accept', '', 'cancel', '', 'cancel']); self.assertEqual(v.read('ux0:data/AUTOPLUGRT/searches.txt'), 'nopower\n')
        v.g.OSK = None; v.play('finder_page()', ['', 'accept', '', 'accept', '', 'cancel', '', 'cancel'])
        v.g.OSK = 'qzx'; v.play('finder_page()', ['', 'accept', 'up', 'down', '', 'cancel']); self.assertNotIn('qzx', v.read('ux0:data/AUTOPLUGRT/searches.txt'))
    def test_from_the_home(self):
        v = self.app(); v.lua.execute('INI["WARNING/hide"]="1" finder_page=function() FOUND=(FOUND or 0)+1 end exit_bye_bye=function() end'); v.play('dofile("menu.lua")', [''] * 3 + ['start', 'start', '', '', 'start', '']); self.assertEqual(v.g.FOUND, 2)
class Umao(Base):
    def test_a_plugin_and_an_app(self):
        v = self.app(); r = self.rec(v, 'UMAO'); self.assertTrue(self.add(v, 'UMAO')); self.assertIn('ur0:tai/umabridge.skprx', self.cfg(v)); self.assertIsNone(v.g.plugin_companion(r)); self.assertTrue(v.g.plugin_setup(r))
        self.assertTrue(any(a.id == 'SPDWUMA01' for a in v.g.apps.values())); self.assertTrue(v.g.plugin_erase(r)); self.assertNotIn('umabridge', self.cfg(v))
if __name__ == '__main__': unittest.main()
