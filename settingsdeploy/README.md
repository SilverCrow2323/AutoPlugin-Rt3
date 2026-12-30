<p align="center"><img src="../docs/logo/settingsdeploy.png" alt="Settings Deploy" width="640"></p>

<p align="center"><b>Built on <a href="https://github.com/SKGleba/VitaDeploy">VitaDeploy</a>, the groundbreaking work of SKGleba. Without it, none of this would be possible.</b></p>

The tools to set up a PS Vita, in its own Settings, right below the HENkaku entry. English and Italian. **Version 2.0, a beta: it does not install firmware yet.** It also adds *End Session* as the last entry of Settings: standby, restart, turn off, screen off, close the open applications. What is new in test 7 has not been tried on a console.

What can change the console stays grey until *I know what I'm doing* is on. The file manager always works. If Settings can't grey a row, the button refuses all the same.

The page takes only the memory it needs (about 10 KB more than Sony's own page): three plugins with 128 KB each were too many for Settings.

## What comes from whom

| Part | Author |
| --- | --- |
| The idea, the steps of a firmware installation, `cfgk_v05.skprx`, `naavls.skprx`, formatting | SKGleba, VitaDeploy (MIT) |
| The server the firmwares come from | SKGleba. The files are Sony's originals, in two parts, checked after the download |
| modoru, which lets Sony's updater go back to an older firmware | TheFloW (MIT) |
| HENkaku, taiHEN, Enso | Team molecule |
| The page, the engine, the checks | sirpips, SPDW Factory (MIT) |

## How a firmware is installed

The firmware is not changed. Sony's updater installs Sony's file; modoru changes a few answers in memory, so that the updater accepts an older version. At the end Enso is written to the boot area, and HENkaku and the plugins are put in `ur0:tai`. A firmware older than the one the console was made with is refused.

## Build and tests

`src/` is the page, `engine/` a program started from its file with no bubble (`engine/src/launch.c`), `helper/` passes orders to the kernel module.

```sh
python3 tests/test_settingsdeploy.py
python3 tests/run_arm.py settingsdeploy.suprx vd.suprx
python3 tests/run_engine.py engine.self picture.png
```

Logs: `ur0:data/settingsdeploy/log.txt` and `engine.txt`.
