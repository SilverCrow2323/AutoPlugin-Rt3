<h1 align="center"><img src="../docs/logo/rtlivearea.png" alt="RtLiveArea Shin" width="640"></h1>

Hides the apps of the PS Vita's system that you do not use from the home screen, without leaving gaps. It adds *System Applications* to the first page of Settings, with its name in each of the console's languages. **Version 3.0, a test: not tried on a console yet.**

It is a new program. What the old RtLiveArea did (styles, icons, quick panel) is gone: this one draws nothing and moves nothing while the home screen is running.

## What is in the page

- **Rt:LiveArea active**: off, every app comes back. The choices are kept
- **Mode**: *Group and Hide* closes the gaps and drops the pages left empty. *Hide in Place* leaves the gap where the icon was
- **Apply and Restart**: the choices are used at the next start
- Each app of the system, with what it is for, a button to open it, and a switch to hide it. A hidden app still opens from here. Settings itself cannot be hidden

## How it works

The order of the home screen is in `ur0:shell/db/app.db`. Sony keeps on a page of its own the apps that have no bubble; that is where the hidden ones go, so no folder is needed. The plugin works on a copy, checks it, and puts it in place of the real one at the next start, before the home screen opens it.

- The order before the first change is kept in `ur0:data/rtlivearea/before.db`
- After three starts that do not last thirty seconds, the order from before the change is put back
- Nothing is uninstalled

**Before taking the plugin off, turn it off and press Apply and Restart**, or the hidden apps stay hidden. To get them back without it: Recovery Menu, *Rebuild database*, which also resets the order of the bubbles.

It has the same file name as the old one, `rtlivearea.suprx`, so it takes its place. In `ur0:tai/config.txt`:

```
*main
ur0:tai/rtlivearea.suprx
*NPXS10015
ur0:tai/rtlivearea.suprx
*NPXS10016
ur0:tai/rtlivearea.suprx
```

Log: `ur0:data/rtlivearea/log.txt`.

## Tests

```sh
python3 tests/test_rtlivearea.py
python3 tests/test_whole.py
python3 tests/run_arm.py rtlivearea.suprx      # unicorn
```

GPL-3.0. The rest of the repository keeps its own licences.

---

<p align="center"><picture><source media="(prefers-color-scheme: dark)" srcset="../docs/logo/spdw-factory-rtlivearea-dark.png"><img src="../docs/logo/spdw-factory-rtlivearea-light.png" alt="SPDW Factory" width="220"></picture></p>
