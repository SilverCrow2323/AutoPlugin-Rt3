#!/usr/bin/env python3
"""Porta qui i plugin nuovi o aggiornati di AutoPlugin2 (ONElua/AutoPlugin2).

    git clone --depth 1 https://github.com/ONElua/AutoPlugin2 upstream
    python3 scripts/release/sync_upstream.py upstream

Regole:
- un plugin che qui manca viene aggiunto;
- uno che c'è viene aggiornato solo se la versione di AutoPlugin2 è più nuova della nostra,
  o se è la stessa ma il file è stato rifatto da loro dopo l'ultimo controllo;
- quelli che qui sono già uguali o più nuovi non si toccano.
scripts/release/upstream.json ricorda cosa si è già visto. Serve lupa (pip install lupa)."""
import json, re, shutil, sys, zlib
from pathlib import Path
import lupa.lua51 as lua51

ROOT = Path(__file__).resolve().parents[2]
SEEN = ROOT / "scripts/release/upstream.json"
VITA = {"name", "id", "path", "section", "path2", "section2", "path3", "section3", "sections", "crc", "crc2", "crc3", "v", "version", "desc",
        "KEY", "link", "config", "configpath", "config2", "configpath2", "dl", "hw", "vpk", "tai_del1", "tai_del2", "section_del1", "section_del2"}
PSP = {"nameR", "name", "path", "txt", "config", "version", "desc", "KEY", "link", "REMOVE"}


def load(path, var):
    lua = lua51.LuaRuntime(encoding="latin-1")
    lua.execute('LANGUAGE=setmetatable({},{__index=function(_,k) return k end}) APP_REPO="ONElua" APP_PROJECT="AutoPlugin2" APP_FOLDER="AUTOPLUG2"')
    lua.execute(path.read_text(encoding="latin-1"))
    def plain(v):
        if lua51.lua_type(v) != "table":
            return v
        d = {k: plain(x) for k, x in v.items()}
        return list(d.values()) if all(isinstance(k, int) for k in d) else d
    return [plain(r) for r in lua.globals()[var].values()]


def number(text):
    """v1.0.8 beta -> (1, 0, 8); 2026-06-23 -> (2026, 6, 23); r10 -> (10,)"""
    return tuple(int(x) for x in re.findall(r"\d+", str(text or ""))) or (0,)


def newer(a, b):
    a, b = number(a), number(b)
    n = max(len(a), len(b))
    return a + (0,) * (n - len(a)) > b + (0,) * (n - len(b))


def find_file(folder, name):
    p = folder / name
    if p.is_file():
        return p
    low = {x.name.lower(): x for x in p.parent.iterdir()} if p.parent.is_dir() else {}
    hit = low.get(p.name.lower())
    return hit if hit and hit.is_file() else None


def crc(folder, names):
    out = 0
    for n in names:
        f = find_file(folder, n)
        out = zlib.crc32(f.read_bytes() if f else b"-", out)
    return out


def programs(r):
    """The files that change with a new version; settings of the user are not among them."""
    return [r[k] for k in ("path", "path2", "path3", "config", "config2") if r.get(k) and r[k].lower().endswith(("prx", ".rco", ".zip"))]


