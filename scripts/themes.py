#!/usr/bin/env python3
"""Draws the looks added in 3.4.1: python3 scripts/themes.py   (pip install numpy pillow)
Backgrounds are drawn here. The other pictures are those of the look "rt" with its three colours changed."""
import math
import pathlib
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

IMGS = pathlib.Path(__file__).resolve().parent.parent / "AUTOPLUG2/imgs"
OLD = ((0, 255, 204), (255, 60, 200))
# id: first colour, second colour; the same as in ui.themes
LOOKS = {"neon": ((255, 96, 196), (84, 224, 255)), "phosphor": ((124, 255, 132), (214, 255, 120)), "wires": ((255, 142, 112), (150, 196, 255)),
         "wave": ((150, 200, 255), (196, 160, 255)), "sakura": ((255, 168, 204), (255, 220, 150))}
W, H, S = 960, 544, 2


def recolour(im, a, b):
    """Every pixel is so much of the first colour, so much of the second and so much white: the first two are changed"""
    p = np.asarray(im.convert("RGBA")).astype(float)
    old = np.array([OLD[0], OLD[1], (255, 255, 255)], float).T
    new = np.array([a, b, (255, 255, 255)], float).T
    p[..., :3] = np.clip(p[..., :3] @ (new @ np.linalg.inv(old)).T, 0, 255)
    return Image.fromarray(p.astype("uint8"), "RGBA")


def gradient(*stops):
    """stops: (from 0 to 1, colour), from the top down"""
    y = np.linspace(0, 1, H * S)
    c = np.stack([np.interp(y, [s[0] for s in stops], [s[1][i] for s in stops]) for i in range(3)], -1)
    return Image.fromarray(np.repeat(c[:, None], W * S, 1).astype("uint8"), "RGB").convert("RGBA")


def layer(im, paint, blur=0):
    top = Image.new("RGBA", im.size)
    paint(ImageDraw.Draw(top))
    if blur:
        top = top.filter(ImageFilter.GaussianBlur(blur * S))
    im.alpha_composite(top)


def glow(im, x, y, r, c, strength):
    yy, xx = np.mgrid[0:H * S, 0:W * S]
    d = np.clip(1 - np.hypot(xx - x * S, yy - y * S) / (r * S), 0, 1) ** 2 * strength
    top = np.zeros((H * S, W * S, 4), "uint8")
    top[..., :3], top[..., 3] = c, d * 255
    im.alpha_composite(Image.fromarray(top, "RGBA"))


def box(*v):
    return [n * S for n in v]


def neon(r):
    """A city in the rain"""
    im = gradient((0, (10, 6, 28)), (.6, (34, 12, 58)), (1, (12, 6, 26)))
    glow(im, 480, 400, 520, (255, 70, 170), .30)
    glow(im, 130, 330, 260, (60, 200, 255), .16)
    for depth, (low, high, dark, lit) in enumerate(((150, 300, (30, 14, 56), 60), (90, 230, (20, 9, 42), 105), (40, 140, (10, 5, 24), 150))):
        def city(d):
            x = -20
            while x < W:
                w, h = r.randint(34, 86), r.randint(low, high)
                top = 500 - h
                d.rectangle(box(x, top, x + w, H), fill=dark + (255,))
                if r.random() < .4:
                    d.line(box(x + w / 2, top, x + w / 2, top - r.randint(12, 40)), fill=dark + (255,), width=2 * S)
                for wy in range(top + 8, 520, 11):
                    for wx in range(x + 6, x + w - 6, 9):
                        if r.random() < .16:
                            d.rectangle(box(wx, wy, wx + 3, wy + 4), fill=r.choice(((255, 150, 210), (110, 220, 255), (255, 206, 130))) + (lit,))
                if depth and r.random() < .35:  # a sign that hangs from the wall
                    c, sy = r.choice(((255, 80, 190), (80, 220, 255))), top + 16
                    d.rectangle(box(x + w - 9, sy, x + w - 2, sy + r.randint(34, 64)), fill=c + (120,), outline=c + (220,), width=S)
                x += w + r.randint(-4, 10)
        layer(im, city)
        glow(im, 480, 520, 620, (90, 20, 90), .16)

    def rain(d):
        for _ in range(260):
            x, y, n = r.randint(0, W + 60), r.randint(-30, H), r.randint(10, 34)
            d.line(box(x, y, x - n * .22, y + n), fill=(170, 190, 255, r.randint(14, 46)), width=S)
    layer(im, rain)
    return im


