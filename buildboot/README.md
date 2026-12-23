# Build Boot

A kernel plugin for PS Vita: hold **X** while it starts and choose which memory becomes `ux0:`. **Version 1.0. It has only passed the tests on a PC and on an emulated ARM CPU.**

![Build Boot](../docs/images/buildboot.png)

| Entry | What it does |
| --- | --- |
| Start from SD2Vita | SD2Vita on `ux0:`, the Sony card on `uma0:` |
| Start from the Sony memory card | The card on `ux0:`, SD2Vita on `uma0:` |
| Start from the internal memory | Internal on `ux0:`, SD2Vita or the card on `uma0:` |
| Restart in Recovery | With `boot_recovery.skprx` of [PS Vita Recovery Menu](https://github.com/DrinkingSubset/PS-Vita-Recovery-Menu-Project): leaves its flag, and that app opens. Without: explains the buttons of Sony's Safe Mode and turns off |
| Restart in Zeppelin | Leaves `ur0:tai/zeppelin/open.txt` for Tai Zeppelin 1.2 |
| Restart, Turn off | |

Only the memories that are in the console are listed. X: for this start. Square: from now on. Circle: as usual. Without an answer it goes on after 30 seconds.

## How it works

It mounts nothing. StorageMgr reads `ur0:tai/storage_config.txt` when it loads, so a plugin before it in `*KERNEL` can write that file first; 40 seconds later the old file goes back. YAMT Lite is loaded earlier, from `boot_config.txt`: its `yamt.cfg` is written and the Vita restarts, and at that start the old file goes back. The old settings wait in `ur0:tai/buildboot/before.bin`, so a start cut short puts them back too.

The Sony card and the internal memory are looked for in `sdstor0:`. The slot is asked for something inserted, as YAMT Lite does on 3.60 to 3.68, since its driver is not there yet: a game card looks like an SD2Vita.

## Limits

- The full YAMT keeps its settings elsewhere: its memory is chosen in Settings > Devices.
- SceShell's database is one for all memories: bubbles of apps that are on the other one stay and do not open.
- No menu on PlayStation TV.

## Build

```sh
export VITASDK=/path/to/vitasdk
cmake -S . -B build && cmake --build build
python3 tests/test_buildboot.py                  # on a PC
python3 tests/run_arm.py build/buildboot.skprx   # the built file, on an emulated ARM CPU
```

The file in this repository was linked with GNU Arm GCC 13 and vita-elf-create, not with this CMake file.

MIT licence. The menu at boot follows EmergencyMount by teakhanirons (MIT), as Tai Zeppelin does.
