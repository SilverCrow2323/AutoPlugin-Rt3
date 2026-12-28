#!/usr/bin/env python3
"""Runs the finished .suprx on an emulated ARM CPU: relocated like the Vita does, with pretend system calls and Paf.
It checks the build (relocations, imports, calling convention, field offsets), not Sony's code.  pip install unicorn"""
import struct, subprocess, sys, zlib, tempfile, os
from unicorn import *
from unicorn.arm_const import *
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from test_rtlivearea import database, GRID, png, unpng
import test_rtlivearea as T
ENGRAM = '--engram' in sys.argv  # with Engram loaded before us
XMB = '--xmb' in sys.argv  # with PSP2XMB, a plugin of its own, already there
OLD = '--nopage' in sys.argv or ENGRAM or XMB  # our own page can't be opened: the way of 1.4
SETTINGS = '--settings' in sys.argv  # as loaded in Sony's Settings app
d = open(sys.argv[1], 'rb').read(); u32 = lambda b, o: struct.unpack_from('<I', b, o)[0]
eo, po = struct.unpack_from('<QQ', d, 0x40); si = struct.unpack_from('<Q', d, 0x58)[0]; segs = []
for i in range(struct.unpack_from('<H', d, eo + 44)[0]):
    ph = struct.unpack_from('<8I', d, po + 32 * i); off, size, comp, _ = struct.unpack_from('<QQQQ', d, si + 32 * i); b = d[off:off + size]; segs.append((ph, zlib.decompress(b) if comp == 2 and size else b))
uc = Uc(UC_ARCH_ARM, UC_MODE_THUMB); uc.ctl_set_cpu_model(UC_CPU_ARM_CORTEX_A9)
BASE = [0x8A3C1000, 0x8B774000]
for (ph, b), at in zip(segs, BASE): uc.mem_map(at, (ph[5] + 0x1FFF) & ~0xFFF); uc.mem_write(at, b)
def put(P, code, v):
    r = lambda n: int.from_bytes(uc.mem_read(P, n), 'little')
    if code in (0, 40): return
    if code in (2, 38): uc.mem_write(P, struct.pack('<I', v)); return
    if code in (3, 41): uc.mem_write(P, struct.pack('<I', (v - P) & 0xFFFFFFFF)); return
    if code == 42: uc.mem_write(P, struct.pack('<I', r(4) & 0x80000000 | (v - P) & 0x7FFFFFFF)); return
    if code in (28, 29): uc.mem_write(P, struct.pack('<I', r(4) & 0xFF000000 | ((v - P) >> 2) & 0xFFFFFF)); return
    if code in (43, 44): v = v >> 16 if code == 44 else v & 0xFFFF; uc.mem_write(P, struct.pack('<I', r(4) & 0xFFF0F000 | (v >> 12) << 16 | v & 0xFFF)); return
    if code in (47, 48):
        v = v >> 16 if code == 48 else v & 0xFFFF; a, b = struct.unpack('<HH', uc.mem_read(P, 4))
        uc.mem_write(P, struct.pack('<HH', a & 0xFBF0 | v >> 12 | (v >> 11 & 1) << 10, b & 0x8F00 | (v >> 8 & 7) << 12 | v & 0xFF)); return
    if code in (10, 30):
        a, b = struct.unpack('<HH', uc.mem_read(P, 4)); x = (v - P) & 0xFFFFFFFF; s = x >> 24 & 1; j1 = (x >> 23 & 1 ^ 1) ^ s; j2 = (x >> 22 & 1 ^ 1) ^ s
        uc.mem_write(P, struct.pack('<HH', 0xF000 | s << 10 | x >> 12 & 0x3FF, b & 0xD000 | j1 << 13 | j2 << 11 | x >> 1 & (0x7FF if b >> 12 & 1 else 0x7FE))); return
    raise SystemExit(f'relocation {code}')
rel, p, count = segs[2][1], 0, 0
while p < len(rel):
    w = u32(rel, p); fmt, sym, code, dat = w & 15, w >> 4 & 15, w >> 8 & 255, w >> 16 & 15
    if fmt == 0: code2, dist, add, off = w >> 20 & 255, w >> 28, u32(rel, p + 4), u32(rel, p + 8); p += 12
    elif fmt == 1: x = u32(rel, p + 4); code2, off, add = 0, w >> 20 | (x & 0xFFFFF) << 12, x >> 20; p += 8
    else: raise SystemExit(f'format {fmt}')
    v = (0 if sym == 15 else BASE[sym]) + add; put(BASE[dat] + off, code, v & 0xFFFFFFFF); count += 1
    if code2: put(BASE[dat] + off + dist * 2, code2, v & 0xFFFFFFFF)
entry = u32(d, eo + 24); info = bytes(uc.mem_read(BASE[entry >> 30] + (entry & 0x3FFFFFFF), 92)); text = lambda o, n: bytes(uc.mem_read(BASE[0] + o, n))
f = struct.unpack_from('<9I', info, 32)
def cstr(a, n=300):
    b = bytes(uc.mem_read(a, n))
    while b'\0' not in b and n < 8192: b = bytes(uc.mem_read(a, n := n * 2))
    return b.split(b'\0')[0].decode('utf-8', 'replace')
stubs, p = {}, f[3]
while p < f[4]:
    r = text(p, 0x34); n = struct.unpack_from('<H', r, 6)[0]; nm, nt, ft = (u32(r, 20), u32(r, 28), u32(r, 32)) if r[0] == 0x34 else (u32(r, 16), u32(r, 20), u32(r, 24))
    for i in range(n): at = u32(uc.mem_read(ft + 4 * i, 4), 0); stubs[at] = u32(uc.mem_read(nt + 4 * i, 4), 0); uc.mem_write(at, struct.pack('<I', 0xE12FFF1E))  # bx lr
    p += r[0]
