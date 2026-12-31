#!/usr/bin/env python3
"""Writes docs/PLUGINS.md from the lists of the app. --check fails when it is out of date. Needs lupa."""
import re
import sys
from pathlib import Path

import lupa.lua51 as lua51

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "docs/PLUGINS.md"
FIGHTS = ROOT / "docs/CONFLICTS.md"
VITA = [("ESSENTIAL", "Essentials"), ("HOME", "Home screen"), ("SCREEN", "Display"), ("PERF", "Performance"), ("LIBRARY", "Libraries"), ("CONTROLS", "Controls"),
        ("NETWORK", "Network and USB"), ("STORAGE", "Storage"), ("GAMES", "Games"), ("SYSTEM", "System")]


def fix(value) -> str:
    return str(value or "").encode("latin-1").decode("utf-8", "replace")


def cell(text: str) -> str:
    return re.sub(r"\s+", " ", text).replace("|", "/").strip()


def short(text: str, limit: int = 170) -> str:
    text = cell(text)
    if len(text) <= limit:
        return text
    cut = text[:limit]
    end = max(cut.rfind(". "), cut.rfind("! "))
    return cut[: end + 1] if end > 50 else cut.rsplit(" ", 1)[0] + "..."


def page(link: str) -> str:
    """The project page, not its raw README."""
    m = re.match(r"https://raw\.githubusercontent\.com/([^/]+/[^/]+)/", link)
    return f"https://github.com/{m[1]}" if m else re.sub(r"/raw/branch/.*$", "", link)


def label(r, name: str) -> str:
    link = fix(r["link"]) or (f'https://github.com/{fix(r["repo"])}' if r["repo"] else "")
    return f"[{name}]({page(link)})" if link.startswith("http") else name


def main() -> None:
    lua = lua51.LuaRuntime(encoding="latin-1")
    lua.execute("APP_REPO, APP_PROJECT, APP_FOLDER = '', '', ''")
    lua.execute((ROOT / "AUTOPLUG2/lang/ENGLISH_US.lua").read_text(encoding="latin-1") if "ENGLISH_US = {" in
                (ROOT / "AUTOPLUG2/lang/ENGLISH_US.lua").read_text(encoding="latin-1") else
                "ENGLISH_US = {}\n" + (ROOT / "AUTOPLUG2/lang/ENGLISH_US.lua").read_text(encoding="latin-1"))
    lua.execute("LANGUAGE = setmetatable({}, {__index = function(_, k) return ENGLISH_US[k] or '' end})")
    for name in ("plugins", "psp", "apps"):
        lua.execute((ROOT / f"AUTOPLUG2/plugins/{name}.lua").read_text(encoding="latin-1"))
    g = lua.globals()
    text = lambda key: fix(g.ENGLISH_US[key]) if key else ""
    by_name = lambda r: fix(r["name"]).lower()

    vita = {}
    for r in sorted(g.plugins.values(), key=by_name):
        files = list(dict.fromkeys(fix(r[k]) for k in ("path", "path2", "path3") if r[k]))
        name = label(r, cell(fix(r["name"]))) + (" *(older)*" if r["old"] else "")
        vita.setdefault(fix(r["cat"]), []).append(f'| {name} | {short(fix(r["desc"]))} | {", ".join(f"`{f}`" for f in files)} |')
    psp = [f'| {label(r, cell(fix(r["name"])))} | {short(fix(r["desc"]))} | `{fix(r["file"])}` |' for r in sorted(g.psp_catalog.values(), key=by_name)]
    apps = [f'| {label(r, cell(fix(r["name"])))} | {cell(fix(r["author"]))} | {short(text(r["desc"]))} |' for r in sorted(g.apps.values(), key=by_name)]
    unknown = set(vita) - {c for c, _ in VITA}
    assert not unknown, unknown

    head = "| Plugin | What it does | Files |\n| --- | --- | --- |\n"
    parts = [f"""# Plugins and apps

[Home](../README.md) · [User guide](GUIDE.md) · [Guida in italiano](GUIDA.it.md) · [Development](DEVELOPMENT.md)

> Written by `scripts/release/make_docs.py`: do not edit it by hand.

**{sum(map(len, vita.values()))}** PS Vita plugins, **{len(psp)}** PSP plugins for Adrenaline and **{len(apps)}** apps and installers. A plugin in this list may not suit
every firmware or model: the app checks the known limits and conflicts before it installs anything. *Older* means that a better version is in the list too.
"""]
    parts.append("## PS Vita\n\n" + "\n".join(f"- [{n}](#{re.sub(r'[^a-z ]', '', n.lower()).replace(' ', '-')}) ({len(vita.get(c, []))})" for c, n in VITA))
    parts += [f"### {n}\n\n{head}" + "\n".join(vita[c]) for c, n in VITA if vita.get(c)]
    parts.append("## PSP, for Adrenaline\n\n" + head + "\n".join(psp))
    parts.append("## Apps and installers\n\nDownloaded from their authors when you choose them.\n\n| App | Author | What it does |\n| --- | --- | --- |\n" + "\n".join(apps))
    result = "\n\n".join(p.strip("\n") for p in parts) + "\n"
    pages = {OUT: result, FIGHTS: conflicts(lua, g, fix)}
    for path, content in pages.items():
        if "--check" in sys.argv:
            if not path.exists() or path.read_text(encoding="utf-8") != content:
                raise SystemExit(f"docs/{path.name} is out of date: run scripts/release/make_docs.py")
        else:
            path.write_text(content, encoding="utf-8", newline="\n")


