#!/usr/bin/env python3
"""imgs/langs/<LANGUAGE>.png: a flag and the name of each language, written in that language: python3 scripts/langs.py
Drawn here because no font of the console has the letters of all of them. One each, 300 x 34, for the LANGS of
AUTOPLUG2/scripts/settings/change_lang.lua. Needs cairosvg, pillow and the Noto Sans CJK fonts."""
import io
import math
import re
from pathlib import Path

import cairosvg
from PIL import Image, ImageDraw, ImageFont

APP = Path(__file__).resolve().parents[1] / "AUTOPLUG2"
W, H, FW, FH = 300, 34, 45, 30
NAMES = {"ENGLISH_US": "English", "ITALIAN": "Italiano", "SPANISH": "Español", "FRENCH": "Français", "GERMAN": "Deutsch", "PORTUGUESE_BR": "Português (Brasil)",
         "POLISH": "Polski", "RUSSIAN": "Русский", "JAPANESE": "日本語", "KOREAN": "한국어", "CHINESE_S": "简体中文"}
FACE = {"JAPANESE": 0, "KOREAN": 1, "CHINESE_S": 2}


def bars(*colors, down=False):
    n = len(colors)
    return "".join(f'<rect x="{0 if down else i * 45 / n}" y="{i * 30 / n if down else 0}" width="{45 if down else 45 / n + .2}" height="{30 / n + .2 if down else 30}" fill="{c}"/>' for i, c in enumerate(colors))


def star(x, y, r, color, turn=-90.0):
    pts = " ".join(f"{x + (r if k % 2 == 0 else r * .382) * math.cos(math.radians(turn + k * 36)):.2f},{y + (r if k % 2 == 0 else r * .382) * math.sin(math.radians(turn + k * 36)):.2f}" for k in range(10))
    return f'<polygon points="{pts}" fill="{color}"/>'


def korea():
    out = bars("#fff") + '<g transform="rotate(33.7 22.5 15)"><circle cx="22.5" cy="15" r="7.5" fill="#0047a0"/><path d="M15 15A7.5 7.5 0 0 1 30 15A3.75 3.75 0 0 1 22.5 15A3.75 3.75 0 0 0 15 15Z" fill="#cd2e3a"/></g>'
    for x, y, turn, lines in ((9, 6, -56.3, "111"), (36, 24, -56.3, "000"), (36, 6, 56.3, "010"), (9, 24, 56.3, "101")):
        for i, whole in enumerate(lines):
            at = (i - 1) * 2
            parts = ((-3.7, 7.4),) if whole == "1" else ((-3.7, 3.4), (.3, 3.4))
            out += f'<g transform="translate({x} {y}) rotate({turn})">' + "".join(f'<rect x="{a}" y="{at - .65}" width="{b}" height="1.3"/>' for a, b in parts) + "</g>"
    return out


FLAGS = {
    "ENGLISH_US": bars(*["#b22234", "#fff"] * 6, "#b22234", down=True) + '<rect width="18" height="16.2" fill="#3c3b6e"/>' + "".join(star(2 + c * 3.5 + (r % 2) * 1.75, 2 + r * 3, 1.1, "#fff") for r in range(5) for c in range(5 - r % 2)),
    "ITALIAN": bars("#009246", "#fff", "#ce2b37"),
    "SPANISH": '<rect width="45" height="30" fill="#aa151b"/><rect y="7.5" width="45" height="15" fill="#f1bf00"/><rect x="11" y="11" width="6" height="8" rx="1.6" fill="#aa151b"/>',
    "FRENCH": bars("#0055a4", "#fff", "#ef4135"),
    "GERMAN": bars("#000", "#dd0000", "#ffce00", down=True),
    "PORTUGUESE_BR": '<rect width="45" height="30" fill="#009739"/><path d="M22.5 3L41 15L22.5 27L4 15Z" fill="#fedd00"/><circle cx="22.5" cy="15" r="6.4" fill="#012169"/><path d="M16.4 13.2Q23 12 28.4 17.4" stroke="#fff" stroke-width="1.3" fill="none"/>',
    "POLISH": bars("#fff", "#dc143c", down=True),
    "RUSSIAN": bars("#fff", "#0039a6", "#d52b1e", down=True),
    "JAPANESE": bars("#fff") + '<circle cx="22.5" cy="15" r="9" fill="#bc002d"/>',
    "KOREAN": korea(),
    "CHINESE_S": bars("#ee1c25") + star(7.5, 8, 4.5, "#ff0") + "".join(star(x, y, 1.5, "#ff0", math.degrees(math.atan2(8 - y, 7.5 - x))) for x, y in ((15, 3), (18, 6), (18, 10.5), (15, 13.5))),
}


def main():
    code = (APP / "scripts/settings/change_lang.lua").read_text(encoding="utf-8")
    order = re.findall(r'"(\w+)"', re.search(r"LANGS = \{(.+?)\}", code, re.S)[1])
    assert set(order) == set(NAMES) == set(FLAGS), "LANGS is not the same as here"
    (APP / "imgs/langs").mkdir(exist_ok=True)
    for name in order:
        sheet = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        svg = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 45 30">{FLAGS[name]}<rect x=".5" y=".5" width="44" height="29" fill="none" stroke="#fff" stroke-opacity=".45"/></svg>'
        flag = Image.open(io.BytesIO(cairosvg.svg2png(svg.encode(), output_width=FW * 4, output_height=FH * 4))).convert("RGBA").resize((FW, FH), Image.LANCZOS)
        sheet.paste(flag, (0, 2))
        font = ImageFont.truetype("/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc", 22, index=FACE.get(name, 0))
        ImageDraw.Draw(sheet).text((FW + 16, H / 2), NAMES[name], font=font, fill=(255, 255, 255, 255), anchor="lm")
        sheet.save(APP / f"imgs/langs/{name}.png", optimize=True)


if __name__ == "__main__":
    main()
