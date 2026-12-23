#!/usr/bin/env python3
"""Pictures of the styles, the quick panel and Vita Discover, drawn from the plugin's own code. python3 previews.py <folder>"""
import ctypes as C, os, sys
from PIL import Image, ImageDraw, ImageFont
from test_rtlivearea import Home, Names, News, Info, Over, unpng, TMP
OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True); K = 2
APPS = [('Neon Drift', 'PCSE00001', (0, 190, 170)), ('Iron Garden', 'PCSF00002', (214, 92, 70)), ('Impostazioni', 'NPXS10015', (110, 122, 140)), ('Moonlit Courier', 'PCSB00003', (92, 98, 214)), ('Musica', 'NPXS10009', (226, 170, 60)),
    ('Paper Knights II', 'PCSE00004', (64, 160, 92)), ('Foto', 'NPXS10004', (196, 84, 160)), ('Deep Signal: Origins', 'PCSG00005', (40, 120, 190)), ('VitaShell', 'VITASHELL', (236, 120, 60)), ('Tiny Harbour', 'PCSE00006', (90, 180, 200)),
    ('Star Orchard', 'PCSE00007', (150, 90, 200)), ('Browser', 'NPXS10003', (60, 140, 230)), ('Rusty Lanes', 'HOME00001', (180, 140, 90)), ('Pixel Ferry', 'HOME00002', (70, 190, 130)), ('Video', 'NPXS10010', (200, 70, 90)),
    ('Night Radio', 'HOME00003', (120, 110, 220)), ('Cube Tales', 'HOME00004', (230, 160, 90)), ('Media Center', 'HOME00005', (90, 150, 170)), ('Glass River', 'PCSE00008', (110, 170, 220)), ('PlayStation Store', 'NPXS10002', (60, 90, 200))]
TEXT = 'Corri di notte in una città che cambia strada ogni volta che la guardi. Venti piloti, sei quartieri e una sola regola: non fermarti mai alla stessa luce due volte.'
font = lambda px: ImageFont.truetype(next(p for p in ('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', '/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf') if os.path.exists(p)), max(4, int(px * K)))
def icon(k):
    n, _, hue = APPS[k]; im = Image.new('RGB', (256, 256), hue); d = ImageDraw.Draw(im); d.ellipse((-60, -150, 316, 130), fill=tuple(min(255, v + 26) for v in hue)); d.text((128, 132), n[0], font=ImageFont.truetype(font(1).path, 132), fill='white', anchor='mm')
    p = f'{TMP}/{k}.png'; im.resize((128, 128), Image.LANCZOS).quantize(256).save(p); return p
