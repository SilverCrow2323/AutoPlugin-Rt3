#!/usr/bin/env python3
"""Pictures of the views, drawn from the plugin's own layout code. python3 previews.py <folder>"""
import ctypes as C, math, sys, os
from PIL import Image, ImageDraw, ImageFont
from test_rtlivearea import Home, VIEWS, TMP, Names, png, unpng
OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True); K = 2
NAMES = ['Neon Drift', 'Iron Garden', 'Settings', 'Moonlit Courier', 'Trophy Collection', 'Paper Knights II', 'Photos', 'Deep Signal: Origins', 'Music', 'Tiny Harbour']
HUE = [(0, 190, 170), (214, 92, 70), (110, 122, 140), (92, 98, 214), (226, 170, 60), (64, 160, 92), (196, 84, 160), (40, 120, 190), (236, 120, 60), (90, 180, 200)]
font = lambda px: ImageFont.truetype(next(p for p in ('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', '/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf') if os.path.exists(p)), int(px * K))
def icon(k, folder=TMP):
    """A made-up app icon, as a file the plugin's own code will read and cut"""
    im = Image.new('RGB', (256, 256), HUE[k]); d = ImageDraw.Draw(im); d.ellipse((-60, -150, 316, 130), fill=tuple(min(255, v + 26) for v in HUE[k])); d.text((128, 132), NAMES[k][0], font=ImageFont.truetype(font(1).path, 132), fill='white', anchor='mm')
    im.resize((128, 128), Image.LANCZOS).quantize(256).save(f'{folder}/{k}.png'); return f'{folder}/{k}.png'
def draw(view, pages=3, steps=(), board='', do=None, **cfg):
    im = Image.new('RGB', (960 * K, 544 * K)); d = ImageDraw.Draw(im)
    for y in range(544 * K): t = y / (544 * K); d.line((0, y, 960 * K, y), fill=(int(14 + 18 * t), int(20 + 40 * t), int(44 + 62 * t)))
    d.rectangle((0, 0, 960 * K, 32 * K), fill=(6, 8, 14)); d.text((880 * K, 6 * K), '12:30', font=font(16), fill='white')
    focus = cfg.pop('focus', None); every = cfg.pop('every', 0); h = Home(pages=(tuple(range(10)),) * pages, view=view, **cfg); h.cfg.pages = every
    for i, t in enumerate(('Giochi', 'Homebrew', 'App')): h.cfg.title[i].value = t.encode()
    C.c_int.in_dll(h.lib, 'text_language').value = 1; h.input.hour, h.input.minute, h.input.day = 21, 47, 22
    at = 1
    for k in range(10):
        t = icon(k).encode() + b'\0'; C.memmove(C.addressof(h.names) + Names.paths.offset + at, t, len(t))
        for e in range(h.names.count):
            if h.names.list[e].slot == k: h.names.list[e].path = at
        at += len(t)
    for e in range(h.names.count):
        n = h.names.list[e]; s = NAMES[n.slot]; n.len = len(s); n.text[:len(s)] = [ord(c) for c in s]
    if every == 2: C.memmove(C.addressof(C.c_char.in_dll(h.lib, 'board_text')), board.encode() + b'\0', len(board.encode()) + 1); h.input.battery, h.input.free_mb, h.input.total_mb, h.input.year, h.input.month = 87, 12900, 58368, 2026, 12
    h.run(150)
    if do: do(h)
    for q in steps: h.press(q)
    if focus is None and view in ('cross', 'flow', 'wheel', 'dock', 'ring', 'edges', 'wave', 'clock'): focus = 3
    if not every: h.focus(0, focus)
    h.run(150); X = lambda x: (480 + x) * K; Y = lambda y: (32 + 256 - y) * K
    for k, w in sorted(h.b[0].items(), key=lambda e: h.at(e[1])[2]):
        if h.lib.h_get(w, 3) < .5 or every: continue
        x, y, sc = h.at(w); r = 64 * sc * K; c = tuple(int(v * h.light(w) + b * (1 - h.light(w))) for v, b in zip(HUE[k], (22, 40, 74)))
        d.ellipse((X(x) - r, Y(y) - r, X(x) + r, Y(y) + r), fill=c); d.ellipse((X(x) - r * .8, Y(y) - r * .93, X(x) + r * .8, Y(y) + r * .1), fill=tuple(min(255, v + 26) for v in c))
        d.text((X(x), Y(y)), NAMES[k][0], font=font(58 * sc), fill='white', anchor='mm')
    planes = h.named(0x524C4132)
    def plate(t, a, sc=1):
        x, y = h.at(t)[:2]; w, q = h.lib.h_get(t, 4) * K * sc, h.lib.h_get(t, 12) * K * sc; lay = Image.new('RGBA', im.size); dark = w > 40
        ImageDraw.Draw(lay).rounded_rectangle((X(x) - w / 2, Y(y) - q / 2, X(x) + w / 2, Y(y) + q / 2), 20 * K if dark else w / 2, fill=(10, 14, 26, int((242 if q > 150 * K else 150) * a)) if dark else (255, 255, 255, int(255 * a))); im.paste(lay, (0, 0), lay)
    for i in range(44 if planes else 0):
        t = h.lib.h_kid(planes, i); a = h.lib.h_get(t, 3)
        if a < .05: continue
        if i < 20: plate(t, a); continue
        side_, colours, points = unpng(h.pictures[i - 20]); tile = Image.new('RGBA', (side_, side_)); tile.putdata([colours[v] for l in points for v in l])
        x, y, sc = h.at(t); q = round(124 * sc * K); tile = tile.resize((q, q), Image.BICUBIC); tile.putalpha(tile.getchannel('A').point(lambda v: int(v * a))); im.paste(tile, (round(X(x) - q / 2), round(Y(y) - q / 2)), tile)
    for layer, side, big in ((h.layer(), range(10, 20), (21,)), (h.named(0x524C4134), (), range(18, 36, 3)), (h.named(0x524C4135), (), range(18, 36, 3)), (h.named(0x524C4133), range(24, 36), ()), (h.named(0x524C4136), range(1, 9), ())):
        if not layer or h.lib.h_get(layer, 3) < .5: continue
        if h.lib.h_id(layer) == 0x524C4136: plate(h.lib.h_kid(layer, 0), 1)
        for i in range(int(h.lib.h_get(layer, 5))):
            t = h.lib.h_kid(layer, i)
            a = h.lib.h_get(t, 3)
            if a < .06 or h.lib.h_get(layer, 3) < .9: continue
            buf = (C.c_uint16 * 64)(); s = ''.join(map(chr, buf[:h.lib.h_text(t, buf)])); x, y, sc = h.at(t); w = h.lib.h_get(t, 4) * sc
            ink = tuple(int(255 * h.lib.h_get(t, 6 + q) * a + b * (1 - a)) for q, b in enumerate((22, 40, 74)))
            if i in side: d.text((X(x - w / 2 + 20 * sc), Y(y)), s, font=font(17.6 * sc), fill=ink, anchor='lm')
            else: d.text((X(x), Y(y)), s, font=font((38 if i in big else 23) * sc), fill=ink, anchor='mm')
    return im.resize((960, 544), Image.LANCZOS)
