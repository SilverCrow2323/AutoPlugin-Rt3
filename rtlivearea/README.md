<h1 align="center"><img src="../docs/logo/rtlivearea.png" alt="RtLiveArea" width="640"></h1>

A plugin that gives the PS Vita (firmware 3.65) another home screen, with a quick panel from the top and a page of news. Options are in Sony's Settings. **Version 2.2.1, a beta.** Made and tested on a PS Vita 1000 (OLED), 3.65 Ensō. Still in development: what is new here has yet to be tried on the console. If the Vita does not start, hold L while turning it on.

![The styles](../docs/images/styles.png)

| Style | What it is |
| --- | --- |
| The Vita's own | Sony's home screen. Panel and news stay |
| Android | Dashboards with widgets and an app drawer |
| VitaFlix | A large picture with the description, and rows of covers |
| PSVBBN | Apps in channels, after the PlayStation BB Navigator |
| OSDPS2 | After the PS2's own menu: Browser, then a memory card or a disk for each kind of app. Drawings, animation and sound are ours |
| Custom LiveArea | An app of yours in place of the home screen |

In Settings only the page of the style in use shows its options. The first four pages of ours cover the home screen: Engram waits while they are on. **SELECT + left or right** goes round them. *Theme & Background > Official Applications* opens or hides Sony's apps.

![Android](../docs/images/launcher.png)


- 2.2.1: the pictures are PNG files in memory that Paf reads by itself, the only way a console on 3.65 shows them. Before, they were white squares, and could stop the console.
- The pictures of the applications are drawn in another way, the one that the other home plugins use, and Preferences says how many are ready.
- In the Vita's Settings the options are in sections, each with its icon: Change Layout, LiveArea Widgets, Quick Panel, System Applications, Vita Discover, Preferences. In Preferences each part turns on and off.
- Widgets on the Vita's own home screen: clock, day, battery or free space, one for each corner.
- The Quick Panel follows the finger: drag it down from the top edge, back up to close it. While you hold PS there are also three switches: layouts, widgets, hidden applications.
- Hidden applications leave no hole: the other bubbles of the page move up. No folder is needed.

## How it works

**An app in place of the home screen** (`src/keep.c`). SceShell can't be left out: it is what opens apps, and holds Wi-Fi, sound, notices and the PS menu. So it stays underneath, black, and the app is opened as soon as the home screen is up and again each time it would come back. Not while a game is paused, since its page is needed to go back to it. Holding L on the way back gives Sony's home screen until the app is opened by hand. After five tries that lead nowhere, or three quick crashes, it stops.

**PSP2XMB** is a plugin of its own, no longer a style since 2.1. When its module is found in SceShell the home screen is left to it.

**Start animation and sound** (`src/intro.c`, `src/chime.c`): planes above everything, once, when the home screen first shows. The sound is worked out from a few notes while it plays; the audio port is there only meanwhile. It comes after Sony's own start pictures, which belong to an earlier stage.

SceShell keeps its bubbles, its 3-4-3 grid, folders, order and edit mode. Each frame, on Paf's main thread, the plugin finds the bubbles of the page on screen and changes their position and scale. It gives them back when SceShell animates them, in edit mode and when the page leaves the screen. It writes nothing in SceShell's database. Names are read from `ur0:shell/db/app.db`, read only, and shown by text widgets of its own. A name of ours is there only when the bubble has given way to our picture.

**Buttons.** Paf looks for the next bubble by its size without the scale, 138 px, and jumps over close ones. While a bubble is selected, the plugin takes the D-pad and the stick out of what Paf reads (`inputdevice::pad::SetDeviceHandler`, as LiveArea Search does), chooses the next bubble from the view, leaves only that one selectable and lets one press through. The selection stays Sony's. If it doesn't follow three times, the buttons are left to Sony.

**Pictures.** `icon0.png` is decoded and cut by a worker thread. Its points become a PNG with four bytes each and no palette, in memory, which Paf opens as a `MemFile` and loads with `Surface::Load` (`src/glue.cpp`), the way psp2xmb does. A `Surface` made and filled by hand is refused on 3.65. If the Vita stops while the first ones are loaded, the next start does without.

**Android, VitaFlix and PSVBBN** are the plugin's own: SceShell's bubbles wait underneath, unseen and untouched. Apps open with `psgm:open`, Sony's with `sceAppMgrLaunchAppByName2ForShell`.

**With Engram.** Both write the place of the same bubbles. Engram asks Paf for a call each frame (`MainThreadCallList::Register`); we hook that import in its module, take the call and make it ourselves. Before it (`home_release`) each bubble is put where Engram last left it, or at its new place in our layout, which Engram adopts as the bubble's own. After it (`home_frame`) what it did, as an offset and a ratio, is carried over to the layout. Nothing in Engram is changed. If its *Icon Placement* is on, it has the places. If it could not be hooked in time, our views stay off for that start.

