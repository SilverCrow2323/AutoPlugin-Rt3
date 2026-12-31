"""Reads a .suprx or .skprx: what it is called, what it exports, what it asks of others and the paths it holds."""
import re, struct, zlib
def load(d):
    segs = None
    if d[:4] == b'\x7fELF': eo, po = 0, struct.unpack_from('<I', d, 28)[0]
    elif d[:4] == b'SCE\0': eo, po, _, segs = struct.unpack_from('<4Q', d, 64)
    else: return None
    entry, = struct.unpack_from('<I', d, eo + 24); n, = struct.unpack_from('<H', d, eo + 44); out = []
    for i in range(n):
        t, off, va, _, size = struct.unpack_from('<5I', d, po + 32 * i); b = d[off:off + size]
        if segs is not None:
            o, l, packed, clear = struct.unpack_from('<4Q', d, segs + 32 * i); b = d[o:o + l]
            if clear == 1 and t: return None
            if packed == 2 and l: b = zlib.decompress(b)
        out.append((t, va, b))
    return entry, out
def read(d):
    """{ exports, asks (not the weak ones), paths }, None when it cannot be read"""
    r = load(d)
    if not r: return None
    entry, segs = r; b = segs[entry >> 30][2]; at = entry & 0x3fffffff
    def text(v):
        for t, va, s in segs:
            if t == 1 and va <= v < va + len(s): return s[v - va:v - va + 40].split(b'\0')[0].decode('latin-1')
        return ''
    a, z, c, e = struct.unpack_from('<4I', b, at + 0x24); exports, asks = set(), set()
    while a < z and b[a] >= 16:
        v, = struct.unpack_from('<I', b, a + 0x14); exports |= {text(v)} if v else set(); a += b[a]
    while c < e:
        size, = struct.unpack_from('<H', b, c)
        if size < 32: break
        weak, = struct.unpack_from('<H', b, c + 4); v, = struct.unpack_from('<I', b, c + (0x14 if size >= 0x34 else 0x10))
        if not weak & 8: asks.add(text(v))
        c += size
    return exports, asks, {x.decode() for s in segs for x in re.findall(rb'(?:ux0|ur0|uma0):[\w/. %-]*', s[2])}
