#!/usr/bin/env python3
"""New releases of the plugins of our list that can be taken without a person: the same parts in the same places.

    GITHUB_TOKEN=... python3 scripts/release/update_plugins.py report.md [--dry]

A plugin is updated by itself only when all of this is true; anything else is written in the report, and a person looks:
 - its files come from a release on GitHub, all from the same one, and the new one is not a preview;
 - the new release has been there for two days: what is wrong with it is usually found and mended by then;
 - it has the same files as the release we have, but for the version in their names, and the archives the same content;
 - what its README says about config.txt and folders has not changed;
 - nothing of it goes under *KERNEL or in the boot config: one of those that is wrong stops the console from starting.
Needs lupa (pip install lupa)."""
import datetime, io, json, os, re, sys, time, urllib.error, urllib.request, zipfile, struct
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from check_authors import PARTS, numbers, plain
from sync_upstream import span
import lupa.lua51 as lua51

ROOT = Path(__file__).resolve().parents[2]
LIST = ROOT / "AUTOPLUG2/plugins/plugins.lua"
APPS = ROOT / "AUTOPLUG2/plugins/apps.lua"
FILES = ROOT / "AUTOPLUG2/resources/plugins"
LINK = re.compile(r"https://github\.com/([\w.-]+/[\w.-]+)/releases/download/([^/\"]+)/([^\"]+)")
DAYS = 2


def get(url):
    ask = urllib.request.Request(url, headers={"User-Agent": "AutoPlugin-Rt3"})
    if "api.github.com" in url and os.environ.get("GITHUB_TOKEN"):
        ask.add_header("Authorization", "Bearer " + os.environ["GITHUB_TOKEN"])
    for wait in (5, 20, 60, 0):  # a busy server answers a little later
        try:
            with urllib.request.urlopen(ask, timeout=60) as answer:
                return answer.read()
        except urllib.error.HTTPError as e:
            if e.code < 500 and e.code != 429 or not wait:
                raise
        time.sleep(wait)


class Release:
    """One release of a repository. what: 'latest' or 'tags/<tag>'"""
    def __init__(self, repo, what, get=get):
        d = json.loads(get(f"https://api.github.com/repos/{repo}/releases/{what}"))
        self.repo, self.tag, self.pre, self.get = repo, d["tag_name"], d.get("prerelease"), get
        self.day = (d.get("published_at") or "")[:10]
        self.files = {a["name"]: a["browser_download_url"] for a in d.get("assets", [])}

    def parts(self):
        return sorted(plain(n) for n in self.files if n.lower().endswith(PARTS + (".zip", ".vpk", ".ini", ".txt")) and "sha256" not in n.lower() and "debug" not in n.lower())

    def same_as(self, name):
        found = [n for n in self.files if n == name] or [n for n in self.files if plain(n) == plain(name)]
        return found[0] if len(found) == 1 else None


def install_text(repo, tag, get):
    """The lines of the README that say where things go, without versions"""
    try:
        text = get(f"https://raw.githubusercontent.com/{repo}/{tag}/README.md").decode("utf-8", "replace")
    except Exception:
        return None
    rows = [plain(l.strip(" `>-*|#")) for l in text.splitlines() if re.search(r"(?i)(u[rx]0|uma0|vs0):|^\s*\*(KERNEL|main|ALL|[A-Z]{4}\d{5}|!?NPXS)", l)]
    return sorted(set(rows))


def inside(data):
    return sorted(plain(n) for n in zipfile.ZipFile(io.BytesIO(data)).namelist() if not n.endswith("/") and n.lower().endswith(PARTS + (".ini", ".txt", ".cfg", ".png")) and "readme" not in n.lower() and "licen" not in n.lower())


def look(record, today, get=get):
    """-> (what to do, why, new release). None: nothing newer; 'no': a person has to look; 'yes': texts to change"""
    links = sorted(set(LINK.findall(record)))
    if not links:
        return None, "", None
    if len({(r.lower(), t) for r, t, _ in links}) > 1:
        return None, "", None
    repo, tag = links[0][:2]
    new = Release(repo, "latest", get)
    if new.tag == tag or not numbers(new.tag) or numbers(new.tag) <= numbers(tag):
        return None, "", None
    if new.pre or re.search(r"(?i)alpha|beta|rc\d|test|pre", new.tag):
        return "no", "it is a preview", new
    if (today - datetime.date.fromisoformat(new.day)).days < DAYS:
        return "no", f"out on {new.day}: it waits {DAYS} days", new
    if re.search(r'section\d? = "KERNEL"|\bboot\b', record) or ".skprx" in record:
        return "no", "it has a kernel part", new
    if "crc = " in record or "archive_dirs" in record and len(links) > 1:
        return "no", "its record has something of its own", new
    old = Release(repo, "tags/" + tag, get)
    if old.parts() != new.parts():
        return "no", "its files are not the same as before: " + ", ".join(sorted(set(new.parts()) ^ set(old.parts())) or ["more of one kind"]), new
    was, now = install_text(repo, tag, get), install_text(repo, new.tag, get)
    if was is None or now is None:
        return "no", "no README to compare", new
    if was != now:
        return "no", "the README says something else about where things go", new
    changes, data = [], {}
    for _, _, name in links:
        other = new.same_as(name)
        if not other:
            return "no", f"{name} is not there any more", new
        b = data[other] = get(new.files[other])
        if other.lower().endswith((".suprx", ".skprx")) and b[:4] != b"SCE\0":
            return "no", f"{other} is not a plugin", new
        if other.lower().endswith(".zip") and inside(b) != inside(get(old.files[name])):
            return "no", f"{other} has other files inside", new
        changes.append((f"/{repo}/releases/download/{tag}/{name}", f"/{repo}/releases/download/{new.tag}/{other}", name, other))
    return "yes", (changes, data), new


