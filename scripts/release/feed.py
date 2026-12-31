#!/usr/bin/env python3
"""feed/catalog.json: what is new in the lists, the texts and the newsletter, for the apps that are already on a console.
The app reads it at every start (AUTOPLUG2/scripts/feed.lua says what is in it). Run by sync_catalog.py.

feed_state.json remembers, for everything the lists are made of, a print of it and the number (n) of the change that
brought it there. When something is not as it was the counter goes up by one, and that thing takes the new number.
AUTOPLUG2/plugins/rev.lua has the counter: the app skips what it already carries inside.
Never make feed_state.json again from nothing once an app that reads the feed is out."""
import hashlib, json, re, sys
from pathlib import Path
import lupa.lua51 as lupa
ROOT = Path(__file__).resolve().parents[2]
APP, OUT, STATE, REV = ROOT / "AUTOPLUG2", ROOT / "feed/catalog.json", ROOT / "scripts/release/feed_state.json", ROOT / "AUTOPLUG2/plugins/rev.lua"
FORMAT = 1  # FEED_FORMAT in AUTOPLUG2/scripts/feed.lua
TABLES = {"GROUPS": "groups", "CONFLICTS": "conflicts", "ORDER": "order", "DATAFOLDERS": "datafolders", "VITAGRAFIX_GAMES": "vitagrafix", "CREDITS": "credits", "app_shots": "shots"}

def plain(v):
    """A Lua value as JSON has it. Lists keep their holes."""
    if lupa.lua_type(v) != "table":
        return v
    keys = list(v.keys())
    if keys and all(isinstance(k, int) for k in keys):
        assert min(keys) >= 1 and max(keys) < 10000, keys
        return [plain(v[i]) for i in range(1, max(keys) + 1)]
    assert all(isinstance(k, str) for k in keys), keys
    return {k: plain(v[k]) for k in sorted(keys)}

def load(name: str) -> dict:
    lua = lupa.LuaRuntime(unpack_returned_tuples=True)
    lua.execute('LANGUAGE=setmetatable({},{__index=function(_,k) return "@@"..k end})')
    lua.execute((APP / "git/shared.lua").read_text(encoding="utf-8").split("APP_VERSION_MAJOR")[0])
    lua.execute((APP / "plugins" / f"{name}.lua").read_text(encoding="utf-8").lstrip("\ufeff"))
    return lua.globals()

def languages() -> dict:
    """KEY -> { LANGUAGE: text }"""
    out = {}
    for p in sorted((APP / "lang").glob("*.lua")):
        if p.stem == "Langdatabase":
            continue
        g = lupa.LuaRuntime(unpack_returned_tuples=True)
        g.execute(p.read_text(encoding="utf-8").lstrip("\ufeff"))
        for k, v in g.globals()[p.stem].items():
            out.setdefault(k, {})[p.stem] = v
    return out

def words(v):
    if isinstance(v, str):
        yield from re.findall(r"@@(\w+)", v) or [v]
    elif isinstance(v, (list, dict)):
        for x in (v.values() if isinstance(v, dict) else v):
            yield from words(x)

def digest(v) -> str:
    raw = v if isinstance(v, bytes) else json.dumps(v, ensure_ascii=False, sort_keys=True).encode()
    return hashlib.sha256(raw).hexdigest()[:16]

def collect() -> dict:
    """Everything the feed can carry: (part, key) -> (print, what goes in the feed)"""
    out, used = {}, set()
    lists = {"plugins": plain(load("plugins")["plugins"]), "psp": plain(load("psp")["psp_catalog"]), "apps": plain(load("apps")["apps"])}
    for part, rows in lists.items():
        before = None
        for r in rows:
            key = f'{r["id"]}|{r["name"]}' if part == "apps" else r["KEY"]
            assert (part, key) not in out, key
            out[part, key] = digest(r), {"k": key, **({"after": before} if before else {}), "r": r}
            before = key
            used.update(words(r))
    for name, file in TABLES.items():
        t = plain(load(file)[name])
        out["tables", name] = digest(t), {"t": t}
        used.update(words(t))
    langs = languages()
    for k in sorted(used & langs.keys()):
        out["texts", k] = digest(langs[k]), {"t": langs[k]}
    sizes = load("files")["FILES"]
    for rel in sorted(sizes.keys()):
        out["files", rel] = digest((APP / "resources" / rel).read_bytes()), {"size": sizes[rel]}
    for p in sorted([*APP.glob("guides/*/*.md"), *APP.glob("imgs/apps/*.png"), *APP.glob("news/images/*.png")]):
        raw = p.read_bytes()
        out["assets", p.relative_to(APP).as_posix()] = digest(raw), {"size": len(raw)}
    return out