if __name__ == '__main__':
    for v in VIEWS: draw(v).save(f'{OUT}/{v}.png')
    if len(sys.argv) > 2:
        for k, n in enumerate(('vita', 'square', 'round', 'circle', 'hex', 'cut')): draw('labels', shape=k).save(f'{OUT}/shape-{n}.png')
        B = 'main=1\npage=dashboard\nwidget=0,0,date\nwidget=1,0,storage\nwidget=3,0,recent\napp=0,1,PCSE00004\napp=1,1,PCSE00008\nwidget=4,1,clock\npage=dashboard\nwidget=0,0,bigclock\nwidget=5,0,battery\napp=0,1,PCSE00000\napp=1,1,PCSE00003\n' + ''.join(f'app={i},2,PCSE0000{(2, 6, 8, 5, 7, 9)[i]}\n' for i in range(6)) + 'page=drawer\nrecent=PCSE00003\nrecent=PCSE00000\nrecent=PCSE00005\n'
        from test_rtlivearea import Launcher; go = Launcher()
        for n, f in dict(main=None, left=lambda h: go.swipe(h, -1), drawer=lambda h: go.swipe(h, 1), menu=lambda h: (h.press(1), h.press(1), go.square(h), h.run(20))).items(): draw('labels', pages=5, every=2, shape=2, board=B, do=f).save(f'{OUT}/launcher-{n}.png')
        for v in ('labels', 'list1', 'list2', 'flow', 'cross'): draw(v, pages=5, steps=(1, 1, 1), every=1, shape=2, zoom=1).save(f'{OUT}/desk-{v}.png')
