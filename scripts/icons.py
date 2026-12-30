#!/usr/bin/env python3
"""Draws the small icons of the menus and the ones of the guides: python3 scripts/icons.py   (pip install cairosvg pillow)
imgs/themes/<look>/icons.png is a strip of 28 x 28 squares. The first 22 are older than this script and stay as they are;
these go after them, in this order: it is the order of ICON in scripts/ui.lua, which this script checks."""
import io
import pathlib
import re

import cairosvg
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parent.parent
APP = ROOT / "AUTOPLUG2"
OLD, S = 22, 28
# those of the other looks are made from "rt" by scripts/themes.py, to run after this one
LOOKS = {"rt": ("#12e0b4", "#ff35c8"), "classic": ("#78c8ff", "#ffc83c"), "ap2": ("#ffe65a", "#78ff78"), "mega": ("#f0ba60", "#f46e44")}


def c(x, y, r):
    return f"M{x - r} {y}a{r} {r} 0 1 0 {2 * r} 0a{r} {r} 0 1 0 {-2 * r} 0Z"


# name: (lines in the first colour, lines in the second, filled in the second)
NEW = {
    "refresh": ("M23 11A10 10 0 0 0 5.5 8.5M5 17A10 10 0 0 0 22.5 19.5", "M5 3.5V9H10.5M23 24.5V19H17.5", ""),
    "search": (c(12, 12, 8), "M18 18L25 25", ""),
    "store": ("M4 10L6 4H22L24 10M5.5 13V24H22.5V13", "M4 10C4 14 10.6 14 10.7 10C10.8 14 17.2 14 17.3 10C17.4 14 24 14 24 10ZM12 24V18H16V24", ""),
    "note": ("M20 14V24H4V6H14", "M12 16L13 12L22 3L25 6L16 15Z", ""),
    "warning": ("M14 4L25.5 24H2.5Z", "M14 11V17", c(14, 20.4, 1.5)),
    "guide": ("M14 7C11 4.5 7 4 3 4.5V22.5C7 22 11 22.5 14 25C17 22.5 21 22 25 22.5V4.5C21 4 17 4.5 14 7Z", "M14 7V24", ""),
    "news": ("M4 5H20V23H7A3 3 0 0 1 4 20ZM20 10H24V20A3 3 0 0 1 18 21", "M8 10H16M8 14H16M8 18H13", ""),
    "people": (c(10, 9, 4.5) + "M2.5 24C2.5 13.5 17.5 13.5 17.5 24", "M18 5A4.5 4.5 0 0 1 18 13M20.5 16.5C23.8 17.5 25.5 20 25.5 24", ""),
    "bug": ("M8 14A6 6 0 0 1 20 14V18A6 6 0 0 1 8 18ZM14 9V24", "M10 8L7 4M18 8L21 4M8 14H3M8 19L4 22M20 14H25M20 19L24 22", ""),
    "size": ("M3 23L9.5 7L16 23M5.5 17.5H13.5", "M16.5 23L20.5 13L24.5 23M18 19.5H23", ""),
    "font": ("M5 9V5H23V9M14 5V23", "M10 23H18", ""),
    "wave": ("M3 10C7 4 10.5 4 14 10S21 16 25 10", "M3 19C7 13 10.5 13 14 19S21 25 25 19", ""),
    "music": ("M10 21V6L23 4V19", "", c(7, 21, 3.4) + c(20, 19, 3.4)),
    "list": ("M10 7H25M10 14H25M10 21H25", "", c(4.6, 7, 1.9) + c(4.6, 14, 1.9) + c(4.6, 21, 1.9)),
    "check": (c(14, 14, 10.5), "M9 14.5L12.7 18L19.5 10.5", ""),
    "stack": ("M14 3.5L25 9L14 14.5L3 9Z", "M3 14L14 19.5L25 14M3 19L14 24.5L25 19", ""),
    "rocket": ("M10 18C10 11 14 5 23 5C23 14 17 18 10 18ZM10 13H5L8.5 9H12M15 18V23L19 19.5V16", "M9 19L4 24", c(17.6, 10.4, 2)),
    "trash": ("M6.5 8L8 25H20L21.5 8M3.5 8H24.5", "M10.5 8V4H17.5V8M12 13V20M16 13V20", ""),
    "box": ("M3 5H25V11H3ZM5 11V24H23V11", "M11 16H17", ""),
    "battery": ("M3 8H22V20H3ZM25 12V16", "", "M6 11H15V17H6Z"),
    "wrench": ("M24 8.5A6.5 6.5 0 0 1 15.5 15L8 22.5A2.8 2.8 0 0 1 4.5 19L12 11.5A6.5 6.5 0 0 1 18.5 3L15.5 7.5L19.5 11.5Z", "", c(7, 21, 1.5)),
    "flask": ("M10 4H18M11.5 4V11L5 22A2 2 0 0 0 7 25H21A2 2 0 0 0 23 22L16.5 11V4", "M8.5 18H19.5", c(13, 21.5, 1.4)),
    "broom": ("M23.5 4L15 13", "M10 12L17 19C14 25 9 25 4 24.5C6 21 5 16 10 12ZM12 24L14 20.5", ""),
    "usb": ("M14 25V4M14 20L7 16V12M14 17L21 13V10", "M11 7L14 3L17 7", c(7, 11, 2) + "M19 7H23V11H19Z" + c(14, 24.3, 2)),
    "shield": ("M14 3L24 7V13C24 19 20 23 14 25.5C8 23 4 19 4 13V7Z", "M10 13.5L13 16.5L18.5 11", ""),
    "sun": (c(14, 14, 5), "M14 2.5V5.5M14 22.5V25.5M2.5 14H5.5M22.5 14H25.5M5.9 5.9L8 8M20 20L22.1 22.1M22.1 5.9L20 8M8 20L5.9 22.1", ""),
    "cpu": ("M7 7H21V21H7Z", "M11 7V3M17 7V3M11 25V21M17 25V21M7 11H3M7 17H3M25 11H21M25 17H21", "M11 11H17V17H11Z"),
    "image": ("M3 5H25V23H3Z", "M4 20L11 13L16 18L19 15L24 20", c(19, 10, 2)),
    "eye": ("M2.5 14C7 6 21 6 25.5 14C21 22 7 22 2.5 14Z", "", c(14, 14, 3.4)),
    "lock": ("M6 12H22V24H6Z", "M9 12V9A5 5 0 0 1 19 9V12", c(14, 18, 2)),
    "save": ("M4 4H20L24 8V24H4Z", "M9 4V10H18V4M9 24V16H19V24", ""),
    "move": ("M3 9H20M25 19H8", "M16 4.5L20.5 9L16 13.5M12 14.5L7.5 19L12 23.5", ""),
    "plus": (c(14, 14, 10.5), "M14 9V19M9 14H19", ""),
    "psp": ("M7 7H21A5 5 0 0 1 26 12V16A5 5 0 0 1 21 21H7A5 5 0 0 1 2 16V12A5 5 0 0 1 7 7ZM8.5 10.5H19.5V17.5H8.5Z", "", c(5.3, 14, 1.3) + c(22.7, 14, 1.3)),
    "cloud": ("M8 21A5.5 5.5 0 0 1 7.5 10A7 7 0 0 1 20.5 11A5 5 0 0 1 20.5 21", "M14 25V14M10.5 17.5L14 14L17.5 17.5", ""),
    "bluetooth": ("M8 9L20 19L14 25V3L20 9L8 19", "", c(4.5, 14, 1.4) + c(23.5, 14, 1.4)),
    "sort": ("M8 4V23M20 24V5", "M4 19L8 23.5L12 19M16 9L20 4.5L24 9", ""),
    "exit": ("M17 4H5V24H17", "M11 14H25M20.5 9.5L25 14L20.5 18.5", ""),
    "phone": ("M8 3H20V25H8Z", "M12 21.5H16M11.5 8H16.5M11.5 12H16.5", ""),
    "card": ("M3 5H25V23H3Z", "M15 10H21M15 14H21M7 19H21", "M7 9H12V15H7Z"),
    "tiles": ("M4 4H12V12H4ZM16 16H24V24H16Z", "M16 4H24V12H16ZM4 16H12V24H4Z", ""),
    "fight": ("M4 4L18 18M24 4L10 18", "M15 21L21 15M20 20L24 24M13 21L7 15M8 20L4 24", ""),
    "path": ("M7 21H19A4.5 4.5 0 0 0 19 12H10A4 4 0 0 1 10 5H20", "", c(5, 21, 2.6) + c(23, 5, 2.6)),
    "trophy": ("M8 4H20V11A6 6 0 0 1 8 11ZM14 17V22M9 24H19", "M8 6H4C4 11 6 12 8.5 12M20 6H24C24 11 22 12 19.5 12", ""),
}
# the guides, on 96 x 96: which of the icons each one has
KNOW = {"start": "path", "app": "tiles", "config": "list", "together": "fight", "memories": "store", "files": "box", "boost": "rocket", "recovery": "shield"}


