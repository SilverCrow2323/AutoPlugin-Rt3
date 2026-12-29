<h1 align="center"><img src="docs/logo/autoplugin-rt.png" alt="AutoPlugin Rt:3" width="760"></h1>

<p align="center">Plugins, apps and config files of a PS Vita or PlayStation TV, managed on the console.</p>

<p align="center"><b><a href="https://github.com/SilverCrow2323/AutoPlugin-Rt3/releases">Download</a></b> · <a href="docs/GUIDE.md">User guide</a> · <a href="docs/GUIDA.it.md">Guida in italiano</a> · <a href="docs/PLUGINS.md">Plugin list</a> · <a href="CHANGELOG.md">Changelog</a> · <a href="docs/DEVELOPMENT.md">Development</a></p>

<p align="center"><img src="docs/images/intro.gif" alt="The start animation" width="480"></p>

> [!WARNING]
> Tested and working on a PS Vita 1000 (OLED), firmware 3.65 Ensō, with SD2Vita. Other models and firmwares are not confirmed. Copy `ur0:tai/config.txt` (and `boot_config.txt`, if you have it) to a PC before you use it.

It is a fork of [AutoPlugin2](https://github.com/ONElua/AutoPlugin2). It has its own Title ID (`RTAP00001`) and its own folder, so it installs next to the original without touching it.

## Which file do I download?

| | Standard | Full |
| --- | --- | --- |
| Size | about 8 MB | about 20 MB |
| Plugin files | downloaded from this repository when you install a plugin | inside the VPK |
| Without Wi-Fi | only what you have already downloaded | almost everything |

They are the same app: installing one replaces the other. In the Standard edition, **Settings > Download all the files** gets everything at once. In both, a few plugins and all the apps come from their authors.

You need a console with HENkaku or Ensō, and *Enable Unsafe Homebrew* turned on in HENkaku Settings.

## What it does

- **Plugins.** Install, update, remove and search. Folders by topic, with a frame around the ones among which only one can stay, and a recommended choice. Conflicts are in every card and shown before you install. Your notes on each plugin stay on the console.
- **Quick panel.** Select opens it from any page: the sections of the menu, quick launch for your apps, the state of the console, what you have changed. Buttons, touch and sticks work the same way everywhere.
- **Plugins by game.** Your games, with the plugins made for each one.
- **PSP plugins** for Adrenaline, with their lines in `vsh.txt`, `game.txt` and `pops.txt`.
- **Apps and installers.** Homebrew downloaded from the authors, plus PKG and PSM Runtime installers, and the PSP firmware for Adrenaline.
- **Games and app manager.** Sizes, saves, updates and mods on or off, copy, move, uninstall, VPK of a homebrew.
- **Config and boot.** Editors for `config.txt` and `boot_config.txt`. At every start the files are checked and simple mistakes are repaired, after a backup.
- <img src="docs/logo/icon-zeppelin.png" alt="" width="28" align="top"> **[Tai Zeppelin](zeppelin/README.md)**. Hold Square (graphics) or R + Square (text) at start, or the buttons you choose, for a recovery menu: file manager, check of an SD card that the Vita wants to format, memories as a USB drive on the PC, start without plugins, leave out or turn off those with problems, choose what goes on `ux0:`. It logs every plugin that loads and finds the one that stops the Vita.
- <img src="docs/logo/icon-rtlivearea.png" alt="" width="28" align="top"> **[RtLiveArea](rtlivearea/README.md)** (new, experimental). Another home screen: Android, VitaFlix, PSVBBN, OSDPS2, or an app of yours in its place. A start animation and sound for each style, a quick panel from the top, also in games, and a page of news. Set in the Vita's own Settings.
- <img src="docs/logo/icon-settingsdeploy.png" alt="" width="28" align="top"> **[SettingsDeploy](settingsdeploy/README.md)**. The menu of VitaDeploy inside the Vita's Settings, with its kernel parts, and Install HENkaku.
- <img src="docs/logo/icon-rtexplorer.png" alt="" width="28" align="top"> **[Esplora Risorse](explorer/README.md)** (new, beta). An entry in the Vita's Settings that opens the File Manager app, or VitaShell.
- **Rt:Newsletter.** What is new in the app and its plugins, in eleven languages.
- **Options of the plugins.** Boot animation and sound, Quick Menu, QuickLauncher, Sharpscale, LiveArea wave.
- **Clean the memory.** Folders left behind by titles that are not installed any more.

Menus and guides are in 11 languages. Some plugin descriptions are only in English.

| | |
| --- | --- |
| ![Home](docs/images/home-rt.png) | ![Plugin list](docs/images/plugins.png) |
| ![Plugins menu](docs/images/menu.png) | ![Quick Menu group](docs/images/group.png) |
| ![Settings](docs/images/settings.png) | ![App catalogue](docs/images/apps.png) |
| ![Previews](docs/images/previews.png) | ![Fonts](docs/images/fonts.png) |
| ![Rt:Newsletter](docs/images/news.png) | ![Guides](docs/images/guides.png) |
| ![Tai Zeppelin](docs/images/zeppelin.png) | ![Tai Zeppelin, text version](docs/images/zeppelin-text.png) |

There are four looks: Rt, Megastructure, AutoPlugin 2 and Classic.

| | | |
| --- | --- | --- |
| ![Megastructure](docs/images/home-mega.png) | ![AutoPlugin 2](docs/images/home-ap2.png) | ![Classic](docs/images/home-classic.png) |

## If the Vita does not start

1. Turn it on **holding L**: the plugins in `config.txt` are skipped. Then open the app and use *Plugins > Config files and recovery > Restore the previous config.txt*.
2. If Tai Zeppelin was installed, the menu opens by itself after a start stopped by a plugin, or with **Square**.
3. In the same menu, *Memory and SD* opens the memories on a PC over USB, and *Files* is a file manager.
4. Safe Mode: with the console off, hold **R + PS + power** for 5 seconds.

More in the [user guide](docs/GUIDE.md#if-something-goes-wrong).

## Updates from AutoPlugin2

Once a day this repository looks at the original AutoPlugin2. New and newer plugins are added here, unless this list already has the same version or a newer one. The app then offers them in its online update.

## Credits

Original app by **TheHeroGAC**, **gdljjrod** and **DevDavisNunez** (ONElua Team). Rintromped by **sirpips [SPDW Factory Lab]**. Every plugin belongs to its author: see the [plugin list](docs/PLUGINS.md) and the [full credits](docs/CREDITS.md).

Licence: [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/), as the original. Plugins and apps keep their own licences. You use the app and the plugins at your own risk.

---

<p align="center"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/logo/spdw-factory-autoplugin-dark.png"><img src="docs/logo/spdw-factory-autoplugin-light.png" alt="SPDW Factory" width="220"></picture></p>
