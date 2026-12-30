"""The built plugin on an emulated ARM: run_arm.py settingsdeploy.suprx vd.suprx. Needs unicorn."""
import re,struct,sys,zlib
from unicorn import *; from unicorn.arm_const import *
N={0x3c634f:'uri',0x2b7c7cf4:'off',0xac32c9cc:'suspend',0x160eb506:'screen',0x3ef143bf:'closeapps',0xa91e15ee:'close',0x34efd876:'write',0xc70b8886:'close',0x14e9dbd7:'cpy',0x2dcc4afa:'load',0x632980d7:'set',0x6c60ac61:'open',0x8cba03d5:'fmt',0x9670d39f:'mkdir',0xa2fb4d9d:'cmp',0xbca5b623:'stat',0xe20ed0f3:'remove',0xe265498b:'str',0x36585daf:'info',0x442d852:'reset',0x16ddf3dc:'reg',0x41fe8a37:'product',0xb8ef5818:'base',0xb9d5ebde:'alloc',0x3c8be31f:'idu',0xddfc4eee:'dolce',0x1c30e799:'unhook',0x535225a:'hookat',0x53636e5d:'hook',0xa5899384:'module',0x9890a8d3:'kernel',0x5e70b914:'vdk',0x8f1a3a59:'enable',0xa1173889:'disable'}
R=(UC_ARM_REG_R0,UC_ARM_REG_R1,UC_ARM_REG_R2,UC_ARM_REG_R3)
class Vita:
    def __init__(s,main,helper,loader=0):
        s.files={'ur0:x':b''}; s.loader=loader; s.log=[]; s.hooks={}; s.at=0x60000000; s.u=Uc(UC_ARCH_ARM,UC_MODE_THUMB); s.names={}; s.fds={}
        for a,n in((0x60000000,0x400000),(0x70000000,0x100000),(0xF0000000,0x10000)): s.u.mem_map(a,n)
        s.u.mem_write(0xF0000000,struct.pack('<2I',0xE12FFF1E,0xE12FFF1E)); s.main=s.load(main,0x81000000); s.helper=s.load(helper,0x82000000); s.u.hook_add(UC_HOOK_CODE,s.code)
        s.u.reg_write(UC_ARM_REG_C1_C0_2,s.u.reg_read(UC_ARM_REG_C1_C0_2)|0xF<<20); s.u.reg_write(UC_ARM_REG_FPEXC,0x40000000); s.depth=0
    def load(s,f,base):
        d=open(f,'rb').read(); eo,po,_,si=struct.unpack_from('<4Q',d,0x40); e=struct.unpack_from('<16sHHIIIIIHHHHHH',d,eo); segs=[]; s.u.mem_map(base,0x100000); g=base-0x81000000
        for i in range(e[10]):
            off,n,c,_=struct.unpack_from('<4Q',d,si+32*i); b=d[off:off+n]; b=zlib.decompress(b) if c==2 else b; ph=struct.unpack_from('<8I',d,po+32*i); segs.append(b)
            if ph[0]==1: s.u.mem_write(ph[2]+g,b)
        if g: # the few absolute addresses, moved: segment 2 holds them, but a scan is enough for 300 bytes of code
            for k in range(0,len(segs[0])-3,4):
                v=struct.unpack_from('<I',segs[0],k)[0]
                if 0x81000000<=v<0x81100000: s.u.mem_write(base+k,struct.pack('<I',v+g))
        t=segs[0]; o=e[4]&0x3FFFFFFF; I=struct.unpack_from('<4I',t,o+0x24); n=struct.unpack_from('<H',t,I[0]+6)[0]; nt,et=struct.unpack_from('<2I',t,I[0]+0x18); start=next(struct.unpack_from('<I',t,et-0x81000000+4*k)[0] for k in range(n) if struct.unpack_from('<I',t,nt-0x81000000+4*k)[0]==0x935CD196); p=I[2]
        while p<I[3]:
            z=struct.unpack_from('<H',t,p)[0]; w=struct.unpack_from('<%dI'%(z//4),t,p); a,b=(w[7],w[8]) if z==0x34 else (w[6],w[7])
            for k in range(struct.unpack_from('<H',t,p+6)[0]): x=struct.unpack_from('<I',t,b-0x81000000+4*k)[0]+g&~1; s.names[x]=N[struct.unpack_from('<I',t,a-0x81000000+4*k)[0]]; s.u.mem_write(x,struct.pack('<I',0xE12FFF1E))
            p+=z
        return start+g
    def new(s,b): a=s.at; s.at+=(len(b)+31)&~15; s.u.mem_write(a,b); return a
    def text(s,a): return bytes(s.u.mem_read(a,200)).split(b'\0')[0].decode() if a else ''
    def has(s,p): return p in s.files
    def code(s,u,a,n,_):
        k=s.names.get(a)
        if not k: return
        r=[u.reg_read(x) for x in R]; v=0; sp=u.reg_read(UC_ARM_REG_SP)
        if k=='uri': p=s.text(r[1]); s.log.append(('uri',p)); v=-1 if p.endswith('VITASHELL') else 0
        elif k=='open': p=s.text(r[0]); s.files.setdefault(p,b''); v=len(s.fds)+5; s.fds[v]=p; (r[1]&0x400) and s.files.__setitem__(p,b'')
        elif k=='write': s.files[s.fds[r[0]]]+=bytes(u.mem_read(r[1],r[2])); v=r[2]
        elif k=='cpy': u.mem_write(r[0],bytes(u.mem_read(r[1],r[2]))); v=r[0]
        elif k=='set': u.mem_write(r[0],bytes([r[1]&255])*r[2]); v=r[0]
        elif k=='fmt':
            q=[r[3],*struct.unpack('<6I',bytes(u.mem_read(sp,24)))]; b=re.sub(r'%(s|d|08X)',lambda m:(lambda x:s.text(x) if m[1]=='s' else str(x) if m[1]=='d' else '%08X'%x)(q.pop(0)),s.text(r[2])).encode(); u.mem_write(r[0],b+b'\0'); v=len(b)
        elif k=='cmp': v=(s.text(r[0])!=s.text(r[1]))
        elif k=='stat': p=s.text(r[0]); v=0 if s.has(p) else -1; v or u.mem_write(r[1],bytes(0x40)); v or u.mem_write(r[1]+8,struct.pack('<q',len(s.files.get(p,b''))))
        elif k=='str': i=s.text(r[0]).find(s.text(r[1])); v=r[0]+i if i>=0 else 0
        elif k=='reg': u.mem_write(r[2],struct.pack('<I',5))
        elif k=='alloc': s.block=s.new(bytes(r[2])); v=9
        elif k=='base': u.mem_write(r[1],struct.pack('<I',s.block))
        elif k=='hook': # (ref, args): module, library, function, ours
            lib,fn,ours=struct.unpack('<4I',bytes(u.mem_read(r[1],16)))[1:] if 0 else struct.unpack('<5I',bytes(u.mem_read(r[1],20)))[2:5]; s.hooks[fn]=ours; ref=s.new(struct.pack('<5I',0,0,0xF0000000,0,0)); u.mem_write(r[0],struct.pack('<I',ref)); v=len(s.hooks)
        elif k in('reset','idu','product','off','suspend','screen','closeapps'): s.log.append(k)
        elif k=='kernel': # Settings cannot see into ux0:app, the kernel can
            p=s.text(r[0]); s.log.append(('kernel',p.split('/')[-1])); assert p.startswith('ur0:data/settingsdeploy/'); v=s.loader
        elif k in('enable','disable'): s.log.append((k,r[0]))
        elif k=='vdk':
            c=r[0]; s.log.append(('vdk',c,r[1]))
        elif k=='load':
            if s.text(r[0]).endswith('vd.suprx'): u.reg_write(UC_ARM_REG_R0,r[1]); u.reg_write(UC_ARM_REG_R1,r[2]); u.reg_write(UC_ARM_REG_PC,s.helper); return # straight on: it returns to whom asked
            v=77
        u.reg_write(UC_ARM_REG_R0,v&0xFFFFFFFF)
    def call(s,fn,*a):
        u=s.u; [u.reg_write(x,y&0xFFFFFFFF) for x,y in zip(R,a)]; u.reg_write(UC_ARM_REG_SP,0x700F0000); u.mem_write(0x700F0000,struct.pack('<2I',*(list(a[4:])+[0,0])[:2])); u.reg_write(UC_ARM_REG_LR,0xF0000101); u.emu_start(fn|1,0xF0000100); v=u.reg_read(UC_ARM_REG_R0); return v-(v>>31<<32)
    def z(s,t): return s.new(t.encode()+b'\0')
def ready(**k):
    v=Vita(sys.argv[1],sys.argv[2],**k); assert v.call(v.main,0,0)==0 and len(v.hooks)==1; v.call(v.hooks[0x2DCC4AFA],v.z('vs0:app/NPXS10015/system_settings_core.suprx'),0,0,0,0,0); assert len(v.hooks)==7,v.hooks
    f=v.new(bytes(44));  v.call(v.hooks[0xF5354FEF],v.new(struct.pack('<2I',0,v.z('system_settings_plugin'))),0,f); v.button=struct.unpack('<I',v.u.mem_read(f+24,4))[0]; assert v.button; v.made=struct.unpack('<I',v.u.mem_read(f+20,4))[0]; assert v.made
    v.press=lambda i:(v.log.clear(),v.call(v.button,v.z('sdpl_b_'+i),0,0))[1]; v.put=lambda n,x:v.call(v.hooks[0xD72EA399],v.z('/CONFIG/SDPL'),v.z(n),x); return v
if __name__=='__main__':
    v=ready(); x=b'<system_settings plugin="system_settings_plugin"><setting_list id="s"><link id="a"/></setting_list></system_settings>'; assert v.call(v.hooks[0x19FE55A8],0,v.new(x),len(x),0) is not None; page=bytes(v.u.mem_read(v.block,20000)); assert page.startswith(x[:60]) and b'sdpl_l_main' in page; import xml.etree.ElementTree as X; end=page.index(b'</system_settings>')+18; assert [e.get('id') for e in X.fromstring(page[:end])[0]]==['a','sdpl_l_main','sdpl_l_power']
    # a button of Paf, as far as we look at it: a table of its functions, two of which say what it is
    yes=v.new(struct.pack('<2I',0xE3A00001,0xE12FFF1E)); no=v.new(struct.pack('<2I',0xE3A00000,0xE12FFF1E))
    def widget(kind): t=v.new(bytes(0x64)+struct.pack('<2I',kind,no)); return v.new(struct.pack('<I',t))
    w={i:widget(yes) for i in('sdpl_b_files','sdpl_b_henkaku','sdpl_l_fw','sdpl_b_why','sdpl_b_quick','theirs')}; v.log.clear()
    for i,o in w.items(): v.call(v.made,v.z(i),o)
    assert v.log==[('disable',w['sdpl_b_henkaku']),('disable',w['sdpl_l_fw']),('disable',w['sdpl_b_quick'])],v.log
    v.log.clear(); v.call(v.made,v.z('sdpl_b_reboot'),widget(no)); assert not v.log # not a button: left alone
    assert v.press('files')<0 and v.log==[('uri','psgm:play?titleid=VITASHELL')]; assert v.press('reboot')==0 and v.log==['reset'],'always'
    v.log.clear(); assert v.press('henkaku')<0 and not v.log and v.press('why')<0 and v.press('credits')<0 and not v.log
    v.put('armed',1); assert v.log==[('enable',w['sdpl_b_henkaku']),('enable',w['sdpl_l_fw'])],v.log
    v.log.clear(); v.put('accept',1); assert v.log==[('enable',w['sdpl_b_quick'])],v.log
    assert v.press('quick')<0 and not v.log and v.press('install')<0 and not v.log # nothing is installed by this version
    assert v.press('henkaku')==0 and v.log==[('uri','http://jailbreak.psp2.dev/')]; assert v.press('reboot')==0 and v.log==['reset']; assert v.press('files')<0 and v.log==[('uri','psgm:play?titleid=VITASHELL')]
    assert v.press('battery')==0 and v.log==[('kernel','cfgk_v05.skprx'),('vdk',0,1),('vdk',12,0)],v.log; assert v.press('grw0')==0 and ('vdk',1,0) in v.log; assert v.press('avls')==0 and v.log==[('kernel','naavls.skprx')]; assert v.press('engine')==0 and v.log==[('kernel','engine.skprx')]; assert v.press('idu')==0 and v.log==['idu']
    v.log.clear(); v.put('armed',0); assert [c[0] for c in v.log]==['disable']*2; assert v.press('battery')<0 and not v.log
    v.put('armed',1); assert v.press('apps')==0 and v.log==[('uri','psgm:play?titleid=RTAP00001')] and v.files['ur0:data/settingsdeploy/want.txt'].startswith(b'app VITASHELL\napp NEOVITADB\n'); v.put('p_fdfix',0); assert v.press('plugs')==0 and v.files['ur0:data/settingsdeploy/want.txt'].count(b'plugin ')==4
    b=ready(loader=0x8002D013); b.put('armed',1); assert b.press('engine')==0; b=ready(loader=0x90010007); b.put('armed',1); assert b.press('battery')<0 and len(b.log)==1
    for i,k in(('off','off'),('suspend','suspend'),('screen','screen'),('close','closeapps')): assert v.press(i)==0 and v.log==[k],(i,v.log)
    assert v.press('zzz')==0 and not v.log; print('all right')
