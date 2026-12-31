#!/usr/bin/env python3
"""A ranch at sunset and a horse at a gallop, eight pictures in a loop: python3 scripts/ranch_art.py   (pip install cairosvg pillow)
Writes AUTOPLUG2/imgs/lab/ranch.png, fence.png, gallop.png. Everything is drawn here, nothing comes from elsewhere."""
import io, math, pathlib, random
import cairosvg
from PIL import Image
OUT = pathlib.Path(__file__).resolve().parent.parent / "AUTOPLUG2/imgs/lab"
def draw(svg, w, h): return Image.open(io.BytesIO(cairosvg.svg2png(bytestring=svg.encode(), output_width=w * 2, output_height=h * 2))).convert("RGBA").resize((w, h), Image.LANCZOS)
def smooth(p, closed=True):
    n = len(p); d = f"M{p[0][0]:.1f} {p[0][1]:.1f}"
    for i in range(n if closed else n - 1):
        a, b, c, e = p[(i - 1) % n], p[i], p[(i + 1) % n], p[(i + 2) % n]
        d += f"C{b[0]+(c[0]-a[0])/6:.1f} {b[1]+(c[1]-a[1])/6:.1f} {c[0]-(e[0]-b[0])/6:.1f} {c[1]-(e[1]-b[1])/6:.1f} {c[0]:.1f} {c[1]:.1f}"
    return d + ("Z" if closed else "")
WHITE, FAR, MANE = "#f2f6ff", "#b9c0dc", "#ff35c8"
def limb(root, up, low, a, k, r, tint, front):
    """Two bones and a hoof, as one outline that gets thinner. a: the upper one from the vertical, k: the bend"""
    a, b = math.radians(a), math.radians(a - k if front else a + k)
    if front: b = math.radians(math.degrees(a) - k)
    knee = (root[0] + up * math.sin(a), root[1] + up * math.cos(a)); foot = (knee[0] + low * math.sin(b), knee[1] + low * math.cos(b))
    def side(p, ang, w): return (p[0] + w * math.cos(ang), p[1] - w * math.sin(ang)), (p[0] - w * math.cos(ang), p[1] + w * math.sin(ang))
    m = (a + b) / 2
    r1, l1 = side(root, a, r); r2, l2 = side(knee, m, r * .42); r3, l3 = side(foot, b, r * .27)
    toe = (foot[0] + 11 * math.sin(b) + 7 * math.cos(b), foot[1] + 11 * math.cos(b) - 7 * math.sin(b)); heel = (foot[0] + 11 * math.sin(b) - 7 * math.cos(b), foot[1] + 11 * math.cos(b) + 7 * math.sin(b))
    hoof = f'<path d="M{r3[0]:.1f} {r3[1]:.1f}L{toe[0]:.1f} {toe[1]:.1f}L{heel[0]:.1f} {heel[1]:.1f}L{l3[0]:.1f} {l3[1]:.1f}Z" fill="{tint}"/>'
    q = lambda p, c, s: f"Q{c[0]:.1f} {c[1]:.1f} {s[0]:.1f} {s[1]:.1f}"
    mid = lambda p, s, t: (p[0] * (1 - t) + s[0] * t, p[1] * (1 - t) + s[1] * t)
    d = f"M{r1[0]:.1f} {r1[1]:.1f}L{r2[0]:.1f} {r2[1]:.1f}L{r3[0]:.1f} {r3[1]:.1f}L{l3[0]:.1f} {l3[1]:.1f}L{l2[0]:.1f} {l2[1]:.1f}L{l1[0]:.1f} {l1[1]:.1f}Z"
    return f'<path d="{d}" fill="{tint}" stroke="{tint}" stroke-width="4" stroke-linejoin="round"/>' + hoof
def leg(t, root, front, tint):
    c = math.cos(t); swing = max(0, -math.sin(t))                 # forward while it is in the air
    if front: return limb(root, 46, 50, 8 + 44 * c, 10 + 78 * swing, 17, tint, True)
    return limb(root, 50, 52, 2 + 40 * c, -(18 + 58 * swing), 23, tint, True) if False else limb(root, 50, 52, 6 + 40 * c, 22 + 52 * swing, 23, tint, True)
def horse(i, n=8):
    t = 2 * math.pi * i / n; bob = 7 * math.sin(t + .6); pitch = 4.5 * math.sin(t)
    hip, sho = (112, 128), (206, 128)
    far = leg(t + .55, (hip[0] + 8, hip[1] + 6), False, FAR) + leg(t + math.pi * .95 + .5, (sho[0] + 6, sho[1] + 8), True, FAR)
    near = leg(t, hip, False, WHITE) + leg(t + math.pi * .95, sho, True, WHITE)
    nod = 5 * math.sin(t + .4)
    trunk = smooth([(84, 116), (92, 94), (120, 86), (156, 93), (192, 88), (212, 74), (226, 104), (224, 134), (204, 152), (166, 150), (134, 144), (104, 150), (88, 138)])
    neck = [(186, 96), (206, 64), (232, 36 + nod), (246, 24 + nod), (250, 10 + nod), (257, 22 + nod), (270, 30 + nod), (290, 50 + nod), (296, 60 + nod), (289, 70 + nod), (276, 67 + nod), (262, 63 + nod), (252, 66 + nod), (240, 88), (226, 124), (200, 130)]
    mane = [(250, 14 + nod), (240, 12 + nod), (232, 20 + nod - 5 * math.sin(t)), (220, 22 + nod), (212, 36 - 6 * math.sin(t + 1)), (198, 40), (194, 56 - 5 * math.sin(t + 2)), (180, 62), (182, 78), (176, 90), (192, 94), (208, 66), (234, 38 + nod)]
    w = 9 * math.sin(t + 2)
    tail = [(90, 98), (72, 86 + w * .4), (44, 88 + w), (22, 102 + w * 1.4), (4, 98 + w * 1.8), (18, 116 + w * 1.4), (8, 126 + w * 1.2), (40, 118 + w), (64, 112 + w * .4), (88, 118)]
    s = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="-6 -14 316 272"><g transform="translate(0 {8 - bob:.1f}) rotate({pitch:.1f} 160 120)">{far}'
    s += f'<path d="{smooth(tail)}" fill="{WHITE}"/><path d="{trunk}" fill="{WHITE}"/><path d="{smooth(neck)}" fill="{WHITE}"/>{near}<path d="{smooth(mane)}" fill="{MANE}"/><circle cx="266" cy="{42 + nod:.1f}" r="3.4" fill="#1a1230"/></g></svg>'
    return draw(s, 237, 204)