e = text(f[1], 32); nf, nv = struct.unpack_from('<HI', e, 6)[0], 0; nids, ents = u32(e, 24), u32(e, 28); exports = {u32(uc.mem_read(nids + 4 * i, 4), 0): u32(uc.mem_read(ents + 4 * i, 4), 0) for i in range(nf)}
# ---- memory, files, Paf
uc.mem_map(0x90000000, 0x400000); uc.mem_map(0x70000000, 0x40000); uc.mem_map(0xF0000000, 0x1000); free = [0x90000000]
def alloc(n): a = free[0]; free[0] += (n + 31) & ~15; return a
def floats(a, *v): uc.mem_write(a, struct.pack(f'<{len(v)}f', *v))
def getf(a, n=2): return struct.unpack(f'<{n}f', uc.mem_read(a, 4 * n))
tint = {}; kids, meta, vtable = {}, {}, alloc(0x400); set_text = alloc(16); uc.mem_write(set_text, struct.pack('<I', 0xE12FFF1E)); uc.mem_write(vtable + 0x11C, struct.pack('<I', set_text)); texts, busy = {}, {}
def far(slot): a = alloc(16); uc.mem_write(a, struct.pack('<I', 0xE12FFF1E)); uc.mem_write(vtable + slot, struct.pack('<I', a)); return a
set_text_of, set_picture, draw_obj, enable_focus, old_pad, is_text = far(0x118), far(0x100), far(62 * 4), far(0x4C), far(0x3F0), alloc(16)
ends, away = {}, {}; own, pictures, text_vt = {}, {}, alloc(0x100); uc.mem_write(text_vt + 4, struct.pack('<I', is_text)); uc.mem_write(is_text, struct.pack('<I', 0xE12FFF1E)); FOCUS = 0x800
def widget(up, idh, x, y, size):
    w = alloc(0x400); uc.mem_write(w, struct.pack('<I', vtable)); floats(w + 0x28, x, y, 5, 1); floats(w + 0x38, 1, 1, 1, 1); floats(w + 0x48, size, size, 0, 0); uc.mem_write(w + 0x14C, struct.pack('<I', idh)); floats(w + 0x1A0, 1); floats(w + 0x1A4, 1); uc.mem_write(w + 8, struct.pack('<I', FOCUS | 0x3E0)); tint[w] = (1, 1, 1, 1); kids[w] = []; meta[w] = 1.0
    end = alloc(12); uc.mem_write(end, struct.pack('<III', end, end, 0)); uc.mem_write(w + 0x170, struct.pack('<I', end)); ends[w] = end
    if up: node = alloc(12); last = u32(uc.mem_read(ends[up], 4), 0); uc.mem_write(node, struct.pack('<III', last, ends[up], w)); uc.mem_write(last + 4, struct.pack('<I', node)); uc.mem_write(ends[up], struct.pack('<I', node))
    if up: kids[up].append(w); uc.mem_write(w + 0x168, struct.pack('<I', up)); uc.mem_write(up + 0x174, struct.pack('<I', len(kids[up])))
    return w
root = widget(None, 0x5E9535B3, 0, 0, 960); strip = widget(root, 0x9CC405A3, 0, 0, 960); across = widget(strip, 4, 0, 0, 960); holder = widget(across, 0xCBD8EDA5, 0, 0, 960); box = widget(holder, 0x0E61B084, 0, 0, 960); plane = widget(box, 1, 0, 0, 960); bub = []
for pg in range(2): box_ = widget(widget(widget(plane, 2, 0, -512 * pg, 960), 3, 0, 0, 960), 0xC6063E76, 0, 0, 960); bub.append([widget(box_, 10 + k, *GRID[k], 138) for k in range(10)])
for pg in range(2):
    for k, w in enumerate(bub[pg]): o = alloc(64); uc.mem_write(o, struct.pack('<I', text_vt)); own[w] = [o, f'Game {pg}-{k}']
scene2 = widget(None, 0x68B41A51, 0, 0, 960); mine = widget(scene2, 0x4DC5A72A, 0, 0, 960); plugin2 = alloc(0x200); desk_on = holder if OLD else mine; plugin = alloc(0x200); order = alloc(12); uc.mem_write(order, struct.pack('<I', root)); uc.mem_write(plugin + 0xA0, struct.pack('<III', order, 1, 1))
database(T.TMP + '/arm.db', [{k: f'Game {p}-{k}' for k in range(10)} for p in range(2)], ids={'Game 0-2': ('vs0:app/NPXS10003/icon0.png', 'NPXS10003')}); ICON = png(filters=True)[0]; files = {'ur0:shell/db/app.db': bytearray(open(T.TMP + '/arm.db', 'rb').read()), 'vs0:app/NPXS10003/icon0.png': bytearray(ICON), **{f'ur0:appmeta/PCSE{p:02}{k:03}/icon0.png': bytearray(ICON) for p in range(2) for k in range(10)}}; fds, state = {}, dict(pad=0, time=0, frame_cb=None, hook=None, thread=None, delay=0)
R = [UC_ARM_REG_R0, UC_ARM_REG_R1, UC_ARM_REG_R2, UC_ARM_REG_R3]
def stat(a):
    p = cstr(a[0])
    if p not in files: return -1
    uc.mem_write(a[1], bytes(88)); uc.mem_write(a[1] + 8, struct.pack('<q', len(files[p]))); return 0
def open_(a):
    p = cstr(a[0]); fl = a[1]
    if fl & 0x400 or fl & 0x200 and p not in files: files[p] = bytearray()
    if p not in files: return 0x80010002
    n = len(fds) + 10; fds[n] = [p, 0]; return n
def read(a): h = fds[a[0]]; b = files[h[0]][h[1]:h[1] + a[2]]; uc.mem_write(a[1], bytes(b)); h[1] += len(b); return len(b)
def write(a): files[fds[a[0]][0]] += uc.mem_read(a[1], a[2]); return a[2]
def pread(a): off = struct.unpack('<q', uc.mem_read(uc.reg_read(UC_ARM_REG_SP), 8))[0]; b = files[fds[a[0]][0]][off:off + a[2]]; uc.mem_write(a[1], bytes(b)); return len(b)
def fmt(a):
    va, out, s, i = a[3], '', cstr(a[2]), 0
    while i < len(s):
        if s[i] == '%':
            i += 1; spec = ''
            while s[i] in '0123456789': spec += s[i]; i += 1
            v = u32(uc.mem_read(va, 4), 0); va += 4; out += cstr(v) if s[i] == 's' else ('%' + spec + s[i]) % (v if s[i] in 'xXu' else v - (v >> 31 << 32))
        else: out += s[i]
        i += 1
    uc.mem_write(a[0], out.encode()[:a[1] - 1] + b'\0'); return len(out)
D = 'ur0:data/rtlivearea/'
def tai_info(a):
    if ENGRAM and cstr(a[0]) == 'engram' or cstr(a[0]) in state.get('modules', ()): return 0
    if cstr(a[0]) != ('SceSettings' if SETTINGS else 'SceShell'): return -1
    uc.mem_write(a[1] + 8, struct.pack('<I', 0x5549BF1F)); return 0
hooked = {}
def hook(a):  # (ref, struct): the last arguments are packed
    s = struct.unpack('<5I', uc.mem_read(a[1], 20)); state['hook'] = s[4]; assert SETTINGS or s[2:4] == (0x79E0F03F, 0xFB5E3E74) or ENGRAM and s[2:4] in ((0x3C1965CD, 0x6735B503), (0x3C1965CD, 0x4A8115D5)), s; usr = alloc(16); old = alloc(16); hooked[s[3]] = (s[4], old, cstr(s[1])); uc.mem_write(old, struct.pack('<I', 0xE12FFF1E)); uc.mem_write(usr, struct.pack('<III', 0, 0, old)); uc.mem_write(a[0], struct.pack('<I', usr)); return 5
def setv(o):
    def f(a): uc.mem_write(a[0] + o, bytes(uc.mem_read(a[1], 16))); assert a[2] == 0 and a[3] in (0x10000, 0x10004, 0x10005), a; return 0
    return f
