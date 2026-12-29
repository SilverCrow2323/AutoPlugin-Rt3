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
    def __init__(s, d, there=()): s.there, s.hooks, s.said = there, {}, []; Machine.__init__(s, d + '/rtexplorer.suprx', {**COMMON, 0x2DCC4AFA: 'none', 0x16DDF3DC: 'language', 0x36585DAF: 'none', 0xA5899384: 'none', 0x53636E5D: 'hook', 0x1C30E799: 'none', 0x6C60AC61: 'open', 0x34EFD876: 'write', 0x003C634F: 'app', 0x9670D39F: 'none', 0xE20ED0F3: 'gone'})
    def f_hook(s, ref, a, *_): f, ours = struct.unpack('<5I', bytes(s.u.mem_read(a, 20)))[3:5]; s.hooks[f] = ours; s.w32(ref, s.new(struct.pack('<5I', 0, 0, RET + 0x20, 0, 0))); s.names[RET + 0x20] = 'none'; return len(s.hooks)
    def f_language(s, a, b, v, *_): s.w32(v, 5)
    def f_app(s, flags, uri, *_): i = s.text(uri).split('=')[1]; s.said.append(i); return 0 if i in s.there else -1
    def f_gone(s, p, *_): s.said.append('-' + s.text(p)); return 0
    def f_write(s, f, b, n, *_): t = bytes(s.u.mem_read(b, n)).decode(); t.startswith('app ') and s.said.append(t); return n
def entry(d):
    def ready(*there):
        m = Entry(d, there); assert m.call(m.exports[0x935CD196], 0, 0) == 0 and len(m.hooks) == 1; m.call(m.hooks[0x2DCC4AFA], m.z('vs0:app/NPXS10015/system_settings_core.suprx'), 0, 0, 0, 0, 0); assert len(m.hooks) == 4
        x = b'<system_settings plugin="system_settings_plugin"><setting_list id="s"><link id="a"/></setting_list></system_settings>'; m.call(m.hooks[0x19FE55A8], 0, m.new(x), len(x), 0); page = bytes(m.u.mem_read(m.last_block, 4096)).split(b'\0')[0]; assert X.fromstring(page)[0][-1].get('id') == 'rtxp_list'
        m.plugin = m.new(struct.pack('<2I', 0, m.z('system_settings_plugin'))); m.table = m.new(struct.pack('<11I', *[RET + 0x80] * 11)); m.call(m.hooks[0xF5354FEF], m.plugin, 0, m.table); m.button = m.r32(m.table + 24); assert m.button != RET + 0x80
        m.press = lambda i: (m.said.clear(), m.call(m.button, m.z(i), 0, 0))[1]; return m
    W = '-ur0:data/settingsdeploy/want.txt'
    m = ready('FILEMGR01', 'VITASHELL'); assert m.press('rtxp_b_files') == 0 and m.said == ['FILEMGR01'] and m.press('rtxp_b_shell') == 0 and m.said == ['VITASHELL'], m.said; m.press('id_of_sony'); assert not m.said
    n = ready('RTAP00001'); assert n.press('rtxp_b_files') == 0 and n.said == ['FILEMGR01', 'app FILEMGR01\n', 'RTAP00001'], n.said; assert n.press('rtxp_b_shell') < 0
    n = ready(); assert n.press('rtxp_b_files') < 0 and n.said[-1] == W, n.said
    t = m.call(m.hooks[0x19CEFDA7], 0, m.new(struct.pack('<I', m.z('rtxp_t_name')))) & 0xFFFFFFFF; assert bytes(m.u.mem_read(t, 32)).decode('utf-16le').split('\0')[0] == 'Esplora Risorse'
    # another plugin takes the same place after us, and Settings hands over the table again: ours must not go round in a circle
    m.w32(m.table + 24, RET + 0x90); m.call(m.hooks[0xF5354FEF], m.plugin, 0, m.table); assert m.r32(m.table + 24) == RET + 0x90
    m.w32(m.table + 24, RET + 0x80); m.call(m.hooks[0xF5354FEF], m.plugin, 0, m.table); assert m.r32(m.table + 24) == m.button
entry(sys.argv[1]); print('the entry ok')
