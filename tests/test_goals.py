"""What do you want to do?, the time machine and the search: on a fake Vita."""
import os, re, sys, unittest
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from test_app import Base, BASE, ROOT
PSV = BASE.replace('ur0:tai/mine.skprx\n', 'ur0:tai/mine.skprx\nur0:tai/PSVshell.skprx\n')
HERE = ['ur0:tai/' + x for x in ('mine.skprx', 'henkaku.suprx', 'yamt.suprx', 'other.suprx', 'PSVshell.skprx', 'off.skprx')]
class Goals(Base):
    def test_what_they_are_made_of(self):
        v = self.app(); n = 0
        for g in v.g.GOALS.values():
            self.assertTrue(os.path.exists(ROOT + f'/AUTOPLUG2/imgs/goals/{g.id.lower()}.png'), g.id)
            steps = list(v.g.goal_steps(g).values()); self.assertEqual(len(steps), len(g.steps), g.id)
            for s in steps:
                n += 1; self.assertTrue(s.title and s.why, (g.id, s.title)); self.assertNotIn('RT_', s.title + s.why)
                if s.obj: self.assertFalse(s.obj.lab or s.obj.old or v.g.plugin_pick(s.obj), s.title)
                if s.app: self.assertFalse(s.app.lab, s.title)
        self.assertGreater(n, 35)
    def test_each_one_is_done_and_undone(self):
        for i in range(1, 10):
            for config in (BASE, PSV):
                v = self.app(config, files=HERE); before = self.cfg(v); v.lua.execute('G=GOALS[%d] S=goal_steps(G) M=goal_marks(S)' % i)
                if config == PSV and v.g.G.id == 'SPEED': self.assertFalse(v.g.M[1]); v.g.M[1] = True      # what is there stays, unless one says so
                good, bad, point = v.lua.eval('goal_run(G,S,M)')
                with self.subTest(v.g.G.id):
                    plug = [s for k, s in v.g.S.items() if v.g.M[k] and s.obj]
                    for s in plug: self.assertEqual(v.g.plugin_state(s.obj), 'on', s.title); self.assertIn(s.title, list(good.values()))
                    after = self.cfg(v); self.assertEqual(len(v.g.config_check()), 0, after); self.assertEqual(len(v.g.config_conflicts()), 0, after)
                    if v.g.G.id == 'SPEED': self.assertNotIn('ur0:tai/PSVshell.skprx', after)
                    self.assertIsNone(v.g.history_tag)
                    if after != before:
                        self.assertTrue(v.g.history_back(point)); self.assertEqual(self.cfg(v), before)
                        self.assertTrue(v.g.history_list()[len(v.g.history_list())].endswith('-BACK'))
    def test_the_page(self):
        v = self.app(PSV); before = self.cfg(v)
        v.play('goals_page()', ['', 'right', '', 'accept', '', 'right', 'accept', '', 'left', 'accept', '', 'accept', '', 'square', '', 'cancel', '', 'cancel'])
        self.assertEqual(self.cfg(v), before); names = list(v.g.history_list().values()); self.assertTrue(names[-2].endswith('G_SPEED'), names)
        v.play('goals_page()', ['', 'right', '', 'accept', '', 'right', 'accept', '', 'left', 'accept', '', 'cancel', '', 'cancel', '', 'cancel']); self.assertEqual(self.cfg(v), before)
        # one of a kind: the second takes the place of the first
        v = self.app(); v.play('goal_page(GOALS[4])', ['', 'right', 'down', 'accept', '', 'left', 'accept', '', 'accept', '', 'accept', '', 'cancel'])
        self.assertIn('ds34vita.skprx', self.cfg(v)); self.assertNotIn('vitacontrol', self.cfg(v))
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
        self.assertEqual(self.find(v, 'gravity rush')[0], 'Gravity Rush'); self.assertEqual(self.find(v, 'NOPOWER')[0], 'NoPowerLimits'); self.assertIn('Giochi più veloci', [utf(t) for t in self.find(v, 'piu veloci')])
        self.assertIn('SD2Vita', self.find(v, 'microsd')); self.assertTrue(self.find(v, 'umao')[0].startswith('UMAO!')); self.assertEqual(self.find(v, 'qzxqzx'), []); self.assertEqual(self.find(v, '  '), [])
        self.assertEqual(self.find(v, 'xmb psp2')[0], 'PSP2XMB')      # the words in any order
        w = self.app(lang='RUSSIAN'); w.lua.execute('IX=finder_index()'); self.assertTrue(self.find(w, 'ВОЙ'.lower()) is not None and self.find(w, 'МАШИНА') == self.find(w, 'машина') != [])
    def test_everything_opens(self):
        v = self.app(); v.lua.execute('IX=finder_index() FROM={x=20,y=104,w=920,h=43,paint=ui.back} game.geticon0=function() end'); kinds = {}
        for i, e in v.g.IX.items():
            kinds[e.kind] = kinds.get(e.kind, 0) + 1
            if e.kind in (2, 3) and kinds[e.kind] > 6: continue
            if e.kind == 6 and kinds[6] > 3: continue
            with self.subTest(e.title): v.log.clear(); v.play('IX[%d].open(FROM)' % i, ['', '', 'cancel', '', 'cancel', '', 'cancel', '']); self.assertEqual([l for l in v.log if 'ERROR' in str(l)], [])
        self.assertEqual(set(kinds), set(range(1, 8)))
    def test_the_page(self):
        v = self.app(); v.g.OSK = 'nopower'; v.play('finder_page()', ['', 'accept', '', 'cancel', '', 'cancel']); self.assertEqual(v.read('ux0:data/AUTOPLUGRT/searches.txt'), 'nopower\n')
        v.g.OSK = None; v.play('finder_page()', ['', 'accept', '', 'accept', '', 'cancel', '', 'cancel'])
        v.g.OSK = 'qzx'; v.play('finder_page()', ['', 'accept', 'up', 'down', '', 'cancel']); self.assertNotIn('qzx', v.read('ux0:data/AUTOPLUGRT/searches.txt'))
    def test_from_the_home(self):
        v = self.app(); v.lua.execute('INI["WARNING/hide"]="1" finder_page=function() FOUND=(FOUND or 0)+1 end exit_bye_bye=function() end'); v.play('dofile("menu.lua")', [''] * 3 + ['start', 'start', '', '', 'start', '']); self.assertEqual(v.g.FOUND, 2)
class Umao(Base):
    def test_a_plugin_and_an_app(self):
        v = self.app(); r = self.rec(v, 'UMAO'); self.assertTrue(self.add(v, 'UMAO')); self.assertIn('ur0:tai/umabridge.skprx', self.cfg(v)); self.assertEqual(v.g.plugin_companion(r).id, 'SPDWUMA01')
        self.assertTrue(any(a.id == 'SPDWUMA01' for a in v.g.apps.values())); self.assertTrue(v.g.plugin_erase(r)); self.assertNotIn('umabridge', self.cfg(v))
if __name__ == '__main__': unittest.main()
