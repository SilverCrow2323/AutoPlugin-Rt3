<p align="center"><img src="logo/autoplugin-rt.png" alt="AutoPlugin Rt:3" width="560"></p>

# User guide

[Home](../README.md) · [Guida in italiano](GUIDA.it.md) · [Plugin list](PLUGINS.md)

- [Install](#install)
- [First start](#first-start)
- [The menu](#the-menu)
- [Buttons](#buttons)
- [Plugins](#plugins)
- [PSP plugins](#psp-plugins)
- [Apps, games and memory](#apps-games-and-memory)
- [Config and boot](#config-and-boot)
- [SettingsDeploy](#settingsdeploy)
- [Esplora Risorse](#esplora-risorse)
- [Tai Zeppelin](#tai-zeppelin)
- [Options of the plugins](#options-of-the-plugins)
- [Settings](#settings)
- [If something goes wrong](#if-something-goes-wrong)
- [Files and folders](#files-and-folders)

## Install

1. Copy `ur0:tai/config.txt` to a PC. Copy `ur0:tai/boot_config.txt` too, if it exists.
2. Download the Standard or the Full VPK from [Releases](https://github.com/SilverCrow2323/AutoPlugin-Rt3/releases).
3. Copy it to the console and install it with VitaShell.

The bubble is *AutoPlugin Rt:3*, Title ID `RTAP00001`. The original AutoPlugin2 is not changed; you can remove it when you want.

## First start

After the animation there is a warning, then the app checks the config files. It repairs these by itself, after a backup, and tells you what it changed:

- lines written badly or outside a section
- the same plugin written twice in a section
- plugins in the wrong section
- a missing `henkaku.suprx`
- lines too long, hidden bytes and notes after a plugin, which taiHEN reads wrongly
- load order, only where the author of a plugin asks for it

It always asks about missing files, unusual section names, a plugin loaded by both files, and every change to `boot_config.txt`. Automatic repair can be turned off in Settings.

## The menu

| Entry | What is inside |
| --- | --- |
| **Plugins** | Catalogue, installers, updates; installed plugins, errors and conflicts, time machine, profiles; config files and recovery (editors, backups, Tai Zeppelin, boot_config.txt) |
| **Apps** | App catalogue, PKGj; games and app manager |
| **Games** | Your games with their plugins, and all the plugins made for a game |
| **PSP** | Plugins for Adrenaline, 661.PBP |
| **Console** | SD2Vita, StorageMgr, YAMT, saves, care of the console; screen and speed, start and LiveArea, Quick Menu, VPN; speed of the memories, report of the last start, plugin logs, guides |
| **Settings** | Language and text, style, sounds; updates; advanced; guides, news, error report, credits |
| **Rt:Newsletter** | One box for the app, one for each of its plugins, one for the catalogue, the latest first. Triangle on the main page. The catalogue and the news update by themselves at every start with the Wi-Fi on |

## Buttons

| Button | Use |
| --- | --- |
| Cross / Circle | Open or confirm / go back (swapped where the console swaps them) |
| Triangle | Opens the card: details, conflicts, notes |
| Square | The second action of the row: mark, apply, save. It is written at the bottom. On the home page: looks for every update |
| L / R | Change tab |
| Start | On the main page, the search. In a list, its options: order, view, memory |
| Select | The quick panel, from any page |
| Sticks | Left: scrolls slowly. Right: fast |
| Touch | Drag to scroll, tap to choose, tap again to open |

In *Settings > Controls* the buttons can be swapped. None can be turned off; touch and sticks can.

## Quick panel

**Select** opens it over any page. It has the six places of the menu, quick launch for VitaShell, PKGj and the apps you add, your notes, the newsletter, the state of the console and the changes made in this session. The app is closed from here too.

The bar at the bottom always shows what works on the page you are on. When something in the config has changed, the console restarts as you close the app.

## Plugins

**Search everything.** Start on the main page: plugins, apps, games, pages, settings and guides, by name or by what they do.

Choose a plugin and press Cross. If it is for one game, the app asks which. `config.txt` is written only after every file has been downloaded and copied.

**Prerequisites.** The card shows what a plugin or an app cannot do without: green is there, amber is downloaded with it. A plugin that lost one is *incomplete*: the check at start, or *Plugins > Errors and conflicts*, puts it back.

**Folders.** In the view *Categories + folders* plugins about the same thing share a page, with a name that says what they do: Screenshots, Status bar, Lock screen, Overclock and clocks, Audio and volume. A folder with only versions of one plugin has its name, like rePatch. Inside, a **frame** holds the ones among which only one can be chosen; outside it take as many as you want. If two still fight, the app takes the first one out of the choice and says so.

**Plugins manager.** Every line of `config.txt`, on or off, also of plugins the app does not know.

**Conflicts.** Each card says which plugins it does not get along with. If you turn on one that fights with another already on, the app tells you first. Those already in your files are in *Plugins > Errors and conflicts*. The red sign is a conflict; the yellow triangle is a possible one, reported by somebody or never tried, with its reason: you can say that they work on your console. The whole list is in [Conflicts](CONFLICTS.md).

**Notes.** In the card of a plugin, Triangle writes a note. They are all in *Settings > My notes* and stay in `ux0:data/AUTOPLUGRT/notes`: the error report does not have them.

**Only what works here.** Plugins and apps for another model or firmware are hidden. *Settings > This console* turns the filter off, and corrects the model if it was found wrong.

**Lights.** Green: installed. Yellow: installed but turned off (its line in config.txt has a #). Orange: something is missing, reinstall it. Only a ring: not installed.

**Options of the catalogue.** Press Start in the list. In one window, with left and right: *Catalogue view* (categories with folders, cards, list and details, by state), *Sort by* (catalogue, name, author, date), *Show* (all, on, off, incomplete, not installed), the box of the essentials, the plugins still being tried, the older ones and the filter of the console. The last row puts everything back as it was.

**Details (Triangle).** A window with name, version, author, description, README and the QR code of the project's page. The boxes are the parts of the plugin and its app: left and right to choose, Cross to tick, Square to install or apply.

**BootMenu.** It starts Linux, and alone it does nothing. AutoPlugin takes the missing files from the LinuxOnVita app: `payload.bin` goes in `ux0:linux/`, `zImage` and the device tree in `linux/` on Sony's memory card, because the loader reads them only from there. At every start it counts to five and then starts Linux: press a button to stop it, or hold Triangle after the PS logo to skip the menu. The authors of LinuxOnVita report boot loops with StorageMgr and YAMT when coming back from Linux: keep a copy of the microSD, and hold L at start to get out.

**Back to the version before.** In *Settings*, after an update of AutoPlugin. It also happens by itself when a new version does not reach its home page twice.

**Report a problem.** In *Settings > Error report*: choose the kind, write two lines and point the phone at the QR code. GitHub opens with the report already written: check it and press Submit. It needs a GitHub account.

**Error report.** In *Settings*. It writes `ux0:data/AUTOPLUGRT/report.txt` with versions, plugins, config files and the last errors. Read it before you send it: it has the list of your plugins and the IDs of your games.

**SD2Vita.** In *Console*: the memories of the console, the driver that is on and the ones to choose from. Square opens StorageMgr's file. Before you make the microSD `ux0:`, copy the whole `ux0:` of the memory card on it.

**Plugins for single games** are not in this list. They are in *Plugins by game*: all together in the tab *Catalogue*, or by title.

**Updates.** From *Plugins*, and at the start, the app reads the list of this repository and offers to update the plugins you have installed. After an update of AutoPlugin it does so by itself. If the new version has other files or goes in another section, the old lines leave `config.txt` and the new ones come in; the plugin stays on or off as it was, in the same games, and its settings are not touched. For a plugin copied by hand, different from the one of the list, it asks once.

**AutoPlugin updates itself.** At start it looks for a newer version on GitHub. If there is one it downloads it, checks every file, installs it and restarts. The back button during the download puts it off to the next day. If the console goes off half way, it goes on from there the next time you open it.

**The apps too.** Once a day the apps installed from *Apps* are brought to their latest version. About the ones you already had, the app asks once. Adrenaline (its folder holds the PSP firmware) and the apps that ask before installing are left to you. *Settings > Updates* turns all this off, and has *Update everything now*.

## PSP plugins

These go into `pspemu/seplugins` for Adrenaline. The app edits single lines in `vsh.txt`, `game.txt` and `pops.txt` and leaves the others as they are. Close and reopen Adrenaline to apply the changes.

Adrenaline 8 reads plugins from `plugins.txt`: for the ones added here use *Recovery Menu > Advanced > Import classic plugins*.

**Ready in one go.** At the top of *PSP*: standard Adrenaline, Adrenaline 8, or Adrenaline 8 with ARK-5. Tick what you want and it is installed one step after the other: the app, firmware 6.61, its line in config.txt, NoPspEmuDrm, AdrBubbleBooter and, for ARK-5, its files. *AdrBubbleBooter* on its own can be put in and taken out below; the original files come back.

**The three Adrenaline.** In *PSP*: Adrenaline 8, Adrenaline 7 and AdrenalineRA side by side, each with its installer. Only one at a time can be there.

## Apps, games and memory

**Games & app manager** lists games, apps and PSP/PSM titles with their size. For each one you can back up or restore saves, turn an update or a mod off without deleting it, copy or move it to another memory, and uninstall it. What is on uma0 or on another memory without a bubble is there too, with the PSP games. You can make a VPK of a homebrew, also with its data folder: after installing it, open its page here and AutoPlugin puts the data back. A whole game can be packed too, as a copy for this console: the licence, the updates and the DLC are not inside, and more than 4 GB do not fit.

**UMA0! Toolset**, the first line of *Games*, starts the Vita games, homebrew, PSP and PS1 that are on `uma0:`, without swapping memories and without the UMAO! app. It says which memory uma0 is, makes the bubbles, installs its plugin and turns it on when it is needed. If you have changed plugins without a restart, it says so before a game starts.

Left and right go from all the memories to one, for example from `ux0:` to `uma0:`. Square marks several titles; Start moves them together, after checking the space.

Saves are copied `ux0:data/AUTOPLUGRT/saves` and work on the same Vita.

**Clean the memory** shows folders of titles that are not installed. Look before you delete: a save may belong to a game you play from a cartridge, and a data folder may belong to an app the list does not know. Start links a folder to its app.

## Config and boot

All of it is in **Plugins > Config files and recovery**.

- **Turn lines on and off**: every plugin of config.txt with its switch.
- **Profiles**: whole copies of config.txt with a name, up to 20, in `ur0:data/AUTOPLUGRT/profiles`. Restoring one keeps the present file as the last saved, and says which plugins are no longer on the Vita.
- **Direct editor**: change, move, add or remove lines. **See the last saved config** shows the file before the last change.
- **Check the config files** and **Conflicts**.
- **Time machine**, in *Plugins* and in the quick panel: the last 40 changes of `config.txt`, whoever made them, with what went in and out. Open one to go back to it. They are in `ur0:data/AUTOPLUGRT/history`.
- **Restore the previous config.txt**: back to the file before the last change.
- **boot_config.txt**: plugins loaded earlier, with Ensō. System lines are locked. A mistake here cannot be skipped by holding L, so add one plugin at a time.

## SettingsDeploy

**SettingsDeploy** 2.0 beta, with the DEV mark: a page in the Vita's Settings, right below HENkaku's. Tick the recommended apps and plugins there and AutoPlugin installs them; it also has SD2Vita, battery, volume limit and formatting, which erases for real. The firmware pages do not install yet.

It is still being tried. It is made for firmware 3.60 and 3.65; if the entry is not there, check its two lines in `config.txt` (`*NPXS10015`, `*NPXS10016`) and restart the Vita.

## Esplora Risorse

**Esplora Risorse** (File Explorer), beta: a file manager as the last entry of the Vita's Settings. Open, copy, move, rename, delete, new folder, details, texts. System partitions can only be read, and the folders the console needs cannot be deleted. There is no bin. It has never been tried on a console: keep a copy of what matters.

## Tai Zeppelin

A plugin made for this app. It works on a PS Vita 1000, 3.65 Ensō. Keep a copy of `config.txt` on a PC before you install it. It is in *Plugins > Config files and recovery > Tai Zeppelin*.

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

Made and tested on a PS Vita 1000 (OLED), 3.65 Ensō. Still in development: what is new here has yet to be tried on the console. If the Vita does not start, hold L while turning it on.

![Tai Zeppelin](images/zeppelin.png)

Hold **Square** while the Vita starts for the graphic version, **R + Square** for the text one. You can:

- go on with storage drivers only, or without plugins (until you turn the Vita off)
- turn off in `config.txt` all the plugins with problems at once: the one that stopped the last start and those with an error
- leave out single plugins for this start, or turn them off in `config.txt`
- choose what is mounted on `ux0:` for this start: Sony card, internal memory, SD2Vita, USB
- read the logs of the last 5 starts
- restart or turn off, also to enter Safe Mode with R + PS + power

If a plugin stops the start, the menu opens by itself the next time and goes on without that plugin after 20 seconds. The app then asks whether to turn it off for good.

It sees only the plugins of `config.txt` that come after it, not those of `boot_config.txt`. Holding L skips it too. PlayStation TV has the log but no menu.

## Options of the plugins

They are in *Console*. Boot animation and sound, Quick Menu and QuickLauncher, the quick panel, Sharpscale, VitaBrightEX, CPU Tweaks and the LiveArea wave. Your own boot animations go in `ux0:data/vbam/anims` (`.rcf`) and sounds in `ux0:data/vbam/sounds` (`.wav`, up to 1 MB).

## Settings

Language, font, text size, look, animated wave, start animation (six, one at random at each start among those you choose), list view, automatic repair, update check, warning at start, *Download all the files* and *Clear downloads*.

## If something goes wrong

| Problem | What to do |
| --- | --- |
| The Vita stops or restarts while starting | Turn it on holding **L**, open the app, *Plugins > Time machine*, and go back to a point that worked |
| You do not know which plugin it is | With Tai Zeppelin installed, look at *Plugins > Config files and recovery > Tai Zeppelin* |
| L does not help | The cause may be in `boot_config.txt`. Open Tai Zeppelin and use *Files* or *Memory and SD* > USB, or Safe Mode |
| Safe Mode | Console off, then hold **R + PS + power** for 5 seconds. Do not format the memory card unless you have a copy |
| Install stops at 99% with `0x80870005` | Fixed in 3.0.0-beta.3. Use the latest VPK |
| A plugin cannot be downloaded | Check Wi-Fi. A few files are only on Brewology and their links can stop working. Nothing is written to the config when a download fails |

To report a problem, open an [issue](https://github.com/SilverCrow2323/AutoPlugin-Rt3/issues) with the model, the firmware, a photo of the error and your `config.txt`.

## Files and folders

| Path | Content |
| --- | --- |
| `ux0:data/AUTOPLUGRT/` | Settings, backups, saves, downloads |
| `ux0:data/AUTOPLUGRT/guides/` | Your own guides; they replace those of the app |
| `ux0:data/AUTOPLUGRT/links.txt` | Data folders you have linked to an app |
| `ur0:tai/zeppelin/` | Logs of the starts, and `config.bak` when the menu has changed `config.txt` |
| `ur0:tai/` | Plugins and config files |