def svg(name, a, b, side, plate=False):
    one, two, full = NEW[name]
    back = ('<rect x="-6" y="-6" width="40" height="40" rx="7" fill="#0a1424" stroke="%s" stroke-width="1.2"/>' % a) if plate else ""
    box = "-7 -7 42 42" if plate else "0 0 28 28"
    line = 'fill="none" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"'
    s = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{box}">{back}<path d="{one}" stroke="{a}" {line}/>'
    s += (f'<path d="{two}" stroke="{b}" {line}/>' if two else "") + (f'<path d="{full}" fill="{b}"/>' if full else "") + "</svg>"
    return Image.open(io.BytesIO(cairosvg.svg2png(s.encode(), output_width=side * 4, output_height=side * 4))).convert("RGBA").resize((side, side), Image.LANCZOS)


def main():
    table = re.search(r"ICON = \{(.+?)\n\}", (APP / "scripts/ui.lua").read_text(encoding="utf-8"), re.S)[1]
    order = sorted(((int(n), k) for k, n in re.findall(r"(\w+) = (\d+)", table)))
    assert [k for n, k in order if n >= OLD] == list(NEW), "ICON in scripts/ui.lua is not in this order"
    for look, (a, b) in LOOKS.items():
        path = APP / "imgs/themes" / look / "icons.png"
        old = Image.open(path).convert("RGBA").crop((0, 0, OLD * S, S))
        strip = Image.new("RGBA", ((OLD + len(NEW)) * S, S))
        strip.paste(old, (0, 0))
        for i, name in enumerate(NEW):
            strip.paste(svg(name, a, b, S), ((OLD + i) * S, 0))
        strip.save(path, optimize=True)
    (APP / "imgs/know").mkdir(exist_ok=True)
    for page, name in KNOW.items():
        svg(name, *LOOKS["rt"], 96, True).save(APP / "imgs/know" / (page + ".png"), optimize=True)

    signs()


