# pictures of the pages: shots.py OUT
import os,re,subprocess,sys,tempfile,glob; from PIL import Image
H=os.path.dirname(os.path.abspath(__file__)); out=sys.argv[1]; os.makedirs(out,exist_ok=True)
K='nonpdrm reF00D repatch_ex kubridge storagemgr vitacheat capunlocker psvshell vitabright cpu_tweaks'.split(); U=['henkaku','quickmenuplus','download_enabler','livearea_search','shellbat_mod']
cfg='*KERNEL\nur0:tai/taizeppelin.skprx\n'+''.join(f'ur0:tai/{k}.skprx\n' for k in K)+'#ur0:tai/sharpscale.skprx\n\n*main\n'+''.join(f'ur0:tai/{k}.suprx\n' for k in U)+'*NPXS10015\nur0:tai/henkaku.suprx\n*NPXS10016\nur0:tai/henkaku.suprx\n*ALL\nur0:tai/ModalVol.suprx\n'
def log(stop=None,bad=()):
    t='ZEPPELIN 1\nD 28.12.2026 08:01:00\n'
    for i,(k,n) in enumerate([('K',f'ur0:tai/{x}.skprx') for x in K]+[('U',f'ur0:tai/{x}.suprx') for x in U],1):
        t+=f'T 08:01:{i:02d}\n> {i} {k} {n}\n'
        if stop and stop in n: return t
        t+=f'= {i} {dict(bad).get(n.split("/")[-1],"40010A%02X"%i)} 00000000\n'
    return t+'DONE\n'
BOOT='- load\tur0:tai/bootmenu.skprx\n# system\n- load\tos0:kd/bootimage.skprx\n- load\tur0:tai/taihen.skprx\n- load\tur0:tai/henkaku.skprx\n'
KNOW=os.environ.get('KNOW','/tmp/know_ITALIAN.txt')                 # what AutoPlugin writes: zeppelin_knowledge()
def shoot(name,lang,why,keys,b0,b1='',conf=None,good=None):
    with tempfile.TemporaryDirectory() as d, tempfile.TemporaryDirectory() as s:
        os.makedirs(d+'/ur0:/tai/zeppelin'); w=lambda p,t:open(f'{d}/ur0:/tai/{p}','w').write(t)
        os.makedirs(d+'/ux0:/data'); os.makedirs(d+'/ux0:/app'); open(d+'/ux0:/id.dat','w').write('x'*3000); open(d+'/ux0:/note.txt','w').write('x'*30000); w('config.txt',conf or cfg); w('zeppelin/lang.txt',lang); w('zeppelin/boot.txt',b0); b1 and w('zeppelin/boot.1.txt',b1)
        for x in re.findall(r'ur0:tai/(\S+)',conf or cfg)+['bootmenu.skprx']: w(x,'x')
        w('boot_config.txt',BOOT); w('zeppelin/config.good',good or cfg.replace('ur0:tai/vitabright.skprx\n',''))
        if os.path.exists(KNOW): w('zeppelin/know.txt',open(KNOW).read())
        subprocess.run(['/tmp/zeppelin_host',d,str(why),keys],env={**os.environ,'SHOTS':s},check=True,stdout=subprocess.DEVNULL); Image.open(sorted(glob.glob(s+'/*'))[-1]).save(f'{out}/{name}.png')
B=(('capunlocker.skprx','80010002'),('shellbat_mod.suprx','8002D003'))
CON=cfg.replace('ur0:tai/reF00D','ur0:tai/0syscall6.skprx\nur0:tai/psvshell_mod.skprx\nur0:tai/sharpscale.skprx\nur0:tai/ds3ext.skprx\nur0:tai/reF00D')
for m in ('','t'):
    os.environ.pop('TUI',None); m and os.environ.update(TUI='1')
    ok=log(); bad=log(bad=B); st=log('vitabright',bad=B)
    shoot(m+'home','it',0,'',ok); shoot(m+'stuck','it',1,'',st); shoot(m+'start','it',1,'dddx',st); shoot(m+'diag','it',0,'ddx',bad); shoot(m+'plugins','it',0,'dddx',ok); shoot(m+'config','it',0,'ddddx',ok)
    shoot(m+'issues','it',1,'ddddxx',st); shoot(m+'order','it',0,'dddxxdddtxuu',ok); shoot(m+'list','it',0,'dddxxdddds',ok); shoot(m+'info','it',1,'dddddxxdddddddd'+'tdx',st); shoot(m+'clash','it',0,'dddxdx',ok,conf=CON)
    shoot(m+'cfg','it',0,'sddd',ok); shoot(m+'boot','it',0,'t',ok); shoot(m+'keys','it',0,'sdddx',ok); shoot(m+'log','de',0,'ddxdddx',bad); shoot(m+'opt','it',0,'uuxddd',ok); shoot(m+'mem','it',0,'uuux',ok); shoot(m+'files','it',0,'uuuuxxdt',ok); shoot(m+'loop','en',2,'',log('cpu').rsplit('>',1)[0],log('cpu').rsplit('>',1)[0])
# the two of the manual, in English and Italian: MANUAL=1
if os.environ.get('MANUAL'):
    os.environ.pop('TUI',None); M=os.path.join(H,'../../docs/manual/')
    for l,f in (('en','/tmp/know_ENGLISH_US.txt'),('it','/tmp/know_ITALIAN.txt')):
        KNOW=f; out=M; shoot('zeppelin-stuck-'+l,l,1,'',log('vitabright',bad=B)); shoot('zeppelin-issues-'+l,l,1,'ddddxx',log('vitabright',bad=B))
        for n in ('stuck','issues'): p=M+'zeppelin-%s-%s.png'%(n,l); Image.open(p).convert('RGB').quantize(128,dither=0).save(p,optimize=True)
