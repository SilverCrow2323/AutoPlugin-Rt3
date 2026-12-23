# Tai Zeppelin

A kernel plugin for AutoPlugin Rt:3rd: a menu before the other plugins start, and a log of what loads. Tried by its author on a PS Vita 1000 (OLED), firmware 3.65 Ensō, also during the start.

![Main page](../docs/images/zeppelin.png)

![Text version](../docs/images/zeppelin-text.png)

## Open it

Hold a button while the console starts:

| Buttons | Version |
| --- | --- |
| **Square** | Text. Lighter: it draws straight on the screen and needs half the memory |
| **R + Square** | Graphics |

Both do the same things. After a start that a plugin has stopped, the graphic one opens by itself.

*Turn off those with problems* turns off in `config.txt`, for good, the plugin that stopped the last start and those that gave an error. *Leave out* does it for one start only. Before every change the file is copied to `ur0:tai/zeppelin/config.bak`.

## How it works

`taizeppelin.skprx` is the first line under `*KERNEL` in `config.txt`. It hooks the function that taiHEN uses to load plugins (`ksceKernelLoadStartModuleForPid`, imported by the module `taihen`). Before each load it writes the path in `ur0:tai/zeppelin/boot.txt` and flushes the file; after it, the result. If a plugin freezes the console, its line has no result, and at the next start the menu opens by itself with that plugin already marked.

- A start is over when nothing has loaded for 20 seconds. The last 5 logs are kept.
- `ur0:tai/zeppelin/open.txt` opens the menu at the next start, once: [Build Boot](../buildboot/README.md) writes it.
- Two starts in a row that never finish open the menu too, on *storage drivers only*.
- Without an answer the menu goes on after 20 seconds.
- `coldboot_reset.skprx` restarts the console on purpose and is not taken for a fault.
- `ux0:` is changed only after the last kernel plugin has loaded, because SD2Vita and USB need their driver. If the mount fails the original one comes back.

## Limits

- It does not see what `boot_config.txt` loads, nor lines above it in `config.txt`.
- A plugin can also do damage after it has loaded. Then the log tells only which one was the last.
- Nobody has published a safe way to enter Safe Mode from a plugin, as far as we know: the menu turns the console off and shows the buttons to hold.
- No menu on PlayStation TV: controllers are not ready that early.

## Build

```sh
export VITASDK=/path/to/vitasdk
cmake -S . -B build && cmake --build build
cp build/taizeppelin.skprx ../AUTOPLUG2/resources/plugins/
python3 tests/test_zeppelin.py          # menu, log and config.txt, on a PC
python3 tests/shots.py pictures        # after the test
```

`src/font.h` and `src/strings.h` are written by the scripts in `tools/`.

MIT licence. The menu at boot follows EmergencyMount by teakhanirons (MIT). The mount points were documented by motoharu, xyz, yifanlu, TheFloW and CelesteBlue.
