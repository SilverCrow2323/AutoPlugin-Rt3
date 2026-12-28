# pictures of the pages: shots.py OUT
import os,subprocess,sys,tempfile,glob; from PIL import Image
H=os.path.dirname(os.path.abspath(__file__)); out=sys.argv[1]; os.makedirs(out,exist_ok=True)
K='nonpdrm reF00D repatch_ex kubridge storagemgr vitacheat capunlocker psvshell vitabright cpu_tweaks'.split(); U=['henkaku','quickmenuplus','download_enabler','livearea_search','shellbat_mod']
cfg='*KERNEL\nur0:tai/taizeppelin.skprx\n'+''.join(f'ur0:tai/{k}.skprx\n' for k in K)+'#ur0:tai/sharpscale.skprx\n\n*main\n'+''.join(f'ur0:tai/{k}.suprx\n' for k in U)+'*NPXS10015\nur0:tai/henkaku.suprx\n*ALL\nur0:tai/ModalVol.suprx\n'
def log(stop=None,bad=()):
    t='ZEPPELIN 1\nD 28.12.2026 08:01:00\n'
    for i,(k,n) in enumerate([('K',f'ur0:tai/{x}.skprx') for x in K]+[('U',f'ur0:tai/{x}.suprx') for x in U],1):
        t+=f'T 08:01:{i:02d}\n> {i} {k} {n}\n'
        if stop and stop in n: return t
        t+=f'= {i} {dict(bad).get(n.split("/")[-1],"40010A%02X"%i)} 00000000\n'
    return t+'DONE\n'
def shoot(name,lang,why,keys,b0,b1=''):
    with tempfile.TemporaryDirectory() as d, tempfile.TemporaryDirectory() as s:
        os.makedirs(d+'/ur0:/tai/zeppelin'); w=lambda p,t:open(f'{d}/ur0:/tai/{p}','w').write(t)
        os.makedirs(d+'/ux0:/data'); os.makedirs(d+'/ux0:/app'); open(d+'/ux0:/id.dat','w').write('x'*3000); open(d+'/ux0:/note.txt','w').write('x'*30000); w('config.txt',cfg); w('zeppelin/lang.txt',lang); w('zeppelin/boot.txt',b0); b1 and w('zeppelin/boot.1.txt',b1)
        subprocess.run(['/tmp/zeppelin_host',d,str(why),keys],env={**os.environ,'SHOTS':s},check=True,stdout=subprocess.DEVNULL); Image.open(sorted(glob.glob(s+'/*'))[-1]).save(f'{out}/{name}.png')
B=(('capunlocker.skprx','80010002'),('shellbat_mod.suprx','8002D003'))
for m in ('','t'):
    os.environ.pop('TUI',None); m and os.environ.update(TUI='1')
    shoot(m+'main','en',0,'',log(bad=B)); shoot(m+'stuck','it',1,'',log('vitabright',bad=B)); shoot(m+'list','it',0,'dddxdddxdds',log(bad=B)); shoot(m+'log','en',0,'uuuux',log(bad=B)); shoot(m+'mem','it',0,'ddddx',log()); shoot(m+'opt','it',0,'uux',log()); shoot(m+'files','it',0,'uuuuxxdt',log()); shoot(m+'keys','en',0,'uuuuxxs',log()); shoot(m+'power','it',0,'ux',log()); shoot(m+'kill','it',1,'dx',log('vitabright',bad=B)); shoot(m+'loop','de',2,'',log('cpu').rsplit('>',1)[0],log('cpu').rsplit('>',1)[0])
