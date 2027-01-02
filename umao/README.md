<h1 align="center"><img src="docs/logo/umao.png" alt="UMAO!" width="560"></h1>

**The games on `uma0:` finally start, without swapping memories.** PS Vita games, homebrew, PSP and PS1, all from one app, each with its bubble.

<p align="center"><img src="docs/shots/opening.gif" alt="The opening: a memory card falls like a meteor and the name appears" width="480"></p>

## How to use it

1. Download the latest `UMAO.vpk` from [GitHub Releases](https://github.com/SilverCrow2323/AutoPlugin-Rt3/releases/latest) and install it with VitaShell. Unsafe homebrew must be on in HENkaku Settings.
2. Open UMAO!: everything on `uma0:` is there. **X** starts it.
3. A Vita game or a homebrew needs a bubble: the app makes it, a few MB on `ux0:`. The game stays on `uma0:`.
4. The first time it asks to turn its plugin on. When a game has started, **START** > *Install the plugin for good*: the bubbles then work after a restart too.

PSP and PS1 start with Adrenaline and AdrBubbleBooter, and with the launch bubble of RetroFlow or Vita Launcher. For these a bubble of their own is up to you: Triangle makes it.

![The main screen, with invented games](docs/shots/grid.png)

START has the font, the size of the text and the language, English or Italian.

![The menu](docs/shots/menu.png)

## Good to know

- Tried on **one console**: PS Vita 1000, 3.65 Ensō, SD2Vita as `ux0:` and a Sony card as `uma0:`. Homebrew and encrypted games started, up to 4 GB. Not every game has been tried.
- If an encrypted game stops: START > *Encrypted games*, and choose Method B. Or Triangle > *Copy it all to ux0*.
- Saves and licences stay on `ux0:`. **Deleting a bubble from the LiveArea also deletes its saves there**: that is the Vita, not the app.
- The app never deletes files, and does not take its plugin away. To turn it off use AutoPlugin Rt:3, or remove `ur0:tai/umabridge.skprx` from `config.txt`.
- If the Vita does not start, hold **L** while turning it on.
- If something does not work: START > *Diagnosis*, and send a photo of that page.

## How it works

`plugin/` has the kernel plugin. When a game with a bubble of UMAO! starts, it gets a read-only drive made of its folder on `uma0:` (`plugin/drive.c`). It is made only then: the start of the console is not touched. `VITASDK=... VITA2D=... VITA_HEADERS=... sh build.sh` builds it. `VITA_HEADERS` is optional and should point to a current `vita-headers/include` directory when the SDK's bundled kernel headers do not yet expose the VFS argument types used by the bridge. The build fails immediately if the bridge compile or packaging step fails. With the default `SYNC_RESOURCES=1`, it copies the resulting `umabridge.skprx` into `AUTOPLUG2/resources/plugins/`. The standalone package is produced at `out/UMAO.vpk`; CI publishes that exact tested artifact as a GitHub Release asset instead of storing a generated VPK in the source tree. Set `SYNC_RESOURCES=0` in CI to keep the build read-only and compare generated binaries against the tracked AutoPlugin resources.

`engine/` is the same program without its pages: a module that AutoPlugin Rt:3 loads for its *UMA0! Toolset*, in Games. It is asked through files and built with `engine/build.sh`. Since 3.7.0 AutoPlugin does everything this app does, so the app is for those who want it on its own.

## Tests on a PC

The portable low-level tests need GCC, Python 3 and Pillow. From this directory run:

```sh
python3 -m pip install pillow
bash tests/run-portable.sh
```

This compiles and runs the path/name/share tests, the kernel-hook tests against the local Vita API mocks and the standalone app's host-side integration tests. No Vita hardware or VitaSDK is required for this suite. The deeper VFS/virtual-drive stress test in `tests/drive/t.c` uses VitaSDK headers and should be run separately in a VitaSDK-equipped development environment.

The AutoPlugin Rt:3 UMA0! Toolset integration tests are in `../tests/test_uma0.py`; they are also run by the dedicated GitHub Actions workflow when UMAO or its integration changes. That workflow additionally builds the Vita VPK and AutoPlugin engine with a pinned VitaSDK image, runs the VFS/virtual-drive stress test in `tests/drive/t.c`, and checks that the bridge and engine binaries packaged for the two entry points match. These automated tests do not replace testing on physical Vita hardware.

Thanks to shoui520 (app0stream: redirecting the mount, and what PFS needs from the drive below it), TheFloW (VitaShell), LMAN (AdrBubbleBooter), xerpi (vita2d), Sean Barrett (stb). Fonts Rubik, Exo 2 and JetBrains Mono, OFL 1.1. libvita2d's MIT notice is bundled in the VPK. GPL-3.0. Written with the help of AI.

<p align="center"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/logo/spdw-factory-umao-dark.png"><img src="docs/logo/spdw-factory-umao-light.png" alt="SPDW Factory" width="220"></picture></p>
