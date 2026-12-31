"""The mark of UMAO!: a small memory card of a handheld that falls like a meteor, "uma0! Launcher" under it. Drawn for this app."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import math
CYAN, MAGENTA, ORANGE, YELLOW, INK = "#12e0b4", "#ff35c8", "#ff7a3d", "#ffd23d", "#05070e"
# letters that only this name needs: lower case, on the same height of 100
MORE = {"u": (52, "M0 36V80Q0 100 20 100H32Q52 100 52 80V36M52 80V100"), "m": (88, "M0 100V36M0 58Q4 36 24 36Q44 36 44 58V100M44 58Q48 36 68 36Q88 36 88 58V100"),
        "a": (52, "M4 36H34Q52 36 52 54V100M52 64H18Q0 64 0 82Q0 100 18 100H34Q52 100 52 82"), "0": (62, "M20 0H42Q62 0 62 20V80Q62 100 42 100H20Q0 100 0 80V20Q0 0 20 0Z"),
        "!": (0, "M0 0V62M0 100V100.1"), "n": (50, "M0 100V36M0 58Q4 36 28 36Q50 36 50 58V100"), "c": (46, "M46 46Q42 36 28 36H18Q0 36 0 54V82Q0 100 18 100H28Q42 100 46 90"),
        "1": (30, "M0 22L30 0V100"), "6": (62, "M54 0L6 56M20 44H42Q62 44 62 64V80Q62 100 42 100H20Q0 100 0 80V64Q0 44 20 44Z"),
        "h": (50, "M0 0V100M0 58Q4 36 28 36Q50 36 50 58V100"), "e": (52, "M0 68H52V54Q52 36 34 36H18Q0 36 0 54V82Q0 100 18 100H46")}
def lettering(s, size, w, gap, color):
    import spdw_logo; g = vars(spdw_logo); g["G"].update(MORE); return g["text"](s, 0, 0, size, w, gap, color)
def names(big=92, small=46):
    import spdw_logo
    a, x = lettering("uma", big, big * .2, big * .12, "#ffffff"); b, y = lettering("0!", big, big * .2, big * .12, ORANGE)
    b = spdw_logo.shift(b, round(x + big * .12, 1), 0, ORANGE); l, z = lettering("Launcher", small, small * .17, small * .12, CYAN)
    return a + b, x + big * .12 + y, l, z
def card(edge=0):
    """180 x 210, upright: the cut corner, the grip on its top, the label, the contacts seen as teeth below"""
    body = "M18 0H128L180 48V192Q180 210 162 210H18Q0 210 0 192V18Q0 0 18 0Z"
    if edge: return f'<path d="{body}" fill="{INK}" stroke="{INK}" stroke-width="{edge}" stroke-linejoin="round"/>'
    s = f'<path d="{body}" fill="#17315f" stroke="#7fb4ff" stroke-width="8" stroke-linejoin="round"/>'
    s += '<path d="M30 20H112" stroke="#7fb4ff" stroke-width="9" stroke-linecap="round" opacity=".7"/>'
    s += f'<rect x="22" y="58" width="136" height="98" rx="10" fill="#0b1020"/><rect x="22" y="58" width="136" height="22" rx="10" fill="{CYAN}"/><rect x="22" y="70" width="136" height="10" fill="{CYAN}"/>'
    import spdw_logo; t, x = lettering("16", 46, 9, 7, "#ffffff"); s += f'<g transform="translate(38 94)">{spdw_logo.draw(t, 0)}</g>'
    s += ''.join(f'<rect x="{26 + i * 23}" y="172" width="13" height="26" rx="3" fill="{YELLOW}"/>' for i in range(6)); return s
def flame(w, l, wob=0):
    """behind the card, from its upper side to the right and up; along +x, w half of its width"""
    k = wob * 10
    return f'M0 {-w}C{l*.35} {-w*1.25} {l*.55} {-w*.5+k} {l} {-w*.62+k}C{l*.8} {-w*.2} {l*.86} {-w*.12-k} {l*1.18} {w*.05-k}C{l*.8} {w*.12} {l*.82} {w*.34+k} {l*.94} {w*.7+k}C{l*.55} {w*.55} {l*.35} {w*1.25} 0 {w}Q{-w*.9} 0 0 {-w}Z'
def meteor(wob=0, black=True):
    s = '<g transform="translate(196 262) rotate(-40)">'; layers = ((124, 268, MAGENTA), (100, 214, ORANGE), (72, 158, YELLOW))
    if black: s += f'<path d="{flame(124, 268, wob)}" fill="{INK}" stroke="{INK}" stroke-width="20" stroke-linejoin="round"/>'
    for n, (w, l, c) in enumerate(layers): s += f'<path d="{flame(w, l * (1 + .07 * math.sin(wob * 3 + n)), wob * (1 - 2 * (n % 2)))}" fill="{c}"/>'
    s += '</g><g transform="translate(182 276) rotate(24) scale(.98) translate(-90 -105)">' + (card(20) if black else '') + card() + '</g>'
    for x, y, r, c in ((372, 236, 9, YELLOW), (420, 190, 6, "#ffffff"), (300, 70, 7, ORANGE), (236, 44, 5, "#ffffff"), (446, 262, 5, MAGENTA)):
        d = wob * 14; s += f'<circle cx="{x + d}" cy="{y - d}" r="{r}" fill="{c}"/>'
    return s
def art(bg=True, words=True, wob=0):
    import spdw_logo
    s = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512"><defs><radialGradient id="n" cx=".5" cy=".35" r=".8"><stop offset="0" stop-color="#1b2a4a"/><stop offset="1" stop-color="#070a14"/></radialGradient></defs>'
    if bg: s += '<rect width="512" height="512" fill="url(#n)"/><g stroke="#12e0b4" stroke-opacity=".08">' + ''.join(f'<path d="M{x} 0V512M0 {x}H512"/>' for x in range(0, 512, 32)) + '</g>'
    s += f'<g transform="translate({92 if words else 28} {8 if words else 18}) scale({.64 if words else .98})">{meteor(wob)}</g>'
    if words:
        a, w, l, z = names(); k = 340 / w; q = 236 / z
        s += f'<g transform="translate({256 - 170} 268) scale({k:.3f})">{spdw_logo.draw(a, 12)}</g><g transform="translate({256 - 118} 382) scale({q:.3f})">{spdw_logo.draw(l, 8)}</g>'
    if bg: s += f'<circle cx="256" cy="256" r="243" fill="none" stroke="{ORANGE}" stroke-width="12"/>'
    return s + '</svg>'
def picture(x, y, size, **k): return art(**k).replace('<svg ', f'<svg x="{x}" y="{y}" width="{size}" height="{size}" ', 1)