def news() -> list:
    rows = [l.split("|") for l in (APP / "news/index.txt").read_text(encoding="utf-8").splitlines() if l.strip()]
    return [{"id": r[0], "date": r[1], "rev": int(r[2]), "icon": r[3], "kind": r[4]} for r in rows]

def build(state: dict) -> tuple[dict, dict]:
    """The new state and the feed. The state is the same one when nothing has changed."""
    items, had, first = collect(), state["items"], not state["items"]
    now, rev, changed = {}, state["rev"], False
    for (part, key), (mark, _) in items.items():
        old = had.get(part, {}).get(key)
        n = old[0] if old and old[1] == mark else None
        if n is None:
            n, changed = 1 if first else rev + 1, True
        now.setdefault(part, {})[key] = [n, mark]
    gone = dict(state["gone"])
    for part in ("plugins", "psp", "apps"):
        for key in had.get(part, {}):
            if (part, key) not in items:
                gone[f"{part}/{key}"], changed = rev + 1, True
        for key in now.get(part, {}):
            gone.pop(f"{part}/{key}", None)
    if first:
        rev = 1
    elif changed:
        rev += 1
    feed = {"format": FORMAT, "rev": rev, "plugins": [], "psp": [], "apps": [], "gone": [], "tables": {}, "texts": {}, "files": {}, "assets": {}, "news": news()}
    for (part, key), (_, body) in items.items():
        n = now[part][key][0]
        if n == 1:
            continue
        if isinstance(feed[part], list):
            feed[part].append({"n": n, **body})
        else:
            feed[part][key] = {"n": n, **body}
    feed["gone"] = [{"n": n, "list": k.split("/", 1)[0], "k": k.split("/", 1)[1]} for k, n in sorted(gone.items())]
    return {"rev": rev, "gone": gone, "items": now}, feed

def text_of(feed: dict) -> str:
    """One thing a line, so that a change is easy to read"""
    def dump(v): return json.dumps(v, ensure_ascii=False, separators=(",", ":"))
    parts = []
    for k, v in feed.items():
        if isinstance(v, list) and v:
            parts.append(f'"{k}":[\n' + ",\n".join(dump(x) for x in v) + "\n]")
        elif isinstance(v, dict) and v:
            parts.append(f'"{k}":{{\n' + ",\n".join(f"{dump(a)}:{dump(b)}" for a, b in v.items()) + "\n}")
        else:
            parts.append(f'"{k}":{dump(v)}')
    return "{\n" + ",\n".join(parts) + "\n}\n"

def main(check: bool) -> None:
    state = json.loads(STATE.read_text(encoding="utf-8")) if STATE.exists() else {"rev": 0, "gone": {}, "items": {}}
    new, feed = build(state)
    files = {STATE: json.dumps(new, ensure_ascii=False, indent=0, sort_keys=True) + "\n", OUT: text_of(feed), REV: f"CATALOG_REV = {new['rev']}\n"}
    for path, text in files.items():
        if check:
            if not path.exists() or path.read_text(encoding="utf-8") != text:
                raise SystemExit(f"{path.relative_to(ROOT)} non è allineato: esegui scripts/release/sync_catalog.py")
        else:
            path.parent.mkdir(exist_ok=True)
            path.write_text(text, encoding="utf-8", newline="\n")
if __name__ == "__main__":
    main("--check" in sys.argv)
