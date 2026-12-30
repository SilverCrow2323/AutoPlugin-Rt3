"""Draws the titles, icons and SPDW Factory labels of this project: scripts/logo.py   (pip install cairosvg pillow)
Output: docs/logo (SVG and PNG, transparent), and in the app the bubble, the LiveArea and the icons of Rt:Newsletter."""
import io
import pathlib

import cairosvg
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "docs/logo"
WHITE, BLACK, INK = "#ffffff", "#000000", "#0a0f1c"
MINT, MAGENTA, VIOLET, AMBER, TEAL, BLUE = "#12e0b4", "#ff35c8", "#8c7bff", "#ffab2e", "#1aa8ae", "#3da9ff"

# ---- letters: centre lines on a height of 100, width and path
G = {
    "A": (84, "M0 100L42 0L84 100M15 66H69"), "D": (72, "M0 0H34Q72 0 72 38V62Q72 100 34 100H0Z"),
    "E": (56, "M56 0H0V100H56M0 50H46"), "G": (66, "M66 18Q66 0 46 0H20Q0 0 0 20V80Q0 100 20 100H46Q66 100 66 80V54H40"),
    "I": (0, "M0 0V100"), "L": (54, "M0 0V100H54"), "N": (68, "M0 100V0L68 100V0"),
    "O": (70, "M22 0H48Q70 0 70 22V78Q70 100 48 100H22Q0 100 0 78V22Q0 0 22 0Z"),
    "P": (64, "M0 100V0H42Q64 0 64 22V34Q64 56 42 56H0"),
    "R": (64, "M0 100V0H42Q64 0 64 22V32Q64 54 42 54H0M34 54L64 100"),
    "S": (64, "M64 18Q64 0 46 0H18Q0 0 0 18V31Q0 49 18 49H46Q64 49 64 67V82Q64 100 46 100H18Q0 100 0 82"),
    "T": (72, "M0 0H72M36 0V100"), "U": (68, "M0 0V78Q0 100 22 100H46Q68 100 68 78V0"), "V": (84, "M0 0L42 100L84 0"),
    "Y": (76, "M0 0L38 52L76 0M38 52V100"), "Z": (66, "M0 0H66L0 100H66"), "F": (56, "M56 0H0V100M0 50H46"), "H": (68, "M0 0V100M68 0V100M0 50H68"),
    "C": (64, "M64 20Q64 0 44 0H20Q0 0 0 20V80Q0 100 20 100H44Q64 100 64 80"), "W": (112, "M0 0L27 100L56 18L85 100L112 0"),
    "t": (38, "M12 10V82Q12 100 30 100H38M0 36H36"), "r": (36, "M0 36V100M0 62Q4 36 36 36"),
    "d": (52, "M52 0V100M52 54Q52 36 34 36H18Q0 36 0 54V82Q0 100 18 100H34Q52 100 52 82"),
    ":": (0, "M0 42V42.1M0 96V96.1"), "3": (66, "M0 0H66L30 42H42Q66 42 66 66V76Q66 100 42 100H20Q0 100 0 84"),
}


def text(s, x, y, h, w, gap, color=WHITE, skew=0):
    """Items to draw and where the text ends. y is the top of the letters, w their thickness."""
    out, k = [], (h - w) / 100
    for c in s:
        if c == " ":
            x += h * 0.36
            continue
        if c == "@":  # the SPDW symbol, as an O
            d = h * 1.18
            out += symbol(x + d / 2, y + h / 2, d, w * .8, w * .66, color)
            x += d + gap
            continue
        gw, p = G[c]
        lean = f" skewX({-skew})" if skew else ""
        out.append((f'<path transform="translate({x + w / 2 + (h * .2 if skew else 0):.2f} {y + w / 2:.2f}){lean} scale({k:.4f})" d="{p}"', w / k, color, k))
        x += gw * k + w + gap
    return out, x - gap


def symbol(cx, cy, d, ring, tree, color):
    k = d / 530
    a, b = ring / k, tree / k
    r = 265 - a / 2
    y = 350 - b / 2
    at = f'<path transform="translate({cx - d / 2:.2f} {cy - d / 2:.2f}) scale({k:.4f})" d="'
    return [(at + f'M{265 - r:.1f} 265A{r:.1f} {r:.1f} 0 1 0 {265 + r:.1f} 265A{r:.1f} {r:.1f} 0 1 0 {265 - r:.1f} 265Z"', a, color, k),
            (at + f'M265 {84 + b:.1f}L{104 + b * .87:.1f} {y:.1f}H{426 - b * .87:.1f}ZM265 {y:.1f}V{265 + r:.1f}"', b, color, k)]


