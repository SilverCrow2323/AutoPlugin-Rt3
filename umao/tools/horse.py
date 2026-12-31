"""The mark of UMAO!: a rearing Japanese horse, a console for a wing, the name along its lower side. Drawn for this app."""
import sys; sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__)))
import cairosvg, io, math
from PIL import Image
def smooth(p, k=.5):                      # closed Catmull-Rom; a third value 1 keeps a corner
    n=len(p); s=f'M{p[0][0]} {p[0][1]}'
    for i in range(n):
        a,b,c,d=p[i-1],p[i],p[(i+1)%n],p[(i+2)%n]; t1=0 if len(b)>2 else k/3*1.0; t2=0 if len(c)>2 else k/3*1.0
        s+=f'C{b[0]+(c[0]-a[0])*t1:.1f} {b[1]+(c[1]-a[1])*t1:.1f} {c[0]-(d[0]-b[0])*t2:.1f} {c[1]-(d[1]-b[1])*t2:.1f} {c[0]} {c[1]}'
    return s+'Z'
# body, neck and head, looking left
BODY=[(150,62,1),(166,92),(196,104),(232,138),(262,186),(300,226),(346,268),(368,318),(362,360),(346,384),
      (366,414),(372,430),(356,470),(368,484),(372,498,1),(322,498,1),(328,476),(334,438),(312,414),(286,392),
      (292,420),(272,444),(262,474),(272,486),(276,498,1),(226,498,1),(232,474),(240,436),(254,398),(250,360),
      (232,330),(210,306),(188,296),(150,306),(132,316),(140,346),(134,368),(124,380,1),(98,362,1),(112,348),(104,312),(112,292),(150,274),(164,262),
      (150,250),(118,246),(92,252),(90,282),(80,302),(68,312,1),(46,290,1),(62,280),(64,246),(76,226),(112,218),(150,216),(166,204),
      (164,180),(150,160),(126,158),(104,168),(88,186),(70,184),(58,168),(66,146),(88,120),(112,96),(130,84),(134,62,1),(144,78)]
MANE=[(150,66,1),(178,74),(196,72,1),(200,92),(226,98,1),(226,118),(252,126,1),(250,146),(278,158,1),(272,180),(296,196,1),(282,212),(258,196),(230,160),(196,116),(166,96)]
TAIL=[(352,272),(384,262),(414,276),(428,308),(424,344),(438,378),(470,398,1),(436,404),(452,432,1),(412,414),(384,380),(376,346),(378,318),(360,304)]
EYE=(116,122,5)
def console(w,h,c,edge,glow):             # a handheld of no brand: a screen, a stick and buttons at its sides
    r=h/2
    o=f'<rect x="0" y="0" width="{w}" height="{h}" rx="{r*.86}" fill="{c}" stroke="{edge}" stroke-width="7"/>'
    sx,sw=w*.225,w*.55; o+=f'<rect x="{sx}" y="{h*.12}" width="{sw}" height="{h*.76}" rx="6" fill="{glow}"/>'
    o+=f'<g fill="{edge}"><circle cx="{w*.115}" cy="{h*.66}" r="{h*.09}"/><rect x="{w*.115-4}" y="{h*.24}" width="8" height="{h*.26}" rx="2"/><rect x="{w*.115-h*.13}" y="{h*.37-4}" width="{h*.26}" height="8" rx="2"/>'
    for a in range(4): o+=f'<circle cx="{w*.885+h*.10*math.cos(a*math.pi/2):.1f}" cy="{h*.37+h*.10*math.sin(a*math.pi/2):.1f}" r="{h*.045}"/>'
    return o+f'<circle cx="{w*.885}" cy="{h*.66}" r="{h*.09}"/></g>'
def lettering(size,edge):
    import spdw_logo; g=vars(spdw_logo); g['G']['M']=(84,'M0 100V0L42 62L84 0V100'); g['G']['!']=(0,'M0 0V60M0 100V100.1')
    a,x=g['text']('UMA',0,0,size,size*.2,size*.12,'#ffffff',12); b,x2=g['text']('O!',x+size*.12,0,size,size*.2,size*.12,'#ff7a3d',12)
    return g['draw'](a+b,edge),x2
def art(bg=True, words=True):
    ang=-24; t,tw=lettering(92,13)
    s='<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512"><defs><radialGradient id="n" cx=".5" cy=".35" r=".8"><stop offset="0" stop-color="#1b2a4a"/><stop offset="1" stop-color="#070a14"/></radialGradient><linearGradient id="g" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#12e0b4"/><stop offset="1" stop-color="#0b5d78"/></linearGradient></defs>'
    if bg: s+='<rect width="512" height="512" fill="url(#n)"/><g stroke="#12e0b4" stroke-opacity=".08">'+''.join(f'<path d="M{x} 0V512M0 {x}H512"/>' for x in range(0,512,32))+'</g>'
    if bg: s+='<circle cx="256" cy="256" r="243" fill="none" stroke="#ff7a3d" stroke-width="12"/>'
    s+='<g transform="translate(40 26) scale(.86)">'
    s+=f'<g transform="translate(178 200) rotate({ang})">{console(330,142,"#101a30","#12e0b4","url(#g)")}</g>'
    for black in (1,0):
        c='#05070e' if black else '#f2f6ff'; e=f' stroke="{c}" stroke-width="{18 if black else 0}" stroke-linejoin="round"'
        s+=f'<g fill="{c}"{e}><path d="{smooth(BODY)}"/><path d="{smooth(TAIL)}"/></g>'
        if not black: s+=f'<path d="{smooth(MANE)}" fill="#ff35c8"/>'
        else: s+=f'<path d="{smooth(MANE)}" fill="{c}"{e}/>'
    if words: s+=f'<g transform="translate({512-tw*.97-32} 420) rotate({ang}) scale(.97)">{t}</g>'
    return s+'</g></svg>'

def picture(x, y, size, **k):                # inside another drawing
    return art(**k).replace('<svg ', f'<svg x="{x}" y="{y}" width="{size}" height="{size}" ', 1)
