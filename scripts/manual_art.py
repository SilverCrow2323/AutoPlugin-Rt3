#!/usr/bin/env python3
"""Cover, titles, opening pages and charts of the manual (README.md, README.it.md): python3 scripts/manual_art.py
Needs playwright with a Chrome, cairosvg and pillow. The screenshots come from tests/manual_shots.py."""
import base64, collections, io, pathlib, re, sys
from PIL import Image
ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "docs/manual"
src = (ROOT / "scripts/logo.py").read_text().split("def main():")[0]
L = {"__file__": str(ROOT / "scripts/logo.py")}
exec(src, L)
L["OUT"] = OUT
L["G"]["M"] = (84, "M0 100V0L42 62L84 0V100")
L["G"]["B"] = (64, "M0 0V100H42Q64 100 64 78V70Q64 50 44 50H0M44 50Q60 50 60 32V22Q60 0 40 0H0")
MINT, MAGENTA, VIOLET, AMBER, BLUE, CORAL, LIME = "#12e0b4", "#ff35c8", "#8c7bff", "#ffab2e", "#3da9ff", "#ff6a55", "#a8e33c"
CATS = [("HOME", "Home screen", "Schermata home"), ("GAMES", "Games", "Giochi"), ("CONTROLS", "Controls", "Controlli"), ("NETWORK", "Network and USB", "Rete e USB"), ("ESSENTIAL", "Essentials", "Essenziali"),
        ("PERF", "Performance", "Prestazioni"), ("SYSTEM", "System", "Sistema"), ("SCREEN", "Display", "Schermo"), ("STORAGE", "Storage", "Memorie"), ("LIBRARY", "Libraries", "Librerie")]

# ---- the sections: key, colour, icon (paths on 200 x 200: a white part and a part of the colour)
def st(d, c, w=13): return f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round"/>'
def gear():
    import math
    return "".join(f"M{100 + 62 * math.cos(a):.0f} {100 + 62 * math.sin(a):.0f}L{100 + 84 * math.cos(a):.0f} {100 + 84 * math.sin(a):.0f}" for a in [i * math.pi / 4 for i in range(8)])
ICON = {
    "home": lambda c: st("M24 100L100 32L176 100M46 88V170H154V88", "#fff") + st("M84 170V124H116V170", c),
    "plugins": lambda c: st("M30 72H66C54 44 72 28 90 28C108 28 126 44 114 72H150V104C176 94 188 110 188 126C188 142 176 158 150 148V176H30V140C58 150 70 138 70 124C70 110 58 98 30 108Z", "#fff") + st("M92 124H92.1", c, 26),
    "apps": lambda c: st("M28 28H84V84H28ZM116 28H172V84H116ZM28 116H84V172H28Z", "#fff") + st("M144 118V170M118 144H170", c),
    "games": lambda c: st("M62 54H138C172 54 188 86 188 112C188 138 172 150 158 146C142 142 136 126 124 126H76C64 126 58 142 42 146C28 150 12 138 12 112C12 86 28 54 62 54Z", "#fff") + st("M62 78V106M48 92H76M132 84H132.1M150 100H150.1", c),
    "psp": lambda c: st("M100 18A82 82 0 1 0 100 182A82 82 0 1 0 100 18Z", "#fff") + st("M100 78A22 22 0 1 0 100 122A22 22 0 1 0 100 78ZM100 44A56 56 0 0 1 150 76", c),
    "console": lambda c: st("M128 24C104 20 80 38 80 66C80 74 82 80 84 86L26 144C16 156 18 168 26 176C34 184 46 184 56 174L114 116C120 118 126 120 134 120C162 120 180 96 176 72L146 100L112 88L100 54Z", "#fff") + st("M44 156H44.1", c, 18),
    "settings": lambda c: st("M100 46A54 54 0 1 0 100 154A54 54 0 1 0 100 46Z" + gear(), "#fff") + st("M100 80A20 20 0 1 0 100 120A20 20 0 1 0 100 80Z", c)}
