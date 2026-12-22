#!/usr/bin/env python3
"""Pictures of the views, drawn from the plugin's own layout code. python3 previews.py <folder>"""
import ctypes as C, math, sys, os
from PIL import Image, ImageDraw, ImageFont
from test_rtlivearea import Home, VIEWS
OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True); K = 2
NAMES = ['Neon Drift', 'Iron Garden', 'Settings', 'Moonlit Courier', 'Trophy Collection', 'Paper Knights II', 'Photos', 'Deep Signal: Origins', 'Music', 'Tiny Harbour']
HUE = [(0, 190, 170), (214, 92, 70), (110, 122, 140), (92, 98, 214), (226, 170, 60), (64, 160, 92), (196, 84, 160), (40, 120, 190), (236, 120, 60), (90, 180, 200)]
font = lambda px: ImageFont.truetype(next(p for p in ('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', '/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf') if os.path.exists(p)), int(px * K))
def draw(view, **cfg):
    im = Image.new('RGB', (960 * K, 544 * K)); d = ImageDraw.Draw(im)
    for y in range(544 * K): t = y / (544 * K); d.line((0, y, 960 * K, y), fill=(int(14 + 18 * t), int(20 + 40 * t), int(44 + 62 * t)))
    d.rectangle((0, 0, 960 * K, 32 * K), fill=(6, 8, 14)); d.text((880 * K, 6 * K), '12:30', font=font(16), fill='white')
    focus = cfg.pop('focus', None); h = Home(pages=(tuple(range(10)),) * 3, view=view, **cfg)
    for i, t in enumerate(('Giochi', 'Homebrew', 'App')): h.cfg.title[i].value = t.encode()
    C.c_int.in_dll(h.lib, 'text_language').value = 1; h.input.hour, h.input.minute, h.input.day = 21, 47, 22
    for e in range(h.names.count):
        n = h.names.list[e]; s = NAMES[n.slot]; n.len = len(s); n.text[:len(s)] = [ord(c) for c in s]
    h.run(150)
    if focus is None and view in ('cross', 'flow', 'wheel', 'dock', 'ring', 'edges', 'wave', 'clock'): focus = 3
    h.focus(0, focus).run(150); X = lambda x: (480 + x) * K; Y = lambda y: (32 + 256 - y) * K
    for k, w in sorted(h.b[0].items(), key=lambda e: h.at(e[1])[2]):
        x, y, sc = h.at(w); r = 64 * sc * K; c = tuple(int(v * h.light(w) + b * (1 - h.light(w))) for v, b in zip(HUE[k], (22, 40, 74)))
        d.ellipse((X(x) - r, Y(y) - r, X(x) + r, Y(y) + r), fill=c); d.ellipse((X(x) - r * .8, Y(y) - r * .93, X(x) + r * .8, Y(y) + r * .1), fill=tuple(min(255, v + 26) for v in c))
        d.text((X(x), Y(y)), NAMES[k][0], font=font(58 * sc), fill='white', anchor='mm')
    layer = h.layer()
    if layer:
        ox, oy = h.at(h.box)[0], h.at(h.box)[1]
        for i in range(int(h.lib.h_get(layer, 5))):
            t = h.lib.h_kid(layer, i)
            a = h.lib.h_get(t, 3)
            if a < .06 or h.lib.h_get(layer, 3) < .9: continue
            buf = (C.c_uint16 * 64)(); s = ''.join(map(chr, buf[:h.lib.h_text(t, buf)])); x, y, sc = h.at(t); w = h.lib.h_get(t, 4) * sc
            ink = tuple(int(255 * h.lib.h_get(t, 6 + q) * a + b * (1 - a)) for q, b in enumerate((22, 40, 74)))
            if 10 <= i < 20: d.text((X(x - w / 2 + 20 * sc), Y(y)), s, font=font(17.6 * sc), fill=ink, anchor='lm')
            else: d.text((X(x), Y(y)), s, font=font((38 if i == 21 else 23) * sc), fill=ink, anchor='mm')
    return im.resize((960, 544), Image.LANCZOS)
if __name__ == '__main__':
    for v in VIEWS: draw(v).save(f'{OUT}/{v}.png')
