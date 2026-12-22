# RtLiveArea

A plugin for the PS Vita home screen (firmware 3.65): five styles, a quick panel from the top, a page of news, and pages of options in Sony's Settings. **Version 1.3. 1.2 has run on a PS Vita 1000 (OLED), 3.65 Ensō; 1.3 has only passed the tests on a PC.**

![The styles](../docs/images/styles.png)

| Style | What it is |
| --- | --- |
| Original | Sony's home screen. Panel and news stay |
| Custom | Sony's pages with the layout, shapes, writing and background you choose. The only one that goes with [Engram](https://github.com/chazzarchibald-ops/engram-vita) |
| Android | Dashboards with widgets and an app drawer |
| VitaFlix | A large picture with the description, and rows of covers |
| PS2 BBN | Apps in channels, on a dark blue background |

Android, VitaFlix and PS2 BBN cover the home screen with a page of their own: Engram waits while they are on. **SELECT + left or right** changes style. *Theme & Background > Official Applications* opens or hides Sony's apps.

![Android](../docs/images/launcher.png)

## How it works

SceShell keeps its bubbles, its 3-4-3 grid, folders, order and edit mode. Each frame, on Paf's main thread, the plugin finds the bubbles of the page on screen and changes their position and scale. It gives them back when SceShell animates them, in edit mode and when the page leaves the screen. It writes nothing in SceShell's database. Names are read from `ur0:shell/db/app.db`, read only, and shown by text widgets of its own. A name of ours is there only when the bubble has given way to our picture.

**Buttons.** Paf looks for the next bubble by its size without the scale, 138 px, and jumps over close ones. While a bubble is selected, the plugin takes the D-pad and the stick out of what Paf reads (`inputdevice::pad::SetDeviceHandler`, as LiveArea Search does), chooses the next bubble from the view, leaves only that one selectable and lets one press through. The selection stays Sony's. If it doesn't follow three times, the buttons are left to Sony.

**Pictures.** `icon0.png` is decoded and cut by a worker thread and given to Paf as a surface made from its points (`src/glue.cpp`), as Engram does. If the Vita stops while the first ones are loaded, the next start does without.

**Android, VitaFlix and PS2 BBN** are the plugin's own: SceShell's bubbles wait underneath, unseen and untouched. Apps open with `psgm:open`, Sony's with `sceAppMgrLaunchAppByName2ForShell`.

**With Engram.** Both write the place of the same bubbles. Engram asks Paf for a call each frame (`MainThreadCallList::Register`); we hook that import in its module, take the call and make it ourselves. Before it (`home_release`) each bubble is put where Engram last left it, or at its new place in our layout, which Engram adopts as the bubble's own. After it (`home_frame`) what it did, as an offset and a ratio, is carried over to the layout. Nothing in Engram is changed. If its *Icon Placement* is on, it has the places. If it could not be hooked in time, our views stay off for that start.

**Quick panel and Vita Discover** (`src/over.c`) are planes and texts above the home page, or above the quick menu's contents, which SceShell draws also over a game. Everything it asks of the Vita is done by the worker thread (`src/system.c`). The brightness goes to `/CONFIG/DISPLAY` too, where Sony's slider reads it. Wi-Fi and Bluetooth are not there: SceShell's calls for them are not documented well enough.

**News** are read with `sceHttp` on a thread of their own, only when asked for, 72 KB for each source. Certificates are checked, so most sources need iTLS-Enso. `news.bin` keeps the last ones. If the Vita stops while reading, the next start leaves them off until asked again.

**Hidden apps** are only not shown. Sony's database is never written.