SECTIONS = [
 ("home", MINT, "HOME", "HOME", "The six doors, and everything the Vita wants to tell you.", "Le sei porte, e tutto quello che la Vita ha da dirti.", "home",
  [(0.360, 0.130, "The chosen section, with its numbers"), (0.125, 0.325, "The other five, one press away"), (0.335, 0.550, "Room left on the memories"), (0.335, 0.720, "State of your config, always in sight"), (0.785, 0.905, "Triangle: the newsletter")],
  [(0.360, 0.130, "Il reparto scelto, con i suoi numeri"), (0.125, 0.325, "Gli altri cinque, a un tasto"), (0.335, 0.550, "Lo spazio sulle memorie"), (0.335, 0.720, "Lo stato della config, sempre in vista"), (0.785, 0.905, "Triangolo: la newsletter")]),
 ("plugins", MAGENTA, "PLUGINS", "PLUGIN", "Find it, install it, move it, understand it.", "Trovalo, installalo, spostalo, capiscilo.", "catalogue",
  [(0.900, 0.130, "Tabs: L and R"), (0.245, 0.222, "The box of the essentials"), (0.330, 0.278, "Folders: one topic, one page"), (0.012, 0.345, "Green light: installed"), (0.985, 0.345, "State or version of each one"), (0.220, 0.860, "What it does, in your language")],
  [(0.900, 0.130, "Schede: L e R"), (0.245, 0.222, "Il riquadro degli essenziali"), (0.330, 0.278, "Cartelle: un tema, una pagina"), (0.012, 0.345, "Luce verde: installato"), (0.985, 0.345, "Stato o versione di ognuno"), (0.220, 0.860, "Cosa fa, nella tua lingua")]),
 ("apps", BLUE, "APPS", "APP", "Tools from their authors, and the files of your games in order.", "Strumenti presi dagli autori, e i file dei tuoi giochi in ordine.", "appcat",
  [(0.880, 0.130, "Kinds: tools, installers, stores"), (0.010, 0.400, "A card for each app"), (0.445, 0.745, "Already here, and its version"), (0.130, 0.860, "What the chosen one is for")],
  [(0.880, 0.130, "Tipi: strumenti, installer, store"), (0.010, 0.400, "Una scheda per ogni app"), (0.445, 0.745, "Già presente, e la versione"), (0.130, 0.860, "A cosa serve quella scelta")]),
 ("games", LIME, "GAMES", "GIOCHI", "Every game with the plugins made for it, and nothing else.", "Ogni gioco con i plugin fatti per lui, e nient'altro.", "games",
  [(0.800, 0.130, "Catalogue, or only your games"), (0.290, 0.220, "Official apps brought back"), (0.010, 0.650, "Found on your Vita"), (0.800, 0.775, "Installed or not"), (0.360, 0.955, "Square: only the games you have")],
  [(0.800, 0.130, "Catalogo, o solo i tuoi giochi"), (0.290, 0.220, "App ufficiali riportate in vita"), (0.010, 0.650, "Trovati sulla tua Vita"), (0.800, 0.775, "Installato o no"), (0.360, 0.955, "Quadrato: solo i giochi che hai")]),
 ("psp", VIOLET, "PSP", "PSP", "Adrenaline ready in one go, bubbles included.", "Adrenaline pronta in un colpo solo, bolle comprese.", "setup",
  [(0.270, 0.130, "The whole recipe, before it starts"), (0.985, 0.210, "Tick only what you want"), (0.010, 0.385, "What is there already is skipped"), (0.330, 0.715, "One press: step after step")],
  [(0.270, 0.130, "Tutta la ricetta, prima di partire"), (0.985, 0.210, "Spunta solo quello che vuoi"), (0.010, 0.385, "Quello che c'è già si salta"), (0.330, 0.715, "Un tasto: un passo dopo l'altro")]),
 ("console", AMBER, "CONSOLE", "CONSOLE", "Memories, speed, saves, logs: the workshop.", "Memorie, velocità, salvataggi, log: l'officina.", "sd",
  [(0.440, 0.140, "Model, firmware, what is in the slot"), (0.455, 0.280, "The memories, and how full they are"), (0.800, 0.195, "One driver for the microSD, or none"), (0.800, 0.495, "Faster memory: choose one"), (0.985, 0.820, "What the choice means")],
  [(0.440, 0.140, "Modello, firmware, cosa c'è nello slot"), (0.455, 0.280, "Le memorie, e quanto sono piene"), (0.800, 0.195, "Un driver per la microSD, o nessuno"), (0.800, 0.495, "Memoria più veloce: scegline una"), (0.985, 0.820, "Cosa comporta la scelta")]),
 ("settings", CORAL, "SETTINGS", "IMPOSTAZIONI", "Make it speak your language and look your way.", "Falla parlare come te e vestila come vuoi.", "themes",
  [(0.290, 0.130, "Themes, home pages, effects"), (0.790, 0.210, "Nine themes"), (0.790, 0.385, "Left and right change it on the spot"), (0.870, 0.555, "Sounds, all in one switch"), (0.735, 0.955, "Select: the quick panel")],
  [(0.290, 0.130, "Temi, home, effetti"), (0.790, 0.210, "Nove temi"), (0.790, 0.385, "Sinistra e destra cambiano al volo"), (0.870, 0.555, "Suoni, tutti in un interruttore"), (0.735, 0.955, "Select: il pannello rapido")])]
