<p align="center"><img src="https://raw.githubusercontent.com/SilverCrow2323/AutoPlugin-Rt3/master/docs/logo/autoplugin-rt.png" alt="AutoPlugin Rt:3" width="620"></p>

Release candidate for AutoPlugin Rt:3 3.7.0. The current changes have passed the automated application tests, VitaSDK build and virtual-drive stress test. **Not yet validated on physical PS Vita hardware**: treat this as a test release, not a stable release. Before installing, copy `ur0:tai/config.txt` to a PC first.

| File | |
| --- | --- |
| `...-standard.vpk` | Small. Plugin files are downloaded when you install them |
| `...-full.vpk` | Plugin files are inside |

Same app, same Title ID `RTAP00001`: one replaces the other. [User guide](https://github.com/SilverCrow2323/AutoPlugin-Rt3/blob/master/docs/GUIDE.md) · [Guida in italiano](https://github.com/SilverCrow2323/AutoPlugin-Rt3/blob/master/docs/GUIDA.it.md)

## New in 3.7.0-rc1

- UMA0! Toolset, new, the first line of Games: everything UMAO! does, without its VPK. At the top, what it is for, who can use it, and which memory uma0 is, drawn with its size: a Sony memory card, a microSD in an SD2Vita, a USB drive.
- It lists the Vita games, homebrew, PSP and PS1 that are on uma0, with their icons. Cross starts one, and makes its bubble first if there is none. Triangle has the rest: a whole copy on ux0, a check of the copy, of the bubble and of the licence, the bubble written again, the plugins for that game.
- Its plugin is installed for good and turned on at once, without a restart, the first time a game needs it. Method A and B for encrypted games, favourites shared with the UMAO! app, search, four orders, and a diagnosis of the last game.
- If plugins have changed and the console has not been restarted, it says so before a game starts: restart, or go on anyway.
- The catalogue says that umabridge.skprx is managed from here, and no longer asks for the app.
- Vita JP Overlay has its own page, right after it is installed, or from its card: Square > Set up. A QR code opens a page on the phone with the steps for the free key of jiten.moe, or jpdb.io. Pasted there, the key becomes another code: the camera of the console reads it and writes it in config.ini. It can also be typed.
- In the same page: the dictionary, the buttons for the overlay and the subtitles, when the screen is read.
- The key stays on the phone and on the console: the page sends nothing, and the app never shows it whole.
- 50 plugins without a README, or with one of a single line, have an explanation by SPDW Factory, marked as not the original. Another 25 have their README linked.
- UMAO! 1.1 in the catalogue: a new icon, a memory card that falls like a meteor.
- New guides and pictures come faster: only in the language in use, and what has already come is not asked for again.

## New in 3.6.0

- The catalogue updates by itself. At every start, with the Wi-Fi on, the app reads one small JSON file and adds what is new: plugins, apps, PSP plugins, groups, conflicts, descriptions in eleven languages, guides and pictures. A new version of the app is no longer needed for it. What has come stays, also without a connection.
- "New in the catalogue", in the newsletter, lists what has been added or updated, with its description. For a plugin that is installed the app offers the update, and does not ask again until the next version if the answer is no.
- The file is only read, never run. One that is cut short, or made for a newer app, changes nothing.
- Newsletter: one box for AutoPlugin, one for Tai Zeppelin, one for Settings Deploy, one for UMAO! and so on, each with all of its versions inside. A box stands where its last message puts it, the newest first. News about features and the catalogue have boxes of their own.
- NoNpDrm Unofficial: its card and its guide, in eleven languages, say what it has more than the original: themes, the fix for shared DLC and the last fix by TheFloW.

## New in 3.5.1

- Prerequisites, on the card of plugins and apps, under their parts: what they cannot do without, with a square for each. Green is there, amber will be downloaded with the rest. ioPlus, kuio, QuickMenuReborn, vitastream and others now come by themselves, also for the apps: VitaGrafix Configurator brings VitaGrafix and ioPlus.
- The catalogue checked again, reading the files themselves where they can be had: 14 plugins that read their files from inside a game had no ioPlus, among them TriggerRemap, UnityTweaks, TrackPlug and divasplit.
- Libraries, a new category: ioPlus, kuio, Kubridge and FdFix. Before one is taken away or turned off, the app says who needs it.
- A plugin that is on without its library is shown as incomplete, and the check at start puts the library back.
- libshacccg.suprx: Bubblix Manager, PIB and Codi on Vita need it. If it is missing, the app offers ShaRKBR33D, which takes it from Sony's own files.
- "What do you want to do?" is gone, from Plugins, from the quick panel and from the first start: the app does not choose for you. Plugins are in their categories as before, with the essential ones in their box.
- Time machine and Search everything stay, from the quick panel, Select. Start on the first page searches.

## New in 3.5.0

- Time machine, new: every change of config.txt stays in a list, also those made by other apps. See what changed, and go back to any of the last 40. The start that Tai Zeppelin saw going well has its mark.
- Search everything, new: Start on the first page. Plugins, apps, games, pages, settings and guides, by name or by what they do.
- UMAO! is now also among the plugins, Storage: its plugin stays on after a restart. The app is still in Tools.
- Quick panel: the two new things are at the top, from any page.
- Lighter package: two files for PSP that were no longer used are gone.

## New in 3.4.7

- UMAO!, new in the catalogue, Tools: Vita games, homebrew, PSP and PS1 start from uma0 without swapping memories. The app makes the bubbles: a few MB on ux0, the game stays where it is.
- Tai Zeppelin 3.0: a new menu in sections. For each problem it says what is wrong, why, and how to repair it. It edits config.txt and boot_config.txt, and opens by itself when a start goes wrong.
- Order of the plugins: in the plugin manager, Triangle takes a plugin and moves it up or down.
- Conflicts: AutoPlugin and Tai Zeppelin know the same things and give the same reasons.
- Addresses of the catalogue checked: those that no longer worked are repaired.

## New in 3.4.6

- Nexus: a new style of the home page. The places come along a great orbit, and the chosen one stops in its frame with its numbers beside it. Memories, battery and plugins are below. L changes the style.
- Orbit: made again. Each place has its colour, moving threads keep them together, and a spark goes along the orbit to the one you choose. Behind them, a web without an end.
- Pictures of the places that turn on themselves, in both.
- The first update that downloads only the files that changed, if you have 3.4.5.

## New in 3.4.5

- Updates of AutoPlugin: from this version on, only what changed is downloaded, checked file by file. If something is missing, the whole package is used as before. Who comes from an older version takes the whole package once more.
- Conflicts: Fruitpeel and Start Screen Plus do not go together, both change the picture behind the peel of the lock screen.
- Home page effects: each style has its own. Settings, Effects of the home page: off, low, medium or high quality.
- Languages: each with its flag and its own name. After a change the app restarts by itself.
- The buttons at the bottom of the home page no longer cover each other.

## New in 3.4.4

- New in the catalogue, bl2perf, Games: makes Borderlands 2 run faster, for the US version PCSE00383 with update 1.09. It needs VitaGrafix and overclock.
- New in the catalogue, Vita Frame Gen, Performance: adds frames between the real ones, set from the Quick Menu. It needs QuickMenuReborn.
- New in the catalogue, Dreamware, Apps: your PS5 on the Vita with Remote Play. It can take the place of the LiveArea at the start: read its notice.
- New in the catalogue, AdrBubbleBooter, PSP section: PSP and PS1 bubbles that open the game directly, with the right files for Adrenaline 7, 8.0.2 and 8.1.0.
- Square on the home page, or the quick panel: looks for updates of AutoPlugin, plugins and apps, all together.
- PSP section: standard Adrenaline, Adrenaline 8, or Adrenaline 8 with ARK-5. It installs what is missing, one step after the other, and you choose which.
- Installed plugins: under each one, what it is for. Also those put there by other apps, such as ssh-vita.
- Conflicts: a red sign when two plugins do not go together, a yellow triangle when they may give trouble, with the reason. New search among what authors and users write.
- Games & app manager: also what is on uma0 and has no bubble, PSP games too. It can pack a whole game, or an app with its data, in one VPK.
- VitaDeploy can be downloaded again.
- RtLiveArea is set aside: the project kept running aground, with incomplete results that did not satisfy us. It will be taken up again when it is ready for a test release. If it is installed, AutoPlugin offers to remove it.

## New in 3.4.3

- Plugins with an app of their own: the app comes straight from GitHub, and a file that is not whole is not installed. AutoPlugin could close there.
- ComboPeel no longer asks for its app: it only installed the plugin, which AutoPlugin already does.
- Crashes and sudden closings, in Reports and errors: what the app was doing, step by step. After a crash you are told at the next start.
- LiveArea wave: every colour has its square and its code, and the one in use is marked. Orange and Yellow really are orange and yellow.
- Speed and overclock: VitaTuner, built on PSVshellPlus, is now the suggested one. It is in the Quick Menu folder too.

## New in 3.4.2

- Settings, catalogue options, Tai Zeppelin and plugin options: X opens a window with every choice, the one in use marked. Left and right still take the next one.
- Start animation: there are now six, one at random at each start. Settings, Start animation: which ones to use, with a preview.
- Themes show their two colours in the list.
- SettingsDeploy and Esplora Risorse, with the DEV mark: they take far less memory inside Settings. With more plugins of this kind on, a page could be missing.
- SettingsDeploy: End Session, the last entry of Settings. Standby, restart, turn off, screen off, close the open applications.

## New in 3.4.1

- Restoring, resetting, deleting and uninstalling: a window always asks first, in every menu.
- Five new looks: Neon Rain, Phosphor, Power Lines, Midnight Wave and Sakura. Three new styles for the home page: Orbit, Terminal and Accordion.
- Folders of the catalogue: round marks where only one can be chosen, square marks where you can take several.
- Plugin installers: first the frames where you choose one, below them all the others.
- LumiVita UI and LumiVita are now two entries: you can install both. With the first one its kernel plugin is put in place too.
- Quick Menu, Extra buttons: each one has a name that says what it does, with the plugin below. The FTP ones are in a frame. DolceWiFi shows only on PlayStation TV.
- The name of each page is larger, in a plate with its picture, and beside it what the page is for.
- Home page: L changes how it looks. List and card: larger entries, each with what it holds, and a narrower card.
- The LiveArea still had the picture with the old name: fixed. If it stays, restart the Vita.
- SettingsDeploy, with the DEV mark: the file manager and the restart work without turning the switch on.

## New in 3.4.0

- Pages open from the point you chose and close on it. The home page comes in piece by piece. Settings can turn it all off.
- START in the plugin catalogue: view, order, what to show, trials, older ones, all in one window.
- Before the restart: what to hold if the Vita does not start, with the buttons drawn. L, Tai Zeppelin with your own keys, Sony's recovery menu.
- Restart: the app now stays still until the console restarts. On some it only turned off.
- RtLiveArea has been withdrawn: icons and quick panel did not work well. The app offers to take it off.
- With the DEV mark: SettingsDeploy 2.0 beta and the test build of Codi on Vita, not confirmed on a console yet. If you have the finished SettingsDeploy, you are asked first.

## New in 3.3.0

- SELECT opens the quick panel from any page: the six places, VitaShell, PKGj and the apps you add, the console and what you changed in this session.
- The same buttons everywhere: Triangle the card, Square the second action, START the options. In Settings you can swap them.
- Touch screen, left stick slow and right stick fast. Each can be turned off.
- Five styles for the home page, one for each theme or the one you choose.
- Personal notes on each plugin, only on your console.
- Games and apps: go from ux0: to uma0:, mark several and move them together.
- PSP: the three Adrenaline side by side, with their installers.
- Conflicts written in every card, and a notice when a plugin fights with one that is already on.
- Only what works on your console is listed: it can be turned off in Settings.
- The whole catalogue in folders by topic: Screenshots, Status bar, Lock screen, Audio and 30 more. Where only one can stay, the choices are in a frame. The essentials have their own box.
- Updates: a plugin with new parts takes the place of the old one, and config.txt follows. It stays on or off, in the same games.
- Guides in numbered steps, the changelogs in one place, the news of the catalogue with their cards.
- Report a problem: a QR code opens it on GitHub, already written.
- New in the lists: Area Play, VitaDbg and a vitacompanion that lets the Vita sleep. None of them has been tried here on a console yet.
- The start animation: the picture gives way in scattered points, and the new SPDW Factory mark closes it.
- Codi on Vita is the new name of the media center; its notice before the install is shorter.
- Adrenaline 8 reads PSP plugins from `plugins.txt`. For the ones added by this app use its *Recovery Menu > Advanced > Import classic plugins*.

## New in 3.2.2

- A more careful home page: a button held down counts once, and nothing opens while you are pressing.

## New in 3.2.1

- Fixed: the app could stop while downloading a plugin. At start it looks for news in the background, and when that took long two downloads ran at the same time. Now there is never more than one: yours goes first, the other waits its turn.
- If the network stands still, the download is given up after 25 seconds instead of blocking the app. Circle leaves the wait.
- New in Console: Settings files. Every option of plugins and apps is a field to fill in; you can add fields, write the lines by hand and go back to the previous copy.
- QuickLauncher: type title IDs, sort by name, empty the list, move to the top.
- YAMT: turn on and off, swap ux0: and uma0:, usual choice.
- CPU Tweaks: lines read ahead, speed test and the options for experts. New page for AnalogsEnhancer: dead zone, smooth start, full range.

## New in 3.2.0

- Six places on the home page: Plugins, Apps, Games, PSP, Console, Settings. What serves now and then is one step further in.
- Console is now a workshop: saves of all your games in one place, speed and soundness of the memories, plugin logs, StorageMgr and YAMT at hand. New guide: Getting the most out of it.
- Every theme has the same pages: only colours and background change.
- Lists show the names; what the chosen entry does is written at the bottom.
- The author's page of an app is now a QR code for your phone: the old page could stop the app.
- New plugin, beta: Esplora Risorse (File Explorer). An entry in the Vita's Settings that opens the File Manager app by WolffsRoom, or VitaShell. If File Manager is not there, this app downloads it. Beta. Only for firmware 3.60 and 3.65.

## New in 3.1.6

- In the apps, X now opens a window: screenshots, version, date and size, what it does and what it fights with, and the buttons to open, install and uninstall it. L and R change the picture, Square shows it on the whole screen.
- The same window opens from the plugin installers with Triangle.
- New: VitaNetView, a small browser based on NetSurf.

## New in 3.1.5

- New for Adrenaline: XMB Item Hider, with the Category Lite made for it, and langPatch, which sets PSP games to the language of this app.
- New, still to be tried: pspemu inet multithread for online PSP games. Both of its parts, PSP and Vita, go in together.
- God of War 544p goes to version 2: God of War 2 as well, and the US version.
- Fixed: Adrenaline Disc Swap was in the list twice.
- Apps and installers at their latest versions, vitals 2.9 among them: its package had changed name and the app went on taking 2.1.

## New in 3.1.4

- The app looks for its new version at every start again. It waits for the Wi-Fi, and if the check behind it does not answer it asks from the home page.
- Downgrade the app, in Settings & About: every build from 3.0.0 on, to download and install in place of the one in use.
- On the home page two plates: the version of the app, and the console in use with its model and firmware. Start no longer closes the app from there.
- New: Start Screen Plus, which takes the place of Start Screen Music. Newer: Return to Launcher 1.3.1. nestfolder and LiveArea NoLimits are now known not to work together.
- Plugin installers have a page of their own: a list with version, date and conflicts, and a card to launch, install or uninstall each one. Those that do the same thing are together: one or none.

## New in 3.1.3

- The app is now called AutoPlugin Rt:3. Start animation, logos and bubble have the new name. It installs over the old one, and settings and plugins stay.
- Small improvements.

## New in 3.1.2

- Pages scroll more smoothly: they no longer read files from the memory at every frame.
- Settings & About opens faster: it no longer opens hundreds of files to count them.
- The plugin manager shows the title of each game again beside its section.

## Fixed in 3.1.1

- A folder of plugins asks about unsaved changes only if you changed something.
- Back: pressing it more than once to leave a page, or during a download, no longer asks to leave the app.
- The report of the last start is only for reading. Plugins are turned on and off in the plugin manager.
- When the app updates itself, the installed plugins follow by themselves. Those turned off stay off.
- The report of the last start says when the Vita stopped after the last plugin, and which ones to look at.
- **Tai Zeppelin 2.0.1**. It looks at the screen after the last plugin has loaded: if the picture never changes, the log says that the start stopped there.

## New in 3.1

- One look for every list: the same rows, ON and OFF switches in green and red, and coloured labels for installed, not installed and to update.
- The day each plugin came out, and an order by date. Outdated plugins show or hide from Settings & About; the first time a window asks.
- Back from a page no longer asks to leave the app. Before the restart it looks for plugins that should not be together and asks which one stays.
- SD2Vita: StorageMgr, YAMT or none, vita-memio, Turbo Storage or none, one choice in each box. Screen and speed: plain names, switches and bars.
- VPN: without a profile, a QR code opens the guide to make one for free.
- **Tai Zeppelin 2.0**. Hold Square for the graphic menu or R + Square for the text one while the Vita starts. In Options, or in AutoPlugin, choose other buttons or turn one of the two off. File manager before the plugins load: copy, move, rename, delete, new folder, read a text. Left and right skip a page in every list. Memory and SD does what EmergencyMount did: the memories as a USB drive on the PC. It also checks an SD card that the Vita wants to format, and can keep it as ux0: at every start. The report of every start, TAI ZEPPELIN FRONTBERICHT, has day and hour, a number, the hour to the second and the path of each plugin, and the reason under those that failed. It looks for plugins that should not be together. henkaku can no longer be turned off by mistake.
- **SettingsDeploy 1.1**. The entries said that VitaDeploy was missing even when it was installed: Settings is not allowed to look into the folder of an app. Now the kernel looks. The kernel parts of VitaDeploy, by SKGleba, come with the plugin: SD2Vita on grw0:, battery, volume limit and formatting work without the app. Another firmware, App Downloader and internal memory card still open it. File Manager opens VitaShell. When something does not work the message has the number that the console gave.
- Downloads of the app and those behind it no longer run together, and closing waits for them: a freeze could come from there. If the app stands still, the diary says in which page at the next start.
- **Kodi for Vita** has a wide box at the top of the apps. Before it installs, a notice says that its many files can take a while.
- **VitaTuner Installer** is among the apps: the author has taken the files of the plugin off GitHub, so the plugin's own entry now offers his installer. **FileManager** 1.04 test installs directly, from Brewology.
- **EmergencyMount** is under Memory: Tai Zeppelin does its work.
- **Rt:Newsletter** opens from the main page with Triangle, and from *Settings & About*, the new name of *Settings*.
- **Config & boot** is now part of *Vita plugins*, in sections. L and R jump from one to the next.
- **A new start**: the LiveArea and the first picture show the original AutoPlugin screen; then its word stays exactly where it is and the new screen opens around it, with the SPDW symbol and the SPDW Factory mark.
- The back button that closes a page no longer closes the one below, or asks to leave the app, while it is still down.
- **Settings in seven groups**: language and text, style and graphics, automatic updates at start, plugin list, app preferences, manual updates, Info & About.
- **ON and OFF** are switches, the same in every menu. Left and right change an option both ways.
- **Fonts**: every line is written in the font it is about, with a sample.
- This app, the plugins and the applications are updated by hand one at a time.
- *Vita plugins* and *Rt:Vita Toolset* in a clearer order.
- *Home Screen > Downloads*, in Settings: the **news and the descriptions of the games** download by themselves in the background while this app is open, or at once when asked there.
- **VitaTuner** 0.46.2, with all its 24 files: clocks that follow the game, frame rate and graphs. Tried on a PS Vita 1000 (OLED), 3.65 Ensō.
- **Guides & know-how** in *Settings & About*: where to begin, config.txt, the memories, a Vita that does not start, plugins that do not get along, files. In English and Italian for now.
- **Automatic repairs** of the config files now say what was wrong, line by line. The whole list stays in `ux0:data/AUTOPLUGRT/repairs.txt`.
- **39 apps and 11 other plugins** more, chosen from Brewology, PSVita Alive, VitaHomebrewDB and GitHub. Among them: Bubblix Manager, FileManager (Previews), Syncthing, PSVSend, VitaDoctor, EQVita, VitaHomebrewUpdate, fpsvita, vtatheme, VitaWarm, Adrenaline Native Res. These plugins carry the DEV stamp: they are untried here.
- **For developers**, a new page of the App Workshop.
- The parts of all the plugins checked against the instructions of their authors: Vita MP4 Recorder was missing its kernel module, needed for homebrew.
- Every night the repositories of the authors are checked for new releases, which are listed in an issue.
- **Previews**, a new page of the App Workshop. *Kodi for Vita* is the first: COMING SOON until its repository has a release or a prerelease with a VPK, then it can be installed at once, without a new version of this app.
- **DEV**, a stamp on what is still being tried. The logo turns on the main page only.
- **Main page**: the back button leaves the app, after asking.
- **Messages** have real buttons, and more room for the text. The one about the restart is shorter.
- **Rt:Newsletter**, a page of news in eleven languages, with tables, diagrams, boxes and pictures. The latest one opens by itself, once. News can arrive without a new version of the app.
- **Menus**: a line under every entry, and a panel at the bottom with its full description.
- **Rt:Vita Toolset** is the new name of *Vita tools*.
- **What is experimental**: at the first start the app asks whether to show it. It can be changed in *Settings*. What is installed always shows.
- **Windows**: messages and questions have windows of our own, where long texts get smaller or scroll. The engine's let them out.
- **The App Workshop** is the new name of *Apps & installers*, in *Rt:Vita Toolset*.
- **PSVita Alive Store** by VegettoSan among the apps.
- **SettingsDeploy** and **Tai Zeppelin** work on a PS Vita 1000 (OLED), 3.65 Ensō. The guide says what to check when SettingsDeploy's entry is not there.
- **Build Boot** is gone: Tai Zeppelin already chooses the memory at start. Who installed it: AutoPlugin takes its line out of `config.txt` when it opens.
- **Boot animation & sound**: Square shows a preview of each animation and plays each sound. *Preview of the whole start* shows animation, warning and sound together.
- **Custom Warning** has a page: under the entry to write it, a box as large as the text shows the one in use.
- **"File descriptor value too large"**: it means that the console cannot open more files. The app now closes what it does not use and tries again, says what to do, and shows how many files can be opened in *Care of the console > Battery and memories* and in the error report.
- **Updates**: when one cannot be put in place, the package stays in `ux0:data/`, ready to install with VitaShell.
- **VPN for the whole Vita**: *Vita Turbo VPN* by juanjsebgarcia (experimental) among the plugins, with its switch in *Settings > Network*. *Vita tools > VPN* chooses the `.conf` profile and says what is wrong in it, so the plugin's own app is not needed.
- New among the apps: Adrenaline Bubble Manager, VITAident, and the two that this app comes from: AutoPlugin II 2.20 and the first AutoPlugin 4.21.
- **SettingsDeploy**, a new plugin: the menu of VitaDeploy inside the Vita's Settings, with Install HENkaku.
- New among the apps: VitaDeploy, Emu4Vita++.
- **Details of a plugin**: the *Guide* button is gone, there and in the menu of the plugin. The guide was already on that page.
- *Vita Discover*: fourteen sources, Italian ones too, each on or off in *Theme & Background > Home Screen*. AutoPlugin can download news and descriptions when the Vita cannot.
- **Care of the console** (*Vita tools*): battery and memories; useless files (crashes, logs, empty folders, archives that are there twice); start blocks, the files left by a start that went wrong. `VitaShade.pending`, which stops the Vita at the logo, is taken away by itself when AutoPlugin opens.
- **Information of a plugin**: a coloured sheet with state, version, sections, firmware and restart, and of the author's page only how to use it.
- **PS button**: it works again. It waits only while config.txt is really different from the one found at the start.
- **PSP2XMB** is installed whole: `psp2xmb.rco`, the file with its pages, was missing. Who already has it: open it and choose *Install again*.
- **Snow and backgrounds.** The snow draws 30 small pictures instead of 100 circles, so it weighs much less. Six animated backgrounds (specks of light, stars, puzzle pieces, scanner, wave, none), now behind every page and in every look: *Settings > Animated background*.
- **Windows**: they open from the row they belong to, with the title going to its place, and close the same way. Menus unroll over the page instead of hiding it. The time is fixed, also when the page behind is heavy.
- **Text stays inside**: every text knows the window it is in and gets smaller, then shorter, before it can go out of it.
- **Sounds** for the buttons, short and soft, off until you turn them on: *Settings > Sounds*.
- **Official Apps Revived**: a group of its own in the plugins for games, with YTRevive (YouTube), LiveSky (LiveTweet) and reSkype. The app is found by its name in every region.
- **Updates**: when one fails the message says why. Beta 10 cannot update by itself to 3.x: install this version once by hand.
- *Vita Discover*: a page of news from RSS and Atom sources, the ready ones or your own.
- *Theme & Background > Official Applications*: Sony's apps with their icons, to open or to hide from the home screen.
- **Adrenaline**: both the last official one (7, TheFloW) and isage's 8, with Epinephrine or ARK; **FasterARK** to put ARK in it. *Vita tools > 661.PBP for Adrenaline* downloads the PSP firmware when Adrenaline's own download fails.
- New among the apps: Moonlight, VitaSSH, PSV Cleaner, PS Vita Recovery Menu, VitaUSBStream, Tailvita MCP, PSP2 GameOS, LinuxOnVita, Accessory Mount Plugin. New plugins: Console Dock Input Receiver (for VITA4 on PS4 and VITA5 on PS5), PluginRPC.
- *Config & boot* starts with a manager: every plugin of config.txt on or off, and **profiles**, whole copies of config.txt with a name to restore when you like. Below, the direct editor and a view of the last saved config.
- *Apps & games* is now *Vita tools*.
- **AutoPlugin updates itself** from the releases on GitHub, and once a day the apps installed from *Vita tools*. The back button puts a download off; *Settings > Updates* turns it off or does it now. It works from this version on: the next release arrives by itself.
- The plugin list has four views, each with a purpose: categories with folders, cards, list with details, by state. All of them can be sorted as in the catalogue, A to Z or by author.
- **An update that goes wrong is undone.** The list of files is checked with the SHA-256 given by GitHub and every file with its own sum. The old version is kept: if the new one does not reach its home page twice, the old one comes back by itself. *Settings > Back to the version before* does it when you want.
- **Error report**: an error in a page no longer closes the app. *Settings > Error report* writes one file with versions, plugins, config.txt and the last errors, to attach to a problem.
- **BootMenu** is installed with what it needs: the loader, the kernel and the device tree from LinuxOnVita, on Sony's memory card also with SD2Vita. If something is missing it is not put in config.txt.
- **Details of a plugin** open as a window: name, version, author, a check box for each part and for its app, the description, the README, and a QR code with the link to the source. Leave out a part, or take it away later.
- *Plugins by game* opens on the whole catalogue, also for games that are not on the console, with the 103 games VitaGrafix can change. New: HELLDIVERS in third person, HandItems for Minecraft, touch for Darkest Dungeon, divasplit and touch emulation for Project DIVA, PSO2 without PSN, the debug menu of IA/VT Colorful. YTRevive brings the official YouTube app back.
- **SD2Vita** made again: the memories of the console with their space and what is on each, the drivers (StorageMgr, YAMT, Accessory Mount Plugin) with which one is on and which to choose, and an editor for StorageMgr's file and for YAMT Lite.
- *Settings > Credits & about*: the original developers and all the authors, each with a card, a link and a QR code.
- Folders of similar plugins open and close with an animation; inside, the background and the logo stay still and the page is faster.
- The plugin list has round lights: green installed, yellow turned off in config.txt, orange when a part is missing. In the AutoPlugin 2 and Classic looks names and descriptions take the same colour.
- **Select** on an installed plugin turns it on or off, without uninstalling. The same in the *Actions* menu, and for all the marked plugins at once. On the other rows Select still searches.
- Everything you have to wait for has the same box, with a percentage when it can be known and a moving light when it cannot.
- Boxes and menus take the size of their text, in every language and text size, and long menus scroll.


## From beta 9

- New home page: six entries instead of ten. *Vita plugins*, *Plugins by game*, *PSP plugins*, *Apps & games*, *Config & boot*, *Settings*.
- *Vita plugins* holds everything about them: the list, the installers, the updates, the plugins manager and the options of the single plugins (Quick Menu, start and LiveArea, screen and speed, SD2Vita).
- Menus are divided into sections, each with its icon, in the colours of the look you use. The selection steps over the titles.
- The plugin list is divided by category in the same way, in the views with categories.
- With large text the buttons at the bottom no longer overlap: the row gets smaller when it does not fit.

**Try Tai Zeppelin last**, with a copy of `config.txt` on a PC. If it gives trouble, start holding L and remove it from *Config & boot*.

## From beta 8

- Boot Pit-Stop is now **Tai Zeppelin**. The app replaces the old one by itself if you had installed it.
- Two versions of the menu at start: hold **Square** for the text one, **R + Square** for the one with graphics.
- *Turn off those with problems*, at start and in the app: turns off in config.txt the plugin that stopped the last start and those with an error, all at once.

Older versions: [changelog](https://github.com/SilverCrow2323/AutoPlugin-Rt3/blob/master/CHANGELOG.md).

14 plugin files are still only on Brewology and are downloaded from there in both editions. VitaTuner, OoE-Plugin, LumiVita and JamaisVu are left out because they have no complete public release.

<p align="center"><picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/SilverCrow2323/AutoPlugin-Rt3/master/docs/logo/spdw-factory-autoplugin-dark.png"><img src="https://raw.githubusercontent.com/SilverCrow2323/AutoPlugin-Rt3/master/docs/logo/spdw-factory-autoplugin-light.png" alt="SPDW Factory" width="200"></picture></p>