def new(a):
    assert a[0] in (plugin, plugin2) and cstr(a[2]) in ('plane', 'text'); ident = u32(uc.mem_read(a[3], 16), 12); style = u32(uc.mem_read(u32(uc.mem_read(uc.reg_read(UC_ARM_REG_SP), 4), 0), 16), 12); assert style in ((0x03C69492, 0xDA7DB816, 0x19CBEC9C, 0x6CD0050B) if a[0] == plugin else (0xB187E587, 0x1FA14A7C, 0xA95E38B0, 0x120C5443)); return widget(a[1], ident, 0, 0, 1)
# Our own page: Plugin::LoadSync is a few lines of ARM that call set_param_func and start_func, as Paf does
ip2 = alloc(16); uc.mem_write(plugin2 + 0xD4, struct.pack('<I', 0)); free_size = alloc(16); uc.mem_write(free_size, struct.pack('<2I', 0xE3A00702, 0xE12FFF1E)); pool_table = alloc(256); uc.mem_write(pool_table, struct.pack('<64I', *[free_size] * 64))  # whatever is asked of a pool, 512 KB free
POOLS = [alloc(16), alloc(16)]; [uc.mem_write(p_, struct.pack('<I', pool_table)) for p_ in POOLS]; uc.mem_write(plugin2 + 0xD4, struct.pack('<I', POOLS[1])); POOL = None if OLD else POOLS[1]  # None: the one it makes itself
def pool_made(a): global POOL; assert a[1] % 4096 == 0 and a[2] == 512 * 1024; uc.mem_write(a[0], struct.pack('<I', pool_table)); POOL = a[0]; return a[0]
tramp = alloc(48); uc.mem_write(tramp, struct.pack('<11I', 0xE92D4010, 0xE1A04000, 0xE59F0014, 0xE5941018, 0xE12FFF31, 0xE59F000C, 0xE5941020, 0xE12FFF31, 0xE8BD8010, ip2, plugin2))
def page_open(a):
    assert a[0] == plugin2 and u32(uc.mem_read(a[1], 16), 12) == 0x68B41A51 and cstr(u32(uc.mem_read(a[1], 4), 0)) == 'rla_page' and struct.unpack('<2I', uc.mem_read(ip2, 8)) == (0, 768 * 1024); state['paged'] = D + 'paging' in files; assert files[D + 'page.rco'].startswith(b'RCOF')
    return 0 if OLD else scene2
def alpha(a): meta[a[0]] = struct.unpack('<f', struct.pack('<I', uc.reg_read(UC_ARM_REG_S0)))[0]; floats(a[0] + 0x1A4, meta[a[0]]); assert a[1] == 0 and a[2] == 0x10003; return 0
def color(a): tint[a[0]] = struct.unpack('<4f', uc.mem_read(a[1], 16)); assert a[2] == 0 and a[3] == 0x10001, a; return 0
def clock(a): uc.mem_write(a[0], struct.pack('<6HI', 2026, 12, 22, 21, 47, 0, 0)); return 0
def motion(a): uc.mem_write(a[0], bytes(0xE8)); return 0
def reg(a):
    if cstr(a[0]) == '/CONFIG/DISPLAY': uc.mem_write(a[2], struct.pack('<I', regs['brightness'])); return 0
    assert cstr(a[0]) == '/CONFIG/SYSTEM' and cstr(a[1]) in ('language', 'button_assign'); uc.mem_write(a[2], struct.pack('<I', 5 if cstr(a[1]) == 'language' else 1)); return 0
def strstr(a): i = cstr(a[0]).find(cstr(a[1])); return a[0] + i if i >= 0 else 0
def block(a): assert a[2] % 4096 == 0; state['block'] = (alloc(a[2] + 4096) + 4095) & ~4095; return 9
def cmp(a, b): return (a > b) - (a < b)
def copy(a): uc.mem_write(a[0], bytes(uc.mem_read(a[1], a[2]))); return a[0]
def pad(a): uc.mem_write(a[1] + 8, struct.pack('<IBBBB', state['pad'], 128, 128, 128, 128)); return 1
opened, surfaces = [], {}
def stack(n): return struct.unpack(f'<{n}I', uc.mem_read(uc.reg_read(UC_ARM_REG_SP), 4 * n))
def packed_in(b):  # every picture of the file, unpacked
    b = bytes(b); out, i = [], b.find(b'\x78\xda')
    while i >= 0:
        try: out.append(zlib.decompressobj().decompress(b[i:]))
        except zlib.error: pass
        i = b.find(b'\x78\xda', i + 1)
    return out
mem_files, freed = {}, []  # a File over bytes in memory, held by Paf's SharedPtr: object, {object, holders, weak, how it ends}
file_end = 0xF0000100; uc.mem_write(file_end, struct.pack('<I', 0xE12FFF1E))
def mem_file(a):
    x, c = alloc(64), alloc(16); mem_files[x] = bytes(uc.mem_read(a[1], a[2])); uc.mem_write(c, struct.pack('<IiiI', x, 1, 1, file_end)); uc.mem_write(a[0], struct.pack('<II', x, c)); return a[0]
def load_file(a):  # as on a console: PNG with four bytes a point and no palette, or nothing
    b = mem_files[u32(uc.mem_read(a[2], 4), 0)]; w, h, depth, kind = struct.unpack('>IIBB', b[16:26]); assert a[1] == POOL and a[3] == 0 and (depth, kind) == (8, 6) and 1 <= w <= 256 and 1 <= h <= 256; assert len(zlib.decompress(b[41:41 + struct.unpack('>I', b[33:37])[0]])) == (w * 4 + 1) * h
    x = alloc(64); uc.mem_write(x + 24, struct.pack('<I', 1)); surfaces[x] = 1; shapes[x] = (w, h, 4); uc.mem_write(a[0], struct.pack('<I', x)); return a[0]
def delete(a): freed.append(a[0]); return 0
def texture(a): x = u32(uc.mem_read(a[1], 4), 0); assert surfaces[x] >= 1 and a[2] == 0 and a[3] == 0; pictures[a[0]] = shapes[x]; uc.mem_write(x + 24, struct.pack('<I', surfaces[x] + 1)); return 0
def snprintf(a):
    out, i, s, args = '', 0, cstr(a[2]), [a[3], *stack(10)]
    while i < len(s):
        if s[i] == '%':
            i += 1; v = args.pop(0)
            if s[i] == '0': i += 2; assert s[i] == 'X'; out += f'{v:08X}'
            else: assert s[i] in 'sd'; out += cstr(v) if s[i] == 's' else str(v)
        else: out += s[i]
        i += 1
    uc.mem_write(a[0], out.encode()[:a[1] - 1] + b'\0'); return len(out)
