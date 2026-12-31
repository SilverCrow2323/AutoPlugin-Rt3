"""The opening of UMAO!: the memory card falls and its flame moves, 16 pictures in a loop. Also the pieces of the name,
one by one. Writes data/fall.png, uma.png, o.png"""
import io, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cairosvg
from PIL import Image
import meteor, spdw_logo
HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); N, S, COLS = 16, 320, 8
def picture(i):
    im = Image.open(io.BytesIO(cairosvg.svg2png(bytestring=meteor.art(bg=False, words=False, wob=math.sin(i / N * 2 * math.pi)).encode(), output_width=S * 2))).convert('RGBA'); return im.resize((S, S), Image.LANCZOS)
def piece(svg, w, h, name):
    im = Image.open(io.BytesIO(cairosvg.svg2png(bytestring=svg.encode(), output_width=w * 2, output_height=h * 2))).convert('RGBA').resize((w, h), Image.LANCZOS); im.save(f'{HERE}/data/{name}.png', optimize=True)
if __name__ == '__main__':
    sheet = Image.new('RGBA', (S * COLS, S * (N // COLS)))
    for i in range(N): sheet.paste(picture(i), (i % COLS * S, i // COLS * S))
    sheet.quantize(96, method=Image.Quantize.FASTOCTREE).convert('RGBA').save(f'{HERE}/data/fall.png', optimize=True)
    for word, color, name in (('uma', '#ffffff', 'uma'), ('0!', '#ff7a3d', 'o')):
        a, x = meteor.lettering(word, 100, 20, 12, color); W, H = x + 56, 150
        rows = ''.join(f'<g transform="translate(0 {i * H})">{spdw_logo.draw([l], 13)}</g>' for i, l in enumerate(a)) if name == 'uma' else spdw_logo.draw(a, 13); n = 3 if name == 'uma' else 1
        piece(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="-20 -25 {W} {H * n}">{rows}</svg>', round(W * 1.25), round(H * 1.25) * n, name)
