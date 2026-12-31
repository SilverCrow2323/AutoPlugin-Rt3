#!/usr/bin/env python3
"""Build a distributable PS Vita VPK from the checked-in AutoPlugin2 app tree."""
from __future__ import annotations

import argparse
import hashlib
import re
import stat
import struct
import time
import zipfile
import zlib
from pathlib import Path

from sync_catalog import stripped

ROOT = Path(__file__).resolve().parents[2]
APP_DIR = ROOT / "AUTOPLUG2"
SHARED_LUA = APP_DIR / "git" / "shared.lua"
SFO_PATH = APP_DIR / "sce_sys" / "param.sfo"


def parse_release_version(value: str) -> tuple[int, int, str]:
    match = re.fullmatch(r"v?(\d+)\.(\d+)\.(\d+)(?:[-+][0-9A-Za-z.-]+)?", value)
    if not match:
        raise SystemExit(f"Formato versione non valido: {value!r}")
    major = int(match.group(1))
    minor_label = match.group(2).zfill(2)
    if len(minor_label) != 2:
        raise SystemExit("La minor version deve contenere al massimo due cifre esadecimali.")
    # AutoPlugin2 encodes the minor version as hex (0x21 is displayed as 2.21).
    minor = int(minor_label, 16)
    if major > 255 or minor > 255:
        raise SystemExit("Major/minor non compatibili con il formato versione Vita.")
    return major, minor, f"{major:02d}.{minor_label}"


def read_sfo_string(data: bytes, wanted_key: str) -> tuple[str, int, int, int, int]:
    if len(data) < 20 or data[:4] != b"\x00PSF":
        raise ValueError("param.sfo non valido: firma PSF assente.")
    _magic, _revision, key_table, data_table, entry_count = struct.unpack_from("<4sIIII", data, 0)
    if 20 + entry_count * 16 > len(data) or key_table >= len(data) or data_table > len(data):
        raise ValueError("param.sfo non valido: tabelle fuori dai limiti del file.")
    for index in range(entry_count):
        entry = 20 + index * 16
        key_relative, _format, value_length, max_length, value_relative = struct.unpack_from("<HHIII", data, entry)
        key_start = key_table + key_relative
        key_end = data.find(b"\x00", key_start)
        if key_end < 0:
            raise ValueError("param.sfo non valido: chiave senza terminatore.")
        key = data[key_start:key_end].decode("ascii", errors="strict")
        if key == wanted_key:
            value_start = data_table + value_relative
            value_end = value_start + value_length
            if value_end > len(data) or value_length == 0:
                raise ValueError(f"param.sfo non valido: valore {wanted_key} fuori dai limiti.")
            value = data[value_start:value_end].split(b"\x00", 1)[0].decode("ascii", errors="strict")
            return value, entry, value_start, value_length, max_length
    raise ValueError(f"param.sfo: campo {wanted_key!r} non trovato.")


