"""Title, icon, label and LiveArea of UMAO!, with the letters and the symbol of SPDW Factory: tools/assets.py"""
import io, pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import spdw_logo as L
import cairosvg
from PIL import Image
R = pathlib.Path(__file__).resolve().parent.parent; L.OUT = R / "docs/logo"; C = "#ff7a3d"
L.G["M"] = (84, "M0 100V0L42 62L84 0V100"); L.G["!"] = (0, "M0 0V64M0 100V100.1")
import meteor
L.G.update(meteor.MORE)
plain = L.art
L.art = lambda n, x, y, size, edge: meteor.picture(x, y, size, bg=False, words=False) if n == 'umao' else plain(n, x, y, size, edge)
L.ART['umao'] = []
L.title("umao", "umao", [("uma", L.WHITE, 14), ("0!", C, 78), ("Launcher", L.MINT, 0)]); L.icon("umao", C); L.labels("umao", C)
def indexed(svg, w, h, path):
    im = Image.open(io.BytesIO(cairosvg.svg2png(svg.encode(), output_width=w * 2))).convert("RGB").resize((w, h), Image.LANCZOS)
    im.quantize(256, dither=Image.FLOYDSTEINBERG).save(R / "sce_sys" / path, optimize=True)
def inner(name):
    s = (L.OUT / (name + ".svg")).read_text(); b = s.split('viewBox="0 0 ')[1].split('"')[0].split(); return s[s.index(">") + 1:s.rindex("</svg>")], float(b[0]), float(b[1])
head = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {} {}">' + L.NIGHT
grid = "".join(f"M{x} 0V500" for x in range(0, 841, 40)) + "".join(f"M0 {y}H840" for y in range(0, 501, 40)); lines = f'<path d="{grid}" stroke="{C}" stroke-opacity=".08" fill="none"/>'
indexed(meteor.art(), 128, 128, "icon0.png")
t, w, h = inner("umao"); k = 760 / w; d, dw, dh = inner("spdw-factory-umao-dark"); q = 190 / dw
indexed(head.format(840, 500) + '<rect width="840" height="500" fill="url(#p)"/>' + lines + f'<g transform="translate(40 14) scale({k})">{t}</g><g transform="translate(325 458) scale({q})">{d}</g></svg>', 840, 500, "livearea/contents/bg0.png")
indexed(head.format(280, 158) + '<rect width="280" height="158" fill="url(#p)"/>' + lines + meteor.picture(62, 1, 156, bg=False) + '</svg>', 280, 158, "livearea/contents/startup.png")
(R / "sce_sys/livearea/contents/template.xml").write_text('<?xml version="1.0" encoding="utf-8"?>\n<livearea style="a1" format-ver="01.00" content-rev="1">\n  <livearea-background>\n    <image>bg0.png</image>\n  </livearea-background>\n  <gate>\n    <startup-image>startup.png</startup-image>\n  </gate>\n</livearea>\n')
# the pictures that the app shows: the title without its corners, and the meteor
import cairosvg as c
i, x = L.text("uma", 8, 8, 100, 18, 14, L.WHITE); o, x = L.text("0!", x + 14, 8, 100, 18, 14, C)
c.svg2png(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {x + 8:.0f} 116">{L.draw(i + o, 6)}</svg>'.encode(), write_to=str(R / "sce_sys/../data/title.png"), output_height=64)
c.svg2png(meteor.art(bg=False, words=False).encode(), write_to=str(R / "data/meteor.png"), output_width=160)
