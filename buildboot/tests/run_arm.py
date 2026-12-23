"""Runs the built plugin on an emulated ARM: run_arm.py buildboot.skprx (or taizeppelin.skprx). Needs unicorn."""
import struct,sys,zlib
from unicorn import *; from unicorn.arm_const import *
def load(f):
    d=open(f,'rb').read(); eo,po,_,si=struct.unpack_from('<4Q',d,0x40); e=struct.unpack_from('<16sHHIIIIIHHHHHH',d,eo); segs=[]
    for i in range(e[10]):
        off,n,c,_=struct.unpack_from('<4Q',d,si+32*i); b=d[off:off+n]; ph=struct.unpack_from('<8I',d,po+32*i); segs.append((ph[0],ph[2],ph[5],zlib.decompress(b) if c==2 else b))
    return e[4]&0x3FFFFFFF,segs
NID={0x75192972:'open',0xF99DD8A3:'close',0xE17EFC03:'read',0x21EE91F0:'write',0x0D7BB3E1:'remove',0xDC0C4997:'rename',0xEA1D3A34:'pad',0xC94850C9:'alloc',0xA841EDDA:'base',0xC6674E7D:'thread',0x21F5419B:'start',0x0442D852:'reset',0x2B7C7CF4:'standby',0xDC8F52F8:'slot',0x5182E212:'fw',0xC6E83F34:'tv',0x4B675D05:'delay',0x289D82FE:'frame',0x009E1C61:'free'}
class Vita:
    def __init__(s,path,files,keys,blocks=('xmc',),sd=True):
        s.files={k:bytearray(v) for k,v in files.items()}; s.keys=list(keys); s.blocks=blocks; s.log=[]; s.fds={}; s.threads={}; s.next=0x90000000; s.peeks=0; s.mem={}
        u=s.u=Uc(UC_ARCH_ARM,UC_MODE_THUMB); entry,segs=load(path); u.mem_map(0x81000000,0x200000); u.mem_map(0x90000000,0x2000000); u.mem_map(0x70000000,0x100000); u.mem_map(0xF0000000,0x10000)
        for t,va,n,b in segs:
            if t==1: u.mem_write(va,b)
        s.text=bytes(segs[0][3]); I=struct.unpack_from('<4I',s.text,entry+0x24); s.start,s.names=0,{}
        ex=I[0]; n=struct.unpack_from('<H',s.text,ex+6)[0]; nt,et=struct.unpack_from('<2I',s.text,ex+0x18)
        for k in range(n):
            if struct.unpack_from('<I',s.text,nt-0x81000000+4*k)[0]==0x935CD196: s.start=struct.unpack_from('<I',s.text,et-0x81000000+4*k)[0]
        p=I[2]
        while p<I[3]:
            z=struct.unpack_from('<H',s.text,p)[0]; w=struct.unpack_from('<%dI'%(z//4),s.text,p); f,t=(w[7],w[8]) if z==0x34 else (w[6],w[7])
            for k in range(struct.unpack_from('<H',s.text,p+6)[0]): nid=struct.unpack_from('<I',s.text,f-0x81000000+4*k)[0]; at=struct.unpack_from('<I',s.text,t-0x81000000+4*k)[0]; s.names[at&~1]=NID.get(nid,hex(nid)); u.mem_write(at&~1,struct.pack('<I',0xE12FFF1E)); s.starts(at&~1)
            p+=z
        u.mem_write(0x70002430,struct.pack('<I',0x70004000)); u.mem_write(0x70004024,struct.pack('<I',0x10000 if sd else 0))
        u.hook_add(UC_HOOK_CODE,s.code)
        u.reg_write(UC_ARM_REG_C1_C0_2,u.reg_read(UC_ARM_REG_C1_C0_2)|0xF<<20); u.reg_write(UC_ARM_REG_FPEXC,0x40000000)
    def starts(s,at): # ksceKernelStartThread runs the thread, if the hook gives it one in r4
        if s.names[at]!='start': return
        del s.names[at]; s.names[0xF0001004]='start'; s.u.mem_write(at,struct.pack('<2I',0xE51FF004,0xF0001000)); s.u.mem_write(0xF0001000,struct.pack('<6I',0xE92D4010,0xE1A00000,0xE3540000,0x112FFF34,0xE3A00000,0xE8BD8010))
    def cstr(s,a): return bytes(s.u.mem_read(a,160)).split(b'\0')[0].decode()
    def code(s,u,a,n,_):
        if a not in s.names: return
        k=s.names[a]; r=[u.reg_read(x) for x in (UC_ARM_REG_R0,UC_ARM_REG_R1,UC_ARM_REG_R2,UC_ARM_REG_R3)]; v=0
        if k=='open':
            p=s.cstr(r[0])
            if p.startswith('sdstor0:'): v=5 if any(b in p for b in s.blocks) else -1
            elif r[1]&2:
                s.log.append('write '+p); v=len(s.fds)+10; (r[1]&0x100) or s.files.__setitem__(p,bytearray()); s.fds[v]=[p,0]; s.files.setdefault(p,bytearray())
            elif p in s.files: v=len(s.fds)+10; s.fds[v]=[p,0]
            else: v=-1
        elif k=='read': f=s.fds[r[0]]; b=bytes(s.files[f[0]][f[1]:f[1]+r[2]]); u.mem_write(r[1],b); f[1]+=len(b); v=len(b)
        elif k=='write': s.files[s.fds[r[0]][0]]+=u.mem_read(r[1],r[2]); v=r[2]
        elif k=='remove': p=s.cstr(r[0]); v=0 if s.files.pop(p,None) is not None else -1; v or s.log.append('remove '+p)
        elif k=='pad':
            s.peeks+=1; key=0
            if s.peeks<4: key=s.first
            elif s.peeks%2==0 and s.keys: key=s.keys.pop(0)
            elif s.peeks%2==0: u.emu_stop()
            u.mem_write(r[1]+8,struct.pack('<I',key)); v=1
        elif k=='alloc': v=len(s.mem)+100; s.mem[v]=s.next; s.next+=(r[2]+0xFFFFF)&~0xFFFFF
        elif k=='base': u.mem_write(r[1],struct.pack('<I',s.mem[r[0]]))
        elif k=='thread': v=len(s.threads)+50; s.threads[v]=(s.cstr(r[0]),r[1])
        elif k=='start':
            name,fn=s.threads[r[0]]; s.log.append('thread '+name)
            u.reg_write(UC_ARM_REG_R4,fn if name=='buildboot_look' else 0); return # at once, when it is waited for
        elif k in('reset','standby'): s.log.append(k); s.done=k; u.emu_stop()
        elif k=='slot': v=0x70000000
        elif k=='fw': u.mem_write(r[0]+0x20,struct.pack('<I',0x03650011))
        elif k=='frame': assert struct.unpack('<6I',u.mem_read(r[0],24))[1:]==(s.mem[100],960,0,960,544)
        u.reg_write(UC_ARM_REG_R0,v&0xFFFFFFFF)
    def call(s,fn):
        u=s.u; u.reg_write(UC_ARM_REG_SP,0x700F0000); u.reg_write(UC_ARM_REG_LR,0xF0000001); pc=fn; s.done=None
        u.emu_start(pc,0xF0000000); return u.reg_read(UC_ARM_REG_R0) if u.reg_read(UC_ARM_REG_PC)==0xF0000000 else None
UP,DOWN,X,O,SQ=0x10,0x40,0x4000,0x2000,0x8000
if __name__=='__main__':
    f=sys.argv[1]; C={'ur0:tai/config.txt':b'*KERNEL\nur0:tai/taizeppelin.skprx\nur0:tai/buildboot.skprx\nur0:tai/storagemgr.skprx\n','ur0:tai/storage_config.txt':b'GCD=ux0\nMCD=uma0\n'}
    def run(first,keys,files=C,**k): v=Vita(f,files,keys,**k); v.first=first; return v,v.call(v.start)
    v,r=run(0,[]); assert r==1 and not v.log,(r,v.log); print('without X: nothing')
    v,r=run(X,[DOWN,X]); assert r==0 and v.files['ur0:tai/storage_config.txt']==b'MCD=ux0\nGCD=uma0\n',(r,v.log,v.files); print('card:',v.log)
    end=next(fn for n,fn in v.threads.values() if n=='buildboot_end'); v.keys=[]; v.call(end); assert v.files['ur0:tai/storage_config.txt']==C['ur0:tai/storage_config.txt'] and 'ur0:tai/buildboot/before.bin' not in v.files,v.files; print('afterwards the old settings are back')
    v,r=run(X,[UP,X],sd=False); assert v.done=='standby',v.log; v,r=run(X,[DOWN,DOWN,X],sd=False,blocks=()); assert v.done=='reset',v.log; print('off and restart')
    print('all right')
