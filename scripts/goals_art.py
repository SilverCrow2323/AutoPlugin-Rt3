#!/usr/bin/env python3
"""The pictures of "What do you want to do?": python3 scripts/goals_art.py   (pip install cairosvg pillow)
Writes AUTOPLUG2/imgs/goals/<id>.png, 128 x 128, in the colours of AUTOPLUG2/plugins/goals.lua."""
import io, pathlib, re
import cairosvg
from PIL import Image
APP = pathlib.Path(__file__).resolve().parent.parent / "AUTOPLUG2"
# on 128 x 128. {c} the colour of the aim, w white lines, f what is filled in its colour
def ln(d, c="#f2f7ff", w=5): return f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'
def fl(d, c): return f'<path d="{d}" fill="{c}"/>'
def ci(x, y, r, c, w=0): return f'<circle cx="{x}" cy="{y}" r="{r}" ' + (f'fill="none" stroke="{c}" stroke-width="{w}"/>' if w else f'fill="{c}"/>')
ART = {
    "BASE": lambda c: fl("M64 26L94 37V62C94 82 82 95 64 102C46 95 34 82 34 62V37Z", c + "55") + ln("M64 26L94 37V62C94 82 82 95 64 102C46 95 34 82 34 62V37Z", c) + ln("M50 64L60 74L80 52", w=7),
    "SPEED": lambda c: ln("M32 84A36 36 0 1 1 96 84", c, 7) + ln("M36 62L43 64M46 43L51 49M64 36V43M82 43L77 49M92 62L85 64", w=4) + ln("M64 72L83 53", w=6) + ci(64, 73, 7, "#f2f7ff") + fl("M44 92H84V97H44Z", c),
    "SCREEN": lambda c: fl("M28 36H100V84H28Z", c + "44") + ln("M28 36H100V84H28Z", c) + ln("M34 78L52 58L64 70L76 54L94 78", w=5) + ci(47, 49, 5, "#f2f7ff") + ln("M50 96H78M64 84V96", c),
    "PAD": lambda c: fl("M44 44H84C97 44 104 74 103 88C102 98 90 97 84 86L80 79H48L44 86C38 97 26 98 25 88C24 74 31 44 44 44Z", c + "55") + ln("M44 44H84C97 44 104 74 103 88C102 98 90 97 84 86L80 79H48L44 86C38 97 26 98 25 88C24 74 31 44 44 44Z", c) + ln("M46 55V67M40 61H52", w=5) + "".join(ci(x, y, 3.4, "#f2f7ff") for x, y in ((82, 54), (82, 68), (75, 61), (89, 61))) + ln("M56 30Q64 24 72 30M61 37Q64 35 67 37", w=4),
    "PSP": lambda c: fl("M36 42H92A15 15 0 0 1 107 57V69A15 15 0 0 1 92 84H36A15 15 0 0 1 21 69V57A15 15 0 0 1 36 42Z", c + "44") + ln("M36 42H92A15 15 0 0 1 107 57V69A15 15 0 0 1 92 84H36A15 15 0 0 1 21 69V57A15 15 0 0 1 36 42Z", c) + ln("M42 50H86V76H42Z", w=4) + ln("M31 57V65M27 61H35", w=3.4) + ci(97, 57, 2.8, "#f2f7ff") + ci(97, 66, 2.8, "#f2f7ff") + fl("M58 56L74 63L58 70Z", "#f2f7ff"),
    "SPACE": lambda c: fl("M42 28H76L90 42V100H42Z", c + "55") + ln("M42 28H76L90 42V100H42Z", c) + ln("M52 38V50M61 38V50M70 38V50", w=5) + ln("M66 62V88M53 75H79", w=7),
    "HOME": lambda c: "".join(ci(x, y, 13, c + "66") + ci(x, y, 13, c, 4) for x, y in ((40, 46), (74, 38), (92, 68), (57, 74), (84, 98), (36, 97))) + ci(57, 74, 13, "#f2f7ff", 4) + ln("M57 67V81M50 74H64", w=4),
    "PC": lambda c: fl("M24 34H76V72H24Z", c + "44") + ln("M24 34H76V72H24ZM50 72V84M36 84H64", c) + fl("M66 60H104A8 8 0 0 1 112 68V84A8 8 0 0 1 104 92H66A8 8 0 0 1 58 84V68A8 8 0 0 1 66 60Z", "#0a1424") + ln("M66 60H104A8 8 0 0 1 112 68V84A8 8 0 0 1 104 92H66A8 8 0 0 1 58 84V68A8 8 0 0 1 66 60ZM70 67H100V85H70Z", w=4) + ln("M35 53L43 45M35 53L43 61M57 45L65 53", w=4),
    "SAFE": lambda c: ln("M96 64A33 33 0 1 1 84 38", c, 7) + ln("M86 24V41H69", c, 7) + ln("M64 46V66L77 74", w=6),
}
def main():
    lua = (APP / "plugins/goals.lua").read_text(encoding="utf-8"); (APP / "imgs/goals").mkdir(exist_ok=True)
    for name, hexa in re.findall(r'id = "(\w+)", hex = "(\w+)"', lua):
        c = "#" + hexa
        s = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128"><defs><radialGradient id="g"><stop offset="0" stop-color="{c}" stop-opacity=".34"/><stop offset="1" stop-color="{c}" stop-opacity="0"/></radialGradient></defs><circle cx="64" cy="64" r="63" fill="url(#g)"/>{ART[name](c)}</svg>'
        im = Image.open(io.BytesIO(cairosvg.svg2png(bytestring=s.encode(), output_width=384))).convert("RGBA").resize((128, 128), Image.LANCZOS)
        im.save(APP / f"imgs/goals/{name.lower()}.png", optimize=True)
if __name__ == "__main__": main()