def validate_version(major: int, minor: int, expected_sfo: str) -> None:
    shared = SHARED_LUA.read_text(encoding="utf-8")
    major_match = re.search(r"APP_VERSION_MAJOR\s*=\s*0x([0-9A-Fa-f]+)", shared)
    minor_match = re.search(r"APP_VERSION_MINOR\s*=\s*0x([0-9A-Fa-f]+)", shared)
    if not major_match or not minor_match:
        raise SystemExit("Costanti APP_VERSION non trovate in git/shared.lua.")
    if int(major_match.group(1), 16) != major or int(minor_match.group(1), 16) != minor:
        raise SystemExit("La versione release non coincide con APP_VERSION in git/shared.lua.")
    expected_integer = (major << 24) | (minor << 16)
    version_file = ROOT / "version"
    if not version_file.exists() or int(version_file.read_text(encoding="ascii").strip()) != expected_integer:
        raise SystemExit("Il file version non coincide con APP_VERSION.")
    actual_sfo, *_ = read_sfo_string(SFO_PATH.read_bytes(), "APP_VER")
    if actual_sfo != expected_sfo:
        raise SystemExit(f"APP_VER in param.sfo è {actual_sfo}, atteso {expected_sfo}.")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--version", required=True, help="Versione release, es. 2.21.0-beta.1")
    parser.add_argument("--edition", choices=("standard", "full"), default="full", help="standard: i file dei plugin si scaricano quando servono")
    parser.add_argument("--output", default="dist", help="Cartella output")
    args = parser.parse_args()

    if not APP_DIR.is_dir():
        raise SystemExit(f"Cartella app non trovata: {APP_DIR}")
    major, minor, sfo_version = parse_release_version(args.version)
    validate_version(major, minor, sfo_version)

    # the app compares this one with the releases: a wrong one would make it update for ever
    release = re.search(r'APP_RELEASE\s*=\s*"([^"]+)"', SHARED_LUA.read_text(encoding="utf-8"))
    if not release or release.group(1) != args.version.removeprefix("v"):
        raise SystemExit(f"APP_RELEASE in git/shared.lua non è {args.version}.")

    required = [
        "eboot.bin",
        "sce_sys/param.sfo",
        "sce_sys/icon0.png",
        "script.lua",
        "git/release.lua",
        "git/apply.lua",
        "git/sha256.lua",
        "scripts/report.lua",
        "scripts/update.lua",
        "scripts/qr.lua",
        "plugins/credits.lua",
        "scripts/psvita/autoplugin.lua",
        "scripts/psvita/info.lua",
        "scripts/ui.lua",
        "scripts/intro.lua",
        "scripts/psvita/assets.lua",
        "plugins/files.lua",
        "plugins/rev.lua",
        "scripts/feed.lua",
        "scripts/extras/appmanager.lua",
        "guides/ENGLISH_US/repatch.md",
    ]
    missing = [item for item in required if not (APP_DIR / item).is_file()]
    if missing:
        raise SystemExit("File necessari mancanti: " + ", ".join(missing))

    # head.bin carries the Title ID: a stale one makes the install stop at 99% with 0x80870005.
    # The installer makes it when it is not there.
    if (APP_DIR / "sce_sys/package").exists():
        raise SystemExit("sce_sys/package non deve essere nel VPK: contiene il Title ID dell'app precedente.")
    title_id, *_ = read_sfo_string(SFO_PATH.read_bytes(), "TITLE_ID")
    if not re.fullmatch(r"[A-Z]{4}[0-9]{5}", title_id):
        raise SystemExit(f"TITLE_ID non valido: {title_id}")

    output_dir = (ROOT / args.output).resolve()
    output_dir.mkdir(parents=True, exist_ok=True)
    safe_version = args.version if args.version.startswith("v") else "v" + args.version
    vpk_path = output_dir / f"AutoPluginRt3-{safe_version}-{args.edition}.vpk"
    if vpk_path.exists():
        vpk_path.unlink()

    with zipfile.ZipFile(vpk_path, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=9) as archive:
        listed = []
        for source in sorted(APP_DIR.rglob("*")):
            if not source.is_file():
                continue
            if source.name.startswith(".") or source.suffix in (".new", ".bak"):
                continue
            if args.edition == "standard" and stripped(source):
                continue
            relative = source.relative_to(APP_DIR).as_posix()
            info = zipfile.ZipInfo.from_file(source, relative)
            info.compress_type = zipfile.ZIP_DEFLATED
            mode = stat.S_IMODE(source.stat().st_mode)
            info.external_attr = (stat.S_IFREG | mode) << 16
            archive.writestr(info, source.read_bytes(), compress_type=zipfile.ZIP_DEFLATED, compresslevel=9)
            listed.append(f"{source.stat().st_size} {zlib.crc32(source.read_bytes()):08x} {relative}\n")
        # what the app looks at before it replaces itself (AUTOPLUG2/git/apply.lua)
        # a regular file like all the others, with the date of this build
        info = zipfile.ZipInfo("git/files.txt", time.localtime()[:6])
        info.compress_type = zipfile.ZIP_DEFLATED
        info.external_attr = (stat.S_IFREG | 0o644) << 16
        archive.writestr(info, "".join(listed), compress_type=zipfile.ZIP_DEFLATED, compresslevel=9)

    with zipfile.ZipFile(vpk_path, "r") as archive:
        corrupt = archive.testzip()
        if corrupt:
            vpk_path.unlink(missing_ok=True)
            raise SystemExit(f"VPK non integro: errore durante il test di {corrupt}")
        names = set(archive.namelist())
        kinds = {i.external_attr >> 28 for i in archive.infolist()}
        if kinds != {stat.S_IFREG >> 12}:
            raise SystemExit("VPK con voci che non sono file normali.")
        missing_in_archive = sorted(set(required) - names)
        if missing_in_archive:
            vpk_path.unlink(missing_ok=True)
            raise SystemExit("VPK incompleto: " + ", ".join(missing_in_archive))

    digest = hashlib.sha256(vpk_path.read_bytes()).hexdigest()
    checksum_path = vpk_path.with_suffix(vpk_path.suffix + ".sha256")
    checksum_path.write_text(f"{digest}  {vpk_path.name}\n", encoding="ascii")
    # the same list as inside: GitHub gives its SHA-256, and the app refuses a package that holds another one
    vpk_path.with_suffix(vpk_path.suffix + ".files.txt").write_bytes("".join(listed).encode("utf-8"))
    print(f"VPK creato: {vpk_path}")
    print(f"APP_VER: {sfo_version}")
    print(f"Dimensione: {vpk_path.stat().st_size} byte")
    print(f"SHA-256: {digest}")


if __name__ == "__main__":
    main()