"""Prerequisites: nothing goes in half done. What a plugin asks for is read in the file itself, not only in its notes."""
import os, re, sys, unittest
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from test_app import Base, BASE, ROOT
import vita_elf
RES = ROOT + '/AUTOPLUG2/resources/plugins/'
class Pre(Base):
    def file(self, rec, name):
        for p in (RES + rec.KEY.lower() + '/' + name, RES + name):
            if os.path.isfile(p): return open(p, 'rb').read()
    def names(self, rec): return [rec[k] for k in ('path', 'path2', 'path3') if rec[k]] + [e.file for e in (rec.extra.values() if rec.extra else [])]
    def test_everything_named_is_there(self):
        v = self.app(); n = 0
        for r in list(v.g.plugins.values()) + list(v.g.apps.values()):
            for p in v.g.plugin_pre(r).values():
                n += 1; self.assertTrue(p.rec or p.app or os.path.isfile(RES + p.file), (r.name, p.file))
                if p.rec and p.rec.path != 'adrenaline_kernel.skprx': self.assertFalse(p.rec.old, p.file)
            for f in (r.needs.values() if r.needs and r.path else []): self.assertTrue(os.path.isfile(RES + f), f)
        self.assertGreater(n, 50)
    def test_what_the_files_ask_for(self):
        v = self.app(); everyone = {}; seen = 0; recs = [r for r in v.g.plugins.values() if not r.REMOVE]
        for r in recs:
            for f in self.names(r):
                d = self.file(r, f); i = d and re.search('prx$', f) and vita_elf.read(d)
                if i: everyone.setdefault(f.lower(), set()).update(i[0])
        for r in recs:
            mine = {f.lower() for f in self.names(r)} | {p.file.lower() for p in v.g.plugin_pre(r).values()}
            if r.path == 'sysident.suprx': mine.add('sysident.skprx'); everyone['sysident.skprx'] = vita_elf.read(self.file(r, 'sysident.skprx'))[0]
            have = set().union(*(everyone.get(f, set()) for f in mine)) if mine else set()
            for f in self.names(r):
                d = self.file(r, f); i = d and re.search('prx$', f) and vita_elf.read(d)
                if not i: continue
                seen += 1; asks = {x for x in i[1] if not re.match('Sce|_Sce|taihen|$', x)}
                if r.path.startswith('vitacheat'): asks.discard('PSVitaCheatKubridge')
                with self.subTest(r.name, file=f): self.assertEqual(asks - have, set())
                # inside a game nobody reads ux0:data without a library
                inside = r.path.endswith('.suprx') and f == r.path and (r.games or (r.section or 'ALL')[0] in '?A')
                opens = [p for p in i[2] if re.match(r'u[xr]0:/?data/', p) and 'tpv_' not in p]
                if inside and opens and i[1] & {'SceIofilemgr', 'SceLibKernel'}:
                    with self.subTest(r.name, paths=opens[:3]): self.assertTrue({'ioplus.skprx', 'kuio.skprx'} & {p.file for p in v.g.plugin_pre(r).values()})
        self.assertGreater(seen, 200)
    def test_they_come_with_it(self):
        v = self.app(); self.assertTrue(self.add(v, 'VITAGRAFIX')); c = self.cfg(v); self.assertIn('ur0:tai/ioplus.skprx', c); self.assertTrue(os.path.isfile(v.path('ur0:tai/ioplus.skprx')))
        for key, want in (('VITAFLUX', 'QuickMenuReborn.suprx'), ('BLUETOOTHTURBO_AAC', 'bluetoothturbo_kernel.skprx'), ('VITADOCK', 'vitastream.skprx')):
            v = self.app(standard=True); v.net = True; self.assertTrue(self.add(v, key), (key, v.msgs)); self.assertIn(want, self.cfg(v)); self.assertEqual(v.g.plugin_state(self.rec(v, key)), 'on')
        # the line is there and the file is not
        v = self.app(BASE.replace('*KERNEL\n', '*KERNEL\nur0:tai/ioplus.skprx\n'), files=['ur0:tai/' + x for x in ('mine.skprx', 'henkaku.suprx', 'yamt.suprx', 'other.suprx')]); r = self.rec(v, 'REMAPSV'); self.add(v, 'REMAPSV'); self.assertTrue(os.path.isfile(v.path('ur0:tai/ioplus.skprx'))); self.assertEqual(self.cfg(v).count('ioplus'), 1)
        # without it a plugin is not whole, the check says so and puts it back
        os.remove(v.path('ur0:tai/ioplus.skprx')); v.lua.execute('tai.del("KERNEL","ioplus.skprx")'); self.assertEqual(v.g.plugin_state(r), 'part')
        self.assertTrue(any('ioplus.skprx' in x.text for x in v.g.config_check().values())); v.g.config_repair_all(); self.assertEqual(v.g.plugin_state(r), 'on')
    def test_apps(self):
        v = self.app(); v.net = True; v.lua.execute('app_newest=function() end game.install=function(p) local id=p:match("(%w+)%.vpk$") GAMES_[#GAMES_+1]={id=id,title=id} return 1 end function A(k) for i=1,#apps do if apps[i].id==k then return apps[i] end end end')
        v.lua.execute('app_get(A("VGCF00001"))'); c = self.cfg(v); self.assertIn('VitaGrafix.suprx', c); self.assertIn('ioplus.skprx', c)
        v.lua.execute('app_get(A("PIGS00001"))'); self.assertTrue(v.g.game.exists('SHRKBR33D')); self.assertIn('ShaRKBR33D', v.msgs[-1])
        w = self.app(files=['ur0:data/libshacccg.suprx']); w.lua.execute('function A(k) for i=1,#apps do if apps[i].id==k then return apps[i] end end end'); self.assertTrue(w.lua.eval('plugin_pre(A("PIGS00001"))[1].have'))
    def test_who_needs_it(self):
        v = self.app(); self.add(v, 'VITAGRAFIX'); self.assertEqual(list(v.g.plugin_users('ioplus.skprx').values()), ['VitaGrafix']); v.answer = 0; self.assertFalse(v.g.pre_leave(self.rec(v, 'IOPLUS'))); self.assertIn('VitaGrafix', v.msgs[-1])
        self.assertTrue(v.g.pre_leave(self.rec(v, 'KUIO')))
if __name__ == '__main__': unittest.main()
