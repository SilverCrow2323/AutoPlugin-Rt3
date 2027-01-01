#!/usr/bin/env bash
# Portable UMAO! tests. No Vita hardware or VitaSDK is required.
set -euo pipefail

HERE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd -- "$HERE/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
CC="${CC:-cc}"

cd "$ROOT"

echo "[UMAO] Building portable plugin unit tests"
"$CC" -std=gnu11 -Wall -Wextra -Iplugin plugin/test_names.c plugin/names.c -o "$TMP/test_names"
"$CC" -std=gnu11 -Wall -Wextra -Iplugin plugin/test_redirect.c plugin/redirect.c -o "$TMP/test_redirect"
"$CC" -std=gnu11 -Wall -Wextra -Iplugin plugin/test_share.c plugin/share.c -o "$TMP/test_share"
"$TMP/test_names"
"$TMP/test_redirect"
"$TMP/test_share"

echo "[UMAO] Building kernel-hook tests against the Vita API mocks"
"$CC" -std=gnu11 -Itests/kernel -Iplugin tests/kernel/t.c plugin/redirect.c plugin/share.c -o "$TMP/test_kernel"
"$TMP/test_kernel" > "$TMP/kernel.log"
tail -n 1 "$TMP/kernel.log"

echo "[UMAO] Building the virtual-drive tests"
mkdir -p "$TMP/disk/app/PCSB01075/Media" "$TMP/disk/app/PCSB01075/sce_sys" "$TMP/disk/patch/PCSB01075"
printf 'SCE\\0fixture-eboot' > "$TMP/disk/app/PCSB01075/eboot.bin"
printf 'fixture-sfo' > "$TMP/disk/app/PCSB01075/sce_sys/param.sfo"
dd if=/dev/zero of="$TMP/disk/app/PCSB01075/Media/日本.dat" bs=777777 count=1 status=none
printf 'patch' > "$TMP/disk/patch/PCSB01075/eboot.bin"
COUNT="$(find "$TMP/disk/app/PCSB01075" -mindepth 1 -printf '.' | wc -c)"
"$CC" -std=gnu11 -pthread -Itests/kernel -Itests/drive -Iplugin tests/drive/t.c plugin/names.c -o "$TMP/test_drive"
"$TMP/test_drive" "$TMP/disk" "$COUNT"

echo "[UMAO] Building and running the standalone app's host-side integration tests"
printf 'SCE\\0UMAO-test-plugin' > "$TMP/umabridge.skprx"
python3 tools/fake.py "$TMP/app-root" "$TMP/umabridge.skprx"
"$CC" -std=gnu11 -O1 -g -DTEST -fsanitize=address,undefined -fno-omit-frame-pointer \
  -Isrc -Ihost src/core.c src/bubble.c src/setup.c src/font.c src/ui.c src/img.c \
  host/plat_host.c tests/test.c -lm -o "$TMP/test_app"
ASAN_OPTIONS=detect_leaks=0 "$TMP/test_app" "$TMP/app-root"

echo "[UMAO] All portable tests passed."