def phosphor(r):
    """An old green screen, with a memory dump that fades"""
    im = gradient((0, (3, 12, 6)), (.5, (6, 24, 12)), (1, (2, 9, 5)))
    glow(im, 480, 250, 620, (30, 130, 60), .30)

    def dump(d):
        # letters as small blocks, five dots by three
        for row in range(0, H, 13):
            bright = r.randint(18, 58)
            for col in range(0, W, 10):
                if col % 90 < 72 and r.random() < .72:
                    n = r.getrandbits(15)
                    for b in range(15):
                        if n >> b & 1:
                            x, y = col + b % 3 * 2, row + b // 3 * 2
                            d.rectangle(box(x, y, x + 1, y + 1), fill=(90, 255, 120, bright))
    layer(im, dump)

    def trace(d):
        pts = [(x * S, (430 + 34 * math.sin(x / 47) * math.sin(x / 190) + (r.random() - .5) * 3) * S) for x in range(0, W + 4, 4)]
        d.line(pts, fill=(130, 255, 140, 120), width=2 * S)
    layer(im, trace, 3)
    layer(im, trace)
    r.seed(5)
    layer(im, lambda d: [d.line(box(0, y, W, y), fill=(0, 0, 0, 70), width=S) for y in range(0, H, 3)])
    return im


def wires(r):
    """Poles and cables at the end of the day"""
    im = gradient((0, (24, 16, 40)), (.45, (70, 30, 54)), (.8, (120, 52, 48)), (1, (60, 26, 34)))
    glow(im, 700, 420, 420, (255, 150, 90), .42)

    def far(d):
        x = -10
        while x < W:
            w, h = r.randint(40, 110), r.randint(18, 60)
            y = 500 - h
            d.polygon(box(x, H, x, y, x + w / 2, y - r.randint(6, 18), x + w, y, x + w, H), fill=(40, 18, 34, 255))
            if r.random() < .5:
                d.rectangle(box(x + w * .3, y + 10, x + w * .3 + 6, y + 17), fill=(255, 190, 120, 150))
            x += w - 6
    layer(im, far)
    ink = (14, 9, 20, 255)
    poles = [(-60, 60, 1.25), (250, 150, 1.0), (520, 220, .78), (735, 272, .6), (900, 310, .46), (1030, 340, .36)]

    def lines(d):
        for x, y, k in poles:
            d.line(box(x, y, x, H), fill=ink, width=round(9 * k * S))
            for n, arm in ((0, 70), (1, 56), (2, 40)):
                ay = y + (18 + n * 26) * k
                d.line(box(x - arm * k, ay, x + arm * k, ay), fill=ink, width=max(S, round(5 * k * S)))
                for side in (-1, -.5, .5, 1):
                    d.line(box(x + side * arm * k, ay, x + side * arm * k, ay - 9 * k), fill=ink, width=max(S, round(4 * k * S)))
            d.rectangle(box(x + 5 * k, y + 100 * k, x + 30 * k, y + 146 * k), fill=ink)
        for (x0, y0, k0), (x1, y1, k1) in zip(poles, poles[1:]):
            for n, arm in ((0, 70), (1, 56), (2, 40)):
                for side in (-1, -.5, .5, 1):
                    a = (x0 + side * arm * k0, y0 + (9 + n * 26) * k0)
                    b = (x1 + side * arm * k1, y1 + (9 + n * 26) * k1)
                    sag = (16 + 14 * n) * (k0 + k1) / 2
                    d.line([((a[0] + (b[0] - a[0]) * t / 24) * S, (a[1] + (b[1] - a[1]) * t / 24 + sag * 4 * (t / 24) * (1 - t / 24)) * S) for t in range(25)],
                           fill=ink[:3] + (210,), width=max(2, round(1.6 * (k0 + k1) / 2 * S)))
    layer(im, lines)
    return im


