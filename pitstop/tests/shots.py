# pictures of the pages: shots.py OUT
import os,subprocess,sys,tempfile,glob; from PIL import Image
H=os.path.dirname(os.path.abspath(__file__)); out=sys.argv[1]; os.makedirs(out,exist_ok=True)
K='nonpdrm reF00D repatch_ex kubridge storagemgr vitacheat capunlocker psvshell vitabright cpu_tweaks'.split(); U=['henkaku','quickmenuplus','download_enabler','livearea_search','shellbat_mod']
cfg='*KERNEL\nur0:tai/pitstop.skprx\n'+''.join(f'ur0:tai/{k}.skprx\n' for k in K)+'#ur0:tai/sharpscale.skprx\n\n*main\n'+''.join(f'ur0:tai/{k}.suprx\n' for k in U)+'*NPXS10015\nur0:tai/henkaku.suprx\n*ALL\nur0:tai/ModalVol.suprx\n'
def log(stop=None,bad=()):
    t='PITSTOP 1\n'
    for i,(k,n) in enumerate([('K',f'ur0:tai/{x}.skprx') for x in K]+[('U',f'ur0:tai/{x}.suprx') for x in U],1):
        t+=f'> {i} {k} {n}\n'
        if stop and stop in n: return t
        t+=f'= {i} {dict(bad).get(n.split("/")[-1],"40010A%02X"%i)} 00000000\n'
    return t+'DONE\n'
def shoot(name,lang,why,keys,b0,b1=''):
    with tempfile.TemporaryDirectory() as d, tempfile.TemporaryDirectory() as s:
        os.makedirs(d+'/ur0:tai/pitstop'); w=lambda p,t:open(f'{d}/ur0:tai/{p}','w').write(t)
        w('config.txt',cfg); w('pitstop/lang.txt',lang); w('pitstop/boot.txt',b0); b1 and w('pitstop/boot.1.txt',b1)
        subprocess.run(['/tmp/pitstop_host',d,str(why),keys],env={**os.environ,'SHOTS':s},check=True,stdout=subprocess.DEVNULL); Image.open(sorted(glob.glob(s+'/*'))[-1]).save(f'{out}/{name}.png')
B=(('capunlocker.skprx','80010002'),('shellbat_mod.suprx','8002D003'))
shoot('main','en',0,'',log(bad=B)); shoot('stuck','it',1,'',log('vitabright')); shoot('list','it',0,'dddxdddxdds',log(bad=B)); shoot('log','it',0,'dddddx',log(bad=B)); shoot('ux0','de',0,'ddddrrr',log()); shoot('ask','fr',0,'uuux',log(bad=B)); shoot('loop','es',2,'d',log('cpu')[:-26].rsplit('>',1)[0],log('cpu').rsplit('>',1)[0]); shoot('sony','pt',0,'uuu',log())