def changed(record, changes, new):
    for a, b, name, other in changes:
        record = record.replace(a, b)
        if name != other:
            record = record.replace(f'"{name}"', f'"{other}"')
    if re.search(r"archive_dirs = ", record):
        for n in set(re.findall(r"\d+(?:\.\d+)+", " ".join(c[0] for c in changes))):
            m = re.search(r"\d+(?:\.\d+)+", changes[0][1].rsplit("/", 2)[1])
            record = re.sub(r"(archive_dirs = \{[^}]*\})", lambda d: d[1].replace(n, m[0]) if m else d[1], record)
    v = new.tag if new.tag.startswith("v") else "v" + new.tag
    record = re.sub(r'(?<=[ ,]) ?\bv = "[^"]*"', f' v = "{v}"', record, count=1)
    record = re.sub(r'\bversion = "(\d+)"', lambda m: f'version = "{int(m[1]) + 1:0{len(m[1])}d}"', record, count=1)
    return re.sub(r'\bdate = "[^"]*"', f'date = "{new.day}"', record, count=1)


def title_id(data):
    """Of a package, from its param.sfo; None when it cannot be read"""
    try:
        d = zipfile.ZipFile(io.BytesIO(data)).read("sce_sys/param.sfo")
        keys, values, n = struct.unpack("<III", d[8:20])
        for i in range(n):
            k, _, size, _, at = struct.unpack("<HHIII", d[20 + i * 16:36 + i * 16])
            if d[keys + k:].split(b"\0")[0] == b"TITLE_ID":
                return d[values + at:values + at + size].split(b"\0")[0].decode()
    except (KeyError, zipfile.BadZipFile, struct.error):
        pass


def apps_new(text, get=get):
    """Version, date and address of the installers and apps. The app asks for their latest release by itself already:
    this is what the page shows before it has asked."""
    done = []
    for row in re.findall(r'(?m)^\{ name = .*$', text):
        repo, m = re.search(r'repo = "([^"]+)"', row), LINK.search(row)
        if not repo or not m or m[2] == "latest":
            continue
        try:
            new = Release(repo[1], "latest", get)
        except Exception as e:
            print(repo[1], type(e).__name__, e)
            continue
        name = new.same_as(m[3])
        if not name:  # a renamed asset is accepted only when it is the only VPK
            packs = [n for n in new.files if n.lower().endswith(".vpk")]
            name = packs[0] if len(packs) == 1 else None
        if not name:
            continue
        ours = re.search(r'\\bid = "([^"]+)"', row)
        try:
            theirs = title_id(new.get(new.files[name]))
        except Exception as error:
            print(repo[1], name, "could not be inspected:", type(error).__name__, error)
            continue
        # A same-named asset can still be a different app. Never auto-update it
        # unless both IDs are present and the package's param.sfo agrees.
        if not ours or not theirs or theirs != ours[1]:
            print(repo[1], name, "Title ID mismatch or unreadable:", theirs, "expected", ours[1] if ours else "missing")
            continue
        if new.pre or not name or new.tag == m[2] or numbers(new.tag) <= numbers(m[2]):
            continue
        other = row.replace(f"/releases/download/{m[2]}/{m[3]}", f"/releases/download/{new.tag}/{name}")
        other = other.replace(f'latest = "{m[3]}"', f'latest = "{name}"')
        other = re.sub(r'\bv = "[^"]*"', 'v = "v' + new.tag.lstrip("v.") + '"', other, count=1)
        other = re.sub(r'\bdate = "[^"]*"', f'date = "{new.day}"', other, count=1)
        text = text.replace(row, other)
        done.append(f"- **{re.search(r'name = .([^\"]+)', row)[1]}** -> {new.tag}")
    return text, done


def main(report, dry=False, get=get, today=None):
    today = today or datetime.date.today()
    text = LIST.read_text(encoding="utf-8")
    done, wait = [], []
    for key in re.findall(r'KEY = "([^"]+)"', text):
        a, b = span(text, key)
        record = text[a:b]
        name = re.search(r'name = "([^"]+)"', record)[1]
        if re.search(r"\bold = true", record):
            continue
        try:
            what, why, new = look(record, today, get)
        except Exception as e:
            print(name, "-", type(e).__name__, e)
            continue
        if not what:
            continue
        if what == "no":
            wait.append(f"- **{name}** -> [{new.tag}](https://github.com/{new.repo}/releases): {why}")
            continue
        changes, data = why
        new_record = changed(record, changes, new)
        done.append(f"- **{name}** -> [{new.tag}](https://github.com/{new.repo}/releases)")
        if dry:
            continue
        text = text[:a] + new_record + text[b:]
        for _, _, old_name, new_name in changes:  # the copy that the full edition has inside
            here = [p for p in FILES.rglob(old_name) if p.is_file()]
            for p in here:
                p.unlink()
                (p.parent / new_name).write_bytes(data[new_name])
    if APPS.exists():
        rows, more = apps_new(APPS.read_text(encoding="utf-8"), get)
        done += more
        if more and not dry:
            APPS.write_text(rows, encoding="utf-8", newline="\n")
    if done and not dry:
        LIST.write_text(text, encoding="utf-8", newline="\n")
    out = ("Updated:\n" + "\n".join(done) + "\n\n" if done else "") + ("To be looked at:\n" + "\n".join(wait) + "\n" if wait else "")
    Path(report).write_text(out, encoding="utf-8")
    return done, wait


if __name__ == "__main__":
    d, w = main(sys.argv[1], "--dry" in sys.argv)
    print(len(d), "updated,", len(w), "to be looked at")
