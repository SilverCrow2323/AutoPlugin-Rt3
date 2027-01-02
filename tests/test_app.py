import tempfile
"""Whole app on a fake Vita: every plugin of the catalogue is installed and removed."""
import json,os,re,subprocess,sys,unittest,zipfile
from vita_ui import App,SRC
import taihen_real as real
ROOT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')
BASE="*KERNEL\nur0:tai/mine.skprx\n#ur0:tai/off.skprx\n\n*main\nur0:tai/henkaku.suprx\n\n*NPXS10015\nur0:tai/henkaku.suprx\nur0:tai/yamt.suprx\n\n*NPXS10016\nur0:tai/henkaku.suprx\n\n*ALL\nur0:tai/other.suprx\n"
GAMES=[('PCSB00245','Persona 4 Golden'),('PCSA00011','Gravity Rush')]
MARK=re.compile(r'\*!(AKRK00005|PSPEMUCFW)\n\n')
class Base(unittest.TestCase):
    def app(self,cfg=BASE,**k): v=App(cfg,games=GAMES,**k); self.addCleanup(v.close); return v
    def cfg(self,v):
        # what the app writes has to be good for the real taiHEN, and to load what the app says
        v.lua.execute('tai.sync()'); c=v.read('ur0:tai/config.txt'); self.assertTrue(real.valid(c),c)
        self.assertEqual([x.lower() for x in real.loads(c,'KERNEL')],[x.path for x in v.g.tai.gameid['KERNEL'].prx.values()]); return c
    def rec(self,v,key): return next(r for r in v.g.plugins.values() if r.KEY=='INSTALLP_DESC_'+key)
    def add(self,v,key,**o): return v.g.plugins_installation(self.rec(v,key),v.lua.table_from(dict(quiet=True,**o)))
    def linux(self,v,key):
        # what BootMenu starts, already in its place
        for f in ('ur0:tai/boot_config.txt',*('ux0:linux/'+x for x in ('payload.bin','zImage','vita.dtb','vita1000.dtb'))):
            if key.endswith('_BOOTMENU'): v.write(f,'x')
            elif os.path.exists(v.path(f)): os.remove(v.path(f))
class Every(Base):
    def test_install_and_remove_every_plugin(self):
        n=0
        for r0 in [(r.KEY,r.hw,r.fw and r.fw[1]) for r in self.app().g.plugins.values() if not r.REMOVE and r.path!='adrenaline_kernel.skprx']:
            key,hw,fw=r0
            if n%40==0: v=self.app()
            n+=1
            with self.subTest(key):
                self.linux(v,key)
                v.lua.execute(f'MODEL="{hw or ("Vita Slim" if "LCDSPACE" in key else "Vita Fat")}" __VERSION="{fw or "3.65"}"')
                base=BASE.replace('ur0:tai/yamt.suprx\n','') if 'VMASSS' in key else BASE
                v.write('ur0:tai/config.txt',base); v.lua.execute('tai.load()'); v.msgs.clear(); v.log.clear()
                rec=next(r for r in v.g.plugins.values() if r.KEY==key)
                for need in filter(None,[rec.requires,'QuickMenuReborn.suprx' if rec.qm_required else None]): (v.lua.execute(f'tai.put("KERNEL","ur0:tai/{need}")'),v.write('ur0:tai/'+need,'SCE\0'))
                before=self.cfg(v)
                self.assertTrue(v.g.plugins_installation(rec,v.lua.table_from(dict(quiet=True,app=False,section='PCSB00245'))),v.msgs)
                self.assertEqual(v.log,[]); after=self.cfg(v)
                for sec in ('main','NPXS10015'): self.assertEqual(sorted(x.lower() for x in real.loads(after,sec) if x not in real.loads(after,'ALL')),sorted(x.path for x in v.g.tai.gameid[sec].prx.values() if x.path not in [y.lower() for y in real.loads(after,'ALL')]))
                self.assertNotIn('*?',after); self.assertIn('#ur0:tai/off.skprx',after)
                for line in after.split('\n'):
                    if line.startswith('ur0:') and not re.search('mine|other|henkaku|yamt',line) and line not in before: self.assertTrue(os.path.isfile(v.path(line)),line)
                self.assertEqual(v.g.plugin_state(rec),'on')
                yamt=after.split('*NPXS10015')[1].split('*')[0].split(); self.assertEqual(yamt[-1],'ur0:tai/yamt.suprx') if base==BASE else None
                self.assertTrue(v.g.plugin_uninstall_record(rec)); self.assertEqual(v.g.plugin_state(rec),'off')
                left=MARK.sub('',self.cfg(v))
                for x in list(rec.needs.values() if rec.needs else [])+(['QuickMenuReborn.suprx'] if rec.path=='QuickMenuReborn.suprx' else []): left=left.replace(f'ur0:tai/{x}\n','')
                self.assertEqual(left.rstrip(),before.rstrip())
        self.assertGreater(n,200)
