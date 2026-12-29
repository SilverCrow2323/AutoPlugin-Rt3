#!/usr/bin/env python3
"""explorer.xml and its icons -> rtexplorer.rco and src/ids.h.   build.py FILEMANAGER OUT.rco   (needs pillow)

FILEMANAGER is a copy of github.com/WolffsRoom/FileManager (branch test): its tools/rcoc.py makes the resource.
The icons are drawn here, white on nothing, for this plugin."""
import os, subprocess, sys, tempfile, shutil
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__))
W, D, Z = (255, 255, 255, 255), (255, 255, 255, 120), (0, 0, 0, 0)
BLUE, AMBER, MINT, ROSE, VIOLET = (120, 190, 255, 255), (255, 190, 80, 255), (70, 225, 190, 255), (255, 120, 170, 255), (175, 160, 255, 255)
def page(d, c): # a sheet with a bent corner
    d.polygon([(52, 28), (152, 28), (204, 80), (204, 228), (52, 228)], fill=c); d.polygon([(152, 28), (152, 80), (204, 80)], fill=(255, 255, 255, 150)); d.line([(152, 28), (152, 80), (204, 80)], fill=(20, 30, 45, 255), width=6)
INK = (22, 34, 52, 255)
def folder(d, c=AMBER): d.rounded_rectangle((24, 52, 124, 120), 14, fill=c); d.rounded_rectangle((24, 76, 232, 212), 16, fill=c); d.line([(40, 100), (216, 100)], fill=(255, 255, 255, 130), width=6)
def file(d): page(d, (205, 215, 228, 255))
def text(d): page(d, BLUE); [d.line([(80, y), (x, y)], fill=INK, width=10) for y, x in ((112, 176), (140, 176), (168, 176), (196, 140))]
def image(d): d.rounded_rectangle((28, 48, 228, 208), 18, fill=MINT); d.ellipse((60, 74, 96, 110), fill=W); d.polygon([(44, 192), (108, 116), (150, 164), (174, 138), (212, 192)], fill=INK)
def sound(d): page(d, ROSE); d.ellipse((84, 168, 120, 200), fill=INK); d.rectangle((110, 108, 120, 186), fill=INK); d.polygon([(110, 108), (160, 96), (160, 122), (110, 134)], fill=INK)
def video(d): d.rounded_rectangle((28, 56, 228, 200), 18, fill=ROSE); d.polygon([(104, 92), (104, 164), (166, 128)], fill=W)
def archive(d): folder(d, VIOLET); [d.rectangle((120 + 12 * (k % 2), 84 + 14 * k, 132 + 12 * (k % 2), 98 + 14 * k), fill=INK) for k in range(7)]
def package(d): d.polygon([(128, 24), (224, 74), (224, 182), (128, 232), (32, 182), (32, 74)], fill=MINT); d.line([(32, 74), (128, 126), (224, 74)], fill=INK, width=8); d.line([(128, 126), (128, 232)], fill=INK, width=8)
def plugin(d): d.rounded_rectangle((64, 64, 192, 192), 14, fill=MINT); d.rounded_rectangle((98, 98, 158, 158), 8, fill=INK); [(d.line([(p, 30), (p, 64)], fill=W, width=12), d.line([(p, 192), (p, 226)], fill=W, width=12), d.line([(30, p), (64, p)], fill=W, width=12), d.line([(192, p), (226, p)], fill=W, width=12)) for p in (92, 128, 164)]
def memory(d): d.polygon([(64, 28), (164, 28), (200, 64), (200, 228), (64, 228)], fill=BLUE); [d.rounded_rectangle((x, 46, x + 16, 88), 4, fill=INK) for x in (84, 112, 140)]; d.rounded_rectangle((84, 132, 180, 206), 8, fill=W)
def locked(d): d.arc((78, 30, 178, 150), 180, 360, fill=W, width=20); d.line([(88, 90), (88, 120)], fill=W, width=20); d.line([(168, 90), (168, 120)], fill=W, width=20); d.rounded_rectangle((52, 112, 204, 222), 18, fill=(160, 172, 190, 255)); d.ellipse((114, 146, 142, 174), fill=INK); d.rectangle((122, 164, 134, 198), fill=INK)
def marked(d): d.ellipse((28, 28, 228, 228), fill=(40, 130, 255, 255), outline=W, width=12); d.line([(78, 132), (114, 168), (180, 94)], fill=W, width=24, joint='curve')
ICONS = dict(folder=folder, file=file, text=text, image=image, sound=sound, video=video, archive=archive, package=package, plugin=plugin, memory=memory, locked=locked, marked=marked)
def make(folder_out):
    for name, f in ICONS.items():
        i = Image.new('RGBA', (256, 256), Z); f(ImageDraw.Draw(i)); i.resize((64, 64), Image.LANCZOS).save(f'{folder_out}/{name}.png')
    b = Image.new('RGBA', (16, 256)) # the background, stretched: a whole one would take 2 MB of Settings' memory
    for y in range(256):
        t = y / 255; b.paste(tuple(int(p + (q - p) * t) for p, q in zip((16, 44, 78), (6, 14, 28))) + (255,), (0, y, 16, y + 1))
    b.save(f'{folder_out}/back.png')
if __name__ == '__main__':
    fm, out = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2])
    with tempfile.TemporaryDirectory() as t:
        make(t); shutil.copy(HERE + '/explorer.xml', t)
        subprocess.run([sys.executable, fm + '/tools/rcoc.py', 'compile', t + '/explorer.xml', '-o', out, '-x', HERE + '/../src/ids.h', '--schema', fm + '/tools/rco_schema.json'], check=True)
    print(os.path.getsize(out), 'bytes')
