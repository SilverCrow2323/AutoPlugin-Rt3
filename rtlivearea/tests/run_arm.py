#!/usr/bin/env python3
"""The finished .suprx on an emulated ARM, with the calls they import answered here: run_arm.py rtlivearea.suprx order.suprx.
It checks the build, not Sony's code.  pip install unicorn"""
import ctypes as C, os, re, struct, sys, tempfile, zlib
from unicorn import *; from unicorn.arm_const import *
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import test_rtlivearea as T
R = (UC_ARM_REG_R0, UC_ARM_REG_R1, UC_ARM_REG_R2, UC_ARM_REG_R3)
P = 'ur0:data/rtlivearea/'; DB = 'ur0:shell/db/app.db'
def table():  # number of a function -> its name
    import glob, yaml; out = {}
    for f in glob.glob(os.environ.get('HEADERS', '/tmp/vita-headers') + '/db/360/*.yml'):
        for m in yaml.safe_load(open(f))['modules'].values():
            for l in m['libraries'].values():
                for n, x in (l.get('functions') or {}).items(): out.setdefault(x, n)
    import hashlib
    for n in ('taiGetModuleInfo', 'taiHookFunctionImportForUser', 'taiHookRelease'): out[int(hashlib.sha256(n.encode()).hexdigest()[:8], 16)] = n
    return out
