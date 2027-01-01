<p align="center"><img src="docs/manual/cover-en.png" alt="AutoPlugin Rt:3, the manual" width="100%"></p>

<p align="center">
<a href="https://github.com/SilverCrow2323/AutoPlugin-Rt3/releases"><img src="https://img.shields.io/github/v/release/SilverCrow2323/AutoPlugin-Rt3?include_prereleases&style=for-the-badge&label=download&labelColor=0b1222&color=12e0b4" alt="Download"></a>
<img src="https://img.shields.io/badge/HENkaku-Ens%C5%8D-8c7bff?style=for-the-badge&labelColor=0b1222" alt="HENkaku or Ensō">
<img src="https://img.shields.io/badge/languages-11-3da9ff?style=for-the-badge&labelColor=0b1222" alt="11 languages">
<a href="docs/LICENSING.md"><img src="https://img.shields.io/badge/licensing-mixed%20%26%20audited-ffb23c?style=for-the-badge&labelColor=0b1222" alt="Licensing status"></a>
</p>

<h3 align="center">The toolkit to change, boost, test and understand the PS Vita</h3>
<p align="center"><b>English</b> · <a href="README.it.md">Italiano</a></p>

---

## Editorial

The PS Vita has hundreds of plugins, and nearly all of them live in a text file a few lines long: `config.txt`. One wrong line, one missing file, two plugins that do the same work, and the console stops at the logo.

**AutoPlugin Rt:3** keeps that place in order. It installs plugins on the console itself, says what each one is for, warns you before two of them get in each other's way, keeps a copy of everything and, if the Vita does not start, tells you **which** plugin stopped it and **why**.

This is not a list of features: it is a manual. Seven sections, one for the home page and one for each part of the menu. Read it from the start, or jump to what you need.

<p align="center"><img src="docs/images/intro.gif" alt="The start animation" width="480"></p>

> [!WARNING]
> The recorded hardware baseline is a **PS Vita 1000 (OLED), firmware 3.65 Ensō**, with SD2Vita. The project includes automated host and VitaSDK build checks, but these latest changes have **not yet been revalidated on a physical console**. Other models and firmwares are unconfirmed. Before you start, copy `ur0:tai/config.txt` to a PC, and `boot_config.txt` if you have it.

> [!NOTE]
> The manual follows version **3.7.0**.

## Contents

