#!/usr/bin/env python3
"""feed/catalog.json, read by the app at every start, is made by feed.py.
plugins/plugins.lua and plugins/psp.lua, read online by the versions before 3.6.0, are copies of the files in AUTOPLUG2/plugins.
Edit only those in AUTOPLUG2, then run this. --check fails when they differ."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
import feed
ROOT = Path(__file__).resolve().parents[2]
FORMAT = 3  # CATALOG_FORMAT of those versions
LISTS = {"plugins.lua": "plugins = {", "psp.lua": "psp_catalog = {"}
def online_text(name: str) -> str:
    text = (ROOT / "AUTOPLUG2/plugins" / name).read_text(encoding="utf-8").replace("\r\n", "\n").strip()
    assert text.startswith(LISTS[name]) and text.endswith("}"), name
    return "Online_Plugins = {" + text[len(LISTS[name]):] + f"\n\nOnline_Format = {FORMAT}\n"
def stripped(path: Path) -> bool:
    """Files left out of the standard edition: programs, big archives, animations and sounds."""
    ext = path.suffix.lower()
    base = ROOT / "AUTOPLUG2/resources"
    if base not in path.parents or path.relative_to(base).parts[0] not in ("plugins", "plugins_psp", "bootanim"):
        return False
    return ext in (".skprx", ".suprx", ".prx", ".vpk", ".rcf", ".wav") or (ext == ".zip" and path.stat().st_size > 32768)
def files_text() -> str:
    base = ROOT / "AUTOPLUG2/resources"
    rows = [f'\t["{p.relative_to(base).as_posix()}"] = {p.stat().st_size},' for p in sorted(base.rglob("*")) if p.is_file() and stripped(p)]
    return "FILES = {\n" + "\n".join(rows) + "\n}\n"
def main() -> None:
    manifest = ROOT / "AUTOPLUG2/plugins/files.lua"
    if "--check" in sys.argv:
        if not manifest.exists() or manifest.read_text(encoding="utf-8") != files_text():
            raise SystemExit("plugins/files.lua non è allineato: esegui scripts/release/sync_catalog.py")
    else:
        manifest.write_text(files_text(), encoding="utf-8", newline="\n")
    for name in LISTS:
        target = ROOT / "plugins" / name
        if "--check" in sys.argv:
            if not target.exists() or target.read_text(encoding="utf-8") != online_text(name):
                raise SystemExit(f"plugins/{name} non è allineato: esegui scripts/release/sync_catalog.py")
        else:
            target.write_text(online_text(name), encoding="utf-8", newline="\n")
    feed.main("--check" in sys.argv)
if __name__ == "__main__":
    main()