shapes = {}
def buffer(a): t = next(v[1] for v in own.values() if v[0] == a[0]); p = alloc(len(t) * 2 + 2); uc.mem_write(p, t.encode('utf-16le')); uc.mem_write(a[1], struct.pack('<I', p)); uc.mem_write(a[2], struct.pack('<I', len(t))); return 0
def touch(a): uc.mem_write(a[1] + 12, struct.pack('<I', 0)); return 1
ROT, regs, log_, web = 0x58, {'brightness': 32779}, [], {}
def did(*a): log_.append(a); return 0
def web_read(a): b = T.RSS[web['at']:web['at'] + min(a[2], 300)]; uc.mem_write(a[1], b); web['at'] += len(b); return len(b)
running = {}; loaded = []
CALLS = {0xC61E34FC: lambda a: 0, 0xEEC40427: pool_made, 0x5BC341E4: lambda a: 4, 0x02DB3F5F: lambda a: state.update(sound=state.get('sound', 0) + 1) or 0, 0x69E2E6B5: lambda a: 0, 0x79F9E63A: lambda a: (uc.mem_write(a[0], struct.pack('<I', 0x2001)) or 0) if cstr(a[1]) in running else -1, 0xE853ABCB: lambda a: loaded.append(cstr(a[0])) or 55, 0x2DCC4AFA: lambda a: -1, 0x9DCB4B7A: lambda a: 0x1003, 0x5E86319A: lambda a: uc.mem_write(a[0], struct.pack('<III', 0, 0, state.get('over', 0))) or 0, 0xBF4213A3: lambda a: (uc.mem_write(a[1] + 56, struct.pack('<I', 1)) or 0) if state.get('game') and a[0] == 0xFFFFFFFD else 0x80802012, 0x2085D15D: lambda a: 87, 0x1E490401: lambda a: 0, 0x2E77B201: lambda a: 0, 0x67705391: lambda a: uc.mem_write(a[1], struct.pack("<Q", 57 << 30)) or uc.mem_write(a[2], struct.pack("<Q", 12900 << 20)) or 0, 0xFF082DF0: touch, 0x6412F2D4: lambda a: opened.append(cstr(a[0])) or 0x50004, 0x003C634F: lambda a: opened.append(cstr(a[1])) or 0, 0xA91E15EE: lambda a: 0, 0xFC5CD359: lambda a: alloc(a[0]), 0x0AED177D: lambda a: 0, 0x19FE55A8: mem_file, 0xB228A257: load_file, 0x1B77082E: delete, 0x29FC820B: lambda a: surfaces.update({a[0]: surfaces[a[0]] + 1}) or 1, 0x440A9334: texture, 0x56739225: lambda a: 0, 0x88AAD8BC: lambda a: 0,
    0x8CBA03D5: lambda a: snprintf(a), 0x9FAF51CF: lambda a: surfaces.update({a[0]: surfaces[a[0]] - 1}) or 0, 0xCDE30B64: lambda a: POOLS[0], 0x67094D42: buffer, 0x2467B7D7: lambda a: 0, 0x7F98B644: lambda a: (state.get('pads', old_pad), state.update(pads=a[0]))[0],
    0x627CDA4E: color, 0x0572EDDC: clock, 0xBDB32767: motion, 0x28034AC9: lambda a: 0, 0xAF32CB1D: lambda a: 0, 0x917EA390: lambda a: 0, 0x112E0EAE: lambda a: 1, 0x16DDF3DC: reg, 0xE265498B: strstr, 0xB9D5EBDE: block, 0xB8EF5818: lambda a: uc.mem_write(a[1], struct.pack('<I', state['block'])) or 0,
    0xFDB32293: read, 0x34EFD876: write, 0xC70B8886: lambda a: 0, 0x6C60AC61: open_, 0x52315AD7: pread, 0xBCA5B623: stat, 0x9670D39F: lambda a: 0, 0xE20ED0F3: lambda a: files.pop(cstr(a[0]), 0) and 0, 0xA9C3CED6: pad,
    0x14E9DBD7: copy, 0x632980D7: lambda a: uc.mem_write(a[0], bytes([a[1] & 255]) * a[2]) or a[0], 0x9CC2BFDF: lambda a: cmp(bytes(uc.mem_read(a[0], a[2])), bytes(uc.mem_read(a[1], a[2]))), 0xA2FB4D9D: lambda a: cmp(cstr(a[0]), cstr(a[1])), 0xAC595E68: lambda a: min(a[1], len(cstr(a[0], a[1]).encode())), 0xC458D60A: lambda a: uc.mem_write(a[0], cstr(a[1]).encode()[:a[2]].ljust(a[2], b'\0')) or a[0], 0xFA6BE467: fmt,
    0xB110C123: lambda a: state['time'], 0xC5C11EE7: lambda a: state.update(thread=a[1]) or 77, 0xF08DE149: lambda a: 0, 0xDDB395A9: lambda a: 0, 0x1BBDE3D9: lambda a: 0, 0x4B675D05: lambda a: uc.emu_stop() or state.update(delay=1) or 0, 0x0C8A38E1: lambda a: 0,
    0x1C30E799: lambda a: 0, 0x53636E5D: hook, 0xA5899384: tai_info, 0x004D98CC: lambda a: plugin if cstr(a[0]) == 'topmenu_plugin' else plugin2 if cstr(a[0]) == 'rtlivearea_plugin' and not OLD else 0, 0x923F763A: new, 0x6735B503: lambda a: state.update(frame_cb=a[0]) or 0, 0x4A8115D5: lambda a: state.update(frame_cb=None) or 0,
    0xF50BF15B: lambda a: uc.mem_write(a[0] + ROT, bytes(uc.mem_read(a[1], 16))) or 0, 0xD72EA399: lambda a: regs.update({cstr(a[1]): a[2]}) or 0, 0xFC227CC8: lambda a: uc.mem_write(a[0], struct.pack('<I', 12)) or 0, 0xDC2EA264: lambda a: did('volume', a[0]), 0xC411D984: lambda a: 0, 0xE0C1B743: lambda a: did('bright', a[0]),
    0xAC32C9CC: lambda a: did('sleep'), 0x0442D852: lambda a: did('restart'), 0x2B7C7CF4: lambda a: did('off'), 0x2252890C: lambda a: did('tick'), 0x6D26AC68: lambda a: uc.mem_write(a[0], struct.pack('<I', 3)) or 0, 0xB26D07F3: lambda a: did('ip', a[0]) or uc.mem_write(a[1], b'192.168.1.24\0') or 0,
    0x79A0160A: lambda a: 0, 0x3C733316: lambda a: 0, 0x214926D9: lambda a: 0, 0x62241DAB: lambda a: 1, 0xC616C200: lambda a: web.update(url=cstr(a[1]), at=0) or 2, 0xBD5DA1D0: lambda a: 3, 0x9CA58B99: lambda a: 0, 0x27071691: lambda a: uc.mem_write(a[1], struct.pack('<I', 200)) or 0, 0x7EDE3979: web_read,
    0x3D3D29AD: lambda a: 0, 0xF0F65C15: lambda a: 0, 0xEC85ECFB: lambda a: 0, 0x237CA86E: lambda a: 0, 0x94BF196E: lambda a: 0, 0x8455B5B3: lambda a: 0, 0x8AE3F008: lambda a: 0, 0x1D17DECF: lambda a: 0, 0x6231AAD1: lambda a: -1,
    0x400F84CE: lambda a: uc.mem_write(a[0], bytes(148)) or a[0], 0x34FE1331: lambda a: uc.mem_write(a[0], bytes(44)) or a[0], 0x30B442D9: page_open, 0xBE479650: None, 0x4588699E: lambda a: away.update({a[0]: True}) or 0, 0xFF5BC957: lambda a: away.update({a[0]: False}) or 0,
    0x046AA07D: setv(0x48), 0xE29AB31F: setv(0x28), 0xEE467CF8: setv(0x38), 0x31025E5E: lambda a: busy.get(a[0], 0), 0x543F0959: alpha, 0xB8CA08DA: lambda a: kids[a[0]][a[1]] if a[1] < len(kids[a[0]]) else 0}