def signs():
    """imgs/signs.png: conflict and possible conflict, drawn like road signs. 22 x 22 each, the same in every look"""
    stop = '<circle cx="11" cy="11" r="10" fill="#fff"/><circle cx="11" cy="11" r="9" fill="#d8202a"/><rect x="4.6" y="8.9" width="12.8" height="4.2" rx=".6" fill="#fff"/>'
    maybe = ('<path d="M11 2.2L20.4 19.2H1.6Z" fill="#ffc81e" stroke="#ffc81e" stroke-width="2.6" stroke-linejoin="round"/>'
             '<path d="M11 3.6L18.9 18.2H3.1Z" fill="none" stroke="#181000" stroke-width="1.3" stroke-linejoin="round"/>'
             '<path d="M9.8 8H12.2L11.7 13.3H10.3Z" fill="#181000"/><circle cx="11" cy="15.6" r="1.25" fill="#181000"/>')
    svg = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 44 22" width="44" height="22">{stop}<g transform="translate(22 0)">{maybe}</g></svg>'
    big = Image.open(io.BytesIO(cairosvg.svg2png(svg.encode(), output_width=176, output_height=88))).convert("RGBA")
    big.resize((44, 22), Image.LANCZOS).save(APP / "imgs/signs.png")


if __name__ == "__main__":
    main()
