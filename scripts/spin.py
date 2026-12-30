#!/usr/bin/env python3
"""Draws the pictures of the six places that turn on themselves, for the homes Orbit and Nexus: python3 scripts/spin.py   (pip install cairosvg pillow)
imgs/spin/<place>.png and <place>s.png: a strip of 24 squares, 96 and 64 wide: a whole turn. Each has the colour of its place, KNOT in scripts/homes.lua."""
import io
import math
import pathlib

import cairosvg
from PIL import Image, ImageEnhance

from icons import NEW, c
from logo import PUZZLE, gear

OUT = pathlib.Path(__file__).resolve().parent.parent / "AUTOPLUG2/imgs/spin"
TURN, BIG = 24, 384
PLACE = [  # colour, colour of the details, side of its drawing, lines, details, filled details
    ("#00ffd6", "#ff40be", 200, PUZZLE, "", c(104, 104, 13)),
    ("#ff40be", "#ffffff", 28, *NEW["tiles"]),
    ("#ffd640", "#ffffff", 28, "M9 8H19C24 8 26 13 26 18C26 23 21.5 23 19.5 19H8.5C6.5 23 2 23 2 18C2 13 4 8 9 8Z", "M9 11V16M6.5 13.5H11.5", c(18, 12, 1.5) + c(21, 15, 1.5)),
    ("#60ff78", "#ffffff", 28, *NEW["psp"]),
    ("#ff8a40", "#ffffff", 28, *NEW["wrench"]),
    ("#9682ff", "#ffffff", 200, gear(100, 100, 66, 90, 8), c(100, 100, 26), ""),
]


def face(a, b, side, one, two, full):
    m = side * .1
    w = 2.3 * side / 28
    line = f'fill="none" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"'
    s = (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{-m} {-m} {side + 2 * m} {side + 2 * m}"><path d="{one}" fill="{a}" fill-opacity=".28" fill-rule="evenodd"/>'
         f'<path d="{one}" stroke="{a}" {line}/><path d="{two}" stroke="{b}" {line}/><path d="{full}" fill="{b}"/></svg>')
    return Image.open(io.BytesIO(cairosvg.svg2png(s.encode(), output_width=BIG, output_height=BIG))).convert("RGBA")


def turned(front, at):
    """The drawing has a thickness: many sheets, one behind the other, each a little to the side"""
    a = 2 * math.pi * at / TURN
    wide = max(6, round(BIG * abs(math.cos(a))))
    look = front if math.cos(a) >= 0 else front.transpose(Image.FLIP_LEFT_RIGHT)
    look = look.resize((wide, BIG), Image.LANCZOS)
    alpha = look.getchannel("A")
    dark = ImageEnhance.Brightness(look.convert("RGB")).enhance(.42).convert("RGBA")
    dark.putalpha(alpha.point(lambda v: 255 if v > 150 else 0))  # the sides are of its lines only
    out, sheets, thick = Image.new("RGBA", (BIG, BIG)), 20, BIG * .13
    way = math.sin(a) * (1 if math.cos(a) >= 0 else -1)
    for k in range(sheets):
        x = round((BIG - wide) / 2 + way * thick * (.5 - k / (sheets - 1)))
        sheet = Image.new("RGBA", (BIG, BIG))
        sheet.paste(look if k == sheets - 1 else dark, (x, 0))
        out = Image.alpha_composite(out, sheet)
    return out


def main():
    OUT.mkdir(exist_ok=True)
    for i, (a, b, side, one, two, full) in enumerate(PLACE, 1):
        front = face(a, b, side, one, two, full)
        turns = [turned(front, k) for k in range(TURN)]
        for name, s in (("", 96), ("s", 64)):
            strip = Image.new("RGBA", (s * TURN, s))
            for k, t in enumerate(turns):
                strip.paste(t.resize((s, s), Image.LANCZOS), (k * s, 0))
            strip.quantize(160, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE).save(OUT / f"{i}{name}.png", optimize=True)


if __name__ == "__main__":
    main()