def art():
    im = Image.new('RGB', (256, 145)); d = ImageDraw.Draw(im)
    for y in range(145): d.line((0, y, 256, y), fill=(int(20 + 60 * y / 145), int(18 + 30 * y / 145), int(60 + 70 * y / 145)))
    for i, x in enumerate(range(20, 256, 24)): h = 40 + i * 37 % 60; d.rectangle((x, 145 - h, x + 18, 145), fill=(14, 14, 34)); [d.point((x + 3 + j % 4 * 4, 145 - h + 5 + j // 4 * 7), fill=(250, 210, 120)) for j in range(20)]
    d.ellipse((150, 14, 196, 60), fill=(255, 120, 110)); o = im.load(); p = []
    for y in range(145):
        for x in range(256):
            k = min(1, x / 128) * min(1, (144 - y) / 65); k = k * k * (3 - 2 * k); p.append(tuple(int(v * k + 20 * (1 - k)) for v in o[x, y]))
    im.putdata(p); return im
ART = art()
def make(style, **k):
    h = Home(pages=(tuple(range(10)),) * 2, icons=False, a_back=1, a_pages=1, **k); h.cfg.style = style; C.c_int.in_dll(h.lib, 'text_language').value = 1; h.input.hour, h.input.minute, h.input.day = 21, 47, 22; h.input.battery, h.input.free_mb, h.input.total_mb = 87, 12900, 58368; at = 1
    h.sys = Over.sys_of(h) if hasattr(Over, 'sys_of') else None
    for e in range(h.names.count):
        n = h.names.list[e]; t, i, _ = APPS[n.page * 10 + n.slot]; n.id = i.encode(); n.len = len(t); n.text[:len(t)] = [ord(c) for c in t]
        b = icon(n.page * 10 + n.slot).encode() + b'\0'; C.memmove(C.addressof(h.names) + Names.paths.offset + at, b, len(b)); n.path = at; at += len(b)
    return h
class Card(C.Structure): _fields_ = [('state', C.c_int), ('id', C.c_char * 10), ('art', C.c_bool), ('info', Info), ('has_art', C.c_bool), ('px', C.c_uint16 * (256 * 145)), ('back', C.c_uint8 * 3)]
def go(h, frames):
    c = Card.in_dll(h.lib, 'card')
    for _ in range(frames):
        h.run(1)
        if c.state == 1: c.info = Info(c.id, b'1.02', b'2013', 'Corse  -  Sector K'.encode(), TEXT.encode()); c.has_art = c.art; c.state = 2
    return h
def shot(h, name, only=None):
    im = Image.new('RGBA', (960 * K, 544 * K)); d = ImageDraw.Draw(im)
    for y in range(544 * K): t = y / (544 * K); d.line((0, y, 960 * K, y), fill=(int(14 + 18 * t), int(20 + 40 * t), int(44 + 62 * t), 255))
    fade = {}
    def draw(w, x, y, s, a):
        nonlocal im
        a *= h.lib.h_get(w, 3)
        if a < .02: return
        i = h.lib.h_id(w); x += h.lib.h_get(w, 0) * s; y += h.lib.h_get(w, 1) * s; s *= h.lib.h_get(w, 2); W, H = h.lib.h_get(w, 4) * s, h.lib.h_get(w, 12) * s; X, Y = (480 + x) * K, (272 - y) * K; col = [h.lib.h_get(w, 6 + q) for q in range(3)]; buf = (C.c_uint16 * 200)(); n = h.lib.h_text(w, buf)
        if n:
            t = ''.join(map(chr, buf[:n])); st = h.lib.h_style(w); size = {0x19CBEC9C: 17.4, 0x6CD0050B: 38}.get(st, 23) * s; ink = tuple(int(255 * c) for c in col) + (int(255 * a),); lay = Image.new('RGBA', im.size); q = ImageDraw.Draw(lay)
            if st == 0x19CBEC9C: q.text((X - W * K / 2 + 20 * s * K, Y), t, font=font(size), fill=ink, anchor='lm')
            else: q.text((X, Y + {0xDA7DB816: 17, 0x5628B4F8: 21}.get(st, 0) * s * K), t, font=font(size), fill=ink, anchor='mm') # Sony's centred styles, as on the console
            box = Image.new('L', im.size); ImageDraw.Draw(box).rectangle((0, Y - H * K / 2, im.width, Y + H * K / 2), fill=255); lay.putalpha(Image.composite(lay.getchannel('A'), Image.new('L', im.size), box)) # and what is out of the box is cut
            im = Image.alpha_composite(im, lay)
        elif W > 1 and H > 1 and i & 0xFFFFFF00 == 0x524C4900 or i & 0xFFFFF000 == 0x524C4000 and W > 1 and h.lib.h_id(w) not in LAYERS:
            pic = h.lib.h_pic(w); wide = h.lib.h_wide(w)
            if wide:
                pw, ph = wide >> 16, wide & 0xFFFF; px = (C.c_uint16 * (pw * ph)).from_address(h.lib.h_px(w)); t = Image.new('RGB', (pw, ph)); t.putdata([((v & 31) << 3, (v >> 5 & 63) << 2, (v >> 11) << 3) for v in px]); t = (ART if pw == 256 else t).convert('RGBA')
            elif pic: raw = C.string_at(pic, 12000); side, pal, pts = unpng(raw[:raw.index(b'IEND') + 8]); t = Image.new('RGBA', (len(pts[0]), len(pts))); t.putdata([pal[v] for l in pts for v in l])
            else: t = Image.new('RGBA', (2, 2), (255, 255, 255, 255))
            t = t.resize((max(1, round(W * K)), max(1, round(H * K))), Image.BICUBIC); r, g, b, al = t.split(); f = lambda c: (lambda v: int(v * c)); t = Image.merge('RGBA', (r.point(f(col[0])), g.point(f(col[1])), b.point(f(col[2])), al.point(f(a)))); lay = Image.new('RGBA', im.size); lay.paste(t, (round(X - W * K / 2), round(Y - H * K / 2))); im = Image.alpha_composite(im, lay)
        for k in range(int(h.lib.h_get(w, 5))): draw(h.lib.h_kid(w, k), x, y, s, a)
    for k in range(int(h.lib.h_get(h.holder, 5))):
        w = h.lib.h_kid(h.holder, k)
        if h.lib.h_id(w) in LAYERS: draw(w, 0, -16, 1, 1)
    q = ImageDraw.Draw(im); q.rectangle((0, 0, 960 * K, 32 * K), fill=(6, 8, 14, 255)); q.text((880 * K, 6 * K), '21:47', font=font(16), fill='white')
    for k in range(int(h.lib.h_get(h.root, 5))):
        w = h.lib.h_kid(h.root, k)
        if h.lib.h_id(w) in LAYERS: draw(w, 0, 0, 1, 1)
    im.convert('RGB').resize((960, 544), Image.LANCZOS).save(f'{OUT}/{name}.png'); return im
LAYERS = {0x524C4130 + k for k in range(1, 13)}
if __name__ == '__main__':
    want = sys.argv[2:]; on = lambda n: not want or n in want
    B = b'main=0\npage=dashboard\nwidget=0,0,bigclock\nwidget=5,0,battery\napp=0,1,PCSE00001\napp=1,1,PCSB00003\nwidget=3,1,storage\napp=0,2,NPXS10015\napp=1,2,NPXS10009\napp=2,2,VITASHELL\napp=3,2,PCSG00005\napp=4,2,HOME00001\napp=5,2,NPXS10003\npage=drawer\n\0'
    def android(**k): h = make(2, **k); C.memmove(C.addressof(C.c_char.in_dll(h.lib, 'board_text')), B, len(B)); return go(h, 160)
    if on('android'): shot(android(), 'android')
    if on('android-drawer'): h = android(); h.press(3); [h.press(3) for _ in range(7)]; shot(go(h, 120), 'android-drawer')
    if on('vitaflix'): h = go(make(3), 200); h.press(3); shot(go(h, 160), 'vitaflix')
    if on('vitaflix-rows'): h = go(make(3), 200); h.press(1); h.press(3); h.press(3); shot(go(h, 160), 'vitaflix-rows')
    if on('bbn'): shot(go(make(4), 220), 'bbn')
    if on('bbn-channel'): h = go(make(4), 200); h.input.ok = True; h.run(1); h.input.ok = False; go(h, 60); h.press(3); h.press(3); shot(go(h, 160), 'bbn-channel')
    if on('osd'): shot(go(make(7), 200), 'osd')
    if on('osd-browser'): h = go(make(7), 200); h.input.ok = True; h.run(1); h.input.ok = False; go(h, 60); h.press(3); shot(go(h, 90), 'osd-browser')
    if on('osd-memory'):
        h = go(make(7), 200)
        for _ in range(2): h.input.ok = True; h.run(1); h.input.ok = False; go(h, 60)
        h.press(3); h.press(3); shot(go(h, 200), 'osd-memory')
    if on('starts'):
        for style, n in ((2, 'android'), (3, 'vitaflix'), (4, 'bbn'), (7, 'osd')):
            h = make(style); h.cfg.intro = 1; parts = []
            for k in range(240):
                h.run(1); h.lib.intro_frame(C.byref(h.cfg), C.byref(h.input), True)
                if k in (40, 75, 150): shot(h, f'start-{n}-{k}')
    from test_rtlivearea import SysState
    def over(news=False, tall=False, keys=()):
        h = make(2); C.memmove(C.addressof(C.c_char.in_dll(h.lib, 'board_text')), B, len(B)); c = h.cfg; c.shade = c.glass = c.music = c.launch = c.power = c.day = c.news = 1; c.q1, c.q2, c.q3, c.q4 = 1, 2, 3, 4
        for i, a in enumerate(('PCSE00001', 'PCSB00003', 'VITASHELL', 'PCSG00005', 'HOME00001')): c.app[i].value = a.encode()
        y = SysState.in_dll(h.lib, 'sys'); y.bright, y.volume, y.battery, y.track, y.playing, y.title, y.artist, y.ip, y.awake = 62, 14, 87, True, True, 'Notte al neon'.encode(), b'Sector K', b'192.168.1.24', True
        go(h, 150); h.run(2, 1); h.run(1, 1 | (0x10 if news else 0x40)); go(h, 60)
        if tall: h.run(1, 0x1000); go(h, 120)
        for k in keys: h.input.dir = k; h.run(3, (0x10, 0x40, 0x80, 0x20)[k]); h.input.dir = -1; h.run(16)
        return h
    if on('panel'): shot(over(), 'panel')
    if on('panel-tall'): shot(over(tall=True, keys=(1, 1, 1, 3)), 'panel-tall')
    if on('discover'):
        h = over(news=True); q = News.in_dll(h.lib, 'news_ready'); w = C.c_int.in_dll(h.lib, 'news_gen')
        for i, (a, b) in enumerate((('Un titolo di esempio: la Vita ha una pagina di notizie', 'BiteYourConsole'), ('Secondo titolo, dalla fonte che preferisci', 'AnimeClick'), ('Terza notizia, con un titolo lungo che arriva quasi fino in fondo alla riga', 'PSX-Place'), ('Quarta notizia', 'ANSA'), ('Quinta notizia', 'Wololo'))):
            q.a[i].title = a.encode(); q.a[i].source = b.encode(); q.a[i].text = 'Qui sotto si legge il riassunto della notizia scelta, su quattro righe al massimo. Con X si apre nel browser della Vita.'.encode(); q.a[i].when = h.lib.minutes_of(2026, 12, 22, 20 - 3 * i, 47)
        q.count = 5; h.input.month = 12; w.value += 1; go(h, 20); shot(h, 'discover')
    if on('discover-empty'): h = over(news=True); C.c_int.in_dll(h.lib, 'news_state').value = 3; go(h, 20); shot(h, 'discover-empty')
