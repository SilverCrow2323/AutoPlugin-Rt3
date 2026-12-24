#!/usr/bin/env python3
"""Looks at the repositories of the authors: which plugins and apps have a newer release than ours,
and which files of it we do not install.

    GITHUB_TOKEN=... python3 scripts/release/check_authors.py report.md

It changes nothing: a new release can bring one more file, or want another folder, so a person looks first.
Needs lupa (pip install lupa)."""
import json, os, re, sys, urllib.error, urllib.request
from pathlib import Path
import lupa.lua51 as lua51

ROOT = Path(__file__).resolve().parents[2]
PARTS = (".skprx", ".suprx", ".rco", ".bin", ".prx")


def records():
    """-> [(name, version, repo, text of the record)]"""
    lua = lua51.LuaRuntime(encoding="utf-8")
    lua.execute('LANGUAGE=setmetatable({},{__index=function(_,k) return k end}) APP_REPO="x" APP_PROJECT="y" APP_FOLDER="z"')
    out = []
    for file, table in (("plugins.lua", "plugins"), ("apps.lua", "apps")):
        lua.execute((ROOT / "AUTOPLUG2/plugins" / file).read_text(encoding="utf-8"))
        for r in lua.globals()[table].values():
            text = " ".join(words(r))
            repo = r.repo
            if not repo:
                m = re.search(r"github(?:usercontent)?\.com/([\w.-]+/[\w.-]+)", " ".join(str(r[k] or "") for k in ("path_url", "archive_url", "link")))
                repo = m and m[1]
            if r.cat == "PREVIEW" or r.old or not repo:
                continue
            tag = re.search(r"/releases/download/([^/]+)/", r.url or "")
            version = r.v or (tag and tag[1])
            if version:
                out.append((r.name, version, repo, text))
    return out


def words(table):
    for value in table.values():
        if lua51.lua_type(value) == "table":
            yield from words(value)
        else:
            yield str(value)


def numbers(text):
    """v1.03, 1.3.0 and v.1.3 are the same version"""
    n = [int(x) for x in re.findall(r"\d+", text)]
    while n and n[-1] == 0:
        n.pop()
    return n


def plain(name):
    """The name of a file without its version"""
    return re.sub(r"[-_ ]?v?\.?\d+(\.\d+)*", "", name.lower())


def latest(repo):
    ask = urllib.request.Request(f"https://api.github.com/repos/{repo}/releases/latest", headers={"Accept": "application/vnd.github+json", "User-Agent": "AutoPlugin-Rt3"})
    if os.environ.get("GITHUB_TOKEN"):
        ask.add_header("Authorization", "Bearer " + os.environ["GITHUB_TOKEN"])
    try:
        with urllib.request.urlopen(ask, timeout=30) as answer:
            return json.load(answer)
    except urllib.error.HTTPError as e:
        if e.code == 404:  # no release, or the repository is gone
            return None
        raise


def report(list_, ask=latest):
    lines, seen, failed = [], {}, 0
    for name, version, repo, text in sorted(list_, key=lambda r: r[0].lower()):
        if repo not in seen:
            try:
                seen[repo] = ask(repo)
            except Exception:
                seen[repo], failed = None, failed + 1
        rel = seen[repo]
        if not rel or not numbers(rel["tag_name"]) or numbers(rel["tag_name"]) <= numbers(version):
            continue
        ours = plain(text)
        files = [a["name"] for a in rel.get("assets", [])]
        new = [f for f in files if f.lower().endswith(PARTS) and plain(f) not in ours]
        line = f"- **{name}**: {version} -> [{rel['tag_name']}](https://github.com/{repo}/releases) ({(rel.get('published_at') or '')[:10]}). Files: {', '.join(files) or 'none'}"
        if new:
            line += f". **Not installed by us: {', '.join(new)}**"
        lines.append(line)
    return lines, failed


if __name__ == "__main__":
    lines, failed = report(records())
    Path(sys.argv[1]).write_text("\n".join(lines) + ("\n" if lines else ""), encoding="utf-8")
    print(len(lines), "newer,", failed, "repositories did not answer")
