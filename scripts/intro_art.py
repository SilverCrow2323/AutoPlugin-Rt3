#!/usr/bin/env python3
"""Puts together the pictures of the start animation and imgs/splash.png, its last frame: python3 scripts/intro_art.py
(needs Pillow, and docs/logo from scripts/logo.py). The word AUTOPLUGIN is the one of the first AutoPlugin and never moves:
everything else is placed around it. PLACES is read by scripts/intro.lua too, this script checks it."""
import pathlib
import re

from PIL import Image, ImageDraw, ImageFilter
import cairosvg
import io

ROOT = pathlib.Path(__file__).resolve().parent.parent
I = ROOT / "AUTOPLUG2/imgs/intro"
AXIS = 487  # the middle of the word
MINT, MAGENTA = (18, 224, 180), (255, 53, 200)
PUZZLE = re.search(r'PUZZLE = \((.*?)\)\n', (ROOT / "scripts/logo.py").read_text(), re.S)[1].replace('"', "").replace("\n", "").replace("          ", "")


def fit(im, w):
    return im.resize((w, round(im.height * w / im.width)), Image.LANCZOS)


def ghost(im, color):
    out = Image.new("RGBA", im.size, color + (0,))
    out.putalpha(im.getchannel("A"))
    return out


def main():
    # the piece of puzzle of the app, with a light around it
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="4 -6 212 212"><path d="{PUZZLE}" fill="#0d5c58" stroke="#12e0b4" stroke-width="9" stroke-linejoin="round"/>'
           '<circle cx="104" cy="114" r="10" fill="#ff35c8"/></svg>')
    piece = Image.open(io.BytesIO(cairosvg.svg2png(svg.encode(), output_width=136))).convert("RGBA")
    puzzle = Image.new("RGBA", (168, 168))
    puzzle.paste(piece, (16, 16), piece)
    light = ghost(puzzle, MINT).filter(ImageFilter.GaussianBlur(9))
    light.putalpha(light.getchannel("A").point(lambda a: a * 5 // 10))
    puzzle = Image.alpha_composite(light, puzzle)
    puzzle.save(I / "symbol.png", optimize=True)
    # the label of SPDW Factory, with its symbol as the O
    label = fit(Image.open(ROOT / "docs/logo/spdw-factory-autoplugin-dark.png").convert("RGBA"), 288)
    label.save(I / "factory.png", optimize=True)
    ghost(label, MINT).save(I / "factory_a.png", optimize=True)
    ghost(label, MAGENTA).save(I / "factory_b.png", optimize=True)
    pic = {n: Image.open(I / f"{n}.png").convert("RGBA") for n in ("new", "word", "frame", "symbol", "rt", "factory", "credits")}
    y = {"symbol": 38, "rt": 312, "factory": 456, "credits": 520}
    places = {n: (round(AXIS - pic[n].width / 2) + (5 if n == "rt" else 0), top, *pic[n].size) for n, top in y.items()}
    places["word"] = (256, 216, *pic["word"].size)
    lua = (ROOT / "AUTOPLUG2/scripts/intro.lua").read_text(encoding="utf-8")
    for name, place in places.items():
        said = tuple(int(x) for x in re.search(r"\b%s = \{ ([\d, ]+) \}" % name, lua)[1].split(","))
        assert said == place, f"scripts/intro.lua: {name} = {place}"
    last = pic["new"].copy()
    for name in ("symbol", "rt", "factory", "credits", "word"):
        last.alpha_composite(pic[name], places[name][:2])
    last.alpha_composite(pic["frame"])
    last.convert("RGB").save(ROOT / "AUTOPLUG2/imgs/splash.png", optimize=True)


if __name__ == "__main__":
    main()