class Standard(Base):
    def files(self): return dict(re.findall(r'\["(.+?)"\] = (\d+)',open(ROOT+'/AUTOPLUG2/plugins/files.lua').read()))
    def test_every_plugin_comes_from_the_repository(self):
        F=self.files(); n=0
        for r0 in [(r.KEY,r.hw,r.fw and r.fw[1]) for r in self.app().g.plugins.values() if not r.REMOVE and r.path!='adrenaline_kernel.skprx']:
            key,hw,fw=r0
            if n%40==0: v=self.app(standard=True)
            n+=1
            with self.subTest(key):
                self.linux(v,key)
                v.lua.execute(f'MODEL="{hw or ("Vita Slim" if "LCDSPACE" in key else "Vita Fat")}" __VERSION="{fw or "3.65"}"'); v.write('ur0:tai/config.txt',BASE.replace('ur0:tai/yamt.suprx\n','') if 'VMASSS' in key else BASE); v.lua.execute('tai.load()'); v.msgs.clear(); v.log.clear(); v.http.clear()
                rec=next(r for r in v.g.plugins.values() if r.KEY==key)
                for need in filter(None,[rec.requires,'QuickMenuReborn.suprx' if rec.qm_required else None]): (v.lua.execute(f'tai.put("KERNEL","ur0:tai/{need}")'),v.write('ur0:tai/'+need,'SCE\0'))
                self.assertTrue(v.g.plugins_installation(rec,v.lua.table_from(dict(quiet=True,app=True,section='PCSB00245'))),v.msgs); self.assertEqual(v.log,[])
                other=[u for u in v.http if 'AutoPlugin-Rt3' not in u and not u.endswith('.vpk') and '/latest' not in u and 'README' not in u and 'patchlist' not in u]
                if other: self.assertFalse([u for u in other if os.path.basename(u) in [os.path.basename(x) for x in F]],other)
    def test_psp_and_bootanim(self):
        v=self.app(standard=True)
        for o in list(v.g.psp_catalog.values()):
            with self.subTest(o.file): self.assertTrue(v.g.psp_install(1,o),v.msgs); self.assertEqual(v.log,[])
        v.write('ur0:tai/boot_config.txt','load\tos0:x\n'); self.assertTrue(v.g.anim_enable('resources/bootanim/Falo.rcf'),v.msgs); self.assertEqual(os.path.getsize(v.path('ur0:tai/boot.rcf')),int(self.files()['bootanim/Falo.rcf']))
    def test_psp_plugins_of_more_parts(self):
        v=self.app(standard=True,lang='ITALIAN'); by={o.file:o for o in v.g.psp_catalog.values()}; D='ux0:pspemu/seplugins/'; R=lambda f:v.read(D+f)
        self.assertTrue(v.g.psp_install('ux0:',by['category_lite.prx'])); self.assertTrue(v.g.psp_install('ux0:',by['xmbih.prx']),v.msgs); self.assertTrue(v.g.psp_install('ux0:',by['category_lite_xmbih.prx']),v.msgs)
        t=R('vsh.txt').lower(); self.assertIn('ms0:/seplugins/xmbih/xmbih.prx 1',t); self.assertIn('ms0:/seplugins/categories_lite/category_lite_xmbih.prx 1',t); self.assertNotIn('/category_lite.prx',t); self.assertTrue(os.path.exists(v.path(D+'xmbih/xmbih_it.txt'))); self.assertTrue(os.path.exists(v.path(D+'xmbih/xmbih.ini')))
        self.assertTrue(v.g.psp_install('ux0:',by['langPatch.prx'])); self.assertEqual(R('language.txt'),'5'); v.write(D+'language.txt','2'); v.g.psp_install('ux0:',by['langPatch.prx']); self.assertEqual(R('language.txt'),'2')
        v.lua.execute('__VERSION="3.65"'); i=by['pspnet_inet_kermit_redirect.prx']; self.assertTrue(v.g.psp_install('ux0:',i),v.msgs); self.assertIn('pspemu_inet_multithread.suprx',self.cfg(v)); self.assertIn('kermit_redirect.prx 1',R('game.txt')); v.g.psp_remove('ux0:',i); self.assertNotIn('pspemu_inet_multithread',self.cfg(v)); self.assertNotIn('kermit',R('game.txt'))
        v.lua.execute('__VERSION="3.68"'); self.assertFalse(v.g.psp_install('ux0:',i)); self.assertNotIn('kermit',R('game.txt'))
    def test_app_window(self):
        import re as R
        v=self.app(); v.lua.execute('INI["LOOK/lab"]="1" SEEN={} local p=screen.print screen.print=function(x,y,t,...) SEEN[tostring(t)]=true return p(x,y,t,...) end LAUNCHED=nil game.launch=function(i) LAUNCHED=i end GOT={} app_get=function(a) GOT[#GOT+1]=a.name INSTALLED[a.id]=true end local e,d=game.exists,game.delete game.exists=function(i) return INSTALLED[i]==true or e(i) end game.delete=function(i) INSTALLED[i]=nil end')
        a=next(x for x in v.g.apps.values() if x.id=='VNSF00001'); self.assertGreater(v.g.app_shots['radi7777_VitaNetView'],1); raw='https://raw.githubusercontent.com/SilverCrow2323/AutoPlugin-Rt3/master/plugins/shots/radi7777_VitaNetView_'
        for i in (1,2): v.answers[raw+f'{i}.jpg']=open(ROOT+f'/plugins/shots/radi7777_VitaNetView_{i}.jpg','rb').read()
        v.answers['https://api.github.com/repos/radi7777/VitaNetView/releases/latest']=b'[{"tag_name":"v0.7","prerelease":false,"published_at":"2027-01-01T00:00:00Z","assets":[{"name":"VitaNetView.vpk","size":9,"browser_download_url":"https://github.com/radi7777/VitaNetView/releases/download/v0.7/VitaNetView.vpk"}]}]'
        v.g.A=a; W='app_card(A,{x=20,y=92,w=300,h=108,paint=ui.back})'; v.play(W,['','','','right','','','square','','square','accept','','up','accept','','cancel'])
        self.assertIn(raw+'1.jpg',v.http); self.assertIn(raw+'2.jpg',v.http); self.assertTrue(v.g.SEEN['v0.7']); self.assertEqual(list(v.g.GOT.values()),['VitaNetView']); self.assertEqual(v.g.LAUNCHED,'VNSF00001')
        v.play(W,['','','','down','down','accept','','cancel']); self.assertFalse(v.g.game.exists('VNSF00001'))
        n=len(v.http); v.play(W,['','','','cancel']); self.assertEqual(len(v.http),n)  # kept, not asked again
        for k,c in v.g.app_shots.items():
            for i in range(1,c+1): self.assertTrue(os.path.exists(f'{ROOT}/plugins/shots/{k}_{i}.jpg'))
    def test_a_package_with_another_name(self):
        v=self.app(); f=v.lua.eval('function(want,...) local r={files={}} for _,n in ipairs{...} do r.files[#r.files+1]={name=n} end local x=app_file({latest=want,url="x/"..want},r) return x and x.name end')
        self.assertEqual(f('vitals-psv-app.vpk','ps3-vitals-app.pkg','psv-vitals-app.vpk'),'psv-vitals-app.vpk'); self.assertIsNone(f('a.vpk','b.vpk','c.vpk')); self.assertEqual(f('a-1.0.vpk','b.vpk','a-1.2.vpk'),'a-1.2.vpk')
    def test_nothing_is_there_twice(self):
        v=self.app()
        for l in (v.g.plugins,v.g.psp_catalog):
            k=[o.KEY for o in l.values() if o.KEY]; self.assertEqual([x for x in set(k) if k.count(x)>1],[])
    def previews(self,**k):
        """The app with pictures made of pixels, and sounds that remember what they played."""
        v=self.app(**k); v.raw=[]
        def data(p):
            from PIL import Image
            b=p.encode('latin-1'); v.raw.append(b); n=f'ux0:data/f{len(v.raw)}.png'; w,h=v.size; Image.frombytes('RGBA',(w,h),b).save(v.path(n)); return n
        def size(w,h): v.size=(int(w),int(h))
        v.g['DATA'],v.g['SIZE']=data,size
        v.lua.execute('PLAYED={} image.new=function(w,h) SIZE(w,h) local i=image.load("imgs/back1.png") i.w,i.h=w,h return i end image.data=function(i,d) i.p=DATA(d) end sound.load=function(p) return {p=p,play=function(s,c) PLAYED[#PLAYED+1]=p..c end,stop=function() PLAYED[#PLAYED+1]="stop" end,vol=function() end} end os.toucs2=function(t) return UCS(t) end')
        v.g['UCS']=lambda t: t.encode('latin-1').decode('utf-8').encode('utf-16-le').decode('latin-1'); return v
    def test_preview_of_an_animation(self):
        import gzip,struct
        for name in ('Falo','Glitch'):
            v=self.previews(); p=f'resources/bootanim/{name}.rcf'; b=open(os.path.join(SRC,p),'rb').read(); n=struct.unpack('<i',b[13:17])[0]; at=21; real=[]
            for _ in range(n): z=struct.unpack('<I',b[at:at+4])[0]; real.append(gzip.decompress(b[at+4:at+4+z])); at+=4+z
            v.play(f'anim_preview("{p}")',['']*200+['cancel']); every=-(-n*640*368*4//(24*1024*1024)); self.assertEqual(v.raw,real[::every]); self.assertEqual(v.log,[]); self.assertFalse(v.lua.eval('files.exists("ux0:data/AUTOPLUGRT/anim/")'))
            for cut in (0,10,24,30,len(b)//2,len(b)-3):  # a damaged file never stops the app
                v=self.previews(); open(v.path('ux0:data/bad.rcf'),'wb').write(b[:cut]); v.play('anim_preview("ux0:data/bad.rcf")',['','cancel']); self.assertTrue(v.raw or v.msgs,cut)
            v=self.previews(); bad=bytearray(b); bad[60:90]=bytes(30); open(v.path('ux0:data/bad.rcf'),'wb').write(bad); v.play('anim_preview("ux0:data/bad.rcf")',['','cancel']); self.assertTrue(v.msgs)
    def test_preview_in_the_lists(self):
        v=self.previews(); v.play('bootanim_menu()',['down']*2+['accept','square','','','cancel','cancel','cancel']); self.assertTrue(v.raw)
        v=self.previews(); v.play('bootanim_menu()',['down']*4+['accept','square','down','square','square','cancel','cancel']); t=list(v.g.PLAYED.values()); self.assertTrue(t[0].endswith('.wav4')); self.assertEqual(t[1],'stop'); self.assertTrue(t[2].endswith('.wav4')); self.assertNotEqual(t[0],t[2]); self.assertEqual(t[-1],'stop'); self.assertIsNone(v.g.sound_playing())
    def test_preview_of_the_whole_start(self):
        v=self.previews(); v.play('boot_preview()',['']*400); self.assertEqual((v.raw,list(v.g.PLAYED.values())),([],[]))
        v=self.previews(); self.add(v,'CUSTOMWARNING'); v.lua.execute('OSK="Ciao, sono la Vita di P."'.encode().decode('latin-1')); v.play('custom_warning()',['','accept','','cancel']); v.play('boot_preview("resources/bootanim/Falo.rcf","resources/bootanim/Sound_8bit.wav")',['']*900); self.assertTrue(v.raw); t=list(v.g.PLAYED.values()); self.assertTrue(t[0].endswith('Sound_8bit.wav4')); self.assertEqual(t[-1],'stop'); self.assertAlmostEqual(v.g.wav_seconds('resources/bootanim/Sound_8bit.wav'),1.2,1)
    def test_custom_warning_text(self):
        for t in ('Ciao','È già l\'ora: ドルフィン 🐬','due\nrighe','parola '*80):
            v=self.previews(); self.assertIsNone(v.g.warning_text()); v.g['OSK']=t.encode().decode('latin-1'); v.play('custom_warning()',['','accept','','cancel']); self.assertEqual(v.g.warning_text(),t.encode().decode('latin-1')); self.assertEqual(open(v.path('ur0:tai/custom_warning.txt'),'rb').read(),b'\xff\xfe'+t.encode('utf-16-le')); self.assertTrue(v.g.change)
    def test_offline_or_cut_files_change_nothing(self):
        for how in ('net','cut'):
            v=self.app(standard=True); f=v.fetch
            if how=='net': v.net=False
            else:
                def cut(u,d):
                    ok=f(u,d)
                    if ok and u.endswith('prx'): p=v.path(d); b=open(p,'rb').read(); open(p,'wb').write(b[:len(b)//2])
                    return ok
                v.fetch=cut
            self.assertFalse(self.add(v,'NONPDRM')); self.assertEqual(self.cfg(v),BASE); self.assertFalse(os.path.exists(v.path('ur0:tai/nonpdrm.skprx'))); self.assertFalse(v.g.asset_here('plugins/nonpdrm.skprx'))
    def test_download_all(self):
        F=self.files(); v=self.app(standard=True); self.assertEqual(v.g.assets_count()[0],0); v.play('assets_all()',['','','','cancel']); self.assertEqual(v.g.assets_count()[0],3)
        v.play('assets_all()',['']*400); self.assertEqual(v.g.assets_count()[:2],(len(F),len(F))); v.http.clear(); self.assertTrue(self.add(v,'NONPDRM')); self.assertEqual(v.http,[])
        v=self.app(); self.assertEqual(v.g.assets_count(),(len(F),len(F),0))
        v=self.app(standard=True); v.net=False; v.play('assets_all()',['']*400); self.assertEqual(len(v.http),5)
class Rules(Base):
    def test_offline_and_wrong_page_change_nothing(self):
        for setup in ('net','page'):
            v=self.app()
            if setup=='net': v.net=False
            else: v.page=b'<!DOCTYPE html>'
            self.assertFalse(self.add(v,'DYNCLOCKVITA',section='ALL')); self.assertEqual(self.cfg(v),BASE); self.assertFalse(os.path.exists(v.path('ur0:tai/DynClockVita.suprx')))
            self.assertFalse(self.add(v,'FAKECAMERA')); self.assertEqual(self.cfg(v),BASE)
    def test_clash(self):
        v=self.app(); self.assertTrue(self.add(v,'QUICKMENU')); v.answer=0
        self.assertFalse(self.add(v,'QUICKMENUMINUS')); self.assertIn('quickmenuplus',self.cfg(v)); v.answer=1
        self.assertTrue(self.add(v,'QUICKMENUMINUS')); self.assertNotIn('quickmenuplus',self.cfg(v))
        self.assertFalse(self.add(v,'VMASSS')); self.assertNotIn('vmass',self.cfg(v))
    def test_variants_replace_each_other(self):
        v=self.app(); self.add(v,'VITABRIGHT'); self.add(v,'VITABRIGHTEX'); c=self.cfg(v)
        self.assertEqual(c.count('vitabright.skprx'),1); self.assertIn('ur0:tai/vitabrightex/vitabright.skprx',c)
        self.assertEqual((v.g.plugin_state(self.rec(v,'VITABRIGHT')),v.g.plugin_state(self.rec(v,'VITABRIGHTEX'))),('off','on'))
    def test_wrong_console(self):
        v=self.app(); self.assertFalse(self.add(v,'NSCONTROLLER')); self.assertFalse(self.add(v,'UACPSTV')); self.assertEqual(self.cfg(v),BASE)
    def test_order(self):
        v=self.app(); self.add(v,'ENGRAM',app=False); self.add(v,'TWEAKSREBORN')
        self.assertEqual(self.cfg(v).split('*NPXS10015\n')[1].split('\n\n')[0].split('\n'),['ur0:tai/'+x+'.suprx' for x in ('tweaks','henkaku','engram','yamt')])
        self.add(v,'DS3EXT'); k=self.cfg(v).split('*main')[0]; self.assertLess(k.index('ds3.skprx'),k.index('ds3ext.skprx'))
    def test_games(self):
        v=self.app(); self.add(v,'VITABILINEAR',section='PCSB00245'); self.add(v,'VITABILINEAR',section='PCSA00011'); c=self.cfg(v); self.assertEqual(c.count('VitaBilinear'),2)
        self.add(v,'VITABILINEAR',section='ALL'); c=self.cfg(v); self.assertEqual(c.count('VitaBilinear'),1); self.assertNotIn('PCSB00245',c)
        self.add(v,'VITABILINEAR',section='PCSB00245'); self.assertIn('*PCSB00245\nur0:tai/VitaBilinear.suprx',self.cfg(v))
    def test_shared_helper_stays(self):
        v=self.app(); self.add(v,'TURBOPAD'); self.add(v,'WALK',section='ALL'); v.g.plugin_uninstall_record(self.rec(v,'TURBOPAD')); self.assertIn('ioplus',self.cfg(v))
    def test_user_settings_survive(self):
        v=self.app(); v.write('ur0:tai/cpu_tweaks.ini','mine'); self.add(v,'CPUTWEAKS'); self.assertEqual(v.read('ur0:tai/cpu_tweaks.ini'),'mine')
    def test_conflicts_take_the_whole_plugin(self):
        v=self.app(); self.assertTrue(self.add(v,'TURBOSTORAGE')); self.assertEqual(self.cfg(v).count('storageturbo'),3); v.answer=0; self.assertFalse(self.add(v,'VITAMEMIO')); self.assertEqual(self.cfg(v).count('storageturbo'),3)
        v.answer=1; self.assertTrue(self.add(v,'VITAMEMIO')); c=self.cfg(v); self.assertNotIn('storageturbo',c); self.assertIn('vitamemio_kernel',c)
        self.assertTrue(self.add(v,'TURBOSTORAGE')); self.assertNotIn('vitamemio',self.cfg(v))
    def test_conflicts_at_start(self):
        for left in ('ur0:tai/storageturbo_kernel.skprx','ur0:tai/storageturbo.suprx'):
            sec='KERNEL' if left.endswith('skprx') else 'main'
            v=self.app(BASE.replace('*KERNEL\n','*KERNEL\nur0:tai/vitamemio_kernel.skprx\n').replace(f'*{sec}\n',f'*{sec}\n{left}\n')); self.assertEqual(len(v.g.config_conflicts()),1)
            v.play('conflicts_start()',['','accept']); c=v.read('ur0:tai/config.txt'); self.assertNotEqual('storageturbo' in c,'vitamemio' in c); self.assertEqual(len(v.g.config_conflicts()),0)
            v.play('conflicts_start()',[]); self.assertEqual(v.read('ur0:tai/config.txt'),c)
    def test_file_taihen_refuses_is_repaired(self):
        good='ur0:tai/mine.skprx'
        for bad in ('\xef\xbb\xbf'+BASE,'ur0:tai/lost.skprx\n'+BASE,BASE+'#'+'n'*300+'\n',BASE+'*ALL\nur0:tai/\xe8.suprx\n',BASE.replace(good,good+' # note')):
            v=self.app(bad,files=['ur0:tai/mine.skprx','ur0:tai/henkaku.suprx','ur0:tai/yamt.suprx','ur0:tai/other.suprx']); v.lua.execute('__AUTO=1'); v.play('check_start()',['']*3); c=v.read('ur0:tai/config.txt'); self.assertTrue(real.valid(c),c); self.assertEqual(real.loads(c,'KERNEL'),[good],bad); self.assertEqual(v.g.tai.broken(v.g.tai.raw),None)
class Screens(Base):
    def test_game_plugins_have_their_page(self):
        v=self.app(); v.lua.execute('__VIEW=3'); made=[r for r in v.g.plugins.values() if r.games and not r.REMOVE]; self.assertGreater(len(made),10); self.assertTrue(all(v.g.game_only(r) for r in made))
        v.g.OSK='gravity'; v.play('games_menu()',['start','triangle','','cancel','accept','cancel','cancel']); self.assertIn('*PCSA00011\nur0:tai/GR544P.suprx',self.cfg(v))
    def test_scroll_steps_over_titles(self):
        v=self.app(); v.lua.execute('R={{head="A"},{t=1},{t=2},{head="B"},{t=3},{head="C"},{t=4},{t=5},{t=6}} S=newScroll(R,4) LOG={} for _=1,8 do S:down() LOG[#LOG+1]=S.sel end for _=1,8 do S:up() LOG[#LOG+1]=S.sel end')
        self.assertEqual(list(v.g.LOG.values()),[3,5,7,8,9,9,9,9,8,7,5,3,2,2,2,2]); self.assertEqual((v.g.S.ini,v.g.S.lim),(1,4))
        v.lua.execute('S=newScroll({},4) S:down() S:up() S=newScroll({{head="x"}},4) S:down()')
    def test_list_has_every_plugin_once_in_its_section(self):
        for view in (1,):
            v=self.app(); v.lua.execute(f'__VIEW={view} local n=newScroll newScroll=function(t,l) LAST=t return n(t,l) end'); v.play('autoplugin()',['']); rows=list(v.g.LAST.values()); heads=[r.head for r in rows if r.head]; self.assertEqual(len(heads),10)
            want=[r.KEY for r in v.g.hub_plugins().values() if not v.g.game_only(r)]; both=[r.KEY for r in v.g.hub_plugins().values() if r.also and not v.g.game_only(r)]; got=[r.KEY for r in rows if not r.head]; self.assertGreater(len(both),10); self.assertEqual(sorted(want+both),sorted(got))
            box=[i for i,r in enumerate(rows) if r.box][0]; end=next(i for i in range(box+1,len(rows)) if rows[i].head); inside=[r.KEY for r in rows[box+1:end]]; self.assertEqual(sorted(inside),sorted(both)); self.assertTrue(all(k in [r.KEY for r in rows[end:] if not r.head] for k in both))
        v.lua.execute('__VIEW=3'); v.play('autoplugin()',['']); self.assertFalse([1 for r in v.g.LAST.values() if r.head])
    def test_home_and_menus(self):
        for th in ('rt','classic'):
            v=self.app(); v.lua.execute(f'INI["LOOK/theme"]="{th}" INI["WARNING/hide"]="1" INI["TAI/auto"]="0" INI["CHECK/seen"]="x"'); v.answer=0; self.assertEqual(v.start(['','cancel','accept','down','down','cancel']+['right' if th=='rt' else 'down','accept','cancel']*5),'open'); self.assertEqual(v.keys,[])
    def test_change_the_view(self):
        v=self.app(); v.play('autoplugin()',['start','','down','right','','cancel','','cancel']); self.assertEqual(v.g['__VIEW'],2); self.assertEqual(v.g.INI['VIEW/kind'],'2')
        v.play('autoplugin()',['start','','down','down','right','','cancel','','cancel']); self.assertEqual((v.g['__VIEW'],v.g['__ORDER'],v.g.INI['VIEW/order']),(2,2,'2'))
    def test_every_view_has_every_plugin_once(self):
        # choices of beta 9 and of beta 10
        for key,old,new,order in [('plugins',o,n,1) for o,n in (('1',3),('2',1),('3',1),('4',1))]+[('list',str(i+1),n,o) for i,(n,o) in enumerate(((3,1),(1,1),(1,1),(2,1),(3,1),(4,1),(3,2),(3,3)))]:
            v=self.app(); v.lua.execute(f'INI["VIEW/{key}"]="{old}"'); v.run('scripts/psvita/autoplugin.lua'); self.assertEqual((v.g['__VIEW'],v.g['__ORDER']),(new,order),(key,old))
        for view,order in [(a,b) for a in range(1,5) for b in range(1,4)]:
            v=self.app(); v.lua.execute(f'__VIEW={view} __ORDER={order} local n=newScroll newScroll=function(t,l) LAST=t return n(t,l) end'); v.play('autoplugin()',['','down','right','down','left','up']*2+['r','r','square','triangle','cancel','cancel']); v.play('autoplugin()',[''])
            rows=[r for r in v.g.LAST.values()]; heads=[r.head for r in rows if r.head]; self.assertEqual(len(heads),len(set(heads)),view); self.assertEqual(bool(heads),view in (1,4))
            self.assertEqual(sorted(k for r in v.g.hub_plugins().values() if not v.g.game_only(r) for k in [r.KEY]*(2 if view==1 and r.also else 1)),sorted(r.KEY for r in rows if not r.head)); self.assertTrue(any(r.isgroup for r in rows if not r.head)==(view==1))
            if view==3 and order==2: t=[re.sub(r'^[^a-z0-9]+','',v.g.plugin_title(r).lower()) for r in rows]; self.assertEqual(t,sorted(t))
    def test_cards_move_in_two_directions(self):
        v=self.app(); v.lua.execute('__VIEW=2 local n=newScroll newScroll=function(t,l) S=n(t,l) return S end'); go=lambda k:(v.play('autoplugin()',k+['cancel']),v.g.S.sel)[1]
        self.assertEqual([go(k) for k in (['right'],['down'],['down','down','left'],['up'],['left'])],[2,4,6,1,1]); self.assertGreaterEqual(go(['down']*400),v.g.S.maxim-2)
    def test_a_folder_opens_and_nothing_moves_inside(self):
        v=self.app(); v.lua.execute('snow=true MOVED=0 local d=motion.draw motion.draw=function() if not ui.still then MOVED=MOVED+1 end d() end Z={} local z=ui.zoom ui.zoom=function(f,t,c) Z[#Z+1]=c and "close" or "open" STILL=ui.still z(f,t,c) end local l=ui.logo ui.logo=function(...) return l(...) end')
        v.play('group_page(GROUPS[3])',['down']*5+['cancel']); self.assertEqual((list(v.g.Z.values()),v.g.STILL,v.g.MOVED,v.g.ui.still),(['open','close'],True,0,None)); v.play('autoplugin()',['','cancel']); self.assertGreater(v.g.MOVED,0)
    def test_a_folder_asks_only_after_a_change(self):
        asks=lambda v:any('senza applicare' in str(m) for m in v.msgs)
        for state in ('none','on','off','lost'):
            v=self.app(lang='ITALIAN'); v.answer=1
            if state!='none':
                for g in v.g.GROUPS.values():
                    m=g.members[1].obj; [v.write('ur0:tai/'+x.split('/')[-1],'x') for x in (m.path,) if state!='lost']; sec=m.section
                    c=v.read('ur0:tai/config.txt'); v.write('ur0:tai/config.txt',c.replace('*%s\n'%sec,'*%s\n%sur0:tai/%s\n'%(sec,'#' if state=='off' else '',m.path),1))
                v.lua.execute('tai.load()')
            for i in range(1,len(v.g.GROUPS)+1):
                v.msgs.clear(); v.play(f'group_page(GROUPS[{i}])',['','down','down','up','cancel','']); self.assertFalse(asks(v),(state,i,v.msgs))
        v.msgs.clear(); v.play('group_page(GROUPS[1])',['','accept','cancel','']); a=asks(v); v.msgs.clear(); v.play('group_page(GROUPS[1])',['','down','accept','cancel','']); self.assertTrue(a or asks(v))
    def test_backgrounds(self):
        v=self.app(); v.lua.execute('N=0 local i=getmetatable(image.load("imgs/snow1.png")).__index local b=i.blit i.blit=function(...) N=N+1 return b(...) end snow=true motion.draw() SNOW=N motion.draw() AGAIN=N snow=false screen.flip()'); self.assertEqual((v.g.SNOW,v.g.AGAIN),(30,30))
        for th in ('rt','classic','ap2','mega','neon','phosphor','wires','wave','sakura'):
            for k in v.g.motion.kinds.values(): v.lua.execute(f'ui.apply("{th}") motion.set("{k}") for i=1,1500 do screen.flip() motion.draw() end N=0 screen.flip() motion.draw()'); self.assertLessEqual(v.g.N,30)
        v=self.app(); v.lua.execute('INI["LOOK/wave"]="0" ui.load()'); self.assertEqual(v.g.motion.kind,'off'); v.lua.execute('INI["LOOK/motion"]="scan" ui.load()'); self.assertEqual(v.g.motion.kind,'scan')
    def test_sounds(self):
        v=self.app(); v.lua.execute('P={} sound.load=function(p) if not files.exists(p) then error(p) end return {vol=function() end,stop=function() end,play=function(s,c) P[#P+1]=p:match("(%w+)%.wav")..c end} end'); keys=['down','','accept','cancel','square']+['down']*20
        v.play('while true do buttons.read() end',list(keys)); self.assertEqual(len(v.g.P),0); v.lua.execute('INI["LOOK/sfx"]="2" ui.load()'); v.play('while true do buttons.read() end',list(keys)); p=list(v.g.P.values()); self.assertEqual(p[:4],['move2','ok2','back2','tap2']); self.assertLess(len(p),8)
        v=self.app(); v.lua.execute('sound.load=function() error("no") end INI["LOOK/sfx"]="3" ui.load()'); v.play('while true do buttons.read() end',list(keys))
        v.lua.execute('sound=nil INI["LOOK/sfx"]="3"'); v.play('while true do buttons.read() end',list(keys))
    def test_text_never_leaves_its_window(self):
        v=self.app(); v.lua.execute('local p=UI.text W=0 UI.text=function(x,y,t,z,c,al,w) local tw=UI.width(t,z) local l=al==1 and x-tw/2 or al==2 and x-tw or x if l<LEFT or l+tw>RIGHT then W=W+1 end end LONG=("parola "):rep(60)')
        for size in (90,130):
            v.lua.execute(f'ui.size={size} LEFT,RIGHT=0,960 for a=0,2 do screen.print(300,10,LONG,1.2,nil,nil,a) end LEFT,RIGHT=200,500 ui.window(200,100,300,200) for a=0,2 do screen.print(340,120,LONG,1,nil,nil,a) screen.print(340,140,LONG,1,nil,nil,a,900) end draw_keys({{{{1,"Una scritta"}},{{2,"Un\'altra scritta"}},{{3,"La terza"}}}},210,250) screen.flip()')
        self.assertEqual(v.g.W,0)
    def test_official_apps(self):
        v=App(BASE,games=[('PCSE00999','YouTube'),('PCSA00044','Skype')]); self.addCleanup(v.close); yt=self.rec(v,'YTREVIVE'); sk=self.rec(v,'RESKYPE'); self.assertEqual((list(v.g.app_ids(yt).values()),list(v.g.app_ids(sk).values())),(['PCSE00999'],['PCSA00044'])); self.assertTrue(v.g.game_only(sk) and v.g.game_only(yt) and v.g.game_only(self.rec(v,'LIVESKY')))
        v.play('games_menu()',['','accept']+['']*12+['cancel']); self.add(v,'YTREVIVE'); self.assertIn('*PCSE00999\nur0:tai/ytrevive.suprx',self.cfg(v)); self.assertTrue(self.add(v,'RESKYPE')); self.assertIn('ur0:tai/reSkype.suprx',self.cfg(v))
        v=self.app(); self.assertFalse(self.add(v,'YTREVIVE')); self.assertIn('PCSF00150',v.msgs[-1])
    def test_browsing_changes_nothing(self):
        v=self.app()
        for lang in ('ITALIAN','ENGLISH_US','JAPANESE'):
            v.play('autoplugin()',['down']*30+['r']*11+['l']*3+['square','square','triangle','down','cancel','cancel'])
        v.play('pluginsmanager()',['r','l','down','cancel']); v.play('games_menu()',['r','accept','down','triangle','cancel','cancel','cancel']); v.play('psp_menu()',['down','r','triangle','cancel','cancel']); v.play('plugins_menu()',['down']*12+['accept','cancel','cancel'])
        v.play('menu_settings()',['down']*12+['cancel']); [v.play(m,['down']*14+['up']*16+['cancel']) for m in ('plugins_menu()','apps_menu()','screen_menu()','startup_menu()','quickmenu_editor()','bootanim_menu()','zeppelin_menu()')]; self.assertEqual(self.cfg(v).rstrip(),BASE.rstrip())
    def test_install_with_buttons(self):
        v=self.app(); v.lua.execute('__VIEW=3'); v.g.OSK='VitaBilinear'
        v.play('autoplugin()',['start','','accept','accept','down','accept','cancel','cancel'])
        self.assertIn('*PCSA00011\nur0:tai/VitaBilinear.suprx',self.cfg(v))
        v.play('autoplugin()',['r','accept','down','down','down','accept','cancel']); self.assertEqual(self.cfg(v).rstrip(),BASE.rstrip())
    def test_batch(self):
        v=self.app(); v.lua.execute('__VIEW=3'); v.play('autoplugin()',['r','r','square','square','start','','accept','','accept','cancel']); self.assertTrue(v.msgs[-1].endswith(': 2'),v.msgs); self.assertNotEqual(self.cfg(v),BASE)
    def test_manager_toggle_and_remove(self):
        v=self.app(files=['ur0:tai/mine.skprx']); v.play('pluginsmanager()',['accept','down','accept','cancel']); c=self.cfg(v)
        self.assertIn('#ur0:tai/mine.skprx\nur0:tai/off.skprx\n',c)
        v.play('pluginsmanager()',['square','r','accept','square','cancel']); c=self.cfg(v); self.assertNotIn('mine',c); self.assertEqual(c.count('ur0:tai/henkaku'),3)
class Boot(Base):
    def test_script_lua(self):
        for lang in ('ITALIAN','ENGLISH_US','JAPANESE','TURKISH'):
            v=self.app(lang=lang); v.answer=0; r=v.start(['','accept']+['cancel','right','accept']*5+['cancel',''])
            self.assertEqual(r,'open'); self.assertEqual(v.thread_errors,[]); self.assertEqual(self.cfg(v),BASE)
    def test_open_and_close_never_writes(self):
        cfg='*KERNEL\nux0:tai/first.skprx\nur0:tai/nonpdrm.skprx\n\n*main\nur0:tai/henkaku.suprx\n\n*NPXS10015\nur0:tai/henkaku.suprx\n\n*NPXS10016\nur0:tai/henkaku.suprx\n'
        for auto in ('0','1'):
            v=self.app(cfg); v.lua.execute(f'INI["WARNING/hide"]="1" INI["TAI/auto"]="{auto}"')
            with self.assertRaises(Exception) as e: v.start(['']*50+['cancel']+['']*50+['cancel',''])
            self.assertIn('EXIT',str(e.exception)); self.assertEqual(v.read('ur0:tai/config.txt'),cfg); self.assertFalse(os.path.exists(v.path('ur0:tai/config.txt.bak')))
class Check(Base):
    GOOD="*KERNEL\nur0:tai/a.skprx\n\n*main\nur0:tai/henkaku.suprx\n\n*NPXS10015\nur0:tai/henkaku.suprx\nur0:tai/yamt.suprx\n\n*NPXS10016\nur0:tai/henkaku.suprx\n\n*ALL\nur0:tai/b.suprx\n"
    def vita(self,cfg):
        names=set(re.findall(r'(?:ur0|ux0):\S+?\.s[ku]prx',cfg))-{'ur0:tai/gone.skprx'}
        return self.app(cfg,files=sorted(names))
    def found(self,v): return [(x.section,x.file.split('/')[-1]) for x in v.g.config_check().values()]
    def test_a_good_file_has_nothing(self):
        v=self.vita(self.GOOD); self.assertEqual(self.found(v),[]); self.assertEqual(v.g.config_repair_all()[0],0); self.assertEqual(v.read('ur0:tai/config.txt'),self.GOOD)
    def test_every_mistake(self):
        bad="ur0:tai/lost.suprx\n"+self.GOOD.replace('ur0:tai/a.skprx','ur0:tai/a.skprx\nur0:tai/gone.skprx\nur0:tai/A.skprx\nur0:tai/user.suprx\nhello world\nur0:tai/x.skprx.txt\n#ur0:tai/off.skprx').replace('ur0:tai/yamt.suprx','ur0:tai/yamt.suprx\nur0:tai/other.suprx\nur0:tai/k.skprx')
        v=self.vita(bad); f=self.found(v); self.assertEqual(sorted(f),sorted([('-','lost.suprx'),('KERNEL','gone.skprx'),('KERNEL','a.skprx'),('KERNEL','user.suprx'),('KERNEL','hello world'),('KERNEL','x.skprx.txt'),('NPXS10015','k.skprx'),('NPXS10015','yamt.suprx')]))
        self.assertEqual(v.g.config_repair_all()[0],8); self.assertEqual(self.found(v),[]); c=v.read('ur0:tai/config.txt'); self.assertEqual(v.read('ur0:tai/config.txt.bak'),bad)
        self.assertIn('#ur0:tai/gone.skprx',c); self.assertIn('#hello world',c); self.assertIn('ur0:tai/other.suprx\nur0:tai/yamt.suprx',c); self.assertEqual(sorted(x.lstrip('#') for x in c.split('\n')),sorted(x.lstrip('#') for x in bad.split('\n')))
    def test_order_rules(self):
        k='ur0:tai/ds34vita.skprx\nur0:tai/vixen.skprx\nur0:tai/storagemgr.skprx\nur0:tai/uac_pstv.skprx\nur0:tai/reVita.skprx\nur0:tai/randomize_mac.skprx'
        v=self.vita(self.GOOD.replace('ur0:tai/a.skprx',k).replace('*NPXS10016\nur0:tai/henkaku.suprx','*NPXS10016\nur0:tai/engram.suprx\nur0:tai/henkaku.suprx')); v.g.config_repair_all(); self.assertEqual(self.found(v),[]); c=v.read('ur0:tai/config.txt'); i=[c.index(x) for x in ('randomize_mac','reVita','ds34vita','vixen')]; self.assertEqual(i[0],min(i)); self.assertLess(i[1],i[2]); self.assertLess(i[1],i[3]); self.assertLess(c.index('uac_pstv'),c.index('storagemgr')); self.assertIn('*NPXS10016\nur0:tai/henkaku.suprx\nur0:tai/engram.suprx',c)
    def test_installs_respect_the_order(self):
        v=self.vita(self.GOOD); v.answer=0; self.add(v,'DS34VITA'); self.add(v,'REVITA'); c=self.cfg(v); self.assertLess(c.index('reVita.skprx'),c.index('ds34vita')); self.assertEqual([x for x in self.found(v) if x[1]!='b'],[])
    def test_shown_at_start_until_seen(self):
        v=self.vita(self.GOOD.replace('ur0:tai/a.skprx','ur0:tai/gone.skprx')); v.lua.execute('INI["WARNING/hide"]="1" SEEN=0 cm=check_menu')
        v.answer=0; v.start(['','','cancel','','']); self.assertIsNotNone(v.lua.eval('INI["CHECK/seen"]')); self.assertIn('\nur0:tai/gone',v.read('ur0:tai/config.txt'))
        v.answer=0; v.start(['','accept','','square','','cancel','']); self.assertEqual(v.read('ur0:tai/config.txt').count('#'),0)
        v.play('check_menu()',['accept','cancel']); self.assertIn('#ur0:tai/gone.skprx',v.read('ur0:tai/config.txt'))
    def test_boot_config(self):
        boot='load\tos0:kd/a.skprx\n- load\tur0:tai/taihen.skprx\n- load\tur0:tai/gone.skprx\n- load\tur0:tai/a.skprx\n'
        v=self.vita(self.GOOD); v.write('ur0:tai/boot_config.txt',boot); self.assertEqual(sorted(self.found(v)),[('KERNEL','a.skprx'),('boot_config.txt','gone.skprx')]); v.g.config_repair_all(); self.assertEqual(self.found(v),[])
        self.assertEqual(v.read('ur0:tai/boot_config.txt'),boot.replace('- load\tur0:tai/gone','#- load\tur0:tai/gone')); self.assertIn('#ur0:tai/a.skprx',v.read('ur0:tai/config.txt'))
    def test_automatic_repairs(self):
        bad=self.GOOD.replace('ur0:tai/a.skprx','ur0:tai/a.skprx\nur0:tai/a.skprx\nur0:tai/gone.skprx\nhello').replace('ur0:tai/yamt.suprx','ur0:tai/yamt.suprx\nur0:tai/c.suprx')
        for auto in ('1','0'):
            v=self.vita(bad); v.lua.execute(f'INI["WARNING/hide"]="1" INI["TAI/auto"]="{auto}"'); v.answer=0; v.start(['','','accept','','cancel','']) if auto=='1' else v.start(['','','cancel','']); c=v.read('ur0:tai/config.txt')
            if auto=='0': self.assertEqual(c,bad); continue
            self.assertIn('\nur0:tai/gone.skprx',c); self.assertIn('#hello',c); self.assertIn('#ur0:tai/a.skprx',c); self.assertIn('ur0:tai/c.suprx\nur0:tai/yamt.suprx',c); self.assertEqual(v.read('ur0:tai/config.txt.bak'),bad); self.assertIn('yamt.suprx',v.read('ux0:data/AUTOPLUGRT/repairs.txt')); self.assertIn('hello',v.read('ux0:data/AUTOPLUGRT/repairs.txt'))
    def test_settings_files(self):
        v=self.app(BASE); I='ur0:tai/cpu_tweaks.ini'; v.write(I,'# when\nenable = once  # off | on\n\nlog = on\npl310.prefetch_offset = 15\r\n[more]\nleft=0,n;right=0,n;n\n'); v.write('ux0:data/some/app.cfg','a=1'); v.write('ur0:tai/readme.txt','x=1'); v.write('ur0:data/bin.ini',"a=1\0b")
        got=sorted(x.path for x in v.g.textconfig_list().values()); self.assertIn(I,got); self.assertIn('ux0:data/some/app.cfg',got); self.assertNotIn('ur0:tai/readme.txt',got); self.assertNotIn('ur0:tai/config.txt',got)
        self.assertEqual([tuple(v.g.field_split(x)) for x in ('left=0,n;right=0,n;n','k = v  # note','k =','a.b[0]=x#1')],[('left=','left','0,n;right=0,n;n',''),('k = ','k','v','  # note'),('k =','k','',''),('a.b[0]=','a.b[0]','x#1','')])
        v.lua.execute('OSK="on"'); v.play(f"textconfig_edit('{I}')",['accept','down','accept','cancel']); t=v.read(I); self.assertIn('enable = on  # off | on\n',t); self.assertIn('log = off\n',t); self.assertIn(b'prefetch_offset = 15\r\n',open(v.path(I),'rb').read()); self.assertTrue(v.read(I+'.bak'))
        v.lua.execute('OSK="7"'); v.play(f"textconfig_edit('{I}')",['down','down','accept','cancel']); self.assertIn(b'prefetch_offset = 7\r\n',open(v.path(I),'rb').read())
        now=v.read(I); v.lua.execute('OSK="new"'); v.play(f"textconfig_edit('{I}')",['down']*4+['accept','cancel']); self.assertEqual(v.read(I),now+'new=new\n')
        v.play(f"textconfig_edit('{I}')",['down']*7+['accept','cancel','cancel']); self.assertEqual(v.read(I),now)
        v.msgs.clear(); v.play("textconfig_edit('ur0:data/bin.ini')",['cancel']); self.assertTrue(v.msgs)
        v.play('textconfig_menu()',['down','up','accept','cancel','cancel'])
    def test_quicklauncher_typed(self):
        v=self.app(BASE,files=['ur0:appmeta/VITASHELL/icon0.png','ur0:appmeta/PCSB00245/icon0.png']); Q='ux0:data/quicklauncher.txt'; v.write(Q,'VITASHELL'); v.answer=0
        v.lua.execute('OSK="pcse00001, PCSB00245;vitashell no"'); v.play('quicklauncher_menu()',['down','accept','cancel']); self.assertEqual(v.read(Q),'VITASHELL;PCSE00001;PCSB00245')
        v.lua.execute('OSK="bad"'); v.msgs.clear(); v.play('quicklauncher_menu()',['down','accept','cancel']); self.assertTrue(v.msgs); v.play('quicklauncher_menu()',['down']*6+['accept','down','down','down','accept','cancel']); self.assertEqual(v.read(Q),'PCSB00245;VITASHELL;PCSE00001')
        v.answer=1; v.lua.execute('QUICKLAUNCHER="ux0:data/quicklauncher.txt"')
    def test_analogs_and_yamt(self):
        v=self.app(BASE); A='ur0:tai/AnaEnCfg.txt'; self.add(v,'ANALOGSENHANCER'); v.write(A,'left=0,n;right=0,n;n'); v.play('screen_menu()',['down']*4+['accept','right','right','down','accept','down','right','down','down','accept','cancel','cancel']); self.assertEqual(v.read(A),'left=6,y;right=3,n;y')
        v.write('ur0:tai/yamt.skprx','x'); v.write('ur0:tai/boot_config.txt','- load\tur0:tai/yamt.skprx\n'); v.write('ur0:tai/yamt.cfg','4112'); v.play('yamt_editor()',['down','down','down','accept','cancel']); self.assertEqual(v.read('ur0:tai/yamt.cfg'),'4121'); v.play('yamt_editor()',['down','down','down','down','accept','cancel']); self.assertEqual(v.read('ur0:tai/yamt.cfg'),'4112')
        v.play('yamt_editor()',['accept','cancel']); self.assertEqual(v.read('ur0:tai/yamt.cfg'),'4012'); v.play('yamt_editor()',['accept','cancel']); self.assertEqual(v.read('ur0:tai/yamt.cfg'),'4112')
    def test_quicklauncher_without_its_plugin(self):
        v=self.app(BASE,files=['vs0:app/NPXS10015/sce_sys/icon0.png']); Q='ux0:data/quicklauncher.txt'; self.assertNotEqual(v.g.quicklauncher_value(),'2'); v.write(Q,'VITASHELL;PCSB00245'); self.assertEqual(v.g.quicklauncher_value(),'2'); v.answer=0; v.play('quicklauncher_menu()',['accept','accept','cancel']); self.assertEqual(v.read(Q),'VITASHELL;PCSB00245;NPXS10015'); self.assertNotIn('QuickMenuReborn',self.cfg(v)); v.play('console_menu()',['','down','cancel'])
    def test_quicklauncher(self):
        v=App(self.GOOD,games=Manager.G,files=['ur0:tai/a.skprx','ur0:tai/henkaku.suprx','ur0:tai/yamt.suprx','ur0:tai/b.suprx','ur0:appmeta/VITASHELL/icon0.png','ur0:appmeta/PCSB00245/icon0.png','vs0:app/NPXS10015/sce_sys/icon0.png']); self.addCleanup(v.close)
        v.write('ux0:data/quicklauncher.txt','VITASHELL;\n pcsb00245 ;\n'); self.assertEqual(self.found(v),[('ux0:data','quicklauncher.txt')]); v.g.config_repair_all(); self.assertEqual(v.read('ux0:data/quicklauncher.txt'),'VITASHELL;PCSB00245'); self.assertEqual(self.found(v),[])
        self.add(v,'QUICKMENUREBORN'); self.add(v,'QUICKLAUNCHER'); v.play('quicklauncher_menu()',['accept','accept','cancel']); self.assertEqual(v.read('ux0:data/quicklauncher.txt'),'VITASHELL;PCSB00245;NPXS10015')
        v.play('quicklauncher_menu()',['down']*5+['accept','accept','cancel']); self.assertEqual(v.read('ux0:data/quicklauncher.txt'),'PCSB00245;VITASHELL;NPXS10015')
class Online(Base):
    """The lists that the versions before 3.6.0 read; what this one reads is in test_feed.py"""
    def test_copy_in_sync(self): subprocess.run([sys.executable,ROOT+'/scripts/release/sync_catalog.py','--check'],check=True)
class Package(unittest.TestCase):
    def test_nothing_with_an_old_title_id(self):
        self.assertFalse(os.path.exists(ROOT+'/AUTOPLUG2/sce_sys/package'))
class Catalogue(Base):
    def test_records(self):
        v=self.app(lang='ENGLISH_US'); seen=set(); tabs={'ESSENTIAL','HOME','SCREEN','PERF','CONTROLS','NETWORK','STORAGE','GAMES','SYSTEM','LIBRARY'}
        for r in v.g.plugins.values():
            with self.subTest(r.KEY):
                self.assertNotIn(r.KEY,seen); seen.add(r.KEY); self.assertIn(r.cat,tabs); self.assertNotEqual(r.desc,None); self.assertNotEqual(r.desc,r.KEY); self.assertTrue(r.version and int(r.version))
    def test_texts(self):
        src=''.join(open(os.path.join(d,f),encoding='utf-8',errors='replace').read() for d,_,fs in os.walk(ROOT+'/AUTOPLUG2') if 'lang' not in d for f in fs if f.endswith('.lua'))
        for l in [f[:-4] for f in os.listdir(ROOT+'/AUTOPLUG2/lang') if f!='Langdatabase.lua']:
            with open(f'{ROOT}/AUTOPLUG2/lang/{l}.lua',encoding='utf-8') as f: have=dict(re.findall(l+r'\["(\w+)"\]\s*=\s*"(.*)"',f.read()))
            need=set(re.findall(r'"((?:HUB|RT)_\w*[A-Z0-9])"',src))
            if l not in ('ENGLISH_US','ITALIAN'): need={k for k in need if re.match('HUB_|RT_(AM|CL|CK|QL|G_[A-Z]+$|GN|CF|VIEW|SET|WARN|BOOT|GAME)',k) and not (k.startswith('RT_G_') and k not in ('RT_G_TITLE','RT_G_BEST','RT_G_ADDON','RT_G_SELECT','RT_G_APPLY','RT_G_LEAVE','RT_G_ROW'))}
            self.assertEqual(sorted(need-set(have)),[],l)
    def test_settings_options(self):
        v=self.app(); size=v.g.ui.size; theme=v.g.ui.theme
        v.play('menu_settings()',['down']+['right','left','left','r','right','right','left','cancel']); self.assertNotEqual(v.g.ui.size,size); self.assertNotEqual(v.g.ui.theme,theme)
        v=self.app(); v.g['__AUTO']=1; v.play('menu_settings()',['r']*4+['down','accept','','r','left','left','cancel','','down','accept','','r','right','accept','cancel','','cancel']); self.assertEqual((v.g['__SELF'],v.g['__AUTO']),(False,0))  # a switch goes where it is pushed
        v=self.app(); v.g['__FONT']=''; v.lua.execute('type_fnt=__FONT_TYPE_PGF LOADED={} local l=font.load font.load=function(p) LOADED[#LOADED+1]=p return l(p) end write_config=function() end'); v.play('change_font()',['','down','down','accept','','cancel']); self.assertTrue(v.g['__FONT'].endswith('.ttf')); self.assertEqual(len(v.g.LOADED),len(set(v.g.LOADED.values()))); self.assertEqual(v.g.font_name()+'.ttf',v.g['__FONT'])
    def test_livearea_pictures(self):
        v=self.app(); M='ur0:appmeta/'+v.lua.eval('os.titleid()')+'/'; L=M+'livearea/contents/'
        self.assertEqual(v.g.livearea_pictures(),0); v.write(M+'pic0.png','old'); v.write(L+'bg0.png','old'); v.write(L+'template.xml','old')
        self.assertEqual(v.g.livearea_pictures(),2); self.assertEqual(open(v.path(L+'bg0.png'),'rb').read(),open(ROOT+'/AUTOPLUG2/sce_sys/livearea/contents/bg0.png','rb').read())
        self.assertEqual(v.read(L+'template.xml'),'old'); self.assertFalse(os.path.exists(v.path(L+'startup.png'))); self.assertEqual(v.g.livearea_pictures(),0)
    def test_word_stays_in_its_place(self):
        # the word of the first AutoPlugin screen is in the same pixels at the start and at the end
        from PIL import Image,ImageChops
        I=ROOT+'/AUTOPLUG2/imgs/'; w=Image.open(I+'intro/word.png').convert('RGBA'); first=Image.open(ROOT+'/AUTOPLUG2/sce_sys/pic0.png').convert('L'); last=Image.open(I+'splash.png').convert('L'); n=0
        for y in range(w.height):
            for x in range(w.width):
                if w.getpixel((x,y))[3]>250: n+=1; self.assertGreater(min(first.getpixel((x+256,y+216)),last.getpixel((x+256,y+216))),215)
        self.assertGreater(n,2000)
    def test_guides(self):
        d=ROOT+'/AUTOPLUG2/guides/'; langs=[x for x in os.listdir(d) if os.path.isdir(d+x)]; self.assertEqual(len(langs),11)
        for l in langs: self.assertEqual(sorted(os.listdir(d+l)),sorted(os.listdir(d+'ENGLISH_US')),l)
        v=self.app(lang='FRENCH'); self.assertEqual(v.g.plugin_guide_path(self.rec(v,'QUICKMENU')),'guides/FRENCH/quickmenuplus.md')
class Groups(Base):
    def group(self,v,i): return next(g for g in v.g.GROUPS.values() if g.id==i)
    def test_every_best_choice_works(self):
        for i in [g.id for g in self.app().g.GROUPS.values()]:
            with self.subTest(i):
                v=self.app(); g=self.group(v,i); self.assertTrue(g.members and len(g.members)>1); w=v.g.group_start(g)
                if i in ('USBMC','P4G'): continue
                self.assertTrue(v.g.group_apply(g,w),v.msgs)
                for m in g.members.values(): self.assertEqual(v.g.plugin_state(m.obj),'on' if w[m.key] else 'off',m.key)
                self.assertEqual(len(v.g.config_conflicts()),0)
    def test_versions_and_addons(self):
        v=self.app(); g=self.group(v,'REPATCH'); w=v.g.group_start(g); self.assertEqual(list(w),['REPATCHEX']); v.g.group_apply(g,w); v.g.group_choose(g,w,'REPATCH',True); self.assertEqual(list(w),['REPATCH'])
        v.g.group_apply(g,w); c=self.cfg(v); self.assertIn('ur0:tai/repatch.skprx',c); self.assertNotIn('repatch_ex',c)
        g=self.group(v,'QUICKMENU'); w=v.g.group_start(g); self.assertEqual(list(w),[]); v.g.group_choose(g,w,'QUICKMENU',True); v.g.group_choose(g,w,'CAFFEINE',True); self.assertEqual(sorted(w),['CAFFEINE','QUICKMENU','QUICKMENUREBORN'])
        self.assertTrue(v.g.group_apply(g,w),v.msgs); c=self.cfg(v); self.assertIn('quickmenuplus',c); self.assertIn('QuickMenuReborn.suprx',c); self.assertEqual(len(v.g.config_conflicts()),0)
        v.g.group_choose(g,w,'QUICKMENUREBORN',False); self.assertEqual(list(w),['QUICKMENU']); self.assertTrue(v.g.group_apply(g,w),v.msgs); self.assertNotIn('QuickMenuReborn',self.cfg(v))
        v.g.group_choose(g,w,'QUICKMENUMINUS',True); self.assertEqual(list(w),['QUICKMENUMINUS']); v.g.group_choose(g,w,'QUICKPOWER',True); self.assertEqual(list(w),['QUICKPOWER'])
    def test_ftp_for_vita_against_vitaconnect(self):
        v=self.app(); self.assertTrue(self.add(v,'QUICKMENUREBORN')); self.assertTrue(self.add(v,'VITACONNECT'),v.msgs); v.answer=0; self.assertFalse(self.add(v,'FTPFORVITA')); self.assertIn('VitaConnectEverywhere',v.msgs[-1])
        self.assertEqual(v.g.plugin_state(self.rec(v,'VITACONNECT')),'on'); v.answer=1; self.assertTrue(self.add(v,'FTPFORVITA')); self.assertEqual((v.g.plugin_state(self.rec(v,'VITACONNECT')),v.g.plugin_state(self.rec(v,'FTPFORVITA'))),('off','on'))
        q=v.g.quickmenu_reborn_data_path(); v.write(q+self.rec(v,'VITACONNECT').config,'SCE'); self.assertEqual(len(v.g.config_conflicts()),1)
    def test_offline_keeps_the_old_version(self):
        v=self.app(); g=self.group(v,'CLOCKS'); w=v.g.group_start(g); v.g.group_choose(g,w,'PSVSHELLPLUS',True); v.g.group_apply(g,w); c=self.cfg(v); v.net=False; v.g.group_choose(g,w,'DYNCLOCKVITA',True); self.assertFalse(v.g.group_apply(g,w)); self.assertEqual(self.cfg(v),c)
    def test_conflicts_seen_from_both_sides(self):
        v=self.app(BASE.replace('ur0:tai/mine.skprx','ur0:tai/vitabright.skprx\nur0:tai/vitaflux.skprx\nur0:tai/repatch.skprx\nur0:tai/repatch_ex.skprx')); self.assertEqual(len(v.g.config_conflicts()),2)
        v=self.app(); self.add(v,'VITAFLUX') or (self.add(v,'QUICKMENUREBORN') and self.add(v,'VITAFLUX')); self.assertEqual(list(v.g.plugin_clashes(self.rec(v,'VITABRIGHT')).values()),['vitaflux.skprx'])
    def test_page_and_views(self):
        v=self.app(); v.play('autoplugin()',['down']*4+['cancel']); v.play('group_page(GROUPS[2])',['down','accept','triangle','cancel','square','cancel']); self.assertIn('repatch.skprx',self.cfg(v))
        for n in range(1,5): v.lua.execute(f'__VIEW={n}'); v.play('autoplugin()',['r','r','down','l','cancel'])
class Folders(Base):
    def test_guests_of_a_folder(self):
        v=self.app(); group=lambda i:next(g for g in v.g.GROUPS.values() if g.id==i); q=group('QUICKMENU'); c=group('CLOCKS'); t=self.rec(v,'VITATUNER'); self.assertEqual(t.group.id,'CLOCKS'); self.assertEqual(list(c.best.values()),['VITATUNER']); self.assertIn('VITATUNER',[m.key for m in q.members.values()])
        w=v.g.group_start(q); v.g.group_choose(q,w,'PSVSHELLPLUS',True); v.g.group_choose(q,w,'VITATUNER',True); self.assertEqual(list(w),['VITATUNER']); self.assertTrue(v.g.group_apply(q,w),v.msgs); self.assertEqual(v.g.plugin_state(t),'on'); self.assertEqual(len(v.g.config_conflicts()),0)
    def test_frames_first_round_and_square(self):
        v=self.app(lang='ITALIAN')
        for g in v.g.GROUPS.values():
            ms=[m for m in g['items'].values() if not m.needs and not m.guest]; n=lambda m:m.x and sum(o.x==m.x for o in g['items'].values())>1
            # the first part of Quick Menu is what the frame below it is an add-on of
            self.assertEqual([bool(n(m)) for m in ms],sorted([bool(n(m)) for m in ms],reverse=True),g.id)
        v.lua.execute('R,C=0,0 local r,c=ui.radio,ui.check ui.radio=function(...) R=R+1 return r(...) end ui.check=function(...) C=C+1 return c(...) end')
        for g,r,c in(('REPATCH',True,False),('CPUMEM',False,True),('COLORS',True,True)):
            v.lua.execute('R,C=0,0 SEEN={}'); v.lua.execute('for i=1,#GROUPS do if GROUPS[i].id=="%s" then G_=GROUPS[i] end end'%g); v.play('group_page(G_)',['']*3+['cancel']); self.assertEqual((v.g.R>0,v.g.C>0),(r,c),g)
    def test_one_folder_each_and_names_everywhere(self):
        v=self.app(); keys=[i.key for g in v.g.GROUPS.values() for i in g['items'].values() if not i.guest]; self.assertEqual(len(keys),len(set(keys)))
        have={r.KEY.replace('INSTALLP_DESC_','') for r in v.g.plugins.values()}|{r.KEY for r in v.g.plugins.values()}; self.assertEqual([k for k in keys if k not in have],[])
        need={x for g in v.g.GROUPS.values() for x in [g.name]+[i.sec for i in g['items'].values()] if x and x.startswith('RT_')}|{'RT_GS_SWAP','RT_IN_ONE_NOTE','RT_PU_ASK'}
        for l in ('ENGLISH_US','ITALIAN','FRENCH','GERMAN','SPANISH','PORTUGUESE_BR','POLISH','RUSSIAN','JAPANESE','KOREAN','CHINESE_S'):
            t=open(f'{ROOT}/AUTOPLUG2/lang/{l}.lua',encoding='utf-8').read(); self.assertEqual([k for k in need if f'["{k}"]' not in t],[],l)
    def test_known_fights_are_never_both_chosen(self):
        """In every folder, whatever is chosen one after the other: no two that the lists or the frames keep apart"""
        v=self.app()
        for g in v.g.GROUPS.values():
            ms=list(g.members.values()); w=v.lua.table()
            for m in ms+ms[::-1]:
                v.g.group_choose(g,w,m.key,True); on=[x for x in ms if w[x.key]]; self.assertIn(m.key,[x.key for x in on])
                for a in on:
                    if a.needs: self.assertTrue(w[a.needs],(g.id,a.key))
                    for b in on:
                        if a.key==b.key: continue
                        self.assertFalse(a.x and a.x==b.x,(a.key,b.key)); self.assertFalse(a.alone,(a.key,b.key))
                        if not (a.needs or b.needs): self.assertNotIn(b.obj.path.lower(),[c.lower() for c in (a.obj.clash or v.lua.table()).values()],(a.key,b.key))
    def test_the_status_bar(self):
        v=self.app(lang='ITALIAN'); g=next(g for g in v.g.GROUPS.values() if g.id=='STATUSBAR'); w=v.lua.table(); G=v.g.group_choose; G(g,w,'SHELLBAT',True); G(g,w,'LASTSECONDS',True); self.assertEqual(sorted(w),['LASTSECONDS','SHELLBAT'])
        left=G(g,w,'SHELLSECBAT',True); self.assertEqual(list(w),['SHELLSECBAT']); self.assertEqual(len(left),1); self.assertIn('LastSeconds',left[1])
        G(g,w,'SHELLBATM',True); G(g,w,'LASTSECONDS',True); self.assertTrue(v.g.group_apply(g,w),v.msgs); self.assertEqual(len(v.g.config_conflicts()),0)
class Sure(Base):
    """Whatever puts back, empties, deletes or takes away asks first"""
    def test_no_means_no(self):
        v=self.app(lang='ENGLISH_US'); self.add(v,'VITABRIGHT'); was=self.cfg(v); self.assertIn('vitabright',was); v.answer=0
        v.lua.execute('local real=popup_menu popup_menu=function(t,items) for i=1,#items do if items[i]==T("HUB_UNINSTALL") then return i end end end')
        r=self.rec(v,'VITABRIGHT'); self.assertFalse(v.g.plugin_action(r)); self.assertEqual(self.cfg(v),was); self.assertTrue(any('Uninstall?' in str(m) for m in v.msgs)); g=next(g for g in v.g.GROUPS.values() if g.id=='COLORS')
        self.assertFalse(v.g.group_apply(g,v.lua.table())); self.assertEqual(self.cfg(v),was)
        v.answer=1; self.assertTrue(v.g.group_apply(g,v.lua.table())); self.assertNotIn('vitabright',self.cfg(v))
    def test_nothing_goes_without_asking(self):
        import re
        for f,what in(('psvita/quickedit.lua','table.remove(list,i)'),('psvita/configedit.lua','k == "delete"'),('psvita/textconfig.lua','n == 5 '),('psvita/sd2vita.lua','RT_YM_SWAP'),('psvita/sd2vita.lua','RT_YM_BORN'),('settings/menu_settings.lua','RT_KEYS_RESET'),('settings/menu_settings.lua','RT_SET_CACHE'),('psvita/autoplugin.lua','RT_OP_RESET'),('extras/notes.lua','note_set(obj,"")'),('psp/psp.lua','what == 2'),('psvita/games.lua','plugin_remove_from'),('psvita/tweaks.lua','wave_save(file_of(name))')):
            t=open(f'{ROOT}/AUTOPLUG2/scripts/{f}',encoding='utf-8').read(); at=[m.start() for m in re.finditer(re.escape(what),t)]; self.assertTrue(any('ui.sure' in t[max(0,a-220):a+260] for a in at),(f,what))
class Back(Base):
    def test_the_new_one_is_not_taken_off(self):
        cfg=BASE+'*main\nur0:tai/rtlivearea.suprx\n'
        for has,stays in(('0',False),('7',False),('8',True)):
            v=self.app(cfg,files=['ur0:tai/rtlivearea.suprx']); v.lua.execute(f'INI["LAB/has_rtlivearea"]="{has}"'); v.g.plugins_refresh(); self.assertEqual('rtlivearea' in self.cfg(v),stays,has)
class QuickButtons(Base):
    def test_names_frame_and_console(self):
        for model,wifi in(('Vita Fat',False),('PlayStation TV',True)):
            v=self.app(lang='ITALIAN'); self.add(v,'QUICKMENUREBORN'); v.lua.execute('hw.model=function() return "%s" end'%model)
            v.lua.execute('ALL={} local n=newScroll newScroll=function(t,l) ALL[#ALL+1]=t return n(t,l) end'); i=2
            v.play('quickmenu_editor()',['']+['down']*i+['accept','','','cancel','','cancel'])
            pages=[[r for r in t.values()] for t in v.g.ALL.values()]; page=next(p for p in pages if any(r.mark for r in p)); rows=[r for r in page if r.mark]
            self.assertEqual([r.mark for r in rows],sorted([r.mark for r in rows],reverse=True)); self.assertTrue(page[0].box); self.assertEqual([r.sub for r in rows if r.box],['FTP for Vita','VitaConnectEverywhere'])
            self.assertFalse(any('QuickMenuReborn)' in str(r.text)+str(r.sub) for r in rows)); self.assertTrue(all(r.sub and r.sub!=r.text for r in rows)); self.assertEqual(any(r.sub=='DolceWiFi' for r in rows),wifi,model)
class Themes(Base):
    def test_each_has_its_pictures_and_a_home(self):
        import re
        v=self.app(); homes={h.id for h in v.g.HOMES.values()}; src=open(ROOT+'/scripts/themes.py').read()
        for t in v.g.ui.themes.values():
            self.assertIn(v.g.HOME_OF[t.id],homes)
            for f in ('icons','word','word_big','holo','holo_big','dot'): self.assertTrue(os.path.exists(f'{ROOT}/AUTOPLUG2/imgs/themes/{t.id}/{f}.png'),(t.id,f))
            m=re.search(r'"%s": \(\(([\d, ]+)\), \(([\d, ]+)\)\)'%t.id,src)
            if m: self.assertEqual([[int(x) for x in g.split(',')] for g in m.groups()],[list(t.cyan.values()),list(t.magenta.values())],t.id)
        for l in ('ITALIAN','KOREAN'):
            v=self.app(lang=l)
            for h in homes: self.assertNotIn('RT_HOME',v.g.home_name(h))
class Choices(Base):
    def test_x_opens_them_all_and_sides_step(self):
        v=self.app(lang='ITALIAN'); v.lua.execute('POP={} local p=popup_menu popup_menu=function(t,i,b,o) POP[#POP+1]={t=t,n=#i,at=o and o.at} return p(t,i,b,o) end')
        size=v.g.ui.size; v.play('menu_settings()',['','down','','accept','','','down','','accept','','','cancel','cancel']); self.assertEqual(len(v.g.POP),1); self.assertEqual(v.g.POP[1].n,5); self.assertNotEqual(v.g.ui.size,size)
        now=v.g.ui.size; v.play('menu_settings()',['','down','','accept','','','down','','cancel','','','cancel','cancel']); self.assertEqual(v.g.ui.size,now); v.play('menu_settings()',['','down','','right','','cancel']); self.assertNotEqual(v.g.ui.size,now); self.assertEqual(len(v.g.POP),2)
        v.play('menu_settings()',['','down','','down','','down','','accept','']+['down','']*4+['accept','','','cancel']); self.assertEqual(v.g.ui.theme,'neon'); self.assertEqual(v.g.POP[3].n,9)
    def test_buttons_keep_an_exchange(self):
        v=self.app()
        for a in ('accept','cancel','triangle','square'):
            for b in list(v.g.input.choices(a).values()): v.g.input.give(a,b); self.assertEqual(v.g.input.button(a),b); self.assertEqual(len({v.g.input.button(x) for x in ('accept','cancel','triangle','square')}),4)
class Heads(Base):
    def test_no_letter_that_the_font_lacks(self):
        bad=[]
        for d,_,fs in os.walk(f'{ROOT}/AUTOPLUG2'):
            for f in fs:
                if f.endswith(('.lua','.md','.txt')) and '\u014d' in open(f'{d}/{f}',encoding='utf-8',errors='replace').read(): bad.append(f)
        self.assertEqual(bad,[])
    def test_l_on_the_home_page(self):
        v=self.app(lang='ITALIAN'); v.lua.execute('exit_bye_bye=function() end INI["LOOK/home"]="theme"'); was=v.g.home_now().id; seen=[]
        for _ in range(9): v.g.home_next(); seen.append(v.g.home_now().id)
        self.assertEqual(len(set(seen)),9); self.assertEqual(seen[-1],was)
        v.play('dofile("menu.lua")',['','','l','','']); self.assertEqual(v.g.home_now().id,seen[0])
    def test_names_and_notes(self):
        for l in('ITALIAN','JAPANESE','GERMAN'):
            v=self.app(lang=l)
            for k in('RT_H_PLUGINS','RT_H_CONSOLE','RT_H_SETTINGS','RT_QM_BUTTONS'): self.assertTrue(v.g.ui.note_of(v.g.T(k)),(l,k)); self.assertIsNotNone(v.g.ui.icon_of(v.g.T(k)),(l,k))
class Lumi(Base):
    def test_both_versions(self):
        v=self.app(); by={a.id:a for a in v.g.apps.values()}; ui,old=by['LUMIVITA2'],by['LUMIVITA1']
        self.assertTrue(v.g.app_can_follow(ui)); self.assertFalse(v.g.app_can_follow(old)); self.assertNotEqual(v.g.app_key(ui),v.g.app_key(old)); self.assertIsNone(v.g.app_newest(old,True))
        v.lua.execute('HERE={} game.exists=function(i) return HERE[i]==true end game.install=function(p) HERE[p:match("([%w]+)%.vpk$")]=true return 1 end change=false'); v.net=True; v.g.app_get(old); v.g.app_get(ui); self.assertTrue(v.g.game.exists('LUMIVITA1') and v.g.game.exists('LUMIVITA2'),v.msgs); c=self.cfg(v); self.assertEqual(c.lower().count('lumivita.skprx'),1); self.assertIn('ux0:tai/lumivita.skprx',c.split('*KERNEL')[1].split('*')[0]); self.assertTrue(v.g.change)
class New(Base):
    def test_options_of_the_catalogue(self):
        v=self.app(files=['ur0:tai/DMR.skprx']); self.add(v,'DMR'); v.lua.execute('local n=newScroll newScroll=function(t,l) LAST=t return n(t,l) end'); go=lambda k:(v.play('autoplugin()',['','start','']+k+['','cancel','','','cancel']),[r for r in v.g.LAST.values() if not r.head])[1]
        a=go([]); self.assertEqual(len(go(['down']*3+['right'])),1); self.assertEqual(go([])[0].isgroup,True)  # only the active ones: the folder of DMR
        self.assertGreater(len(go(['up','accept'])),20); self.assertEqual((v.g['__VIEW'],v.g['__ORDER'],v.g.essentials_on()),(1,1,True))
        go(['down']*4+['left']); self.assertFalse(v.g.essentials_on()); self.assertEqual(len([r for r in v.g.LAST.values() if r.head and r.box]),0)
    def test_pages_open_and_close_from_their_row(self):
        v=self.app(); v.lua.execute('Z={} local z=ui.zoom ui.zoom=function(f,t,c,...) Z[#Z+1]=(c and "-" or "+")..t return z(f,t,c,...) end'); v.play('plugins_menu()',['','accept','','','cancel','','','cancel']); z=list(v.g.Z.values()); self.assertEqual(len(z),2,z); self.assertEqual(z[0][1:],z[1][1:]); self.assertEqual((z[0][0],z[1][0]),('+','-'))
        v.lua.execute('Z={} ui.anim=false'); v.play('plugins_menu()',['','accept','','cancel','','cancel']); v.play('menu_settings()',['','cancel'])
    def test_before_the_restart(self):
        v=self.app(); self.assertEqual([list(w['keys'].values()) for w in v.g.restart_ways().values()],[['l'],[],['r+ps+power']])
        v.lua.execute('tai.put("KERNEL","ur0:tai/taizeppelin.skprx")'); v.write('ur0:tai/zeppelin/settings.txt','graphic=triangle\ntext=off\n'); self.assertEqual(list(v.g.restart_ways()[2]['keys'].values()),['triangle'])
        v.play('R=restart_page()',['','','accept','']); self.assertTrue(v.g.R); v.play('R=restart_page()',['','','cancel','']); self.assertFalse(v.g.R); v.g.device_set('PlayStation TV')
        v.lua.execute('change=true')
        with self.assertRaises(Exception) as e: v.play('exit_bye_bye()',['']*3+['accept']+['']*9)
        self.assertIn('RESTART',str(e.exception))
        v.lua.execute('change=true')
        with self.assertRaises(Exception) as e: v.play('exit_bye_bye()',['']*3+['cancel']+['']*9)
        self.assertIn('EXIT',str(e.exception))
    def test_withdrawn_plugin_leaves(self):
        for a in (1,0):
            v=self.app(BASE+'*main\nur0:tai/rtlivearea.suprx\n',files=['ur0:tai/rtlivearea.suprx']); v.answer=a; v.g.plugins_refresh(); self.assertEqual('rtlivearea' in self.cfg(v),a==0); self.assertEqual(sum('RtLiveArea' in str(m) for m in v.msgs),1); self.assertFalse([p for p in v.g.hub_plugins().values() if 'RtLiveArea' in p.name])
    def test_a_finished_plugin_does_not_become_a_trial_by_itself(self):
        for a in (0,1):
            v=self.app(); self.add(v,'SETTINGSDEPLOY'); v.write('ur0:tai/settingsdeploy.suprx','SCEold'); v.lua.execute('INI["PLUGV/INSTALLP_DESC_SETTINGSDEPLOY"]="0002"'); v.answer=a; v.msgs.clear(); v.g.plugins_refresh(); self.assertTrue(any('DEV' in str(m) for m in v.msgs)); self.assertEqual(v.read('ur0:tai/settingsdeploy.suprx')!='SCEold',a==1)
    def test_buttons_change_place_and_never_go(self):
        v=self.app(); I=v.g.input
        every=[a for f in I.families.values() for a in f.values()]; usual=sorted(I.button(x) for x in every); self.assertEqual(len(set(usual)),8)
        for a in every:
            for _ in range(5): I.step(a,1); self.assertEqual(sorted(I.button(x) for x in every),usual)
        I.usual(); self.assertFalse(I.changed())
    def test_the_panel_opens_from_every_page(self):
        v=self.app(); v.lua.execute('N=0 local q=quick_panel quick_panel=function() N=N+1 return q() end')
        for i,p in enumerate(('autoplugin()','menu_settings()','plugins_menu()','news_page()','app_manager()','downloads()','games_menu()','pluginsmanager()','know_menu()'),1): v.play(p,['','select','','cancel','']+['cancel']*2); self.assertEqual(v.g.N,i,p)
    def test_notes_stay_here(self):
        v=self.app(files=['ur0:tai/mine.skprx']); r=self.rec(v,'DMR'); v.g.note_set(r,'segreto mio'); self.assertEqual(v.g.note_of(r),'segreto mio'); self.assertEqual(len(v.g.notes_list()),1); self.assertNotIn('segreto',v.g.report_text()); self.assertNotIn('segreto',v.g.report_link('CRASH','non parte'))
        v.g.note_set(r,''); self.assertEqual(len(v.g.notes_list()),0)
    def test_report_link_fits(self):
        v=self.app(lang='RUSSIAN')
        for t in ('si chiude quando apro il catalogo '*20,'\u0416'.encode().decode('latin-1')*300,'a&b=c#d%'):
            u=v.g.report_link('INSTALL',t); self.assertLessEqual(len(u),440); self.assertTrue(u.startswith('https://github.com/SilverCrow2323/AutoPlugin-Rt3/issues/new?title=')); self.assertNotIn(' ',u); self.assertTrue(v.g.qr_make(u))
    def test_only_what_works_here(self):
        v=self.app(); names=lambda:{r.KEY for r in v.g.hub_plugins().values()}|{m.obj.KEY for g in v.g.GROUPS.values() for m in g.members.values()}
        self.assertNotIn('INSTALLP_DESC_DOLCEPOLCE',names()); v.g.device_set('PlayStation TV'); self.assertIn('INSTALLP_DESC_DOLCEPOLCE',names()); self.assertEqual(v.g.hw.model(),'PlayStation TV'); v.g.device_set(''); self.assertEqual(v.g.hw.model(),'Vita Fat')
        v.g.device_filter_set(False); self.assertIn('INSTALLP_DESC_DOLCEPOLCE',names())
    def test_homes_open_every_place(self):
        for h in ('tiles','classic','card','strip','dash','orbit','term','slats','nexus'):
            v=self.app(); v.g.home_set(h); v.lua.execute('INI["WARNING/hide"]="1" WENT={} for i=1,6 do PLACES[i].funct=function() WENT[#WENT+1]=i end end'); keys=['']
            for k in ('right','right','right','right','right','right','down','down','down','down','down','left','up'): keys+=[k,'','accept','']
            v.play('dofile("menu.lua")',keys); self.assertEqual(len(set(v.g.WENT.values())),6,h)
    def test_after_an_update_only_the_new_ones_are_unread(self):
        v=self.app(); self.assertGreater(v.g.news_unread(),3); v.g.news_settle(); first=v.g.news_unread(); n=v.g.news_list()[1]; self.assertEqual(first,sum(x.date==n.date for x in v.g.news_list().values())); v.lua.execute(f'INI["NEWS/{n.id}"]="{n.rev}"'); v.g.news_settle(); self.assertEqual(v.g.news_unread(),first-1)
    def test_three_adrenaline(self):
        v=self.app(); v.play('adrenaline_page()',['','down','','down','','cancel']); v.play('adrenaline_page()',['','right','','right','','cancel'])
class Manager(Base):
    G=[('PCSB00245','Persona 4 Golden'),('VITASHELL','VitaShell'),('PSPEMUCFW','Adrenaline'),('RTAP00001','AutoPlugin Rt')]
    def vita(self,cfg=BASE,**k):
        v=App(cfg,games=self.G,**k); self.addCleanup(v.close)
        for i,_ in self.G: v.write(f'ux0:app/{i}/eboot.bin','x'*5000); v.write(f'ux0:app/{i}/sce_sys/param.sfo','sfo')
        v.write('ux0:app/VITASHELL/sce_sys/package/head.bin','old id'); v.write('ux0:app/PCSB00245/sce_pfs/files.db','1'); v.write('uma0:x','1'); v.write('ux0:rePatch/PCSB00245/a.bin','mod'); v.write('ux0:patch/PCSB00245/eboot.bin','upd')
        v.write('ux0:user/00/savedata/PCSB00245/data.bin','save'); v.write('ux0:data/VitaShell/x','1'); v.write('ux0:data/OldGame/big','y'*9000); v.write('ux0:data/VitaGrafix/config.txt','1')
        v.write('ux0:patch/PCSE99999/eboot.bin','old'); v.write('ux0:user/00/savedata/PCSE88888/s','1'); return v
    def item(self,v,i): return next(a for a in v.g.am_list().values() if a.id==i)
    def test_lists(self):
        v=self.vita(); inst=v.g.am_list(); self.assertEqual({a.id:a.kind for a in inst.values()},{'PCSB00245':'game','VITASHELL':'app','PSPEMUCFW':'app','RTAP00001':'app'})
        d={x.name:x.owner for x in v.g.am_datafolders(inst).values()}; self.assertEqual(d['VitaShell'].app.id,'VITASHELL'); self.assertIsNone(d['OldGame']); self.assertEqual((d['VitaGrafix'].plugin,d['VitaGrafix'].active),('VitaGrafix.suprx',False)); self.assertNotIn('AUTOPLUGRT',d)
        self.assertEqual({(x.name,bool(x.save)) for x in v.g.am_leftovers(inst).values()},{('PCSE99999',False),('PCSE88888',True)})
    def test_what_has_no_bubble(self):
        v=self.vita(); v.write('uma0:app/PCSE00120/eboot.bin','x'*70); v.write('uma0:app/PCSE00120/sce_sys/param.sfo','sfo'); v.write('uma0:patch/PCSE00120/a','1'); v.write('uma0:app/ABCD00001/eboot.bin','x'); v.write('uma0:app/ABCD00001/sce_sys/param.sfo','sfo'); v.write('uma0:app/junk/a','1')
        v.write('uma0:pspemu/ISO/Game One.cso','z'*50); v.write('uma0:pspemu/ISO/notes.txt','z'); v.write('uma0:pspemu/PSP/GAME/SLES00001/EBOOT.PBP','p'); inst=v.g.am_list()
        v.lua.execute('game.info=function(p) if p:find("PCSE00120") then return {TITLE="Uncharted",APP_VER="01.00"} end end'); L={x.title:x for x in v.g.am_loose(inst).values()}
        self.assertEqual({k:(x.kind,x.mem) for k,x in L.items()},{'Uncharted':('game','uma0:'),'ABCD00001':('app','uma0:'),'Game One':('psp','uma0:'),'SLES00001':('psp','uma0:')})
        self.assertNotIn('PCSE00120',{x.name for x in v.g.am_leftovers(inst).values()}) # its update is not something left behind
        v.lua.execute('SEEN={} local p=screen.print screen.print=function(x,y,t,...) SEEN[tostring(t)]=true return p(x,y,t,...) end'); v.play('app_manager()',['']*3+['r']+['']*3+['r','','accept','','','cancel','','cancel']); self.assertTrue({'Uncharted','Game One'}<=set(v.g.SEEN.keys()))
    def test_vpk_with_data(self):
        v=self.vita(); a=self.item(v,'VITASHELL'); ok,p=v.g.am_make_vpk(a,'uma0:',v.lua.table_from(['ux0:data/VitaShell'])); self.assertTrue(ok,p); z=zipfile.ZipFile(v.path(p)); self.assertEqual(set(z.namelist()),{'eboot.bin','sce_sys/param.sfo','VitaShell/x','autoplugin_data.txt'}); self.assertEqual(z.read('autoplugin_data.txt'),b'VitaShell=ux0:data/\n')
        # another console: installed, and its data go back. Those that are there already stay
        w=self.vita(); z.extractall(w.path('ux0:app/VITASHELL')); w.write('ux0:data/VitaShell/x','mine'); b=self.item(w,'VITASHELL'); done,stay=w.g.vpk_data_put(b); self.assertEqual((done,len(stay)),(0,1)); self.assertEqual(w.read('ux0:data/VitaShell/x'),'mine')
        os.remove(w.path('ux0:data/VitaShell/x')); os.rmdir(w.path('ux0:data/VitaShell')); done,stay=w.g.vpk_data_put(b); self.assertEqual((done,len(stay)),(1,0)); self.assertEqual(w.read('ux0:data/VitaShell/x'),'1'); self.assertFalse(os.path.exists(w.path('ux0:app/VITASHELL/autoplugin_data.txt'))); self.assertEqual(len(w.g.vpk_data(b)),0)
        w.write('ux0:app/VITASHELL/autoplugin_data.txt','../x=ux0:data/\n..=ux0:data/\nq=vs0:app/\n'); self.assertEqual(len(w.g.vpk_data(b)),0)
    def test_vpk_of_a_game(self):
        v=self.vita(); g=self.item(v,'PCSB00245'); v.write('ux0:app/PCSB00245/sce_sys/package/head.bin','h'); self.assertTrue(v.g.am_can_vpk_game(g)); self.assertFalse(v.g.am_can_vpk_game(self.item(v,'VITASHELL'))); self.assertFalse(v.g.am_can_vpk_game(self.item(v,'RTAP00001')))
        ok,p=v.g.am_make_vpk(g,'uma0:'); self.assertTrue(ok,p); self.assertEqual(set(zipfile.ZipFile(v.path(p)).namelist()),{'eboot.bin','sce_sys/param.sfo','sce_sys/package/head.bin','sce_pfs/files.db'}); self.assertTrue(os.path.exists(v.path('ux0:app/PCSB00245/eboot.bin')))
        n=self.vita(); n.lua.execute('files.size=function(p) return 5000000000 end FREE=90000000000'); w=n.g.am_make_vpk(self.item(n,'PCSB00245'),'uma0:'); self.assertFalse(w[0]); self.assertIn('4 GB',w[1])
    def test_patch_on_and_off(self):
        v=self.vita(); on=[x for x in v.g.am_addons('PCSB00245').values()]; self.assertEqual({(x.kind.dir,x.active) for x in on},{('patch',True),('rePatch',True)})
        x=next(x for x in on if x.kind.dir=='rePatch'); self.assertTrue(v.g.am_toggle(x)); self.assertFalse(os.path.exists(v.path('ux0:rePatch/PCSB00245')))
        x=next(x for x in v.g.am_addons('PCSB00245').values() if x.kind.dir=='rePatch'); self.assertFalse(x.active); self.assertTrue(v.g.am_toggle(x)); self.assertEqual(v.read('ux0:rePatch/PCSB00245/a.bin'),'mod')
    def test_vpk(self):
        import zipfile
        v=self.vita(); self.assertFalse(v.g.am_can_vpk(self.item(v,'PCSB00245'))); self.assertFalse(v.g.am_can_vpk(self.item(v,'RTAP00001'))); a=self.item(v,'VITASHELL'); self.assertTrue(v.g.am_can_vpk(a))
        ok,p=v.g.am_make_vpk(a,'uma0:'); self.assertTrue(ok,p); self.assertEqual(set(zipfile.ZipFile(v.path(p)).namelist()),{'eboot.bin','sce_sys/param.sfo'})
        v.lua.execute('files.makezip=function(z,l) PY.makezip(z,{"ux0:app"}) end' if 0 else 'FREE=10'); self.assertFalse(v.g.am_make_vpk(a,'uma0:')[0])
    def test_copy_between_ux0_and_uma0_is_verified_and_keeps_source(self):
        v=self.vita(); a=self.item(v,'VITASHELL')
        source=v.path('ux0:app/VITASHELL/eboot.bin')
        original=open(source,'rb').read()
        self.assertTrue(v.g.am_copy(a,'uma0:'))
        target_path='uma0:app/VITASHELL'
        target=v.path('uma0:app/VITASHELL/eboot.bin')
        self.assertTrue(os.path.isfile(target))
        self.assertEqual(open(target,'rb').read(),original)
        self.assertEqual(open(source,'rb').read(),original)
        self.assertFalse(v.g.am_copy(a,'uma0:'))
    def test_umao_link_bubble_cannot_be_copied_or_moved(self):
        v=self.vita(); a=self.item(v,'VITASHELL')
        v.write('ux0:app/VITASHELL/umadiver.txt','UMAO!')
        self.assertFalse(v.g.am_copy(a,'uma0:'))
        self.assertFalse(v.g.am_move(a,'uma0:',True))
        self.assertTrue(os.path.isfile(v.path('ux0:app/VITASHELL/eboot.bin')))
        self.assertFalse(os.path.exists(v.path('uma0:app/VITASHELL')))
    def test_move_both_directions(self):
        v=self.vita(); a=self.item(v,'VITASHELL')
        self.assertTrue(v.g.am_move(a,'uma0:'))
        self.assertTrue(os.path.isfile(v.path('uma0:app/VITASHELL/eboot.bin')))
        self.assertFalse(os.path.exists(v.path('ux0:app/VITASHELL')))
        self.assertTrue(v.g.am_move(a,'ux0:'))
        self.assertTrue(os.path.isfile(v.path('ux0:app/VITASHELL/eboot.bin')))
        self.assertFalse(os.path.exists(v.path('uma0:app/VITASHELL')))
    def test_move_and_uninstall(self):
        v=self.vita(); a=self.item(v,'VITASHELL'); self.assertTrue(v.g.am_move(a,'uma0:')); self.assertTrue(os.path.isfile(v.path('uma0:app/VITASHELL/eboot.bin'))); self.assertFalse(os.path.exists(v.path('ux0:app/VITASHELL')))
        self.assertTrue(v.g.am_uninstall(a,v.g.am_list())); self.assertFalse(os.path.exists(v.path('uma0:app/VITASHELL'))); self.assertFalse(os.path.exists(v.path('ux0:data/VitaShell'))); self.assertTrue(os.path.exists(v.path('ux0:data/OldGame')))
        g=self.item(v,'PCSB00245'); self.assertTrue(v.g.am_uninstall(g,v.g.am_list())); self.assertTrue(os.listdir(v.path('ux0:data/AUTOPLUGRT/saves/PCSB00245'))); self.assertFalse(os.path.exists(v.path('ux0:rePatch/PCSB00245')))
        self.assertTrue(os.path.exists(v.path('ux0:patch/PCSE99999')))
    def test_answering_no_changes_nothing(self):
        v=self.vita(); v.answer=0; self.assertFalse(v.g.am_uninstall(self.item(v,'VITASHELL'),v.g.am_list())); self.assertTrue(os.path.exists(v.path('ux0:app/VITASHELL/eboot.bin')))
        v.play('cleaner()',['accept','r','accept','cancel']); self.assertTrue(os.path.exists(v.path('ux0:data/OldGame/big')))
    def test_screens(self):
        v=self.vita(); v.play('app_manager()',['']*30+['accept']+['down']*8+['cancel','r','square','accept','cancel','cancel'])
        v.play('cleaner()',['']*20+['r','square','start','down','accept','cancel']); self.assertIn('=',v.read('ux0:data/AUTOPLUGRT/links.txt'))
        v.play('cleaner()',['r','accept','cancel'])
class Look(Base):
    def test_themes_sizes_and_warning(self):
        for th in ('rt','classic','ap2','mega','neon','phosphor','wires','wave','sakura'):
            v=self.app(); v.lua.execute(f'INI["LOOK/theme"]="{th}" INI["LOOK/size"]="120"'); self.assertEqual(v.start(['','accept','down','up','right','left']),'open'); self.assertEqual(v.g.ui.theme,th)
        v=self.app(); v.play('menu_settings()',['r','down','down','accept','down','accept','cancel']); self.assertTrue(any(k.startswith('LOOK') for k in v.g.INI))
    INTROS='rips','burst','term','puzzle','tube','warp'
    def test_intro(self):
        catch='INI["LOOK/intro"]="1" pc=pcall pcall=function(...) local r={pc(...)} if not r[1] and not tostring(r[2]):find("End") then BAD=tostring(r[2]) end return unpack(r) end'
        for n in self.INTROS:
            v=self.app(); v.lua.execute(catch); one=f'INTRO_ONLY="{n}" dofile("scripts/intro.lua")'
            v.play(one,['']*400); self.assertTrue(40<=len(v.keys)<=230,(n,len(v.keys))); self.assertIsNone(v.g.INTRO_ONLY)
            for at in (3,60,150): v.play(one,['']*at+['accept','x','x']); self.assertEqual(v.keys,['x','x'],(n,at))
            v.lua.execute(f'INI["LOOK/intros"]="{n}"'); self.assertEqual(v.start(['']*360),'open'); self.assertIsNone(v.g.BAD); self.assertEqual(v.lua.eval('INI["LOOK/introlast"]'),n)
    def test_waves_colour(self):
        W='ux0:data/waveparam.txt'; v=self.app(); d=ROOT+'/AUTOPLUG2/resources/waves/'; got=[]
        for w in v.g.WAVES.values():
            t=open(d+w[1].replace(' ','_').lower()+'.txt').read(); c={}
            for n,x in re.findall(r'(\S*color)\.[rgb] ([\d.]+)',t): c.setdefault(n,[]).append(min(255,round(float(x)*255)))
            here={tuple(x[i:i+3]) for x in c.values() for i in range(0,len(x),3)}; want=tuple(bytes.fromhex(w[2]))
            if w[1] in('Orange','Yellow'): self.assertTrue(any(max(x) and all(abs(a/max(x)-b/255)<.03 for a,b in zip(x,want)) for x in here),w[1])
            else: self.assertIn(want,here,w[1])
        v.lua.execute('local m=ui.menu ui.menu=function(t,b,...) LIST=b return m(t,b,...) end osk.init=function() return "#ff00a0" end change=false')
        on=lambda:[x.text for x in v.g.LIST().values() if x.picked]
        self.assertIsNotNone(v.g.wave_menu); v.answer=1
        v.play('wave_menu()',['','accept','cancel']); self.assertEqual(v.lua.eval('INI["LOOK/wavehex"]'),'FF00A0'); self.assertEqual(len(on()),1); self.assertTrue(v.g.LIST()[1].picked); self.assertIn('set_value',v.read(W))
        v.play('wave_menu()',['','down','down','down','accept','cancel']); self.assertEqual(on(),['Dalia']); self.assertEqual(v.read(W),open(d+'dalia.txt').read())
        self.assertEqual(v.g.LIST()[1].hex,'FF00A0')
    def test_companion(self):
        import zipfile,io
        b=io.BytesIO(); z=zipfile.ZipFile(b,'w'); z.writestr('eboot.bin',os.urandom(3000)); z.close(); good=b.getvalue(); page=b'<html>'+b'x'*3000
        def put(v,p,t): v.write(p,''); open(v.path(p),'wb').write(t)
        v=self.app(); put(v,'ux0:data/a.vpk',good); self.assertTrue(v.g.vpk_whole('ux0:data/a.vpk'))
        broken=good.replace(b'PK\x01\x02',b'XX\x01\x02',1)
        for bad in (page,good[:2000],broken,b''): put(v,'ux0:data/b.vpk',bad); self.assertFalse(v.g.vpk_whole('ux0:data/b.vpk'))
        self.assertFalse(v.g.vpk_whole('ux0:data/none.vpk')); self.assertIsNone(v.g.plugin_companion(self.rec(v,'COMBOPEEL')))
        for body,n in ((good,1),(page,0)):
            v=self.app(); put(v,'ux0:data/body.bin',body)
            v.lua.execute('http_file=function(u,d) URL=u local a=io.open("ux0:data/body.bin","rb") local t=a:read("*a") a:close() local o=io.open(d,"wb") o:write(t) o:close() return true end')
            v.msgs.clear(); v.g.plugin_install_app(self.rec(v,'VITAPAD')); self.assertEqual(len(v.g.INSTALLED),n,v.msgs); self.assertEqual(len(v.msgs),1-n); self.assertEqual(v.g.URL,'https://github.com/carlelieser/vitapad/releases/latest/download/vitapad.vpk')
    def test_http_download_rejects_content_length_mismatch(self):
        v=self.app()
        v.lua.execute('http.download=function(u,d) local f=io.open(d,"wb"); f:write("SCE\\\\0"..string.rep("x",8)); f:close(); return {headers={status_code=200,content_length=99}} end')
        self.assertFalse(v.g.http_file("https://example.invalid/plugin.suprx","ux0:data/plugin.suprx"))
    def test_crash_record(self):
        W='ux0:data/AUTOPLUGRT/where.txt'; v=self.app(); g=v.g; v.msgs.clear(); many=lambda:list(g.crash_files().values())
        g.rt_trail('Plugins'); g.rt_trail('installing X.vpk'); self.assertIn('installing X.vpk',v.read(W)); had=len(many())
        v.write('ux0:data/psp2core-1700-0x01-eboot.bin.psp2dmp','x'); g.rt_trail_start(); n=many(); self.assertEqual(len(n),had+1)
        t=g.crash_read(n[0]); self.assertIn('psp2core-1700',t); self.assertIn('Plugins',t); g.crash_notice(); self.assertIn('installing X.vpk',str(v.msgs[-1])); k=len(v.msgs); g.crash_notice(); self.assertEqual(len(v.msgs),k)
        g.rt_trail('Settings'); g.rt_trail_start(); g.crash_notice(); self.assertEqual(len(v.msgs),k)  # the same dump: closed from outside, nothing is said
        g.rt_trail_end(); m=len(many()); g.rt_trail_start(); self.assertEqual(len(many()),m)
        self.assertIn('LAST STEPS',g.report_text()); v.play('report_menu()',['','down','down','down','accept','','accept','cancel','cancel','cancel'])
    def test_intro_changes(self):
        v=self.app(); last=lambda:v.lua.eval('INI["LOOK/introlast"]'); go=lambda:(v.play('local t=os.time os.time=function() N=(N or 7)*31%99991 return N end dofile("scripts/intro.lua") os.time=t',['','accept','']),last())[1]
        seen=[go() for _ in range(60)]; self.assertEqual(set(seen),set(self.INTROS)); self.assertTrue(all(a!=b for a,b in zip(seen,seen[1:])))
        v.lua.execute('INI["LOOK/intros"]="term,tube"'); self.assertEqual({go() for _ in range(12)},{'term','tube'})
        v.lua.execute('INI["LOOK/intros"]="gone"'); self.assertIn(go(),self.INTROS)
    # ---- Tai Zeppelin and this app know the same things
    def test_order_of_the_plugins(self):
        c='*KERNEL\nur0:tai/taizeppelin.skprx\n#note\nur0:tai/a.skprx\n#ur0:tai/b.skprx\n\nur0:tai/c.skprx\n*main\nur0:tai/henkaku.suprx\n*NPXS10015\nur0:tai/henkaku.suprx\n*NPXS10016\nur0:tai/henkaku.suprx\n'
        v=self.app(c,files=['ur0:tai/a.skprx','ur0:tai/c.skprx'])
        v.play('pluginsmanager()',['down']*3+['triangle','up','up','accept','cancel']); self.assertIn('ur0:tai/taizeppelin.skprx\n#note\nur0:tai/c.skprx\nur0:tai/a.skprx\n\n#ur0:tai/b.skprx\n*main',self.cfg(v)); self.assertTrue(v.g.change)
        v.play('pluginsmanager()',['down','triangle','r','cancel','cancel']); self.assertIn('#note\nur0:tai/c.skprx\nur0:tai/a',self.cfg(v))
        n=len(v.msgs); v.play('pluginsmanager()',['triangle','r','accept','cancel']); self.assertTrue(any('taizeppelin' in str(m) for m in v.msgs[n:]),v.msgs)      # its author wants it first: said, not forbidden
        n=len(v.msgs); v.play('pluginsmanager()',['down']*4+['triangle','cancel']); self.assertGreater(len(v.msgs),n)
    def test_the_same_knowledge(self):
        import re,subprocess,shutil
        Z=os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),'zeppelin'); v=self.app(BASE,lang='ITALIAN'); know=v.g.zeppelin_knowledge(); rows=[l.split('\t') for l in know.split('\n')]
        head=open(Z+'/src/clash.h').read(); inside={tuple(sorted(m[:2])):m[2] for m in re.findall(r'\{ "([^"]+)", "([^"]+)", (\d) \}',head)}; given={tuple(sorted(r[1:3])):r[3] for r in rows if r[0]=='C'}
        self.assertEqual({k:x for k,x in inside.items() if k in given},given); self.assertTrue(all('lcd' in ''.join(k) for k in set(inside)-set(given)),set(inside)-set(given))       # tools/clash.py was run
        self.assertEqual([r[1:6] for r in rows if r[0]=='O'],[list(m) for m in re.findall(r"\{ '(\w)', \"([^\"]*)\", \"([^\"]*)\", \"([^\"]*)\", \"([^\"]*)\" \}",head)])
        names={r[1] for r in rows if r[0]=='P'}
        for p in v.g.plugins.values(): self.assertIn(p.path.lower(),names)
        self.assertTrue(all(len(r)==8 and r[7] for r in rows if r[0]=='P')); self.assertLess(len(know.encode('latin1')),0x30000-64); self.assertLess(len(rows),1600)
        # and the same answer to "why"
        cfg='*KERNEL\nur0:tai/taizeppelin.skprx\nur0:tai/ds3ext.skprx\nur0:tai/nonpdrm.skprx\nur0:tai/nonpdrm_un.skprx\nur0:tai/sharpscale.skprx\nur0:tai/PSVshell.skprx\nux0:tai/x.skprx\nur0:tai/mine.skprx\nur0:tai/other.skprx\n*main\nur0:tai/henkaku.suprx\n*NPXS10015\nur0:tai/henkaku.suprx\n*NPXS10016\nur0:tai/henkaku.suprx\n'
        bad=[('ds3ext.skprx','8002D003','RT_PS_NEEDS'),('nonpdrm_un.skprx','8002D014','RT_PS_TWICE'),('sharpscale.skprx','8002D005','RT_PS_MEMORY'),('mine.skprx','8002D003','RT_PS_NEEDS'),('other.skprx','80020099','RT_PS_ERROR')]
        files=['ur0:tai/'+x for x in ('taizeppelin.skprx','ds3ext.skprx','nonpdrm.skprx','nonpdrm_un.skprx','sharpscale.skprx','PSVshell.skprx','mine.skprx','other.skprx','henkaku.suprx')]; good=cfg.replace('ur0:tai/other.skprx\n','').replace('ur0:tai/ds3ext.skprx\n','')
        v=self.app(cfg,files=files,lang='ITALIAN'); v.write('ur0:tai/zeppelin/config.good',good); BIN='/tmp/zeppelin_why'
        subprocess.run(['cc','-std=gnu11','-w','-o',BIN]+[Z+'/'+x for x in ('tests/host.c','src/core.c','src/check.c','src/ui.c')],check=True)
        with tempfile.TemporaryDirectory() as d:
            os.makedirs(d+'/ur0:/tai/zeppelin'); w=lambda p,t:open(d+'/ur0:/tai/'+p,'wb').write(t)
            for f in files: w(f[8:],b'x')
            w('config.txt',cfg.encode()); w('zeppelin/config.good',good.encode()); w('zeppelin/lang.txt',b'it'); w('zeppelin/know.txt',v.g.zeppelin_knowledge().encode('latin1'))
            w('zeppelin/boot.txt',('ZEPPELIN 1\n'+''.join(f'> {i} K ur0:tai/{f}\n= {i} {r} 00000000\n' for i,(f,r,_) in enumerate(bad,1))+'> 9 K ux0:tai/x.skprx\n= 9 80010002 00000000\nDONE\n').encode())
            out=subprocess.run([BIN,d,'-1',''],capture_output=True,env={**os.environ,'WHY':'1'}).stdout.decode()
        for f,_,why in bad+[('x.skprx','','RT_PS_MISSING')]:
            path=('ux0:tai/' if f=='x.skprx' else 'ur0:tai/')+f; mine=v.g.zeppelin_cause(path,why).encode('latin1').decode(); there=re.search(re.escape(path)+r' \(KERNEL\): [^\n]*\n   ([^\n]*)',out)[1]; self.assertTrue(there.startswith(mine),(f,mine,there))
    def test_zeppelin(self):
        v=self.app('*KERNEL\nur0:tai/taizeppelin.skprx\nur0:tai/mine.skprx\n\n*main\nur0:tai/henkaku.suprx\n\n*NPXS10015\nur0:tai/henkaku.suprx\n\n*NPXS10016\nur0:tai/henkaku.suprx\n')
        v.write('ur0:tai/zeppelin/boot.txt','ZEPPELIN 1\n> 1 K ur0:tai/a.skprx\n= 1 40010A01 00000000\n> 2 K ur0:tai/b.skprx\n= 2 80010002 00000000\n- 0 U ur0:tai/c.suprx\n'); v.write('ur0:tai/zeppelin/boot.1.txt','ZEPPELIN 1\n> 1 K ur0:tai/mine.skprx\n')
        a,b=v.g.zeppelin_log(0),v.g.zeppelin_log(1); self.assertEqual((len(a),a.bad,a[2].why,a[3].skipped),(3,1,'RT_PS_MISSING',True)); self.assertIsNone(a.stuck); self.assertEqual(b.stuck.path,'ur0:tai/mine.skprx')
        v.play('zeppelin_menu()',['','down','down','accept','down','','cancel','down','cancel']); self.assertIn('\nur0:tai/mine',self.cfg(v))
        v.lua.execute('zeppelin_start()'); self.assertIn('\n#ur0:tai/mine.skprx',v.read('ur0:tai/config.txt')); self.assertEqual(v.read('ur0:tai/zeppelin/lang.txt'),'it')
    def test_zeppelin_turns_off_those_with_problems(self):
        v=self.app(BASE.replace('*KERNEL\n','*KERNEL\nur0:tai/taizeppelin.skprx\nur0:tai/b.skprx\n')); v.write('ur0:tai/zeppelin/boot.txt','ZEPPELIN 1\n> 1 K ur0:tai/b.skprx\n= 1 80010002 00000000\nDONE\n'); v.write('ur0:tai/zeppelin/boot.1.txt','ZEPPELIN 1\n> 1 K ur0:tai/mine.skprx\n')
        v.play('zeppelin_menu()',['down']*4+['accept','cancel']); c=self.cfg(v); self.assertIn('\n#ur0:tai/b.skprx\n#ur0:tai/mine.skprx',c); self.assertIn('\nur0:tai/taizeppelin.skprx',c)
    def test_old_name_is_replaced(self):
        v=self.app(BASE.replace('*KERNEL\n','*KERNEL\nur0:tai/pitstop.skprx\n'),files=['ur0:tai/pitstop.skprx']); v.lua.execute('zeppelin_start()'); c=self.cfg(v); self.assertNotIn('pitstop',c); self.assertIn('*KERNEL\nur0:tai/taizeppelin.skprx',c)
    def test_zeppelin_goes_first(self):
        v=self.app(BASE,files=['ur0:tai/mine.skprx']); self.assertTrue(self.add(v,'ZEPPELIN')); self.assertIn('*KERNEL\nur0:tai/taizeppelin.skprx\nur0:tai/mine',self.cfg(v)); self.assertEqual(v.read('ur0:tai/zeppelin/lang.txt'),'it')
    def test_settings_deploy_asks(self):
        W='ur0:data/settingsdeploy/want.txt'; v=self.app(BASE); g=v.g; g.deploy_start(); self.assertEqual(v.msgs,[]); there=lambda:v.lua.eval('files.exists("%s")'%W)
        src=open(ROOT+'/settingsdeploy/src/page.c',encoding='utf-8').read() if 'WANT_PATH' in open(ROOT+'/settingsdeploy/src/page.c',encoding='utf-8').read() else ''  # 2.0 is not on this branch yet
        for kind,i in re.findall(r'"(app|plugin) (\w+)"',src): self.assertTrue(any((a.id if kind=='app' else a.KEY)==i for a in (g.apps if kind=='app' else g.plugins).values()),i)
        v.write(W,'plugin INSTALLP_DESC_KUBRIDGE\nplugin INSTALLP_DESC_FDFIX\napp NEOVITADB\nplugin NOTHING\n'); v.answer=0; g.deploy_start(); self.assertFalse(there()); self.assertNotIn('kubridge',self.cfg(v)); self.assertEqual(len(v.msgs),1)  # no: nothing
        v.answer=1; v.msgs.clear(); v.write(W,'plugin INSTALLP_DESC_KUBRIDGE\nplugin INSTALLP_DESC_FDFIX\napp NEOVITADB\n'); g.deploy_start(); self.assertIn('kubridge.skprx',self.cfg(v)); self.assertIn('fd_fix.skprx',self.cfg(v)); self.assertEqual(len(v.g.INSTALLED),1); self.assertIn('/NeoVitaDB.vpk',' '.join(v.http)); self.assertIn('Settings Deploy',str(v.msgs[-1]))
        v.msgs.clear(); v.write(W,'plugin INSTALLP_DESC_KUBRIDGE\n'); g.deploy_start(); self.assertEqual(len(v.msgs),1); v.msgs.clear(); v.lua.execute('wlan.isconnected=function() return false end'); n=len(v.http); v.write(W,'app VITASHELL\n'); v.lua.execute('local e=game.exists game.exists=function(i) return i~="VITASHELL" and e(i) end'); g.deploy_start(); self.assertEqual(len(v.msgs),1); self.assertEqual(len(v.http),n)
    def test_toolkit(self):
        S='ux0:user/00/savedata/PCSB00245/'; v=self.app(BASE); g=v.g; v.write(S+'data.bin','x'*300); v.write('ux0:data/AUTOPLUGRT/saves/PCSE09999/20260101-101010/PCSE09999/a.bin','y')
        v.play('saves_menu()',['','down','accept','accept','cancel','cancel']); d=v.path('ux0:data/AUTOPLUGRT/saves/PCSB00245'); self.assertTrue(os.path.isdir(d)); k=os.listdir(d); self.assertEqual(len(k),1); self.assertTrue(os.path.exists(f'{d}/{k[0]}/PCSB00245/data.bin'))
    def test_umao_save_backup_is_automatic_and_incremental(self):
        v=self.app(BASE)
        src='ux0:user/00/savedata/PCSB00245/'
        v.write(src+'data.bin','first save')
        v.write('ux0:app/PCSB00245/umadiver.txt','UMAO!')
        v.write('ux0:data/AUTOPLUGRT/saves/.pending/PCSB00245/interrupted/PCSB00245/data.bin','partial')
        made,failed=v.g.saves_auto_backup()
        self.assertEqual((made,failed),(1,0))
        self.assertFalse(os.path.exists(v.path('ux0:data/AUTOPLUGRT/saves/.pending/PCSB00245/interrupted')))
        root=v.path('ux0:data/AUTOPLUGRT/saves/PCSB00245')
        snapshots=sorted(os.listdir(root))
        self.assertEqual(len(snapshots),1)
        backup=os.path.join(root,snapshots[0],'PCSB00245','data.bin')
        self.assertEqual(open(backup).read(),'first save')
        made,failed=v.g.saves_auto_backup()
        self.assertEqual((made,failed),(0,0))
        v.write(src+'data.bin','second save')
        made,failed=v.g.saves_auto_backup()
        self.assertEqual((made,failed),(1,0))
        self.assertEqual(len(os.listdir(root)),2)
    def test_umao_full_install_registry_is_backed_up(self):
        v=self.app(BASE)
        src='ux0:user/00/savedata/CUSTOM01/'
        v.write(src+'data.bin','full install save')
        v.write('ux0:data/AUTOPLUGRT/umao-saves/PCSB00245.txt','PCSB00245')
        v.write('ux0:app/PCSB00245/sce_sys/param.sfo','sfo')
        v.lua.execute('game.info=function(p) if p=="ux0:app/PCSB00245" then return {INSTALL_DIR_SAVEDATA="CUSTOM01"} end return nil end')
        made,failed=v.g.saves_auto_backup()
        self.assertEqual((made,failed),(1,0))
        root=v.path('ux0:data/AUTOPLUGRT/saves/CUSTOM01')
        snapshots=os.listdir(root)
        self.assertEqual(len(snapshots),1)
        self.assertEqual(open(os.path.join(root,snapshots[0],'CUSTOM01','data.bin')).read(),'full install save')
    def test_umao_adrenaline_psp_and_ps1_saves_are_backed_up(self):
        v=self.app(BASE)
        v.write('ux0:data/AUTOPLUGRT/umao-saves/psp/ULUS10567.txt','ULUS10567')
        v.write('ux0:data/AUTOPLUGRT/umao-saves/ps1/SLUS01040.txt','SLUS01040')
        v.write('uma0:pspemu/PSP/SAVEDATA/ULUS10567DATA00/DATA.BIN','psp save')
        v.write('ux0:pspemu/PSP/SAVEDATA/SLUS01040/SCEVMC0.VMP','ps1 memory card')
        v.write('uma0:PSP/SAVEDATA/OTHERGAME/DATA.BIN','root memory stick')
        made,failed=v.g.saves_auto_backup()
        self.assertEqual((made,failed),(1,0))
        root=v.path('ux0:data/AUTOPLUGRT/saves/ADRENALINE')
        stamp=os.listdir(root)[0]
        snapshot=os.path.join(root,stamp,'ADRENALINE')
        self.assertEqual(open(os.path.join(snapshot,'uma0_pspemu_SAVEDATA','ULUS10567DATA00','DATA.BIN')).read(),'psp save')
        self.assertEqual(open(os.path.join(snapshot,'ux0_pspemu_SAVEDATA','SLUS01040','SCEVMC0.VMP')).read(),'ps1 memory card')
        self.assertEqual(open(os.path.join(snapshot,'uma0_root_SAVEDATA','OTHERGAME','DATA.BIN')).read(),'root memory stick')
        made,failed=v.g.saves_auto_backup()
        self.assertEqual((made,failed),(0,0))
        v.write('uma0:PSP/SAVEDATA/OTHERGAME/DATA.BIN','changed')
        made,failed=v.g.saves_auto_backup()
        self.assertEqual((made,failed),(1,0))
        self.assertEqual(len(os.listdir(root)),2)
        v.write('ur0:data/rtlivearea/log.txt','one\ntwo\n'); v.play('logs_menu()',['','accept','cancel','cancel'])
        r=v.lua.eval('memory_test("ux0:",function() end)'); self.assertEqual(r.bad,0); self.assertGreater(r.write,0); self.assertFalse(v.lua.eval('files.exists("ux0:data/AUTOPLUGRT/speed.tmp")'))
        for f in ('console_menu()','speed_menu()','apps_menu()','psp_home()','config_menu()'): v.play(f,['','down','down','cancel'])
    def test_build_boot_goes_away(self):
        v=self.app(BASE.replace('*KERNEL\n','*KERNEL\nur0:tai/buildboot.skprx\n',1) if '*KERNEL\n' in BASE else '*KERNEL\nur0:tai/buildboot.skprx\n'+BASE); v.write('ur0:tai/buildboot.skprx','x'); v.g.zeppelin_start(); self.assertNotIn('buildboot',self.cfg(v)); self.assertTrue(v.lua.eval('files.exists("ur0:tai/buildboot.skprx")')); v.g.zeppelin_start(); self.assertFalse(v.lua.eval('files.exists("ur0:tai/buildboot.skprx")'))
        v=self.app(BASE); self.assertEqual(v.g.driver_position(),1); self.add(v,'ZEPPELIN'); self.assertEqual(v.g.driver_position(),2)
    def test_rtexplorer(self):
        v=self.app(BASE); v.g['__VERSION']='3.65'; self.assertTrue(self.add(v,'RTEXPLORER')); c=self.cfg(v); self.assertEqual(c.count('rtexplorer'),1); self.assertRegex(c,r'\*NPXS10015\n(ur0:.*\n)*ur0:tai/rtexplorer.suprx')
    def test_settingsdeploy(self):
        v=self.app(BASE); v.g['__VERSION']='3.65'; self.assertTrue(self.add(v,'SETTINGSDEPLOY')); c=self.cfg(v); self.assertEqual(c.count('ur0:tai/settingsdeploy.suprx'),2); self.assertRegex(c,r'\*NPXS10015\n(ur0:.*\n)*ur0:tai/settingsdeploy.suprx')
    def test_profiles(self):
        v=self.app(BASE,files=['ur0:tai/mine.skprx']); g=v.g; one=self.cfg(v); P='ur0:data/AUTOPLUGRT/profiles/'
        for a,b in (('Giochi PSP','Giochi PSP'),('  a//b..\\c  ','abc'),('../../x','x'),('',None),('***',None),('x'*40,'x'*24)): self.assertEqual(g.profile_name(a),b,a)
        g.OSK='Base'; v.play('plugins_menu()',['down']*6+['accept','accept','cancel','cancel']); self.assertEqual(v.read(P+'Base.txt').rstrip(),one.rstrip()); self.assertEqual(list(g.profiles_list().values()),['Base'])
        v.lua.execute('tai.put("KERNEL","ur0:tai/new.skprx") tai.sync()'); two=self.cfg(v); self.assertNotEqual(one,two); g.OSK='Con nuovo'; v.play('profiles_menu()',['accept','cancel'])
        v.answer=0; self.assertFalse(g.profile_restore('Base')); self.assertEqual(self.cfg(v),two); v.answer=1
        self.assertTrue(g.profile_restore('Base')); self.assertEqual(self.cfg(v).rstrip(),one.rstrip()); self.assertEqual(v.read('ur0:tai/config.txt.bak').rstrip(),two.rstrip())
        self.assertIn('new.skprx',list(g.profile_missing(two).values())); v.write(P+'Rotto.txt','niente'); self.assertFalse(g.profile_restore('Rotto')); self.assertEqual(self.cfg(v).rstrip(),one.rstrip())
        g.OSK='Mio'; v.play('profiles_menu()',['down','accept','down','down','down','accept','cancel']); self.assertEqual(sorted(g.profiles_list().values()),['Con nuovo','Mio','Rotto'])
        v.play('profiles_menu()',['down','down','accept']+['down']*4+['accept','cancel']); self.assertEqual(sorted(g.profiles_list().values()),['Con nuovo','Rotto'])
        v.play('config_menu()',['down']*2+['accept','down','square','cancel']); self.assertEqual(self.cfg(v).rstrip(),two.rstrip())  # the last saved, seen and put back
    def test_pbp_for_adrenaline(self):
        P='ux0:app/PSPEMUCFW/661.PBP'; v=self.app(); self.assertFalse(v.g.download_pbp()); self.assertEqual(v.http,[])
        v.write('ux0:app/PSPEMUCFW/eboot.bin','x'); get=v.get if hasattr(v,'get') else None
        def give(text): v.lua.globals().http.download=v.lua.eval('function(f) return function(u,d) f(u,d) return {headers={status_code=200}} end end')(lambda u,d:(v.http.append(u),v.write(d,text))[1])
        give('<html>'+'x'*100); self.assertFalse(v.g.download_pbp()); self.assertFalse(os.path.exists(v.path(P)))
        give('\0PBP'+'x'*(21*1024*1024)); self.assertTrue(v.g.download_pbp()); self.assertTrue(os.path.exists(v.path(P))); self.assertTrue(v.http[-1].startswith('http://de01.psp.update.playstation.org/') and v.http[-1].endswith('/EBOOT.PBP')); self.assertFalse(os.path.exists(v.path('ux0:data/AUTOPLUGRT/661.PBP')))
        v.answer=0; n=len(v.http); self.assertFalse(v.g.download_pbp()); self.assertEqual(len(v.http),n)
    def test_apps_have_icon_and_words(self):
        v=self.app(); v.lua.execute('dofile("plugins/apps.lua")')
        for a in v.g.apps.values():
            self.assertTrue(os.path.exists(ROOT+'/AUTOPLUG2/imgs/apps/'+a.id+'.png') or a.id=='WPPR00001',a.id); self.assertRegex(a.id,'^[A-Z0-9]{9}$'); self.assertTrue(a.url.startswith('https://')); self.assertFalse(v.g.T(a.desc).startswith('RT_'),a.desc)
            if a.warn: self.assertFalse(v.g.T(a.warn).startswith('RT_'))
    def test_every_part_in_its_place(self):
        T='ur0:tai/'; Q='ur0:QuickMenuReborn/'
        want={'DISPLAYCAL':([T+'displaycalibration-auto.skprx',T+'displaycalibration-auto.suprx',Q+'displaycalibration-quickmenu.suprx'],['KERNEL','NPXS10015']),
            'VITAWARM':([T+'VitaWarm-v1.5.4.skprx',T+'VitaWarmMenu-v1.5.4.suprx'],['KERNEL','main']),
            'FPSVITA':([T+'fpsvita-kernel.skprx',T+'fpsvita-ui.suprx',T+'fpsvita-helper.suprx','ur0:data/fpsvita/fpsvita_plugin.rco',T+'ioplus.skprx'],['KERNEL','main','ALL']),
            'JAMAISVU':([T+'JamaisVu.skprx','ur0:data/JamaisVu/JamaisVu_payload_616cb989.bin','ur0:data/JamaisVu/jpfont.bin'],['KERNEL']),
            'VWMKDIR':([T+'vwmkdir.skprx'],['KERNEL']),'REBOOTMENU':([T+'reboot_menu.suprx','ux0:data/reboot-menu/restart-icon.png'],['main']),
            'NATIVERES':([T+'adrenaline-native-res.suprx'],['PSPEMUCFW']),'VTATHEME':([T+'vtatheme.suprx'],['main','NPXS10015','NPXS10016']),
            'HOMEBREWUPDATE':([T+'vita-homebrew-update.suprx'],['main']),'ANIMBUBBLE':([T+'animbubble.suprx'],['main']),
            'VITATUNER':([T+'VitaTuner_Kernel.skprx',T+'VitaTuner_Shell.suprx',T+'VitaTuner_Settings.suprx','ur0:data/VitaTuner/psvshell_plugin.rco']+['ur0:data/VitaTuner/locales/%s.tsv'%x for x in 'da de en-gb en es fi fr it ja ko nl no pl pt-br pt ru sv tr zh-s zh-t'.split()],['KERNEL','main','NPXS10015']),
            'RAZORCONNECT':([T+'retail_razorconnect.suprx',T+'rrc_tty.skprx',T+'rrc_pa.skprx'],['main','KERNEL'])}
        for key,(parts,sections) in want.items():
            v=self.app(BASE.replace('*KERNEL\n','*KERNEL\nux0:app/PSPEMUCFW/sce_module/adrenaline_kernel.skprx\n'),files=['ur0:tai/mine.skprx',Q+'qmr_plugin.rco']); v.g['__VERSION']='3.60' if key=='ANIMBUBBLE' else '3.65'
            self.assertTrue(self.add(v,key),(key,v.msgs)); c=self.cfg(v)
            for p in parts: self.assertTrue(os.path.exists(v.path(p)),(key,p))
            got=[]; at=None
            names=[p.split('/')[-1] for p in parts if p.startswith(T) and 'ioplus' not in p]
            for l in c.split('\n'):
                if l.startswith('*'): at=l[1:].strip()
                elif any(l.endswith('/'+n) for n in names) and not l.startswith('#'): got.append(at)
            self.assertEqual(sorted(set(got)),sorted(sections),(key,c))
    def test_archive_with_other_folders(self):
        import io,zipfile
        v=self.app(); v.g['__VERSION']='3.65'; r=self.rec(v,'VITATUNER'); b=io.BytesIO(); z=zipfile.ZipFile(b,'w')
        for n in [r.path,r.path2,r.path3]+[e.file for e in r.extra.values()]: z.writestr('VitaTuner-manual/'+('ur0/tai/' if 'prx' in n else 'ur0/data/VitaTuner/locales/' if n.endswith('tsv') else 'ur0/data/VitaTuner/')+n,b'SCE\0'+n.encode())
        z.close(); v.answers[r.archive_url]=b.getvalue(); self.assertTrue(self.add(v,'VITATUNER'),v.msgs); self.assertEqual(v.read('ur0:data/VitaTuner/locales/it.tsv'),'SCE\0it.tsv')
    def test_guides(self):
        v=self.app(); L=v.g.know_list(); self.assertGreater(len(L),5); v.play('know_menu()',['']+['accept']+['']*20+['r','','l','','cancel','','cancel']); self.assertEqual(v.lua.eval('INI["NEWS/start"]'),None)
        for l in ('ITALIAN','ENGLISH_US'):
            for i in L.values(): t=open(ROOT+f'/AUTOPLUG2/know/{l}/{i.id}.md',encoding='utf-8').read(); self.assertTrue(t.startswith('# ')); self.assertEqual(t.count(':::')%2,0)
    def test_authors_report(self):
        import sys; sys.path.insert(0,ROOT+'/scripts/release'); import check_authors as c
        self.assertEqual(c.numbers('v1.30.0'),c.numbers('1.30')); R=[('X','v1.0','a/x','x.skprx'),('Y','v2','a/y','y.skprx'),('Z','v1','a/z','')]
        F={'a/x':dict(tag_name='v1.1',assets=[dict(name='x-v1.1.skprx'),dict(name='x_ui.suprx')]),'a/y':dict(tag_name='2.0.0',assets=[])}
        def ask(r):
            if r=='a/z': raise OSError
            return F[r]
        lines,failed=c.report(R,ask); self.assertEqual((len(lines),failed),(1,1)); self.assertIn('Not installed by us: x_ui.suprx',lines[0]); self.assertGreater(len(c.records()),280)
    def test_plugin_menu_sections(self):
        v=self.app(); v.lua.execute('WENT={} for _,n in ipairs{"autoplugin","pluginsmanager","quickmenu_editor","sd2vita","zeppelin_menu","profiles_menu"} do _G[n]=function() WENT[#WENT+1]=n end end')
        v.play('plugins_menu()',['accept','r','accept','r','accept','r','accept','l','accept','cancel']); W=list(v.g.WENT.values()); self.assertEqual(W,['autoplugin','pluginsmanager','autoplugin','pluginsmanager','autoplugin'])
    def test_kodi_is_on_top(self):
        v=self.app(); v.lua.execute('SEEN={} local p=screen.print screen.print=function(x,y,t,...) SEEN[#SEEN+1]=tostring(t) return p(x,y,t,...) end'); v.play('downloads()',['','down','down','up','up','','cancel']); t=list(v.g.SEEN.values()); self.assertIn(v.g.T('RT_TOP'),t); self.assertEqual([x for x in t if ' / ' in x][-1].split(' / ')[0],'1')
        self.assertEqual(len({x for x in t if x=='Codi on Vita'}),1); v.answer=0; v.write('ux0:data/AUTOPLUGRT/updates/x','1'); v.lua.execute('preview_read=function() return {tag="v1",file={url="u",name="a.vpk"}} end'); v.play('downloads()',['','accept','','accept','','cancel','','cancel']); self.assertIn('libshacccg',v.msgs[-1]); self.assertNotIn('\n\n',v.msgs[-1]); self.assertEqual(len(v.g.INSTALLED),0)
    def test_installer_when_the_files_are_gone(self):
        v=self.app(); v.lua.execute('__VERSION="3.65" GOT={} http_file=function(u,d) GOT[#GOT+1]=u return false end LAUNCHED=nil game.launch=function(i) LAUNCHED=i end app_get=function(a) GOT[#GOT+1]=a.url INSTALLED[a.id]=true end'); r=self.rec(v,'VITATUNER'); ex=v.lua.eval('function(o) return plugins_installation(o) end')
        v.lua.execute('local e=game.exists game.exists=function(i) return INSTALLED[i]==true or e(i) end'); self.assertFalse(ex(r)); self.assertEqual(v.g.LAUNCHED,'VTIN00001'); self.assertIn('archive.org',list(v.g.GOT.values())[-1]); self.assertNotIn('vitatuner',self.cfg(v).lower())
        by={a.id:a for a in v.g.apps.values()}; self.assertEqual(by['FILEMGR01'].cat,'TOOL'); self.assertTrue(by['FILEMGR01'].url.endswith('.vpk'))
    def test_previews(self):
        api='https://api.github.com/repos/SilverCrow2323/kodi-vita/releases?per_page=10'
        v=self.app(); T=[]; v.lua.execute('SEEN={} local p=screen.print screen.print=function(x,y,t,...) SEEN[tostring(t)]=true return p(x,y,t,...) end'); v.answers[api]=b'[]'; p=next(a for a in v.g.apps.values() if a.cat=='PREVIEW'); self.assertEqual(v.g.preview_read(p).tag,'build 17'); p['try']=None
        v.play('downloads(6)',['','','accept','','accept','','cancel','','cancel']); self.assertTrue(v.g.SEEN['COMING SOON']); self.assertIn('Codi on Vita',str(v.msgs[-1])); self.assertEqual(len(v.g.INSTALLED),0)
        v.answers[api]=b'[{"tag_name":"v0.10-pre","prerelease":true,"assets":[{"size":5,"browser_download_url":"https://github.com/SilverCrow2323/kodi-vita/releases/download/v0.10-pre/kodi.txt"},{"size":9,"browser_download_url":"https://github.com/SilverCrow2323/kodi-vita/releases/download/v0.10-pre/KodiVita.vpk"}]},{"tag_name":"v0.9","prerelease":true,"assets":[{"size":9,"browser_download_url":"https://github.com/SilverCrow2323/kodi-vita/releases/download/v0.9/KodiVita.vpk"}]}]'
        a=next(a for a in v.g.apps.values() if a.cat=='PREVIEW'); self.assertTrue(v.g.preview_ask(a)); self.assertEqual(v.g.preview_read(a).tag,'v0.10-pre')
        v.play('downloads(6)',['','','accept','','accept','','cancel','','cancel']); self.assertTrue(v.g.SEEN['v0.10-pre']); self.assertIn('https://github.com/SilverCrow2323/kodi-vita/releases/download/v0.10-pre/KodiVita.vpk',v.http); self.assertEqual(len(v.g.INSTALLED),1)
        v.g.lab_set(False); v.lua.execute('SEEN={}'); v.play('downloads()',['','r','r','r','r','','cancel']); self.assertIsNone(v.g.SEEN[v.g.T('RT_APPS_PREVIEW')]); v.g.lab_set(True)
    def test_switch(self):
        v=self.app(files=['ur0:tai/mine.skprx']); r=self.rec(v,'VITACOMPA'); self.assertTrue(self.add(v,'VITACOMPA')); on=self.cfg(v); self.assertEqual(v.g.plugin_look(r),'on')
        self.assertTrue(v.g.plugin_switch(r)); c=self.cfg(v); self.assertEqual((v.g.plugin_look(r),v.g.plugin_state(r)),('idle','off')); self.assertIn('\n#ur0:tai/vitacompanion.suprx',c); self.assertIn('\n#ur0:tai/vitacompanion_kernel.skprx',c)
        self.assertTrue(v.g.plugin_switch(r)); self.assertEqual(self.cfg(v),on)
        v.g.plugin_switch(r); self.assertTrue(self.add(v,'VITACOMPA')); c=self.cfg(v); self.assertEqual((c.count('vitacompanion.suprx'),c.count('#ur0:tai/vitacompanion')),(1,0))
        v.g.plugin_switch(r); self.assertTrue(v.g.plugin_erase(r)); self.assertNotIn('vitacompanion',self.cfg(v)); self.assertEqual(v.g.plugin_look(r),'off'); self.assertFalse(v.g.plugin_switch(r))
    def test_switch_shared_helper_and_clash(self):
        v=self.app(); self.assertTrue(self.add(v,'REPATCH')if any(r.KEY=='INSTALLP_DESC_REPATCH' for r in v.g.plugins.values()) else True)
        v.g['__VERSION']='3.65'; self.add(v,'PSP2XMB'); x=self.rec(v,'PSP2XMB'); x.clash=v.lua.table_from(['notrophymsg.suprx']); v.g.plugin_switch(x); self.add(v,'NOTROPHYMSG'); a=self.rec(v,'NOTROPHYMSG'); v.answer=0; self.assertFalse(v.g.plugin_switch(x)); self.assertEqual(v.g.plugin_look(a),'on')
        v.answer=1; self.assertTrue(v.g.plugin_switch(x)); self.assertEqual((v.g.plugin_look(x),v.g.plugin_look(a)),('on','idle')); self.assertFalse(v.g.plugin_switch(a,True))
        os.remove(v.path('ur0:tai/notrophymsg.suprx')); self.assertTrue(v.g.plugin_switch(a)); self.assertEqual((v.g.plugin_look(x),v.g.plugin_look(a)),('off','on'))
    def test_every_plugin_switches_and_comes_back(self):
        v=self.app(); bad=[]
        for r in list(v.g.plugins.values()):
            if r.REMOVE or r.hw or r.requires or r.qm_required or r.path=='adrenaline_kernel.skprx' or 'LCDSPACE' in r.KEY: continue
            v.write('ur0:tai/config.txt',BASE); v.lua.execute(f'__VERSION="{r.fw[1] if r.fw else "3.65"}" tai.load()')
            if not v.g.plugins_installation(r,v.lua.table_from(dict(quiet=True,app=False,section='PCSB00245'))) or not v.g.plugin_can_switch(r): continue
            one=self.cfg(v)
            if not (v.g.plugin_switch(r) and v.g.plugin_look(r)=='idle' and self.cfg(v)!=one and v.g.plugin_switch(r) and self.cfg(v)==one): bad.append((r.KEY,v.g.plugin_look(r)))
        self.assertEqual(bad,[])
    def test_select_in_the_list(self):
        v=self.app(); v.lua.execute('__VIEW=3'); self.add(v,'VITACOMPA'); r=self.rec(v,'VITACOMPA'); v.play('autoplugin()',['r','accept','accept','','cancel']); self.assertEqual(v.g.plugin_look(r),'idle')
        v.play('autoplugin()',['r','accept','cancel','','cancel']); self.assertEqual(v.g.plugin_look(r),'idle'); v.play('autoplugin()',['r','accept','accept','','cancel']); self.assertEqual(v.g.plugin_look(r),'on')
    def test_overlays_hold_their_text(self):
        """Nothing written in a box may go out of it, nor the box out of the screen"""
        long_='Un titolo davvero molto lungo che nessuno scriverebbe mai ma che un plugin potrebbe avere (versione speciale 2026)'
        for lang in ('ITALIAN','GERMAN','RUSSIAN','JAPANESE','ENGLISH_US'):
            v=self.app(lang=lang); v.lua.execute('''BAD={} BOX=nil local r,p,f=draw.rect,screen.print,screen.flip
                draw.rect=function(x,y,w,h,c) if w>200 and h>40 then BOX={x,y,w,h} if x<0 or y<0 or x+w>960 or y+h>544 then BAD[#BAD+1]="box "..x.." "..y.." "..w.." "..h end end return r(x,y,w,h,c) end
                screen.print=function(x,y,t,s,c,b,a,w) if BOX then local tw=screen.textwidth(t,s) if w then tw=math.min(tw,w) end
                    local l=a==__ACENTER and x-tw/2 or a==__ARIGHT and x-tw or x if l<BOX[1] or l+tw>BOX[1]+BOX[3] or y<BOX[2] or y+18*(s or 1)*ui.size/100>BOX[2]+BOX[4] then BAD[#BAD+1]=tostring(t) end end return p(x,y,t,s,c,b,a,w) end
                screen.flip=function() BOX=nil return f() end''')
            v.g.LONG=long_
            for size in (90,110,130):
                v.lua.execute(f'''ui.size={size} ui.wait(LONG,LONG,0.4) ui.wait("x") ui.note(LONG.."\\n\\n"..LONG) ui.step(1,3,LONG) ui.wait("a.zip","1 MB",0.5) ui.step()
                    for _,k in ipairs({{"STRING_PLEASE_WAIT","UPDATER_SEARCH_UNSAFE_VPK","CHINESE_FONT_DOWNLOAD","RT_AM_MEASURING","MENU_PSVITA_CHECK_ONLINE_PLUGINS"}}) do message_wait(T(k)) end''')
                v.play('popup_menu(LONG,{LONG,"a","b"})',['','cancel']); v.lua.execute('L={} for i=1,24 do L[i]="riga "..i end'); v.play('popup_menu("x",L)',['down']*23+['','cancel'])
                v.play('popup_menu(T("HUB_MARKED",3),{T("HUB_INSTALL"),T("HUB_UNINSTALL"),T("HUB_TURN_ON"),T("HUB_TURN_OFF"),T("HUB_UNMARK")})',['','cancel'])
            self.assertEqual(list(v.g.BAD.values()),[],lang)
    def test_messages_hold_their_text(self):
        """Our windows in place of the engine's: every text of the app, in every language and size, inside its window"""
        import glob
        for f in sorted(glob.glob(ROOT+'/AUTOPLUG2/lang/*.lua')):
            lang=os.path.basename(f)[:-4]
            if lang=='Langdatabase': continue
            v=App(BASE,lang=lang,draw=True); self.addCleanup(v.close)
            v.lua.execute('''BAD={} WIN=nil local p,b,fl=UI.text,ui.window,screen.flip
                ui.window=function(x,y,w,h,l) WIN={x,y,x+w,y+h} if x<0 or y<0 or x+w>960 or y+h>544 then BAD[#BAD+1]="window "..y.." "..h end return b(x,y,w,h,l) end
                UI.text=function(x,y,t,z,c,al,w) if WIN then local tw=UI.width(t,z) local l=al==1 and x-tw/2 or al==2 and x-tw or x if l<WIN[1] or l+tw>WIN[3] or y<WIN[2] or y+17*z>WIN[4] or t:find("%.%.%.$") and CUT then BAD[#BAD+1]=t end end return p(x,y,t,z,c,al,w) end
                screen.flip=function() WIN=nil return fl() end''')
            texts=[t for k,t in v.g.LANGUAGE.items() if isinstance(t,str) and len(t)>150][:14]
            for size in (90,130):
                v.lua.execute(f'ui.size={size}'); v.play('warning_page()',['','accept']); v.play('INI["LOOK/first"]="" first_page()',['','down','accept','cancel'])
                for t in texts: v.g.TXT=t; v.play('ui.message(TXT,1)',['']*14+['down','accept'])
                v.g.TXT='riga molto lunga '*200; v.play('R=ui.message(TXT,1)',['']*14+['down']*5+['cancel']); self.assertEqual(v.g.R,0)
            self.assertEqual(list(v.g.BAD.values()),[],lang)
    def test_newsletter(self):
        d=ROOT+'/AUTOPLUG2/news/'; ids=[l.split('|')[0] for l in open(d+'index.txt')]; langs=[x for x in os.listdir(d) if os.path.isdir(d+x) and x!='images']; self.assertEqual(len(langs),11)
        for l in langs:
            self.assertEqual(sorted(os.listdir(d+l)),sorted(i+'.md' for i in ids),l)
            v=self.app(lang=l); v.lua.execute('INI["NEWS/x"]="1"'); self.assertEqual(v.g.news_unread(),len(ids)); v.play('news_open(1)',['']*16+['down','r','','r','','down','cancel','']); v.play('news_page()',['','accept','']+['']*16+['cancel','','cancel']); self.assertEqual(v.g.news_unread(),len(ids)-3,l)
        for l in open(d+'index.txt'): self.assertTrue(os.path.exists(ROOT+'/AUTOPLUG2/'+l.split('|')[3]))
        for f in ids:
            for p in re.findall(r'\(screenshots/([^)]+)\)',open(d+'ITALIAN/'+f+'.md',encoding='utf-8').read()): self.assertTrue(os.path.exists(ROOT+'/screenshots/'+p),p)
    CODE='right left down up right left down up start'.split()
    def lab(s):
        """The other repository, as it would answer"""
        import zlib
        f={'t/settingsdeploy.suprx':b'SCE\0test two','t/engine.self':b'SCE\0engine','t/p.png':b'\x89PNG'}
        l='@t|2|2.0 test 2|2026-12-28|t/p.png|INSTALLP_DESC_SETTINGSDEPLOY|Settings Deploy\n=Text\n=it Testo\n'+''.join('+%s|%d|%08X|%s\n'%(n,len(f[n]),zlib.crc32(f[n]),d) for n,d in(('t/settingsdeploy.suprx','ur0:tai/'),('t/engine.self','ur0:data/settingsdeploy/')))+'#NPXS10015|ur0:tai/settingsdeploy.suprx\n'
        f['list.txt']=l.encode(); return f
    def serve(s,v,f): v.lua.execute('ui.anim=false'); v.net=True; v.answers={'https://raw.githubusercontent.com/SilverCrow2323/spdw-lab/main/'+k:b for k,b in f.items()}
    def test_ride(self):
        v=self.app(); v.lua.execute('INI["LAB/open"]="1" RIDES=0 local f=ui.footer ui.footer=function(...) RIDES=RIDES+1 return f(...) end lab_fetch=function() end FROM={x=0,y=0,w=9,h=9,paint=ui.back}'); v.lua.execute('ui.anim=true')
        self.assertIsNone(v.play('lab_page(FROM)',['']*170+['cancel']+['']*110)); self.assertGreater(v.g.RIDES,3); self.assertIsNone(v.play('lab_page(FROM)',['']*9+['accept','','cancel']+['']*9+['cancel','']))
    def test_way_in(self):
        v=self.app(); v.g.sfx.set(2); v.lua.execute('INI["WARNING/hide"]="1" SUNG=0 local l=sound.load sound.load=function(p,...) if p:find("up.wav") then SUNG=SUNG+1 end return l(p,...) end'); v.answer=0; k=[x for c in self.CODE for x in(c,'')]
        v.play('dofile("menu.lua")',['']*4+k+['']*30); self.assertTrue(v.g.lab_open()); self.assertEqual(v.g.SUNG,1); self.assertFalse(any('?' in str(m) for m in v.msgs),v.msgs)
        rows=lambda:v.lua.eval('(function() local r={} lab_rows(r) return r end)()'); r=[dict(x.items()) for x in rows().values()]; self.assertEqual(len(r),4); r[1]['funct'](); self.assertFalse(v.g.lab_open()); self.assertEqual(len(rows()),0)
        w=self.app(); w.lua.execute('INI["WARNING/hide"]="1"'); w.answer=0; w.lua.execute('exit_bye_bye=function() LEFT=true end'); w.play('dofile("menu.lua")',['']*4+['right','','left','','down','','up','','right','','left','','down','','down','','start','','']); self.assertFalse(w.g.lab_open()); self.assertIsNone(w.g.LEFT)
        self.serve(v,{}); v.http.clear(); v.play('dofile("menu.lua")',['']*3+['r']+['']*5); self.assertFalse([u for u in v.http if 'spdw' in u],'closed: nobody asks')
    def test_way_in_slow_hand(self):
        """Each button held for longer than the engine waits before it repeats it, and news that arrive in between"""
        v=self.app(); v.lua.execute('''INI["WARNING/hide"]="1" __UPDATE=1 POPPED=0 psvita_plugins_online=function() POPPED=POPPED+1 end
          local raw,last,n=buttons.read,"",0 buttons.read=function(...) local r=raw(...) for _,b in ipairs{"up","down","left","right","start"} do buttons.held[b]=buttons[b] if buttons[b] then n=last==b and n+1 or 0 last=b buttons[b]=n==0 or n>9 and n%6==0 end end if not (buttons.held.up or buttons.held.down or buttons.held.left or buttons.held.right or buttons.held.start) then last="" end return r end'''); v.answer=0
        k=[x for c in self.CODE for x in [c]*25+['']*2]; v.lua.execute('cont_global:set(0)'); v.play('dofile("menu.lua")',['']*4+k+['']*5); self.assertTrue(v.g.lab_open())
    def test_lab(self):
        v=self.app(); f=self.lab(); self.serve(v,f); v.lua.execute('INI["LAB/open"]="1" BYE=0 exit_bye_bye=function() BYE=BYE+1 end'); v.play('lab_page()',['','accept','','accept','','cancel','','cancel']); self.assertEqual(v.g.lab_has(v.g.lab_list()[1]),2,v.msgs); self.assertEqual(v.g.BYE,1)
        self.assertEqual(v.read('ur0:tai/settingsdeploy.suprx'),'SCE\0test two'); self.assertTrue(os.path.exists(v.path('ur0:data/settingsdeploy/engine.self'))); self.assertIn('ur0:tai/settingsdeploy.suprx',self.cfg(v)); self.assertFalse(v.g.plugin_stale(self.rec(v,'SETTINGSDEPLOY')))
        f['list.txt']=f['list.txt'].replace(b'@t|2|2.0 test 2',b'@t|3|2.0 test 3'); self.serve(v,f); self.assertTrue(v.g.lab_fetch()); self.assertFalse(v.g.lab_fetch()); v.write('ux0:data/AUTOPLUGRT/updates/lab.txt','1'); n=len(v.http); v.g.lab_poll(); self.assertEqual(v.g.lab_has(v.g.lab_list()[1]),2); self.assertEqual(len(v.http),n); self.assertEqual(v.g.lab_fresh(),1)  # only a number: nothing by itself
        c=v.g.ui.cyan; v.play('lab_page()',['','accept','','accept','','cancel','','cancel']); self.assertEqual(v.g.lab_has(v.g.lab_list()[1]),3); self.assertEqual(v.g.ui.cyan,c); self.assertEqual(v.lua.eval('select(2,lab_parts(lab_list()[1]))'),3)
        self.assertTrue(v.g.lab_remove(v.g.lab_list()[1])); self.assertEqual(v.g.lab_has(v.g.lab_list()[1]),0); self.assertNotEqual(v.read('ur0:data/settingsdeploy/engine.self'),'SCE\0engine'); self.assertNotEqual(v.read('ur0:tai/settingsdeploy.suprx'),'SCE\0test two')
        # one bad file: the console is not touched
        w=self.app(); f=self.lab(); f['t/engine.self']=b'SCE\0enginX'; f['t/engine.self']+=b'!'; self.serve(w,f); w.g.lab_fetch(); c=self.cfg(w); self.assertFalse(w.g.lab_install(w.g.lab_list()[1])); self.assertEqual(self.cfg(w),c); self.assertFalse(os.path.exists(w.path('ur0:tai/settingsdeploy.suprx')))
        for bad in('+a|1|0|vs0:app/','+../a|1|0|ur0:tai/','+a|1|0|ur0:tai/../','#KERNEL|ux0:x.skprx'): self.assertTrue(v.g.lab_read('@t|1|1|2026-01-01|||T\n'+bad)[1].bad,bad)
    def test_lab_candidates(self):
        import zlib
        v=self.app(); f=self.lab(); d=b'SCE\0zz'; U='https://github.com/a/zz/releases/download/v1.0/zz.suprx'; M='https://raw.githubusercontent.com/a/zz/v1.0/README.md'
        f['list.txt']=f['list.txt'].rstrip()+b'\n'+('@found-zz|1|v1.0|2027-01-01|||ZZ\n=Text\n+%s|%d|%08X|ur0:tai/\n#main|ur0:tai/zz.suprx\n%%%s\n@found-yy|1|v2|2027-01-01|||YY\n=Text\n~More than one part\n~it Ha piu parti\n'%(U,len(d),zlib.crc32(d),M)).encode()
        self.serve(v,f); v.answers[U]=d; v.answers[M]=b'# ZZ\n\nHello'; v.lua.execute('INI["LAB/open"]="1"'); self.assertTrue(v.g.lab_fetch()); self.assertFalse(v.g.lab_fetch()); l=v.g.lab_list(); self.assertEqual(len(l),3); a,b=l[2],l[3]
        self.assertFalse(a.bad); self.assertTrue(v.g.lab_install(a),v.msgs); self.assertEqual(v.read('ur0:tai/zz.suprx'),'SCE\0zz'); self.assertFalse(v.g.lab_install(b)); self.assertEqual(b.waits,'More than one part')
        v.play('lab_page()',['','down','','down','','accept','','accept','','cancel','','cancel','','cancel']); self.assertTrue(v.g.lab_remove(a)); self.assertNotIn('zz.suprx',self.cfg(v))
        for u in('https://evil.example/a/zz/releases/download/v1/z.suprx','https://github.com/a/zz/raw/z.suprx'): self.assertTrue(v.g.lab_read('@t|1|1|2026-01-01|||T\n+%s|1|0|ur0:tai/'%u)[1].bad,u)
    def test_installers_page(self):
        v=self.app(); v.lua.execute('INI["LOOK/lab"]="1" SEEN={} local p=screen.print screen.print=function(x,y,t,...) SEEN[tostring(t)]=true return p(x,y,t,...) end LAUNCHED=nil game.launch=function(i) LAUNCHED=i end GOT={} app_get=function(a) GOT[#GOT+1]=a.name end HERE={} local e=game.exists game.exists=function(i) if HERE[i]!=nil then return HERE[i] end return e(i) end game.delete=function(i) HERE[i]=false end'.replace('!=','~='))
        n=[a for a in v.g.apps.values() if a.cat=='PLUGIN']; v.play('installers_page()',['','down']+['down','']*40+['cancel']); S=set(v.g.SEEN.keys())
        for a in n: self.assertIn(a.name,S)
        for k in('RT_IN_ONE_TLS','RT_IN_ONE_FTP','RT_IN_ONE_LAUNCH','RT_IN_ONE_SD','RT_IN_ONE_PSP'): self.assertIn(v.g.T(k),S)
        first=sorted(a.name.lower() for a in n)[0]; v.play('installers_page()',['accept','accept','','cancel','','cancel']); self.assertEqual(len(v.g.GOT),1)
        # an installer that is there: launch, then it writes config.txt by itself
        by={a.id:a for a in n}; v.lua.execute('HERE.TLSF00001=true for i=1,#apps do if apps[i].cat=="PLUGIN" and apps[i].id~="TLSF00001" then apps[i].cat="X" end end change=false'); w=v.path('ur0:tai/config.txt')
        v.play('installers_page()',['accept','','accept','','cancel','','cancel']); self.assertEqual(v.g.LAUNCHED,'TLSF00001'); self.assertFalse(v.g.change)
        v.lua.execute('N=0 local f=screen.flip screen.flip=function(...) N=N+1 if N==30 then local h=io.open("ur0:tai/config.txt","ab") h:write("\\n*KERNEL\\nur0:tai/tls_fixer.skprx\\n") h:close() end return f(...) end'); v.play('installers_page()',['']*200+['cancel']); self.assertTrue(v.g.change); self.assertTrue(v.g.plugin_file_active('tls_fixer.skprx')); self.assertEqual(v.g.installer_plugin(by['TLSF00001']),'on')
        v.play('installers_page()',['accept','','down','','down','','down','','accept','','cancel','','cancel']); self.assertFalse(v.g.game.exists('TLSF00001')); self.assertTrue(v.g.plugin_file_active('tls_fixer.skprx'))
    def test_installer_conflicts(self):
        v=self.app(); by={a.name:a for a in v.g.apps.values()}; names=lambda n:list(v.lua.eval('function(a) return (installer_clashes(a)) end')(by[n]).values()); self.assertEqual(names('vitals'),[])
        v.lua.execute('plugin_put_line("KERNEL","ur0:tai/tls_fixer.skprx") plugin_put_line("main","ur0:tai/AutoBoot.suprx") plugin_put_line("main","ur0:tai/livearea_nolimits.suprx")')
        self.assertEqual(names('vitals'),['tls_fixer.skprx']); self.assertEqual(names('iTLS-Enso'),['tls_fixer.skprx']); self.assertEqual(names('TLS Fixer'),[]); self.assertEqual(names('Vita Auto Launcher'),['autoboot.suprx']); self.assertEqual(names('nestfolder'),['livearea_nolimits.suprx'])
        for a in v.g.apps.values():
            if a.cat=='PLUGIN': self.assertTrue(a.v or a.id=='SKGVBANIM',a.name)
    def test_nestfolder_and_no_limits(self):
        v=self.app(); a=next(x for x in v.g.apps.values() if x.id=='NESTF0001'); v.write('ur0:tai/livearea_nolimits.suprx','SCE\0'); v.lua.execute('plugin_put_line("main","ur0:tai/livearea_nolimits.suprx") tai.sync()'); v.answer=0; v.net=True; v.g.app_get(a); self.assertTrue(any('livearea_nolimits' in str(m) for m in v.msgs),v.msgs); self.assertIn('livearea_nolimits',self.cfg(v))
        v.answer=1; v.g.app_get(a); self.assertNotIn('ur0:tai/livearea_nolimits.suprx\n',re.sub(r'(?m)^#.*\n','',self.cfg(v)))
        r=next(x for x in v.g.plugins.values() if x.path=='livearea_nolimits.suprx'); v.write('ur0:tai/nestfolder.suprx','SCE\0'); v.lua.execute('plugin_put_line("main","ur0:tai/nestfolder.suprx") tai.sync()'); self.assertEqual(list(v.g.plugin_clashes(r).values()),['nestfolder.suprx'])
    def test_lab_app(self):
        """An app in the Lab: installed from its VPK, which is not kept, and no restart"""
        import zlib
        b=b'PK\3\4 an app'; l='@codi|17|build 17|2026-12-28|||Codi on Vita\n=Text\n+codi/Codi.vpk|%d|%08X|ux0:data/codi/\n!SPDWKODI1|Codi.vpk\n'%(len(b),zlib.crc32(b)); f={'codi/Codi.vpk':b,'list.txt':l.encode()}
        v=self.app(); self.serve(v,f); v.write('ux0:data/codi/Codi.vpk','PK old'); v.lua.execute('INI["LAB/open"]="1" BYE=0 HERE={SPDWKODI1=true} exit_bye_bye=function() BYE=BYE+1 end game.exists=function(i) return HERE[i]==true end game.delete=function(i) HERE[i]=nil end GOT={} OK=1 game.install=function(p) GOT[#GOT+1]=p if OK==1 then HERE.SPDWKODI1=true end return OK end change=false')
        it=lambda:v.g.lab_list()[1]
        v.g.lab_fetch(); self.assertEqual(v.g.lab_has(it()),0,'one from elsewhere is not this one')
        v.lua.execute('OK=-1'); self.assertFalse(v.g.lab_install(it())); self.assertEqual(v.g.lab_has(it()),0)
        v.lua.execute('OK=1'); v.play('lab_page()',['','accept','','accept','','cancel','','cancel']); self.assertEqual(v.g.lab_has(it()),17,v.msgs); self.assertEqual(v.g.BYE,0); self.assertFalse(v.g.change); self.assertTrue(v.g.GOT[2].endswith('tmp/Codi.vpk')); self.assertFalse(os.path.exists(v.path('ux0:data/codi/Codi.vpk')))
        self.assertTrue(v.g.lab_remove(it())); self.assertEqual(v.g.lab_has(it()),0); self.assertIsNone(v.g.HERE['SPDWKODI1'])
        for bad in('!SPDW|a.vpk','!SPDWKODI1|../a.vpk','!SPDWKODI1|a.zip'): self.assertTrue(v.g.lab_read('@t|1|1|2026-01-01|||T\n'+bad)[1].bad,bad)
    def test_lab_first_page(self):
        """One thing at a time with its colour, the others below, and at the end the tests of all of them"""
        one='@t%d|1|1.0|2026-12-30|||Thing %d\n%s=Text\n?it Uno\n?One\n?Two\n'; f={'list.txt':''.join(one%(i,i,'$C6F135\n' if i==1 else '$nothex\n' if i==2 else '') for i in range(1,9)).encode()}
        v=self.app(); self.serve(v,f); v.lua.execute('INI["LAB/open"]="1" SAID={} local p=screen.print screen.print=function(x,y,t,...) SAID[tostring(t)]=true return p(x,y,t,...) end COL={} local a=powerfx.aura powerfx.aura=function(h) COL[#COL+1]=tostring(h) return a(h) end'); v.g.lab_fetch(); l=v.g.lab_list(); self.assertEqual((l[1].tint,l[2].tint,len(l)),('C6F135',None,8))
        v.play('lab_page()',['']+['right','']*7+['triangle','','cancel','']+['down','','accept','','accept','','cancel','']+['left','']*9+['cancel'])
        for t in('Thing 1','Thing 8','SPDW Factory   8 / 8','Tutte le prove','8'): self.assertTrue(v.g.SAID[t],t)
        c=list(v.g.COL.values()); self.assertEqual((c[0],c[-1]),('C6F135','nil')); self.assertGreater(len(set(c)),6)
        self.assertEqual(v.lua.eval('INI["LAB/try_t1"]')[:3],'1:1'); self.assertEqual(v.lua.eval('INI["LAB/seen_t8"]'),'1')
    def test_lab_quick_menu(self):
        """What QuickMenuReborn loads goes into the folder that it reads, without a line of its own"""
        import zlib
        b=b'SCE\0row'; f={'q/row.suprx':b,'list.txt':b'@row|1|1.0|2026-12-30|||Row\n=Text\n+q/row.suprx|%d|%08X|ur0:QuickMenuReborn/\n'%(len(b),zlib.crc32(b))}
        for place in('ur0:','ux0:'):
            v=self.app(); self.serve(v,f); v.lua.execute('INI["LAB/open"]="1" change=false'); v.g.lab_fetch(); it=v.g.lab_list()[1]; self.assertFalse(it.bad); before=self.cfg(v)
            self.assertFalse(v.g.lab_install(it)); self.assertIn('QuickMenuReborn',str(v.msgs[-1])); self.assertFalse(os.path.exists(v.path(place+'QuickMenuReborn/row.suprx')))
            v=self.app(before+'\n*main\nur0:tai/QuickMenuReborn.suprx\n',files=['ur0:tai/QuickMenuReborn.suprx']); self.serve(v,f); v.write(place+'QuickMenuReborn/qmr_plugin.rco','rco'); v.lua.execute('INI["LAB/open"]="1" change=false'); v.g.lab_fetch(); it=v.g.lab_list()[1]
            self.assertTrue(v.g.lab_install(it),v.msgs); self.assertEqual(v.read(place+'QuickMenuReborn/row.suprx'),'SCE\0row'); self.assertNotIn('row.suprx',self.cfg(v)); self.assertTrue(v.g.change); self.assertEqual(v.g.lab_has(it),1)
            v.g.change=False; self.assertTrue(v.g.lab_remove(it)); self.assertFalse(os.path.exists(v.path(place+'QuickMenuReborn/row.suprx'))); self.assertTrue(os.path.exists(v.path(place+'QuickMenuReborn/qmr_plugin.rco'))); self.assertIn('QuickMenuReborn.suprx',self.cfg(v)); self.assertTrue(v.g.change); self.assertEqual(v.g.lab_has(it),0)
    def test_lab_apps_and_archives(self):
        import zlib
        v=self.app(); f={'t/data.zip':b'PK\x03\x04data','t/big.skprx':b'SCE\0big'}; vpk=b'PK\x03\x04app'; R='https://github.com/SilverCrow2323/spdw-lab/releases/download/big-1/Big.vpk'
        l='@big|1|test 1|2026-12-29|||Big\n=Text\n!big-1:Big.vpk|%d|%08X|BIGG00001\n*t/data.zip|%d|%08X|ux0:data/big/\n'%(len(vpk),zlib.crc32(vpk),len(f['t/data.zip']),zlib.crc32(f['t/data.zip']))
        plug='+t/big.skprx|%d|%08X|ur0:tai/\n#KERNEL|ur0:tai/big.skprx\n'%(len(f['t/big.skprx']),zlib.crc32(f['t/big.skprx']))
        def serve(text): f['list.txt']=text.encode(); self.serve(v,f); v.answers[R]=vpk; v.g.lab_fetch(); v.lua.execute('INI["LAB/open"]="1"'); v.write('ux0:data/AUTOPLUGRT/updates/lab.txt','1'); v.g.lab_poll(); return v.g.lab_list()[1]
        it=serve(l); self.assertFalse(it.bad); self.assertFalse(v.g.lab_install(it)); self.assertEqual(v.g.lab_has(it),0)  # the installer did nothing
        v.lua.execute('GOT={} BYE=0 exit_bye_bye=function() BYE=BYE+1 end game.install=function(p) GOT[#GOT+1]=p HERE=true return 1 end local e=game.exists game.exists=function(id) if id=="BIGG00001" then return HERE==true end return e(id) end game.delete=function(id) if id=="BIGG00001" then HERE=false end end files.extract=function(a,b) OPEN=b return 1 end change=false')
        v.play('lab_page()',['','accept','','accept','','cancel','','cancel']); it=v.g.lab_list()[1]; self.assertEqual(v.g.lab_has(it),1,v.msgs); self.assertEqual(v.g.OPEN,'ux0:data/big/'); self.assertEqual(v.g.BYE,0); self.assertFalse(v.g.change)  # no plugin: no restart
        it=serve(l.replace('|1|test 1','|2|test 2')+plug); v.http.clear(); self.assertTrue(v.g.lab_install(it),v.msgs); self.assertFalse([u for u in v.http if 'vpk' in u or 'zip' in u]); self.assertTrue(v.g.change); self.assertIn('ur0:tai/big.skprx',self.cfg(v)); self.assertEqual(len(v.g.GOT),1)
        self.assertTrue(v.g.lab_remove(it)); self.assertFalse(v.g.HERE); self.assertNotIn('big.skprx',self.cfg(v)); self.assertEqual(v.lua.eval('select(2,lab_parts(lab_list()[1]))'),0)
        v.lua.execute('os.devinfo=function() return {free=1000,max=2000,used=1000} end'); v.http.clear(); self.assertFalse(v.g.lab_install(it)); self.assertFalse([u for u in v.http if 'vpk' in u])
        for bad in('!a.vpk|1|0|../x','!../a.vpk|1|0|BIGG00001','!a.zip|1|0|BIGG00001','*a.zip|1|0|vs0:x/'): self.assertTrue(v.g.lab_read('@t|1|1|2026-01-01|||T\n'+bad)[1].bad,bad)
    def test_lab_things_to_look_at(self):
        import zlib
        v=self.app(); vpk=b'PK\x03\x04app'; f={'t/Big.vpk':vpk,'t/card.md':b'# Big\n\nThe whole page.\n'}
        rec='@big|1|test 1|2026-12-29|||Big\n=Text\n+t/Big.vpk|%d|%08X|ux0:data/big/\n!BIGG00001|Big.vpk\n?One\n?Two\n?it Uno\n?it Due\n%%t/card.md\n'%(len(vpk),zlib.crc32(vpk))
        f['list.txt']=rec.encode(); self.serve(v,f); v.lua.execute('INI["LAB/open"]="1" SAID={} local p=screen.print screen.print=function(x,y,t,...) SAID[tostring(t)]=true return p(x,y,t,...) end'); v.g.lab_fetch(); it=v.g.lab_list()[1]
        self.assertFalse(it.bad); self.assertEqual((it.files[1].id,len(it.look),len(it.look_own),it.card),('BIGG00001',2,2,'t/card.md'))  # the VPK as the versions before could only download it
        v.play('lab_page()',['','triangle','','cancel','','accept','','down','down','down','accept','','accept','','triangle','','cancel','','cancel','','cancel']); self.assertTrue(v.g.SAID['The whole page.']); self.assertTrue(v.lua.eval('INI["LAB/try_big"]').startswith('1:'),v.lua.eval('INI["LAB/try_big"]')); self.assertIn('2',v.lua.eval('INI["LAB/try_big"]')[2:])
        self.assertTrue(v.g.lab_read('@t|1|1|2026-01-01|||T\n!BIGG00001|no.vpk')[1].bad); self.assertIsNone(v.g.lab_read('@t|1|1|2026-01-01|||T\n%../x.md')[1].card)
    def test_settings_are_kept(self):
        v=self.app(); v.lua.execute('RD=0 local r=ini.read ini.read=function(...) RD=RD+1 return r(...) end'); v.g.dofile('scripts/settings_file.lua'); p='ux0:data/AUTOPLUGRT/config.ini'
        rd=lambda *a:v.g.ini.read(p,*a)
        self.assertEqual((rd('A','b','x'),rd('A','b','y'),v.g.RD),('x','y',1)); v.g.ini.write(p,'A','b','1'); self.assertEqual((rd('A','b','x'),rd('A','b','x'),v.g.RD),('1','1',2)); rd('UPDATE','day',''); rd('UPDATE','day',''); self.assertEqual(v.g.RD,4)
        v.g.ini.read('ux0:other.ini','A','b',''); self.assertEqual(v.g.RD,5)
    def test_back_held_down(self):
        v=self.app(); v.lua.execute('INI["WARNING/hide"]="1"'); v.answer=0
        self.assertEqual(v.start(['','','','triangle']+['']*14+['cancel+']*12+['','']),'open'); self.assertFalse(any('AutoPlugin?' in str(m) for m in v.msgs),v.msgs)
        self.assertEqual(v.start(['','','','triangle']+['']*14+['cancel+']*12+['','cancel']+['']*50+['cancel','']),'open'); self.assertTrue(any('AutoPlugin?' in str(m) for m in v.msgs),v.msgs)
        v.lua.execute('LEFT=0 local m=ui.menu ui.menu=function(...) m(...) LEFT=LEFT+1 end'); v.play('menu_settings()',['']+['up']*3+['accept','']+['cancel+']*9+['']); self.assertEqual(v.g.LEFT,0 if v.g.LEFT==0 else 1)
        # pressed more than once to leave a page, during a dialog or a download, or while the app was busy
        left=lambda k:(v.msgs.clear(),v.start(k),any('AutoPlugin?' in str(m) for m in v.msgs))[2]
        self.assertFalse(left(['','','','triangle']+['']*14+['cancel','','cancel','','','cancel','','']))
        v.lua.execute('function CLOSED(n) local r=0 for i=1,n do ui.press() if ui.cancel() then r=r+1 end end return r end')
        v.play('buttons.read() buttons.read() N=CLOSED(4)',['','cancel+','cancel+','cancel+','cancel+','cancel+']); self.assertEqual(v.g.N,0)
        v.play('ui.press() local c=os.clock os.clock=function() return c()+5 end ui.press() A=ui.cancel() os.clock=c N=CLOSED(3)',['','cancel+','cancel+','','cancel+']); self.assertEqual((v.g.A,v.g.N),(False,1))
    def test_leaving_looks_for_conflicts(self):
        v=self.app(BASE.replace('*KERNEL\n','*KERNEL\nur0:tai/0syscall6.skprx\nur0:tai/reF00D.skprx\n'),files=['ur0:tai/0syscall6.skprx','ur0:tai/reF00D.skprx','ur0:tai/mine.skprx','ur0:tai/yamt.suprx','ur0:tai/other.suprx'])
        v.lua.execute('change=true N=0 popup_menu=function(t,l) N=N+1 return 1 end')
        with self.assertRaises(Exception) as e: v.play('exit_bye_bye()',['']*30)
        self.assertIn('RESTART',str(e.exception)); self.assertEqual(v.g.N,1); c=self.cfg(v); self.assertEqual(('0syscall6' in c)+('reF00D' in c),1); self.assertEqual(len(v.g.config_conflicts()),0)
    def test_plain_settings(self):
        v=self.app(); v.write('ur0:tai/vitabrightex.cfg','night_mode_enabled = 0\ncolor_r_bias = 0\n'); v.lua.execute('SEEN={} local p=screen.print screen.print=function(x,y,t,...) SEEN[tostring(t)]=true return p(x,y,t,...) end')
        v.play('screen_menu()',['down','accept','accept','down','right','right','down','right','cancel','cancel']); t=v.read('ur0:tai/vitabrightex.cfg'); self.assertIn('night_mode_enabled = 1',t); self.assertIn('night_mode_threshold = 2',t); self.assertIn('color_r_bias = 4',t)
        self.assertFalse([x for x in v.g.SEEN if '_bias' in x or 'night_mode' in x]); self.assertIn('+4',list(v.g.SEEN))
    def test_old_ones_and_dates(self):
        v=self.app(); n=v.g.hub_count(); v.g.old_set(False); self.assertLess(v.g.hub_count(),n); v.g.old_set(True); self.assertEqual(v.g.hub_count(),n)
        d=[p.date or p.upd for p in v.g.plugins.values()]; self.assertGreater(sum(x is not None for x in d),220); self.assertTrue(all(re.fullmatch(r'20\d\d-\d\d-\d\d',x) for x in d if x))
        self.rec(v,'DMR').date='2020-02-01'; self.assertEqual(v.g.plugin_day(self.rec(v,'DMR'))[0],'01/02/2020')
        v.lua.execute('__ORDER=4'); l=[p for p in v.g.view_sort(v.g.plugins).values()]; y=[p.date or p.upd or '' for p in l]; self.assertEqual(y,sorted(y,reverse=True))
    def test_report_of_a_start(self):
        v=self.app(BASE.replace('*KERNEL\n','*KERNEL\nur0:tai/taizeppelin.skprx\n')); v.write('ur0:tai/zeppelin/boot.txt','ZEPPELIN 1\nD 28.12.2026 08:01:02\nT 08:01:03\n> 1 K ur0:tai/mine.skprx\n= 1 80010002 00000000\nDONE\n')
        v.lua.execute('ITEMS=nil ui.menu=function(t,f) ITEMS=f() TITLE=t end zeppelin_report()'); self.assertEqual(v.g.TITLE,'TAI ZEPPELIN FRONTBERICHT'); it=[dict(x.items()) for x in v.g.ITEMS.values()]
        bad=next(x for x in it if x.get('say')); self.assertIn('08:01:03',bad['say']); self.assertEqual(bad['value'],'ON'); self.assertEqual(len([x for x in it if x.get('value')=='OFF']),1)
        self.assertEqual([x['say'] for x in it if x.get('funct')],[x['say'] for x in it if x.get('say') and x.get('key')]); self.assertFalse([x for x in it if (x.get('funct') and not x.get('say')) or x.get('step') or x.get('square') or x.get('on') is not None])  # a report is only for reading
        self.assertEqual(v.g.zeppelin_settings().graphic,'square')
    def test_a_start_that_stopped_after_the_plugins(self):
        log='ZEPPELIN 1\nD 28.12.2026 12:01:02\nT 12:01:03\n> 1 K ur0:tai/mine.skprx\n= 1 40010A01 00000000\n> 2 U ur0:tai/henkaku.suprx\n= 2 40010A02 00000000\n> 3 U ur0:tai/rtlivearea.suprx\n= 3 40010A03 00000000\n'
        cfg=BASE.replace('*KERNEL\n','*KERNEL\nur0:tai/taizeppelin.skprx\n')+'*main\nur0:tai/rtlivearea.suprx\n'
        for tail,halt in (('',True),('STILL\nDONE\n',True),('DONE\n',False)):
            v=self.app(cfg,lang='ITALIAN'); v.write('ur0:tai/zeppelin/boot.1.txt',log+tail); v.write('ur0:tai/zeppelin/boot.txt',log+'DONE\n'); l=v.g.zeppelin_log(1); self.assertEqual(bool(l.halt),halt)
            if halt: self.assertEqual(list(l.suspects.values()),['ur0:tai/rtlivearea.suprx'])
            v.answer=0; v.g.zeppelin_start(); self.assertEqual(any('rtlivearea' in str(m) for m in v.msgs),halt); n=len(v.msgs); v.g.zeppelin_start(); self.assertEqual(len(v.msgs),n)
            v.lua.execute('ui.menu=function(t,f) ITEMS=f() end zeppelin_report()'); red=[x.say for x in v.g.ITEMS.values() if x.say]; self.assertEqual(len(red),2 if halt else 0,red); self.assertFalse([x for x in v.g.ITEMS.values() if x.funct and not x.say])
    def test_plugins_follow_the_app(self):
        own=lambda v:(v.read('ur0:tai/rtexplorer.suprx') or '')[:3]
        v=self.app(BASE+'*NPXS10015\nur0:tai/rtexplorer.suprx\n*KERNEL\n#ur0:tai/taizeppelin.skprx\n',lang='ITALIAN'); v.write('ur0:tai/rtexplorer.suprx','SCEold'); v.write('ur0:tai/taizeppelin.skprx','SCEold'); before=v.read('ur0:tai/config.txt').count('rtexplorer')
        v.g.plugins_refresh(); size=v.g.asset_size
        for f in ('rtexplorer.suprx','taizeppelin.skprx'): self.assertEqual(v.g.file_size('ur0:tai/'+f),size('plugins/'+f),f)
        self.assertTrue(any('Plugin aggiornati' in str(m) for m in v.msgs),v.msgs); self.assertTrue(v.g.change); self.assertIn('#ur0:tai/taizeppelin.skprx',v.read('ur0:tai/config.txt')); self.assertIsNotNone(v.g.tai.find('NPXS10015','rtexplorer.suprx'))
        v.msgs.clear(); v.g.plugins_refresh(); self.assertEqual(v.msgs,[])
        v=self.app(BASE,lang='ITALIAN'); v.g.plugins_refresh(); self.assertEqual(v.msgs,[]); self.assertEqual(v.lua.eval('INI["UPDATE/plugins"]'),v.g.APP_RELEASE)
    def test_new_parts_take_the_place_of_the_old_ones(self):
        L=lambda v,t:v.lua.execute(t); KEY='INSTALLP_DESC_PSVSHELLPLUS'
        def was(v,**o):  # as an older app had it: one file with another name, in another section, and a part that is no more
            r=self.rec(v,'PSVSHELLPLUS'); keep={k:r[k] for k in ('path','section','path2','section2','version')}
            r.path,r.section,r.path2,r.section2,r.version='OldShell.suprx','main','OldPart.suprx','ALL','0000'
            for f in ('OldShell.suprx','OldPart.suprx'): v.write('ur0:tai/'+f,'SCEold'); v.write('resources/plugins/'+f,'SCEold')
            L(v,'tai.put("main","ur0:tai/OldShell.suprx") tai.put("ALL","ur0:tai/OldPart.suprx") plugin_mark_=1'); v.g.plugin_mark(r)
            if o.get('idle'): self.assertTrue(v.g.plugin_switch_off(r)); v.g.plugin_mark(r)
            for k,x in keep.items(): r[k]=x
            return r
        for idle in (False,True):
            v=self.app(BASE); v.lua.execute('__VERSION="3.65"'); r=was(v,idle=idle); self.assertEqual(v.g.plugin_look(r),'off'); self.assertTrue(v.g.plugin_stale(r)); v.answer=0; v.g.plugins_refresh(); c=self.cfg(v)
            self.assertNotIn('OldShell',c); self.assertNotIn('OldPart',c); self.assertEqual(v.g.plugin_look(r),'idle' if idle else 'on',c); self.assertEqual('\nur0:tai/PSVshellPlus_Kernel.skprx' in c,not idle); self.assertIn('PSVshellPlus_Shell.suprx',c)
            self.assertFalse(v.g.plugin_stale(r)); self.assertIn('ur0:tai/mine.skprx',c); self.assertIn('ur0:tai/other.suprx',c); self.assertFalse(any('non funziona' in str(m) for m in v.msgs),v.msgs)
    def test_an_update_keeps_the_games_and_the_rivals(self):
        v=self.app(BASE); v.lua.execute('__VERSION="3.65"'); r=self.rec(v,'VITABILINEAR')
        for g in ('PCSB00245','PCSA00011'): self.assertTrue(self.add(v,'VITABILINEAR',section=g),v.msgs)
        v.lua.execute('tai.put("PCSB00245","ur0:tai/VitaNearestNeighbour.suprx")'); one=self.cfg(v); v.write('ur0:tai/VitaBilinear.suprx','SCEold'); v.lua.execute('INI["PLUGV/%s"]="0000"'%r.KEY); v.answer=0; v.msgs.clear()
        self.assertTrue(v.g.plugin_stale(r)); self.assertTrue(v.g.plugin_renew(r)); self.assertEqual(sorted(self.cfg(v).split()),sorted(one.split())); self.assertNotEqual(v.read('ur0:tai/VitaBilinear.suprx'),'SCEold'); self.assertEqual(v.msgs,[])
    def test_every_plugin_can_be_renewed(self):
        """Installed, then renewed as after an update, on and off: the same lines in config.txt, and nothing asked"""
        v=self.app(); bad=[]
        for r in list(v.g.plugins.values()):
            if r.REMOVE or r.hw or r.requires or r.path=='adrenaline_kernel.skprx' or 'LCDSPACE' in r.KEY: continue
            v.write('ur0:tai/config.txt',BASE); v.lua.execute(f'__VERSION="{r.fw[1] if r.fw else "3.65"}" tai.load()'); v.answer=1
            if not v.g.plugins_installation(r,v.lua.table_from(dict(quiet=True,app=False,section='PCSB00245'))): continue
            for off in (False,True):
                if off and not (v.g.plugin_can_switch(r) and v.g.plugin_switch(r)): continue
                look=v.g.plugin_look(r); one=sorted(self.cfg(v).split()); v.msgs.clear(); v.answer=0
                if not v.g.plugin_renew(r) or v.g.plugin_look(r)!=look or sorted(self.cfg(v).split())!=one or v.msgs or v.g.plugin_stale(r): bad.append((r.KEY,look,v.g.plugin_look(r),set(self.cfg(v).split())^set(one),list(v.msgs)))
        self.assertEqual(bad,[])
    def test_not_ours_and_never_marked_asks_once(self):
        for answer in (1,0):
            v=self.app(BASE.replace('*KERNEL\n','*KERNEL\nur0:tai/DMR.skprx\n')); v.write('ur0:tai/DMR.skprx','SCEold'); r=self.rec(v,'DMR'); v.answer=answer; v.g.plugins_refresh()
            self.assertEqual(v.read('ur0:tai/DMR.skprx')!='SCEold',answer==1); self.assertEqual(sum('catalogo' in str(m) for m in v.msgs),1,v.msgs); v.lua.execute('INI["UPDATE/plugins"]=""'); v.msgs.clear(); v.g.plugins_refresh(); self.assertEqual(v.msgs,[])
    def test_main_page_buttons(self):
        v=self.app(); v.lua.execute('INI["WARNING/hide"]="1"'); v.answer=0; self.assertEqual(v.start(['','cancel','','triangle']+['']*14+['cancel','','accept','','cancel','','']),'open'); self.assertEqual(v.msgs,[])  # the press that closes a page does not ask to leave the app
        v=self.app(); v.lua.execute('INI["WARNING/hide"]="1"'); v.answer=0; v.start(['','cancel','','accept','','cancel']+['']*50+['cancel','']); self.assertEqual(len(v.msgs),1)
        v=self.app(); v.lua.execute('INI["WARNING/hide"]="1"'); v.answer=1
        with self.assertRaises(Exception) as e: v.start(['']*50+['cancel']+['']*50+['cancel',''])
        self.assertIn('EXIT',str(e.exception))
    def test_news_from_the_net(self):
        v=self.app(); base='https://raw.githubusercontent.com/SilverCrow2323/AutoPlugin-Rt3/master/AUTOPLUG2/news/'; mine=open(ROOT+'/AUTOPLUG2/news/index.txt').read()
        index='new-one|2027-01-02|1|imgs/nocover.png|APP\n'+mine; v.answers[base+'ITALIAN/new-one.md']='# Una nuova\n\nRiga\n\n:::box ok X\nciao\n:::\n'.encode()
        self.assertTrue(v.g.news_fetch(index)); self.assertFalse(v.g.news_fetch(index)); v.write('ux0:data/AUTOPLUGRT/updates/news.txt','1'); v.play('news_poll()',['']*16+['cancel']+['']*12)
        self.assertEqual(v.g.news_list()[1].id,'new-one'); self.assertEqual(v.lua.eval('INI["NEWS/new-one"]'),'1'); v.play('news_poll()',[''])
        v=self.app(); v.g.news_fetch('../../x|2027-01-02|1|a|APP\nlost|2027-01-02|1|a|APP\n'); self.assertNotIn('lost',[n.id for n in v.g.news_list().values()])  # a text that cannot be had: the list stays as it was
    def test_first_start(self):
        v=self.app(); APP=v.g.APP_RELEASE; v.first=True; self.assertEqual(v.start(['','accept','','cancel']+['']*20+['cancel']+['']*12+['']),'open'); self.assertEqual(v.lua.eval('INI["LOOK/lab"]'),'0'); self.assertEqual(v.lua.eval('INI["NEWS/'+v.g.news_list()[1].id+'"]'),'1')
        v=self.app(BASE+'*NPXS10015\nur0:tai/rtexplorer.suprx\n',files=['ur0:tai/rtexplorer.suprx']); n=v.g.hub_count(); v.g.lab_set(False); self.assertLess(v.g.hub_count(),n); names=[p.path for p in v.g.hub_plugins().values() if not p.isgroup]+[m.obj.path for g in v.g.GROUPS.values() for m in g.members.values()]
        self.assertIn('rtexplorer.suprx',names); self.assertNotIn('vitc.skprx',names); v.g.lab_set(True); self.assertEqual(v.g.hub_count(),n)
    def test_percentage(self):
        v=self.app(); v.lua.execute('P={} local p=screen.print screen.print=function(x,y,t,...) if tostring(t):find(" %%$") then P[#P+1]=t end return p(x,y,t,...) end onNetGetFile(200,50,1) onNetGetFile(0,50,1) onNetGetFile(nil,nil,nil) ui.step(1,4,"a") onNetGetFile(100,50,1) onExtractFiles(10,5,"f",100,100) ui.step() onExtractFiles(0,0,"f",0,0) onAppInstall(3,1,1,"f",10,9)')
        self.assertEqual(list(v.g.P.values()),['25 %','25 %','38 %','50 %','90 %'])
    def test_change_language(self):
        v=self.app(BASE); self.assertEqual(sorted(v.g.LANGS.values()),sorted(f[:-4] for f in os.listdir(ROOT+'/AUTOPLUG2/lang') if f!='Langdatabase.lua')); self.assertTrue(all(os.path.exists(f'{ROOT}/AUTOPLUG2/imgs/langs/{l}.png') for l in v.g.LANGS.values()))
        v.lua.execute('KEPT=nil local w=write_config write_config=function() KEPT=__LANG return w() end os.restart=function() error("RESTART",0) end')
        was=v.lua.eval('__LANG'); v.play('change_lang()',['','accept','','cancel']); self.assertIsNone(v.g.KEPT)   # the one in use: nothing
        with self.assertRaises(Exception) as e: v.play('change_lang()',['','down','','accept','',''])
        self.assertIn('RESTART',str(e.exception)); self.assertNotEqual(v.g.KEPT,was); self.assertEqual(v.g.KEPT,v.lua.eval('__LANG'))
        for l in v.g.LANGS.values():
            t=open(f'{ROOT}/AUTOPLUG2/lang/{l}.lua',encoding='utf-8').read(); self.assertTrue(all(f'["RT_LN_{x}"]' in t for x in v.g.LANGS.values()),l)
    def test_effects_of_each_home(self):
        v=self.app(BASE); v.lua.execute('N=0 local f=draw.fillrect draw.fillrect=function(...) N=N+1 return f(...) end local r,p=draw.rect,screen.print draw.rect=function(...) N=N+1 return r(...) end screen.print=function(...) N=N+1 return p(...) end ui.anim=true')
        for h in v.g.HOMES.values():
            n=[]
            for q in range(4):
                v.g.homefx.set(q); v.g.N=0; [v.g.homefx.draw(h.id,1+k%6,20,330) for k in range(40)]; n.append(v.g.N)
            self.assertEqual(n[0],0,h.id); self.assertTrue(0<n[1]<n[2]<n[3],(h.id,n)); self.assertLess(n[3]/40,620,h.id)
        v.g.ui.anim=False; v.g.N=0; v.g.homefx.draw('tiles',1); self.assertEqual(v.g.N,0)
    def test_knots_and_their_facts(self):
        for lang in ('ITALIAN','RUSSIAN','JAPANESE'):
            for h in ('orbit','nexus'):
                for q in (0,3):
                    v=self.app(BASE,lang=lang); v.g.home_set(h); v.g.homefx.set(q); v.lua.execute('INI["WARNING/hide"]="1"'); v.play('dofile("menu.lua")',(['right']+['']*20)*6+['left','left','']+['']*20)
        self.assertEqual(sorted(os.listdir(ROOT+'/AUTOPLUG2/imgs/spin')),sorted(f'{i}{b}.png' for i in range(1,7) for b in ('','s')))
        v=self.app(BASE); v.lua.execute('N=0 local f=draw.line draw.line=function(...) N=N+1 return f(...) end local g=draw.gradrect draw.gradrect=function(...) N=N+1 return g(...) end ui.anim=true'); n=[]
        for q in range(4): v.g.homefx.set(q); v.g.N=0; [v.g.powerfx.draw() for _ in range(300)]; n.append(v.g.N)
        self.assertEqual(n[0],0); self.assertTrue(0<n[1]<n[2]<n[3],n); self.assertLess(n[3]/300,520)
    def test_one_switch_for_all_the_sounds(self):
        v=self.app(BASE); v.lua.execute('OUT={} local s=function(n) return {vol=function(_,x) OUT[n.."v"]=x end,stop=function() end,play=function() OUT[n]=(OUT[n] or 0)+1 end} end PAGE={ok=s("page")}')
        v.g.sfx.set(0); v.lua.execute('sfx.wear(PAGE) sfx.play("ok")'); self.assertIsNone(v.g.OUT['page']); v.g.sfx.set(2); v.lua.execute('sfx.play("ok")'); self.assertEqual((v.g.OUT['page'],v.g.OUT['pagev']),(1,50))
    def test_every_text_exists(self):
        import glob
        root=os.path.join(os.path.dirname(__file__),'../AUTOPLUG2'); en=set(re.findall(r'^ENGLISH_US\["([^"]+)"\]',open(root+'/lang/ENGLISH_US.lua',encoding='utf-8').read(),re.M)); used=set()
        for f in glob.glob(root+'/**/*.lua',recursive=True):
            if '/lang/' not in f: used|=set(re.findall(r'\b(?:T\(|LANGUAGE\[)"([A-Z0-9_]+)"\s*[\]),]',open(f,encoding='utf-8',errors='replace').read()))
        self.assertEqual(sorted(used-en),[])
    def test_home_numbers(self):
        v=self.app(BASE); s=v.g.config_stats(); self.assertEqual((s.total,s.active,s.off,s.kernel,s.main,s.settings,s.all),(7,6,1,1,1,3,1))
    def test_boot_config(self):
        v=self.app(files=['ur0:tai/my.skprx']); v.write('ur0:tai/boot_config.txt','# x\n- load\tur0:tai/my.skprx\nload\tos0:kd/a.skprx\n'); v.play('plugins_menu()',['down']*17+['accept','down','cancel','cancel']); self.assertIn('os0:kd/a.skprx',v.read('ur0:tai/boot_config.txt'))
class Updates(Base):
    API='https://api.github.com/repos/SilverCrow2323/AutoPlugin-Rt3/releases?per_page=8'
    def releases(self,*r):
        # shaped like the answer of GitHub, with a text that tries to confuse
        import json
        return json.dumps([dict(tag_name=t,prerelease='-' in t,assets=[dict(name=x[0],uploader=dict(id=1),size=x[1],digest='sha256:'+(x[3] if len(x)>3 else '0'*64),browser_download_url=x[2]) for x in f],body='"tag_name": "v99" "browser_download_url": "http://x/y-full.vpk"') for t,f in r],indent=1).encode()
    def package(self,v,ver='9.0.2',spoil=None):
        import io,zipfile,zlib; b=io.BytesIO(); z=zipfile.ZipFile(b,'w'); rows=[]
        for d,_,fs in os.walk(ROOT+'/AUTOPLUG2'):
            for f in fs:
                r=os.path.relpath(os.path.join(d,f),ROOT+'/AUTOPLUG2')
                if r.startswith(('resources','imgs/','guides')): continue
                t=open(os.path.join(d,f),'rb').read()
                if r=='git/shared.lua': t=re.sub(rb'APP_RELEASE = "[^"]+"',b'APP_RELEASE = "'+ver.encode()+b'"',t)
                # the same size with one letter changed: only the CRC sees it
                z.writestr(r,b'~'+t[1:] if r==spoil else t); rows.append(f'{len(t)} {zlib.crc32(t):08x} {r}\n')
        z.writestr('new/thing.lua','x=1'); rows.append(f'3 {zlib.crc32(b"x=1"):08x} new/thing.lua\n')
        self.list=''.join(rows).encode(); z.writestr('git/files.txt',self.list); z.close(); return b.getvalue()
    def ready(self,sha=None,**k):
        import hashlib
        v=self.app(); v.run('scripts/update.lua'); d=self.package(v,**k); n='AutoPluginRt3-v9.0.2-full.vpk'; u='https://github.com/x/releases/download/v9.0.2/'+n
        # A release candidate may follow prereleases. This fixture's beta is deliberately
        # incomplete, so offer it only to stable builds; RC update tests use the valid stable package.
        beta = () if "-" in v.g.APP_RELEASE else (('v9.0.3-beta.1',[(n.replace('9.0.2','9.0.3-beta.1'),9,u+'x')]),)
        v.answers={self.API:self.releases(*(beta + (('v9.0.2',[(n,len(d),u),(n+'.files.txt',9,u+'.files.txt',sha or hashlib.sha256(self.list).hexdigest()),(n+'.sha256',9,u+'.sha256')]),('v3.0.0-beta.9',[])))),u:d}
        for f in ('script.lua','eboot.bin','git/shared.lua','plugins/files.lua'): v.write('ux0:app/RTAP00001/'+f,'old')
        v.write('ux0:app/RTAP00001/resources/plugins/engram.suprx','old'); v.lua.execute('RESTART=0 os.restart=function() RESTART=RESTART+1 error("RESTART",0) end'); return v
    def go(self,v,call):
        try: v.play(call,[''])
        except Exception as e:
            if 'RESTART' not in str(e) and 'OFF' not in str(e): raise
    def test_versions(self):
        v=self.app(); v.run('git/release.lua'); n=v.g.release_newer
        for a,b in (('v3.0.0-beta.10','3.0.0-beta.9'),('3.0.0','v3.0.0-beta.10'),('v1.10','1.9.9'),('v2','v1.9'),('v3.0.2-beta.1','3.0.0')): self.assertTrue(n(a,b),a); self.assertFalse(n(b,a),a)
        self.assertFalse(n('v1.0','1.0.0'))
        shared=open(ROOT+'/AUTOPLUG2/git/shared.lua').read(); release=re.search(r'^APP_RELEASE = "([^"]+)"',shared,re.M); yml=open(ROOT+'/.github/workflows/release-vita.yml').read(); self.assertIsNotNone(release); self.assertEqual(release[1],v.g.APP_RELEASE); self.assertIn('APP_RELEASE',yml); self.assertIn('VERSION=$VERSION',yml)
    def test_the_app_replaces_itself(self):
        v=self.ready(); self.go(v,'update_self_now()'); app='ux0:app/RTAP00001/'; self.assertEqual(v.g.RESTART,1,v.msgs)
        self.assertIn('"9.0.2"',v.read(app+'git/shared.lua')); self.assertEqual(os.path.getsize(v.path(app+'eboot.bin')),os.path.getsize(ROOT+'/AUTOPLUG2/eboot.bin')); self.assertFalse(v.exists_(app+'resources/plugins/engram.suprx') if hasattr(v,'exists_') else os.path.exists(v.path(app+'resources/plugins/engram.suprx')))
        self.assertFalse(os.path.exists(v.path('ux0:data/AUTOPLUGRT/updates/ready.txt'))); self.assertEqual(v.g.INI['UPDATE/done'],'v9.0.2')
    def test_a_bad_package_changes_nothing(self):
        for k in (dict(spoil='menu.lua'),dict(ver='3.0.1'),dict(sha='a'*64)):
            v=self.ready(**k); self.go(v,'update_self_now()'); self.assertEqual((v.g.RESTART,v.read('ux0:app/RTAP00001/script.lua')),(0,'old')); self.assertFalse(os.path.exists(v.path('ux0:data/AUTOPLUGRT/updates/ready.txt')))
    def small(self,leave=(),spoil=None,extra=(),many=0,gone=None,sha=None):
        # the version that is here, whole; the new one, where three files are not the same; a package with only those
        import hashlib,io,zipfile,zlib
        v=self.app(); v.run('scripts/update.lua'); app='ux0:app/RTAP00001/'; row=lambda d: ''.join(f'{len(b)} {zlib.crc32(b):08x} {n}\n' for n,b in d.items()).encode()
        old={n:open(f'{ROOT}/AUTOPLUG2/{n}','rb').read() for n in ('script.lua','eboot.bin','menu.lua','git/apply.lua','git/shared.lua','git/release.lua','git/sha256.lua','plugins/files.lua')}; old.update({f'imgs/{i} a.png':b'pic%d'%i for i in range(60)})
        new=dict(old); new['git/shared.lua']=re.sub(rb'APP_RELEASE = "[^"]+"',b'APP_RELEASE = "9.0.2"',old['git/shared.lua']); new['menu.lua']=old['menu.lua']+b'-- new'; new['new/thing.lua']=b'x=1'
        for i in range(many): new[f'imgs/{i} a.png']=b'other%d'%i
        for n,b in old.items(): v.write(app+n,''); open(v.path(app+n),'wb').write(b)
        open(v.path(app+'git/files.txt'),'wb').write(row(old)); [v.write(app+n,'changed here') for n in extra]
        if gone: os.remove(v.path(app+gone))
        b=io.BytesIO(); z=zipfile.ZipFile(b,'w'); [z.writestr(n,d if n!=spoil else b'~'+d[1:]) for n,d in new.items() if old.get(n)!=d and n not in leave]; z.close(); b=b.getvalue()
        full=self.package(v); fl=self.list; self.list=row(new); n='AutoPluginRt3-v9.0.2-full.vpk'; u='https://github.com/x/releases/download/v9.0.2/'; R='https://raw.githubusercontent.com/SilverCrow2323/AutoPlugin-Rt3/v9.0.2/AUTOPLUG2/'
        digest=hashlib.sha256(self.list).hexdigest(); v.answers={self.API:self.releases(('v9.0.2',[(n,len(full),u+n),(n+'.files.txt',len(self.list),u+n+'.files.txt',sha or digest),('AutoPluginRt3-v9.0.2-update.zip',len(b),u+'AutoPluginRt3-v9.0.2-update.zip')])),u+n:full,u+n+'.files.txt':self.list,u+'AutoPluginRt3-v9.0.2-update.zip':b}
        for k,d in new.items(): v.answers[R+k.replace(' ','%20')]=d
        old_fetch=v.fetch; v.fetch=lambda q,d: (v.http.append(q),False)[1] if q.startswith(R) and q not in v.answers else old_fetch(q,d)
        v.lua.execute('RESTART=0 LOG="" rt_log=function(t) LOG=LOG..t.."\\n" end os.restart=function() RESTART=RESTART+1 error("RESTART",0) end'); v.new,v.old=new,old; return v
    def all_new(self,v): return [n for n,b in v.new.items() if open(v.path('ux0:app/RTAP00001/'+n),'rb').read()!=b]
    def test_only_what_changed(self):
        v=self.small(); self.go(v,'update_self_now()'); self.assertEqual(v.g.RESTART,1,(v.msgs,v.g.LOG)); self.assertFalse([u for u in v.http if u.endswith('.vpk') or 'raw.' in u]); self.assertEqual(self.all_new(v),[]); self.assertEqual(v.read('ux0:app/RTAP00001/git/files.txt').encode(),self.list)
        self.assertEqual(sorted(x[2:] for x in v.read('ux0:data/AUTOPLUGRT/updates/undo.txt').split('\n') if x),['git/files.txt','git/shared.lua','menu.lua','new/thing.lua']); self.assertFalse(os.path.exists(v.path('ux0:data/AUTOPLUGRT/updates/new.zip')))
        # and the way back
        self.go(v,'self_go_back()'); self.assertEqual([n for n,b in v.old.items() if open(v.path('ux0:app/RTAP00001/'+n),'rb').read()!=b],[]); self.assertFalse(os.path.exists(v.path('ux0:app/RTAP00001/new/thing.lua')))
    def test_what_is_not_in_the_small_one(self):
        # a file changed or lost on this console, one missing from the package, one spoiled in it: taken alone
        for k,n in ((dict(extra=['imgs/3 a.png']),1),(dict(gone='imgs/4 a.png'),1),(dict(leave=['menu.lua','new/thing.lua']),2),(dict(spoil='menu.lua'),1)):
            v=self.small(**k); self.go(v,'update_self_now()'); self.assertEqual(v.g.RESTART,1,(k,v.msgs,v.g.LOG)); self.assertEqual(self.all_new(v),[]); self.assertEqual(sum('raw.' in u and '/v9.0.2/' in u for u in v.http),n,k); self.assertFalse([u for u in v.http if u.endswith('.vpk')])
    def test_the_whole_one_when_the_small_one_will_not_do(self):
        # too much is missing; the list is another one
        many=[f'imgs/{i} a.png' for i in range(50)]; v=self.small(many=50,leave=many); v.g.self_small; self.assertFalse(v.lua.eval('self_small(self_newest((function() release_ask(APP_REPO.."/"..APP_PROJECT,"releases?per_page=8","self.json") return release_read(UPDATES.."self.json") end)()))')); self.assertIn('not in the small one',v.g.LOG); self.assertFalse(os.path.exists(v.path('ux0:data/AUTOPLUGRT/updates/ready.txt')))
        v=self.small(sha='a'*64); self.go(v,'update_self_now()'); self.assertTrue([u for u in v.http if u.endswith('.vpk')]); self.assertEqual(v.g.RESTART,0); self.assertEqual(open(v.path('ux0:app/RTAP00001/menu.lua'),'rb').read(),v.old['menu.lua'])
        # the network goes away half way: the whole one is tried, and nothing has changed
        v=self.small(leave=['menu.lua']); v.answers={k:d for k,d in v.answers.items() if not k.endswith('/menu.lua') and not k.endswith('.vpk')}; f=v.fetch; v.fetch=lambda q,d: False if q.endswith('.vpk') else f(q,d); self.go(v,'update_self_now()'); self.assertEqual(v.g.RESTART,0); self.assertEqual(open(v.path('ux0:app/RTAP00001/git/shared.lua'),'rb').read(),v.old['git/shared.lua'])
    def test_small_goes_on_after_a_stop(self):
        v=self.small(); v.lua.execute('local m,n=files.move,0 files.move=function(a,b) n=n+1 if n==3 then files.move=m error("OFF",0) end return m(a,b) end'); self.go(v,'update_self_now()'); self.assertEqual(v.g.RESTART,0)
        v.lua.execute('ui=nil screen.print=function() end dofile("ux0:data/AUTOPLUGRT/updates/apply.lua") OK=update_resume()'); self.assertTrue(v.g.OK); self.assertEqual(self.all_new(v),[])
    def test_package_of_what_changed(self):
        import json,sys as S,zlib; S.path.insert(0,ROOT+'/scripts/release'); import build_update as B
        web={'a':b'1 0000000a x y.png\n','b':b'2 0000000b x y.png\n'}; rel=lambda t,u: dict(tag_name=t,assets=[dict(name=f'AutoPluginRt3-{t}-standard.vpk.files.txt',browser_download_url=u)])
        get=lambda u: json.dumps([rel('v3.4.4','z'),rel('v3.4.5','a'),rel('v3.5.0-beta.1','z'),rel('v3.10.0','b'),rel('v3.11.0','z'),rel('rtexplorer-v1','z')]).encode() if 'api.' in u else web[u]
        self.assertEqual(B.older('3.11.0',get),[{'x y.png':(2,'0000000b')},{'x y.png':(1,'0000000a')}]); self.assertEqual(B.older('3.4.5',get),[])
    def test_too_many_open_files(self):
        v=self.ready(); v.lua.execute('REAL=io.open io.open=function(p,m) if p=="git/shared.lua" then return nil,"File descriptor value too large" end return REAL(p,m) end'); self.go(v,'update_self_now()'); self.assertEqual(v.g.RESTART,0); self.assertIn(v.g.T('RT_FD_FULL'),' '.join(map(str,v.msgs))); self.assertFalse(any('.vpk' in u for u in v.http))
        v=self.ready(spoil='menu.lua'); self.go(v,'update_self_now()'); self.assertTrue(os.path.exists(v.path('ux0:data/AutoPluginRt3-v9.0.2.vpk'))); self.assertIn('VitaShell',str(v.msgs[-1]))
        v=self.ready(sha='a'*64); self.go(v,'update_self_now()'); self.assertFalse(os.path.exists(v.path('ux0:data/AutoPluginRt3-v9.0.2.vpk')))
        v=self.ready(); self.go(v,'update_self_now()'); self.assertFalse(os.path.exists(v.path('ux0:data/AUTOPLUGRT/updates/new.vpk')))
        v=self.app(); v.lua.execute('N=0 R=loadfile loadfile=function(p) N=N+1 if N<3 then return nil,"cannot open "..p end return R(p) end C=load_code("lang/ITALIAN.lua") M=N loadfile=function(p) return nil,"cannot open "..p end D,E=load_code("lang/ITALIAN.lua")'); self.assertIsNotNone(v.g.C); self.assertEqual(v.g.M,3); self.assertIsNone(v.g.D); self.assertIn(v.g.T('RT_FD_FULL'),v.g.E)
    def test_goes_on_after_a_stop(self):
        v=self.ready(); v.lua.execute('local m,n=files.move,0 files.move=function(a,b) n=n+1 if n==30 then files.move=m error("OFF",0) end return m(a,b) end')
        self.go(v,'update_self_now()'); self.assertEqual(v.g.RESTART,0)
        self.assertTrue(os.path.exists(v.path('ux0:data/AUTOPLUGRT/updates/ready.txt'))); v.lua.execute('ui=nil update_apply=nil screen.print=function() end'); v.lua.execute('dofile("ux0:data/AUTOPLUGRT/updates/apply.lua") OK=update_apply()'); self.assertTrue(v.g.OK); self.assertIn('update_poll',v.read('ux0:app/RTAP00001/menu.lua')); self.assertIn('git/shared.lua',v.read('ux0:app/RTAP00001/script.lua'))
    def test_goes_back(self):
        v=self.ready(); app='ux0:app/RTAP00001/'; v.write(app+'git/files.txt','3 0 script.lua\n'); self.go(v,'update_self_now()'); self.assertTrue(os.path.exists(v.path(app+'new/thing.lua')))
        self.assertTrue(v.g.self_can_go_back()); self.go(v,'self_go_back()'); self.assertEqual((v.g.RESTART,v.read(app+'script.lua'),v.read(app+'eboot.bin'),v.read(app+'git/files.txt')),(2,'old','old','3 0 script.lua\n')); self.assertFalse(os.path.exists(v.path(app+'new/thing.lua'))); self.assertFalse(v.g.self_can_go_back())
        # and it does not come back by itself
        v.g.INI['UPDATE/tried']=''; v.run('scripts/update.lua'); v.g.release_ask('SilverCrow2323/AutoPlugin-Rt3','releases?per_page=8','self.json'); v.write('ux0:data/AUTOPLUGRT/updates/self.txt','1'); self.go(v,'update_poll()'); self.assertEqual(v.g.RESTART,2)
        v.g.update_welcome(); self.assertIn('v9.0.2',v.msgs[-1]); n=len(v.msgs); v.g.update_welcome(); self.assertEqual(len(v.msgs),n)
    def test_a_version_that_does_not_start(self):
        v=self.ready(); app='ux0:app/RTAP00001/'; self.go(v,'update_self_now()'); one='dofile("ux0:data/AUTOPLUGRT/updates/apply.lua") R=update_resume()'
        for want in (False,False,True): v.lua.execute(one); self.assertEqual(v.g.R,want)
        self.assertEqual((v.read(app+'script.lua'),v.read('ux0:data/AUTOPLUGRT/updates/bad.txt')),('old','v9.0.2'))
        v=self.ready(); self.go(v,'update_self_now()')
        for _ in range(5): v.lua.execute(one+' update_works()'); self.assertFalse(v.g.R)
    def test_the_way_back_goes_on_after_a_stop(self):
        v=self.ready(); app='ux0:app/RTAP00001/'; self.go(v,'update_self_now()'); v.lua.execute('local m,n=files.move,0 files.move=function(a,b) n=n+1 if n==2 then files.move=m error("OFF",0) end return m(a,b) end'); self.assertTrue(v.g.self_can_go_back()); self.go(v,'self_go_back()')
        v.lua.execute('dofile("ux0:data/AUTOPLUGRT/updates/apply.lua") R=update_resume()'); self.assertTrue(v.g.R); self.assertEqual([v.read(app+f) for f in ('script.lua','eboot.bin','git/shared.lua')],['old']*3)
    def test_sha256(self):
        import hashlib
        v=self.app(); v.run('git/sha256.lua'); m=2**32
        for lib in (0,1):
            if lib: v.g.bit=v.lua.table_from(dict(bxor=lambda *a:__import__('functools').reduce(lambda x,y:x^y,[int(i)%m for i in a]),band=lambda a,b:int(a)%m&int(b)%m,rshift=lambda a,n:int(a)%m>>int(n),ror=lambda a,n:((int(a)%m)>>int(n)|(int(a)%m)<<(32-int(n)))%m)); v.run('git/sha256.lua')
            for n in (0,3,55,56,63,64,65,1000): t=''.join(chr((i*7+n)%256) for i in range(n)); self.assertEqual(v.g.sha256(t),hashlib.sha256(t.encode('latin-1')).hexdigest(),(lib,n))
    def test_any_version_in_place_of_this_one(self):
        import hashlib
        def there(**k):
            v=self.app(); v.net=True; v.run('scripts/update.lua'); d=self.package(v,ver='3.0.4',**k); n='AutoPluginRt3-v3.0.4-full.vpk'; u='https://github.com/x/releases/download/v3.0.4/'+n; sha=hashlib.sha256(self.list).hexdigest(); now='v'+v.g.APP_RELEASE
            full=lambda t,sha='b'*64: (t,[(n.replace('v3.0.4',t),9,u.replace('v3.0.4',t)),(n.replace('v3.0.4',t)+'.files.txt',9,u.replace('v3.0.4',t)+'.files.txt',sha)])
            v.answers={self.API.replace('per_page=8','per_page=100'):self.releases(full('v9.0.2'),('rtlivearea-v2.0',[('r.zip',9,'https://x/r.zip')]),('v3.0.4',[(n,len(d),u),(n+'.files.txt',9,u+'.files.txt',sha)]),full(now),('v3.0.0-beta.9',[(n.replace('v3.0.4','v3.0.0-beta.9'),9,u.replace('v3.0.4','v3.0.0-beta.9'))])),u:d}
            for f in ('script.lua','eboot.bin','git/shared.lua','plugins/files.lua'): v.write('ux0:app/RTAP00001/'+f,'old')
            v.lua.execute('RESTART=0 os.restart=function() RESTART=RESTART+1 error("RESTART",0) end SEEN={} local p=screen.print screen.print=function(x,y,t,...) SEEN[tostring(t)]=true return p(x,y,t,...) end'); return v
        v=there()
        try: v.play('self_change_page()',['','down','','down','','accept',''])
        except Exception as e: self.assertIn('RESTART',str(e))
        self.assertEqual(v.g.RESTART,1,v.msgs); self.assertIn('"3.0.4"',v.read('ux0:app/RTAP00001/git/shared.lua')); self.assertEqual((v.read('ux0:data/AUTOPLUGRT/updates/bad.txt'),v.lua.eval('INI["UPDATE/told"]')),('v9.0.2','v9.0.2'))
        self.assertTrue(v.g.SEEN['AutoPlugin Rt:3  9.0.2']); self.assertFalse([k for k in v.g.SEEN.keys() if 'beta' in k])
        v=there(spoil='menu.lua'); v.play('self_change_page()',['','down','','down','','accept','','cancel']); self.assertEqual((v.g.RESTART,v.read('ux0:app/RTAP00001/script.lua')),(0,'old'))
        v=there(); v.answers={}; v.play('self_change_page()',['']); self.assertIn(v.g.T('RT_UP_NET'),v.msgs)
    def test_start_on_the_home_page(self):
        v=self.app(); v.lua.execute('INI["WARNING/hide"]="1" exit_bye_bye=function() LEFT=true end'); v.play('dofile("menu.lua")',['','start','','start','','right','start','','']); self.assertIsNone(v.g.LEFT)
    def test_by_itself_without_the_thread(self):
        for on in (1,0):
            v=self.ready(); v.net=True; v.lua.execute(f'INI["UPDATE/self"]="{on}" rt_log=function(t) LOG=t end'); v.run('scripts/update.lua'); v.write('ux0:data/AUTOPLUGRT/updates/thread.txt','network')
            self.go(v,'for i=1,23 do update_poll() end'); self.assertEqual(v.g.RESTART,0); self.go(v,'update_poll()'); self.assertEqual(v.g.RESTART,on); self.assertTrue(v.g.LOG or on)
        # a download that did not come is tried again at the next start
        v=self.ready(); v.answers={k:b for k,b in v.answers.items() if not k.endswith('.vpk')}; self.go(v,'update_self_now()'); self.assertEqual((v.g.RESTART,v.lua.eval('INI["UPDATE/tried"]')),(0,''))
    def test_the_thread_waits_for_the_network(self):
        v=self.app(); v.net=True; v.answers={self.API:self.releases(('v9.0.2',[]))}; v.lua.execute('W=0 wlan={isconnected=function() W=W+1 return W>5 end} os.delay=function() end L_=LANGUAGE'); v.run('scripts/thread/thread_plugins.lua')
        self.assertTrue(os.path.exists(v.path('ux0:data/AUTOPLUGRT/updates/self.txt'))); self.assertEqual(v.read('ux0:data/AUTOPLUGRT/updates/thread.txt'),'end')
    def test_plates_of_the_home_page(self):
        for model,name,shape in (('Vita Fat','name_vita','vita1000'),('Vita Slim','name_vita','vita2000'),('PlayStation TV','name_tv','tv')):
            v=self.app(model=model); v.lua.execute('INI["WARNING/hide"]="1" SAID={} GOT={} local p,l=screen.print,image.load screen.print=function(x,y,t,...) SAID[tostring(t)]=true return p(x,y,t,...) end image.load=function(f,...) GOT[tostring(f)]=true return l(f,...) end'); v.play('dofile("menu.lua")',['','',''])
            self.assertTrue(v.g.SAID['3.65'] and v.g.SAID[v.g.APP_RELEASE] and v.g.SAID['versione']); self.assertTrue(v.g.GOT[f'imgs/device/{name}.png'] and v.g.GOT[f'imgs/device/{shape}.png'],model)
    def test_by_itself_once_a_day_and_not_when_off(self):
        for on in ('1','0'):
            v=self.ready(); v.lua.execute(f'INI["UPDATE/self"]="{on}"'); v.run('scripts/update.lua'); v.g.release_ask('SilverCrow2323/AutoPlugin-Rt3','releases?per_page=8','self.json'); v.write('ux0:data/AUTOPLUGRT/updates/self.txt','1'); self.go(v,'update_poll()'); self.assertEqual(v.g.RESTART,int(on))
            v.run('scripts/update.lua'); self.go(v,'update_poll()'); self.assertEqual(v.g.RESTART,int(on))
    def test_apps(self):
        v=self.app(); v.run('scripts/update.lua'); a=next(x for x in v.g.apps.values() if x.id=='XYZZ00002'); url='https://github.com/xyzz/vita-moonlight/releases/download/%s/moonlight.vpk'
        def out(t):
            import io,zipfile
            b=io.BytesIO()
            with zipfile.ZipFile(b,'w',zipfile.ZIP_STORED) as z: z.writestr('eboot.bin',bytes(range(256))*8); z.writestr('sce_sys/param.sfo',b'fake SFO')
            payload=b.getvalue()
            v.answers={'https://api.github.com/repos/xyzz/vita-moonlight/releases/latest':self.releases((t,[('moonlight.vpk',len(payload),url%t)])).strip(b'[]'),url%t:payload,self.API:self.releases(('v3.0.0-beta.9',[]))}
        v.lua.execute('GAMES_={{id="XYZZ00002",title="Moonlight"},{id="PSPEMUCFW",title="Adrenaline"},{id="VITASHELL",title="VitaShell"}} wlan={isconnected=function() return true end}'); out('v1'); v.http=[]
        v.answer=0; l,u=v.g.apps_newer(False); self.assertEqual(([],['XYZZ00002']),(list(l.values()),[x.id for x in u.values()])); v.g.update_apps_now(); self.assertEqual(v.g.INI['APPTAG/xyzz_vita_moonlight'],'no')
        v.answer=1; v.g.app_follow(a,'v1'); v.g.release_ask(a.repo,'releases/latest','xyzz_vita_moonlight.json'); self.assertEqual(len(list(v.g.apps_newer(False)[0].values())),0)
        out('v2'); v.g.release_ask(a.repo,'releases/latest','xyzz_vita_moonlight.json'); v.lua.execute('game.info=function(p) if p=="ux0:data/AUTOPLUGRT/updates/app-title-check" then return {TITLE_ID="WRONGID"} end return nil end; game.install=function(p) INSTALLED[#INSTALLED+1]=p; table.insert(GAMES_,{id="XYZZ00002",title="Moonlight"}) end'); l,_=v.g.apps_newer(False); v.g.apps_update(l); self.assertEqual(len(list(v.g.INSTALLED.values())),0); v.lua.execute('game.info=function(p) if p=="ux0:data/AUTOPLUGRT/updates/app-title-check" then return {TITLE_ID="XYZZ00002"} end return nil end'); v.write('ux0:data/AUTOPLUGRT/updates/self.txt','1'); v.write('ux0:data/AUTOPLUGRT/updates/apps.txt','1'); self.go(v,'update_poll()'); self.assertEqual((v.g.INI['APPTAG/xyzz_vita_moonlight'],len(list(v.g.INSTALLED.values()))),('v2',1)); self.assertIn('Moonlight v2',v.msgs[-1])
        for x in v.g.apps.values():
            if v.g.app_can_follow(x): self.assertIsNotNone(v.g.app_file(x,v.lua.table_from(dict(files=v.lua.table_from([v.lua.table_from(dict(name=x.url.rsplit('/',1)[1],size=1,url=x.url))])))),x.name)
class Report(Base):
    def test_an_error_does_not_close_the_app(self):
        v=self.app(); v.lua.execute('N=0 function exit_bye_bye() BYE=true end ui.still=true report_guard(function() N=N+1 if N<3 then local x=nil; x.y=1 end end)'); self.assertEqual((v.g.N,v.g.BYE,v.g.ui.still),(3,None,None)); self.assertIn('ERROR '+v.g.APP_RELEASE,v.read('ux0:data/AUTOPLUGRT/log.txt'))
        v.lua.execute('N=0 report_guard(function() N=N+1 error("x") end)'); self.assertEqual((v.g.N,v.g.BYE),(3,True))
    def test_report(self):
        for lang in ('ITALIAN','JAPANESE'):
            v=self.app(lang=lang); self.add(v,'VITACOMPA'); v.play('report_menu()',['accept','down','down','cancel','down','accept','','cancel','down','accept','cancel','cancel']); t=v.read('ux0:data/AUTOPLUGRT/report.txt'); self.assertIn('ur0:tai/henkaku.suprx',t); self.assertIn('on  Vitacompanion',t); self.assertIn('Vita Fat   3.65',t); self.assertEqual(v.keys,[])
    def test_diary_stays_small(self):
        v=self.app(); v.lua.execute('for i=1,900 do rt_log("line "..i..("x"):rep(60)) end'); t=v.read('ux0:data/AUTOPLUGRT/log.txt'); self.assertLess(len(t),34000); self.assertIn('line 900x',t)
class BootMenu(Base):
    D='ux0:app/LNXONVITA/data/'
    def linux(self,skip=(),**k):
        v=App(BASE,games=[('LNXONVITA','LinuxOnVita')],**k); self.addCleanup(v.close); v.write('ur0:tai/boot_config.txt','x')
        for f in ('payload.bin','zImage','vita1000.dtb','vita2000.dtb','pstv.dtb'):
            if f not in skip: v.write(self.D+f,'data of '+f)
        return v
    def test_everything_it_needs(self):
        for model,tree in (('Vita Fat','vita1000.dtb'),('Vita Slim','vita2000.dtb'),('PS Vita TV','pstv.dtb')):
            v=self.linux(model=model); self.assertTrue(self.add(v,'BOOTMENU'),v.msgs); self.assertIn('BootMenu.skprx',self.cfg(v)); self.assertEqual([v.read('ux0:linux/'+f) for f in ('payload.bin','zImage','vita.dtb',tree)],['data of '+f for f in ('payload.bin','zImage',tree,tree)]); self.assertEqual(os.path.getsize(v.path('ur0:tai/BootMenu.bmp')),1566774)
            self.assertTrue(all(p.ok for p in v.g.bootmenu_parts()[0].values()))
    def test_not_put_in_when_something_is_missing(self):
        v=self.linux(skip=('zImage',)); self.assertFalse(self.add(v,'BOOTMENU')); self.assertNotIn('BootMenu',self.cfg(v)); self.assertIn('ux0:linux/zImage',v.msgs[-1])
        v=self.linux(); os.remove(v.path('ur0:tai/boot_config.txt')); self.assertFalse(self.add(v,'BOOTMENU')); v=self.linux(); v.answer=0; self.assertFalse(self.add(v,'BOOTMENU')); self.assertEqual(self.cfg(v),BASE)
    def test_with_sd2vita_it_goes_on_the_sony_card(self):
        cfg=BASE.replace('*KERNEL\n','*KERNEL\nur0:tai/storagemgr.skprx\n')
        for card in (True,False):
            v=self.linux(); v.write('ur0:tai/storagemgr.skprx','SCE'); v.write('ur0:tai/config.txt',cfg); v.write('ur0:tai/storage_config.txt','GCD=ux0\nMCD=uma0\n'); v.lua.execute('tai.load()'); 
            if card: v.write('uma0:x','1')
            self.assertEqual(bool(self.add(v,'BOOTMENU')),card,v.msgs)
            if card: c=self.cfg(v); self.assertLess(c.index('storagemgr'),c.index('BootMenu')); self.assertTrue(v.read('uma0:linux/zImage')); self.assertFalse(os.path.exists(v.path('ux0:linux/zImage'))); self.assertTrue(v.read('ux0:linux/payload.bin'))
    def test_window(self):
        v=self.linux(); v.play('for i=1,#plugins do if plugins[i].path=="BootMenu.skprx" then plugin_info(plugins[i]) end end',['']+['right']*8+['','cancel']); self.assertEqual(v.keys,[])
class Windows(Base):
    QR=[(25, 326, 857069728), (29, 429, 1115135918)]
    def test_qr(self):
        # pictures of these two were read with a real decoder when the maker was written
        import zlib
        v=self.app(); got=[]
        for t in ('https://github.com/a/b','https://github.com/SilverCrow2323/AutoPlugin-Rt3'):
            q=v.g.qr_make(t); got.append((q.size,sum(p[3] for p in q.strips.values()),zlib.crc32(''.join('1' if q.rows[r][c] else '0' for r in range(q.size) for c in range(q.size)).encode())))
        self.assertEqual(got,self.QR); self.assertTrue(v.g.qr_make('x'*400)); self.assertIsNone(v.g.qr_make('x'*2000))
    def test_every_link_has_a_code(self):
        v=self.app(); n=0
        for r in v.g.plugins.values():
            u=v.g.plugin_repo(r)
            if u: self.assertRegex(u,r'^https://(github\.com|silica\.codes)/[^/]+/[^/]+$'); self.assertTrue(v.g.qr_of(u)); n+=1
        self.assertGreater(n,215)
    def test_parts_of_a_plugin(self):
        v=self.app(); k='TURBOSTORAGE'; r=self.rec(v,k); v.lua.execute('function show(k) for i=1,#plugins do if plugins[i].KEY=="INSTALLP_DESC_"..k then plugin_info(plugins[i]) end end end')
        # the third part is not wanted, then it is
        v.play('show("%s")'%k,['right','right','accept','square','cancel']); c=self.cfg(v); self.assertIn('storageturbo_kernel.skprx',c); self.assertIn('storageturbo.suprx',c); self.assertNotIn('storageturbo_settings',c)
        v.play('show("%s")'%k,['right','right','accept','square','cancel']); self.assertIn('storageturbo_settings',self.cfg(v)); v.play('show("%s")'%k,['right','accept','square','cancel']); c=self.cfg(v); self.assertNotIn('storageturbo.suprx',c); self.assertIn('storageturbo_kernel',c)
        v.play('show("%s")'%k,['accept','square','cancel']); self.assertNotIn('storageturbo',self.cfg(v)); self.assertIsNone(v.g.ui.still)
    def test_app_of_a_plugin(self):
        v=self.app(); v.lua.execute('function show(k) for i=1,#plugins do if plugins[i].KEY=="INSTALLP_DESC_"..k then plugin_info(plugins[i]) end end end')
        v.play('show("ENGRAM")',['right']*6+['accept','square','cancel']); self.assertEqual(len(list(v.g.INSTALLED.values())),0); self.assertIn('engram.suprx',self.cfg(v)); v.play('show("ENGRAM")',['right']*6+['accept','square','cancel']); self.assertEqual(len(list(v.g.INSTALLED.values())),1)
    def test_credits(self):
        v=self.app(); a=list(v.g.credits_authors().values()); by={x.name:x for x in a}; self.assertGreater(len(a),100); self.assertEqual(by['Electry'].link,'https://github.com/Electry'); self.assertGreater(len(list(by['TheFloW'].works.values())),15); self.assertNotIn('TheOfficialFloW',by)
        for x in a: self.assertTrue(x.name.strip()==x.name and '/' not in x.name,x.name)
        v.play('credits_menu()',['accept','','cancel']+['down']*3+['accept','','cancel']+['down']*60+['accept','','accept','cancel']); self.assertEqual(v.keys,[])
class Storage(Base):
    CFG='ur0:tai/storage_config.txt'; BOOT='- load\tur0:tai/yamt.skprx\n- load\tos0:x.skprx\n'
    def test_storagemgr(self):
        v=self.app(BASE.replace('*KERNEL\n','*KERNEL\nur0:tai/gamesd.skprx\n')); v.play('sd2vita()',['up','up','accept','square','','cancel']); c=self.cfg(v); self.assertTrue(c.split('*KERNEL\n')[1].startswith('ur0:tai/storagemgr.skprx')); self.assertNotIn('gamesd',c); self.assertEqual(v.read(self.CFG).split(),['GCD=ux0','MCD=uma0']) if 'MCD=uma0' in v.read(self.CFG).split()[:1] else self.assertIn('GCD=ux0',v.read(self.CFG))
        v.play('sd2vita()',['triangle','down','down','accept','cancel']); self.assertNotIn('storagemgr',self.cfg(v))
    def test_editor(self):
        v=self.app(); v.write(self.CFG,'MCD=uma0\nGCD=ux0\n'); wrong=v.g.sd_config_wrong; t=v.lua.table_from
        self.assertIsNone(wrong(t(dict(GCD='ux0',MCD='uma0')))); self.assertIn('ux0:',wrong(t(dict(GCD='ux0',MCD='ux0')))); self.assertTrue(wrong(t(dict(GCD='uma0'))))
        v.play('sd_config_editor()',['right','square','cancel','cancel']); self.assertEqual(v.read(self.CFG),'MCD=uma0\nGCD=ux0\n')
        v.play('sd_config_editor()',['down']*4+['right','right','square']); self.assertEqual(v.read(self.CFG),'GCD=uma0\nMCD=ux0\n'); self.assertEqual(v.read(self.CFG+'.bak'),'MCD=uma0\nGCD=ux0\n'); v.play('sd_config_editor()',['start','square']); self.assertEqual(v.read(self.CFG),'GCD=ux0\nMCD=uma0\n')
    def test_yamt(self):
        v=self.app(); v.write('ur0:tai/boot_config.txt',self.BOOT); v.write('ur0:tai/yamt.skprx','SCE'); v.write('ur0:tai/yamt.cfg','4112'); s=v.g.sd_look(); self.assertEqual((s.yamt,s.by),('on','YAMT'))
        self.assertTrue(v.g.yamt_turn(False)); self.assertEqual(v.read('ur0:tai/yamt.cfg'),'4012'); self.assertEqual(v.g.sd_look().yamt,'idle'); self.assertEqual(v.read('ur0:tai/boot_config.txt'),self.BOOT); v.g.yamt_turn(True); self.assertEqual(v.g.sd_look().yamt,'on')
        # with YAMT on, StorageMgr takes its place only if the user says so
        v.answer=0; v.play('sd2vita()',['up','accept','','cancel']); self.assertNotIn('storagemgr',self.cfg(v)); v.answer=1; v.play('sd2vita()',['up','accept','cancel','','cancel']); self.assertIn('storagemgr',self.cfg(v)); s=v.g.sd_look(); self.assertEqual((s.yamt,s.by,s.clash),('idle','StorageMgr',False))
    def test_psp2xmb_has_all_its_files(self):
        v=self.app(); v.answer=1; o=[p for p in v.g.plugins.values() if p.path=='psp2xmb.suprx'][0]; v.lua.eval('function(o) return plugins_installation(o) end')(o)
        self.assertTrue(os.path.exists(v.path('ur0:data/psp2xmb/psp2xmb.rco'))); self.assertTrue(os.path.exists(v.path('ur0:tai/psp2xmb.suprx'))); self.assertIn('psp2xmb.suprx',self.cfg(v))
    def test_readmes_are_readable(self):
        v=self.app(); f=v.g.markdown_plain
        t=f('<h1 align="center">\n  <img src="x.png"\n   width="80%">\n Name</h1>\n[![b](https://img.shields.io/x)](https://y)\n<!-- a\nb -->\nUno &amp; **due** [link](https://z) [ref][1]\n\n[1]: https://q\n```\n<keep> &amp;\n```\n'+'\U0001F600 fine'.encode().decode('latin-1'))
        self.assertNotIn('<h1',t); self.assertNotIn('shields',t); self.assertNotIn('https://q',t); self.assertIn('Uno & **due**',t); self.assertIn('<keep> &amp;',t); self.assertIn('fine',t); self.assertNotIn('\xf0',t)
        self.assertIsNone(f('\n<!DOCTYPE html>\n<html lang="en">'))
        for p in v.g.plugins.values():
            if p.path == 'taizeppelin.skprx': self.assertIsNone(p.link); self.assertGreaterEqual(len(list(p.shots.values())),2); [self.assertTrue(os.path.exists(os.path.join(os.path.dirname(__file__),'../screenshots',n))) for n in p.shots.values()]
    def test_ps_button(self):
        """It waits only while config.txt differs from the one found at the start"""
        v=self.app(); v.lua.execute('CONFIG_START=table.concat(tai.raw,"\\n") change=true ReloadConfig=false'); self.assertFalse(v.g.config_touched()); v.lua.execute('tai.put("main","ur0:tai/x.suprx")'); self.assertTrue(v.g.config_touched()); v.lua.execute('change=false'); self.assertFalse(v.g.config_touched())
    def test_care(self):
        v=self.app(); g=v.g; v.lua.execute('files.mkdir("ux0:data/vuota/") files.mkdir("ux0:data/piena/")'); v.write('ux0:data/piena/a.txt','x'); v.write('ux0:data/psp2core-1-x.psp2dmp','d'*50); v.write('ux0:data/app.log','l'); v.write('ux0:data/save.bin','s'); v.write('ux0:a.vpk','PK same'); v.write('ux0:data/b.vpk','PK same'); v.write('ux0:c.vpk','PK diff')
        v.lua.execute('files.crc32=function(p) return files.read(p) end'); l={(x.path,x.why) for x in g.care_junk().values()}; self.assertTrue({('ux0:data/psp2core-1-x.psp2dmp','RT_CARE_J_DUMP'),('ux0:data/app.log','RT_CARE_J_LOG'),('ux0:data/b.vpk','RT_CARE_J_TWICE')}<=l,l); self.assertTrue(any(p.rstrip('/')=='ux0:data/vuota' for p,w in l)); self.assertFalse(any('piena' in p or 'save' in p or 'c.vpk' in p for p,w in l))
        v.write('ur0:data/VitaShade.pending',''); v.write('ux0:data/psp2xmb.boot',''); self.assertEqual(len(list(g.care_guards().values())),2); g.care_start(); self.assertFalse(os.path.exists(v.path('ur0:data/VitaShade.pending'))); v.play('care_menu()',['down','down','down','accept','down','accept','cancel','cancel']); self.assertFalse(os.path.exists(v.path('ux0:data/psp2xmb.boot')))
        self.assertEqual(g.care_battery().say,'RT_CARE_FINE'); v.lua.execute('batt={lifepercent=function() return 80 end,volt=function() return 3450 end,temp=function() return 31 end,charging=function() return false end}'); b=g.care_battery(); self.assertEqual((b.say,b.volt,b.percent),('RT_CARE_WORN',3.45,80)); v.play('care_menu()',['accept','down','accept','cancel','cancel'])
    def test_readme_keeps_what_serves(self):
        f=self.app().g.readme_useful; r=f('# Nome\nUna riga.\n## Building\ncmake\n### Usage of cmake\nno\n## Usage\nPremi L\n### Combos\n| a | b |\n## License\nMIT\n## Configuration\nfile.txt\n'); self.assertEqual(r,'## Usage\nPremi L\n### Combos\n| a | b |\n## Configuration\nfile.txt')
        self.assertEqual(f('# Nome\nUna riga.\n## Building\ncmake\n'),'Una riga.'); self.assertIsNone(f('')); self.assertIsNone(f(None))
    def test_vpn(self):
        v=self.app(); g=v.g; P='ux0:data/vita-turbo-vpn/profiles/'; ok='[Interface]\r\nPrivateKey = SEGRETO=\r\nAddress = 10.2.0.2/32\r\n[Peer]\r\nPublicKey = b=\r\nEndpoint = vpn.example.net:51820\r\n'
        v.write(P+'casa.conf',ok); v.write(P+'est/b.conf',ok.replace('vpn.example.net','[2001:db8::1]')); v.write(P+'due.conf',ok+'[Peer]\nPublicKey = c=\nEndpoint = 1.2.3.4:5\n'); v.write(P+'rotto.conf','ciao'); v.write(P+'nota.txt',ok)
        l={x.name:(x.where,x.why) for x in g.vpn_profiles().values()}; self.assertEqual(l,{'casa':('vpn.example.net:51820',None),'b':(None,'RT_VPN_BAD_V6'),'due':(None,'RT_VPN_BAD_PEER'),'rotto':(None,'RT_VPN_BAD_FILE')})
        v.play('vpn_menu()',['down','down','down','accept','cancel']); self.assertEqual(v.read('ur0:data/vpnturbo/last_profile'),P+'casa.conf\n'); self.assertNotIn('SEGRETO',' '.join(map(str,v.msgs)))
        self.assertTrue(self.add(v,'VPNTURBO')); c=self.cfg(v); [self.assertIn(x,c) for x in ('ur0:tai/vpnturbo_kernel.skprx','ur0:tai/vpnturbo.suprx','ur0:tai/vpnturbo_settings.suprx')]
    def test_yamt_needs_its_firmware(self):
        v=self.app(fw='3.73'); v.play('sd2vita()',['down','accept','','cancel']); self.assertEqual(len(list(v.g.INSTALLED.values())),0); self.assertIn('3.60 / 3.65',v.msgs[-1])
SUM='SCE\0SUM '
class Adrenaline(Base):
    M='ux0:app/PSPEMUCFW/sce_module/'
    F=('adrenaline_kernel.skprx','adrenaline_user.suprx','adrenaline_vsh.suprx')
    PLAIN={'v7':('20F7C5CD','5487A9C3','FA85CD74'),'8.1.0':('A075DC96','440F05DF','0C0F9DD8')}
    ABM={'v7':('21BD6D72','2C6FB429','485293A1','039095FD','D072FE17'),'8.1.0':('E4ED80A9','594F61C5','00E238AB','0FB44ED7','508A48EA')}
    N=(*F,'adrbubblebooter.suprx','bootconv.suprx')
    def adr(self,kind,cfg=BASE):
        # a file whose text is its sum: what counts here is who goes where
        v=self.app(cfg); v.lua.execute('local real=files.crc32 files.crc32=function(p) local f=io.open(p,"rb") local t=f and f:read("*a") or "" if f then f:close() end local h=t:sub(1,4)=="SCE\\0" and t:match("SUM (%x+)") return h and tonumber(h,16) or real(p) end')
        if not kind: return v
        for f,c in zip(self.F,self.PLAIN[kind]): v.write(self.M+f,SUM+c)
        old=v.fetch
        def fetch(u,d):
            name=u.split('/')[-1]
            if 'sce_module_abm_'+kind+'/' in u: v.http.append(u); v.write(d,SUM+self.ABM[kind][self.N.index(name)]); return True
            if 'restore_adrenaline_'+kind+'/' in u: v.http.append(u); v.write(d,SUM+self.PLAIN[kind][self.N.index(name)]); return True
            return old(u,d)
        v.fetch=fetch; return v
    def look(self,v): k,s=v.g.booter_look() if v.g.booter_look() else (None,None); return (k.id if k else None),s
    def test_booter_goes_in_and_out(self):
        for kind in self.PLAIN:
            v=self.adr(kind); self.assertEqual(self.look(v),(kind,'off')); self.assertEqual(v.g.booter_put(),True)
            self.assertEqual(self.look(v),(kind,'on')); self.assertEqual([v.read(self.M+n) for n in self.N],[SUM+c for c in self.ABM[kind]])
            self.assertTrue(v.g.booter_take()[0]); self.assertEqual(self.look(v),(kind,'off')); self.assertFalse(os.path.exists(v.path(self.M+'bootconv.suprx')))
    def test_booter_leaves_what_it_does_not_know(self):
        v=self.adr('v7'); v.write(self.M+self.F[1],SUM+'440F05DF'); n=len(v.http); self.assertEqual(v.g.booter_put()[1],'kind'); self.assertEqual(len(v.http),n)
        # a file that comes down wrong: nothing changes. One that cannot be written: those of before come back
        v=self.adr('v7'); ok=v.fetch; v.fetch=lambda u,d: (v.write(d,SUM+'1'),True)[1] if 'bootconv' in u else ok(u,d)
        self.assertEqual(v.g.booter_put()[1],'net'); self.assertEqual([v.read(self.M+n) for n in self.F],[SUM+c for c in self.PLAIN['v7']])
        v=self.adr('v7'); v.lua.execute('local c=files.copy files.copy=function(a,b) if a:find("new/adrenaline_vsh",1,true) then return false end return c(a,b) end')
        self.assertEqual(v.g.booter_put()[1],'write'); self.assertEqual(self.look(v),('v7','off'))
    def test_line_of_another_adrenaline(self):
        v=self.adr('v7',BASE.replace('ur0:tai/mine.skprx','ur0:tai/adrenaline_kernel.skprx\nur0:tai/mine.skprx')); self.assertEqual(tuple(v.g.adr_line()),(False,True))
        s=[x for x in v.g.setup_steps(v.g.SETUPS[1]).values() if x.id=='LINE'][0]; self.assertFalse(s.done); s.run(); self.assertEqual(tuple(v.g.adr_line()),(True,False)); self.assertNotIn('ur0:tai/adrenaline_kernel',self.cfg(v)); self.assertIn('ur0:tai/mine.skprx',self.cfg(v))
    def ark(self):
        import io,zipfile
        b=io.BytesIO(); z=zipfile.ZipFile(b,'w'); z.writestr('eboot.bin','x'); [z.writestr('save/ARK_01234/'+n,b'a'*s) for n,s in (('FLASH0.ARK',150000),('ARK4.BIN',9),('IDSREG.PRX',9),('XBOOT.PRX',9),('PARAM.SFO',9))]; z.close(); return b.getvalue()
    def test_ark_and_its_setting(self):
        v=self.adr('8.1.0'); u='https://github.com/PSP-Arkfive/FasterARK/releases/download/latest/FasterARK_psvita.vpk'; v.answers[u]=self.ark(); A='ux0:pspemu/PSP/SAVEDATA/ARK_01234/'; v.write(A+'FLASH0.ARK','mine'); P='ux0:data/PSPEMUCFW/adrenaline.bin'
        self.assertEqual(v.g.ark_put(),True); self.assertEqual(os.path.getsize(v.path(A+'FLASH0.ARK')),150000); self.assertEqual(v.read('ux0:data/AUTOPLUGRT/ark_before/FLASH0.ARK'),'mine')
        self.assertIsNone(v.g.ark_chosen()); self.assertFalse(v.g.ark_choose(True))
        good=bytes([0x43,0x39,0x48,0x31,0x0B,0x86,0x51,0x84])+bytes(range(24))+bytes([0,7,8,9])
        for data,does in ((good,True),(good+b'x',False),(b'z'+good[1:],False)):
            open((os.makedirs(os.path.dirname(v.path(P)),exist_ok=True),v.path(P))[1],'wb').write(data); self.assertEqual(v.g.ark_choose(True),does); now=open(v.path(P),'rb').read()
            self.assertEqual(now,data[:32]+b'\x01'+data[33:] if does else data)
    def test_setups_say_what_is_there(self):
        v=self.adr(None)
        for s in v.g.SETUPS.values(): self.assertFalse(any(x.done for x in v.g.setup_steps(s).values() if x.id not in ('PBP','DRM','LINE'))); v.play('setup_page(SETUPS[%d])'%(1+['V7','V8','ARK'].index(s.id)),['cancel'])
        v=self.adr('8.1.0'); st={x.id:x.done for x in v.g.setup_steps(v.g.SETUPS[2]).values()}; self.assertTrue(st['APP']); self.assertFalse(st['BOOT']); st={x.id:x.done for x in v.g.setup_steps(v.g.SETUPS[1]).values()}; self.assertFalse(st['APP'])
class Signs(Base):
    def test_every_pair_has_its_text(self):
        v=self.app(); seen=set()
        for c in v.g.CONFLICTS.values():
            self.assertFalse(v.g.T(c[3]).startswith('RT_'),c[3]); self.assertTrue(c[4] or not c[5],c[1])
            for b in c[2].values(): k=tuple(sorted((c[1].lower(),b.lower()))); self.assertNotIn(k,seen); seen.add(k)
        self.assertGreater(len(seen),40)
    def two(self,a,b): return self.app(BASE.replace('ur0:tai/mine.skprx',f'ur0:tai/{a}\nur0:tai/{b}'))
    def test_sure_ones_count_as_conflicts(self):
        v=self.two('dsmotion.skprx','reVita.skprx'); self.assertEqual(len(v.g.config_conflicts()),1); s=v.g.conflict_signs(); self.assertEqual((s['dsmotion.skprx'],s['revita.skprx']),(1,1))
        self.assertIn('dsmotion.skprx',list(v.g.plugin_clashes(self.rec(v,'REVITA')).values())); self.assertTrue(any('DSMotion' in x for x in v.g.plugin_fights(self.rec(v,'REVITA')).values()))
        v=self.app(BASE.replace('ur0:tai/henkaku.suprx\n\n*NPXS10015','ur0:tai/henkaku.suprx\nur0:tai/fruitpeel.suprx\nur0:tai/StartScreenPlus.suprx\n\n*NPXS10015',1)); self.assertEqual(len(v.g.config_conflicts()),1); self.assertIn('fruitpeel.suprx',list(v.g.plugin_clashes(self.rec(v,'STARTSCREENMUSIC')).values()))
        # what mounts the cards or changes the system is only said
        v=self.two('tls_fixer.skprx','itls.skprx'); c=v.read('ur0:tai/config.txt'); v.play('conflicts_start()',['accept']*3); v.play('conflicts_exit()',['accept']*3); self.assertEqual(v.read('ur0:tai/config.txt'),c)
    def test_possible_ones(self):
        v=self.two('sharpscale.skprx','PSVshell.skprx'); self.assertEqual((len(v.g.config_conflicts()),len(v.g.config_maybe())),(0,1)); self.assertEqual(v.g.conflict_signs()['sharpscale.skprx'],2)
        v.play('conflicts_start()',[]); v.play('conflicts_exit()',[])
        v.play('conflicts_menu()',['accept','down','down','accept','','cancel']); self.assertEqual(len(v.g.config_maybe()),0); self.assertEqual(len(v.g.config_maybe(True)),1); self.assertIn('PSVshell',self.cfg(v))
        v=self.two('sharpscale.skprx','PSVshell.skprx'); v.play('conflicts_menu()',['accept','accept','','cancel']); self.assertNotIn('sharpscale',self.cfg(v)); self.assertIn('PSVshell',self.cfg(v))
        # asked about before it goes in
        v=self.app(BASE.replace('ur0:tai/mine.skprx','ur0:tai/PSVshell.skprx')); v.answer=0; self.assertFalse(v.g.plugins_installation(self.rec(v,'SHARPSCALE'))); self.assertNotIn('sharpscale',self.cfg(v))
    def test_what_each_line_is_for(self):
        v=self.app(); say=lambda p: v.g.plugin_about(p)
        for p in ('ur0:tai/vitassh_boot.suprx','ur0:tai/henkaku.suprx','ux0:app/TVIT00013/tailnet_shell.suprx','ux0:app/DRMW00001/dwboot.suprx','ur0:tai/reVita.skprx'): t=say(p); self.assertNotEqual(t,v.g.T('RT_PD_NONE'),p); self.assertNotIn('RT_',t)
        self.assertEqual(say('ur0:tai/nobody.suprx'),v.g.T('RT_PD_NONE')); self.assertIn('ABCD12345',say('ux0:app/ABCD12345/x.suprx'))
class OneLook(Base):
    def test_one_look_for_all(self):
        v=self.app(); v.play('updates_page()',['cancel']); self.assertTrue(any('api.github.com' in u for u in v.http)); self.assertTrue(any(u.endswith('feed/catalog.json') for u in v.http)); v.net=False; v.play('updates_page()',['','cancel'])
        v=self.app(); self.assertTrue(self.add(v,'DSMOTION')); r=self.rec(v,'DSMOTION'); r.version='9999'; f=v.g.updates_look(); self.assertIn(r.KEY,[x.KEY for x in f.mine.values()])
        v.lua.execute('home_ready=true'); v.play('quick_panel()',['down','down','right','right','accept','','cancel','cancel'])


class SharedPluginPaths(unittest.TestCase):
    def test_cross_record_shared_paths_are_explicit(self):
        v=App(BASE,games=GAMES); self.addCleanup(v.close)
        records=list(v.g.plugins.values())
        by_key={r.KEY:r for r in records}
        paths={}
        for record in records:
            for field in ("path","path2","path3"):
                value=getattr(record,field,None)
                if value:
                    paths.setdefault(value.lower(),set()).add(record.KEY)
        actual={path:sorted(keys) for path,keys in sorted(paths.items()) if len(keys)>1}
        with open(os.path.join(ROOT,"scripts","release","shared_plugin_paths.json"),encoding="utf-8") as f:
            expected=json.load(f)
        self.assertEqual(actual,expected)

        quick_menu=expected["quickmenureborn.suprx"]
        for key in quick_menu:
            if key != "INSTALLP_DESC_QUICKMENUREBORN":
                self.assertTrue(by_key[key].config,key)

        self.assertEqual(by_key["INSTALLP_DESC_VITABRIGHT"].not_in,"vitabrightex/")
        self.assertEqual(by_key["INSTALLP_DESC_VITABRIGHTEX"].dir,"vitabrightex/")
        self.assertEqual(by_key["INSTALLP_DESC_VITACOMPA"].not_in,"vitacompanion-nosleep/")
        self.assertEqual(by_key["INSTALLP_DESC_VITACOMPANOSLEEP"].dir,"vitacompanion-nosleep/")


if __name__=='__main__': unittest.main()
