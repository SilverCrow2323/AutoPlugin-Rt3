"""The opening of UMAO!: the horse of the icon dances on the spot. Its outline is moved by joints, 16 pictures in a loop.
Also the pieces of the name, one by one. Writes data/dance.png, uma.png, o.png, wing.png"""
import io, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cairosvg
from PIL import Image
import horse
HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); N, S, COLS = 16, 320, 8
def turn(p, c, a):
    a = math.radians(a); x, y = p[0]-c[0], p[1]-c[1]
    return (c[0]+x*math.cos(a)-y*math.sin(a), c[1]+x*math.sin(a)+y*math.cos(a))
def mix(a, b, w): return (a[0]*(1-w)+b[0]*w, a[1]*(1-w)+b[1]*w)
def soft(v): v = max(0, min(1, v)); return v*v*(3-2*v)
B = horse.BODY
RIGHT, LEFT = range(9, 20), range(20, 29)              # hind legs
LOW, HIGH, HEAD = range(31, 44), range(44, 57), list(range(57, 70))+[0, 1]
def pose(i):
    t = i/N*2*math.pi; beat = math.sin(t); two = math.sin(2*t)
    hop = max(0, math.sin((i-10)/4*math.pi))*46 if 10 <= i <= 14 else 0          # one jump in each round
    dip = 13*(1-math.cos(2*t))/2 if not hop else 0                                 # knees, twice in a round
    lean, sway = 7*beat, 13*beat
    hip = (322, 372)
    def torso(p): x, y = turn(p, hip, lean); return (x+sway, y+dip-hop)
    neck, sh1, sh2 = (190, 170), (196, 288), (176, 232)
    lift = {0: max(0, math.sin(t))*24, 1: max(0, -math.sin(t))*24}                 # one hoof, then the other
    def leg(p, side):
        foot = (p[0]+(-8 if side else 8)*(lift[side]/24), p[1]-lift[side]-hop*1.12)
        return mix(foot, torso(p), soft((492-p[1])/112))
    a1, a2 = 19*math.sin(t+.4)-4, -22*math.sin(t+.4)+4; k1, k2 = 26*math.sin(2*t), -26*math.sin(2*t+.6)
    def arm(p, sh, a, knee, k):
        w = soft((sh[0]-p[0])/46); q = turn(p, knee, k*soft((knee[0]+14-p[0])/30) if p[1] > knee[1]-10 else 0)
        return torso(mix(p, turn(q, sh, a), w))
    def head(p, w=1): return torso(turn(p, neck, (9*two-5*beat)*w))
    out = []
    for n, p in enumerate(B):
        q = leg(p, 0) if n in RIGHT else leg(p, 1) if n in LEFT else arm(p, sh1, a1, (118, 312), k1) if n in LOW else arm(p, sh2, a2, (84, 248), k2) if n in HIGH else head(p) if n in HEAD else torso(p)
        out.append(q+tuple(p[2:]))
    mane = [head(p, max(0, min(1, (225-p[1])/90)))+tuple(p[2:]) for p in horse.MANE]
    tail = []
    for p in horse.TAIL:
        d = math.hypot(p[0]-352, p[1]-290)/150; q = turn(p, (352, 290), (20*math.sin(t-1.1*d)+6)*min(1, d*1.4)); tail.append(torso(q)+tuple(p[2:]))
    return out, mane, tail, hop
def picture(i):
    body, mane, tail, hop = pose(i); s = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="-10 -40 560 560" width="{S*2}" height="{S*2}">'
    s += ''.join(f'<path d="{horse.smooth(p)}" fill="{c}"/>' for p, c in ((tail, '#f2f6ff'), (body, '#f2f6ff'), (mane, '#ff35c8')))
    im = Image.open(io.BytesIO(cairosvg.svg2png(bytestring=(s+'</svg>').encode()))).convert('RGBA'); return im.resize((S, S), Image.LANCZOS)
def piece(svg, w, h, name):
    im = Image.open(io.BytesIO(cairosvg.svg2png(bytestring=svg.encode(), output_width=w*2, output_height=h*2))).convert('RGBA').resize((w, h), Image.LANCZOS); im.save(f'{HERE}/data/{name}.png', optimize=True); return im
if __name__ == '__main__':
    sheet = Image.new('RGBA', (S*COLS, S*(N//COLS)))
    for i in range(N): sheet.paste(picture(i), (i % COLS*S, i//COLS*S))
    sheet.quantize(64, method=Image.Quantize.FASTOCTREE).convert('RGBA').save(f'{HERE}/data/dance.png', optimize=True)
    import spdw_logo; g = vars(spdw_logo); horse.lettering(92, 13)          # adds the letters it needs
    for word, color, name in (('UMA', '#ffffff', 'uma'), ('O!', '#ff7a3d', 'o')):
        a, x = g['text'](word, 0, 0, 100, 20, 12, color, 12); W, H = x+56, 150
        if name == 'uma':                     # each letter on a row of its own: they come one at a time
            rows = ''.join(f'<g transform="translate(0 {i*H})">{g["draw"]([l], 13)}</g>' for i, l in enumerate(a))
            piece(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="-20 -25 {W} {H*3}">{rows}</svg>', round(W*1.25), round(H*1.25)*3, name); continue
        piece(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="-20 -25 {W} {H}">{g["draw"](a, 13)}</svg>', round(W*1.25), round(H*1.25), name)
    piece('<svg xmlns="http://www.w3.org/2000/svg" viewBox="-10 -10 420 420"><defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#12e0b4"/><stop offset="1" stop-color="#0b5d78"/></linearGradient></defs><g transform="translate(20 190) rotate(-24)">'+horse.console(330, 142, '#101a30', '#12e0b4', 'url(#g)')+'</g></svg>', 300, 300, 'wing')