def ranch():
    r = random.Random(7); s = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 960 544"><defs><linearGradient id="k" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#1c1040"/><stop offset=".45" stop-color="#7a2560"/><stop offset=".75" stop-color="#ff7a3d"/><stop offset="1" stop-color="#ffd27a"/></linearGradient><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#6b4a2a"/><stop offset="1" stop-color="#24150f"/></linearGradient></defs>'
    s += '<rect width="960" height="380" fill="url(#k)"/>'
    for _ in range(46): x, y = r.randrange(960), r.randrange(130); s += f'<circle cx="{x}" cy="{y}" r="{r.choice((.8, 1.1, 1.6))}" fill="#ffe9d0" opacity="{r.uniform(.3, .9):.2f}"/>'
    s += '<circle cx="640" cy="300" r="74" fill="#fff0b8" opacity=".25"/><circle cx="640" cy="300" r="54" fill="#fff3c8"/>'
    for y, x, w in ((176, 90, 190), (206, 330, 130), (160, 700, 210), (226, 780, 120)): s += f'<path d="M{x} {y}q{w*.25} -16 {w*.5} -4t{w*.5} 4z" fill="#ffb27a" opacity=".5"/>'
    s += '<path d="M0 330L70 262L120 290L190 226L262 292L330 254L420 318L520 280L600 322L700 268L770 300L850 240L960 316V400H0Z" fill="#5a2352"/>'
    s += '<path d="M0 352Q160 308 330 344T640 340T960 330V420H0Z" fill="#3a1c3c"/>'
    # the barn, the silo, the mill
    s += '<g><path d="M150 372V292L206 254L262 292V372Z" fill="#a3302f"/><path d="M140 298L206 250L272 298L264 304L206 262L148 304Z" fill="#f4e6d2"/><path d="M182 372V322H230V372Z" fill="#5c1618"/><path d="M182 322L230 372M230 322L182 372M182 322H230V372H182Z" stroke="#f4e6d2" stroke-width="3.4" fill="none"/><path d="M196 284H216V304H196Z" fill="#ffd27a"/><path d="M280 372V286A20 20 0 0 1 320 286V372Z" fill="#8d8aa6"/><path d="M280 306H320M280 330H320M280 352H320" stroke="#6a678a" stroke-width="2.4"/></g>'
    s += '<path d="M806 372L822 244L838 372M811 334H833M815 300H829" stroke="#1f1028" stroke-width="4" fill="none"/>'
    for a in range(0, 360, 30): s += f'<path d="M822 244L{822+36*math.cos(math.radians(a-7)):.1f} {244+36*math.sin(math.radians(a-7)):.1f}L{822+36*math.cos(math.radians(a+7)):.1f} {244+36*math.sin(math.radians(a+7)):.1f}Z" fill="#1f1028"/>'
    s += '<path d="M0 366Q240 352 480 364T960 360V544H0Z" fill="url(#g)"/>'
    for _ in range(170):
        x, y = r.randrange(960), r.randrange(376, 540); h = 3 + (y - 370) / 12
        s += f'<path d="M{x} {y}l{-h*.4:.1f} {-h:.1f}M{x} {y}l{h*.3:.1f} {-h*1.2:.1f}" stroke="{r.choice(("#8a6a34", "#a57f3e", "#5a3f22"))}" stroke-width="1.6"/>'
    return draw(s + '</svg>', 960, 544)
def fence():
    s = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 160 96">'
    for y in (22, 52): s += f'<path d="M0 {y}H160V{y+12}H0Z" fill="#4a2a1c"/><path d="M0 {y}H160V{y+3}H0Z" fill="#8a5432"/>'
    s += '<path d="M68 96V10L80 2L92 10V96Z" fill="#5a3422"/><path d="M68 96V10L80 2V96Z" fill="#7a482c"/><circle cx="80" cy="28" r="2.6" fill="#1f1028"/><circle cx="80" cy="58" r="2.6" fill="#1f1028"/>'
    return draw(s + '</svg>', 160, 96)
def save(im, name, n): im.quantize(n, method=Image.Quantize.FASTOCTREE).convert("RGBA").save(OUT / name, optimize=True); print(name, im.size, (OUT / name).stat().st_size)
if __name__ == "__main__":
    ranch().convert("RGB").quantize(160, dither=0).save(OUT / "ranch.png", optimize=True)
    save(fence(), "fence.png", 48)
    sheet = Image.new("RGBA", (237 * 4, 204 * 2))
    for i in range(8): sheet.paste(horse(i), (i % 4 * 237, i // 4 * 204))
    save(sheet, "gallop.png", 48)