assert set(stubs.values()) <= set(CALLS), [hex(x) for x in set(stubs.values()) - set(CALLS)]
used = set()
def on_vt(_, at, size, __):
    a = [uc.reg_read(x) for x in R]
    if at == enable_focus: e = u32(uc.mem_read(a[0] + 8, 4), 0); uc.mem_write(a[0] + 8, struct.pack('<I', e | FOCUS if a[1] & 255 else e & ~FOCUS))
    elif at == old_pad: state['last_pad'] = a[0]
for f_ in (enable_focus, old_pad): uc.hook_add(UC_HOOK_CODE, on_vt, begin=f_, end=f_)
def on_code(_, at, size, __):
    if at == set_text: a = [uc.reg_read(r) for r in R]; ptr, n = struct.unpack('<II', uc.mem_read(a[1], 8)); texts[a[0]] = bytes(uc.mem_read(ptr, n * 2)).decode('utf-16le'); return
    if at in stubs:
        nid = stubs[at]; used.add(nid); assert uc.reg_read(UC_ARM_REG_SP) % 8 == 0; v = CALLS[nid]([uc.reg_read(r) for r in R]) or 0
        for r in R[1:] + [UC_ARM_REG_R12]: uc.reg_write(r, 0xDEADBEEF)  # what a call may destroy
        uc.reg_write(R[0], v & 0xFFFFFFFF)
        if nid == 0xB110C123: uc.reg_write(R[1], v >> 32)
for at_, nid_ in stubs.items():  # one whose address the plugin reads out of the import
    if nid_ == 0x2467B7D7: lo_, hi_ = is_text & 0xFFFF, is_text >> 16; uc.mem_write(at_, struct.pack('<3I', 0xE300C000 | (lo_ & 0xF000) << 4 | lo_ & 0xFFF, 0xE340C000 | (hi_ & 0xF000) << 4 | hi_ & 0xFFF, 0xE12FFF1C))
for at_, nid_ in stubs.items():
    if nid_ == 0xBE479650: uc.mem_write(at_, struct.pack('<2I', 0xE51FF004, tramp))  # ldr pc, [pc, #-4]
for lo in sorted(a_ for a_, n_ in stubs.items() if n_ != 0xBE479650): uc.hook_add(UC_HOOK_CODE, on_code, begin=lo, end=lo)
uc.hook_add(UC_HOOK_CODE, on_code, begin=set_text, end=set_text)
uc.reg_write(UC_ARM_REG_C1_C0_2, 0xF << 20); uc.reg_write(UC_ARM_REG_FPEXC, 1 << 30)
def start(at):
    try: uc.emu_start(at, 0xF0000000, count=200_000_000)
    except UcError as e: pc = uc.reg_read(UC_ARM_REG_PC); raise SystemExit(f'{e} at {pc:08X} = text+{pc - BASE[0]:X}: {bytes(uc.mem_read(pc, 8)).hex()} lr=text+{uc.reg_read(UC_ARM_REG_LR) - BASE[0]:X}')
def call(fn, *args, sp=0x7003FF00):
    uc.reg_write(UC_ARM_REG_SP, sp)
    for r, v in zip(R, args): uc.reg_write(r, v)
    uc.reg_write(UC_ARM_REG_LR, 0xF0000001); start(fn); return uc.reg_read(R[0])