def draw(items, edge):
    s = ""
    for black in (1, 0) if edge else (0,):
        for head, w, color, k in items:
            s += (f'{head} fill="none" stroke="{BLACK if black else color}" stroke-width="{w + (2 * edge / k if black else 0):.2f}" '
                  'stroke-linejoin="round" stroke-linecap="round"/>\n')
    return s


def shift(items, dx, dy, color):
    return [(h.replace('transform="translate(', f'transform="translate({dx} {dy}) translate('), w, color, k) for h, w, _, k in items]


def corners(x0, y0, x1, y1, a, w):
    return [(f'<path d="M{x} {y + sy * a * .8:.1f}V{y}H{x + sx * a}"', w, WHITE, 1)
            for x, y, sx, sy in ((x0, y0, 1, 1), (x1, y0, -1, 1), (x0, y1, 1, -1), (x1, y1, -1, -1))]


def glitch(body, W, H, cuts):
    s, y, defs, n = "", 0, "", 0
    for a, b, dx in [*cuts, (H, H, 0)]:
        for y0, y1, d in ((y, a, 0), (a, b, dx)):
            if y1 > y0:
                n += 1
                defs += f'<clipPath id="g{n}"><rect x="-200" y="{y0}" width="{W + 400}" height="{y1 - y0}"/></clipPath>'
                s += f'<g transform="translate({d} 0)"><g clip-path="url(#g{n})">{body}</g></g>'
        y = b
    return f"<defs>{defs}</defs>{s}"


# ---- pictures, on a square of 200: (path, fill, stroke, thickness)
def circle(x, y, r):
    return f"M{x - r} {y}a{r} {r} 0 1 0 {2 * r} 0a{r} {r} 0 1 0 {-2 * r} 0Z"


def box(x, y, w, h, r):
    return f"M{x + r} {y}H{x + w - r}q{r} 0 {r} {r}V{y + h - r}q0 {r} {-r} {r}H{x + r}q{-r} 0 {-r} {-r}V{y + r}q0 {-r} {r} {-r}Z"


def gear(cx, cy, r0, r1, n):
    from math import cos, pi, sin
    p = []
    for i in range(n):
        for a, r in ((-.30, r0), (-.17, r1), (.17, r1), (.30, r0)):
            t = 2 * pi * (i + a) / n
            p.append(f"{cx + r * sin(t):.1f} {cy - r * cos(t):.1f}")
    return "M" + "L".join(p) + "Z"


PUZZLE = ("M34 58H70C78 58 76 50 72 44C64 28 76 14 90 14C104 14 116 28 108 44C104 50 102 58 110 58H146V94C146 102 154 100 160 96C176 88 190 100 190 114"
          "C190 128 176 140 160 132C154 128 146 126 146 134V186H110C102 186 104 178 108 172C116 156 104 142 90 142C76 142 64 156 72 172C76 178 78 186 70 186H34V134"
          "C34 126 42 128 48 132C64 140 78 128 78 114C78 100 64 88 48 96C42 100 34 102 34 94Z")
ART = {
    "autoplugin": [(PUZZLE, "#0d5c58", MINT, 11), (circle(104, 104, 9), MAGENTA, None, 0)],
    "zeppelin": [("M150 74L190 40V136L150 102Z", MAGENTA, None, 0), ("M10 88C10 54 58 40 92 40C130 40 160 66 172 88C160 110 130 136 92 136C58 136 10 122 10 88Z", MINT, None, 0),
                 ("M46 47C32 72 32 104 46 129M92 40C76 70 76 106 92 136M136 52C122 76 122 100 136 124", None, "#07806a", 6),
                 ("M74 136V148M112 136V148", None, WHITE, 6), (box(58, 148, 70, 26, 8), WHITE, None, 0), (box(68, 156, 12, 10, 2) + box(87, 156, 12, 10, 2) + box(106, 156, 12, 10, 2), INK, None, 0)],
    "kodi": [(box(14, 28, 172, 118, 20), "#0c3a42", TEAL, 11), ("M84 62V112L128 87Z", WHITE, WHITE, 8), ("M100 150V172M64 174H136", None, TEAL, 11)],
    "rtlivearea": [(box(12, 34, 176, 132, 22), "#221c4d", VIOLET, 11), (box(36, 56, 82, 40, 9), WHITE, None, 0), (circle(148, 76, 17), MINT, None, 0),
                   (circle(54, 126, 17), VIOLET, None, 0), (circle(100, 126, 17), MAGENTA, None, 0), (circle(146, 126, 17), WHITE, None, 0)],
    "settingsdeploy": [(gear(100, 100, 70, 92, 8), "#4a2f08", AMBER, 11), (circle(100, 100, 45), INK, None, 0), ("M100 128V80M78 98L100 74L122 98", None, WHITE, 14)],
    "rtexplorer": [("M12 52C12 42 18 36 28 36H74L94 58H172C182 58 188 64 188 74V148C188 158 182 164 172 164H28C18 164 12 158 12 148Z", "#0c2f55", BLUE, 11),
                   (circle(94, 106, 26), INK, WHITE, 12), ("M114 126L138 148", None, WHITE, 14)],
}