| File | |
| --- | --- |
| `src/layout.c` | Where each view puts bubbles and names. A new view goes here, in `rla.h` and in `VIEW_KEYS` |
| `src/home.c` | What happens in each frame |
| `src/desk.c` | Every app on one page, and the drawers |
| `src/launcher.c`, `src/board.c` | Dashboards: pages, widgets, menus; their file `desk.txt` |
| `src/show.c` | VitaFlix and PS2 BBN |
| `src/back.c` | Backgrounds and the large picture |
| `src/info.c` | Descriptions: `param.sfo` and `ur0:data/rtlivearea/info/<ID>.txt` |
| `src/over.c`, `src/glyphs.c` | The quick panel and Vita Discover, and their small pictures |
| `src/news.c` | RSS and Atom |
| `src/system.c` | Brightness, volume, music, power, network |
| `src/tiles.c`, `src/image.c` | Our pictures of the icons: planes; PNG and GIM |
| `src/rco.c` | A copy of Settings' picture file with Sony's app icons in it |
| `src/names.c` | Reads the names |
| `src/config.c` | Settings file and the options of each style |
| `src/text.c` | The rows and words of the Settings page, English and Italian |
| `src/settings.c` | The hooks in the Settings app: *Theme & Background > Home Screen* |
| `src/glue.cpp` | All the calls to Paf |
| `src/main.c` | Start, safety, settings |

Settings: `ur0:data/rtlivearea/config.txt`, one `key=value` for each line, read again every second. `style` goes from 0 to 4; `view` and `page1` to `page10` take the names in `VIEW_KEYS`; `title1` to `title10` are the names of the pages; the others are numbers, with their limits in `FIELDS` (`src/config.c`).

## Safety

Two starts in a row that don't reach 30 seconds of home screen create `ur0:data/rtlivearea/disabled`, and the plugin stays off. L at start skips it. On any firmware but retail 3.65 it does nothing. Log: `ur0:data/rtlivearea/log.txt`.

## To check on a console

- With Engram: that the icons of every view move with its scroll animations and come to rest in their places (`Engram is here` in the log).
- The panel over the home screen and over the quick menu, with and without a game; that nothing under it answers.
- Brightness and volume, and that Sony's sliders agree afterwards. Music buttons. Standby, restart, turn off.
- Vita Discover with iTLS-Enso (`news:` in the log has the answer of each source), and memory afterwards.
- That a press of the D-pad moves by one, and that a hold doesn't get stuck (`buttons:` in the log).
- That no name is written twice.
- **New in 1.3:** the icons and their shapes in every style, the choice of writing, the large picture of VitaFlix.
- Memory: shapes and dashboards for a long time, with games in between.
- Android, VitaFlix and PS2 BBN: that nothing reacts under the quick menu, the start screen or a dialog.
- Official Applications: the icons, opening, hiding.
- Touch follows a bubble to its new place and size.
- In which order the D-pad goes through the bubbles in each view, and that the views follow it (`a bubble is selected` in the log).
- The entry in Theme & Background, and that the rest of that page still works.
- Names: alignment, size, and that they don't cover an app page or a folder.
- Going in and out of folders, edit mode and apps.

## Limits

Open folders keep the Vita grid. With Sony's pages, they change up and down (in the cross also with left and right on the D-pad), and hold ten bubbles each. A widget is one row high. Pages with cut-out icons don't show the small signs that Sony puts on bubbles. Only the bubble can be touched, not its name.

## Build

```sh
export VITASDK=/path/to/vitasdk
cmake -S . -B build -DPAF_HEADERS=/path/to/ScePaf-RE/include && cmake --build build
cp build/rtlivearea.suprx ../AUTOPLUG2/resources/plugins/
python3 tests/test_rtlivearea.py                    # the logic, on a PC
python3 tests/run_arm.py build/rtlivearea.suprx     # the finished file, on an emulated ARM CPU
python3 tests/previews.py pictures
```

The file in this repository was linked with GNU Arm GCC 13 and vita-elf-create, not with this CMake file, which has not been tried yet.

MIT licence. The way bubbles are found, moved and given back, and the ids of the widgets, come from [Engram](https://github.com/alanpoulain/engram-vita) by badmanwazzy37 (MIT). The entry in Theme & Background: [vita-bootanim](https://github.com/SKGleba/VitaTools) by SKGleba. Paf headers: [ScePaf-RE](https://github.com/GrapheneCt/ScePaf-RE) by GrapheneCt. Text styles and database columns: documented by [mkd-ps5shell](https://github.com/mattkje/mkd-ps5shell). The buttons' handler and opening an app: [LiveArea Search](https://github.com/devnoname120/livearea-search) by devnoname120. Icons in Settings: [Tweaks Reborn](https://github.com/chazzarchibald-ops/vita-tweaks-reborn) by badmanwazzy37 (MIT).