def quote(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return str(int(v))
    if isinstance(v, list):
        return "{" + ", ".join(quote(x) for x in v) + "}"
    return '"' + str(v).encode("latin-1").decode("utf-8").replace("\\", "\\\\").replace('"', '\\"') + '"'


def span(text, key):
    """Start and end of the record with this KEY."""
    at = text.find(f'KEY = "{key}"')
    if at < 0:
        return None
    a = text.rfind("\n{ name", 0, at) + 1
    ends = [x for x in (text.find(m, at) for m in ("\n{ name", "\n\n", "\n--", "\n}")) if x > 0]
    return a, min(ends)


def add_texts(up, key):
    for f in sorted((up / "AUTOPLUG2/lang").glob("*.lua")):
        lang, mine = f.stem, ROOT / "AUTOPLUG2/lang" / f.name
        if lang == "Langdatabase" or not mine.exists():
            continue
        row = re.search(rf'^{lang}\["{re.escape(key)}"\]\s*=\s*"((?:[^"\\]|\\.)*)"', f.read_text(encoding="utf-8", errors="replace"), re.M)
        text = mine.read_text(encoding="utf-8")
        if row and f'["{key}"]' not in text:
            mine.write_text(text.rstrip("\n") + f'\n{lang}["{key}"] = "{row[1]}"\n', encoding="utf-8", newline="\n")


def copy_files(src, dst, names):
    missing = []
    for n in names:
        f = find_file(src, n)
        if not f:
            missing.append(n)
            continue
        old = find_file(dst, n)
        target = old or dst / n
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(f, target)
    return missing


def vita(up, seen, log):
    file = ROOT / "AUTOPLUG2/plugins/plugins.lua"
    text = file.read_text(encoding="utf-8")
    ours = load(file, "plugins")
    src, dst = up / "AUTOPLUG2/resources/plugins", ROOT / "AUTOPLUG2/resources/plugins"
    for r in load(up / "AUTOPLUG2/plugins/plugins.lua", "plugins"):
        key, addon = r["KEY"], r["path"] == "QuickMenuReborn.suprx" and r.get("config")
        now = [str(r.get("version")), str(r.get("v")), crc(src, programs(r))]
        before = seen.get(key)
        if before == now:
            continue
        seen[key] = now
        mine = next((o for o in ours if o["KEY"] == key), None)
        if not mine and not addon:
            mine = next((o for o in ours if o["path"].lower() == r["path"].lower() and not (o["path"] == "QuickMenuReborn.suprx" and o.get("config"))), None)
        title = f'{r["name"].encode("latin-1").decode("utf-8")} {r.get("v", "")}'.strip()
        if mine:
            same = number(r.get("v")) == number(mine.get("v"))
            rebuilt = same and before is not None and before[2] != now[2]
            if not newer(r.get("v"), mine.get("v")) and not rebuilt:
                log["skip"].append(f'{title} (qui c\'è già {mine.get("v")})')
                continue
            if mine.get("archive"):
                log["hand"].append(f"{title}: qui arriva da un archivio, va aggiornato a mano")
                continue
            lost = copy_files(src, dst, programs(r))
            if lost:
                log["hand"].append(f'{title}: mancano {", ".join(lost)}')
                continue
            a, b = span(text, mine["KEY"])
            rec = text[a:b]
            # the direct links point to the version that has just been replaced
            rec = re.sub(r' (?:path|path2|path3|config|config2)_url = "[^"]*",', "", rec)
            rec = re.sub(r"\bcrc[23]? = 0x[0-9a-fA-F]+,\s*", "", rec)
            rec = re.sub(r'\bv = "[^"]*"', lambda _: "v = " + quote(r.get("v", "")), rec, count=1)
            rec = re.sub(r'\bversion = "(\d+)"', lambda m: f'version = "{int(m[1]) + 1:04d}"', rec, count=1)
            text = text[:a] + rec + text[b:]
            log["update"].append(f'{title} (prima {mine.get("v")})')
        elif r.get("REMOVE") or set(r) - VITA:
            log["hand"].append(f'{title}: {", ".join(sorted(set(r) - VITA)) or "ha un menu suo"}')
        else:
            names = [r[k] for k in ("path", "path2", "path3", "config", "config2") if r.get(k)]
            lost = copy_files(src, dst, dict.fromkeys(names))
            if lost:
                log["hand"].append(f'{title}: mancano {", ".join(lost)}')
                continue
            section = r.get("section", "ALL")
            cat = "HOME" if section == "main" else "GAMES" if section in ("ALL", "?", "?*") else "SYSTEM"
            keep = [k for k in ("name", "id", "path", "section", "path2", "section2", "path3", "section3", "sections", "config", "configpath", "config2",
                                "configpath2", "dl", "hw", "vpk", "tai_del1", "tai_del2", "link") if k in r]
            row = "{ " + ", ".join(f"{k} = {quote(r[k])}" for k in keep) + f', cat = "{cat}",\n  desc = LANGUAGE["{key}"], KEY = "{key}", v = {quote(r.get("v", ""))}, version = "0001", }},'
            text = text.rstrip()
            text = text[:-1].rstrip() + "\n" + row + "\n\n}\n"
            add_texts(up, key)
            log["new"].append(title)
    file.write_text(text, encoding="utf-8", newline="\n")


def psp(up, seen, log):
    file = ROOT / "AUTOPLUG2/plugins/psp.lua"
    text = file.read_text(encoding="utf-8")
    ours = load(file, "psp_catalog")
    src, dst = up / "AUTOPLUG2/resources/plugins_psp", ROOT / "AUTOPLUG2/resources/plugins_psp"
    for r in load(up / "AUTOPLUG2/plugins/plugins_psp.lua", "pluginsP"):
        # some live in another folder of the original
        if not find_file(src, r["name"]):
            continue
        key = "PSP:" + r["name"].lower()
        now = [str(r.get("version")), r.get("nameR", ""), crc(src, [r["name"]])]
        before = seen.get(key)
        if before == now:
            continue
        seen[key] = now
        title = r.get("nameR", r["name"]).encode("latin-1").decode("utf-8")
        v = (re.findall(r"v\.?\s*(\d[\w.]*)", title) or [""])[-1]
        mine = next((o for o in ours if o["file"].lower() == r["name"].lower()), None)
        if mine:
            changed = before is not None and before[2] != now[2]
            if not changed or (v and newer(mine.get("v"), v)):
                log["skip"].append(f'{title} (qui c\'è già {mine.get("v") or "uguale"})')
                continue
            copy_files(src, dst, [r["name"]])
            a, b = span(text, mine["KEY"])
            rec = re.sub(r' path_url = "[^"]*",', "", text[a:b])
            if v:
                rec = re.sub(r'\bv = "[^"]*"', f'v = "v{v}"', rec, count=1)
            rec = re.sub(r'\bversion = "(\d+)"', lambda m: f'version = "{int(m[1]) + 1:04d}"', rec, count=1)
            text = text[:a] + rec + text[b:]
            log["update"].append(title + " (PSP)")
        elif r.get("REMOVE") or set(r) - PSP or not r.get("txt"):
            log["hand"].append(title + " (PSP)")
        else:
            extra = [r["config"]] if r.get("config") else []
            lost = copy_files(src, dst, [r["name"]] + extra)
            if lost:
                log["hand"].append(f'{title} (PSP): mancano {", ".join(lost)}')
                continue
            name = re.sub(r"\s+v\.?\s*\d[\w.]*\s*$", "", title)
            row = f'{{ name = "{name}", file = "{r["name"]}", path = "{r["name"]}", cat = "SYSTEM", txt = {{"{Path(r["txt"]).stem}"}}, '
            if r.get("path", "seplugins/") != "seplugins/":
                row += f'dir = "{r["path"]}", '
            if extra:
                row += "with = " + quote(extra) + ", "
            if r.get("link"):
                row += f'link = "{r["link"]}", '
            row += f'\n  desc = LANGUAGE["{r["KEY"]}"], KEY = "{r["KEY"]}", v = "{"v" + v if v else ""}", version = "0001", }},'
            text = text.rstrip()
            text = text[:-1].rstrip() + "\n" + row + "\n\n}\n"
            add_texts(up, r["KEY"])
            log["new"].append(title + " (PSP)")
    file.write_text(text, encoding="utf-8", newline="\n")


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    up = Path(args[0]).resolve()
    seen = json.loads(SEEN.read_text(encoding="utf-8")) if SEEN.exists() else {}
    log = {"new": [], "update": [], "hand": [], "skip": []}
    vita(up, seen, log)
    psp(up, seen, log)
    SEEN.write_text(json.dumps(seen, indent=0, sort_keys=True, ensure_ascii=False) + "\n", encoding="utf-8", newline="\n")
    names = {"new": "Nuovi", "update": "Aggiornati", "hand": "Da guardare a mano", "skip": "Già presenti e aggiornati"}
    report = "\n\n".join(f"{names[k]}:\n" + "\n".join("- " + x for x in v) for k, v in log.items() if v and (k != "skip" or "--all" in sys.argv))
    print(report or "Niente di nuovo da AutoPlugin2.")
    if len(args) > 1:
        Path(args[1]).write_text(("Plugin da AutoPlugin2\n\n" + report + "\n") if report else "", encoding="utf-8")


if __name__ == "__main__":
    main()