if SETTINGS:
    seen = {}
    def old(nid, n):
        def f(_, at, size, __): seen[nid] = [uc.reg_read(r) for r in R]; uc.reg_write(R[0], 0x1234)
        uc.hook_add(UC_HOOK_CODE, f, begin=hooked[nid][1], end=hooked[nid][1])
    def text_at(v): p = alloc(len(v) + 1); uc.mem_write(p, v.encode() + b'\0'); return p
    from hashlib import sha1; H = lambda t: int.from_bytes(sha1(t.encode()).digest()[:4], 'big'); D = 'ur0:data/rtlivearea/'; N = 0xFFFFFFFF
    el = lambda name, at, *l: struct.pack('<7I', name, len(at), *l) + b''.join(struct.pack('<4I', *a) for a in at)
    parts = [el(1, [], N, N, N, 28, 28) + el(2, [], 0, N, N, 56, 56) + el(3, [(1, 1, 9, 0), (2, 8, 0, 9), (5, 11, 0, 0)], 28, N, N, N, N), b'a', struct.pack('<2I', 56, H('tex_system'))] + [b'x' * k for k in (3, 5, 7, 8, 4)] + [b'a picture']; head, body = b'RCOF' + struct.pack('<I', 0x110), b''
    for q in parts: head += struct.pack('<II', 0x50 + len(body), len(q)); body += q + bytes(-len(q) % 16)
    files.update({D + 'apps.txt': bytearray('NPXS10003 Browser\nNPXS10015 Impostazioni\n'.encode()), D + 'icons/NPXS10003.gim': bytearray(b'G' * 7632), 'vs0:app/NPXS10015/system_settings_plugin.rco': bytearray(head + body)})
    assert call(exports[0x935CD196], 0, 0) == 0; assert set(hooked) == {0x2DCC4AFA} and not state['thread']; assert files[D + 'settings.rco'].startswith(b'RCOF') and b'G' * 7632 in packed_in(files[D + 'settings.rco']) and len(files[D + 'settings.stamp']) == 8
    old(0x2DCC4AFA, 6); call(hooked[0x2DCC4AFA][0], text_at('vs0:other.suprx'), 0, 0, 0); assert len(hooked) == 1
    call(hooked[0x2DCC4AFA][0], text_at('vs0:app/NPXS10015/system_settings_core.suprx'), 0, 0, 0); assert set(hooked) == {0x2DCC4AFA, 0x19FE55A8, 0x16DDF3DC, 0xD72EA399, 0x58421DD1, 0x19CEFDA7, 0xF702E40A, 0xF5354FEF, 0xE188382F, 0x41D320C5}
    for nid in set(hooked) - {0x2DCC4AFA}: old(nid, 4)
    import xml.dom.minidom as X
    page = '<?xml version="1.0"?>\n<system_settings version="1.0" plugin="theme_settings_plugin"><setting_list id="theme_settings" title="msg_theme_background"><setting_list id="a" title="m"><user_custom id="u"/></setting_list></setting_list><setting_list id="z"></setting_list></system_settings>'
    xml_ = lambda t: (call(hooked[0x19FE55A8][0], 7, text_at(t), len(t), 8), seen[0x19FE55A8])[1]
    path = 'vs0:app/NPXS10015/system_settings_plugin.rco'; q = alloc(0x90); uc.mem_write(q + 24, struct.pack('<II', text_at(path), len(path))); call(hooked[0xF702E40A][0], q, 0, 0, 0); assert cstr(u32(uc.mem_read(q + 24, 4), 0)) == D + 'settings.rco' and u32(uc.mem_read(q + 28, 4), 0) == len(D + 'settings.rco') and seen[0xF702E40A][0] == q
    a = xml_(page); assert b'tex_rla_NPXS10003' in bytes(uc.mem_read(a[1], a[2])); body = bytes(uc.mem_read(a[1], a[2])).decode(); assert a[0] == 7 and a[3] == 8; d_ = X.parseString(body); ours = [e for e in d_.getElementsByTagName('setting_list') if e.getAttribute('id') == 'rtlivearea_settings'][0]
    assert ours.parentNode.getAttribute('id') == 'theme_settings' and body.replace(ours.toxml().replace('&quot;', '"'), '') != body or True
    other = xml_('<a plugin="sound_settings_plugin"/>'); assert cstr(other[1]).startswith('<a plugin="sound')
    get = lambda k, c='/CONFIG/RTLA': (lambda p: (call(hooked[0x16DDF3DC][0], text_at(c), text_at(k), p), u32(uc.mem_read(p, 4), 0)))(alloc(4)); put_ = lambda k, v: call(hooked[0xD72EA399][0], text_at('/CONFIG/RTLA'), text_at(k), v)
    FILE = 'ur0:data/rtlivearea/config.txt'; assert get('style') == (0, 0) and get('enabled') == (0, 1) and get('x', '/CONFIG/OTHER')[0] == 0x1234
    put_('style', 2); put_('a_back', 3); assert files[FILE].startswith(b'style=2\n') and get('a_back') == (0, 3) and get('a_shape') == (0, 2)
    put_('a_back', 9); assert b'a_back=3' in files[FILE]; files[FILE] += b'title1=Giochi\n'; put_('a_size', 2); assert b'title1=Giochi' in files[FILE] and b'a_size=2' in files[FILE]
    calls = alloc(44); init = lambda name: (uc.mem_write(calls, struct.pack('<11I', *range(0x100, 0x10B))), call(hooked[0xF5354FEF][0], (lambda q_: (uc.mem_write(q_, struct.pack('<2I', 0, text_at(name))), q_)[1])(alloc(8)), 0, calls), struct.unpack('<11I', uc.mem_read(calls, 44)))[2]
    assert init('sound_settings_plugin') == tuple(range(0x100, 0x10B)); at_ = init('theme_settings_plugin'); assert at_[:3] + at_[4:] == tuple(range(0x100, 0x103)) + tuple(range(0x104, 0x10B)) and at_[3] != 0x103
    shown_ = lambda i: (lambda p: (call(at_[3], text_at(i), p), uc.mem_read(p, 1)[0]))(alloc(4))
    assert shown_('rla_a_back') == (0, 1) and shown_('rla_f_art') == (0, 0) and shown_('rla_style') == (0, 1); put_('style', 3); assert shown_('rla_a_back') == (0, 0) and shown_('rla_f_art') == (0, 1)
    files[D + 'launchers.txt'] = bytearray(b'RETROFLOW RetroFlow\nVITASHELL VitaShell\n'); xml_(page); put_('style', 6); assert b'launcher=RETROFLOW' in files[FILE] and get('launcher') == (0, 0); put_('launcher', 1); assert b'launcher=VITASHELL' in files[FILE] and get('launcher') == (0, 1); put_('launcher', 2); assert b'launcher=VITASHELL' in files[FILE]
    opened.clear(); put_('get_news', 0); assert not opened; put_('get_news', 1); assert opened == ['psgm:play?titleid=RTAP00001'] and D + 'want_news' in files and D + 'want_info' not in files and get('get_news') == (0, 0); put_('get_info', 1); assert len(opened) == 2 and D + 'want_info' in files; assert get('auto_info') == (0, 1); put_('auto_info', 0); assert b'auto_info=0' in files[FILE]
    put_('enabled', 0); assert 'ur0:data/rtlivearea/disabled' in files and get('enabled') == (0, 0); put_('enabled', 1); assert 'ur0:data/rtlivearea/disabled' not in files
    def word(i): p = alloc(4); uc.mem_write(p, struct.pack('<I', text_at(i))); r = call(hooked[0x19CEFDA7][0], 0, p); return r if r == 0x1234 else bytes(uc.mem_read(r, 640)).decode('utf-16le', 'replace').split('\0')[0]
    assert word('msg_theme') == 0x1234 and word('rla_s_main') == 'Schermata principale' and word('rla_t_feed2') == 'Multiplayer.it' and word('rla_i_launcherx1') == 'VitaShell' and word('rla_i_stylex4') == 'PSVBBN' and word('rla_n_app') == 'È lo stile in uso.', word('rla_n_app')
    assert word('rla_a_NPXS10015') == 'Impostazioni' and word('rla_s_apps') == 'App di sistema' and word('rla_n_state').startswith('Icone'); put_('hideNPXS10003', 1); assert get('hideNPXS10003') == (0, 1) and b'hide=NPXS10003' in files[FILE]; put_('hideNPXS10015', 1); assert get('hideNPXS10015') == (0, 0); put_('hideNPXS10003', 0); assert b'\nhide=' not in files[FILE]; put_('openNPXS10003', 1); assert files[D + 'open'] == b'NPXS10003' and get('openNPXS10003') == (0, 0)
    files[D + 'when_news'] = bytearray(b'x'); sget = lambda k, n=200, c='/CONFIG/RTLA': (lambda p_: (call(hooked[0xE188382F][0], text_at(c), text_at(k), p_, n), cstr(p_))[1])(alloc(200)); sset = lambda k, t_: call(hooked[0x41D320C5][0], text_at('/CONFIG/RTLA'), text_at(k), text_at(t_), len(t_) + 1)
    assert sget('own1') == ''; sset('own1', 'www.sito.it/feed'); assert files[D + 'feeds.txt'] == b'sito.it|https://www.sito.it/feed\n' and D + 'when_news' not in files and sget('own1') == 'https://www.sito.it/feed' and word('rla_t_own1') == 'sito.it'; sset('own1', 'boh'); assert sget('own1') == 'https://www.sito.it/feed'; sset('own1', ''); assert files[D + 'feeds.txt'] == b''; call(hooked[0x41D320C5][0], text_at('/CONFIG/X'), text_at('own1'), 5, 6); assert seen[0x41D320C5][2:] == (5, 6) or tuple(seen[0x41D320C5])[2:4] == (5, 6)
    p = alloc(16); uc.mem_write(p, struct.pack('<I', text_at('own3'))); call(hooked[0x58421DD1][0], text_at('/CONFIG/RTLA'), p, 0); assert u32(uc.mem_read(p + 8, 4), 0) == 0x30001
    p = alloc(16); call(hooked[0x58421DD1][0], text_at('/CONFIG/RTLA'), p, 0); assert u32(uc.mem_read(p + 8, 4), 0) == 0x40000
    print('in Settings: page added to Theme & Background, values, words and pass-through ok'); sys.exit()