def conflicts(lua, g, fix):
    """docs/CONFLICTS.md: what is known not to go together, who says it, and what is only suspected"""
    lua.execute(re.sub(r"^\s*--\[\[.*?\]\]", "", (ROOT / "AUTOPLUG2/plugins/conflicts.lua").read_text(encoding="utf-8"), flags=re.S))
    names = {r["path"].lower(): fix(r["name"]).split(" by ")[0] for r in reversed(list(g.plugins.values())) if r["path"]}
    apps = {r["id"]: r["name"] for r in g.apps.values()}
    english = dict(re.findall(r'^ENGLISH_US\["(RT_CM_\w+)"\] = "(.*)"', (ROOT / "AUTOPLUG2/lang/ENGLISH_US.lua").read_text(encoding="utf-8"), re.M))

    def name(x):
        return apps.get(x[4:], x[4:]) if x.startswith("app:") else names.get(x.lower(), f"`{x}`")
    sure, maybe = [], []
    for c in lua.globals().CONFLICTS.values():
        why = english[c[3]].replace('\\"', '"').replace("|", "\\|")
        row = f'| {name(c[1])} | {", ".join(name(x) for x in c[2].values())} | {why} | {(f"[source]({c[4]})" if c[4].startswith("http") else "seen on our console") if c[4] else "our guess"} |'
        (sure if c[5] else maybe).append(row)
    listed = []
    for r in sorted(g.plugins.values(), key=lambda r: r["name"].lower()):
        if r["clash"] and not r["REMOVE"]:
            listed.append(f'| {fix(r["name"]).split(" by ")[0]} | {", ".join(dict.fromkeys(name(x) for x in r["clash"].values()))} |')
    head = "| Plugin | Not with | Why | From |\n| --- | --- | --- | --- |\n"
    return f"""# Conflicts between plugins

[Home](../README.md) · [Plugins and apps](PLUGINS.md) · [User guide](GUIDE.md)

> Written by `scripts/release/make_docs.py`: do not edit it by hand.

![Conflict and possible conflict](../AUTOPLUG2/imgs/signs.png)

The red sign is a **conflict**: the author of one of the two says so, or both do the same job. The yellow one is a **possible conflict**:
somebody reported it, or its author has not tried them together. It may well work on your console, and the app lets you say so.
Plugins of which only one can be chosen in a folder of the app are not repeated here.

## Conflicts, written by their authors or seen on a console

{head}{chr(10).join(sure)}

## Possible conflicts

{head}{chr(10).join(maybe)}

## Conflicts written in the catalogue

| Plugin | Not with |
| --- | --- |
{chr(10).join(listed)}
"""


if __name__ == "__main__":
    main()