def art(name, x, y, size, edge):
    k, s = size / 200, ""
    for black in (1, 0) if edge else (0,):
        for d, fill, stroke, w in ART[name]:
            if black and (d.count("Z") == 0 and stroke != WHITE or fill == INK):
                continue  # what is inside has no edge of its own
            e = 2 * edge / k if black else 0
            s += (f'<path d="{d}" fill="{(BLACK if black else fill) if fill else "none"}" stroke="{BLACK if black else stroke or "none"}" '
                  f'stroke-width="{w + e:.2f}" stroke-linejoin="round" stroke-linecap="round"/>')
    return f'<g transform="translate({x} {y}) scale({k:.4f})">{s}</g>'


def save(name, W, H, body, width):
    svg = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W:.0f} {H:.0f}">{body}</svg>'
    (OUT / f"{name}.svg").write_text(svg)
    cairosvg.svg2png(svg.encode(), write_to=str(OUT / f"{name}.png"), output_width=round(width))


def title(name, picture, parts, h=150, size=232):
    """A picture, then the name in one line, between the corners of SPDW Factory."""
    H, w, x, items = 340, h * .17, 84 + size + 50, []
    y = (H - h) / 2
    for s, color, gap in parts:
        i, x = text(s, x, y, h, w, 24, color)
        items += i
        x += gap
    W = round(x + 84)
    save(name, W, H, draw(corners(30, 30, W - 30, H - 30, 66, 11), 8) + glitch(draw(items, 10), W, H, [(134, 141, 13), (196, 202, -14)])
         + art(picture, 84, (H - size) / 2, size, 10), W * 2)


def three(x, y, h, w, ghost):
    t, _ = text("3", x, y, h, w, 0, WHITE, 12)
    return draw(shift(t, -ghost, 0, MAGENTA) + shift(t, ghost, 0, MINT) + t, ghost + 1)


NIGHT = ('<defs><linearGradient id="p" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#0b1020"/>'
         '<stop offset="1" stop-color="#16243f"/></linearGradient></defs>')


def icon(name, color):
    c = 34  # a dark plate with cut corners
    plate = f"M{c + 8} 8H{248 - c}L248 {c + 8}V{248 - c}L{248 - c} 248H{c + 8}L8 {248 - c}V{c + 8}Z"
    inside = art("autoplugin", 24, 24, 168, 0) + three(120, 112, 108, 22, 5) if name == "autoplugin" else art(name, 34, 34, 188, 0)
    save("icon-" + name, 256, 256, NIGHT + f'<path d="{plate}" fill="url(#p)" stroke="{BLACK}" stroke-width="16" stroke-linejoin="round"/>'
         f'<path d="{plate}" fill="url(#p)" stroke="{color}" stroke-width="8" stroke-linejoin="round"/>' + inside, 512)


