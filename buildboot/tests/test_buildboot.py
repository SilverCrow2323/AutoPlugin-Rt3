import os,random,re,shutil,subprocess,tempfile,unittest
H=os.path.dirname(os.path.abspath(__file__)); BIN='/tmp/buildboot_host'
CFG='*KERNEL\nur0:tai/taizeppelin.skprx\nur0:tai/buildboot.skprx\nux0:tai/StorageMgr.skprx\n*main\nur0:tai/henkaku.suprx\n'; MGR='MCD=uma0\r\nINT=imc0\nUMA=grw0\nGCD=ux0'
GO,RESTART,OFF=0,1,2
def setUpModule(): subprocess.run(['cc','-std=gnu11','-g','-Wall','-Wextra','-Werror','-Wno-unused-parameter','-Wno-missing-field-initializers','-fsanitize=address,undefined','-fno-sanitize-recover','-o',BIN,H+'/host.c',H+'/../src/core.c',H+'/../src/ui.c'],check=True)
class BuildBoot(unittest.TestCase):
    def setUp(s):
        s.d=tempfile.mkdtemp(); s.addCleanup(shutil.rmtree,s.d,True)
        for x in ('ur0:tai/zeppelin','ur0:tai/buildboot','ux0:tai'): os.makedirs(f'{s.d}/{x}')
        s.w('config.txt',CFG); s.w('storage_config.txt',MGR)
    def w(s,p,t): open(f'{s.d}/ur0:tai/{p}','w',newline='').write(t)
    def r(s,p): return open(f'{s.d}/ur0:tai/{p}',newline='').read()
    def there(s,p): return os.path.exists(f'{s.d}/ur0:tai/{p}')
    def go(s,mem,keys=None,**e):
        p=subprocess.run([BIN,s.d,mem]+([keys] if keys is not None else []),capture_output=True,text=True,env={**os.environ,**e}); s.assertEqual(p.returncode,0,p.stderr[-1500:]); return p.stdout
    def test_the_x_that_opened_it_chooses_nothing(s): s.assertTrue(s.go('110','').endswith('END\n')); s.assertEqual(s.r('storage_config.txt'),MGR)
    def test_card_for_one_start(s):
        o=s.go('111','dx'); s.assertIn('by=1 ux0=0 zeppelin=1',o); s.assertIn('go=0 undo_later=1',o)
        s.assertEqual(s.r('storage_config.txt'),'MCD=ux0\nGCD=uma0\nINT=imc0\nUMA=grw0\n'); s.go('undo'); s.assertEqual(s.r('storage_config.txt'),MGR); s.assertFalse(s.there('buildboot/before.bin')); s.go('undo'); s.assertEqual(s.r('storage_config.txt'),MGR)
    def test_from_now_on(s):
        s.assertIn('go=0 undo_later=0',s.go('111','ds')); s.go('undo'); s.assertTrue(s.r('storage_config.txt').startswith('MCD=ux0\nGCD=uma0'))
    def test_internal(s): s.go('111','ddx'); s.assertEqual(s.r('storage_config.txt'),'INT=ux0\nGCD=uma0\nUMA=grw0\n')
    def test_alone(s): s.go('010','x'); s.assertEqual(s.r('storage_config.txt'),'MCD=ux0\nINT=imc0\nUMA=grw0\n')
    def test_a_start_cut_short_goes_back_to_the_first(s): s.go('111','dx'); s.go('111','dx'); s.go('undo'); s.assertEqual(s.r('storage_config.txt'),MGR)
    def test_no_file_before(s): os.remove(s.d+'/ur0:tai/storage_config.txt'); s.go('110','dx'); s.assertEqual(s.r('storage_config.txt'),'MCD=ux0\nGCD=uma0\n'); s.go('undo'); s.assertFalse(s.there('storage_config.txt'))
    def test_only_what_is_there(s): # SD, card and internal missing: Recovery comes first
        o=s.go('000','x'+'x'); s.assertIn('go=2',o); s.assertEqual(s.r('storage_config.txt'),MGR)
    def test_storagemgr_before_us_cannot_be_told(s): s.w('config.txt',CFG.replace('ur0:tai/buildboot.skprx\nux0:tai/StorageMgr.skprx','ux0:tai/StorageMgr.skprx\nur0:tai/buildboot.skprx')); s.assertIn('by=0',s.go('111','')); s.w('config.txt',CFG.replace('ux0:tai/Sto','#ux0:tai/Sto')); s.assertIn('by=0',s.go('111',''))
    def test_yamt(s):
        s.w('config.txt',CFG.replace('ux0:tai/StorageMgr.skprx\n','')); s.w('boot_config.txt','- load\tur0:tai/yamt.skprx\n'); o=s.go('110','dx'); s.assertIn('by=2 ux0=0',o); s.assertIn('go=1',o); s.assertEqual(s.r('yamt.cfg'),'4121'); s.go('undo'); s.assertFalse(s.there('yamt.cfg'))
        s.w('yamt.cfg','4120'); s.assertIn('ux0=1',s.go('110','us'.replace('u','u'))); s.assertEqual(s.r('yamt.cfg'),'4112')
        s.w('config.txt',CFG.replace('StorageMgr','yamt_helper')); s.assertIn('by=3',s.go('110',''))
        s.w('boot_config.txt','#- load\tur0:tai/yamt.skprx\n'); s.assertIn('by=0',s.go('110',''))
    def test_zeppelin_restart_off(s):
        s.assertIn('go=1',s.go('100','ddx')); s.assertTrue(s.there('zeppelin/open.txt')); s.assertIn('go=1',s.go('100','uux')); s.assertIn('go=2',s.go('100','ux')); s.w('config.txt',CFG.replace('ur0:tai/taizeppelin.skprx\n','')); s.assertIn('go=1',s.go('100','ddx'))
    def test_recovery(s):
        s.assertIn('END',s.go('100','dxo')); s.assertIn('go=2',s.go('100','dxx')); s.w('config.txt',CFG+'*KERNEL\nur0:tai/boot_recovery.skprx\n'); s.assertIn('go=0',s.go('100','dx')); s.assertTrue(s.there('recovery_boot_trigger'))
    def test_waits_then_goes_on(s): s.assertIn('go=0 undo_later=0',s.go('111','.')); s.assertEqual(s.r('storage_config.txt'),MGR)
    def test_back_is_a_normal_start(s): s.assertIn('go=0',s.go('111','ddo')); s.assertEqual(s.r('storage_config.txt'),MGR)
    def test_cannot_write(s): s.assertTrue(s.go('111','dx',NOWRITE='1').endswith('END\n')); s.assertEqual(s.r('storage_config.txt'),MGR)
    def test_random(s):
        R=random.Random(4)
        for i in range(80):
            junk=lambda:''.join(R.choice(['*KERNEL\n','*','#','=','GCD','GCD=ux0\n','MCD=','ur0:tai/','buildboot.skprx\n','storagemgr.skprx\n','\r\n',' ','x'*R.randint(1,200),'- load ','yamt.skprx\n','INT=uma0\n']) for _ in range(R.randint(0,300)))
            for f in ('config.txt','storage_config.txt','boot_config.txt','yamt.cfg'): s.w(f,junk())
            s.w('buildboot/lang.txt',R.choice(['it','de','pt','zz',''])); s.go(R.choice(['111','101','010','000']),''.join(R.choice('ududxos') for _ in range(40))); s.go('undo')
    def test_letters_are_in_the_font(s):
        codes=lambda n:{int(x) for x in re.findall(r'\{(\d+),',re.search(r'%s_g\[\] = \{(.*)\};'%n,open(H+'/../../zeppelin/src/font.h',encoding='utf-8').read())[1])}
        t=open(H+'/../src/strings.h',encoding='utf-8').read(); used={ord(c) for x in re.findall(r'"([^"]*)"',t) for c in x}
        for n in ('small','mid'): s.assertEqual({chr(c) for c in used-codes(n)},set(),n)
if __name__=='__main__': unittest.main()
