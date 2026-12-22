"""New and newer plugins of the original AutoPlugin2 come in; what is already here and newer stays."""
import os,re,shutil,subprocess,sys,tempfile,unittest
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
class Upstream(unittest.TestCase):
    def setUp(self):
        self.t=Path(tempfile.mkdtemp()); self.addCleanup(shutil.rmtree,self.t,True); self.r,self.u=self.t/'r',self.t/'u'
        for d in ('AUTOPLUG2/plugins','AUTOPLUG2/lang','AUTOPLUG2/resources/plugins','AUTOPLUG2/resources/plugins_psp','scripts/release'): shutil.copytree(ROOT/d,self.r/d)
        for d in ('AUTOPLUG2/plugins','AUTOPLUG2/lang','AUTOPLUG2/resources/plugins','AUTOPLUG2/resources/plugins_psp'): (self.u/d).mkdir(parents=True)
        self.up([])
    def up(self,rows,psp=()):
        q=lambda r:'{ '+', '.join(f'{k} = "{v}"' for k,v in r.items() if k!='data')+f', desc = LANGUAGE["{r["KEY"]}"], }},'
        (self.u/'AUTOPLUG2/plugins/plugins.lua').write_text('plugins = {\n'+'\n'.join(map(q,rows))+'\n}\n'); (self.u/'AUTOPLUG2/plugins/plugins_psp.lua').write_text('pluginsP = {\n'+'\n'.join(map(q,psp))+'\n}\n')
        for d,l in (('plugins',rows),('plugins_psp',psp)):
            for r in l: (self.u/'AUTOPLUG2/resources'/d/(r['path'] if d=='plugins' else r['name'])).write_bytes(r['data'])
        (self.u/'AUTOPLUG2/lang/ITALIAN.lua').write_text('ITALIAN["INSTALLP_DESC_ZZNEW"] = "Fa una cosa \\"nuova\\"."\n')
    def go(self): return subprocess.run([sys.executable,str(self.r/'scripts/release/sync_upstream.py'),str(self.u),'--all'],check=True,capture_output=True,text=True).stdout
    def lua(self): return (self.r/'AUTOPLUG2/plugins/plugins.lua').read_text(encoding='utf-8')
    def test_rules(self):
        N=dict(name='ZZ New by Someone',path='zznew.suprx',section='main',KEY='INSTALLP_DESC_ZZNEW',v='v1.0',version='0001',data=b'SCE\0new')
        A=dict(name='NoNpDrm by TheOfficialFloW',path='nonpdrm.skprx',section='KERNEL',KEY='INSTALLP_DESC_NONPDRM',v='v9.1',version='0009',data=b'SCE\0nine')
        B=dict(name='Vitacompanion',path='vitacompanion.suprx',section='main',KEY='INSTALLP_DESC_VITACOMPA',v='v1.06',version='0099',data=b'SCE\0old')
        P=dict(nameR='ZZ PSP v0.3',name='zzpsp.prx',path='seplugins/',txt='game.txt',KEY='ZZPSP_DESC',version='0001',data=b'~PSPx')
        self.up([N,A,B],[P]); f=self.r/'AUTOPLUG2/resources/plugins'; comp=(f/'vitacompanion.suprx').read_bytes(); o=self.go(); t=self.lua()
        self.assertIn('path = "zznew.suprx", section = "main", cat = "HOME"',t); self.assertEqual((f/'zznew.suprx').read_bytes(),b'SCE\0new'); self.assertIn('ITALIAN["INSTALLP_DESC_ZZNEW"] = "Fa una cosa \\"nuova\\"."',(self.r/'AUTOPLUG2/lang/ITALIAN.lua').read_text(encoding='utf-8'))
        rec=re.search(r'\{ name = "NoNpDrm by TheOfficialFloW".*?version = "(\d+)"',t,re.S); self.assertIn('v = "v9.1"',rec[0]); self.assertGreater(int(rec[1]),1); self.assertEqual((f/'nonpdrm.skprx').read_bytes(),b'SCE\0nine')
        self.assertEqual((f/'vitacompanion.suprx').read_bytes(),comp); self.assertNotIn('v1.06',re.search(r'\{ name = "[^"]*[Vv]itacompanion.*?version = ',t,re.S)[0]); self.assertIn('Vitacompanion v1.06 (qui',o)
        self.assertIn('file = "zzpsp.prx"',(self.r/'AUTOPLUG2/plugins/psp.lua').read_text(encoding='utf-8'))
        self.assertIn('Niente di nuovo',self.go()); self.assertEqual(self.lua(),t)
        # same version made again by them, and nothing else changes
        A['data']=b'SCE\0nine again'; self.up([N,A,B],[P]); self.assertIn('NoNpDrm',self.go()); self.assertEqual((f/'nonpdrm.skprx').read_bytes(),b'SCE\0nine again')
        subprocess.run([sys.executable,'-c','import lupa.lua51 as L; l=L.LuaRuntime(encoding="latin-1"); l.execute("LANGUAGE=setmetatable({},{__index=function(_,k) return k end}) APP_REPO=1 APP_PROJECT=1"); [l.execute(open(p,encoding="latin-1").read()) for p in %r]'%[str(self.r/'AUTOPLUG2/plugins/plugins.lua'),str(self.r/'AUTOPLUG2/plugins/psp.lua')]],check=True)
if __name__=='__main__': unittest.main()
