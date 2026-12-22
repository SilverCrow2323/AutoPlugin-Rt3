# RtLiveArea

A plugin for the PS Vita home screen (firmware 3.65): sixteen views and a page of options in Sony's Settings. **Version 1.0, not tried on a real console yet.**

![The views](../docs/images/livearea.png)

Vita grid, grid with names, tidy grid, list in two columns, compact list, one big bubble, honeycomb, ring, cross, carousel, wheel, dock, clock, stairs, edges, wave. Eight ready styles, a view for each page, six page transitions, floating, depth with the motion sensor, colours.

## How it works

SceShell keeps its bubbles, its 3-4-3 grid, folders, order and edit mode. Each frame, on Paf's main thread, the plugin finds the bubbles of the page on screen and changes their position and scale. It gives them back when SceShell animates them, in edit mode and when the page leaves the screen. It writes nothing in SceShell's database. Names are read from `ur0:shell/db/app.db`, read only, and shown by text widgets of its own. Cross, carousel, wheel and dock turn around the bubble that has Sony's own focus: the plugin only reads it.

| File | |
| --- | --- |
| `src/layout.c` | Where each view puts bubbles and names. A new view goes here, in `rla.h` and in `VIEW_KEYS` |
| `src/home.c` | What happens in each frame |
| `src/names.c` | Reads the names |
| `src/config.c` | Settings file and ready styles |
| `src/text.c` | The rows and words of the Settings page, English and Italian |
| `src/settings.c` | The hooks in the Settings app: *Theme & Background > RtLiveArea* |
| `src/glue.cpp` | All the calls to Paf |
| `src/main.c` | Start, safety, settings |

Settings: `ur0:data/rtlivearea/config.txt`, one `key=value` for each line, read again every second. `view` and `page1` to `page10` take the names in `VIEW_KEYS`; `title1` to `title10` are the names of the pages; the others are numbers, with their limits in `FIELDS` (`src/config.c`).

## Safety

Two starts in a row that don't reach 30 seconds of home screen create `ur0:data/rtlivearea/disabled`, and the plugin stays off. L at start skips it. On any firmware but retail 3.65 it does nothing. Log: `ur0:data/rtlivearea/log.txt`.

## To check on a console

- Touch follows a bubble to its new place and size.
- In which order the D-pad goes through the bubbles in each view, and that the views follow it (`a bubble is selected` in the log).
- The entry in Theme & Background, and that the rest of that page still works.
- Names: alignment, size, and that they don't cover an app page or a folder.
- Going in and out of folders, edit mode and apps.

## Limits

Open folders keep the Vita grid. Pages change as Sony does, up and down, also in the cross. A page still holds ten bubbles. Only the bubble can be touched, not its name.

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

MIT licence. The way bubbles are found, moved and given back, and the ids of the widgets, come from [Engram](https://github.com/alanpoulain/engram-vita) by badmanwazzy37 (MIT). The entry in Theme & Background: [vita-bootanim](https://github.com/SKGleba/VitaTools) by SKGleba. Paf headers: [ScePaf-RE](https://github.com/GrapheneCt/ScePaf-RE) by GrapheneCt. Text styles and database columns: documented by [mkd-ps5shell](https://github.com/mattkje/mkd-ps5shell).
