#!/usr/bin/env python3
"""Asks for every address that the catalogue downloads from or reads, and says which do not answer.

    python3 scripts/release/check_links.py            the downloads and the pages
    python3 scripts/release/check_links.py --packages  also takes every VPK and looks if it is whole and is that app"""
import io
import re
import struct
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
import zipfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parents[2] / "AUTOPLUG2/plugins"
FIRMWARES = ("3.60", "3.65")


def field(rec: str, key: str) -> str:
    m = re.search(r'\b%s = "([^"]*)"' % key, rec)
    return m[1] if m else ""


def links() -> dict:
    """address: (who asks for it, is it a download)"""
    out = {}
    for rec in (HERE / "apps.lua").read_text(encoding="utf-8").split("\n"):
        if not rec.startswith("{ name") or field(rec, "cat") == "PREVIEW":
            continue
        name, part = field(rec, "name"), re.search(r"part = \{(.*?)\}", rec)
        own = rec.replace(part[0], "") if part else rec
        out[field(own, "url")] = (name, field(own, "id"))
        if field(own, "latest"):
            out[f'https://github.com/{field(own, "repo")}/releases/latest/download/{field(own, "latest")}'] = (name, field(own, "id"))
        if part:
            for fw in FIRMWARES:
                out[field(part[1], "url").replace("%f", fw)] = (name, "file")
    for name in ("plugins.lua", "psp.lua"):
        who = "?"
        for line in (HERE / name).read_text(encoding="utf-8").split("\n"):
            who = field(line, "name") if line.startswith("{ name") else who
            # the one of VitaTuner has been taken away by its author: the app uses its installer
            for key, url in re.findall(r'(\w+) = "(https?://[^"]+)"', line):
                if key == "down":  # the start of an address: the name of the package is beside it
                    url += "download/" + field(line, "name_vpk")
                if not (key == "archive_url" and "/VitaTuner/" in url):
                    out[url] = (who, "file" if key != "link" else "page")
    return {u: w for u, w in out.items() if u}


def ask(url: str, whole: bool) -> tuple:
    said = ""
    url = urllib.parse.quote(url, safe="%/:=&?~#+!$,;'@()*[]")
    for n in range(3):
        try:
            head = {"User-Agent": "Mozilla/5.0 (PlayStation Vita 3.65) AutoPlugin", **({} if whole else {"Range": "bytes=0-63"})}
            with urllib.request.urlopen(urllib.request.Request(url, headers=head), timeout=90) as a:
                return "", a.read() if whole else a.read(64)
        except urllib.error.HTTPError as e:
            said = str(e.code)
            if e.code in (404, 410):
                break
        except Exception as e:
            said = type(e).__name__ + " " + str(e)[:80]
        time.sleep(3 * (n + 1))
    return said, b""


def look(item: tuple) -> tuple:
    (url, (who, kind)), packages = item
    app = kind not in ("file", "page")
    said, body = ask(url, packages and app)
    if not said and kind != "page":
        want = b"PK" if app or url.endswith((".zip", ".vpk")) else b"SCE\0" if url.endswith((".skprx", ".suprx")) else b""
        if not body.startswith(want) or body.lstrip()[:1] == b"<":
            said = f"it is not a {url.rsplit('.', 1)[-1]}: {body[:12]!r}"
        elif packages and app:
            try:
                z = zipfile.ZipFile(io.BytesIO(body))
                sfo = z.read("sce_sys/param.sfo")
                keys, values, n = struct.unpack_from("<III", sfo, 8)
                found = ""
                for i in range(n):
                    k, _, size, _, at = struct.unpack_from("<HHIII", sfo, 20 + 16 * i)
                    if sfo[keys + k:].split(b"\0")[0] == b"TITLE_ID":
                        found = sfo[values + at:values + at + size].rstrip(b"\0").decode()
                said = f"broken: {z.testzip()}" if z.testzip() else "" if found == kind else f"it is {found}, not {kind}"
            except Exception as e:
                said = repr(e)
    return who, kind, url, said


def main() -> None:
    packages = "--packages" in sys.argv
    with ThreadPoolExecutor(6) as pool:
        done = list(pool.map(look, ((item, packages) for item in links().items())))
    bad = [d for d in done if d[3]]
    for who, kind, url, said in bad:
        print(f"{'page' if kind == 'page' else 'DOWNLOAD'}  {who}: {said}  {url}")
    print(f"{len(done)} addresses, {len(bad)} to look at")
    sys.exit(1 if any(kind != "page" for _, kind, _, _ in bad) else 0)


if __name__ == "__main__":
    main()
