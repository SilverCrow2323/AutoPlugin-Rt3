import os,re,random,subprocess,tempfile,unittest,shutil
H=os.path.dirname(os.path.abspath(__file__)); BIN='/tmp/zeppelin_host'
CFG="# mine\r\n*KERNEL\r\nur0:tai/taizeppelin.skprx\r\nur0:tai/nonpdrm.skprx\nux0:tai/storagemgr.skprx\n  # ur0:tai/old.skprx\n#a note\nur0:tai/vitabright.skprx\n\n*main\nur0:tai/henkaku.suprx\nur0:tai/quickmenuplus.suprx\n*ALL\nur0:tai/ModalVol.suprx"
LOG="ZEPPELIN 1\n> 1 K ur0:tai/nonpdrm.skprx\n= 1 40010A01 00000000\n> 2 K ux0:tai/storagemgr.skprx\n= 2 80010002 00000000\n"
def setUpModule(): subprocess.run(['cc','-std=gnu11','-g','-Wall','-Wextra','-Wno-unused-parameter','-Wno-missing-field-initializers','-fsanitize=address,undefined','-fno-sanitize-recover','-o',BIN,H+'/host.c',H+'/../src/core.c',H+'/../src/ui.c'],check=True)
class Pit(unittest.TestCase):
    def setUp(s):
        s.d=tempfile.mkdtemp(); s.addCleanup(shutil.rmtree,s.d,True)
        for x in ('ur0:tai/zeppelin','ux0:tai'): os.makedirs(f'{s.d}/{x}')
        s.w('ur0:tai/config.txt',CFG)
    def w(s,p,t): open(f'{s.d}/{p}','w',newline='').write(t)
    def r(s,p): return open(f'{s.d}/{p}',newline='').read()
    def go(s,why,keys='',**e):
        p=subprocess.run([BIN,s.d,str(why),keys],capture_output=True,text=True,env={**os.environ,**e}); s.assertEqual(p.returncode,0,p.stderr[-1500:]); return p.stdout
    def test_reads(s):
        s.w('ur0:tai/zeppelin/boot.txt',LOG+'> 3 K ur0:tai/vitabright.skprx\n'); o=s.go(-1); s.assertIn('prev n=3 done=0 bad=1 open=2',o); s.assertIn('cfg=7 first=1 after=3',o); s.assertIn('on=0',o)
        s.assertEqual(s.r('ur0:tai/zeppelin/boot.txt'),'ZEPPELIN 1\n'); s.assertIn('vitabright',s.r('ur0:tai/zeppelin/boot.1.txt'))
    def test_coldboot_is_not_a_fault(s):
        s.w('ur0:tai/zeppelin/boot.txt',LOG+'> 3 K ur0:tai/coldboot_reset.skprx\n'); s.assertIn('done=1 bad=1 open=-1',s.go(-1))
    def test_countdown_skips_the_culprit(s):
        s.w('ur0:tai/zeppelin/boot.txt',LOG+'> 3 K ur0:tai/vitabright.skprx\n'); o=s.go(1,'.'); s.assertIn('SKIP KERNEL ur0:tai/vitabright.skprx',o); s.assertEqual(o.count('SKIP'),1); s.assertEqual(s.r('ur0:tai/config.txt'),CFG)
    def test_loop(s):
        s.w('ur0:tai/zeppelin/boot.txt',LOG); s.w('ur0:tai/zeppelin/boot.1.txt',LOG); o=s.go(2,'.'); s.assertIn('mode=2',o); s.assertIn('LOAD KERNEL ux0:tai/storagemgr',o); s.assertIn('SKIP KERNEL ur0:tai/nonpdrm',o); s.assertIn('LOAD main ur0:tai/henkaku',o)
    def test_no_plugins_and_ux0(s):
        o=s.go(0,'ddddrr'+'uuxx'[:2]+'x'); s.assertIn('ux0=2',o); s.assertIn('mode=1',o); s.assertEqual(o.count('SKIP'),6)
    def test_turn_off_and_on(s):
        o=s.go(0,'dddx'+'s'+'ds'+'ds'+'ox'+'uuux'); t=s.r('ur0:tai/config.txt')
        s.assertEqual(t,CFG.replace('ur0:tai/nonpdrm','#ur0:tai/nonpdrm').replace('ux0:tai/storagemgr','#ux0:tai/storagemgr').replace('  # ur0:tai/old','ur0:tai/old')); s.assertEqual(s.r('ur0:tai/zeppelin/config.bak'),CFG)
        s.assertIn('SKIP KERNEL ur0:tai/nonpdrm',o); s.assertFalse(os.path.exists(s.d+'/ur0:tai/config.txt.zep'))
        s.w('ur0:tai/config.txt',CFG); s.go(0,'dddx'+'s'+'ox'+'uuux',NORENAME='1'); s.assertIn('#ur0:tai/nonpdrm',s.r('ur0:tai/config.txt'))
        s.w('ur0:tai/config.txt',CFG); s.go(0,'dddx'+'s'+'oo'+'uuux'); s.assertEqual(s.r('ur0:tai/config.txt'),CFG)
    def test_turn_off_those_with_problems(s):
        log=LOG+'> 3 U ur0:tai/quickmenuplus.suprx\n'
        for e in ({},{'TUI':'1'}):
            s.w('ur0:tai/config.txt',CFG); s.w('ur0:tai/zeppelin/boot.txt',log); o=s.go(1,'dxx'+'x',**e); t=s.r('ur0:tai/config.txt')
            s.assertEqual(t,CFG.replace('ux0:tai/storagemgr','#ux0:tai/storagemgr').replace('ur0:tai/quickmenuplus','#ur0:tai/quickmenuplus')); s.assertEqual(o.count('SKIP'),2); s.assertEqual(s.r('ur0:tai/zeppelin/config.bak'),CFG)
        s.w('ur0:tai/config.txt',CFG); s.w('ur0:tai/zeppelin/boot.txt',log); s.go(1,'dxo'+'dx'); s.assertEqual(s.r('ur0:tai/config.txt'),CFG)
    def test_ux0_config_first(s):
        s.w('ux0:tai/config.txt','*KERNEL\nur0:tai/x.skprx\nur0:tai/taizeppelin.skprx\n'); s.assertIn('cfg=1 first=0 after=0',s.go(-1))
    def test_power(s): s.assertIn('gone=1',s.go(0,'uxx')); s.assertIn('gone=2',s.go(0,'uux'))
    def test_random(s):
        R=random.Random(5)
        for i in range(60):
            junk=''.join(R.choice(['*KERNEL\n','*','#','ur0:tai/','a.skprx\n','\r\n',' ','\0','= 5 ','> ','- 0 K ','ux0:'+'b'*R.randint(1,300)+'.suprx\n','DONE','M ','\xff']) for _ in range(R.randint(0,500)))
            s.w('ur0:tai/config.txt',junk); s.w('ur0:tai/zeppelin/boot.txt',junk if i%2 else LOG*40); s.w('ur0:tai/zeppelin/lang.txt',R.choice(['it','de','x','']))
            s.go(R.randint(0,2),''.join(R.choice('ududlrxost<>') for _ in range(120)),**({'TUI':'1'} if i%3==0 else {}))
if __name__=='__main__': unittest.main()