SECTIONS = [dict(zip(("id", "c", "en", "it", "sub_en", "sub_it", "shot", "pin_en", "pin_it"), s)) for s in SECTIONS]


def title(s, lang):
    """The title of a section: icon and letters between the corners of SPDW Factory, transparent."""
    text, draw, corners, glitch = L["text"], L["draw"], L["corners"], L["glitch"]
    H, h, x = 300, 128, 300
    i, x = text(s[lang], x, 86, h, 23, 22, "#ffffff")
    W = round(x + 84)
    icon = f'<g transform="translate(76 66) scale(.84)"><g stroke-opacity="1">{ICON[s["id"]](s["c"]).replace("stroke-width=" + chr(34) + "13", "stroke-width=" + chr(34) + "31").replace("#fff", "#000").replace(s["c"], "#000")}</g>{ICON[s["id"]](s["c"])}</g>'
    line = f'<path d="M300 246H{W - 84}" stroke="{s["c"]}" stroke-width="7" stroke-linecap="round"/>'
    L["save"](f'title-{s["id"]}-{lang}', W, H, draw(corners(30, 30, W - 30, H - 30, 60, 10), 8) + glitch(draw(i, 10), W, H, [(124, 131, 12), (176, 182, -13)]) + icon + line, round(W * 1.0))
    (OUT / f'title-{s["id"]}-{lang}.svg').unlink()