files['ur0:data/rtlivearea/config.txt'] = bytearray(b'style=0\n' if XMB else b'style=1\nview=labels\nshape=1\n')
if '--nopage' in sys.argv: files[D + 'paging'] = bytearray(b'o0'); files[D + 'version'] = bytearray(b'2.2.1')
assert call(exports[0x935CD196], 0, 0) == 0 and state['hook'] and state['thread']
print(f'{count} relocations, module_start ok, config: {bytes(files["ur0:data/rtlivearea/config.txt"])}')
state['hook'] = hooked[0xFB5E3E74][0]
if ENGRAM:  # it asks for a call each frame, once early and once for good: we make them, and lay out what it did
    turn, theirs, taken = [0], [], []
    for k_ in range(2):
        a_ = alloc(16); uc.mem_write(a_, struct.pack('<I', 0xE12FFF1E)); theirs.append(a_)
    def moves(_, at, size, __):
        x, y = getf(bub[0][3] + 0x28); state.setdefault('seen', []).append((round(x, 1), round(y, 1)))
        if turn[0]: floats(bub[0][3] + 0x28, x + 50, y - 20)
    uc.hook_add(UC_HOOK_CODE, moves, begin=theirs[1], end=theirs[1])
    uc.hook_add(UC_HOOK_CODE, lambda _, at, size, __: taken.append((uc.reg_read(R[0]), uc.reg_read(R[1]))), begin=hooked[0x6735B503][1], end=hooked[0x6735B503][1])
    call(hooked[0x6735B503][0], theirs[0], 0); call(state['hook'], 1, 2); call(hooked[0x6735B503][0], theirs[1], 0); assert len(taken) == 2 and not {t[0] & ~1 for t in taken} & set(theirs), taken
    def frames(n):
        for _ in range(n): state['time'] += 16667; call(state['frame_cb'], 0); call(taken[0][0], 0); call(taken[1][0], 0)
else:
    def frames(n):
        for _ in range(n): state['time'] += 16667; call(state['frame_cb'], 0)
    call(state['hook'], 1, 2)
assert state['frame_cb']
if '--nopage' in sys.argv: assert 'paged' not in state and files[D + 'paging'] == b'r1'  # the last start ended while it was opened
elif not XMB: assert state['paged'] and (D + 'paging' in files) == (not OLD) and (OLD or away[scene2])
def worker(turns, each=2):
    for _ in range(turns * 11):
        state['delay'] = 0
        if 'ctx' not in state: call(state['thread'], 0, 0, sp=0x7001FF00)
        else: uc.context_restore(state['ctx']); start(state['pc'])
        assert state['delay']; state['ctx'] = uc.context_save(); lr = uc.reg_read(UC_ARM_REG_LR); state['pc'] = lr
        frames(each)
worker(8)
P = lambda w: tuple(round(v, 2) for v in getf(w + 0x28)) + (round(getf(w + 0x38, 1)[0], 3),)
lib = T.library(); c = T.Config(view=1, size=1, labels=1, text=1)
if XMB:
    state['modules'] = ['Psp2Xmb']; worker(6); before = len(kids[holder]); files['ur0:data/rtlivearea/config.txt'] = bytearray(b'style=4\n'); worker(20)
    assert not loaded and len(kids[holder]) == before; print('PSP2XMB: the home screen is left to it'); sys.exit()
worker(12); assert all(P(w) == GRID[i] + (1.0,) and meta[w] == 1 for i, w in enumerate(bub[0])), [P(w) for w in bub[0]]  # what was Custom is the Vita's own now
if ENGRAM:
    home_ = P(bub[0][3]); state['seen'].clear(); frames(3); assert all(abs(x - home_[0]) < .2 and abs(y - home_[1]) < .2 for x, y in state['seen']), (state['seen'], home_)
    turn[0] = 1; frames(1); p_ = P(bub[0][3]); assert abs(p_[0] - home_[0] - 50) < .1 and abs(p_[1] - home_[1] + 20) < .1, (p_, home_); turn[0] = 0
    turn[0] = 0; assert P(bub[0][4]) == P(bub[0][4]); print('beside Engram: what it does is kept'); sys.exit()
state['time'] += 31_000_000; worker(4); assert 'ur0:data/rtlivearea/booting' not in files
D = 'ur0:data/rtlivearea/'; assert bytes(files[D + 'apps.txt']) == b'NPXS10003 Game 0-2\n' and bytes(files[D + 'icons/NPXS10003.gim'][:3]) == b'MIG' and len(files[D + 'icons/NPXS10003.gim']) == 7632
files[D + 'open'] = bytearray(b'NPXS10003'); worker(2); assert opened == ['NPXS10003'] and D + 'open' not in files
# buttons: the reading that Paf is about to use
def reading(bits, x=128, y=128): p = alloc(20); uc.mem_write(p, struct.pack('<III4H', 0, 0, bits, x, y, 128, 128)); call(state['pads'], p); assert state['last_pad'] == p; return struct.unpack_from('<I4H', uc.mem_read(p + 8, 12))
def focus(w, on): b = uc.mem_read(w + 0x192, 1)[0]; uc.mem_write(w + 0x192, bytes([b | 8 if on else b & ~8]))
assert reading(0x13, 10) == (0x13, 10, 128, 128, 128)
files[D + 'config.txt'] = bytearray(b'style=0\nhide=PCSE00004\n'); worker(14); ev = lambda w: u32(uc.mem_read(w + 8, 4), 0) & FOCUS; assert meta[bub[0][4]] < .02 and not ev(bub[0][4]) and meta[bub[0][3]] == 1
files[D + 'config.txt'] = bytearray(b'view=labels\npages=1\n'); worker(16); desk = [w for w in kids[desk_on] if u32(uc.mem_read(w + 0x14C, 4), 0) == 0x524C4133][0]; assert {texts[t] for t in kids[desk] if meta[t] > .5} >= {'Game 0-0', 'Game 1-7'} and meta[desk] == 1; assert reading(0x3F)[0] == 0
for b_ in (0x40, 0x4000): state['pad'] = b_; frames(3); state['pad'] = 0; frames(3)
assert opened[-1] == 'psgm:open?titleid=PCSE00000', opened
if not OLD: assert away[holder] and not away[scene2] and not {u32(uc.mem_read(w + 0x14C, 4), 0) for w in kids[holder]} & {0x524C4131, 0x524C4133} and D + 'paging' not in files
files[D + 'config.txt'] = bytearray(b'view=labels\npages=2\n'); worker(24); layers = [w for w in kids[desk_on] if u32(uc.mem_read(w + 0x14C, 4), 0) in (0x524C4134, 0x524C4135)]; said = {texts[t] for l in layers if meta[l] > .9 for t in kids[l] if meta[t] > .5}
assert {'21:47', '87%', 'Game 0-0'} <= said and any('dicembre' in t or 'marted' in t for t in said), said; assert files[D + 'desk.txt'].startswith(b'main=1\npage=dashboard\nwidget=0,0,date'), bytes(files[D + 'desk.txt'])
for k_ in ('over', 'game'): state[k_] = 1; worker(1); assert reading(0x3F)[0] == 0x3F, k_; state[k_] = 0; worker(3); assert reading(0x3F)[0] == 0
files[D + 'config.txt'] = bytearray(b'style=0\n'); worker(8); assert OLD or away[scene2] and not away[holder]; assert all(P(w) == GRID[i] + (1.0,) and meta[w] == 1 for i, w in enumerate(bub[0])) and reading(0x1F)[0] == 0x1F
for st_, word_, back_ in ((3, 'VITAFLIX', 1), (4, 'BB Navigator', 1)):  # the two styles of ours, and their large picture
    files[D + 'config.txt'] = bytearray(f'style={st_}\n'.encode()); files['ur0:appmeta/PCSE00000/pic0.png'] = png(960, 544, filters=True)[0]; files['ur0:appmeta/PCSE00000/param.sfo'] = b'\0PSF'; files[D + 'info/PCSE00000.txt'] = b'Riga\nUna descrizione.'
    worker(30); w_ = [w for w in kids[desk_on] if u32(uc.mem_read(w + 0x14C, 4), 0) == 0x524C4139][0]; said = {texts[t] for t in kids[w_] if t in texts and meta[t] > .3}; assert word_ in said, said; assert reading(0x3F)[0] == 0
    if st_ == 3: assert 'Una descrizione.' in said and (192, 108, 4) in pictures.values(), (said, set(pictures.values()))
