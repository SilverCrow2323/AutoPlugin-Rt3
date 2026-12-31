<h1 align="center"><img src="../docs/logo/tai-zeppelin.png" alt="Tai Zeppelin" width="640"></h1>

A kernel plugin for AutoPlugin Rt:3: a menu before the other plugins start, and a log of what loads. Made and tested on a PS Vita 1000 (OLED), 3.65 Ensō. Still in development: what is new here has yet to be tried on the console. If the Vita does not start, hold L while turning it on.

![Main page](../docs/images/zeppelin.png)

![Text version](../docs/images/zeppelin-text.png)

## Open it

Hold a button while the console starts:

| Buttons | Version |
| --- | --- |
| **Square** | Graphics |
| **R + Square** | Text. Lighter: it draws straight on the screen and needs half the memory |

Both do the same things. After a start that a plugin has stopped, the graphic one opens by itself. Other buttons are chosen in *Options* or in AutoPlugin Rt; one of the two can be turned off, never both. They are in `ur0:tai/zeppelin/settings.txt`: `graphic=square`, `text=r+square`, `ux0=auto`, `wait=20`, `fix=on`.

- The menu has sections: Start, Diagnosis, Plugins, config.txt and boot_config.txt, Files, Memory and SD, Options.
- For every problem it says what is wrong, why it happened and what the repair does: missing file, plugin that is needed and is off, wrong order, conflict, other firmware, plugin new since the last good start.
- It knows what AutoPlugin knows: names, descriptions, conflicts with their reason, order. AutoPlugin writes it at every opening.
- It opens by itself after a start that a plugin stopped, that stayed on a still screen, that never finished twice, or that had new errors.
- If nobody answers it repairs config.txt where it is safe, and a plugin that stopped two starts goes off. Always with a copy. Options turns this off.
- Triangle on a plugin moves it: up and down take it along. The same in AutoPlugin, in the plugin manager.
- Square opens config.txt, Triangle boot_config.txt, and they can be edited line by line. In boot_config.txt the lines of the system are locked.
- After every good start a copy of config.txt is kept: one row puts it back, another undoes the last change.
- Find the plugin that gives trouble: half of the plugins at every start, until it has a name.
- File manager before the plugins load: copy, move, rename, delete, new folder, read a text. Left and right skip a page in every list.
- Memory and SD does what EmergencyMount did: the memories as a USB drive on the PC. It also checks an SD card that the Vita wants to format, and can keep it as ux0: at every start.

`src/check.c` looks for what is wrong, says why and repairs it; `src/pages.h` has the lists, the memories, the editor and the file manager. `ur0:tai/zeppelin/know.txt` is written by AutoPlugin from its catalogue (`zeppelin_knowledge` in `AUTOPLUG2/scripts/psvita/zeppelin.lua`): without it the pairs and the order that `tools/clash.py` put in `src/clash.h` are used. A test compares the two, and the answers that the app and the menu give for the same faults. The USB drive follows EmergencyMount and VitaShell; before the SD driver has loaded, the microSD is made readable with the two patches of StorageMgr, only while the menu is open and only over the code they were made for. The mark that a PC leaves on an exFAT card (one bit of its first sector) is removed only when asked.

*Turn off those with problems* turns off in `config.txt`, for good, the plugin that stopped the last start and those that gave an error. *Leave out* does it for one start only. Before every change the file is copied to `ur0:tai/zeppelin/config.bak`; what was repaired is in `repairs.txt`, and `config.good` is the config.txt of the last start that went well.

What is turned off stays out of the start that is going on; anything else counts from the next one, because taiHEN has already read the file. The driver of the memories and henkaku are never turned off by a repair.

## How it works

`taizeppelin.skprx` is the first line under `*KERNEL` in `config.txt`. It hooks the function that taiHEN uses to load plugins (`ksceKernelLoadStartModuleForPid`, imported by the module `taihen`). Before each load it writes the path in `ur0:tai/zeppelin/boot.txt` and flushes the file; after it, the result. If a plugin freezes the console, its line has no result, and at the next start the menu opens by itself with that plugin already marked.

- A start is over when nothing has loaded for 20 seconds. The last 5 logs are kept.
- `ur0:tai/zeppelin/open.txt` opens the menu at the next start, once. Another program can write it.
- Two starts in a row that never finish open the menu too, on *storage drivers only*.
- A start whose picture never changed opens it too, and so do plugins with an error, once for every new set of them (`seen.txt`).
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

**A start that stops after the plugins.** When nothing has been loaded for 20 seconds the start is over. In that time the plugin only looks at which picture the display shows (`ksceDisplayGetProcFrameBufInternal`): if it never changes it writes `STILL` in the log. Then no plugin failed, and those under `*main` are the ones to look at.

---

<p align="center"><picture><source media="(prefers-color-scheme: dark)" srcset="../docs/logo/spdw-factory-zeppelin-dark.png"><img src="../docs/logo/spdw-factory-zeppelin-light.png" alt="SPDW Factory" width="220"></picture></p>
