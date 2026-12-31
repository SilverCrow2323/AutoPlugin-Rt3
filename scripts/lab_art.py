#!/usr/bin/env python3
"""The plates of Full Potential's first page: python3 scripts/lab_art.py. The colours of each thing are drawn by the app."""
import os
from PIL import Image, ImageDraw
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'AUTOPLUG2/imgs/lab/')
Z = 4


def plate(name, w, h, skew, left, right, shine):
    grad = Image.new('RGBA', (w, 1))
    for x in range(w):
        grad.putpixel((x, 0), tuple(round(a + (b - a) * x / w) for a, b in zip(left, right)))
    mask = Image.new('L', (w * Z, h * Z))
    ImageDraw.Draw(mask).polygon([(skew * Z, 0), (w * Z - 1, 0), ((w - skew) * Z - 1, h * Z - 1), (0, h * Z - 1)], fill=255)
    mask = mask.resize((w, h), Image.LANCZOS)
    body = grad.resize((w, h))
    d = Image.new('RGBA', (w, h))
    ImageDraw.Draw(d).rectangle((0, 0, w, h // 3), fill=(255, 255, 255, shine))
    body.alpha_composite(d)
    body.putalpha(Image.composite(body.getchannel('A'), Image.new('L', (w, h)), mask))
    body.quantize(128, method=Image.Quantize.FASTOCTREE).save(OUT + name)


plate('info.png', 468, 256, 24, (10, 10, 44, 225), (24, 8, 40, 205), 8)
plate('tile.png', 150, 104, 16, (12, 14, 54, 225), (26, 8, 44, 225), 10)
plate('tile_on.png', 150, 104, 16, (34, 30, 84, 250), (56, 22, 70, 250), 22)
plate('slot.png', 150, 104, 16, (8, 8, 30, 150), (12, 6, 26, 130), 5)