def wave(r):
    """Ribbons of light over the night"""
    im = gradient((0, (6, 12, 40)), (.55, (18, 34, 92)), (1, (40, 26, 96)))
    glow(im, 780, 90, 460, (90, 130, 255), .28)
    for n in range(7):
        base, tall, slow, turn = 300 + n * 17, 62 - n * 5, 210 + n * 24, n * .55

        def up(x):
            return base + tall * math.sin(x / slow + turn) + 20 * math.sin(x / 88 + turn * 2.1)
        xs = range(-8, W + 9, 8)
        edge = [(x * S, up(x) * S) for x in xs]
        under = [(x * S, (up(x) + 34 + 44 * abs(math.sin(x / 260 + n))) * S) for x in reversed(xs)]
        layer(im, lambda d: d.polygon(edge + under, fill=(120, 160, 255, 20)), 3)
        layer(im, lambda d: d.line(edge, fill=(206, 222, 255, 96 - n * 9), width=S + 1))
    layer(im, lambda d: [d.ellipse(box(x, y, x + q, y + q), fill=(220, 230, 255, r.randint(30, 130))) for x, y, q in ((r.randint(0, W), r.randint(0, 300), r.choice((1, 1, 2))) for _ in range(110))])
    return im


def sakura(r):
    """A branch in flower in front of the moon"""
    im = gradient((0, (22, 12, 36)), (.6, (54, 24, 62)), (1, (30, 14, 42)))
    glow(im, 730, 170, 330, (255, 214, 200), .34)
    layer(im, lambda d: d.ellipse(box(640, 80, 820, 260), fill=(255, 232, 214, 120)))
    layer(im, lambda d: [d.polygon(box(x, 544, x + w / 2, 544 - h, x + w, 544), fill=c) for x, w, h, c in
                         ((-120, 620, 170, (30, 14, 44, 255)), (260, 640, 120, (24, 11, 38, 255)), (560, 620, 190, (20, 9, 33, 255)))])
    tips = []

    def branch(d, x, y, a, n, w):
        for _ in range(n):
            a += (r.random() - .5) * .30
            x1, y1 = x + math.cos(a) * 13, y + math.sin(a) * 13
            d.line(box(x, y, x1, y1), fill=(16, 8, 22, 255), width=max(S, round(w * S)))
            x, y, w = x1, y1, w * .965
            if r.random() < .17 and w > 1.4:
                branch(d, x, y, a + r.choice((-1, 1)) * (.5 + r.random() * .5), n // 2, w * .62)
            if w < 5 and r.random() < .55:
                tips.append((x, y))
        tips.append((x, y))
    layer(im, lambda d: (branch(d, 980, 8, math.pi - .28, 46, 13), branch(d, 980, 120, math.pi - .05, 22, 8)))

    def flower(d, x, y, q, a, c, alpha):
        for k in range(5):
            t = a + k * math.tau / 5
            px, py = x + math.cos(t) * q * .62, y + math.sin(t) * q * .62
            d.ellipse(box(px - q * .5, py - q * .5, px + q * .5, py + q * .5), fill=c + (alpha,))
        d.ellipse(box(x - q * .2, y - q * .2, x + q * .2, y + q * .2), fill=(255, 226, 150, alpha))
    layer(im, lambda d: [flower(d, x + r.randint(-9, 9), y + r.randint(-9, 9), r.randint(5, 10), r.random() * 6, r.choice(((255, 176, 208), (255, 204, 224), (236, 140, 184))), r.randint(150, 235))
                         for x, y in tips for _ in range(2)])
    layer(im, lambda d: [d.ellipse(box(x, y, x + q, y + q * .6), fill=(255, 190, 214, r.randint(40, 120))) for x, y, q in ((r.randint(0, W), r.randint(40, H), r.randint(4, 8)) for _ in range(46))])
    return im


def main():
    for n, (look, (a, b)) in enumerate(LOOKS.items()):
        out = IMGS / "themes" / look
        out.mkdir(exist_ok=True)
        for f in ("icons", "word", "word_big", "holo", "holo_big", "puzzle", "dot"):
            recolour(Image.open(IMGS / f"themes/rt/{f}.png"), a, b).save(out / f"{f}.png", optimize=True)
        recolour(Image.open(IMGS / "tiles.png"), a, b).save(out / "tiles.png", optimize=True)
        im = globals()[look](random.Random(40 + n)).convert("RGB").resize((W, H), Image.LANCZOS)
        # the home page, and a quieter one for the pages with many words
        quiet = Image.blend(im.filter(ImageFilter.GaussianBlur(2.2)), Image.new("RGB", im.size, (7, 8, 16)), .52)
        for name, one, much in (("back1", im, .20), ("back2", quiet, 0)):
            one = Image.blend(one, Image.new("RGB", im.size, (6, 6, 14)), much)
            one.quantize(256, dither=Image.FLOYDSTEINBERG).save(out / f"{name}.png", optimize=True)


if __name__ == "__main__":
    main()
