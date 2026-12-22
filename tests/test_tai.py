"""config.txt handling: python3 -m unittest discover tests  (needs: pip install lupa)"""
import os,tempfile,unittest
from vita_sim import Vita
APP=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','AUTOPLUG2')
BASE="*KERNEL\nur0:tai/a.skprx\n*main\nur0:tai/henkaku.suprx\n"
class Tai(unittest.TestCase):
    def boot(self,cfg,auto=0,extra=None):
        self.v=v=Vita(APP,tempfile.mkdtemp()); v.g['__AUTO']=auto
        if cfg is not None: v.write('ur0:tai/config.txt',cfg)
        for p,t in (extra or {}).items(): v.write(p,t)
        v.run('scripts/tai.lua'); v.lua.execute('tai.load()'); return v
    def do(self,code): self.v.lua.execute(code+' tai.sync()'); return self.v.read('ur0:tai/config.txt')
    def test_untouched(self):
        c="# mio *main commento\n*KERNEL\n\nur0:tai/a.skprx\n\n\n#ur0:tai/off.skprx\n*!AKRK00005\n\n*PCSB00245\n\nur0:tai/GR544P.suprx\n*EMPTY0001\n*main\nur0:tai/henkaku.suprx\n"
        v=self.boot(c); self.assertEqual(self.do(''),c)
        self.assertFalse(os.path.exists(v.path('ur0:tai/config.txt.bak')))
        self.assertEqual(v.lua.eval('tai.find("PCSB00245","GR544P.suprx")'),1)
    def test_crlf_and_bom(self):
        self.boot("\xef\xbb\xbf*kernel\r\nur0:tai/a.skprx\r\n*MAIN\r\nur0:tai/henkaku.suprx\r\n"); self.assertEqual(self.do(''),BASE)
    def test_exact_name(self):
        v=self.boot("*ALL\nur0:tai/vitafps.suprx\n"+BASE)
        self.assertIsNone(v.lua.eval('tai.find("ALL","fps.suprx")'))
        self.assertIn('vitafps',self.do('tai.del("ALL","fps.suprx")'))
    def test_put_del(self):
        self.boot(BASE)
        self.assertEqual(self.do('tai.put("KERNEL","ur0:tai/B.skprx")'),BASE.replace("a.skprx\n","a.skprx\nur0:tai/B.skprx\n"))
        self.assertEqual(self.do('tai.del("KERNEL","b.skprx")'),BASE)
        self.assertIn("\n*PCSE00001\nur0:tai/x.suprx\n",self.do('tai.put("PCSE00001","ur0:tai/x.suprx")'))
        self.assertNotIn("PCSE00001",self.do('tai.del("PCSE00001","x.suprx")'))
    def test_del_keeps_section_with_notes(self):
        self.boot(BASE+"*PCSE00001\nur0:tai/x.suprx\n#ur0:tai/y.suprx\n")
        self.assertIn("*PCSE00001\n#ur0:tai/y.suprx",self.do('tai.del("PCSE00001","x.suprx")'))
    def test_moved_folder(self):
        self.boot(BASE); c=self.do('tai.put("KERNEL","ux0:tai/a.skprx")')
        self.assertIn("ux0:tai/a.skprx",c); self.assertNotIn("ur0:tai/a.skprx",c)
    def test_duplicate_sections(self):
        self.boot(BASE+"*KERNEL\nur0:tai/a.skprx\nur0:tai/c.skprx\n")
        self.assertEqual(self.v.lua.eval('tai.find("KERNEL","c.skprx")'),3)
        self.assertNotIn("a.skprx",self.do('tai.del("KERNEL","a.skprx")'))
    def test_marker(self):
        self.boot(BASE+"*ALL\nur0:tai/v.suprx\n"); c=self.do('tai.putBeforeSection("ALL","*!AKRK00005","")')
        self.assertIn("*!AKRK00005\n\n*ALL",c); self.assertEqual(self.do('tai.load()'),c)
        self.assertTrue(self.v.lua.eval('tai.check("!AKRK00005")'))
    def test_other_partition_is_kept(self):
        v=self.boot(BASE,extra={'ux0:tai/config.txt':"*KERNEL\nux0:tai/z.skprx\nux0:tai/a.skprx\n"})
        c=v.read('ur0:tai/config.txt'); self.assertIn("ux0:tai/z.skprx",c); self.assertIn("ur0:tai/a.skprx",c)
        self.assertFalse(os.path.exists(v.path('ux0:tai/config.txt'))); self.assertIn("z.skprx",v.read('ux0:tai/config.txt.merged.bak'))
    def test_missing_config(self): 
        v=self.boot(None); self.assertIn("*NPXS10016",v.read('ur0:tai/config.txt'))
    def test_backup_and_restore(self):
        v=self.boot(BASE); self.do('tai.put("KERNEL","ur0:tai/bad.skprx")')
        self.assertEqual(v.read('ur0:tai/config.txt.original'),BASE)
        self.assertTrue(v.lua.eval('tai.restore_backup()')); self.assertEqual(v.read('ur0:tai/config.txt'),BASE)
        self.assertIsNone(v.lua.eval('tai.find("KERNEL","bad.skprx")'))
    def test_henkaku_repair(self):
        self.boot("*KERNEL\nur0:tai/a.skprx\n"); self.assertEqual(self.do('').count('henkaku.suprx'),3)
if __name__=='__main__': unittest.main()