NAMES = table()
class Vita:
    def __init__(s, path, files, shell):
        s.files, s.shell, s.hooks, s.log, s.at, s.fds, s.db, s.st, s.ticks = files, shell, {}, [], 0x60000000, {}, {}, {}, 0; s.alone = s.silent = False; s.most_memory = 0; u = s.u = Uc(UC_ARCH_ARM, UC_MODE_THUMB)
        for a, n in ((0x60000000, 0x1000000), (0x70000000, 0x100000), (0xF0000000, 0x10000), (0x81000000, 0x200000)): u.mem_map(a, n)
        u.mem_write(0xF0000000, struct.pack('<2I', 0xE12FFF1E, 0xE12FFF1E)); u.reg_write(UC_ARM_REG_C1_C0_2, u.reg_read(UC_ARM_REG_C1_C0_2) | 0xF << 20); u.reg_write(UC_ARM_REG_FPEXC, 0x40000000)
        d = open(path, 'rb').read(); eo, po, _, si = struct.unpack_from('<4Q', d, 0x40); e = struct.unpack_from('<16sHHIIIIIHHHHHH', d, eo); segs = []
        for i in range(e[10]):
            off, n, c, _ = struct.unpack_from('<4Q', d, si + 32 * i); b = d[off:off + n]; b = zlib.decompress(b) if c == 2 else b; ph = struct.unpack_from('<8I', d, po + 32 * i); segs.append(b)
            if ph[0] == 1: u.mem_write(ph[2], b)
        t = segs[0]; o = e[4] & 0x3FFFFFFF; I = struct.unpack_from('<4I', t, o + 0x24); w32 = lambda a: struct.unpack_from('<I', t, a - 0x81000000)[0]; n = struct.unpack_from('<H', t, I[0] + 6)[0]; nt, et = struct.unpack_from('<2I', t, I[0] + 0x18); s.start = next(w32(et + 4 * k) for k in range(n) if w32(nt + 4 * k) == 0x935CD196); p = I[2]; s.names = {}
        while p < I[3]:
            z = struct.unpack_from('<H', t, p)[0]; w = struct.unpack_from('<%dI' % (z // 4), t, p); a, b = (w[7], w[8]) if z == 0x34 else (w[6], w[7])
            for k in range(struct.unpack_from('<H', t, p + 6)[0]): x = w32(b + 4 * k) & ~1; s.names[x] = NAMES[w32(a + 4 * k)]; u.mem_write(x, struct.pack('<I', 0xE12FFF1E))
            p += z
        u.hook_add(UC_HOOK_CODE, s.code)
    def new(s, b): a = s.at; s.at += (len(b) + 31) & ~15; s.u.mem_write(a, bytes(b)); return a
    def z(s, t): return s.new(t.encode() + b'\0')
    def text(s, a): return bytes(s.u.mem_read(a, 600)).split(b'\0')[0].decode() if a else ''
    def fmt(s, f, take): return re.sub(r'%(\d*)([sduX])', lambda m: (lambda x: s.text(x) if m[2] == 's' else str(x - (x >> 31 << 32)) if m[2] in 'du' else '%08X' % x)(take()), f)
    def code(s, u, a, n, _):
        k = s.names.get(a)
        if not k: return
        r = [u.reg_read(x) for x in R]; sp = u.reg_read(UC_ARM_REG_SP); more = lambda i: struct.unpack('<I', u.mem_read(sp + 4 * i, 4))[0]; v, F, w = 0, s.files, lambda a, f, *x: u.mem_write(a, struct.pack('<' + f, *x))
        if k == 'sceClibMemset': u.mem_write(r[0], bytes([r[1] & 255]) * r[2]); v = r[0]
        elif k == 'sceClibMemcpy': u.mem_write(r[0], bytes(u.mem_read(r[1], r[2]))); v = r[0]
        elif k == 'sceClibMemcmp': v = bytes(u.mem_read(r[0], r[2])) != bytes(u.mem_read(r[1], r[2]))
        elif k == 'sceClibStrnlen': v = min(len(s.text(r[0])), r[1])
        elif k == 'sceClibStrcmp': v = s.text(r[0]) != s.text(r[1])
        elif k == 'sceClibStrstr': i = s.text(r[0]).find(s.text(r[1])); v = r[0] + i if i >= 0 else 0
        elif k in ('sceClibSnprintf', 'sceClibVsnprintf'):
            q = [r[3], *(more(i) for i in range(8))] if k == 'sceClibSnprintf' else list(struct.unpack('<10I', u.mem_read(r[3], 40))); b = s.fmt(s.text(r[2]), lambda: q.pop(0)).encode(); u.mem_write(r[0], b[:r[1] - 1] + b'\0'); v = len(b)
        elif k == 'sceIoOpen':
            p = s.text(r[0])
            if p not in F and not r[1] & 0x200: v = 0x80010002
            else: F.setdefault(p, bytearray()); v = len(s.fds) + 5; s.fds[v] = [p, 0]; r[1] & 0x400 and F.__setitem__(p, bytearray())
        elif k == 'sceIoRead': h = s.fds[r[0]]; b = F[h[0]][h[1]:h[1] + r[2]]; h[1] += len(b); u.mem_write(r[1], bytes(b)); v = len(b)
        elif k == 'sceIoPread': o = struct.unpack('<q', u.mem_read(sp, 8))[0]; b = F[s.fds[r[0]][0]][o:o + r[2]]; u.mem_write(r[1], bytes(b)); v = len(b)
        elif k == 'sceIoWrite': F[s.fds[r[0]][0]] += u.mem_read(r[1], r[2]); v = r[2]
        elif k == 'sceIoGetstat':
            b = F.get(s.text(r[0])); v = 0x80010002 if b is None else 0
            if b is not None: u.mem_write(r[1], bytes(88)); w(r[1] + 8, 'q', len(b))
        elif k == 'sceIoRemove': v = 0 if F.pop(s.text(r[0]), None) is not None else 0x80010002
        elif k == 'sceIoRename':
            a_, b_ = s.text(r[0]), s.text(r[1]); v = 0x80010002 if a_ not in F else 0x80010011 if b_ in F else 0
            if not v: F[b_] = F.pop(a_)
        elif k == 'sceKernelAllocMemBlock': s.most_memory += r[2]; s.block = s.new(bytes(r[2])); s.blocks = {**getattr(s, 'blocks', {}), len(s.log) + s.at: s.block}; v = 9
        elif k == 'sceKernelGetMemBlockBase': w(r[1], 'I', s.block)
        elif k == 'sceKernelCreateThread': s.body = r[1]; v = 6
        elif k == 'sceKernelStartThread':
            if s.shell and not s.alone: s.log.append('thread')
            else: u.reg_write(UC_ARM_REG_R0, r[1]); u.reg_write(UC_ARM_REG_R1, r[2]); u.reg_write(UC_ARM_REG_PC, s.body); return
        elif k == 'sceKernelDelayThread':
            s.ticks += 1
            if s.shell and s.ticks > s.most: u.emu_stop()
            if P + 'ask' in F and not s.shell and not s.silent: # the other half, for as long as it takes to answer
                del F[P + 'ask']; o = Vita(sys.argv[1], F, True); o.most = 130; assert o.call(o.start, 0, 0) == 0; F[P + 'ask'] = bytearray(); o.call(o.body, 0, 0)
        elif k == 'taiGetModuleInfo': v = 0 if s.text(r[0]) == ('SceShell' if s.shell else 'SceSettings') else -1
        elif k == 'taiHookFunctionImportForUser': fn, ours = struct.unpack('<5I', u.mem_read(r[1], 20))[3:]; s.hooks[fn] = ours; w(r[0], 'I', s.new(struct.pack('<5I', 0, 0, 0xF0000000, 0, 0))); v = len(s.hooks)
        elif k == 'sceRegMgrGetKeyInt': w(r[2], 'I', 5)
        elif k == 'scePowerRequestColdReset': s.log.append('reset')
        elif k == 'sceAppMgrLaunchAppByName2ForShell': s.log.append(s.text(r[0]))
        elif k == 'sceKernelLoadStartModule':
            assert s.text(r[0]) == P + 'order.suprx' and not s.alone; o = Vita(sys.argv[2], F, True); c, a_ = struct.unpack('<2I', u.mem_read(r[2], 8)); o.alone = True; o.answer = o.new(bytes(8))
            v = 0x40010001 if o.call(o.start, 8, o.new(struct.pack('<2I', o.new(u.mem_read(c, 2048)), o.answer))) == 1 else -1; u.mem_write(a_, bytes(o.u.mem_read(o.answer, 8))); s.used = o.most_memory
        elif k == 'sceIoPwrite': o = struct.unpack('<q', u.mem_read(sp, 8))[0]; b = F[s.fds[r[0]][0]]; b.extend(bytes(max(0, o + r[2] - len(b)))); b[o:o + r[2]] = u.mem_read(r[1], r[2]); v = r[2]
        elif k == 'sceIoLseek': v = len(F[s.fds[r[0]][0]]); u.reg_write(UC_ARM_REG_R1, 0); assert more(0) == 2
        elif k == 'sceIoChstatByFd': o = struct.unpack('<q', u.mem_read(r[1] + 8, 8))[0]; del F[s.fds[r[0]][0]][o:]
        elif k == 'sceKernelGetProcessTimeWide': v = 12345; u.reg_write(UC_ARM_REG_R1, 0)
        elif k == 'sceKernelGetFreeMemorySize': w(r[0] + 4, 'I', 9 << 20)
        elif k not in ('sceIoClose', 'sceIoMkdir', 'sceIoSyncByFd', 'sceIoSync', 'sceKernelExitThread', 'sceKernelWaitThreadEnd', 'sceKernelDeleteThread', 'sceKernelFreeMemBlock'): raise SystemExit('not answered: ' + k)
        u.reg_write(UC_ARM_REG_R0, int(v) & 0xFFFFFFFF)
    def call(s, fn, *a):
        u = s.u; [u.reg_write(x, y & 0xFFFFFFFF) for x, y in zip(R, a)]; u.reg_write(UC_ARM_REG_SP, 0x700F0000); u.mem_write(0x700F0000, struct.pack('<2I', *(list(a[4:]) + [0, 0])[:2])); u.reg_write(UC_ARM_REG_LR, 0xF0000101); u.emu_start(fn | 1, 0xF0000100); v = u.reg_read(UC_ARM_REG_R0); return v - (v >> 31 << 32)
def boot(files, ticks=400): v = Vita(sys.argv[1], files, True); v.most = ticks; assert v.call(v.start, 0, 0) == 0; v.call(v.body, 0, 0); return v
def settings(files):
    v = Vita(sys.argv[1], files, False); assert v.call(v.start, 0, 0) == 0 and len(v.hooks) == 1; v.call(v.hooks[0x2DCC4AFA], v.z('vs0:app/NPXS10015/system_settings_core.suprx'), 0, 0, 0, 0, 0); assert len(v.hooks) == 7
    x = b'<system_settings plugin="system_settings_plugin"><setting_list id="s"><link id="henkaku_settings"/><link id="a"/></setting_list></system_settings>'; v.call(v.hooks[0x19FE55A8], 0, v.new(x), len(x), 0); v.page = bytes(v.u.mem_read(v.block, 30000)).split(b'\0')[0].decode()
    f = v.new(bytes(44)); v.call(v.hooks[0xF5354FEF], v.new(struct.pack('<2I', 0, v.z('system_settings_plugin'))), 0, f); b = struct.unpack('<I', v.u.mem_read(f + 24, 4))[0]; assert b
    v.press = lambda i: v.call(b, v.z(i), 0, 0); v.put = lambda n, y: v.call(v.hooks[0xD72EA399], v.z('/CONFIG/RTLA'), v.z(n), y)
    def say(i): p = v.call(v.hooks[0x19CEFDA7], 0, v.new(struct.pack('<I', v.z(i)))) & 0xFFFFFFFF; return bytes(v.u.mem_read(p, 800)).decode('utf-16le', 'ignore').split('\0')[0]
    v.say = say; return v
if __name__ == '__main__':
    import xml.etree.ElementTree as X
    look = lambda f: (open(T.TMP + '/l', 'wb').write(f[DB]), T.look(T.TMP + '/l'))[1]
    files = {DB: bytearray(open(T.database([{0: T.A, 1: T.B, 2: T.SET, 3: T.D, 4: T.G(1)}, {0: T.G(3)}]), 'rb').read())}; first = look(files); boot(files); assert files[P + 'system.txt'].count(b'\n') == 3, files[P + 'log.txt']
    v = settings(files); x = X.fromstring(v.page); assert [e.get('id') for e in x[0]][:2] == ['henkaku_settings', 'rtla_l_main']; assert v.say('rtla_t_main') == 'Applicazioni di Sistema' and v.say('rtla_a_NPXS10001').startswith('Nome'); assert v.press('rtla_b_apply') < 0 and 'già così' in v.say('rtla_error'), (v.say('rtla_error'), files[P + 'log.txt'].decode())
    v.put('hideNPXS10000', 1); v.put('hideNPXS10002', 1); assert v.press('rtla_b_apply') == 0 and v.log == ['reset'], (v.say('rtla_error'), files[P + 'log.txt']); assert look(files) == first
    boot(files); assert look(files) == ([{0: T.B, 1: T.SET, 2: T.G(1)}, {0: T.G(3)}], {}, [T.A, T.D]), files[P + 'log.txt']; assert v.press('rtla_o_NPXS10001') == 0 and files[P + 'open'] == b'NPXS10001'
    v = settings(files); v.put('on', 0); assert v.press('rtla_b_apply') == 0; boot(files); assert look(files) == first; big = {DB: bytearray(open(T.database([{k: T.G(p * 10 + k) if (p + k) % 9 else ('F-%d' % (1000001 + p * 10 + k)) for k in range(10) if p or k > 3} | ({0: T.A, 1: T.B, 2: T.SET, 3: T.D} if not p else {}) for p in range(10)], {-(1000001 + p * 10 + k): [T.G(9000 + p * 100 + k * 10 + i) for i in range(8)] for p in range(10) for k in range(10) if not (p + k) % 9 and (p or k > 3)}), 'rb').read())}
    boot(big); v = settings(big); v.put('hideNPXS10000', 1); v.put('hideNPXS10003', 1); assert v.press('rtla_b_apply') == 0, (v.say('rtla_error'), big[P + 'log.txt'].decode()); boot(big); assert look(big)[2] == [T.A, T.E]  or look(big)[2] == [T.A, T.D] or look(big)[2], big[P + 'log.txt']; print('a full home screen,', len(big[DB]) // 1024, 'KB')
    print('all right,', len(files), 'files:', *sorted(files)); print(files[P + 'log.txt'].decode())
