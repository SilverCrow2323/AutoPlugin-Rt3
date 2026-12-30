"""The engine on an emulated ARM: run_engine.py engine.self picture.png. Checks the build and draws its screen; Sony's part is pretend."""
import struct,sys,run_arm as R
from unicorn.arm_const import *
Q={0x34efd876:'write',0xc70b8886:'close',0x632980d7:'set',0x6c60ac61:'open',0x8cba03d5:'fmt',0xe20ed0f3:'remove',0xb8ef5818:'base',0xb9d5ebde:'alloc',0x7a410b64:'show',0xa9c3ced6:'pad',0x7595d9aa:'exit'}
class N(dict):
    def __missing__(s,k): return Q.get(k,'nid_%08x'%k)
R.N=N()
class Vita(R.Vita):
    def code(s,u,a,n,x):
        k=s.names.get(a)
        if k not in('alloc','base','show','pad','exit') and not str(k).startswith('nid_'): return super().code(u,a,n,x)
        r=[u.reg_read(i) for i in R.R]; v=0; s.log.append(k)
        if k=='alloc': u.mem_map(0x90000000,0x200000); v=9
        elif k=='base': u.mem_write(r[1],struct.pack('<I',0x90000000))
        elif k=='pad': u.mem_write(r[1]+8,struct.pack('<I',0x2000)); v=1
        elif k=='exit': u.emu_stop(); return
        u.reg_write(UC_ARM_REG_R0,v&0xFFFFFFFF)
v=Vita(sys.argv[1],sys.argv[1]); v.call(v.main,0,0); text=v.files['ur0:data/settingsdeploy/engine.txt'].decode(); print(text)
assert text.endswith('closed\n') and 'write on ud0' in text and 'show' in v.log and v.log[-1]=='exit'
if len(sys.argv)>2:
    from PIL import Image
    Image.frombytes('RGBA',(960,544),bytes(v.u.mem_read(0x90000000,960*544*4))).convert('RGB').save(sys.argv[2])
