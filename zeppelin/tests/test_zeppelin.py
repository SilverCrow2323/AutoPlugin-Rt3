import os,re,random,subprocess,tempfile,unittest,shutil
H=os.path.dirname(os.path.abspath(__file__)); BIN='/tmp/zeppelin_host'
CFG="# mine\r\n*KERNEL\r\nur0:tai/taizeppelin.skprx\r\nur0:tai/nonpdrm.skprx\nux0:tai/storagemgr.skprx\n  # ur0:tai/old.skprx\n#a note\nur0:tai/vitabright.skprx\n\n*main\nur0:tai/henkaku.suprx\nur0:tai/quickmenuplus.suprx\n*ALL\nur0:tai/ModalVol.suprx"
LOG="ZEPPELIN 1\n> 1 K ur0:tai/nonpdrm.skprx\n= 1 40010A01 00000000\n> 2 K ux0:tai/storagemgr.skprx\n= 2 80010002 00000000\n"
# the first page opens on "go on"; these go down from there and open a row. OUT: from any row of it but the memory, go on
def H_(n,*more): return 'd'*n+'x'+''.join(more)
START,DIAG,PLUG,CONF,FILES,MEM,OPT,POWER=(H_(n) for n in range(1,9)); OUT='r'+'u'*8+'x'
FULL=CFG+'\n*NPXS10015\nur0:tai/henkaku.suprx\n*NPXS10016\nur0:tai/henkaku.suprx\n'
def setUpModule(): subprocess.run(['cc','-std=gnu11','-g','-Wall','-Wextra','-Wno-unused-parameter','-Wno-missing-field-initializers','-fsanitize=address,undefined','-fno-sanitize-recover','-o',BIN,H+'/host.c',H+'/../src/core.c',H+'/../src/check.c',H+'/../src/ui.c'],check=True)
class Pit(unittest.TestCase):
    def setUp(s):
        s.d=tempfile.mkdtemp(); s.addCleanup(shutil.rmtree,s.d,True)
        for x in ('ur0:tai/zeppelin','ux0:tai'): os.makedirs(s.at(x))
        s.w('ur0:tai/config.txt',CFG)
        for f in re.findall(r'ur0:tai/(\S+)',CFG): s.w('ur0:tai/'+f,'x')
    def at(s,p): return s.d+'/'+p.replace(':/',':').replace(':',':/',1)
    def w(s,p,t): open(s.at(p),'w',newline='').write(t)
    def r(s,p): return open(s.at(p),newline='').read()
    def go(s,why,keys='',**e):
        p=subprocess.run([BIN,s.d,str(why),keys],capture_output=True,text=True,errors='replace',env={**os.environ,**e}); s.assertEqual(p.returncode,0,p.stderr[-1500:]); return p.stdout
    def test_reads(s):
        s.w('ur0:tai/zeppelin/boot.txt',LOG+'> 3 K ur0:tai/vitabright.skprx\n'); o=s.go(-1); s.assertIn('prev n=3 done=0 bad=1 open=2',o); s.assertIn('cfg=7 first=1 after=3',o); s.assertIn('on=0',o)
        s.assertEqual(s.r('ur0:tai/zeppelin/boot.txt'),'ZEPPELIN 1\nD 28.12.2026 08:01:02\n'); s.assertIn('vitabright',s.r('ur0:tai/zeppelin/boot.1.txt'))
    def test_coldboot_is_not_a_fault(s):
        s.w('ur0:tai/zeppelin/boot.txt',LOG+'> 3 K ur0:tai/coldboot_reset.skprx\n'); s.assertIn('done=1 bad=1 open=-1',s.go(-1))
    def test_countdown_skips_the_culprit(s):
        s.w('ur0:tai/config.txt',FULL); s.w('ur0:tai/zeppelin/boot.txt',LOG+'> 3 K ur0:tai/vitabright.skprx\n'); o=s.go(1,'.'); s.assertIn('SKIP KERNEL ur0:tai/vitabright.skprx',o); s.assertEqual(o.count('SKIP'),1); s.assertEqual(s.r('ur0:tai/config.txt'),FULL)
    def test_loop(s):
        s.w('ur0:tai/zeppelin/boot.txt',LOG); s.w('ur0:tai/zeppelin/boot.1.txt',LOG); o=s.go(2,'.'); s.assertIn('mode=2',o); s.assertIn('LOAD KERNEL ux0:tai/storagemgr',o); s.assertIn('SKIP KERNEL ur0:tai/nonpdrm',o); s.assertIn('LOAD main ur0:tai/henkaku',o)
    def test_no_plugins_and_ux0(s):
        o=s.go(0,MEM+'xx'+'o'+'u'*5+'x'+'dd'+'x'); s.assertIn('ux0=2',o); s.assertIn('mode=1',o); s.assertEqual(o.count('SKIP'),6)
    def test_turn_off_and_on(s):
        L=PLUG+'x'
        o=s.go(0,L+'s'+'ds'+'ds'+'ox'+'o'+'o'+OUT); t=s.r('ur0:tai/config.txt')
        s.assertEqual(t,CFG.replace('ur0:tai/nonpdrm','#ur0:tai/nonpdrm').replace('ux0:tai/storagemgr','#ux0:tai/storagemgr').replace('  # ur0:tai/old','ur0:tai/old')); s.assertEqual(s.r('ur0:tai/zeppelin/config.bak'),CFG)
        s.assertIn('SKIP KERNEL ur0:tai/nonpdrm',o); s.assertFalse(os.path.exists(s.at('ur0:tai/config.txt.zep')))
        s.w('ur0:tai/config.txt',CFG); s.go(0,L+'s'+'ox'+'o'+OUT,NORENAME='1'); s.assertIn('#ur0:tai/nonpdrm',s.r('ur0:tai/config.txt'))
        s.w('ur0:tai/config.txt',CFG); s.go(0,L+'s'+'oo'+'o'+OUT); s.assertEqual(s.r('ur0:tai/config.txt'),CFG)
        # turned on: taiHEN has read the old file, so the restart is offered
        s.w('ur0:tai/config.txt',CFG); s.assertIn('gone=2',s.go(0,L+'dds'+'ox'+'x'))
    def test_order(s):
        L=PLUG+'x'
        for e in ({},{'TUI':'1'}):
            s.w('ur0:tai/config.txt',FULL); s.go(0,L+'ddd'+'tx'+'uuu'+'x'+'ox'+'o'+'o'+OUT,**e); t=s.r('ur0:tai/config.txt')      # vitabright to the top, notes and ends of line stay
            s.assertEqual(t,FULL.replace('ur0:tai/nonpdrm.skprx\nux0:tai/storagemgr.skprx\n  # ur0:tai/old.skprx\n#a note\nur0:tai/vitabright.skprx','ur0:tai/vitabright.skprx\nur0:tai/nonpdrm.skprx\nux0:tai/storagemgr.skprx\n#a note\n  # ur0:tai/old.skprx'))
        # never out of its section; the first with L, the last with R; a move and an off together
        s.w('ur0:tai/config.txt',FULL); s.go(0,L+'dddd'+'tx'+'uuuu'+'x'+'d'+'tx'+'dddddd'+'x'+'s'+'ox'+'o'+'o'+OUT); s.assertEqual(s.r('ur0:tai/config.txt'),FULL.replace('ur0:tai/henkaku.suprx\nur0:tai/quick','ur0:tai/henkaku.suprx\n#ur0:tai/quick'))
        s.w('ur0:tai/config.txt',FULL); s.go(0,L+'tx'+'>'+'x'+'ox'+'o'+'o'+OUT); s.assertIn('ur0:tai/vitabright.skprx\n#a note\nur0:tai/nonpdrm.skprx\n\n*main',s.r('ur0:tai/config.txt'))
    def test_turn_off_those_with_problems(s):
        log=LOG+'> 3 U ur0:tai/quickmenuplus.suprx\n'
        for e in ({},{'TUI':'1'}):
            s.w('ur0:tai/config.txt',CFG); s.w('ur0:tai/zeppelin/boot.txt',log); o=s.go(1,'d'*5+'x'+'dx'+'x'+'o'+OUT,**e); t=s.r('ur0:tai/config.txt')
            s.assertEqual(t,CFG.replace('ux0:tai/storagemgr','#ux0:tai/storagemgr').replace('ur0:tai/quickmenuplus','#ur0:tai/quickmenuplus')); s.assertEqual(o.count('SKIP'),2); s.assertEqual(s.r('ur0:tai/zeppelin/config.bak'),CFG)
        s.w('ur0:tai/config.txt',CFG); s.w('ur0:tai/zeppelin/boot.txt',log); s.go(1,'d'*5+'x'+'dx'+'o'+'o'+OUT); s.assertEqual(s.r('ur0:tai/config.txt'),CFG)

    # ---- diagnosis and repairs
    def test_repairs(s):
        BAD='\ufeffur0:tai/above.skprx\n'+FULL.replace('ur0:tai/vitabright.skprx\n','ur0:tai/vitabright.skprx   # bright\nur0:tai/nonpdrm.skprx\nur0:tai/wrong.suprx\nwhat is this\nur0:tai/gone.skprx\n').replace('*main\n','*main\nur0:tai/k.skprx\n*   \n*main\n').replace('*NPXS10016\nur0:tai/henkaku.suprx\n','')
        for f in ('above.skprx','wrong.suprx','k.skprx'): s.w('ur0:tai/'+f,'x')
        for e in ({},{'TUI':'1'}):
            s.w('ur0:tai/config.txt',BAD); s.go(0,'u'+'xx'+'o'+OUT,**e); t=s.r('ur0:tai/config.txt')
            for x in ('#ur0:tai/above','\nur0:tai/vitabright.skprx\n#ur0:tai/nonpdrm.skprx\n#ur0:tai/wrong.suprx\n#what is this\n#ur0:tai/gone.skprx','#ur0:tai/k.skprx\n#*','*NPXS10016\nur0:tai/henkaku.suprx'): s.assertIn(x,t)
            s.assertNotIn('\ufeff',t); s.assertTrue(s.r('ur0:tai/zeppelin/config.bak').startswith('\ufeff')); s.assertIn('gone.skprx',s.r('ur0:tai/zeppelin/repairs.txt'))
            s.w('ur0:tai/config.txt',t); s.go(0,DIAG+'x'+'o'+OUT); s.assertEqual(s.r('ur0:tai/config.txt'),t)        # nothing left, and it does not touch it again
    def test_order_of_the_authors(s):
        c=FULL.replace('ur0:tai/taizeppelin.skprx\r\n','').replace('ur0:tai/vitabright.skprx\n','ur0:tai/BootMenu.skprx\nur0:tai/gamesd.skprx\nur0:tai/ds3ext.skprx\nur0:tai/ds3.skprx\nur0:tai/taizeppelin.skprx\n').replace('*NPXS10015\n','*NPXS10015\nur0:tai/yamt.suprx\n')
        for f in ('BootMenu.skprx','gamesd.skprx','ds3ext.skprx','ds3.skprx','yamt.suprx'): s.w('ur0:tai/'+f,'x')
        s.w('ur0:tai/config.txt',c); s.go(0,'u'+'xx'+'o'+OUT); t=s.r('ur0:tai/config.txt')
        s.assertTrue(t.split('*KERNEL')[1].lstrip().startswith('ur0:tai/taizeppelin.skprx'),t); s.assertIn('ur0:tai/gamesd.skprx\nur0:tai/BootMenu.skprx\nur0:tai/ds3.skprx\nur0:tai/ds3ext.skprx',t); s.assertIn('ur0:tai/henkaku.suprx\nur0:tai/yamt.suprx',t)
        s.assertEqual(sorted(t.split()),sorted(c.split()))
    def test_by_itself(s):
        stuck=LOG+'> 3 K ur0:tai/vitabright.skprx\n'; Z='ur0:tai/zeppelin/'
        c=FULL.replace('*ALL','ur0:tai/quickmenuplus.suprx\n*ALL')
        s.w('ur0:tai/config.txt',c); s.w(Z+'boot.txt',stuck); o=s.go(1,'.'); t=s.r('ur0:tai/config.txt'); s.assertIn('SKIP KERNEL ur0:tai/vitabright',o); s.assertIn('\nur0:tai/vitabright',t); s.assertIn('\n#ur0:tai/quickmenuplus',t)     # once: only left out; the double line goes
        s.w(Z+'boot.txt',stuck); o=s.go(1,'.'); s.assertIn('\n#ur0:tai/vitabright',s.r('ur0:tai/config.txt')); s.assertIn('vitabright',s.r(Z+'repairs.txt')); s.assertIn('SKIP KERNEL ur0:tai/vitabright',o)
        s.w('ur0:tai/config.txt',c); s.w(Z+'boot.txt',stuck); s.w(Z+'settings.txt','fix=off\n'); s.go(1,'.'); s.assertEqual(s.r('ur0:tai/config.txt'),c)
        # the driver of the memories is never turned off by itself
        os.remove(s.at(Z+'settings.txt')); m='> 1 K ux0:tai/storagemgr.skprx\n'
        for i in range(3): s.w('ur0:tai/config.txt',FULL); s.w(Z+'boot.txt',m); s.go(1,'.')
        s.assertEqual(s.r('ur0:tai/config.txt'),FULL)
    def test_one_by_one(s):
        s.w('ur0:tai/config.txt',FULL.replace('ur0:tai/vitabright','ur0:tai/gone1.skprx\nur0:tai/gone2.skprx\nur0:tai/vitabright')); s.go(0,DIAG+'x'+'d'+'x'+'o'+'o'+OUT); t=s.r('ur0:tai/config.txt'); s.assertIn('\nur0:tai/gone1.skprx\n#ur0:tai/gone2',t)
    def test_copies(s):
        Z='ur0:tai/zeppelin/'; s.w('ur0:tai/config.txt',FULL); s.go(-1,GOOD='1'); 
        o=s.go(0,'x',GOOD='1'); s.assertEqual(s.r(Z+'config.good'),FULL)
        s.go(0,PLUG+'x'+'s'+'ox'+'o'+'o'+OUT,GOOD='1'); off=s.r('ur0:tai/config.txt'); s.assertIn('#ur0:tai/nonpdrm',off); 
        s.w(Z+'config.good',FULL); G=CONF+'ddd'
        s.go(0,G+'x'+'x'+'o'+'o'+OUT); s.assertEqual(s.r('ur0:tai/config.txt'),FULL); s.assertEqual(s.r(Z+'config.bak'),off)
        s.go(0,CONF+'dddd'+'x'+'x'+'o'+'o'+OUT); s.assertEqual(s.r('ur0:tai/config.txt'),off); s.assertEqual(s.r(Z+'config.bak'),FULL)
        os.remove(s.at(Z+'config.good')); s.go(0,G+'x'+'o'+OUT); s.assertEqual(s.r('ur0:tai/config.txt'),off)
        s.go(0,'dx'+'dx',GOOD='1'); s.assertFalse(os.path.exists(s.at(Z+'config.good')))       # a start without plugins proves nothing

    # ---- the editor
    def test_edit_config(s):
        for e in ({},{'TUI':'1'}):
            s.w('ur0:tai/config.txt',FULL); s.go(0,'s'+'d'*7+'s'+'o'+'x'+'o'+OUT,**e); s.assertEqual(s.r('ur0:tai/config.txt'),FULL.replace('ur0:tai/vitabright','#ur0:tai/vitabright'))
            # a letter more in the name, a line below, a line away, a line moved
            s.w('ur0:tai/config.txt',FULL); s.go(0,'s'+'ddd'+'x'+'x>'+'o'+'x'+'o'+OUT,**e); s.assertIn('ur0:tai/nonpdrm.skprxq\n',s.r('ur0:tai/config.txt'))
            s.w('ur0:tai/config.txt',FULL); s.go(0,'s'+'ddd'+'tx'+'x>'+'o'+'x'+'o'+OUT,**e); s.assertIn('ur0:tai/nonpdrm.skprx\nur0:tai/q\nux0:',s.r('ur0:tai/config.txt'))
            s.w('ur0:tai/config.txt',FULL); s.go(0,'s'+'ddd'+'tddx'+'x'+'o'+'x'+'o'+OUT,**e); s.assertEqual(s.r('ur0:tai/config.txt'),FULL.replace('ur0:tai/nonpdrm.skprx\n',''))
            s.w('ur0:tai/config.txt',FULL); s.go(0,'s'+'ddd'+'tdx'+'d'+'x'+'tdddx'+'o'+'o'+OUT,**e); s.assertIn('ux0:tai/storagemgr.skprx\nur0:tai/nonpdrm.skprx\n',s.r('ur0:tai/config.txt'))
            s.w('ur0:tai/config.txt',FULL); s.go(0,'s'+'ddd'+'s'+'o'+'dx'+OUT,**e); s.assertEqual(s.r('ur0:tai/config.txt'),FULL)
        # the cursor: one to the left, and the letter goes in before the last
        s.w('ur0:tai/config.txt',FULL); s.go(0,'s'+'ddd'+'x'+'ddd'+'ll'+'x'+'uuu'+'rr'+'x'+'>'+'o'+'x'+'o'+OUT); s.assertIn('ur0:tai/nonpdrm.skprqx\n',s.r('ur0:tai/config.txt'))
    def test_edit_boot_config(s):
        B='ur0:tai/boot_config.txt'; boot='- load\tur0:tai/bootmenu.skprx\n# system\n- load\tos0:kd/bootimage.skprx\n- load\tur0:tai/taihen.skprx\n- load\tur0:tai/henkaku.skprx\n'; s.w('ur0:tai/bootmenu.skprx','x')
        for e in ({},{'TUI':'1'}):
            s.w(B,boot); s.go(0,'t'+'s'+'o'+'x'+'x'+'o'+OUT,**e); s.assertEqual(s.r(B),'#'+boot); s.assertEqual(s.r('ur0:tai/zeppelin/boot_config.bak'),boot); s.assertEqual(s.r(B+'.original'),boot)
            s.go(0,CONF+'ddddd'+'x'+'x'+'o'+'o'+OUT,**e); s.assertEqual(s.r(B),boot)
            for k in ('dds','ddx','dddtddo'): s.go(0,'t'+k+'o'+OUT,**e); s.assertEqual(s.r(B),boot)          # the lines of the system
            s.go(0,'t'+'tx'+'x>'+'o'+OUT,**e); s.assertEqual(s.r(B),boot)                                    # ur0:tai/q is not a plugin
        s.w(B,boot.replace('bootmenu','nothere')); s.w('ur0:tai/config.txt',FULL); s.go(0,DIAG+'x'+'x'+'o'+'o'+OUT); s.assertEqual(s.r(B),'#'+boot.replace('bootmenu','nothere'))
    def test_edit_any_text(s):
        shutil.rmtree(s.at('ux0:/tai'),True); s.w('ux0:/n.txt','one\ntwo'); F=FILES+'x'; s.go(0,F+'t'+'ddddx'+'d'+'s'+'o'+'x'+'oo'+OUT); s.assertEqual(s.r('ux0:/n.txt'),'one\n#two'); s.assertEqual(s.r('ur0:tai/zeppelin/edited.bak'),'one\ntwo')
        s.w('ux0:/n.txt','x'*70000); s.go(0,F+'t'+'ddddx'+'s'+'o'+'oo'+OUT); s.assertEqual(s.r('ux0:/n.txt'),'x'*70000)
    def test_a_plugin_from_a_folder(s):
        os.makedirs(s.at('ux0:/'),exist_ok=True); s.w('ux0:/a.skprx','x'); s.w('ux0:/b.suprx','x'); s.w('ur0:tai/config.txt',FULL); F=FILES+'x'
        shutil.rmtree(s.at('ux0:/tai'),True)
        s.go(0,F+'t'+'ddddx'+'d'+'t'+'ddddx'+'dx'+'oo'+OUT); t=s.r('ur0:tai/config.txt'); s.assertIn('ur0:tai/vitabright.skprx\nux0:a.skprx\n\n*main',t); s.assertIn('ur0:tai/ModalVol.suprx\nux0:b.suprx\n*NPXS',t)

    # ---- the hunt
    def test_hunt(s):
        P=['p%d.skprx'%i for i in range(9)]; c='*KERNEL\nur0:tai/taizeppelin.skprx\nux0:tai/storagemgr.skprx\n'+''.join('ur0:tai/%s\n'%x for x in P)+'*main\nur0:tai/henkaku.suprx\n*NPXS10015\nur0:tai/henkaku.suprx\n*NPXS10016\nur0:tai/henkaku.suprx\n'
        for x in P: s.w('ur0:tai/'+x,'x')
        for guilty in P:
            s.w('ur0:tai/config.txt',c); s.w('ur0:tai/zeppelin/boot.txt','ZEPPELIN 1\nDONE\n'); o=s.go(0,START+'ddd'+'x'+'x')
            for turn in range(6):
                s.assertIn('LOAD KERNEL ux0:tai/storagemgr',o); bad='LOAD KERNEL ur0:tai/'+guilty in o
                if not os.path.exists(s.at('ur0:tai/zeppelin/hunt.txt')): break
                s.w('ur0:tai/zeppelin/boot.txt','ZEPPELIN 1\nDONE\n'); o=s.go(5,('dx' if bad else 'x')+'x'+'x')
            t=s.r('ur0:tai/config.txt'); s.assertEqual(t,c.replace('ur0:tai/'+guilty,'#ur0:tai/'+guilty)); s.assertLess(turn,6)

    # ---- why, and what AutoPlugin knows
    def why(s,config,log,**e):
        s.w('ur0:tai/config.txt',config); s.w('ur0:tai/zeppelin/boot.txt',log); s.w('ur0:tai/zeppelin/lang.txt','it'); return s.go(-1,WHY='1',**e)
    def test_why(s):
        K='KNOW 1 it\nP\tds3ext.skprx\tds3ext\t\t0\tds3.skprx\tKERNEL\tTesto\nP\told.skprx\tOld\t3.60 3.68\t1\t\tKERNEL\tVecchio\nC\told.skprx\tvitabright.skprx\t0\tForse.\nC\tnonpdrm.skprx\told.skprx\t1\tSi pestano i piedi\nO\ta\tKERNEL\tvitabright.skprx\tnonpdrm.skprx\t\n'
        s.w('ur0:tai/zeppelin/know.txt',K); s.w('ur0:tai/ds3ext.skprx','x'); s.w('ur0:tai/old.skprx','x')
        c=FULL.replace('  # ur0:tai/old','ur0:tai/ds3ext.skprx\nur0:tai/old'); L='ZEPPELIN 1\n> 1 K ux0:tai/storagemgr.skprx\n= 1 80010002 00000000\n> 2 K ur0:tai/ds3ext.skprx\n= 2 8002D003 00000000\n> 3 K ur0:tai/old.skprx\n= 3 00000001 00000002\nDONE\n'
        o=s.why(c,L); s.assertIn('È su ux0:, e in quel momento',o); s.assertIn('senza ds3.skprx, che non è acceso',o); s.assertIn('firmware 3.60 3.68',o); s.assertIn("PlayStation TV",o); s.assertIn("d'accordo con nonpdrm.skprx, che è acceso anche lui. Si pestano i piedi.",o); s.assertNotIn('Forse.',o); s.assertIn('Deve stare sopra nonpdrm.skprx',o)
        # new since the last good start; a start that stayed still
        s.w('ur0:tai/zeppelin/know.txt','KNOW 1 it\n'); s.w('ur0:tai/zeppelin/config.good',c.replace('ur0:tai/old.skprx\n','')); o=s.why(c,L.split('> 3')[0].split('> 1')[0]+'> 9 K ur0:tai/old.skprx\n'); s.assertIn("È nuovo: nell'ultima config.txt",o)
        o=s.why(c,'ZEPPELIN 1\nSTILL\nDONE\n'); s.assertIn('ur0:tai/old.skprx (KERNEL): può essere questo',o); s.assertNotIn('quickmenuplus.suprx (main)',o)
        s.w('ur0:tai/zeppelin/config.good',c); o=s.why(c,'ZEPPELIN 1\nSTILL\nDONE\n'); s.assertIn('ur0:tai/quickmenuplus.suprx (main): può essere questo',o)
        # without anything known there is always an answer
        s.w('ur0:tai/zeppelin/know.txt','junk\tP\n\tC\n'*50); o=s.why(c,L+'> 7 K ur0:tai/vitabright.skprx\n= 7 80020001 00000000\n'); s.assertIn('non conosco una causa',o); s.assertIn('kubridge o ioplus',o); s.assertIn('si è fermato da solo',o)

    def test_ux0_config_first(s):
        s.w('ux0:tai/config.txt','*KERNEL\nur0:tai/x.skprx\nur0:tai/taizeppelin.skprx\n'); s.assertIn('cfg=1 first=0 after=0',s.go(-1))
    def test_power(s): s.assertIn('gone=2',s.go(0,POWER+'x')); s.assertIn('gone=1',s.go(0,POWER+'dxx')); s.assertIn('gone=1',s.go(0,POWER+'uxx',TUI='1'))
    def test_options(s):
        S='ur0:tai/zeppelin/settings.txt'; s.assertIn('which=1',s.go(-1,HELD='64')); s.assertIn('which=2',s.go(-1,HELD='576')); s.assertIn('which=0',s.go(-1,HELD='512'))
        s.w(S,'graphic=off\r\ntext=r+up\nux0=sd2vita\nwait=30\n'); s.assertIn('which=0',s.go(-1,HELD='64')); o=s.go(-1,HELD=str(512|1)); s.assertIn('which=2',o); s.assertIn('ux0=3',o)
        s.w(S,'graphic=off\ntext=off\n'); s.assertIn('which=1',s.go(-1,HELD='64'))  # never both
        s.w(S,'graphic=x\ntext=\nwait=999999\njunk\n=\n'); s.assertIn('which=1',s.go(-1,HELD='64')); os.remove(s.at(S))
        s.go(0,OPT+'r'+'d'+'l'*2+'dx'+'o'+OUT); t=s.r(S); s.assertIn('graphic=triangle',t); s.assertRegex(t,'text=(off|r|start)'); s.assertIn('wait=30',t); s.assertIn('fix=on',t)
        s.go(0,OPT+'d'+'l'*40+'o'+OUT); t=s.r(S); s.assertFalse('graphic=off' in t and 'text=off' in t)
        s.go(0,OPT+'dddx'+'o'+OUT); s.assertIn('fix=off',s.r(S))
    def test_core_stays(s):
        o=s.go(0,PLUG+'x'+'dddd'+'s'+'x'+'x'+'x'+'o'+'o'+OUT); s.assertEqual(s.r('ur0:tai/config.txt'),CFG); s.assertIn('LOAD main ur0:tai/henkaku.suprx',o)
    def test_conflicts(s):
        c=FULL.replace('ur0:tai/nonpdrm.skprx\n','ur0:tai/nonpdrm.skprx\nur0:tai/0syscall6.skprx\nur0:tai/reF00D.skprx\nur0:tai/nonpdrm.skprx\n')
        for f in ('0syscall6.skprx','reF00D.skprx'): s.w('ur0:tai/'+f,'x')
        for e in ({},{'TUI':'1'}):
            s.w('ur0:tai/config.txt',c); s.go(0,DIAG+'ddx'+'x'+'xdx'+'o'+OUT,**e); t=s.r('ur0:tai/config.txt'); s.assertEqual(t.count('#ur0:tai/nonpdrm'),1); s.assertIn('\nur0:tai/0syscall6.skprx\n#ur0:tai/reF00D.skprx',t)
    def test_report(s):
        s.w('ur0:tai/zeppelin/boot.txt','ZEPPELIN 1\nD 27.12.2026 23:59:59\nT 23:59:59\n> 1 K ur0:tai/nonpdrm.skprx\n= 1 40010A01 00000000\nT 00:00:01\n> 2 K ux0:tai/storagemgr.skprx\n= 2 80010002 00000000\n'); s.w('ur0:tai/zeppelin/lang.txt','it'); s.go(-1,REPORT='1')
        s.assertEqual(s.r('ur0:tai/zeppelin/frontbericht.txt'),'TAI ZEPPELIN FRONTBERICHT\n27.12.2026 23:59:59\n\n  1. 23:59:59  ur0:tai/nonpdrm.skprx\n  2. 00:00:01  ux0:tai/storagemgr.skprx\n      *il file manca*\n')
        for e in ({},{'TUI':'1'}): s.go(0,DIAG+'dddx'+'drlluo'+'o'+OUT,**e)
    def test_sd(s):
        def sec(oem=b'EXFAT   ',flags=0,sig=b'\x55\xaa',part=0): b=bytearray(512); b[3:11]=oem; b[106]=flags; b[450]=part; b[510:]=sig; return bytes(b)
        P=s.d+'/sd.bin'; BACK='o'+'u'*6+'x'; go=lambda k,**e:s.go(0,MEM+'dd'+'x'+k+BACK,**e)
        open(P,'wb').write(sec(flags=2)); go('o'); s.assertEqual(open(P,'rb').read(),sec(flags=2)); go('x'); s.assertEqual(open(P,'rb').read(),sec())
        for b in (sec(),sec(b'MSDOS5.0'),sec(b'\0'*8,part=7),bytes(512)): open(P,'wb').write(b); go('x'); s.assertEqual(open(P,'rb').read(),b)
        os.remove(P); go('x'); o=s.go(0,MEM+'ddd'+'xo'+'dx'+BACK); s.assertIn('USB 3 1\nUSB 3 0\nUSB 1 1',o)
        s.go(0,MEM+'xxx'+'dx'+BACK); s.assertIn('ux0=sd2vita',s.r('ur0:tai/zeppelin/settings.txt')); s.assertIn('ux0=3',s.go(0,'x'))
    def test_files(s):
        for e in ({},{'TUI':'1'}):
            shutil.rmtree(s.at('ux0:')); os.makedirs(s.at('ux0:/a/b')); os.makedirs(s.at('ux0:/z')); s.w('ux0:/a/b/t.txt','ciao\tè lungo\n'*300); s.w('ux0:/n.bin','a\0b'); F=FILES+'x'
            os.makedirs(s.at('ur0:'),exist_ok=True)
            s.go(0,F+'x'+'x'+'x'+'rrddo'+'t'+'x'+'oo'[:0]+'o'*4+OUT,**e)
            # a into z: copy, then move
            s.go(0,F+'t'+'x'+'dx'+'s'+'oo'+'o'+OUT,**e); s.assertEqual(s.r('ux0:/z/a/b/t.txt'),s.r('ux0:/a/b/t.txt'))
            shutil.rmtree(s.at('ux0:/z/a')); s.go(0,F+'t'+'dx'+'dx'+'s'+'oo'+'o'+OUT,**e); s.assertTrue(os.path.exists(s.at('ux0:/z/a/b/t.txt'))); s.assertFalse(os.path.exists(s.at('ux0:/a')))
            # rename n.bin, new folder, delete z only when told
            s.go(0,F+'d'+'t'+'ddx'+'x>'+'oo'+OUT,**e); s.assertTrue(os.path.exists(s.at('ux0:/n.binq'))); s.go(0,F+'s'+'xrx>'+'oo'+OUT,**e); s.assertTrue(os.path.isdir(s.at('ux0:/qw')))
            s.go(0,F+'d'+'t'+'dddx'+'o'+'oo'+OUT,**e); s.assertTrue(os.path.exists(s.at('ux0:/z'))); s.go(0,F+'d'+'t'+'dddx'+'x'+'oo'+OUT,**e); s.assertFalse(os.path.exists(s.at('ux0:/z')))
    def test_what_the_vita_needs_cannot_be_deleted(s):
        for f in os.listdir(s.at('ur0:/tai')):
            if f.endswith('prx'): os.remove(s.at('ur0:/tai/'+f))
        s.w('ur0:/tai/henkaku.suprx','x'); s.w('ur0:/tai/zz.txt','x'); s.go(0,FILES+'dx'+'t'+'dddx'+'x'+'dd'+'t'+'dddx'+'d'+'t'+'dddx'+'x'+'ooo'+OUT); s.assertFalse(os.path.exists(s.at('ur0:/tai/zz.txt'))); s.assertTrue(os.path.exists(s.at('ur0:/tai/henkaku.suprx')))
    def test_random(s):
        R=random.Random(int(os.environ.get('SEED','5')))
        for i in range(200):
            junk=''.join(R.choice(['*KERNEL\n','*','#','ur0:tai/','a.skprx\n','\r\n',' ','\0','= 5 ','> ','- 0 K ','ux0:'+'b'*R.randint(1,300)+'.suprx\n','DONE','M ','\xff']) for _ in range(R.randint(0,500)))
            s.w('ur0:tai/config.txt',junk); s.w('ur0:tai/zeppelin/boot.txt',junk if i%2 else LOG*40); s.w('ur0:tai/zeppelin/lang.txt',R.choice(['it','de','x',''])); s.w('ur0:tai/boot_config.txt',junk); s.w('ur0:tai/zeppelin/config.good',junk); s.w('ur0:tai/zeppelin/know.txt','K'+junk+'\nP\ta.skprx\n\tC\ta\tb\t1\nC\t\t\t\t\nO\tf\tKERNEL\ta.skprx\t\t\t\n'); s.w('ur0:tai/zeppelin/settings.txt',junk[:200] if i%2 else 'wait=0\ntext=off')
            s.go(R.choice([0,1,2,3,4,0,1]+[5]*(i%9==0)),''.join(R.choice('ududlrxost<>') for _ in range(220)),**({'TUI':'1'} if i%3==0 else {'NOMEM':'1'} if i%7==1 else {}))
if __name__=='__main__': unittest.main()
