import os,re,random,subprocess,tempfile,unittest,shutil
H=os.path.dirname(os.path.abspath(__file__)); BIN='/tmp/zeppelin_host'
CFG="# mine\r\n*KERNEL\r\nur0:tai/taizeppelin.skprx\r\nur0:tai/nonpdrm.skprx\nux0:tai/storagemgr.skprx\n  # ur0:tai/old.skprx\n#a note\nur0:tai/vitabright.skprx\n\n*main\nur0:tai/henkaku.suprx\nur0:tai/quickmenuplus.suprx\n*ALL\nur0:tai/ModalVol.suprx"
LOG="ZEPPELIN 1\n> 1 K ur0:tai/nonpdrm.skprx\n= 1 40010A01 00000000\n> 2 K ux0:tai/storagemgr.skprx\n= 2 80010002 00000000\n"
def setUpModule(): subprocess.run(['cc','-std=gnu11','-g','-Wall','-Wextra','-Wno-unused-parameter','-Wno-missing-field-initializers','-fsanitize=address,undefined','-fno-sanitize-recover','-o',BIN,H+'/host.c',H+'/../src/core.c',H+'/../src/ui.c'],check=True)
class Pit(unittest.TestCase):
    def setUp(s):
        s.d=tempfile.mkdtemp(); s.addCleanup(shutil.rmtree,s.d,True)
        for x in ('ur0:tai/zeppelin','ux0:tai'): os.makedirs(s.at(x))
        s.w('ur0:tai/config.txt',CFG)
    def at(s,p): return s.d+'/'+p.replace(':/',':').replace(':',':/',1)
    def w(s,p,t): open(s.at(p),'w',newline='').write(t)
    def r(s,p): return open(s.at(p),newline='').read()
    def go(s,why,keys='',**e):
        p=subprocess.run([BIN,s.d,str(why),keys],capture_output=True,text=True,env={**os.environ,**e}); s.assertEqual(p.returncode,0,p.stderr[-1500:]); return p.stdout
    def test_reads(s):
        s.w('ur0:tai/zeppelin/boot.txt',LOG+'> 3 K ur0:tai/vitabright.skprx\n'); o=s.go(-1); s.assertIn('prev n=3 done=0 bad=1 open=2',o); s.assertIn('cfg=7 first=1 after=3',o); s.assertIn('on=0',o)
        s.assertEqual(s.r('ur0:tai/zeppelin/boot.txt'),'ZEPPELIN 1\nD 28.12.2026 08:01:02\n'); s.assertIn('vitabright',s.r('ur0:tai/zeppelin/boot.1.txt'))
    def test_coldboot_is_not_a_fault(s):
        s.w('ur0:tai/zeppelin/boot.txt',LOG+'> 3 K ur0:tai/coldboot_reset.skprx\n'); s.assertIn('done=1 bad=1 open=-1',s.go(-1))
    def test_countdown_skips_the_culprit(s):
        s.w('ur0:tai/zeppelin/boot.txt',LOG+'> 3 K ur0:tai/vitabright.skprx\n'); o=s.go(1,'.'); s.assertIn('SKIP KERNEL ur0:tai/vitabright.skprx',o); s.assertEqual(o.count('SKIP'),1); s.assertEqual(s.r('ur0:tai/config.txt'),CFG)
    def test_loop(s):
        s.w('ur0:tai/zeppelin/boot.txt',LOG); s.w('ur0:tai/zeppelin/boot.1.txt',LOG); o=s.go(2,'.'); s.assertIn('mode=2',o); s.assertIn('LOAD KERNEL ux0:tai/storagemgr',o); s.assertIn('SKIP KERNEL ur0:tai/nonpdrm',o); s.assertIn('LOAD main ur0:tai/henkaku',o)
    def test_no_plugins_and_ux0(s):
        o=s.go(0,'dddd'+'xxx'+'o'+'uu'+'x'); s.assertIn('ux0=2',o); s.assertIn('mode=1',o); s.assertEqual(o.count('SKIP'),6)
    def test_turn_off_and_on(s):
        o=s.go(0,'dddx'+'s'+'ds'+'ds'+'ox'+'uuux'); t=s.r('ur0:tai/config.txt')
        s.assertEqual(t,CFG.replace('ur0:tai/nonpdrm','#ur0:tai/nonpdrm').replace('ux0:tai/storagemgr','#ux0:tai/storagemgr').replace('  # ur0:tai/old','ur0:tai/old')); s.assertEqual(s.r('ur0:tai/zeppelin/config.bak'),CFG)
        s.assertIn('SKIP KERNEL ur0:tai/nonpdrm',o); s.assertFalse(os.path.exists(s.at('ur0:tai/config.txt.zep')))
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
    def test_power(s): s.assertIn('gone=1',s.go(0,'uxdxx')); s.assertIn('gone=2',s.go(0,'uxx')); s.assertIn('gone=1',s.go(0,'uxuxx',TUI='1'))
    def test_options(s):
        S='ur0:tai/zeppelin/settings.txt'; s.assertIn('which=1',s.go(-1,HELD='64')); s.assertIn('which=2',s.go(-1,HELD='576')); s.assertIn('which=0',s.go(-1,HELD='512'))
        s.w(S,'graphic=off\r\ntext=r+up\nux0=sd2vita\nwait=30\n'); s.assertIn('which=0',s.go(-1,HELD='64')); o=s.go(-1,HELD=str(512|1)); s.assertIn('which=2',o); s.assertIn('ux0=3',o)
        s.w(S,'graphic=off\ntext=off\n'); s.assertIn('which=1',s.go(-1,HELD='64'))  # never both
        s.w(S,'graphic=x\ntext=\nwait=999999\njunk\n=\n'); s.assertIn('which=1',s.go(-1,HELD='64')); os.remove(s.at(S))
        s.go(0,'d'*7+'x'+'r'+'d'+'l'*2+'dx'+'o'+'l'+'x'); t=s.r(S); s.assertIn('graphic=triangle',t); s.assertRegex(t,'text=(off|r|start)'); s.assertIn('wait=30',t)
        s.go(0,'d'*7+'x'+'d'+'l'*40+'o'+'lx'); t=s.r(S); s.assertFalse('graphic=off' in t and 'text=off' in t)
    def test_core_stays(s):
        o=s.go(0,'ddd'+'x'+'dddd'+'s'+'x'+'x'+'x'+'o'+'l'+'x'); s.assertEqual(s.r('ur0:tai/config.txt'),CFG); s.assertIn('LOAD main ur0:tai/henkaku.suprx',o)
    def test_conflicts(s):
        c=CFG.replace('ur0:tai/nonpdrm.skprx\n','ur0:tai/nonpdrm.skprx\nur0:tai/0syscall6.skprx\nur0:tai/reF00D.skprx\nur0:tai/nonpdrm.skprx\n')
        for e in ({},{'TUI':'1'}):
            s.w('ur0:tai/config.txt',c); s.go(0,'dddd'+'x'+'x'+'xdx'+'o'+'l'+'x',**e); t=s.r('ur0:tai/config.txt'); s.assertEqual(t.count('#ur0:tai/nonpdrm'),1); s.assertIn('\nur0:tai/0syscall6.skprx\n#ur0:tai/reF00D.skprx',t)
    def test_report(s):
        s.w('ur0:tai/zeppelin/boot.txt','ZEPPELIN 1\nD 27.12.2026 23:59:59\nT 23:59:59\n> 1 K ur0:tai/nonpdrm.skprx\n= 1 40010A01 00000000\nT 00:00:01\n> 2 K ux0:tai/storagemgr.skprx\n= 2 80010002 00000000\n'); s.w('ur0:tai/zeppelin/lang.txt','it'); s.go(-1,REPORT='1')
        s.assertEqual(s.r('ur0:tai/zeppelin/frontbericht.txt'),'TAI ZEPPELIN FRONTBERICHT\n27.12.2026 23:59:59\n\n  1. 23:59:59  ur0:tai/nonpdrm.skprx\n  2. 00:00:01  ux0:tai/storagemgr.skprx\n      *il file manca*\n')
        for e in ({},{'TUI':'1'}): s.go(0,'u'*3+'x'+'drlluo'+'lx',**e)
    def test_sd(s):
        def sec(oem=b'EXFAT   ',flags=0,sig=b'\x55\xaa',part=0): b=bytearray(512); b[3:11]=oem; b[106]=flags; b[450]=part; b[510:]=sig; return bytes(b)
        P=s.d+'/sd.bin'; go=lambda k,**e:s.go(0,'d'*4+'x'+'dd'+'x'+k+'o'+'l'+'x',**e)
        open(P,'wb').write(sec(flags=2)); go('o'); s.assertEqual(open(P,'rb').read(),sec(flags=2)); go('x'); s.assertEqual(open(P,'rb').read(),sec())
        for b in (sec(),sec(b'MSDOS5.0'),sec(b'\0'*8,part=7),bytes(512)): open(P,'wb').write(b); go('x'); s.assertEqual(open(P,'rb').read(),b)
        os.remove(P); go('x'); o=s.go(0,'d'*4+'x'+'ddd'+'xo'+'dx'+'o'+'l'+'x'); s.assertIn('USB 3 1\nUSB 3 0\nUSB 1 1',o)
        s.go(0,'d'*4+'x'+'xxx'+'dx'+'o'+'l'+'x'); s.assertIn('ux0=sd2vita',s.r('ur0:tai/zeppelin/settings.txt')); s.assertIn('ux0=3',s.go(0,'x'))
    def test_files(s):
        for e in ({},{'TUI':'1'}):
            shutil.rmtree(s.at('ux0:')); os.makedirs(s.at('ux0:/a/b')); os.makedirs(s.at('ux0:/z')); s.w('ux0:/a/b/t.txt','ciao\tè lungo\n'*300); s.w('ux0:/n.bin','a\0b'); F='d'*5+'x'+'x'
            os.makedirs(s.at('ur0:'),exist_ok=True)
            s.go(0,F+'x'+'x'+'x'+'rrddo'+'t'+'x'+'oo'[:0]+'o'*4+'lx',**e)
            # a into z: copy, then move
            s.go(0,F+'t'+'x'+'dx'+'s'+'oo'+'o'+'lx',**e); s.assertEqual(s.r('ux0:/z/a/b/t.txt'),s.r('ux0:/a/b/t.txt'))
            shutil.rmtree(s.at('ux0:/z/a')); s.go(0,F+'t'+'dx'+'dx'+'s'+'oo'+'o'+'lx',**e); s.assertTrue(os.path.exists(s.at('ux0:/z/a/b/t.txt'))); s.assertFalse(os.path.exists(s.at('ux0:/a')))
            # rename n.bin, new folder, delete z only when told
            s.go(0,F+'d'+'t'+'ddx'+'x>'+'oo'+'lx',**e); s.assertTrue(os.path.exists(s.at('ux0:/n.binq'))); s.go(0,F+'s'+'xrx>'+'oo'+'lx',**e); s.assertTrue(os.path.isdir(s.at('ux0:/qw')))
            s.go(0,F+'d'+'t'+'dddx'+'o'+'oo'+'lx',**e); s.assertTrue(os.path.exists(s.at('ux0:/z'))); s.go(0,F+'d'+'t'+'dddx'+'x'+'oo'+'lx',**e); s.assertFalse(os.path.exists(s.at('ux0:/z')))
    def test_what_the_vita_needs_cannot_be_deleted(s):
        s.w('ur0:/tai/henkaku.suprx','x'); s.w('ur0:/tai/zz.txt','x'); s.go(0,'d'*5+'x'+'dx'+'t'+'dddx'+'x'+'dd'+'t'+'dddx'+'d'+'t'+'dddx'+'x'+'ooo'+'lx'); s.assertFalse(os.path.exists(s.at('ur0:/tai/zz.txt'))); s.assertTrue(os.path.exists(s.at('ur0:/tai/henkaku.suprx')))
    def test_random(s):
        R=random.Random(5)
        for i in range(60):
            junk=''.join(R.choice(['*KERNEL\n','*','#','ur0:tai/','a.skprx\n','\r\n',' ','\0','= 5 ','> ','- 0 K ','ux0:'+'b'*R.randint(1,300)+'.suprx\n','DONE','M ','\xff']) for _ in range(R.randint(0,500)))
            s.w('ur0:tai/config.txt',junk); s.w('ur0:tai/zeppelin/boot.txt',junk if i%2 else LOG*40); s.w('ur0:tai/zeppelin/lang.txt',R.choice(['it','de','x',''])); s.w('ur0:tai/zeppelin/settings.txt',junk[:200] if i%2 else 'wait=0\ntext=off')
            s.go(R.randint(0,2),''.join(R.choice('ududlrxost<>') for _ in range(120)),**({'TUI':'1'} if i%3==0 else {}))
if __name__=='__main__': unittest.main()