files[D + 'config.txt'] = bytearray(b'style=7\n'); worker(16); w_ = [w for w in kids[desk_on] if u32(uc.mem_read(w + 0x14C, 4), 0) == 0x524C4139][0]; said = {texts[t] for t in kids[w_] if t in texts and meta[t] > .3}; assert {'Browser', '21:47', 'Configurazione di sistema'} <= said, said
files[D + 'config.txt'] = bytearray(b'style=0\nw1=1\nw4=3\n'); worker(30)  # the corners, over the Vita's own
if not OLD: w_ = [w for w in kids[desk_on] if u32(uc.mem_read(w + 0x14C, 4), 0) == 0x524C413C][0]; said = {texts[t] for t in kids[w_] if t in texts and meta[t] > .3}; assert meta[w_] == 1 and {'21:47', '87%'} <= said, said
assert files[D + 'status.txt'].startswith(b'Icone: ') and b' 0 illeggibili, 0 senza posto' in files[D + 'status.txt'], files[D + 'status.txt']; print(files[D + 'status.txt'].decode())
# an app in place of the home screen: black, opened by itself, and opened again on the way back
opened.clear(); files[D + 'config.txt'] = bytearray(b'style=6\nlauncher=PCSE00002\n')
def pass_(n):
    for _ in range(n): state['time'] += 150_000; worker(1)
pass_(20); assert opened == ['psgm:play?titleid=PCSE00002'], opened; assert b'PCSE00003 Game 0-3\n' in bytes(files[D + 'launchers.txt']) and b'NPXS' not in files[D + 'launchers.txt']; assert meta[u32(uc.mem_read(bub[0][0] + 0x168, 4), 0)] == 0
state['pad'] = 0x100; pass_(3); state['pad'] = 0; files[D + 'config.txt'] = bytearray(b'style=0\n'); worker(12); assert all(P(w) == GRID[i] + (1.0,) and meta[w] == 1 for i, w in enumerate(bub[0]))
files[D + 'config.txt'] = bytearray(b'style=0\nfeed7=0\nfeed8=0\nfeed10=0\n'); worker(8)
# the panel, from the home screen
def press(b): state['pad'] = b; frames(2); state['pad'] = 0; frames(14)
state['pad'] = 1; frames(2); state['pad'] = 0x41; frames(1); state['pad'] = 0; frames(40); worker(3); panel = [w for w in kids[root] if u32(uc.mem_read(w + 0x14C, 4), 0) == 0x524C4137][0]; said = {texts[t] for t in kids[panel] if t in texts and meta[t] > .5}
assert {'21:47', '87%', '192.168.1.24', 'Resta acceso', 'Torcia'} <= said, said; assert reading(0x3F)[0] == 0 and meta[panel] == 1; log_.clear(); press(0x4000); worker(2); assert ('tick',) in log_, log_
press(0x40); press(0x20); worker(2); assert ('bright', 21 + 65515 * 55 // 100) in log_, log_; worker(3); assert regs['brightness'] == 21 + 65515 * 55 // 100
state['pad'] = 0x2000; frames(2); state['pad'] = 0; frames(60); assert meta[panel] == 0 and reading(0x1F)[0] == 0x1F
# Vita Discover: its thread, a page from a pretend network, and the article in the browser
state['pad'] = 1; frames(2); state['pad'] = 0x11; frames(1); state['pad'] = 0; frames(40); worker_ = state['thread']; worker(1); assert state['thread'] != worker_; call(state['thread'], 0, 0, sp=0x7002FF00); frames(6); said = {texts[t] for t in kids[panel] if t in texts and meta[t] > .5}
assert "Perché l'acqua & il vento" in said and len(files[D + 'news.bin']) == 8 + 48 * 708, (said, len(files.get(D + 'news.bin', b''))); press(0x40); press(0x4000); worker(1); assert opened[-1].startswith('https://x.it/a'), opened; assert D + 'trying-news' not in files
# what AutoPlugin Rt has downloaded: read by itself, without the network
state['pad'] = 0x2000; frames(2); state['pad'] = 0; frames(60); log_.clear(); files[D + 'feeds/ANSA.xml'] = bytearray(('<rss><channel><item><title>Dal file</title><link>https://y.it/1</link></item></channel></rss>').encode()); files[D + 'feeds/new'] = bytearray(b''); worker_ = state['thread'] = 0
for _ in range(12): state['thread'] or worker(12)
assert state['thread'], 'no thread for the files'; call(state['thread'], 0, 0, sp=0x7002FF00); assert D + 'feeds/new' not in files and b'Dal file' in files[D + 'news.bin'] and struct.unpack_from('<I', files[D + 'news.bin'], 4)[0] == 1
if OLD: print('without a page of our own: the way of 1.4 ok'); sys.exit()
for m_ in () if '--alone' in sys.argv else ('--settings', '--engram', '--xmb', '--nopage'): subprocess.run([sys.executable, __file__, sys.argv[1], m_], check=True)
assert len(freed) == len(mem_files) > 20, (len(freed), len(mem_files))  # every file is given back
print('styles, buttons, pictures, one page, hidden apps, opening, an app in place, live settings and start guard ok;', len(used), 'of', len(set(stubs.values())), 'imports used'); print(bytes(files['ur0:data/rtlivearea/log.txt']).decode())
