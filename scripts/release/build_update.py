#!/usr/bin/env python3
"""The small package of a release: only the files that are not the same in the releases before it.

    GITHUB_TOKEN=... python3 scripts/release/build_update.py --version 3.4.5 --output dist

The app downloads this one when it can, and the whole VPK otherwise (AUTOPLUG2/scripts/update.lua). It is not a VPK: the
installer of the console puts a VPK in the place of the whole app, and what is not inside would be gone. Every file is
checked by the app against the list of the release (...-standard.vpk.files.txt), so nothing has to be trusted here."""
import argparse
import json
import os
import urllib.request
import zipfile
import zlib
from pathlib import Path

from sync_catalog import stripped

ROOT = Path(__file__).resolve().parents[2]
APP = ROOT / "AUTOPLUG2"
REPO = "SilverCrow2323/AutoPlugin-Rt3"
FIRST = (3, 4, 5)  # the first version that knows how to use it: who comes from an older one takes the whole VPK
BEFORE = 12


def get(url: str) -> bytes:
    ask = urllib.request.Request(url, headers={"User-Agent": "autoplugin-rt3"})
    if url.startswith("https://api.github.com/") and os.environ.get("GITHUB_TOKEN"):
        ask.add_header("Authorization", "Bearer " + os.environ["GITHUB_TOKEN"])
    with urllib.request.urlopen(ask, timeout=60) as answer:
        return answer.read()


def listing(text: str) -> dict:
    return {name: (int(size), crc) for size, crc, name in (line.split(" ", 2) for line in text.splitlines() if line)}


def number(tag: str) -> tuple:
    return tuple(int(x) for x in tag.lstrip("v").split("."))


def older(version: str, get=get) -> list:
    """The lists of the standard edition of the releases before this one, the newest first"""
    out = []
    for rel in json.loads(get(f"https://api.github.com/repos/{REPO}/releases?per_page=100")):
        tag = rel["tag_name"]
        if not tag.startswith("v") or "-" in tag or not FIRST <= number(tag) < number(version):
            continue
        for asset in rel["assets"]:
            if asset["name"].endswith("-standard.vpk.files.txt"):
                out.append((number(tag), asset["browser_download_url"]))
    return [listing(get(url).decode("utf-8")) for _, url in sorted(out, reverse=True)[:BEFORE]]


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--version", required=True)
    parser.add_argument("--output", default="dist")
    args = parser.parse_args()
    before = older(args.version)
    if not before:
        print("No release before this one can use it: only the whole VPK")
        return
    out = Path(args.output) / f"AutoPluginRt3-v{args.version}-update.zip"
    out.parent.mkdir(parents=True, exist_ok=True)
    count = 0
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as archive:
        for path in sorted(APP.rglob("*")):
            if not path.is_file() or path.name.startswith(".") or path.suffix in (".new", ".bak") or stripped(path):
                continue
            name, data = path.relative_to(APP).as_posix(), path.read_bytes()
            mine = (len(data), f"{zlib.crc32(data):08x}")
            if any(old.get(name) != mine for old in before):
                info = zipfile.ZipInfo(name, (2026, 1, 1, 0, 0, 0))
                info.compress_type, info.external_attr = zipfile.ZIP_DEFLATED, 0o100644 << 16
                archive.writestr(info, data, compress_type=zipfile.ZIP_DEFLATED, compresslevel=9)
                count += 1
    print(f"{out.name}: {count} files, {out.stat().st_size} bytes, from {len(before)} releases")


if __name__ == "__main__":
    main()