**Quick panel and Vita Discover** (`src/over.c`) are planes and texts above the home page, or above the quick menu's contents, which SceShell draws also over a game. Everything it asks of the Vita is done by the worker thread (`src/system.c`). The brightness goes to `/CONFIG/DISPLAY` too, where Sony's slider reads it. Wi-Fi and Bluetooth are not there: SceShell's calls for them are not documented well enough.

**News** are read with `sceHttp` on a thread of their own, only when asked for, 72 KB for each source. The signatures of these public pages are not checked, only for these requests; most sources still need TLS 1.2 (iTLS-Enso or TLS Fixer). `news.bin` keeps the last ones. If the Vita stops while reading, the next start leaves them off until asked again.

**Downloads.** AutoPlugin Rt gets the news (`feeds/<source>.xml`) and the descriptions (`info/<ID>.txt`, from Wikipedia) in the background while it is open, if `auto_news` and `auto_info` are on: its own TLS needs no iTLS-Enso. It leaves `feeds/new`, and the worker thread reads those files again without using the network. *Download now* in Settings writes `want_news` or `want_info` and opens AutoPlugin Rt. Sources of your own, six at most: rows with Sony's keyboard (`text_field`) in *Vita Discover*, whose strings are answered in place of the registry; they are kept in `feeds.txt`, `Name|address` a line.

**Hidden apps** are only not shown. Sony's database is never written.

| File | |
| --- | --- |
| `src/layout.c` | Where each view puts bubbles and names. A new view goes here, in `rla.h` and in `VIEW_KEYS` |
| `src/home.c` | What happens in each frame |
| `src/desk.c` | Every app on one page, and the drawers |
| `src/launcher.c`, `src/board.c` | Dashboards: pages, widgets, menus; their file `desk.txt` |
| `src/show.c` | VitaFlix, PSVBBN and OSDPS2 |
| `src/keep.c` | An app in place of the home screen: when to open it |
| `src/intro.c`, `src/chime.c` | Start animation and sound |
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

Settings: `ur0:data/rtlivearea/config.txt`, one `key=value` for each line, read again every second. `style`: 0 the Vita's own, 2 Android, 3 VitaFlix, 4 PSVBBN, 5 nothing since 2.1 (it was PSP2XMB), 6 the app in `launcher`, 7 OSDPS2. The others are numbers, with their limits in `FIELDS` (`src/config.c`). The views of 1.3's Custom style are still in `src/layout.c`: Android uses one, the rest is only reached by the tests.

## Its own page

As [psp2xmb](https://github.com/originalflava/psp2xmb) by originalflava showed: a Paf plugin loaded while SceShell starts opens a page above the home screen (`page/rtlivearea.xml`, built by `page/build.py` into `src/page_rco.c`). The technique is theirs, the code is ours. SceShell's bubbles are hidden once, while that page shows. If it cannot be opened, or the last start stopped there, the styles are drawn on SceShell's own page as in 1.4.

## Safety

Two starts in a row that don't reach 30 seconds of home screen create `ur0:data/rtlivearea/disabled`, and the plugin stays off. L at start skips it. On any firmware but retail 3.65 it does nothing. Log: `ur0:data/rtlivearea/log.txt`.

## To check on a console

- With Engram: that the icons of every view move with its scroll animations and come to rest in their places (`Engram is here` in the log).
- The panel over the home screen and over the quick menu, with and without a game; that nothing under it answers.
- Brightness and volume, and that Sony's sliders agree afterwards. Music buttons. Standby, restart, turn off.
- Vita Discover with iTLS-Enso (`news:` in the log has the answer of each source), and memory afterwards.
- That a press of the D-pad moves by one, and that a hold doesn't get stuck (`buttons:` in the log).
- That no name is written twice.
- **New in 1.4:** that the pages of the styles not in use show only their first line (`rows by style` in the log; otherwise all rows show and do no harm).
- *Custom LiveArea*: how long the home screen shows before the app, a game started from it, PS from the app and from a game, L.
- *Vita Discover* in Settings: that the rows of your own sources open the keyboard and keep what is typed.
- *Downloads*: that *Download now* opens AutoPlugin Rt from Settings, and that Vita Discover shows what it got.
- Start animations and sounds, with and without the lock screen.
- Memory: shapes and dashboards for a long time, with games in between.
- Android, VitaFlix and PSVBBN: that nothing reacts under the quick menu, the start screen or a dialog.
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

---

<p align="center"><picture><source media="(prefers-color-scheme: dark)" srcset="../docs/logo/spdw-factory-rtlivearea-dark.png"><img src="../docs/logo/spdw-factory-rtlivearea-light.png" alt="SPDW Factory" width="220"></picture></p>
