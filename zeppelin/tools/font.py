# writes src/font.h: Rubik and Exo 2 (SIL OFL 1.1) as 4-bit pictures. Needs pillow
import sys; from PIL import Image,ImageDraw,ImageFont
F=sys.argv[1] if len(sys.argv)>1 else '../AUTOPLUG2/resources/fonts/'
exec(open('tools/strings.py',encoding='utf-8').read())
base=set(map(chr,range(32,127)))|USED|set('«»°·–—’‘“”…•×')|set(chr(c) for c in range(0xC0,0x180) if c<0xD7 or 0xD7<c<0x100 or c in(0x152,0x153))
def var(f,z,w):
    t=ImageFont.truetype(F+f,z)

    return t
out='// Written by tools/font.py from Rubik, Exo 2 and JetBrains Mono, SIL Open Font License 1.1\n#pragma once\n#include <stdint.h>\ntypedef struct { uint16_t code; int8_t x, y; uint8_t w, h, step; uint32_t at; } Glyph;\ntypedef struct { const Glyph *g; int n, line; const uint8_t *px; } Font;\n'
tot=0
MONO=base|set('┌─┐│└┘├┤═║╔╗╚╝█▓▒░▶□')
for name,f,z,w,chars in (('mono','JetBrainsMono.ttf',17,500,MONO),('small','Rubik.ttf',17,400,base),('mid','Rubik.ttf',22,500,base),('big','Exo2.ttf',46,800,set('TAI ZEPPELIN'))):
    t=var(f,z,w); asc,desc=t.getmetrics(); G=[]; P=[]
    for c in sorted(chars):
        b=t.getbbox(c,anchor='ls'); W,H=b[2]-b[0],b[3]-b[1]; at=len(P)
        if W>0 and H>0:
            im=Image.new('L',(W,H)); ImageDraw.Draw(im).text((-b[0],-b[1]),c,255,font=t,anchor='ls'); px=[p>>4 for p in im.getdata()]
            if len(px)&1: px.append(0)
            P+=[px[i]<<4|px[i+1] for i in range(0,len(px),2)]
        else: W=H=0
        G.append((ord(c),b[0],b[1]+asc,W,H,round(t.getlength(c)),at))
    tot+=len(P)
    out+=f'static const uint8_t {name}_px[] = {{'+','.join(map(str,P))+'};\n'+f'static const Glyph {name}_g[] = {{'+','.join('{%d,%d,%d,%d,%d,%d,%d}'%g for g in G)+f'}};\nstatic const Font {name} = {{ {name}_g, {len(G)}, {asc+desc}, {name}_px }};\n'
open('src/font.h','w').write(out); print(tot,'bytes')
