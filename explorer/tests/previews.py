"""Draws the pages as the emulated run leaves them: previews.py FOLDER OUT.png   (needs unicorn, pillow)
A drawing made on a PC to check places and lengths, not a photo of the console: buttons and letters are Sony's there."""
import os, sys, tempfile
from PIL import Image, ImageDraw, ImageFont
import run_arm as A
sys.path.insert(0, A.H + '/../resource'); import build
F = next(f for f in ('/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf', '/usr/share/fonts/truetype/liberation/LiberationSans%s.ttf') if os.path.exists(f % ''  if 'Deja' in f else f % '-Regular'))
font = lambda size, bold: ImageFont.truetype(F % (('-Bold' if bold else '') if 'Deja' in F else ('-Bold' if bold else '-Regular')), round(size * 1.12))
def styles(xml): return {s.get('id'): s for s in xml.find('styletable')}
def draw(m, page, img, icons):
    st = styles(m.xml); byid = {}
    for e in m.xml.iter():
        if e.get('id'): byid[A.ident(e.get('id'))] = e
    def text(d, w, e, box):
        o = st.get(e.get('style')); o = o.find('textobj') if o is not None else None
        if not w.text or o is None: return
        f = font(float(o.get('font_size')), o.get('bold')); col = tuple(int(float(c) * 255) for c in (o.get('font_color') or '1,1,1,1').split(','))[:3]; x0, y0, x1, y1 = box; lines = []
        for part in w.text.split('\n'):
            cur = ''
            for word in part.split(' '):
                if o.get('word_wrap') and d.textlength(cur + word, f) > x1 - x0: lines.append(cur); cur = ''
                cur += word + ' '
            lines.append(cur.rstrip())
        h = f.size * 1.25; y = (y0 + y1) / 2 - h * len(lines) / 2
        for l in lines:
            while d.textlength(l, f) > x1 - x0 and len(l) > 2: l = l[:-2] + '…'
            L = d.textlength(l, f); d.text((x0 + (12 if e.tag == 'button' else 0) if o.get('align_x') == '0' else (x0 + x1 - L) / 2, y), l, col, f); y += h
    def go(w, cx, cy, cw, ch, alpha, clip=None):
        nonlocal img
        if not w.visible: return
        e = byid.get(w.id) if w.id in byid else None; e = w.x if hasattr(w, 'x') else e; hint = e.find('layout_hint') if e is not None else None; num = lambda k, n: [float(v) for v in hint.get(k).split(',')] if hint is not None and hint.get(k) else [0.0] * n
        size = list(w.size or num('size', 2)); pos = list(w.pos or num('pos', 2)); an, al = num('anchor', 2), num('align', 2); px, py = cx, cy
        if w.tag == 'scene': size, pos = [960, 544], [0, 0]
        if w.tag == 'corner_button': size = [90, 90]; pos = [-435 if 'left' in e.get('style') else 435, -227]
        px += {0: 0, 1: -cw / 2, 2: cw / 2}[int(an[0])] + pos[0]; py += pos[1]; px += {0: 0, 1: size[0] / 2, 2: -size[0] / 2}[int(al[0])]; py += size[1] / 2 if al[1] == 1 else 0
        box = (480 + px - size[0] / 2, 272 - py - size[1] / 2, 480 + px + size[0] / 2, 272 - py + size[1] / 2); d = ImageDraw.Draw(img, 'RGBA'); sty = e.get('style') if e is not None else ''
        if w.tag == 'plane' and size[0] and size[1]:
            if e.get('texture') == 'tex_back': img.paste(icons['back'].resize((960, 544)), (0, 0))
            elif sty in st and st[sty].get('color'): d.rounded_rectangle(box, min(8, size[1] / 2), fill=tuple(int(float(c) * 255) for c in st[sty].get('color').split(',')))
            elif 'ruled' in (e.get('texture') or ''): d.rectangle(box, fill=(255, 255, 255, 60))
        if w.tag == 'image_button': d.rounded_rectangle((box[0], box[1] + 3, box[2], box[3] - 3), 10, fill=(255, 255, 255, 70 if getattr(w, 'lit', 0) else 26), outline=(140, 205, 255, 255) if getattr(w, 'lit', 0) else None, width=3); k = icons.get(getattr(w, 'icon', 0)); k and img.paste(k, (int(box[0]) + 32, int(box[1]) + 8), k)
        if w.tag == 'button' and sty and sty.startswith('style_button'): d.rounded_rectangle((box[0] + 2, box[1] + 2, box[2] - 2, box[3] - 2), 8, fill=(255, 255, 255, 34))
        if w.tag == 'corner_button': c = 0 if 'left' in sty else 960; d.ellipse((c - 78, 544 - 78, c + 78, 544 + 78), fill=(230, 240, 250, 210)); d.text((c + (22 if c == 0 else -48), 502), '↩' if c == 0 else '···', (20, 40, 70), font(24, 1))
        if w.tag in ('text', 'button'): text(d, w, e, box)
        y = 0
        for k in w.kids:
            if w.tag == 'list_view': # a row under the other, from its own top
                h = 80 if k.kids and k.kids[0].tag == 'image_button' else 30; go(k, px, py + size[1] / 2 - h / 2 - y, 960, h, alpha); y += h
            else: go(k, px, py, *size, alpha)
    go(page, 0, 0, 960, 544, 255); return img
def main(d, out):
    root = tempfile.mkdtemp(); t = tempfile.mkdtemp(); build.make(t); icons = {A.ident('tex_' + n[:-4]): Image.open(f'{t}/{n}').convert('RGBA') for n in os.listdir(t)}; icons['back'] = Image.open(t + '/back.png').convert('RGB'); p = lambda x: os.path.join(root, x)
    for x in ('ux0/data/retroarch', 'ux0/data/Tai backup', 'ur0/tai', 'uma0', 'grw0', 'ux0/picture'): os.makedirs(p(x))
    for n, s in (('note.txt', 900), ('copertina.png', 240000), ('PKGj.vpk', 3400000), ('vitashell.skprx', 21000), ('musica.mp3', 5200000)): open(p('ux0/data/' + n), 'wb').write(b'uno due tre\n' * (s // 12))
    m = A.Pages(d, root); shots = []; build_ = m.build
    def tagged(x, parent): w = A.W(m, x.tag, A.ident(x.get('id')) if x.get('id') else 0, parent); w.x = x; [tagged(k, w) for k in x if not k.tag.endswith('hint')]; return w
    m.build = tagged
    def shot(lit=None):
        i = Image.new('RGB', (960, 544)); f = m.scene('page_files')
        if lit: m.row(lit).kids[0].lit = 1
        for s in m.pages.values(): i = draw(m, s, i, icons)
        shots.append(i)
    m.call(m.open, m.z(''), 5, 0); m.settle(); shot('Memory card'); m.tap('Dati degli homebrew'); m.focus('note.txt'); m.press('page_files', 'files_square'); shot('note.txt'); m.press('page_files', 'files_square'); m.options('PKGj.vpk'); shot('PKGj.vpk'); m.pick('Elimina'); shot()
    big = Image.new('RGB', (960 * 2 + 12, 544 * 2 + 12), (3, 6, 12)); [big.paste(s, ((i % 2) * 972, (i // 2) * 556)) for i, s in enumerate(shots)]; big.save(out)
main(*sys.argv[1:3])
