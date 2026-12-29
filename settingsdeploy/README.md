<h1 align="center"><img src="../docs/logo/settingsdeploy.png" alt="SettingsDeploy" width="640"></h1>

The menu of [VitaDeploy](https://github.com/SKGleba/VitaDeploy) by SKGleba as the last entry of the PS Vita's Settings, with **Install HENkaku**, which opens the browser at jailbreak.psp2.dev. English and Italian. **Version 1.1** is the source kept here; the catalogue has 2.0 beta, still being tried, whose source will follow. Made and tested on a PS Vita 1000 (OLED), 3.65 Ensō. Still in development: what is new here has yet to be tried on the console. If the Vita does not start, hold L while turning it on.

## How it works

`src/main.c` hooks imports of the Settings app: the page is added to the first one as its XML is loaded, `/CONFIG/SDPL` is answered in place of the registry, and buttons with our ids are ours.

VitaDeploy's app gets its orders through a kernel module, `vdkernel`. When an entry is pressed we load it as its launcher does: from the app's folder on `ux0:`, from `vs0:`, or the copy that comes with this plugin in `ur0:data/settingsdeploy/` (`cfgk_v05.skprx` and `naavls.skprx`, from VitaDeploy 1.2.3 by SKGleba, MIT, unchanged). Only the kernel's loader can say if a file is there: Settings may not look into `ux0:app`. A small module of ours (`helper/vd.c`, kept inside the plugin and written to `ur0:data/settingsdeploy/vd.suprx`) passes the orders and goes away: it is separate because its import is resolved only once `vdkernel` is there. Then VitaDeploy opens. Without the app those entries only say that it is missing.

Formatting uses the function inside Sony's Settings, found where VitaDeploy finds it and only if it is there (3.60 and 3.65).

Entries with **!** can cost data or the console. They work only after *I Know What I Am Doing* has been turned on, and it goes off after each one. A firmware older than the console's first one is refused.

Log: `ur0:data/settingsdeploy/log.txt`.

## Build

```sh
export VITASDK=/path/to/vitasdk
cmake -S . -B build && cmake --build build
python3 tests/test_settingsdeploy.py
python3 tests/run_arm.py settingsdeploy.suprx vd.suprx
```

The file in this repository was linked with GNU Arm GCC 13 and vita-elf-create, not with this CMake file.

MIT licence, with VitaDeploy's own (MIT) for what comes from it.

---

<p align="center"><picture><source media="(prefers-color-scheme: dark)" srcset="../docs/logo/spdw-factory-settingsdeploy-dark.png"><img src="../docs/logo/spdw-factory-settingsdeploy-light.png" alt="SPDW Factory" width="220"></picture></p>
