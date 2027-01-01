"""A made-up uma0 to try the app on a PC: invented games, no real ones."""
import io,os,random,shutil,struct,sys,zlib
from PIL import Image,ImageDraw,ImageFont
R=sys.argv[1]; shutil.rmtree(R,ignore_errors=True)
D='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
F=lambda s:ImageFont.truetype(D,s) if os.path.exists(D) else ImageFont.load_default(s)
def sfo(**k):
    ks=sorted(k); kt=b''; dt=b''; e=b''
    for n in ks:
        v=k[n].encode()+b'\0'; m={'TITLE':128,'STITLE':52,'TITLE_ID':12,'CONTENT_ID':48}.get(n,(len(v)+3)//4*4); m=max(m,len(v)); e+=struct.pack('<HHIII',len(kt),0x204,len(v),m,len(dt)); kt+=n.encode()+b'\0'; dt+=v.ljust(m,b'\0')
    kt=kt.ljust((len(kt)+3)//4*4,b'\0'); a=20+len(e); return b'\0PSF'+struct.pack('<IIII',0x101,a,a+len(kt),len(ks))+e+kt+dt
def art(t,w,h):
    r=random.Random(t); a=[r.randrange(20,120) for _ in range(3)]; b=[r.randrange(120,255) for _ in range(3)]; im=Image.new('RGB',(w,h)); d=ImageDraw.Draw(im)
    for y in range(h): d.line((0,y,w,y),tuple(a[i]+(b[i]-a[i])*y//h for i in range(3)))
    for _ in range(7): x,y,s=r.randrange(w),r.randrange(h),r.randrange(h//8,h//2); d.ellipse((x-s,y-s,x+s,y+s),outline=tuple(b[::-1]),width=max(2,h//40))
    s=h//3; q=''.join(x[0] for x in t.split())[:3]; d.text((w/2,h/2),q,font=F(s),fill='white',anchor='mm',stroke_width=max(1,s//12),stroke_fill='black'); o=io.BytesIO(); im.save(o,'PNG'); return o.getvalue()
def put(p,d): p=os.path.join(R,p); os.makedirs(os.path.dirname(p),exist_ok=True); open(p,'wb').write(d)
def vita(id,t,enc=False,ver='01.00',lic=True,patch=False):
    b='uma0/app/%s/'%id; put(b+'sce_sys/param.sfo',sfo(TITLE=t,STITLE=t,TITLE_ID=id,APP_VER=ver,CATEGORY='gd',CONTENT_ID='EP0000-%s_00-0000000000000000'%id)); ic=art(t,128,128)
    put(b+'sce_sys/icon0.png',os.urandom(900) if enc else ic); 
    if enc: put('dec0/%s/sce_sys/icon0.png'%id,ic); put(b+'sce_pfs/files.db',b'x'*3000)
    put(b+'eboot.bin',b'E'*200000); put(b+'data/big.bin',b'G'*900000)
    put(b+'sce_sys/package/work.bin',b'L'*512 if lic else b'\0'*512)
    if lic: put(b+'sce_sys/package/head.bin',b'H'*100)
    if patch: p='uma0/patch/%s/'%id; put(p+'sce_sys/param.sfo',sfo(TITLE=t,TITLE_ID=id,APP_VER='01.02',CATEGORY='gp')); put(p+'eboot.bin',b'P'*1000); put(p+'data/p.bin',b'p'*50000)
def iso(t,id):
    img=bytearray(2048*40); img[16*2048:16*2048+6]=b'\1CD001'
    def rec(n,l,s): n=n.encode(); z=33+len(n)+(len(n)+1)%2; r=bytearray(z); r[0]=z; struct.pack_into('<I',r,2,l); struct.pack_into('<I',r,10,s); r[32]=len(n); r[33:33+len(n)]=n; return bytes(r)
    img[16*2048+156:16*2048+190]=rec('\0',18,2048).ljust(34,b'\0'); d=rec('UMD_DATA.BIN;1',19,10)+rec('PSP_GAME',20,2048); img[18*2048:18*2048+len(d)]=d
    f={'PARAM.SFO':sfo(TITLE=t,DISC_ID=id,DISC_VERSION='1.01',CATEGORY='UG'),'ICON0.PNG':art(t,144,80),'PIC1.PNG':art(t,480,272)}; at=21; d=b''; body=b''
    for n,x in f.items(): d+=rec(n,at,len(x)); k=(len(x)+2047)//2048; body+=x.ljust(k*2048,b'\0'); at+=k
    img[20*2048:20*2048+len(d)]=d; img=img[:21*2048]+body; return bytes(img)
def cso(d,v=1):
    B=2048; n=len(d)//B; ix=[]; o=b''; p=24+4*(n+1)
    for i in range(n):
        x=d[i*B:i*B+B]; c=zlib.compressobj(9,zlib.DEFLATED,-15); z=c.compress(x)+c.flush(); s=len(z)>=B; ix.append(p+len(o)|(s<<31)); o+=x if s else z
    ix.append(p+len(o)); return b'CISO'+struct.pack('<IQIBBH',24,len(d),B,v,0,0)+struct.pack('<%dI'%(n+1),*ix)+o
def zso(d):
    B=2048; n=len(d)//B; ix=[]; o=b''; p=24+4*(n+1)
    for i in range(n):
        x=d[i*B:i*B+B]; run=x==x[:1]*B
        if run: l=B-6; z=bytes([0x1F])+x[:1]+b'\1\0'; l=B-1-5-4-15; z+=b'\xff'*(l//255)+bytes([l%255])+bytes([0x50])+x[-5:]
        else: z=x
        ix.append(p+len(o)|((not run)<<31)); o+=z
    ix.append(p+len(o)); return b'ZISO'+struct.pack('<IQIBBH',24,len(d),B,1,0,0)+struct.pack('<%dI'%(n+1),*ix)+o
def pbp(t,id,ps1):
    p=[sfo(TITLE=t,DISC_ID=id,CATEGORY='ME' if ps1 else 'MG'),art(t,80 if ps1 else 144,80),b'',b'',art(t,480,272),b'',b'psp',b'PSISOIMG0000'+b'z'*4000 if ps1 else b'']; o=40; h=b'\0PBP'+struct.pack('<I',0x10000)
    for x in p: h+=struct.pack('<I',o); o+=len(x)
    return h+b''.join(p)
vita('PCSE90001','Neon Meridian',True,patch=True); vita('PCSB90002','Dust Harbour'); vita('PCSG90003','夜の線路',True); vita('PCSF90004','Perché No? Città Sommersa',True); vita('PCSE90005','Iron Lullaby: The Extremely Long Journey of a Small Robot',True)
vita('HBRW00001','Tiny Player',lic=False); vita('HBRW00002','Pixel Forge',lic=False)
a=iso('Glass Runner','ULES90001'); put('uma0/pspemu/ISO/Glass Runner.iso',a); put('uma0/pspemu/ISO/RPG/Moss Kingdom.cso',cso(iso('Moss Kingdom','ULUS90002'))); put('uma0/pspemu/ISO/Copper Sky.zso',zso(iso('Copper Sky','ULJM90003'))); put('uma0/pspemu/ISO/broken.iso',b'nope'*100)
put('uma0/pspemu/PSP/GAME/SLES90001/EBOOT.PBP',pbp('Velvet Circuit','SLES90001',1)); put('uma0/pspemu/PSP/GAME/SLUS90002/EBOOT.PBP',pbp('Paper Moon Rally','SLUS90002',1)); put('uma0/pspemu/PSP/GAME/HOMEBREW/EBOOT.PBP',pbp('Sand Clock','HBPS00001',0))
put('uma0/user/00/savedata/PCSE90001/save.dat',b'old save'); put('uma0/addcont/PCSE90001/DLC1/x.bin',b'dlc'); put('uma0/license/app/PCSE90001/a.rif',b'r'*512)
put('ux0/user/00/savedata/PCSB90002/save.dat',b'NEW'); put('uma0/user/00/savedata/PCSB90002/save.dat',b'old')
put('ux0/app/RETROLNCR/eboot.bin',b'SCE\0launcher'); put('ux0/app/RETROLNCR/sce_sys/param.sfo',sfo(TITLE='RetroFlow Adrenaline Launcher',STITLE='RetroFlow Adrenaline Launcher',TITLE_ID='RETROLNCR',CATEGORY='gd',APP_VER='01.00',CONTENT_ID='HB0001-RETROLNCR_00-0000000000000000'))
put('ux0/app/PSPEMUCFW/sce_module/adrbubblebooter.suprx',b'x'); put('ux0/app/SPDWUMA01/umabridge.skprx',open(sys.argv[2],'rb').read())
put('ur0/tai/config.txt',b'# my config\r\n*KERNEL\r\nur0:tai/storagemgr.skprx\r\nur0:tai/nonpdrm.skprx\r\n\r\n*main\r\nur0:tai/shell.suprx\r\n'); os.makedirs(R+'/ux0/patch',exist_ok=True)
