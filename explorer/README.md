<h1 align="center"><img src="../docs/logo/rtexplorer.png" alt="Esplora Risorse" width="640"></h1>

A file manager inside the PS Vita's Settings, in Sony's own style. The entry has its name in each of the console's languages: *Esplora Risorse*, *File Explorer*, *Datei-Explorer*... The pages speak English, Italian, French, Spanish, German and Portuguese. **Version 1.0 beta.**

> **Never tried on a console yet.** It has passed tests on a PC and on an emulated ARM CPU, with a stand-in for Sony's ScePaf. That finds wrong logic, not what only the real system would do.

![Pages, drawn on a PC](../docs/images/rtexplorer.png)

*Drawn on a PC from the plugin's own pages, not a photo of the console.*

## What it does

Memories and free space, folders, copy, cut, paste, delete, rename, new folder, details, sort, many at once, texts up to 256 KB. Not there: pictures, music, video, archives, VPK, FTP. Those need the memory of an app: [File Manager](https://github.com/WolffsRoom/FileManager) by WolffsRoom, from which the look comes, uses 80 MB.

## How it works

| File | Loaded | What it is |
| --- | --- | --- |
| `rtexplorer.suprx` | with Settings | The entry. Hooks on imports of the Settings app, as HENkaku, VitaDeploy and SettingsDeploy do |
| `rtexplorer_k.skprx` | when it is opened | Settings may not look into most folders: the kernel can. One call, only for Settings |
| `rtexplorer_ui.suprx` | when it is opened | The pages, a Paf plugin of their own above those of Settings |
| `rtexplorer.rco` | when it is opened | Layout and icons |

Nothing of it is loaded at boot, so it cannot keep the console from starting.

## Care of the files

- Sony's partitions and the cartridge are refused twice: by the pages, and by the kernel part.
- `ur0:tai`, `ux0:app` and the other folders the console needs are not deleted, moved or renamed.
- A file is written under another name (`.rxpart`) and takes its own when all of it is there.
- Moving to another memory deletes the original only after the whole copy. The tests make every single step fail, one at a time, and look for losses.
- Nothing is written over: a second copy becomes `name (2)`.

Log: `ur0:data/rtexplorer/log.txt`.

## Build

```sh
git clone --branch test https://github.com/WolffsRoom/FileManager
export VITASDK=/path/to/vitasdk
cmake -S . -B build -DFILEMANAGER=$PWD/FileManager && cmake --build build
python3 tests/test_explorer.py
python3 tests/run_arm.py build      # unicorn
python3 tests/previews.py build pages.png
```

The files in this repository were linked with GNU Arm GCC 13 and vita-toolchain, not with the VitaSDK package.

GPL-3.0, because it follows File Manager. The rest of the repository keeps its own licences.

---

<p align="center"><picture><source media="(prefers-color-scheme: dark)" srcset="../docs/logo/spdw-factory-rtexplorer-dark.png"><img src="../docs/logo/spdw-factory-rtexplorer-light.png" alt="SPDW Factory" width="220"></picture></p>
