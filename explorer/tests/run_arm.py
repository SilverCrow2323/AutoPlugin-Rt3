"""The built modules on an emulated ARM: run_arm.py FOLDER (rtexplorer.suprx, rtexplorer_ui.suprx, rtexplorer_k.skprx). Needs unicorn.

Paf is played by this file: widgets are pieces of memory with the fields that Paf's headers read, made from explorer.xml.
It finds wrong logic and wrong memory, not what only Sony's own code would do."""
import hashlib, os, re, shutil, struct, sys, tempfile, xml.etree.ElementTree as X, zlib
from unicorn import *; from unicorn.arm_const import *
H = os.path.dirname(os.path.abspath(__file__)); R = [UC_ARM_REG_R0, UC_ARM_REG_R1, UC_ARM_REG_R2, UC_ARM_REG_R3]
RET, VT = 0xF0000000, 0xF0010000
ident = lambda n: int.from_bytes(hashlib.sha1(n.encode()).digest()[:4], 'big')
NAME, PARENT, CHILDREN, SHOWN, ACTIVE = 0x14C, 0x168, 0x174, 0x1A0, 0x194                   # ScePaf-RE's headers, as the compiler lays them out
TEXTURE, STRING, GETSTRING, FOCUS = 0x100 // 4, 0x11C // 4, 0x124 // 4, 0x274 // 4 # places in a widget's table of functions
class Machine:
    def __init__(s, f, names):
        s.u = u = Uc(UC_ARCH_ARM, UC_MODE_THUMB); s.names = {}; s.at = 0x90000000; s.unknown = names
        for a, n in ((0x81000000, 0x100000), (0x90000000, 0x8000000), (0x70000000, 0x100000), (RET, 0x20000)): u.mem_map(a, n)
        u.mem_write(RET, struct.pack('<I', 0xE12FFF1E) * 0x8000)
        d = open(f, 'rb').read(); eo, po, _, si = struct.unpack_from('<4Q', d, 0x40); e = struct.unpack_from('<16sHHIIIIIHHHHHH', d, eo); segs = []
        for i in range(e[10]):
            off, n, c, _ = struct.unpack_from('<4Q', d, si + 32 * i); b = d[off:off + n]; b = zlib.decompress(b) if c == 2 else b; ph = struct.unpack_from('<8I', d, po + 32 * i); segs.append(b)
            if ph[0] == 1: u.mem_write(ph[2], b)
        t = segs[0]; B = 0x81000000; I = struct.unpack_from('<4I', t, (e[4] & 0x3FFFFFFF) + 0x24); p = I[0]; s.exports = {}
        while p < I[1]:
            z, = struct.unpack_from('<H', t, p); n, = struct.unpack_from('<H', t, p + 6); nt, et = struct.unpack_from('<2I', t, p + 0x18)
            for k in range(n): s.exports[struct.unpack_from('<I', t, nt - B + 4 * k)[0]] = struct.unpack_from('<I', t, et - B + 4 * k)[0]
            p += z
        p = I[2]
        while p < I[3]:
            z, = struct.unpack_from('<H', t, p); w = struct.unpack_from('<%dI' % (z // 4), t, p); a, b = (w[7], w[8]) if z == 0x34 else (w[6], w[7])
            for k in range(struct.unpack_from('<H', t, p + 6)[0]):
                nid, = struct.unpack_from('<I', t, a - B + 4 * k); x = struct.unpack_from('<I', t, b - B + 4 * k)[0] & ~1; s.names[x] = names.get(nid, 'nid_%08X' % nid); u.mem_write(x, struct.pack('<I', 0xE12FFF1E))
            p += z
        u.hook_add(UC_HOOK_CODE, s.code); u.reg_write(UC_ARM_REG_C1_C0_2, u.reg_read(UC_ARM_REG_C1_C0_2) | 0xF << 20); u.reg_write(UC_ARM_REG_FPEXC, 0x40000000)
    def new(s, b): b = b if isinstance(b, bytes) else bytes(b); a = s.at; s.at += (len(b) + 31) & ~15; assert s.at < 0x98000000; s.u.mem_write(a, b); return a
    def z(s, t): return s.new(t.encode() + b'\0')
    def r32(s, a): return struct.unpack('<I', s.u.mem_read(a, 4))[0]
    def w32(s, a, v): s.u.mem_write(a, struct.pack('<I', v & 0xFFFFFFFF))
    def text(s, a):
        o = b''
        while a and b'\0' not in o and len(o) < 4096: o += bytes(s.u.mem_read(a + len(o), 16))
        return o.split(b'\0')[0].decode('utf-8', 'replace')
    def code(s, u, a, n, _):
        k = s.names.get(a)
        if VT <= a < VT + 0x4000: k = 'virtual'
        if not k: return
        r = [u.reg_read(x) for x in R]; sp = u.reg_read(UC_ARM_REG_SP); arg = lambda i: r[i] if i < 4 else s.r32(sp + 4 * (i - 4))
        try: v = s.virtual((a - VT) // 4, r) if k == 'virtual' else getattr(s, 'f_' + k)(*r, arg)
        except BaseException as x: s.error = (k, x); u.emu_stop(); raise
        u.reg_write(UC_ARM_REG_R0, (v or 0) & 0xFFFFFFFF)
    def call(s, fn, *a):
        u = s.u; s.error = None; sp = 0x700F0000
        for x, y in zip(R, a): u.reg_write(x, y & 0xFFFFFFFF)
        u.mem_write(sp, struct.pack('<8I', *[y & 0xFFFFFFFF for y in (list(a[4:]) + [0] * 8)[:8]])); u.reg_write(UC_ARM_REG_SP, sp); u.reg_write(UC_ARM_REG_LR, RET + 0x101)
        try: u.emu_start(fn | 1, RET + 0x100)
        except UcError as x: raise RuntimeError(s.error or '%s at %08X, from %08X, r0-3 %s' % (x, u.reg_read(UC_ARM_REG_PC), u.reg_read(UC_ARM_REG_LR), ['%08X' % u.reg_read(k) for k in R]))
        if s.error: raise RuntimeError(s.error)
        assert u.reg_read(UC_ARM_REG_SP) == sp; v = u.reg_read(UC_ARM_REG_R0); return v - (v >> 31 << 32)
    # what every module asks for
    def f_memcpy(s, d, a, n, *_): n and s.u.mem_write(d, bytes(s.u.mem_read(a, n))); return d
    def f_memset(s, d, v, n, *_): n and s.u.mem_write(d, bytes([v & 255]) * n); return d
    def f_snprintf(s, d, n, f, _, arg):
        i = [3]
        def one(m):
            if m[0] == '%%': return '%'
            if m[2] == 'llu': i[0] += i[0] & 1; v = arg(i[0]) | arg(i[0] + 1) << 32; i[0] += 2; return str(v)
            v = arg(i[0]); i[0] += 1; return s.text(v) if m[2] == 's' else '%08X' % v if m[2] == 'X' else str(v - (v >> 31 << 32))
        t = re.sub(r'%(08)?(llu|s|d|X)|%%', one, s.text(f)).encode(); assert '%' not in re.sub(rb'\d%', b'', t).decode('utf-8', 'replace'), t; s.u.mem_write(d, t[:n - 1] + b'\0'); return len(t)
    def f_open(s, p, *_): s.log = getattr(s, 'log', []); return 5
    def f_write(s, f, b, n, *_): s.log.append(bytes(s.u.mem_read(b, n)).decode().strip()); return n
    def f_none(s, *_): return 0
    def f_strcmp(s, a, b, *_): return s.text(a) != s.text(b)
    def f_strstr(s, a, b, *_): i = s.text(a).find(s.text(b)); return a + i if i >= 0 else 0
    def f_block(s, name, t, n, *_): s.last_block = s.new(bytes(n)); return 9
    def f_base(s, i, o, *_): s.w32(o, s.last_block)

COMMON = {0x34EFD876: 'write', 0xC70B8886: 'none', 0x14E9DBD7: 'memcpy', 0x632980D7: 'memset', 0x6C60AC61: 'open', 0x8CBA03D5: 'snprintf', 0x9670D39F: 'none', 0xA2FB4D9D: 'strcmp', 0xE20ED0F3: 'none', 0xE265498B: 'strstr', 0xB8EF5818: 'base', 0xB9D5EBDE: 'block', 0xA91E15EE: 'none'}

# ---- the entry
class Entry(Machine):
    def __init__(s, d, kernel=0, pages=0, gives=True): s.kernel, s.pages, s.gives, s.hooks, s.said = kernel, pages, gives, {}, []; Machine.__init__(s, d + '/rtexplorer.suprx', {**COMMON, 0x2DCC4AFA: 'load', 0x16DDF3DC: 'language', 0x9890A8D3: 'load_kernel', 0x1C30E799: 'none', 0x53636E5D: 'hook', 0xA5899384: 'none'})
    def f_hook(s, ref, a, *_): f, ours = struct.unpack('<5I', bytes(s.u.mem_read(a, 20)))[3:5]; s.hooks[f] = ours; s.w32(ref, s.new(struct.pack('<5I', 0, 0, RET + 0x20, 0, 0))); s.names[RET + 0x20] = 'none'; return len(s.hooks)
    def f_language(s, a, b, v, *_): s.w32(v, 5)
    def f_load_kernel(s, p, *_): s.said.append(s.text(p)); return s.kernel
    def f_load(s, p, n, a, *_):
        s.said.append(s.text(p)); assert n == 8 and s.r32(a) == 0x52584531
        if s.pages < 0 or not s.gives: return s.pages
        s.names[RET + 0x40] = 'pages'; s.w32(s.r32(a + 4), RET + 0x40); return 77
    def f_pages(s, folder, language, system, *_): s.said.append((s.text(folder), language, system)); return 0
def entry(d):
    def ready(**k):
        m = Entry(d, **k); assert m.call(m.exports[0x935CD196], 0, 0) == 0 and len(m.hooks) == 1; m.call(m.hooks[0x2DCC4AFA], m.z('vs0:app/NPXS10015/system_settings_core.suprx'), 0, 0, 0, 0, 0); assert len(m.hooks) == 7
        x = b'<system_settings plugin="system_settings_plugin"><setting_list id="s"><link id="a"/></setting_list></system_settings>'; m.call(m.hooks[0x19FE55A8], 0, m.new(x), len(x), 0); page = bytes(m.u.mem_read(m.last_block, 4096)).split(b'\0')[0]; assert X.fromstring(page)[0][-1].get('id') == 'rtxp_list'
        m.plugin = m.new(struct.pack('<2I', 0, m.z('system_settings_plugin'))); m.table = m.new(struct.pack('<11I', *[RET + 0x80] * 11)); m.call(m.hooks[0xF5354FEF], m.plugin, 0, m.table); m.button = m.r32(m.table + 24); assert m.button != RET + 0x80
        m.press = lambda i: (m.said.clear(), m.call(m.button, m.z(i), 0, 0))[1]; return m
    m = ready(); assert not m.said, 'nothing may be loaded before a button is pressed'
    assert m.press('rtxp_b_data') == 0 and m.said == ['ur0:data/rtexplorer/rtexplorer_k.skprx', 'ur0:data/rtexplorer/rtexplorer_ui.suprx', ('ux0:data', 5, 0)], m.said
    m.call(m.hooks[0xD72EA399], m.z('/CONFIG/RTXP'), m.z('system'), 1); v = m.new(bytes(4)); m.call(m.hooks[0x16DDF3DC], m.z('/CONFIG/RTXP'), m.z('system'), v); assert m.r32(v) == 1
    assert m.press('rtxp_b_all') == 0 and m.said == [('', 5, 1)], 'the parts are loaded once'; m.press('id_of_sony'); assert not m.said
    t = m.call(m.hooks[0x19CEFDA7], 0, m.new(struct.pack('<I', m.z('rtxp_t_name')))) & 0xFFFFFFFF; assert bytes(m.u.mem_read(t, 32)).decode('utf-16le').split('\0')[0] == 'Esplora Risorse'
    # another plugin takes the same place after us, and Settings hands over the table again: ours must not go round in a circle
    m.w32(m.table + 24, RET + 0x90); m.call(m.hooks[0xF5354FEF], m.plugin, 0, m.table); assert m.r32(m.table + 24) == RET + 0x90
    m.w32(m.table + 24, RET + 0x80); m.call(m.hooks[0xF5354FEF], m.plugin, 0, m.table); assert m.r32(m.table + 24) == m.button
    assert ready(kernel=0x8002D013).press('rtxp_b_all') == 0; m = ready(kernel=0x80010002); assert m.press('rtxp_b_all') < 0 and len(m.said) == 1
    assert ready(pages=-5).press('rtxp_b_all') < 0 and ready(gives=False).press('rtxp_b_all') < 0

# ---- the part in the kernel
K = 'VERSION LIST NEXT UNLIST STAT OPEN CREATE READ PIPE CLOSE MKDIR RMDIR REMOVE RENAME SPACE'.split()
class Kernel(Machine):
    N = {0x0A912340: 'none', 0x16AC80C5: 'lock', 0x1E82E5D0: 'unlock', 0x9DCB4B7A: 'none', 0xFBAA026E: 'mutex', 0x6E931197: 'module', 0xE0489831: 'none', 0x009E1C61: 'none', 0x6D88EF8A: 'copy', 0xA841EDDA: 'base', 0xBC996A7A: 'copy', 0xC94850C9: 'block', 0xDB3EC244: 'strncpy',
         0x0D7BB3E1: 'mkdir', 0x16882FC4: 'devctl', 0x19C81DD6: 'dclose', 0x1CC9C634: 'dopen', 0x20CF5FC7: 'dread', 0x21EE91F0: 'write_', 0x338DCD68: 'remove', 0x463B25CC: 'dopen', 0x75192972: 'fopen', 0x75C96D25: 'getstat', 0x7F710B25: 'mkdir', 0xDC0C4997: 'rename', 0xE17EFC03: 'read', 0xF99DD8A3: 'close'}
    def __init__(s, d): s.locked = 0; s.settings = True; s.did = []; Machine.__init__(s, d + '/rtexplorer_k.skprx', s.N)
    def f_mutex(s, *_): return 3
    def f_lock(s, *_): assert not s.locked; s.locked = 1
    def f_unlock(s, *_): assert s.locked; s.locked = 0
    def f_module(s, *_): return 0 if s.settings else -1
    def f_copy(s, d, a, n, *_): s.u.mem_write(d, bytes(s.u.mem_read(a, n)))
    def f_strncpy(s, d, a, n, *_): t = s.text(a).encode()[:n - 1]; s.u.mem_write(d, t + b'\0'); return len(t)
    def __getattr__(s, k): # the console's own file functions: only noted
        if not k.startswith('f_'): raise AttributeError(k)
        return lambda a, b, *_: s.did.append((k[2:], s.text(a) if a > 0x1000 else a)) or (7 if k in ('f_dopen', 'f_fopen') else 0)
    def ask(s, what, path=None, to=None, out=0, a=0, b=0): s.did.clear(); return s.call(s.exports[0x52580002], K.index(what), s.new(struct.pack('<3I2i', s.z(path) if path is not None else 0, s.z(to) if to else 0, out, a, b)))
def kernel(d):
    m = Kernel(d); assert m.call(m.exports[0x935CD196], 0, 0) == 0; assert m.ask('VERSION') == 0x52580100
    for w in ('CREATE', 'MKDIR', 'RMDIR', 'REMOVE'):
        for p in ('vs0:app', 'os0:x', 'gro0:app', 'pd0:x', '', 'sdstor0:int-lp-ign-userext', 'sa0:x', 'tm0:x'): assert m.ask(w, p) == 0x8001001E - (1 << 32) and not m.did, (w, p)
        assert m.ask(w, 'ux0:data/x') >= 0 and m.did
    assert m.ask('RENAME', 'ux0:a', 'vs0:b') < 0 and not m.did; assert m.ask('RENAME', 'vs0:b', 'ux0:a') < 0 and not m.did; assert m.ask('RENAME', 'ux0:a', 'ux0:b') == 0 and m.did == [('rename', 'ux0:a')]
    assert m.ask('MKDIR', 'ux0:' + 'x' * 600) < 0 and not m.did
    h = m.ask('LIST', 'ux0:'); assert h >= 0 and m.ask('READ', a=h, out=m.new(bytes(64)), b=64) < 0 and m.ask('PIPE', a=h, b=h) < 0 and m.ask('UNLIST', a=h) == 0 and m.ask('UNLIST', a=h) < 0 and m.ask('CLOSE', a=99) < 0 and m.ask('CLOSE', a=-1) < 0
    m.settings = False; assert all(m.ask(w, 'ux0:x', 'ux0:y') < 0 and not m.did for w in K), 'only Settings may ask'; assert not m.locked

# ---- the pages
class W: # a widget
    def __init__(s, m, tag, name, parent): s.m, s.tag, s.id, s.parent, s.kids, s.on, s.text, s.key, s.visible, s.pos, s.size = m, tag, name, parent, [], {}, '', 0, True, None, None; s.a = m.new(struct.pack('<I', m.table) + bytes(0x4FC)); m.w[s.a] = s; m.w32(s.a + NAME, name); m.w32(s.a + PARENT, parent.a if parent else 0); m.u.mem_write(s.a + SHOWN, struct.pack('<f', 1)); m.u.mem_write(s.a + ACTIVE, b'\x10'); s.links(); parent and parent.add(s)
    def add(s, k): s.kids.append(k); s.links()
    def links(s): # the list of its children: before, after, who
        n = [s.m.new(bytes(12)) for _ in range(len(s.kids) + 1)]; [s.m.u.mem_write(a, struct.pack('<3I', n[i - 1], n[(i + 1) % len(n)], s.kids[i - 1].a if i else 0)) for i, a in enumerate(n)]; s.m.w32(s.a + CHILDREN - 4, n[0]); s.m.w32(s.a + CHILDREN, len(s.kids))
    active = property(lambda s: bool(s.m.u.mem_read(s.a + ACTIVE, 1)[0] & 16))
    name = property(lambda s: s.m.r32(s.a + NAME))
    def find(s, i):
        for k in s.kids:
            f = k if k.name == i else k.find(i)
            if f: return f
class Pages(Machine):
    P = {0x0886C1E3: 'new', 0x347AFDD9: 'none', 0x2C5B6F9C: 'memcpy', 0xF5A2AA0C: 'strlen', 0x7595D9AA: 'none', 0xC5C11EE7: 'thread', 0xF08DE149: 'start', 0x1BBDE3D9: 'none', 0x1D17DECF: 'none', 0x52580002: 'rx', 0x29FC820B: 'none', 0x9FAF51CF: 'none', 0x2252890C: 'none',
         0x185EC9F9: 'self', 0x34FE1331: 'self', 0x400F84CE: 'self', 0x99300D8B: 'self', 0x30B442D9: 'page_open', 0x38FFFE8E: 'texture', 0x3FE812F6: 'page_close', 0xAB0DB9B0: 'template', 0xF702E40A: 'load_async', 0xF72FC59E: 'framework', 0x06C015C6: 'to8', 0x950C3AA0: 'to16', 0x4A8115D5: 'none', 0x6735B503: 'every',
         0x04310E14: 'busy', 0x73D27A1B: 'idle', 0x046AA07D: 'size', 0xE29AB31F: 'pos', 0x627CDA4E: 'none', 0x1316E7E8: 'factory', 0x21125870: 'key', 0x44B22ACA: 'show', 0xFF5BC957: 'show', 0x4588699E: 'hide', 0xF1176ACC: 'hide', 0x6381B5FA: 'none', 0x701AADB6: 'none', 0x82515E71: 'insert', 0xCBA27AAC: 'delete', 0x8552BF82: 'none', 0x9224D27B: 'none', 0x9D304F4A: 'find', 0xA2061BF4: 'none', 0xB3FA381F: 'none', 0xB8CA08DA: 'child', 0xF49CC5B3: 'item', 0xFB7FE189: 'listen'}
    def __init__(s, d, root):
        s.root, s.w, s.pages, s.files, s.frame, s.todo = root, {}, {}, {}, [], []; Machine.__init__(s, d + '/rtexplorer_ui.suprx', {**COMMON, **s.P})
        s.table = s.new(b''.join(struct.pack('<I', VT + 4 * i) for i in range(0x200))); s.xml = X.parse(H + '/../resource/explorer.xml').getroot(); s.templates = {ident(t.get('id')): t for t in s.xml.iter('template')}
        s.plugin = s.new(bytes(0x400)); theirs = s.new(bytes(0x400)); s.sony = W(s, 'scene', 1, None); s.asleep = W(s, 'scene', 2, None); s.f_hide(s.asleep.a)
        s.w32(theirs + 0xA0, s.new(struct.pack('<6I', s.sony.a, 0, 0, s.asleep.a, 0, 0))); s.w32(theirs + 0xA4, 2); s.fw = s.new(bytes(0x200)); s.w32(s.fw + 4, s.new(struct.pack('<2I', theirs, s.plugin))); s.w32(s.fw + 8, 2)
        s.slot = s.new(bytes(4)); a = s.new(struct.pack('<2I', 0x52584531, s.slot)); assert s.call(s.exports[0x935CD196], 8, a) == 0; s.open = s.r32(s.slot)
    # Paf
    def f_new(s, n, *_): return s.new(b'\xCC' * n)
    def f_strlen(s, a, *_): return len(s.text(a).encode())
    def f_self(s, a, *_): s.u.mem_write(a, bytes(16)); return a
    def f_every(s, f, *_): s.frame.append(f)
    def f_load_async(s, p, *_): s.todo.append(('loaded', s.r32(p + 0x20))); assert s.text(s.r32(p + s.INIT_FILE)) == 'ur0:data/rtexplorer/rtexplorer.rco'
    INIT_FILE = 0x2C
    def f_framework(s, *_): return s.fw
    def build(s, x, parent):
        w = W(s, x.tag, ident(x.get('id')) if x.get('id') else 0, parent); [s.build(k, w) for k in x if not k.tag.endswith('hint')]; return w
    def f_page_open(s, p, i, o, *_):
        i = s.r32(i + 12); assert i not in s.pages, 'opened twice'; x = next(e for e in s.xml.iter('page') if ident(e.get('id')) == i); w = W(s, 'scene', i, None); [s.build(k, w) for k in x]; s.pages[i] = w; return w.a
    def f_page_close(s, p, i, *_): i = s.r32(i + 12); assert not s.running, 'a page closed from inside a widget'; s.forget(s.pages.pop(i))
    def forget(s, w): [s.forget(k) for k in w.kids]; s.w.pop(w.a)
    def f_template(s, p, parent, i, *_): return s.build(s.templates[s.r32(i + 12)][0], s.w[parent]) and 0
    def f_texture(s, o, p, i, *_): s.w32(o, s.new(struct.pack('<I', s.r32(i + 12)))); return o
    def f_find(s, w, i, *_): f = s.w[w].find(s.r32(i + 12)); return f.a if f else 0
    def f_child(s, w, n, *_): k = s.w[w].kids; return k[n].a if n < len(k) else 0
    def f_listen(s, w, t, l, *_): s.w[w].on.setdefault(t, []).append((s.r32(l + 12), s.r32(l + 8)))
    def f_key(s, w, k, *_): s.w[w].key = k
    def show(s, w, on): s.w[w].visible = on; s.u.mem_write(w + SHOWN, struct.pack('<f', on))
    def f_show(s, w, *_): s.show(w, 1)
    def f_hide(s, w, *_): s.show(w, 0)
    def f_busy(s, w, *_): s.spinning = True
    def f_idle(s, w, *_): s.spinning = False
    def f_size(s, w, v, *_): s.w[w].size = struct.unpack('<2f', s.u.mem_read(v, 8))
    def f_pos(s, w, v, *_): s.w[w].pos = struct.unpack('<2f', s.u.mem_read(v, 8))
    def f_item(s, p, parent, *_): raise AssertionError('an empty row was asked for')
    def f_to16(s, t, o, *_): b = s.text(t).encode('utf-16le'); s.w32(o, s.new(b + b'\0\0')); s.w32(o + 4, len(b) // 2)
    def f_to8(s, t, o, *_): b = bytes(s.u.mem_read(s.r32(t), 2 * s.r32(t + 4))).decode('utf-16le').encode(); s.w32(o, s.new(b + b'\0')); s.w32(o + 4, len(b))
    def virtual(s, i, r):
        w = s.w[r[0]]
        if i == STRING: w.text = bytes(s.u.mem_read(s.r32(r[1]), 2 * s.r32(r[1] + 4))).decode('utf-16le')
        elif i == GETSTRING: b = w.text.encode('utf-16le'); s.w32(r[1], s.new(b + b'\0\0')); s.w32(r[1] + 4, len(b) // 2)
        elif i == TEXTURE: w.icon = s.r32(s.r32(r[1]))
        elif i == FOCUS: w.focus = r[2]; s.todo.append(('focus', w))
        else: raise AssertionError('function %d' % i)
    def f_factory(s, w, f, *_): s.w[w].factory = f; s.w[w].cells = 0
    def f_insert(s, w, a, b, arg_n, *_): l = s.w[w]; l.cells += arg_n; s.todo.append(('rows', l))
    def f_delete(s, w, a, b, n, *_): l = s.w[w]; assert n == l.cells; l.cells = 0; [s.forget(k) for k in l.kids]; l.kids = []; l.links()
    def f_thread(s, n, f, *_): s.worker = f; return 6
    def f_start(s, *_): s.todo.append(('worker', s.worker))
    # the kernel part, over folders
    def real(s, p): a, b = p.split(':', 1); return os.path.join(s.root, a, b.strip('/'))
    def f_rx(s, what, c, *_):
        k = K[what]
        if k == 'VERSION': return 0x52580100
        p, t, o, a, b = struct.unpack('<3I2i', s.u.mem_read(c, 20)); p = p and s.real(s.text(p)); t = t and s.real(s.text(t))
        def item(n, q): i = os.stat(q); d = os.path.isdir(q); s.u.mem_write(o, struct.pack('<256sQ6HB3x', n.encode(), 0 if d else i.st_size, 2026, 12, 29, 1, 2, 3, d))
        try:
            if k == 'LIST': s.files[len(s.files) + 1] = [(n, p + '/' + n) for n in os.listdir(p)]; return len(s.files)
            if k == 'NEXT': l = s.files[a]; return (item(*l.pop()), 1)[1] if l else 0
            if k == 'STAT': item('', p)
            if k in ('OPEN', 'CREATE'): s.files[len(s.files) + 1] = open(p, 'rb' if k == 'OPEN' else 'xb'); return len(s.files)
            if k == 'READ': d = s.files[a].read(b); s.u.mem_write(o, d); return len(d)
            if k == 'PIPE': d = s.files[a].read(65536); return s.files[b].write(d)
            if k == 'CLOSE': s.files[a].close()
            if k == 'MKDIR': os.mkdir(p)
            if k == 'RMDIR': os.rmdir(p)
            if k == 'REMOVE': os.remove(p)
            if k == 'RENAME': os.rename(p, t)
            if k == 'SPACE': s.u.mem_write(o, struct.pack('<2Q', 64 << 30, 16 << 30))
            return 0
        except OSError as e: return (0x80010000 | e.errno) - (1 << 32)
    # frames and fingers
    running = False
    def step(s, n=1):
        for _ in range(n):
            todo, s.todo = s.todo, []
            for what, x in todo:
                if what == 'loaded': s.call(x, s.plugin)
                elif what == 'worker': s.call(x, 0, 0)
                elif what == 'rows' and x.a in s.w:
                    t = s.r32(x.factory)
                    for i in range(min(x.cells, 8)):
                        c = s.call(s.r32(t + 8), x.factory, s.new(struct.pack('<4I', x.a, 0, i, x.a))) & 0xFFFFFFFF; assert c in s.w and s.w[c].parent is x; s.call(s.r32(t + 12), x.factory, s.new(struct.pack('<4I', x.a, 0, i, c)))
                elif what == 'focus' and x.a in s.w and x.focus < len(x.kids): s.fire(x.kids[x.focus].kids[0], FOCUS_IN)
            [s.call(f, 0) for f in s.frame]
    def fire(s, w, t):
        assert w.active and w.visible or t == FOCUS_IN, 'asleep: %s' % (w.text or w.tag)
        s.running = True
        for f, data in list(w.on.get(t, [])): s.call(f, t, w.a, 0, data)
        s.running = False
    def settle(s): s.step(12)
    def scene(s, n): return s.pages.get(ident(n))
    def press(s, page, name): w = s.scene(page).find(ident(name)); assert w, name; s.fire(w, DECIDE); s.settle()
    def rows(s): return [k.find(ident('row_name')).text for k in s.scene('page_files').find(ident('files_list')).kids]
    def row(s, n): return next(k for k in s.scene('page_files').find(ident('files_list')).kids if k.find(ident('row_name')).text == n)
    def tap(s, n): s.fire(s.row(n).kids[0], DECIDE); s.settle()
    def focus(s, n): s.fire(s.row(n).kids[0], FOCUS_IN)
    def label(s, page, n): return s.scene(page).find(ident(n)).text
    def menu(s): return [k.text for k in s.scene('page_menu').find(ident('menu_plane')).kids]
    def pick(s, t): s.fire(next(k for k in s.scene('page_menu').find(ident('menu_plane')).kids if k.text == t), DECIDE); s.settle()
    def options(s, n=None): n and s.focus(n); s.press('page_files', 'files_triangle')
DECIDE, FOCUS_IN, ENTER = 0x10000008, 0x40001, 0x1000000B
def pages(d):
    root = tempfile.mkdtemp(); p = lambda x: os.path.join(root, x)
    for x in ('ux0/data/games/deep', 'ux0/app/PCSA00001', 'ur0/tai', 'uma0/x', 'vs0/app'): os.makedirs(p(x))
    for x, b in (('ux0/data/notes.txt', b'one\r\n\ttwo\n' + b'long ' * 60), ('ux0/data/games/deep/save.bin', b'z' * 70000), ('ux0/data/pic.png', b'\x89PNG'), ('ux0/data/raw', b'\0\1\2'), ('ur0/tai/config.txt', b'*KERNEL\n')): open(p(x), 'wb').write(b)
    m = Pages(d, root); folder = lambda t, sy=0: (m.call(m.open, m.z(t), 5, sy), m.settle())[0]
    assert folder('') == 0; assert m.scene('page_files') and not m.sony.visible and not m.asleep.visible
    assert m.rows() == ['Memory card', 'Memoria interna', 'USB o seconda memoria', 'Dati degli homebrew', 'Plugin'], m.rows(); assert m.label('page_files', 'files_title') == 'Esplora Risorse'; r = m.row('Memory card')
    assert r.find(ident('row_info')).text == 'ux0:   16 GB liberi' and 149 < r.find(ident('row_bar_fill')).size[0] < 151 and r.kids[0].icon == ident('tex_memory'); assert not m.row('Plugin').find(ident('row_bar')).visible
    m.tap('Memory card'); assert m.rows() == ['app', 'data'] and m.label('page_files', 'files_title') == 'ux0:'; m.tap('data'); assert m.rows() == ['games', 'notes.txt', 'pic.png', 'raw']; assert m.row('notes.txt').find(ident('row_info')).text == '310 B   29/12/2026 01:02', m.row('notes.txt').find(ident('row_info')).text
    m.press('page_files', 'files_back_button'); assert m.rows() == ['app', 'data'] and m.scene('page_files').find(ident('files_list')).focus == 1, 'back on the folder it came from'; m.press('page_files', 'files_back_button'); assert m.rows()[0] == 'Memory card'
    # a text, and what is not one
    m.tap('Dati degli homebrew'); m.tap('notes.txt'); l = m.scene('page_text').find(ident('text_list')); t = [k.kids[0].text for k in l.kids]; assert t[:2] == ['one', '    two'] and len(t) == 6 and all(len(x) <= 76 for x in t), t; m.press('page_text', 'text_r'); assert l.focus == 5; m.press('page_text', 'text_back_button'); assert not m.scene('page_text')
    m.tap('raw'); assert m.label('page_ask', 'ask_text') == 'Questo file non è un testo.'; m.press('page_ask', 'ask_no'); assert not m.scene('page_ask'); m.tap('pic.png'); assert 'VitaShell' in m.label('page_ask', 'ask_text'); m.press('page_ask', 'ask_no')
    # copy two marked ones, paste them elsewhere
    m.focus('games'); m.press('page_files', 'files_square'); assert m.row('games').kids[0].icon == ident('tex_marked') and m.label('page_files', 'files_under') == '1 selezionati'; m.tap('raw'); assert m.label('page_files', 'files_under') == '2 selezionati'
    m.options(); assert m.menu() == ['Copia', 'Taglia', 'Elimina', 'Togli la selezione', 'Dettagli', 'Altro...'], m.menu(); m.pick('Copia'); assert m.label('page_files', 'files_under') == '2 da copiare'
    m.press('page_files', 'files_back_button'); assert m.rows()[0] == 'Memory card', 'the way in was the folder itself'; m.tap('USB o seconda memoria'); m.tap('x'); assert m.rows() == [] and m.scene('page_files').find(ident('files_empty')).visible
    m.options(); m.pick('Incolla qui'); assert m.rows() == ['games', 'raw'] and open(p('uma0/x/games/deep/save.bin'), 'rb').read() == b'z' * 70000 and os.path.exists(p('ux0/data/raw')) and not m.scene('page_ask')
    # rename, a name that is taken, new folder
    def write(t, ok=True): b = m.scene('page_write').find(ident('write_box')); b.text = t; m.fire(b, ENTER) if ok else m.fire(m.scene('page_write').find(ident('write_cancel')), DECIDE); m.settle()
    m.options('raw'); m.pick('Rinomina'); assert m.scene('page_write').find(ident('write_box')).text == 'raw'; write('perché.dat'); assert m.rows() == ['games', 'perché.dat']
    m.options('perché.dat'); m.pick('Rinomina'); write('games'); assert "C'è già" in m.label('page_ask', 'ask_text'); m.press('page_ask', 'ask_no'); m.options('games'); m.pick('Rinomina'); write('zzz', False); assert m.rows()[0] == 'games'
    m.options('games'); m.pick('Altro...'); assert m.menu() == ['Nuova cartella', 'Seleziona tutto', 'Ordina', 'Chiudi']; m.pick('Nuova cartella'); write('nuova'); assert m.rows() == ['games', 'nuova', 'perché.dat'] and m.scene('page_files').find(ident('files_list')).focus == 1
    m.options('games'); m.pick('Dettagli'); assert '68,4 KB (70000 B)' in m.label('page_ask', 'ask_text') and 'File e cartelle: 3' in m.label('page_ask', 'ask_text'), m.label('page_ask', 'ask_text'); m.press('page_ask', 'ask_no')
    # delete: asked first, and no means no
    m.options('games'); m.pick('Elimina'); assert 'perso per sempre' in m.label('page_ask', 'ask_text') and m.label('page_ask', 'ask_title') == 'games'; m.press('page_ask', 'ask_no'); assert os.path.exists(p('uma0/x/games')); m.options('games'); m.pick('Elimina'); m.press('page_ask', 'ask_yes'); assert not os.path.exists(p('uma0/x/games')) and m.rows() == ['nuova', 'perché.dat']
    # cut
    m.options('perché.dat'); m.pick('Taglia'); assert m.label('page_files', 'files_under') == '1 da spostare'; m.tap('nuova'); m.options(); m.pick('Incolla qui'); assert m.rows() == ['perché.dat'] and os.listdir(p('uma0/x')) == ['nuova'] and m.label('page_files', 'files_under') == ''
    # close; Settings is there again; open again, with the system's partitions
    m.options('perché.dat'); m.pick('Altro...'); m.pick('Chiudi'); assert not m.pages and m.sony.visible and not m.asleep.visible
    assert folder('ur0:tai', 1) == 0 and m.rows() == ['config.txt']; m.options('config.txt'); m.pick('Elimina'); assert 'serve lì' in m.label('page_ask', 'ask_text') and os.path.exists(p('ur0/tai/config.txt')); m.press('page_ask', 'ask_no'); m.press('page_files', 'files_back_button'); assert not m.pages and m.sony.visible, 'a folder opened from Settings goes back to Settings'
    folder('', 1); m.tap('Sistema, sola lettura'); assert m.label('page_files', 'files_under') == 'Sistema, sola lettura'; m.options('app'); assert m.menu() == ['Copia', 'Seleziona', 'Dettagli', 'Altro...'], m.menu(); m.pick('Copia')
    m.press('page_files', 'files_back_button'); m.press('page_files', 'files_back_button'); assert not m.pages
    shutil.rmtree(root)
if __name__ == '__main__':
    for f in (entry, kernel, pages): f(sys.argv[1]); print(f.__name__, 'all right')
