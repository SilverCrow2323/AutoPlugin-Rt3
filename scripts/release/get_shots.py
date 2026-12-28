#!/usr/bin/env python3
"""Screenshots of the apps of our list, for the window that opens on each of them.

    python3 scripts/release/get_shots.py [--all]

They come from the catalogue of PSVitaAlive or from the README of the author, at most four, and are kept in
plugins/shots as JPG of the size of the screen: the app downloads one when it has to show it.
Only the apps that have none are looked for; --all does them all again. Needs Pillow."""
import io, json, re, sys, urllib.parse, urllib.request
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT, INDEX = ROOT / "plugins/shots", ROOT / "AUTOPLUG2/plugins/shots.lua"
ALIVE = "https://raw.githubusercontent.com/VegettoSan/PSVitaAlive/main/catalog.json"
MOST = 4
MANY = {"SKGleba/VitaTools"}  # many programs in one repository: the pictures are of the others


def same_or_empty(data, before):
    """True for a picture with nothing on it, or that is already there"""
    small = [Image.open(io.BytesIO(d)).convert("L").resize((96, 54)) for d in [data] + before]
    if small[0].getextrema()[1] - small[0].getextrema()[0] < 40:
        return True
    return any(sum(abs(a - b) for a, b in zip(small[0].tobytes(), o.tobytes())) / 5184 < 2 for o in small[1:])


def get(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "AutoPlugin-Rt3"}), timeout=60) as a:
        return a.read(25 * 1024 * 1024)


def key(repo):
    return re.sub(r"[^A-Za-z0-9]", "_", repo)


def screen(data):
    """The picture as the Vita shows it, or None when it is a logo, a photo or a drawing of another shape"""
    i = Image.open(io.BytesIO(data))
    w, h = i.size
    if w < 480 or not 1.70 < w / h < 1.82:
        return None
    if i.mode in ("RGBA", "LA", "P"):
        i = i.convert("RGBA")
        i = Image.alpha_composite(Image.new("RGBA", i.size, (8, 12, 24, 255)), i)
    out = io.BytesIO()
    i.convert("RGB").resize((960, 544), Image.LANCZOS).save(out, "JPEG", quality=80, optimize=True)
    return out.getvalue()


def readme_pictures(repo):
    try:
        text = get(f"https://raw.githubusercontent.com/{repo}/HEAD/README.md").decode("utf-8", "replace")
    except Exception:
        return []
    out = []
    for u in re.findall(r"!\[[^\]]*\]\(\s*<?([^)\s>]+)", text) + re.findall(r'<img[^>]+src="([^"]+)"', text):
        if not u.startswith("http"):
            u = f"https://raw.githubusercontent.com/{repo}/HEAD/" + urllib.parse.quote(urllib.parse.unquote(u.lstrip("./")))
        u = re.sub(r"https://github\.com/([^/]+/[^/]+)/(?:blob|raw)/", r"https://raw.githubusercontent.com/\1/", u)
        if "shields.io" not in u and u not in out:
            out.append(u)
    return out[:12]


def main(every=False):
    text = (ROOT / "AUTOPLUG2/plugins/apps.lua").read_text(encoding="utf-8")
    store = json.loads(get(ALIVE))
    OUT.mkdir(parents=True, exist_ok=True)
    for row in re.findall(r"(?m)^\{ name = .*$", text):
        repo, tid = re.search(r'repo = "([^"]+)"', row), re.search(r' id = "([^"]+)"', row)[1]
        if not repo or 'cat = "PREVIEW"' in row:
            continue
        repo = repo[1]
        if list(OUT.glob(key(repo) + "_*.jpg")) and not every:
            continue
        same = [x for x in store if f"github.com/{repo.lower()}/" in (json.dumps(x) + "/").lower().replace('"', "/")]
        same.sort(key=lambda x: x.get("tid") != tid)
        urls = (same[0].get("ss") or []) if same else []
        n, before = 0, []
        if repo in MANY:
            continue
        for u in urls + [None]:
            for v in readme_pictures(repo) if u is None and n == 0 else [u] if u else []:
                try:
                    data = screen(get(v)) if n < MOST else None
                except Exception as e:
                    print("  ", v, type(e).__name__)
                    continue
                if data and not same_or_empty(data, before):
                    n += 1
                    before.append(data)
                    (OUT / f"{key(repo)}_{n}.jpg").write_bytes(data)
        print(repo, n)
    index()


def index():
    count = {}
    for p in OUT.glob("*.jpg"):
        k = p.stem.rsplit("_", 1)[0]
        count[k] = count.get(k, 0) + 1
    INDEX.write_text("-- How many screenshots each app has in plugins/shots. Made by scripts/release/get_shots.py\napp_shots = {\n" + "".join(f'\t["{k}"] = {n},\n' for k, n in sorted(count.items())) + "}\n", encoding="utf-8")


if __name__ == "__main__":
    main("--all" in sys.argv)
