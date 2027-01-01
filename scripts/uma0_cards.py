"""The memories of UMA0! Toolset, 184 x 216, shown at half: the app writes their size on the label. Drawn for this app, no logos."""
import io, os, cairosvg
from PIL import Image
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'AUTOPLUG2', 'imgs', 'uma0'); INK = '#05070e'
T = lambda x, y, s, t, c='#dfe8ff', w='bold', sp=0: f'<text x="{x}" y="{y}" font-family="DejaVu Sans" font-size="{s}" font-weight="{w}" letter-spacing="{sp}" fill="{c}" text-anchor="middle">{t}</text>'
G = '<defs><linearGradient id="b" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#3a4150"/><stop offset=".5" stop-color="#1b1f2a"/><stop offset="1" stop-color="#0d1018"/></linearGradient><linearGradient id="l" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#1d3f86"/><stop offset="1" stop-color="#0c1c44"/></linearGradient><linearGradient id="m" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#8b93a3"/><stop offset=".5" stop-color="#dfe4ee"/><stop offset="1" stop-color="#7d8494"/></linearGradient></defs>'
def sony():  # the proprietary card: upright, rounded, a small step on its left side, a grip on top, the label almost as large as the card
    b = 'M30 8H154Q172 8 172 26V190Q172 208 154 208H30Q12 208 12 190V150L18 144V112L12 106V26Q12 8 30 8Z'
    return (f'<path d="{b}" fill="url(#b)" stroke="#8fa0bd" stroke-width="5" stroke-linejoin="round"/>' + ''.join(f'<rect x="{62 + i * 16}" y="18" width="8" height="12" rx="3" fill="#090b12"/>' for i in range(4))
        + '<rect x="28" y="42" width="128" height="140" rx="8" fill="url(#l)" stroke="#5f8bdc" stroke-width="2"/><rect x="28" y="42" width="128" height="30" rx="8" fill="#12e0b4"/><rect x="28" y="60" width="128" height="12" fill="#12e0b4"/>'
        + T(92, 64, 13, 'MEMORY CARD', INK, sp=.3) + T(92, 198, 12, 'PS VITA', '#aab8d2', sp=3) + '<path d="M84 34L92 40L100 34Z" fill="#aab8d2"/>')
def sd():  # microSD
    b = 'M34 8H122L150 40V72L164 86V196Q164 208 152 208H34Q20 208 20 196V22Q20 8 34 8Z'
    return (f'<path d="{b}" fill="url(#b)" stroke="#8fa0bd" stroke-width="5" stroke-linejoin="round"/>' + ''.join(f'<rect x="{34 + i * 14}" y="18" width="8" height="30" rx="2" fill="#e2b84c"/>' for i in range(6))
        + '<rect x="32" y="66" width="120" height="118" rx="8" fill="#3b1030" stroke="#ff35c8" stroke-width="2"/>' + T(92, 201, 12, 'microSD', '#aab8d2', sp=2))
def usb():
    return ('<rect x="58" y="8" width="68" height="62" rx="4" fill="url(#m)" stroke="#5f6777" stroke-width="4"/><rect x="70" y="24" width="14" height="14" fill="#343a46"/><rect x="100" y="24" width="14" height="14" fill="#343a46"/>'
        '<rect x="30" y="66" width="124" height="142" rx="18" fill="url(#b)" stroke="#8fa0bd" stroke-width="5"/><rect x="44" y="90" width="96" height="92" rx="8" fill="#2a2408" stroke="#ffd23d" stroke-width="2"/>' + T(92, 199, 12, 'USB', '#aab8d2', sp=3))
def other(): return '<rect x="14" y="8" width="156" height="200" rx="18" fill="url(#b)" stroke="#8fa0bd" stroke-width="5"/><rect x="30" y="60" width="124" height="124" rx="8" fill="#16202e" stroke="#7d8ba3" stroke-width="2"/>' + T(92, 44, 15, 'uma0:', '#aab8d2', sp=1)
def none(): return '<rect x="14" y="8" width="156" height="200" rx="18" fill="#0b0f1a" fill-opacity=".7" stroke="#6d7890" stroke-width="4" stroke-dasharray="14 9"/>' + T(92, 132, 64, '?', '#6d7890')
if __name__ == '__main__':
    for f in (sony, sd, usb, other, none):
        s = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 184 216">{G}{f()}</svg>'
        im = Image.open(io.BytesIO(cairosvg.svg2png(bytestring=s.encode(), output_width=552))).convert('RGBA').resize((184, 216), Image.LANCZOS); im.save(f'{OUT}/{f.__name__}.png', optimize=True)