def uri(p, w=None):
    im = Image.open(p).convert("RGBA")
    if w: im = im.resize((w, im.height * w // im.width), Image.LANCZOS)
    b = io.BytesIO(); im.save(b, "PNG")
    return "data:image/png;base64," + base64.b64encode(b.getvalue()).decode()
def font(n): return base64.b64encode((ROOT / f"AUTOPLUG2/resources/fonts/{n}.ttf").read_bytes()).decode()
CSS = "".join(f"@font-face{{font-family:{n};src:url(data:font/ttf;base64,{font(f)})}}" for n, f in (("Exo", "Exo2"), ("Rubik", "Rubik"), ("Mono", "JetBrainsMono"))) + """
*{box-sizing:border-box;margin:0;padding:0}body{width:1600px;background:#070a14;color:#eaf2fb;font-family:Rubik;overflow:hidden}
.page{position:relative;width:1600px;overflow:hidden;background:radial-gradient(1100px 700px at 78% 12%,color-mix(in srgb,var(--c) 24%,transparent),transparent 70%),linear-gradient(160deg,#0b1222,#060811 70%)}
.grid{position:absolute;inset:0;background-image:linear-gradient(#ffffff09 1px,transparent 1px),linear-gradient(90deg,#ffffff09 1px,transparent 1px);background-size:40px 40px}
.mono{font-family:Mono;letter-spacing:.08em}.exo{font-family:Exo;font-weight:900}
.shot{border:3px solid var(--c);box-shadow:18px 18px 0 #000a,0 0 70px color-mix(in srgb,var(--c) 45%,transparent);display:block}
.pin{position:absolute;width:44px;height:44px;margin:-22px;border-radius:50%;background:var(--c);color:#060811;font:900 24px Exo;display:grid;place-items:center;border:3px solid #060811;box-shadow:0 0 0 2px var(--c)}
"""
def circuit(seed, c, w, h):
    import random
    r = random.Random(seed); o = ""
    for _ in range(26):
        x, y = r.randrange(0, w, 20), r.randrange(0, h, 20); d = f"M{x} {y}"; e = f'<circle cx="{x}" cy="{y}" r="4" fill="{c}"/>'
        for _ in range(3): a = r.choice((80, 140, 200)); b = r.choice((-40, 0, 40)); d += f"h{a}l{abs(b)} {b}"; x += a + abs(b); y += b
        o += f'<path d="{d}" fill="none" stroke="{c}" stroke-width="2"/>{e}'
    return f'<svg style="position:absolute;inset:0;opacity:.16" width="{w}" height="{h}">{o}</svg>'


def opening(n, s, lang):
    it = lang == "it"; img = uri(OUT / f'{s["shot"]}-{lang}.png'); w, h = 1000, 567
    pins = "".join(f'<div class="pin" style="left:{x * w}px;top:{y * h}px">{i}</div>' for i, (x, y, _) in enumerate(s["pin_" + lang], 1))
    legend = "".join(f'<div style="display:flex;gap:18px;align-items:flex-start;margin-bottom:17px"><b style="flex:none;font:900 26px/34px Exo;color:#060811;background:var(--c);width:36px;text-align:center">{i}</b><span style="font-size:26px;line-height:34px">{t}</span></div>' for i, (_, _, t) in enumerate(s["pin_" + lang], 1))
    return f'''<div class="page" style="--c:{s["c"]};height:860px"><div class="grid"></div>{circuit(n, s["c"], 1600, 860)}
    <div class="exo" style="position:absolute;right:26px;top:-74px;font-size:430px;line-height:1;color:transparent;-webkit-text-stroke:3px color-mix(in srgb,var(--c) 55%,transparent)">{n:02d}</div>
    <div class="mono" style="position:absolute;left:60px;top:44px;font-size:21px;color:var(--c)">AUTOPLUGIN Rt:3 &nbsp;/&nbsp; {"SEZIONE" if it else "SECTION"} {n:02d} &nbsp;/&nbsp; {s[lang]}</div>
    <div class="exo" style="position:absolute;left:60px;top:80px;width:1130px;font-size:50px;line-height:1.08">{s["sub_" + lang]}</div>
    <div style="position:absolute;left:60px;top:226px;width:{w}px;height:{h}px"><img class="shot" src="{img}" width="{w}" height="{h}">{pins}</div>
    <div style="position:absolute;left:1118px;top:330px;width:432px">{legend}</div>
    <div class="mono" style="position:absolute;right:50px;bottom:22px;font-size:18px;color:#8aa0b8">SPDW FACTORY LAB</div></div>'''


def letters(s, h, c="#fff", edge=0):
    i, x = L["text"](s, edge + 4, edge + 4, h, h * .18, h * .15, c)
    return i, x + edge + 4
def cover(lang, n):
    it = lang == "it"
    a, x = letters("AUTOPLUGIN", 150, "#ffffff", 10); r, x2 = L["text"]("Rt:", x + 26, 14, 150, 22, 16, MINT, 12); t, x3 = L["text"]("3", x2 + 18, -34 + 14, 210, 38, 0, "#ffffff", 12)
    mast = f'<svg viewBox="-10 -40 {x3 + 40:.0f} 240" width="1500">{L["glitch"](L["draw"](a, 10), 1700, 260, [(62, 70, 13), (120, 126, -14)]).replace("g1","m1").replace("g2","m2").replace("g3","m3").replace("g4","m4").replace("g5","m5")}{L["draw"](r, 9)}{L["draw"](L["shift"](t, -9, 0, MAGENTA) + L["shift"](t, 9, 0, MINT) + t, 9)}</svg>'
    lab, lx = L["text"]("SPDW FACT", 4, 12, 60, 11, 8, "#fff"); o, lx = L["text"]("@", lx + 8, 12, 60, 11, 8, MAGENTA); y, lx = L["text"]("RY", lx + 8, 12, 60, 11, 8, "#fff"); label = f'<svg viewBox="0 0 {lx + 8:.0f} 84" width="300">{L["draw"](lab + o + y, 0)}</svg>'
    line = lambda top, side, c, big, small: f'<div style="position:absolute;top:{top}px;{side}:56px;width:400px;text-align:{side}"><div class="exo" style="font-size:47px;line-height:1.02;color:{c};text-shadow:4px 4px 0 #000">{big}</div><div style="font-size:23px;line-height:30px;margin-top:8px;text-shadow:0 0 8px #000,2px 2px 0 #000">{small}</div></div>'
    bars = "".join(f'<i style="display:block;width:{w}px;height:66px;background:#000;margin-right:{g}px"></i>' for w, g in zip((3, 1, 5, 2, 2, 6, 1, 3, 4, 1, 2, 5, 3, 1, 4, 2), (3, 4, 2, 5, 3, 2, 4, 3, 2, 5, 3, 2, 4, 3, 2, 3)))
    return f'''<div class="page" style="--c:{MINT};height:1100px;background:radial-gradient(900px 620px at 50% 62%,#12e0b455,transparent 70%),radial-gradient(700px 500px at 92% 20%,#ff35c844,transparent 70%),linear-gradient(170deg,#0c1428,#05070e 75%)"><div class="grid"></div>{circuit(7, MINT, 1600, 1100)}{circuit(11, MAGENTA, 1600, 1100)}
    <div class="mono" style="position:absolute;left:0;right:0;top:0;height:46px;background:{MINT};color:#05070e;font-size:21px;font-weight:700;display:flex;justify-content:space-between;align-items:center;padding:0 56px"><span>{"IL MANUALE" if it else "THE MANUAL"}</span><span>PS VITA &nbsp;·&nbsp; PLAYSTATION TV &nbsp;·&nbsp; PSP</span><span>SPDW FACTORY LAB</span></div>
    <div style="position:absolute;left:50px;top:66px">{mast}</div>
    <div style="position:absolute;left:432px;top:400px;width:736px;transform:rotate(-7deg)">
      <div style="position:absolute;left:-150px;top:-40px;width:1036px;height:500px;border-radius:236px;background:linear-gradient(150deg,#1c2740,#0a0f1c 60%);border:5px solid #2a3a58;box-shadow:0 60px 120px #000,0 0 120px #12e0b455"></div>
      <div style="position:absolute;left:-104px;top:96px;width:74px;height:26px;background:#3b4d70;border-radius:5px;box-shadow:0 0 0 1px #0008"></div><div style="position:absolute;left:-80px;top:72px;width:26px;height:74px;background:#3b4d70;border-radius:5px"></div>
      <div style="position:absolute;left:-100px;top:240px;width:66px;height:66px;border-radius:50%;background:#26334f;border:5px solid #4a5e86"></div><div style="position:absolute;left:770px;top:240px;width:66px;height:66px;border-radius:50%;background:#26334f;border:5px solid #4a5e86"></div>
      {"".join(f'<div style="position:absolute;left:{787 + dx}px;top:{93 + dy}px;width:32px;height:32px;border-radius:50%;background:#26334f;border:4px solid {c}"></div>' for dx, dy, c in ((0, -34, MINT), (34, 0, CORAL), (0, 34, BLUE), (-34, 0, MAGENTA)))}
      <img src="{uri(OUT / f"home-{lang}.png")}" width="736" style="position:relative;display:block;border-radius:6px;box-shadow:0 0 0 7px #05070e,0 0 60px #12e0b477"></div>
    {line(330, "left", MAGENTA, f"{n['vita']} PLUGIN" + ("" if it else "S"), "Ognuno col suo perché, e con chi litiga" if it else "Each with its reason, and who it fights with")}
    {line(880, "left", AMBER, "LA VITA NON PARTE?" if it else "WILL NOT START?", "Tai Zeppelin trova il colpevole, dice perché e lo ferma" if it else "Tai Zeppelin finds the culprit, says why and stops it")}
    {line(330, "right", BLUE, f"{n['apps']} APP" + ("" if it else "S"), "Prese dagli autori, sempre aggiornate" if it else "From their authors, always up to date")}
    {line(880, "right", VIOLET, "ADRENALINE<br>" + ("IN UN COLPO" if it else "IN ONE GO"), "PSP e PS1, bolle comprese" if it else "PSP and PS1, bubbles included")}
    <div style="position:absolute;left:640px;bottom:34px;width:320px;text-align:center">{label}<div style="display:inline-flex;background:#fff;padding:8px 14px 6px;margin-top:8px">{bars}</div></div></div>'''


def numbers():
    t = lambda f: (ROOT / f"AUTOPLUG2/plugins/{f}.lua").read_text(encoding="utf-8")
    cats = collections.Counter(re.findall(r'\bcat = "(\w+)"', t("plugins")))
    return dict(vita=len(re.findall(r"^\{ name", t("plugins"), re.M)), apps=len(re.findall(r"^\s*\{ ?(?:name|id) = ", t("apps"), re.M)), psp=len(re.findall(r"^\s*\{ ?(?:name|id) = ", t("psp"), re.M)), cats=cats,
                pairs=len(re.findall(r'^\t\{ "[^"]+", "[^"]+", \d \},', (ROOT / "zeppelin/src/clash.h").read_text(), re.M)), langs=len([p for p in (ROOT / "AUTOPLUG2/lang").glob("*.lua") if p.stem.isupper()]))
def chart(lang, n):
    it = lang == "it"; top = max(n["cats"].values()); cols = (MINT, LIME, BLUE, VIOLET, MAGENTA, CORAL, AMBER, MINT, BLUE)
    rows = "".join(f'<div style="display:flex;align-items:center;height:52px"><span style="width:290px;text-align:right;padding-right:22px;font-size:25px">{i if it else e}</span><i style="display:block;height:30px;width:{n["cats"][k] / top * 590:.0f}px;background:repeating-linear-gradient(90deg,{c} 0 13px,transparent 13px 17px)"></i><b class="exo" style="font-size:30px;margin-left:16px;color:{c}">{n["cats"][k]}</b></div>' for (k, e, i), c in zip(sorted(CATS, key=lambda x: -n["cats"][x[0]]), cols))
    box = lambda v, a, c: f'<div style="width:245px;height:205px;border:2px solid {c};background:#0a1120;padding:22px 24px"><div class="exo" style="font-size:80px;line-height:1;color:{c}">{v}</div><div style="font-size:22px;line-height:27px;margin-top:10px">{a}</div></div>'
    return f'''<div class="page" style="--c:{MINT};height:600px"><div class="grid"></div><div class="mono" style="position:absolute;left:60px;top:34px;font-size:21px;color:{MINT}">{"IL CATALOGO IN NUMERI" if it else "THE CATALOGUE IN NUMBERS"}</div>
    <div style="position:absolute;left:20px;top:84px;width:1010px">{rows}</div><div style="position:absolute;left:1036px;top:100px;width:520px;display:flex;flex-wrap:wrap;gap:24px">
    {box(n["vita"], "plugin per la Vita" if it else "plugins for the Vita", MAGENTA)}{box(n["psp"], "plugin per Adrenaline" if it else "plugins for Adrenaline", VIOLET)}{box(n["apps"], "app e installer" if it else "apps and installers", BLUE)}{box(n["pairs"], "coppie che non vanno insieme" if it else "pairs that do not go together", CORAL)}</div></div>'''
def collage(name, shots, lang, c):
    cells = "".join(f'<img class="shot" src="{uri(OUT / f"{s}-{lang}.png", 720)}" width="700" style="position:absolute;left:{x}px;top:{y}px">' for s, x, y in shots)
    return f'<div class="page" style="--c:{c};height:{max(y for _, _, y in shots) + 460}px"><div class="grid"></div>{circuit(len(name), c, 1600, 1000)}{cells}</div>'


def main():
    from playwright.sync_api import sync_playwright
    n = numbers(); print(n)
    with sync_playwright() as p:
        b = p.chromium.launch(executable_path="/usr/bin/google-chrome", args=["--no-sandbox"]); pg = b.new_page(viewport={"width": 1600, "height": 1100})
        def shot(name, body, w=1600):
            pg.set_content(f"<meta charset=utf-8><style>{CSS}</style>{body}"); pg.wait_for_timeout(250)
            im = Image.open(io.BytesIO(pg.locator(".page").screenshot())).convert("RGB"); im.quantize(256, dither=Image.NONE).save(OUT / (name + ".png"), optimize=True)
        for lang in ("en", "it"):
            shot("cover-" + lang, cover(lang, n)); shot("chart-" + lang, chart(lang, n))
            for i, s in enumerate(SECTIONS, 1): title(s, lang); shot(f'open-{s["id"]}-{lang}', opening(i, s, lang))
            shot("styles-" + lang, collage("styles", [("orbit", 70, 60), ("tiles", 830, 60), ("term", 70, 500), ("strip", 830, 500)], lang, MINT))
        b.close()
if __name__ == "__main__": main()