| | Section | What is inside |
| :---: | --- | --- |
| | [**Before you start**](#before-you-start) | Which file to download, install, first start, buttons |
| **01** | [**Home**](#s-home) | The six doors, the quick panel, the styles |
| **02** | [**Plugins**](#s-plugins) | Catalogue, conflicts, order, config, Tai Zeppelin |
| **03** | [**Apps**](#s-apps) | App catalogue, PKGj, games and app manager |
| **04** | [**Games**](#s-games) | The plugins made for each game |
| **05** | [**PSP**](#s-psp) | Adrenaline, bubbles, PSP plugins |
| **06** | [**Console**](#s-console) | SD2Vita, saves, speed, logs, lessons |
| **07** | [**Settings**](#s-settings) | Language, look, updates, reports |
| | [**First aid**](#first-aid) | The Vita does not start: what to do, in order |
| | [**Library**](#library) | All the other pages: lists, conflicts, guides, development |

---

## Before you start

### Which file do I download?

| | Standard | Full |
| --- | --- | --- |
| Size | about 8 MB | about 20 MB |
| Plugin files | downloaded when you install one | already inside |
| Without Wi-Fi | only what you have already downloaded | almost everything |
| For whom | has Wi-Fi at hand | is often without it |

They are the same app: one replaces the other. In the Standard one, *Settings > Download all the files* gets everything at once.

### Install

```mermaid
flowchart LR
  A["📋 Copy config.txt<br>to a PC"] --> B["⬇️ Get the VPK<br>from Releases"] --> C["📦 Install it<br>with VitaShell"] --> D["🚀 Open<br>AutoPlugin Rt:3"] --> E["🔎 It checks the files<br>and mends them, with a backup"]
```

You need a console with **HENkaku** or **Ensō** and *Enable Unsafe Homebrew* turned on. The app has its own Title ID, `RTAP00001`: it installs next to [AutoPlugin2](https://github.com/ONElua/AutoPlugin2) without touching it.

### The buttons, the same everywhere

| Button | What it does |
| :---: | --- |
| ✕ / ○ | Open or confirm / go back |
| △ | The card: details, conflicts, notes |
| □ | The second action of the row. It is written at the bottom |
| L / R | Change tab |
| START | On the home page, the search. In a list, its options: order, view |
| SELECT | The **quick panel**, from any page |
| Touch | Drag to scroll, tap to choose, tap again to open |

> [!TIP]
> There is no need to learn them: the bar at the bottom always shows what works on the page you are on.

---

<a id="s-home"></a>
<p align="center"><img src="docs/manual/title-home-en.png" alt="Home" height="130"></p>
<p align="center"><img src="docs/manual/open-home-en.png" alt="The home page: 1 the chosen section, 2 the other five, 3 room left, 4 state of the config, 5 the newsletter" width="100%"></p>

The home page is a dashboard. Six doors, one for each section, and around them the numbers that count: plugins on and off, errors, conflicts, free space, changes made in this session.

| From here | |
| --- | --- |
| ✕ | Opens the section |
| □ | Looks for **every** update: apps, plugins, AutoPlugin |
| △ | **Rt:Newsletter**: what is new, in eleven languages. One box for each app and plugin, one for the catalogue |
| L | Changes the style of the home page |
| START | **Search everything** |

### The quick panel

<img src="docs/manual/quick-en.png" alt="The quick panel" width="52%" align="right">

**SELECT**, from any page. At the top search and time machine; then the six doors, quick launch for your apps, your notes, errors, updates, and the list of what you have changed since you opened the app.

If something in the configuration has changed, the console restarts when you leave the app, after one last check.

<br clear="right">

### Search everything

<img src="docs/manual/find-en.png" alt="The search" width="52%" align="right">

**START** on the home page. One search for plugins, apps, games, pages, settings and guides, **by name or by what they do**: try *battery*, *controller*, *screenshot*. The words can be in any order, and accents do not matter.

<br clear="right">

### Nine styles, nine themes

<img src="docs/manual/styles-en.png" alt="Orbit, Tiles, Terminal and Strip" width="100%">

*Nexus*, *Orbit*, *Tiles*, *Terminal* and the others: the layout changes, what you find does not. The theme decides the colours. If the page is not smooth, choose a lower quality in *Settings > Effects of the home page*.

---

<a id="s-plugins"></a>
<p align="center"><img src="docs/manual/title-plugins-en.png" alt="Plugins" height="130"></p>
<p align="center"><img src="docs/manual/open-plugins-en.png" alt="The catalogue: 1 tabs, 2 essentials, 3 folders, 4 the green light, 5 state, 6 description" width="100%"></p>

### In short: what a plugin is

A plugin is a piece of program that hooks into the system, or into a game, while it runs. There are two kinds:

| | `.skprx` | `.suprx` |
| --- | --- | --- |
| Where it works | in the **kernel**, the heart of the system | inside an app, a game or the LiveArea |
| Its section | only `*KERNEL` | `*main`, `*ALL`, or the ID of a game |
| When it goes wrong | the Vita may not start | usually only that app closes |

**taiHEN** loads them, reading `config.txt` from top to bottom:

```text
*KERNEL                      <- section: kernel plugins
ur0:tai/taizeppelin.skprx    <- the first to start
ur0:tai/nonpdrm.skprx
#ur0:tai/sharpscale.skprx    <- with a # it is off, the file stays

*main                        <- the LiveArea
ur0:tai/henkaku.suprx

*PCSB00245                   <- one game only
ur0:tai/VitaGrafix.suprx
```

### The catalogue

<img src="docs/manual/chart-en.png" alt="The catalogue in numbers: 277 plugins for the Vita, 36 for Adrenaline, 91 apps, 294 pairs that do not go together" width="100%">

Plugins are in **folders by topic**. Inside, a **frame** holds the ones among which only one can be chosen; outside the frame take as many as you want.

| Light | Meaning |
| :---: | --- |
| 🟢 | installed |
| 🟡 | installed but off: its line has a `#` |
| 🟠 | a part is missing: install it again |
| ⚪ | not installed |

**△** opens the card: version, author, description, README, the QR code of the project page, conflicts and your notes. `config.txt` is written **only after** every file has been downloaded and copied.

**Prerequisites** are on the card, under the parts of the plugin: 🟩 there already, 🟧 downloaded together with it. ioPlus, kuio, QuickMenuReborn and the others come by themselves, for apps too. They also have a category of their own, **Libraries**: before one is taken away, the app says who needs it.

➡️ [The whole list of plugins](docs/PLUGINS.md)

### Conflicts: before, not after

<img src="docs/manual/group-en.png" alt="A group of plugins to choose from" width="46%" align="right">

Two plugins that do the same work are the most common reason for freezes. The app knows almost three hundred such pairs:

- 🔴 **certain**: the author says so, or it was seen on a console
- ⚠️ **possible**: somebody reported it, or nobody has tried. Read the reason, then decide

When you turn on a plugin that fights with one already there, you are told **first**.

➡️ [All the conflicts, with their reason](docs/CONFLICTS.md)

<br clear="right">

### Installed plugins, and their order

<table><tr>
<td width="50%"><img src="docs/manual/manager-en.png" alt="Installed plugins"></td>
<td width="50%"><img src="docs/manual/order-en.png" alt="Moving a plugin"></td>
</tr><tr>
<td><b>Turn on, turn off, take out.</b> Every line of <code>config.txt</code>, also of plugins the catalogue does not know, with what it is for.</td>
<td><b>△ Move.</b> Up and down take the plugin along, L and R send it to the top or to the bottom. If its author wants it elsewhere, the app says so.</td>
</tr></table>

> [!TIP]
> Order matters most under `*KERNEL`: **Tai Zeppelin** first, then the drivers of the memories, then the rest. Where the author of a plugin asks for a place, the app takes care of it.

### Time machine

<img src="docs/manual/time-en.png" alt="The time machine" width="52%" align="right">

Every change of `config.txt` stays in a list, **whoever made it**: AutoPlugin, another app, you with a PC. For each one you see what went in and what went out. Open one to see what would change, and go back to it.

It keeps the last 40. With Tai Zeppelin, the ones that *started well* have a green mark. Going back changes only `config.txt`: files and apps stay where they are.

<br clear="right">

### Config files and recovery

<img src="docs/manual/config-en.png" alt="Config files and recovery" width="46%" align="right">

- **Check at every start**: badly written lines, doubles, wrong sections, a missing `henkaku.suprx`, order. It mends them after a backup and tells you what it did
- **Profiles**: up to 20 whole copies of `config.txt`, each with a name
- **Editor** of `config.txt` and `boot_config.txt`, line by line
- **Restore** the file from before the last change

<br clear="right">

> [!CAUTION]
> `boot_config.txt` is read **before everything else**: a mistake there cannot be skipped by holding L. The lines of the system are locked; add one plugin at a time.

### Special feature: Tai Zeppelin

<p align="center"><a href="zeppelin/README.md"><img src="docs/logo/tai-zeppelin.png" alt="Tai Zeppelin" width="520"></a></p>

The first aid that opens **before the other plugins**. Hold **Square** while the Vita starts (graphics) or **R + Square** (text). After a bad start it opens by itself.

```mermaid
flowchart TD
  A(["⚡ Power on"]) --> B["Ensō and boot_config.txt"] --> C["taiHEN reads config.txt"] --> Z{{"🛟 Tai Zeppelin"}}
  Z -->|"all is well"| K["The other plugins of *KERNEL"] --> M["*main: the LiveArea"] --> OK(["✅ Time to play"])
  Z -->|"the last start stopped"| D["Diagnosis: what, why, how to mend it"]
  D --> R["Correct · Leave out · Storage only · No plugins"] --> K
  M -.->|"if something hangs"| L[["The log says which, at the next start"]]
  L -.-> Z
```

<table><tr>
<td width="50%"><img src="docs/manual/zeppelin-stuck-en.png" alt="The first page after a failed start"></td>
<td width="50%"><img src="docs/manual/zeppelin-issues-en.png" alt="The problems, one by one"></td>
</tr></table>

| If a plugin does not start because... | Tai Zeppelin says |
| --- | --- |
| the file is not there | it was deleted, moved or misspelled |
| it is on a memory that is not ready yet | plugins belong in `ur0:tai` |
| it needs another one | which one, and whether it is off or loads too late |
| it fights with one that is on | with whom, and the reason |
| it is new | the last config that started well did not have it |

It knows what AutoPlugin knows, because AutoPlugin writes it down for it. It also has a file manager, the memories as a USB drive, a check of the SD card, an editor of the config files, the way back to the last config that started well, and the **hunt** for the plugin that gives trouble. ➡️ [The manual of Tai Zeppelin](zeppelin/README.md)

### Made here

| | | |
| :---: | --- | --- |
| <img src="docs/logo/icon-zeppelin.png" width="56" alt=""> | [**Tai Zeppelin**](zeppelin/README.md) | Recovery and logs before the plugins |
| <img src="docs/logo/icon-settingsdeploy.png" width="56" alt=""> | [**SettingsDeploy**](settingsdeploy/README.md) | The tools of VitaDeploy by SKGleba inside the Vita's Settings. Beta |
| <img src="docs/logo/icon-rtexplorer.png" width="56" alt=""> | [**Esplora Risorse**](explorer/README.md) | A file manager in the Vita's Settings. Beta |

---

<a id="s-apps"></a>
<p align="center"><img src="docs/manual/title-apps-en.png" alt="Apps" height="130"></p>
<p align="center"><img src="docs/manual/open-apps-en.png" alt="The app catalogue: 1 kinds, 2 a card for each app, 3 already here, 4 what it is for" width="100%"></p>

**App catalogue.** Tools, plugin installers and stores, downloaded **from their authors**. Once a day the ones installed from here are brought to their latest version; about those you already had, the app asks once.

<a href="umao/README.md"><img src="umao/docs/logo/icon-umao.png" alt="UMAO!" width="84" align="left"></a>

**[UMAO!](umao/README.md)** Made here. The games on `uma0:` start without swapping memories: PS Vita games, homebrew, PSP and PS1, each with its bubble. It is among the tools.

<br clear="left">

**PKGj.** Downloads the TSV databases and edits its configuration.

### Games & app manager

<img src="docs/manual/appman-en.png" alt="Games and app manager" width="46%" align="right">

Everything on `ux0:`, `uma0:` and the other memories, with a bubble or without.

| You can | |
| --- | --- |
| **Saves** | make a backup and restore it |
| **Updates and mods** | turn them off without deleting them |
| **Copy** | keep a second copy on another memory |
| **Move** | transfer a title to another memory, several at once |
| **VPK** | make one from a homebrew, with its data |

<br clear="right">

> [!IMPORTANT]
> Saves copied to `ux0:data/AUTOPLUGRT/saves` work on the same Vita. UMAO! automatically snapshots Vita, PSP and PS1 game saves when AutoPlugin Rt:3 is opened again after a play session, only when they have changed. Adrenaline snapshots are stored under `PSP-<TITLE_ID>` and `PS1-<DISC_ID>`; in-app restore for those two types is not available yet. UMAO! link bubbles stay on `ux0:` and are intentionally excluded from the ordinary copy/move actions.

---

<a id="s-games"></a>
<p align="center"><img src="docs/manual/title-games-en.png" alt="Games" height="130"></p>
<p align="center"><img src="docs/manual/open-games-en.png" alt="Plugins by game: 1 catalogue or your games, 2 official apps brought back, 3 found on your Vita, 4 state, 5 only the games you have" width="100%"></p>

HD resolution, 60 frames, translations, other servers: many plugins are for **one game only**. Here you find them starting from the game, not from the plugin.

- **For your games**: the ones found on the console, with the plugins that suit their version
- **Official apps revived**: Sony programs that were switched off and that the scene has brought back
- **Catalogue**: every game that has at least one plugin

### UMA0! Toolset

<img src="docs/manual/uma0-en.png" alt="UMA0! Toolset" width="46%" align="right">

The first line of Games. Starts from `uma0:` what is on it, **without swapping memories**: PS Vita games, homebrew, PSP and PS1. It is the whole of [UMAO!](umao/README.md) inside AutoPlugin: nothing else to install.

- At the top, **which memory uma0 is** and how large: a Sony memory card, a microSD in an SD2Vita, a USB drive
- **Cross** starts a game: its bubble and the plugin, if they are missing, are made ready first
- **Triangle** opens its card: a whole copy on ux0, a check of the copy and of the licence, the plugins for that game
- **START**: method A or B for encrypted games, search, order, diagnosis
- If plugins have changed and the restart is missing, it says so before a game starts

Deleting a bubble also deletes the saves on ux0. PSP and PS1 need Adrenaline and the launch bubble of RetroFlow.

> [!TIP]
> A plugin for one game goes under **its ID** (`*PCSB00245`), so it does not slow down or disturb the rest of the console.

---

<a id="s-psp"></a>
<p align="center"><img src="docs/manual/title-psp-en.png" alt="PSP" height="130"></p>
<p align="center"><img src="docs/manual/open-psp-en.png" alt="Adrenaline in one go: 1 the recipe, 2 tick what you want, 3 what is there is skipped, 4 start" width="100%"></p>

**Adrenaline** runs PSP and PS1 on the Vita. Making it ready by hand means an app, a firmware, a line in `config.txt`, a DRM plugin and a module for the bubbles. Here it is a list to tick.

| Which one? | For whom | Notes |
| --- | --- | --- |
| **Adrenaline 7** (TheFloW) | wants the most tried one | the one of its first author |
| **Adrenaline 8** (isage) | wants what is new | still being developed |
| **Adrenaline 8 with ARK-5** | wants the ARK firmware | starts ARK-5 in the place of its own |

Only one at a time can be there.

- **AdrBubbleBooter**: bubbles in the LiveArea that open a PSP or PS1 game directly
- **PSP plugins**: they go in `pspemu/seplugins`, with the right lines in `vsh.txt`, `game.txt` and `pops.txt`. Close and reopen Adrenaline to apply them
- **661.PBP**: the firmware from Sony's server, if Adrenaline's own download fails

---

<a id="s-console"></a>
<p align="center"><img src="docs/manual/title-console-en.png" alt="Console" height="130"></p>
<p align="center"><img src="docs/manual/open-console-en.png" alt="SD2Vita: 1 the console, 2 the memories, 3 the driver, 4 faster memory, 5 what it means" width="100%"></p>

The workshop. Everything about the machine, not about single plugins.

### The memories, once and for all

| Name | What it is | What is on it |
| :---: | --- | --- |
| `ux0:` | the main memory | games, apps, saves |
| `ur0:` | the internal memory | system and plugins: `ur0:tai` |
| `uma0:` | a second memory | SD2Vita, USB, or Sony's card when the microSD is `ux0:` |
| `imc0:` / `xmc0:` | internal memory / Sony's card | it depends on the driver |
| `gro0:` / `grw0:` | the cartridge | the game, its data |

> [!IMPORTANT]
> **One driver only** for the microSD: StorageMgr **or** YAMT. Before you make it `ux0:`, copy the whole `ux0:` of Sony's card on it.

### The rest of the workshop

| Entry | What it is for |
| --- | --- |
| **Saves** | Those of all your games: copy, bring back, delete copies |
| **Care of the console** | Battery, useless files, folders left by removed games, start blocks |
| **Screen and speed** | Sharpscale, VitaBrightEX, CPU Tweaks, dead zone of the sticks |
| **Start and LiveArea** | Boot animation and sound, warning, app at power on, colour of the wave |
| **Quick Menu, QuickLauncher** | Which menu to use, its buttons, which apps it shows |
| **Settings files** | The options of the plugins, one field at a time |
| **Speed of the memories** | Writes 24 MB, reads them back and compares them |
| **Report of the last start** | What happened to every plugin. A red row opens and says **why** |
| **Plugin logs** | The first place to look when one does not work |

### The lessons

<img src="docs/manual/know-en.png" alt="Guides and know-how" width="46%" align="right">

*Guides & know-how*: eight pages to read on the console, in order, with a mark on those you have read.

1. [Where to begin](AUTOPLUG2/know/ENGLISH_US/start.md)
2. [Moving around the app](AUTOPLUG2/know/ENGLISH_US/app.md)
3. [How config.txt works](AUTOPLUG2/know/ENGLISH_US/config.md)
4. [Plugins that do not get along](AUTOPLUG2/know/ENGLISH_US/together.md)
5. [Memories and their names](AUTOPLUG2/know/ENGLISH_US/memories.md)
6. [Files you will meet](AUTOPLUG2/know/ENGLISH_US/files.md)
7. [Getting the most out of it](AUTOPLUG2/know/ENGLISH_US/boost.md)
8. [The Vita does not start](AUTOPLUG2/know/ENGLISH_US/recovery.md)

<br clear="right">

---

<a id="s-settings"></a>
<p align="center"><img src="docs/manual/title-settings-en.png" alt="Settings" height="130"></p>
<p align="center"><img src="docs/manual/open-settings-en.png" alt="Settings: 1 themes and home pages, 2 nine themes, 3 left and right, 4 sounds, 5 the quick panel" width="100%"></p>

| Group | What is there |
| --- | --- |
| **Language and text** | 11 languages, size and kind of letters |
| **Style and graphics** | Themes, style and effects of the home page, background, sounds, start animation |
| **Controls** | Button map, touch, sticks |
| **This console** | Hides what does not work on your model and firmware |
| **Updates** | By themselves at the start, by hand, back to the version before |
| **Help** | Lessons, newsletter, your notes, error report, credits |

### How it updates itself

```mermaid
flowchart LR
  A["Open the app"] --> B{"New version?"}
  B -->|no| F(["Go on"])
  B -->|yes| C["Downloads only<br>the files that changed"] --> D["Checks them<br>one by one"] --> E["Installs and restarts"] --> F
  D -->|"something is off"| G["Uses the whole package"] --> E
```

If a new version does not reach its home page twice, the app goes back to the one before by itself.

> [!NOTE]
> **Error report** writes `ux0:data/AUTOPLUGRT/report.txt` with versions, plugins, config files and the last errors. Read it before you send it: it has the list of your plugins and the IDs of your games. **Report a problem** makes a QR code that opens the report already written.

---

## First aid

```mermaid
flowchart TD
  S(["The Vita does not start"]) --> Z{"Does Tai Zeppelin<br>open?"}
  Z -->|yes| Z1["Read what and why,<br>then Correct or Leave out"] --> OK(["✅"])
  Z -->|no| L{"Does it start<br>holding L?"}
  L -->|yes| L1["Plugins > Config files and recovery ><br>Restore the previous config.txt"] --> OK
  L -->|no| SM["Safe Mode: console off,<br>R + PS + power for 5 seconds"]
```

| Problem | What to do |
| --- | --- |
| It hangs or restarts while starting | Hold **L**, open the app, restore the previous `config.txt` |
| You do not know which plugin it is | Tai Zeppelin > *Diagnosis*, or *Start > Find the plugin that gives trouble* |
| L does not help | The cause may be in `boot_config.txt`: Tai Zeppelin, **Triangle** |
| The Vita wants to format the SD card | Tai Zeppelin > *Memory and SD > Check the SD card*, before you say yes |
| A plugin cannot be downloaded | Check the Wi-Fi. When a download fails nothing is written to the config |

> [!CAUTION]
> In Safe Mode do not format the memory card unless you have a copy.

---

## Library

| Page | What it has |
| --- | --- |
| 📖 [User guide](docs/GUIDE.md) · [Guida in italiano](docs/GUIDA.it.md) | Every function, entry by entry |
| 🧩 [Plugin list](docs/PLUGINS.md) | The whole catalogue with descriptions and links to the authors |
| ⚔️ [Conflicts](docs/CONFLICTS.md) | Who does not go with whom, why, and where it is written |
| 🗞️ [Changelog](CHANGELOG.md) | What has changed, version by version |
| 🛟 [Tai Zeppelin](zeppelin/README.md) · [SettingsDeploy](settingsdeploy/README.md) · [Esplora Risorse](explorer/README.md) | The plugins made here |
| 🛠️ [Development](docs/DEVELOPMENT.md) | How the app is made, built and tested |
| 🙏 [Credits](docs/CREDITS.md) | All the authors |

<details>
<summary><b>Where it keeps its things</b></summary>

| Path | What is there |
| --- | --- |
| `ur0:tai/` | Plugins and config files |
| `ur0:tai/zeppelin/` | Logs of the starts, copies of the config files, repairs made |
| `ux0:data/AUTOPLUGRT/` | Settings, backups, saves, downloads, notes |
| `ur0:data/AUTOPLUGRT/profiles` | The profiles of `config.txt` |
| `ux0:data/vbam/` | Your boot animations and sounds |

</details>

<details>
<summary><b>A small dictionary</b></summary>

| Word | Meaning |
| --- | --- |
| **HENkaku / Ensō** | What allows homebrew. With Ensō it stays on after every restart |
| **taiHEN** | The program that loads the plugins |
| **Bubble** | The round icon of an app in the LiveArea |
| **VPK** | The package that installs a homebrew |
| **SD2Vita** | The adapter that puts a microSD in the game slot |
| **rePatch** | A plugin that replaces the files of a game without touching it |
| **Title ID** | The code of a game, like `PCSB00245` |

</details>

---

## Colophon

Original app by **TheHeroGAC**, **gdljjrod** and **DevDavisNunez** (ONElua Team). Rintromped by **sirpips [SPDW Factory Lab]**. Every plugin belongs to its author. Once a day the project looks at AutoPlugin2 and takes its new plugins.

Licensing: see [the provenance and licensing audit](docs/LICENSING.md). The repository contains separately licensed components; no blanket licence is asserted for inherited AutoPlugin2 material while its provenance remains unresolved. Third-party plugins and apps retain their own terms.

<p align="center"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/logo/spdw-factory-autoplugin-dark.png"><img src="docs/logo/spdw-factory-autoplugin-light.png" alt="SPDW Factory" width="260"></picture></p>
Storage transfers, verified copies and automatic UMAO! save snapshots are documented in [Storage and save backups](docs/STORAGE_AND_SAVE_BACKUPS.md).