def app():
    """The Vita wants pictures with a palette. It cuts the bubble round, so its frame is a ring."""
    def indexed(svg, w, h, path):
        im = Image.open(io.BytesIO(cairosvg.svg2png(svg.encode(), output_width=w * 2))).convert("RGB").resize((w, h), Image.LANCZOS)
        # the few pixels of a strong colour would be lost: the palette sees them larger
        sample = Image.new("RGB", (w, h + 60))
        sample.paste(im, (0, 0))
        for n, c in enumerate((MAGENTA, MINT, WHITE, BLACK, "#0d5c58")):
            sample.paste(c, (n * w // 5, h, (n + 1) * w // 5, h + 60))
        im.quantize(palette=sample.quantize(256), dither=Image.FLOYDSTEINBERG).save(ROOT / "AUTOPLUG2/sce_sys" / path, optimize=True)

    head = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {} {}">'
    indexed(head.format(256, 256) + NIGHT + '<rect width="256" height="256" fill="url(#p)"/>'
            f'<circle cx="128" cy="128" r="119" fill="none" stroke="{MAGENTA}" stroke-width="10"/>'
            + art("autoplugin", 40, 38, 146, 0) + three(120, 108, 100, 21, 5) + "</svg>", 128, 128, "icon0.png")
    grid = "".join(f"M{x} 0V500" for x in range(0, 841, 40)) + "".join(f"M0 {y}H840" for y in range(0, 501, 40))
    logo = (OUT / "autoplugin-rt.svg").read_text()
    box_ = logo.split('viewBox="0 0 ')[1].split('"')[0].split()
    k = 740 / float(box_[0])
    inner = logo[logo.index(">") + 1:logo.rindex("</svg>")]
    indexed(head.format(840, 500) + NIGHT + f'<rect width="840" height="500" fill="url(#p)"/><path d="{grid}" stroke="{MINT}" stroke-opacity=".07" fill="none"/>'
            f'<g transform="translate(50 34) scale({k:.4f})">{inner}</g></svg>', 840, 500, "livearea/contents/bg0.png")
    # the gate: the picture one touches to start it
    k = 252 / float(box_[0])
    indexed(head.format(280, 158) + NIGHT + '<rect width="280" height="158" fill="url(#p)"/>' + f'<path d="{grid}" stroke="{MINT}" stroke-opacity=".07" fill="none"/>'
            + art("autoplugin", 58, 14, 88, 0) + three(116, 42, 60, 13, 3)
            + f'<g transform="translate(14 {146 - float(box_[1]) * k:.1f}) scale({k:.4f})">{inner}</g></svg>', 280, 158, "livearea/contents/startup.png")


def labels(name, color):
    for page, ink in (("dark", WHITE), ("light", "#12181c")):
        i, x = text("SPDW FACT", 12, 20, 100, 19, 14, ink)
        o, x = text("@", x + 14, 20, 100, 19, 14, color)
        r, x = text("RY", x + 14, 20, 100, 19, 14, ink)
        save(f"spdw-factory-{name}-{page}", x + 12, 140, draw(i + o + r, 0), 1000)


def main():
    OUT.mkdir(exist_ok=True)
    # AutoPlugin Rt:3: its puzzle piece and its large 3, with the two ghosts
    H, h = 340, 138
    a, x = text("AUTOPLUGIN", 356, 116, h, 24, 23)
    r, x = text("Rt:", x + 34, 116, h, 20, 15, MINT, 12)
    t, x = text("3", x + 14, 66, 206, 38, 0, WHITE, 12)
    W = round(x + 132)
    save("autoplugin-rt", W, H, draw(corners(30, 30, W - 30, H - 30, 66, 11), 8) + glitch(draw(a, 10), W, H, [(142, 149, 13), (200, 206, -14)])
         + art("autoplugin", 84, 48, 244, 10) + draw(r, 9) + draw(shift(t, -9, 0, MAGENTA) + shift(t, 9, 0, MINT) + t, 9), W * 2)
    title("tai-zeppelin", "zeppelin", [("TAI", WHITE, 54), ("ZEPPELIN", MINT, 0)], size=250)
    title("settingsdeploy", "settingsdeploy", [("SETTINGS", WHITE, 46), ("DEPLOY", AMBER, 0)])
    title("rtlivearea", "rtlivearea", [("Rt", VIOLET, 38), ("LIVEAREA", WHITE, 46), ("SHIN", VIOLET, 0)])
    title("rtexplorer", "rtexplorer", [("ESPLORA", WHITE, 46), ("RISORSE", BLUE, 0)])
    for name, color in (("zeppelin", MINT), ("rtlivearea", VIOLET), ("settingsdeploy", AMBER), ("rtexplorer", BLUE)):
        icon(name, color)
        labels(name, color)
        im = Image.open(OUT / f"icon-{name}.png").convert("RGBA").resize((160, 160), Image.LANCZOS)
        im.save(ROOT / f"AUTOPLUG2/news/images/{name}.png")
    labels("autoplugin", MAGENTA)
    icon("autoplugin", MAGENTA)
    icon("kodi", TEAL)
    app()
    for src, size, dst in (("autoplugin", 160, "news/images/app.png"), ("kodi", 80, "imgs/apps/SPDWKODI1.png")):
        im = Image.open(OUT / f"icon-{src}.png").convert("RGBA").resize((size, size), Image.LANCZOS)
        im.save(ROOT / "AUTOPLUG2" / dst)


main()
