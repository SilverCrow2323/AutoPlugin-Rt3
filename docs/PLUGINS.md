# Plugins and apps

[Home](../README.md) · [User guide](GUIDE.md) · [Guida in italiano](GUIDA.it.md) · [Development](DEVELOPMENT.md)

> Written by `scripts/release/make_docs.py`: do not edit it by hand.

**277** PS Vita plugins, **36** PSP plugins for Adrenaline and **91** apps and installers. A plugin in this list may not suit
every firmware or model: the app checks the known limits and conflicts before it installs anything. *Older* means that a better version is in the list too.

## PS Vita

- [Essentials](#essentials) (24)
- [Home screen](#home-screen) (46)
- [Display](#display) (21)
- [Performance](#performance) (25)
- [Libraries](#libraries) (4)
- [Controls](#controls) (44)
- [Network and USB](#network-and-usb) (36)
- [Storage](#storage) (9)
- [Games](#games) (45)
- [System](#system) (23)

### Essentials

| Plugin | What it does | Files |
| --- | --- | --- |
| [0syscall6 by SKGleba](https://github.com/SKGleba/0syscall6) | A tool that patches Playstation Vita's lv0's secure_kernel's syscall 6 (SELF/RVK checks) | `0syscall6.skprx` |
| [Adrenaline by TheOfficialFloW (Fix double touch)](https://github.com/TheOfficialFloW/Adrenaline) | Allows you to run adrenaline with a single touch. Note: Adrenaline´s latest version must be installed | `adrenaline_kernel.skprx` |
| [CapUnlocker by GrapheneCt](https://github.com/GrapheneCt/CapUnlocker) | Unlocks some non-game capabilities for PS Vita homebrew apps. | `CapUnlocker.skprx` |
| [Download Enabler by TheOfficialFloW (VitaTweaks)](https://github.com/TheOfficialFloW/VitaTweaks) | Download files through your browser | `download_enabler.suprx` |
| [Esplora Risorse (File Explorer) by sirpips [SPDW Factory Lab]](https://github.com/SilverCrow2323/AutoPlugin-Rt3) | An entry in the Vita's Settings that opens the File Manager app by WolffsRoom, or VitaShell. If File Manager is not there, this app downloads it. Beta. | `rtexplorer.suprx` |
| [FreePSM by Li](https://silica.codes/Li/freepsm) | Enables Debug PSM InAppPurchases in retail PSM Runtime | `FreePSM.suprx` |
| [MakePsmGreatAgain by Li](https://github.com/psv-plugins-archive/makepsmgreatagain) *(older)* | Modifies PlayStation Mobile Developer applications: restores publishing-license behaviour and USB serial access. Intended for PSM development setups only. | `MakePsmGreatAgain.suprx` |
| [NoNpDrm by TheOfficialFloW](https://github.com/TheOfficialFloW/NoNpDrm) | Bypass DRM protection on any PS Vita content | `nonpdrm.skprx` |
| [NoNpDrm Unofficial by LMAN/SuleMareVientu](https://github.com/SuleMareVientu/NoNpDrm-LMAN) | Starts PS Vita content with generated licences. It is NoNpDrm plus themes and the fix for shared DLC (unofficial MOD) | `nonpdrm_un.skprx` |
| [NoPsmDrm by frangarcj](https://github.com/frangarcj/NoPsmDrm) | Bypass DRM protection on PSM game content | `nopsmdrm.skprx` |
| [NoPspEmuDrm by Li](https://github.com/LiEnby/NoPspEmuDrm) | A plugin to bypass all PSPEmu DRM Checks, so you can play digital PSP or PS1 game backups; or of course- games you legitimately own but on another PSN Account | `NoPspEmuDrm_kern.skprx`, `NoPspEmuDrm_user.suprx` |
| [NoPspEmuDrm Mod ARK-V](https://github.com/PSP-Arkfive/NoPspEmuDrmArkMod) | (Special for ARK) A plugin to bypass all PSPEmu DRM Checks, so you can play digital PSP or PS1 game backups; or of course- games you legitimately own but on another PSN... | `NoPspEmuDrm_kern_mod.skprx`, `NoPspEmuDrm_user_mod.suprx` |
| [NoTrpDrm by Rinnegatamante](https://github.com/Rinnegatamante/NoTrpDrm) | NoTrpDrm is a plugin that enables official trophies pack usage with sceNpTrophy for homebrews on a PlayStation Vita system. | `NoTrpDrm.suprx` |
| [Quick Menu Plus by GrayJack (Original by cuevavirus)](https://github.com/VitaArchive/QuickMenuPlus) | Quick Menu Plus merges Quick Power, Quick Volume, and Rapidmenu, as well as adding new features. | `quickmenuplus.suprx` |
| [reAuth - Use PlayStation Store and sign-in by cuevavirus](https://github.com/psv-plugins-archive/reAuth) | reAuth allows you to use the PlayStation Store and sign in to the PlayStation Network on 3.60-3.65 (Enso is required-PSN spoofing turned on in Henkaku settings, and... | `reAuth.skprx` |
| [reF00D by FAPS Team](https://github.com/dots-tb/reF00D) | A vita plugin to run programs that do not get decrypted properly. | `reF00D.skprx` |
| [Repatch by dots-tb](https://github.com/dots-tb/rePatch-reDux0) | Allows modding of encrypted games (similar to ux0:patch) and enables game patching to bypass minimum firmware requirement | `repatch.skprx` |
| [Repatch by dots-tb](https://github.com/dots-tb/rePatch-reDux0) | Antecedent version of rePATCH which solves some problems with version 3.0 | `repatch_4.skprx` |
| [Repatch reLoaded by SonicMastr](https://github.com/SonicMastr/rePatch-reLoaded) | Modification of rePatch that adds Homebrew app0: and ux0:/data migration to other partitions, allowing you to play games with data on different storage. | `repatch_ex.skprx` |
| [restorepsmdev by Li](https://silica.codes/Li/restorepsmdev) | Modifications to the PSM Developer applications (restorepsmdev by Li) | `restorepsmdev.suprx` |
| [SettingsDeploy by sirpips [SPDW Factory Lab]](https://github.com/SilverCrow2323/AutoPlugin-Rt3) | A menu in the Vita's Settings to prepare the console: recommended apps and plugins, SD2Vita, battery, volume limit, formatting (it erases for real). | `settingsdeploy.suprx` |
| [Tai Zeppelin by sirpips [SPDW Factory Lab]](https://github.com/SilverCrow2323/AutoPlugin-Rt3) | A recovery menu at boot (hold Square) and a log of every plugin that loads. It finds the one that stops the Vita. | `taizeppelin.skprx` |
| [Vitacheat by FinalCheat](https://github.com/r0ah/vitacheat) | Use Cheats On PSVita Games only for 3.65/3.68 (L + RIGHT) | `vitacheat.skprx` |
| [Vitacheat by FinalCheat](https://github.com/r0ah/vitacheat) | Use Cheats On PSVita Games only for 3.60 (L + RIGHT) | `vitacheat360.skprx` |

### Home screen

| Plugin | What it does | Files |
| --- | --- | --- |
| [(QuickMenuReborn) by Ibrahim778](https://github.com/Ibrahim778/QuickMenuReborn) | Library for developers to easily add their own widgets, to the vita's Quick Menu. | `QuickMenuReborn.suprx` |
| [(QuickMenuReborn) Caffeine by M-Essa11](https://github.com/M-Essa11/Caffeine-for-Vita) | Quick Menu button that keeps the Vita awake. Off after every restart. | `QuickMenuReborn.suprx` |
| [(QuickMenuReborn) QuickLauncher by Ibrahim778](https://github.com/Ibrahim778/QuickLauncher) | A Plugin to add buttons to quickly launch apps in the quickmenu. Made using QuickMenuReborn. | `QuickMenuReborn.suprx` |
| [AnimBubble by usineur](https://github.com/usineur/animbubble) | Animated bubbles for the apps that bring an icon0.gif. 3.60 only | `animbubble.suprx` |
| [Autoboot by Rinnegatamante (only for 3.60/3.65)](https://github.com/Rinnegatamante/AutoBoot) | This plugin simply auto-launch an application right after enso startup like AutoStart used to do on PSP | `AutoBoot.suprx` |
| [BootSound by teakhanirons](https://github.com/teakhanirons/Vita-BootSound) | This plugin can play a WAV file as a custom boot jingle on PS Vita/PS TV at boot. | `bootsound.suprx` |
| [Custom Boot Splash by Princess of Sleeping](https://github.com/Princess-of-Sleeping/PSP2-CustomBootSplash) | This plugin can display Boot Splash on PS Vita/PSTV at boot. Requires ENSO. | `custom_boot_splash.skprx` |
| [Custom Warning by TheOfficialFloW (VitaTweaks)](https://github.com/TheOfficialFloW/VitaTweaks) | Allows you to set a custom warning message instead of the epilepsy warning when you bootup with ENSO | `custom_warning.suprx` |
| [dt2s-vita (whole screen) by joel16](https://github.com/joel16/dt2s-vita) *(older)* | This version works if you tap anywhere on the screen twice. | `dt2s.suprx` |
| [dt2s-vita by joel16](https://github.com/joel16/dt2s-vita) | (Recommended) This version only works if you touch the very top part of your touchscreen. In SceShell (homescreen) this would be the status bar. | `dt2s_statusbar.suprx` |
| [Engram by chazzarchibald-ops](https://github.com/chazzarchibald-ops/engram-vita) | Fonts, themes and effects for the LiveArea, set from Settings > System. The companion app downloads fonts. | `engram.suprx`, `engram_kernel.skprx` |
| [fontRedirect by cxziaho](https://github.com/cxziaho/fontRedirect) | Replaces the system font with ux0:data/font/font.otf. Put the font there before restarting. | `fontRedirect.suprx` |
| [Fruitpeel by cuevavirus](https://github.com/psv-plugins-archive/fruitpeel) | Change lockscreen background wallpaper (PNG with 8 bit palette non-interlaced. Up to a maximum size of 896x448. The file size up to a maximum of 512 KiB) | `fruitpeel.suprx` |
| [LastSeconds Fork by theheroGAC](https://github.com/theheroGAC/LastSeconds) | Adds seconds to the LiveArea status-bar clock. | `lastseconds.suprx` |
| [LiveArea No Confirmation by devnoname120](https://github.com/devnoname120/livearea-no-confirmation) | Skips the prompt asking to close the running app when another app is launched from the LiveArea. The current app still closes normally. Firmware 3.60–3.74. | `livearea_no_confirmation.suprx` |
| [LiveArea NoLimits by devnoname120](https://github.com/devnoname120/livearea_nolimits) | Raises LiveArea page and icon limits (50 pages, 500 top-level icons, 4000 apps) | `livearea_nolimits.suprx` |
| [LiveArea Search by devnoname120](https://github.com/devnoname120/livearea-search) | Search your games and apps from the LiveArea. | `livearea_search.suprx` |
| [NoLockScreen by TheOfficialFloW (VitaTweaks)](https://github.com/TheOfficialFloW/VitaTweaks) | Disables the lockscreen found on the PSVita | `nolockscreen.suprx` |
| [NoTrophyMsg by TheOfficialFloW (VitaTweaks)](https://github.com/TheOfficialFloW/VitaTweaks) | Disables the trophy hint message when you launch application whose savedatas are linked to a different account. Useful if you constantly switch accounts | `notrophymsg.suprx` |
| [PasteUnlock by GrapheneCt](https://github.com/GrapheneCt/PasteUnlock) | Plugin for PS Vita that unlocks hidden copy/paste feature in system software. To activate copypaste popup press and hold your finger on the text until it zooms in. | `PasteUnlock.suprx` |
| [PasteUnlockFix by alirezazd](https://github.com/alirezazd/PasteUnlockFix) | PasteUnlock rebuild for h-encore: restores the hidden copy/paste popup when HENkaku is loaded after boot. | `PasteUnlockFix.suprx` |
| [pngshot by xyzz](https://github.com/xyzz/pngshot) | pngshot is a plugin to make screenshots great again (.PNG) | `pngshot.suprx` |
| pngshot-ssu by OctoNezd | PNG screenshot plugin with optional upload to Telegram or Discord through an external HTTP service. Configure a trusted endpoint yourself; uploads are not encrypted. | `pngshot-ssu.suprx` |
| [psp2wpp by Princess of Sleeping](https://github.com/Princess-of-Sleeping/psp2wpp) | A PS Vita home background wave add plugin. | `psp2wpp.suprx` |
| PSP2XMB by originalflava | Replaces the LiveArea home screen with a PS3-style XMB interface. Installs the plugin and its data archive. | `psp2xmb.suprx` |
| [QAscreenshot by GrapheneCt](https://github.com/GrapheneCt/QAscreenshot) | High quality screenshot plugin for PS Vita. Unlocks native QA screenshot SceShell implementation. | `QAscreenshot.suprx` |
| [Quick Menu Minus by arcomipiaceilseno](https://github.com/arcomipiaceilseno/QuickMenuMinus) | Quick Menu Plus fork without PlayStation Plus branding. Changes PS-button hold time, standby/restart behaviour and background styles. | `quickmenuminus.suprx` |
| Quick Power by cuevavirus *(older)* | Power off, reboot, and suspend, all from the quick menu. For both Playstation Vita and Playstation TV. Hold the Power Off button to reboot. | `quick_power.suprx` |
| Quick Volume by cuevavirus *(older)* | Change volume from the quick menu on the Playstation Vita, just like on the Playstation TV. | `quick_volume.suprx` |
| Quietshot by cuevavirus | Silences the shutter sound when taking a screenshot, photo, video, or panoramic photo. Works on both the Playstation Vita and PlayStation TV. | `quietshot.suprx` |
| RapidMenu by cuevavirus *(older)* | Reduce quick menu open time from 2 seconds to 200 milliseconds. | `rapidmenu.skprx` |
| [Reboot Menu by greencalxtal](https://github.com/greencalxtal/reboot-vita-plugin) | Adds Restart to the power menu. 3.65 only | `reboot_menu.suprx` |
| [reScreeny by dots_tb](https://github.com/dots-tb/reScreeny) | Vita screenshots will be saved into a folder named after the game. | `reScreeny.suprx` |
| [Return to Launcher by jimbob4000](https://github.com/jimbob4000/Vita-Return-to-Launcher) | Reopens your launcher when a game started from it closes. Choose it in ux0:data/ReturnToLauncher/config.txt. | `return-to-launcher.suprx`, `return-to-launcher-hide-livearea.skprx` |
| RtLiveArea by sirpips [SPDW Factory Lab] | Withdrawn: it did not work well on the console. | `rtlivearea.suprx` |
| [Screenshot NoShard by devnoname120](https://github.com/devnoname120/screenshot-noshard) | Saves screenshots directly in ux0:picture/SCREENSHOT/ without random subfolders and skips registering them in the Photos database. Uses the NPXS10036 section. | `screenshot_noshard.suprx` |
| [Shellbat by nowrep](https://github.com/nowrep/vita-shellbat) | Battery percent in statusbar | `shellbat.suprx` |
| [Shellbat Mod by devnoname120](https://github.com/nowrep/vita-shellbat) | Battery percent and IP address in statusbar | `shellbat_mod.suprx` |
| [Shellsecbat by OperationNT414C](https://github.com/OperationNT414C/ShellSecBat) | Battery percent in statusbar: ShellBat and LastSeconds fusion (SELECT + L or SELECT + R visualize your drive state) | `shellsecbat.suprx` |
| [Start Screen Plus by rodingley](https://github.com/rodingley/startscreenplus_vita) | Music controls and notifications on the lock screen, and a peel with the back button. It was Start Screen Music | `StartScreenPlus.suprx` |
| [TrophyShot by FMudanyali](https://github.com/FMudanyali/TrophyShot) | Just like in PS4, it takes a screenshot whenever you unlock a trophy. | `TrophyShot.suprx` |
| [Tweaks Reborn by chazzarchibald-ops](https://github.com/chazzarchibald-ops/vita-tweaks-plugins) | Adds hidden and extra options to the Settings app, with a switch for every taiHEN plugin. | `tweaks.suprx` |
| vbsound (SPDW BootAnim) | Boot sound | `vbsound.suprx` |
| [vita-bootanim by SKGleba](https://github.com/SKGleba/VitaTools) | Boot animation | `vbanim.suprx` |
| [VitaHomebrewUpdate by zm2283145](https://github.com/zm2283145/VitaHomebrewUpdate) | Homebrew that support it update from the LiveArea, like official games. 3.65 only | `vita-homebrew-update.suprx` |
| [vtatheme by Slyfalco](https://github.com/Slyfalco/vtatheme) | Waves, effects and videos for the themes made with VitaTheme Architect. Tried by its author on 3.60 | `vtatheme.suprx` |

### Display

| Plugin | What it does | Files |
| --- | --- | --- |
| [LCD Colour Space Changer by cuevavirus](https://github.com/psv-plugins-archive/lcd-colour-crunch) | Change the LCD colour space with one click and force colour space settings in PSPEmu applications(only for PSVITA 2000). | `pspemu-colour-crunch.skprx` |
| [nosleep by NamelessGhoul0](https://github.com/NamelessGhoul0/nosleep) | This is just a simple plugin for taihen / enso Vita that disables the sleep timer. | `nosleep.skprx` |
| [PSOneScrot by cuevavirus](https://github.com/psv-plugins-archive/psonescrot) | Take proper PNG screenshots for PS1 games (Open settings in the quick menu, Open official settings if using adrenaline, Select screenshot). | `psonescrot.skprx` |
| [reRescaler by Rinnegatamante](https://github.com/Rinnegatamante/reRescaler) | This plugin replaces the original rescaler for PSVITA with a new one allowing games running at non-native resolution to get graphics improvements thanks to filtering... | `reRescaler.suprx` |
| [Sharpscale by cuevavirus](https://github.com/psv-plugins-archive/sharpscale) | Native 960x544 HDMI output for PSTV. | `sharpscale.skprx` |
| [ShowInfo Full by Yoti](https://github.com/Yoti/psv_showinfo) | Simple plugin that shows title_id, stitle and app_ver of the running application.(full version) | `ShowInfo.suprx` |
| [ShowInfo Lite by Yoti](https://github.com/Yoti/psv_showinfo) | Simple plugin that shows title_id, stitle and app_ver of the running application. | `ShowInfoLite.suprx` |
| [Staybrightby cuevavirus](https://github.com/psv-plugins-archive/staybright) | Disable screen auto-dimming but retain auto-suspend on the Playstation Vita. | `staybright.skprx` |
| [TransparentImpose by GrapheneCt](https://github.com/GrapheneCt/TransparentImpose) | Plugin for PS Vita that makes impose menu (the one that appears after long PS button press) transparent. | `TrImpose.suprx` |
| [Vflux by Applelo](https://github.com/Applelo/vFlux) | Screen filter plugin for PS Vita (L + SELECT in your game) | `vflux.suprx` |
| [Vita-Nearest-Neighbour by MuxaJlbl4](https://github.com/MuxaJlbl4/Vita-Nearest-Neighbour) | Simple taiHEN plugin for PlayStation Vita that overrides texture sampling. | `VitaNearestNeighbour.suprx` |
| [VITABatteryPlus by joel16/Electric1447](https://github.com/Electric1447/VITABatteryPlus) | On-screen battery information: percentage, temperature and estimated remaining time. Hotkeys use START with the D-pad and triggers. | `vitabatteryplus.suprx` |
| [VitaBilinear by swosho](https://github.com/swosho/Vita-Bilinear) | Texture-sampling override using bilinear filtering. A fork of Vita Nearest Neighbour intended to fix unfiltered textures in Chaos Rings and Chaos Rings Omega. | `VitaBilinear.suprx` |
| [Vitabright by devnoname120](https://github.com/devnoname120/vitabright) | Enables you to use a custom gamma table, and thus decrease brightness below the minimum, and increase it above the maximum | `vitabright.skprx` |
| [VitaBrightEX by Zushikina-kun](https://github.com/Zushikina-kun/VitaBrightEX) | VitaBright with more options, for OLED and LCD. Settings in ur0:tai/vitabrightex.cfg. Replaces VitaBright. | `vitabright.skprx` |
| [VitaDisplayCalibration by robin994](https://github.com/robin994/VitaDisplayCalibration) | Calibrates the colours of the screen, from Settings and from the Quick Menu. Alpha. | `displaycalibration-auto.skprx`, `displaycalibration-auto.suprx` |
| VitaFlux Night Light by originalflava | Warm screen tint with QuickMenuReborn controls and a Settings schedule. Requires QuickMenuReborn v2.5+ and conflicts with colour-filter plugins such as VitaBright. | `vitaflux.skprx`, `vitaflux_settings.suprx` |
| [VitaGrafix by Electry](https://github.com/Electry/VitaGrafix) | Plugin that allows you to change resolution and FPS cap of PS Vita games | `VitaGrafix.suprx` |
| VitaSaver by Tobic-99 | Animated screensaver after 30 seconds of inactivity on the LiveArea. While visible, it consumes input until the screen is touched. | `vitasaver.skprx` |
| [VitaWarm by AgiLityOps](https://github.com/AgiLityOps/VitaWarm) | Warm light for the evening, from the Quick Menu. Its author has only tried it on a Vita 2000, 3.65. | `VitaWarm-v1.5.4.skprx`, `VitaWarmMenu-v1.5.4.suprx` |
| [VitaZoom by Garryth69](https://github.com/Garryth69/vitazoom) | Zoom on top of any game, by touch or right stick. Beta. | `vitazoom.skprx` |

### Performance

| Plugin | What it does | Files |
| --- | --- | --- |
| [CoreUnlocker80000H by GrapheneCt](https://github.com/GrapheneCt/CoreUnlocker80000H) *(older)* | Plugin for PS Vita that allows game mode applications to use system-reserved CPU core (CPU3) | `CoreUnlocker80000H.skprx` |
| [Cpu Affinity Changer by GrapheneCt](https://github.com/GrapheneCt/Affinity-Changer) | This plugin changes CPU affinity mask of PS Vita system applications to all user core,which increases their performance. | `CpuAffinityChanger.skprx` |
| CPU Tweaks by devnoname120 | Enables the Vita Cortex-A9/PL310 hardware prefetchers. Includes cpu_tweaks.ini in cautious enable=once mode; verify stability before switching to enable=on. | `cpu_tweaks.skprx` |
| DerInClocKS by teakhanirons *(older)* | Vita clocks OSD display. | `derinclocks.skprx` |
| [DynClockVita by Electry](https://github.com/Electry/DynClockVita) | Dynamic automatic overclock/underclock control. Opens with SELECT + UP and closes with SELECT + DOWN. Do not combine with other clock-control plugins. | `DynClockVita.suprx` |
| [fpsvita by esp1esp1](https://github.com/esp1esp1/fpsvita) | Less input delay, frame rate on screen and frame limits, from the Quick Menu | `fpsvita-kernel.skprx`, `fpsvita-ui.suprx`, `fpsvita-helper.suprx` |
| [Framecapper 20 FPS by Rinnegatamante](https://github.com/Rinnegatamante/Framecapper) | Caps a game at 20 FPS, for games that already use V-Sync. | `Framecapper20.suprx` |
| [Framecapper 30 FPS by Rinnegatamante](https://github.com/Rinnegatamante/Framecapper) | Caps a game at 30 FPS, for games that already use V-Sync. | `Framecapper30.suprx` |
| [Framecounter by Rinnegatamante](https://github.com/Rinnegatamante/Framecounter) *(older)* | This is a little plugin that works as an FPS counter. It will show an FPS counter on the top left side of your screen. | `Framecounter.suprx` |
| [LOLIcon by dots-tb](https://github.com/dots-tb/LOLIcon) *(older)* | Enables actual overclocking 500 MHz via a small Vita shell ran from kernel (SELECT + UP enable menu. SELECT + DOWN close menu) | `LOLIcon.skprx` |
| lolita444 by teakhanirons | Sets your Vita's clocks to 444 mhz all the time and disables limitations like low brightness and no Wi-Fi on intensive games. | `lolita444.skprx` |
| lolita500 by teakhanirons | Sets your Vita's clocks to maximum all the time and disables limitations like low brightness and no Wi-Fi on intensive games. | `lolita500.skprx` |
| [LowMemMode by GrapheneCt](https://github.com/GrapheneCt/LowMemMode) | Launch system applications with enlarged memory game in the background | `LowMemMode.suprx` |
| [NoPowerLimits by Electry](https://github.com/Electry/NoPowerLimitsVita) | A PSVita kernel plugin that removes some restrictions placed by ScePower. | `NoPowerLimits.skprx` |
| [NoSharedFb by GrapheneCt](https://github.com/GrapheneCt/NoSharedFb) | Allows you to bypass shared framebuffer issues after suspend-resume cycle for homebrew applications that run in system mode. but use standard framebuffer implementation. | `NoSharedFb.suprx` |
| [novsync by junminlee2004](https://github.com/junminlee2004/novsync) | Disables vertical sync on a per-game basis. Use only with compatible games; it can cause tearing. | `novsync.suprx` |
| [Oclock Vita by frangarcj](https://github.com/frangarcj/oclockvita) *(older)* | Simple Overclock Plugin for Taihen (SELECT + UP enable menu. SELECT + DOWN close menu) | `oclockvita.suprx` |
| [PSVshell by Electry](https://github.com/Electry/PSVshell) | Yet another overclocking plugin (SELECT + UP or SELECT + DOWN to toggle between 3 GUI modes) | `PSVshell.skprx` |
| [PSVshell by RaanGi](https://github.com/RaanGi/PSVshell) | (RaanGi) Yet another overclocking plugin (SELECT + UP or SELECT + DOWN to toggle between 3 GUI modes) | `PSVshell_mod.skprx` |
| [PSVshellPlus by GrapheneCt](https://github.com/GrapheneCt/PSVshellPlus) | Advanced Overclock&Info plugin for PS Vita. Provides fully GPU accelerated HUD, accurate memory and FPS tracking with full Quick Menu integration. | `PSVshellPlus_Kernel.skprx`, `PSVshellPlus_Shell.suprx` |
| Uclockvita by Rinnegatamante | Underclocks CPU/GPU/BUS to reduce battery drain. Do not combine with CPU Tweaks, DynClockVita, PSV VSH Menu or PSVshell clock control. | `uclockvita.suprx` |
| UnityTweaks by Rinnegatamante | Performance and memory-usage patches for the Unity game runner. | `UnityTweaks.suprx` |
| [Vita Frame Gen by Sinitustempo](https://github.com/Sinitustempo/Vitaframegen-) | Frame generation for games: adds frames between the real ones. It is set from the Quick Menu, with QuickMenuReborn. | `framegen.suprx` |
| Vita-FPS by Princess of Sleeping | Simple FPS counter overlay for games and applications. | `fps.suprx` |
| [VitaTuner by WolffsRoom](https://github.com/WolffsRoom/VitaTuner) | Clocks that follow the game, frame rate and graphs on screen, profiles and tests, from the Quick Menu and Settings | `VitaTuner_Kernel.skprx`, `VitaTuner_Shell.suprx`, `VitaTuner_Settings.suprx` |

### Libraries

| Plugin | What it does | Files |
| --- | --- | --- |
| [FdFix by TheOfficialFloW](https://github.com/TheOfficialFloW/FdFix) | Library: homebrew games keep reading their files after standby. Some ports, like GTA, need it. | `fd_fix.skprx` |
| [ioPlus by CelesteBlue](https://github.com/CelesteBlue-dev/PSVita-RE-tools) | Library: lets the plugins that work inside games read and write their files. VitaGrafix, remaPSV, reVita and many others need it. | `ioplus.skprx` |
| [Kubridge by TheOfficialFloW/bythos14](https://github.com/bythos14/kubridge) | Library: the ports of Android games, like Max Payne and GTA, and other homebrew need it to start. | `kubridge.skprx` |
| [kuio by Rinnegatamante](https://github.com/Rinnegatamante/kuio) | Library: access to files for some older plugins, like PSV VSH Menu and FakeCamera. | `kuio.skprx` |

### Controls

| Plugin | What it does | Files |
| --- | --- | --- |
| [8BitVita by Ibrahim778](https://github.com/Ibrahim778/8BitVita) | Basically just X1Vita but with 8bitdo vid, pid, & mappings. (Compatible 8bitdo controllers: Lite, Pro, Pro+, Pro 2, & Zero 2) | `8BitVita.skprx` |
| [AnalogsEnhancer by Rinnegatamante/Yoti](https://github.com/Yoti/AnalogsEnhancer) | Allows you to configure a deadzone or enable software rescaling of analog inputs | `AnalogsEnhancer.skprx` |
| AnalogsEnhancer MOD by Haasman0 | AnalogsEnhancer fork adding an outer deadzone and scaling to both analogue sticks. Replaces the original AnalogsEnhancer binary. | `AnalogsEnhancer_mod.skprx` |
| [AnalogStickDisable by Hack-Usagi](https://github.com/Hack-Usagi/AnalogStickDisable) | Plugin to completely disable PSVita's analog stick | `AnalogStickDisable.skprx` |
| [AnalogStickDisable Left Only by Hack-Usagi](https://github.com/Hack-Usagi/AnalogStickDisable) | Disable PSVITA left analog stick | `AnalogStickDisable_LeftOnly.skprx` |
| [AnalogStickDisable Left To Right by Yoti](https://github.com/Yoti/AnalogStickDisable) | Assign Vita's left stick operation to right stick | `AnalogStickDisable_LeftToRight.skprx` |
| [AnalogStickDisable Right Only by Hack-Usagi](https://github.com/Hack-Usagi/AnalogStickDisable) | Disable PSVITA Right analog stick | `AnalogStickDisable_RightOnly.skprx` |
| [AnalogStickDisable Right To Left by Yoti](https://github.com/Yoti/AnalogStickDisable) | Assign Vita's right stick operation to left stick | `AnalogStickDisable_RightToLeft.skprx` |
| [AnalogStickDisable Swap Left To Right by Yoti](https://github.com/Yoti/AnalogStickDisable) | Swap the operation of Vita's left and right analog sticks | `AnalogStickDisable_SwapLeftAndRight.skprx` |
| [ComboPeel by Retroaria](https://github.com/Retroaria/combo-peel-vita) | Unlocks the lock screen with Left Stick Down + Cross and plays the peel animation. Also offers its optional companion VPK. | `combo_peel.skprx` |
| [ds34vita by MERLev](https://github.com/MERLev/ds34vita) | Combines functionality of xerpi's ds4vita and ds3vita. | `ds34vita.skprx` |
| [ds3ext by Princess of Sleeping](https://github.com/Princess-of-Sleeping/SceDs3Ext) | Kernel helper for using the official DualShock 3 connection module on non-PS TV models. Requires ds3.skprx to be loaded first. | `ds3ext.skprx` |
| [ds3vita by xerpi](https://github.com/xerpi/ds3vita) | Control your Vita with a DualShock 3 | `ds3vita.skprx` |
| DS4Ambi by Sarcastic cat | Changes a DualShock 4 lightbar colour based on the dominant colour on screen. Requires a connected DS4 controller. | `ds4ambi.skprx`, `ds4ambi.suprx` |
| [ds4touch by MERLev](https://github.com/MERLev/ds4touch) | Adds ds4 touchpad support (ds4vita way) to PS TV and Vita with MiniVitaTV. | `ds4touch.skprx` |
| [ds4vita by xerpi](https://github.com/xerpi/ds4vita) | Control your Vita with a DualShock 4 | `ds4vita.skprx` |
| [ds4vita Japanese Layout by chrisspyris](https://github.com/chrisspyris/ds4vita-Japanese-Layout-Edition) | ds4vita variant that swaps Cross and Circle for Japanese button-confirmation layout. Replaces the standard ds4vita binary. | `ds4vita_jp.skprx` |
| [DSMotion by OperationNT414C](https://github.com/OperationNT414C/DSMotion) | DualShock motion control support for PlayStation TV | `dsmotion.skprx`, `dsmotion.suprx` |
| [FakeCamera (PSTV) by OperationNT](https://github.com/OperationNT414C/FakeCamera) | PlayStation TV compatibility plugin that fakes camera API responses for titles that crash on PSTV. Optional BMP camera-source modules are not included. | `fakecamera.suprx` |
| [Magic Automatic Fake User Input by Rufis01](https://github.com/Rufis01/MAFU-I) | MAFU-I is a plugin that lets you record the input you provide to your PSVita and play it back whenever you need to. | `MAFUinput.skprx` |
| [MiniVitaTV by TheOfficialFloW](https://github.com/TheOfficialFloW/MiniVitaTV) | Play local multiplayer games on your PS Vita with up to 4 friends | `minivitatv.skprx`, `ds3.skprx` |
| PadUnlock by irxd | Unlocks the PS Vita lock screen without touching the screen. | `padunlock.skprx` |
| [remaPSV by MERLev](https://github.com/MERLev/remaPSV2) | remaPSV is a remap plugin allowing you to remap every single button of your PSVita and to map touch and reartouch zones to extra buttons (START + SQUARE) | `remaPSV2.suprx` |
| [remaPSV by Rinnegatamante](https://github.com/Rinnegatamante/remaPSV) | remaPSV is a remap plugin allowing you to remap every single button of your PSVita and to map touch and reartouch zones to extra buttons (START + SQUARE) | `remaPSV.suprx` |
| [RePad by Reyanon](https://github.com/Reyanon/RePad) | Bluetooth controller support for DualShock 4, DualSense and Switch Pro controllers, with separate player ports. | `repad.skprx` |
| [reVita by MERLev](https://github.com/MERLev/reVita) | reVita is a plugin for PS Vita / PS TV, which allows you to remap inputs and trigger different actions. | `reVita.skprx` |
| [reVita Extended by JSilva6](https://github.com/JSilva6/reVita-extended) | reVita with extra features. Replaces reVita. | `reVita_extended.skprx` |
| System-Integrated DualSense Driver for PlayStation TV by cuevavirus | This plugin allows you to use a DualSense controller in the same way as a Dualshock 4 controller on a PlayStation TV, or on a PlayStation Vita with MiniVitaTV | `dualsense-driver.skprx` |
| [Trigger Remap by Emiougus](https://github.com/Emiougus/TriggerRemap) | Remaps R2/L2 to positions on the rear touchpad. Requires a manually created TriggerRemap.txt in ux0:data/ or its optional configurator VPK. | `TriggerRemap.suprx` |
| TurboPad Mod by Yoti | This plugin allows you to enable RapidFire on whatever button. (START + TRIANGLE Open config menu) | `TurboPad.suprx` |
| [tvikey by isage](https://github.com/isage/tvikey) | PSTV kernel driver for mouse/keyboard | `tvikey.skprx` |
| [ViBeS by Rinnegatamante](https://github.com/Rinnegatamante/ViBeS) | Benchmark overlay for frame rate and frame time, with live charts and min/max tracking. | `ViBeS.suprx` |
| [viimote by xerpi](https://github.com/xerpi/viimote) | Control your Vita with a WiiMote | `viimote.skprx` |
| [vita-ns-controller by kyokuheishin](https://github.com/kyokuheishin/vita-ns-controller) | Nintendo Switch controllers over Bluetooth. Firmware 3.60 only, alone among Bluetooth controller plugins. | `vita_ns_controller.skprx` |
| [vita-ps4linkcontrols by nowrep](https://github.com/nowrep/vita-ps4linkcontrols) | taiHEN plugin that allows to force preferred Remote Play button configuration | `ps4linkcontrols.suprx` |
| [Vita-SysDualTouch by Voxel9](https://github.com/psv-plugins-archive/Vita-SysDualTouch) | Allows the rear touchpad to navigate system menus as well as the front touchscreen. Rear touches take priority over front touches. | `SysDualTouch.skprx` |
| [VitaBtFix by gabew100](https://github.com/gabew100/VitaBtFix) | Allows newer AirPods (and other modern bluetooth headphones) to play audio on a jailbroken PS Vita. | `vitabtfix.skprx` |
| [VitaControl by Hydr8gon](https://github.com/Hydr8gon/VitaControl) | Use bluetooth controllers on your Vita! (DS3, DS4, Sony DualSense, Sony DualSense Edge, Microsoft Xbox One, Nintendo Switch Pro) | `vitacontrol.skprx` |
| [VitaKeyboard by MarkOfTheLand](https://github.com/mswlandi/vitakeyboard) | VitaKeyboard is a plugin and application for PS Vita that lets you use it as a USB Keyboard. The host will think your vita is an actual keyboard | `hidkeyboard.skprx` |
| [VitaPad by carlelieser](https://github.com/carlelieser/vitapad) | Use your PlayStation Vita as USB gamepad with front/rear touchpad controls. | `vitapad.skprx` |
| [vitastick by xerpi](https://github.com/xerpi/vitastick) | PSVita as a USB game controller (Require vitastick.vpk) | `vitastick.skprx` |
| [ViXEn by isage](https://github.com/isage/vixen) | Vita X-input Enabler. PSVita kernel driver for x-input gamepads (xbox360) | `vixen.skprx` |
| [VolLightbarCtrlWithDS4 by CallmeBK](https://github.com/CallmeBK/VolLightbarCtrlWithDS4) | PS Vita - Control volume using DS4 controller. DS4 lightbar used as DS4 battery indicator | `VolLightbarCtrlWithDS4.skprx` |
| [X1Vita by Ibrahim778](https://github.com/Ibrahim778/X1Vita) | Control your vita with Xbox one controllers! This plugin is not compatible with the other ds vita plugins yet!!!! | `X1Vita.skprx` |

### Network and USB

| Plugin | What it does | Files |
| --- | --- | --- |
| [(QuickMenuReborn) DolceWiFi by Ibrahim778](https://github.com/Ibrahim778/DolceWiFi) | Plugin to add an enable / disable toggle for WiFi in the quick menu on PSTV (dolce) systems. Made using QuickMenuReborn. | `QuickMenuReborn.suprx` |
| [(QuickMenuReborn) FTP for Vita by M-Essa11](https://github.com/M-Essa11/FTP-for-Vita) | Quick Menu button for an FTP server, with the address on screen | `QuickMenuReborn.suprx` |
| [(QuickMenuReborn) VitaConnectEverywhere by BMK-Studio](https://github.com/BMK-Studio/VitaConnectEverywhere) | Quick Menu page with FTP, USB transfer, USB/SD2Vita mount and LiveArea refresh | `QuickMenuReborn.suprx` |
| [(QuickMenuReborn) vitaQmBluetooth by Robpol86](https://github.com/Robpol86/vitaQmBluetooth) | Reconnect Bluetooth devices from the Quick Menu without opening Settings. Requires QuickMenuReborn (kernel + widget). | `QuickMenuReborn.suprx`, `vitaQmBluetooth.skprx` |
| [Adrenaline usb enabler by isage](https://github.com/isage/adrenaline_usb_enabler) | PSVita plugin to enable usb pairing between adrenaline and ps2/ps3 | `adrenaline_usb_enabler.suprx` |
| Bluetooth Turbo AAC codec by juanjsebgarcia | Optional AAC module for Bluetooth Turbo. Install the base package first. The encoder is an unofficial port and is not endorsed by the codec owner. | `bluetoothturbo_aac.skprx` |
| Bluetooth Turbo aptX codec by juanjsebgarcia | Optional aptX module for Bluetooth Turbo. aptX HD is experimental. Install the base package first and verify that your headphones support the codec. | `bluetoothturbo_aptx.skprx` |
| Bluetooth Turbo by juanjsebgarcia | Improves Bluetooth audio compatibility, latency and headset battery reporting. Firmware 3.60–3.74; optional AAC, aptX and LDAC codec modules are not installed. | `bluetoothturbo_kernel.skprx`, `bluetoothturbo.suprx`, `bluetoothturbo_settings.suprx` |
| Bluetooth Turbo LDAC codec by juanjsebgarcia | Optional LDAC module for Bluetooth Turbo. Adaptive mode is experimental. Install the base package first and verify that your headphones support LDAC. | `bluetoothturbo_ldac.skprx` |
| [Console Dock Input Receiver by stonedmodder](https://github.com/stonedmodder/vita5) | For a jailbroken PS4 with VITA4 or PS5 with VITA5: the console's controller plays on the Vita over the USB cable. | `input_receiver.skprx` |
| [ftpeverywhere by teakhanirons](https://github.com/teakhanirons/ftpeverywhere) | ftpeverywhere - Always running background FTP server plugin. | `ftpeverywhere.suprx` |
| [InfiniteNet by Rinnegatamante](https://github.com/Rinnegatamante/InfiniteNet) | taiHEN plugin that prevents games from disabling net features | `InfiniteNet.suprx` |
| Mac address spoofer by Princess of Sleeping | Kernel plugin for spoofing the Vita's MAC address. Do not combine with randomize-mac; keep network and router implications in mind. | `mac_address_spoofer.skprx` |
| Mac-Address-Hidden by Princess of Sleeping | Hides the Vita's MAC address in system UI. It does not randomize or change the actual network address. | `Mac-Address-Hidden.suprx` |
| [PluginRPC by RegularRabbit05](https://github.com/RegularRabbit05/PluginRPC-vita) | Shows on Discord what you are playing. Put your key in ux0:data/pluginrpc/key.txt | `pluginrpc.suprx` |
| [ps-vita-mqtt by hudsonbrendon](https://github.com/hudsonbrendon/ps-vita-mqtt-plugin) | Publishes battery, Wi-Fi and system information to a user-configured MQTT broker for Home Assistant. Requires a manual config file; traffic is plain HTTP without TLS. | `ps-vita-mqtt.suprx` |
| [pspemu inet multithread by Kethen (Vita part)](https://github.com/Kethen/pspemu_inet_multithread) | Half of pspemu inet multithread. Install it from the PSP plugins, which puts in both parts | `pspemu_inet_multithread.suprx` |
| [psvita-usb-audio-midi by intermynd-instruments](https://github.com/intermynd-instruments/psvita-usb-audio-midi) | Makes the Vita act as a USB MIDI and USB audio device for a computer, intended for the DS-8 Drumstream groovebox. | `psvita_usb_audio_midi.skprx` |
| [randomize-mac by shoui520](https://github.com/shoui520/vita-randomize-mac) | Assigns a new random MAC address at every boot. This can affect Wi-Fi authentication, router reservations and network services. | `randomize_mac.skprx` |
| [uac-pstv by SJK132](https://github.com/SJK132/uac-pstv-host) | USB audio output for a PS TV: send system audio to a USB sound card, DAC or USB headphone adapter. PS TV only; output only. | `uac_pstv.skprx` |
| [udcd_uvc by xerpi](https://github.com/xerpi/vita-udcd-uvc) | Stream your Vita screen to your PC over USB (OFFICIAL) | `udcd_uvc.skprx` |
| [udcd_uvc LCD by xerpi](https://github.com/xerpi/vita-udcd-uvc) | (LCD only) Stream your Vita screen to your PC over USB with the screen off, which the official plugin is not able to do | `udcd_uvc_lcd_off.skprx` |
| [udcd_uvc OLED by xerpi](https://github.com/xerpi/vita-udcd-uvc) | (OLED only) Stream your Vita screen to your PC over USB with the screen off, which the official plugin is not able to do | `udcd_uvc_oled_off.skprx` |
| [USBDisable by Ibrahim778](https://github.com/Ibrahim778/USBDisable) | Disable the annoying 'Connecting' dialog when you connect the vita to a computer. (Q)CMA still work!! | `USBDisable.suprx` |
| [Vita Turbo VPN by juanjsebgarcia](https://github.com/juanjsebgarcia/vita-turbo-vpn) | A VPN for the whole Vita, games too. Switch in Settings > Network and a padlock in the bar. It needs a .conf profile. Experimental. | `vpnturbo_kernel.skprx`, `vpnturbo.suprx`, `vpnturbo_settings.suprx` |
| [vita-macspoofer by Freakler](https://github.com/Freakler/vita-macspoofer) | A plugin to spoof your MAC address in the System Information | `macspoofer.suprx` |
| [vita-turbo-wifi by juanjsebgarcia](https://github.com/juanjsebgarcia/vita-turbo-wifi) | Faster, quicker-responding Wi-Fi that reconnects by itself: 40 MHz, power profiles, Keep Wi-Fi on, mesh roaming and a live HUD. Settings > Network > Wi-Fi Turbo. | `wifiturbo_kernel.skprx`, `wifiturbo.suprx`, `wifiturbo_settings.suprx` |
| [Vita2TV USB Fix by agourdon](https://github.com/agourdon/vita2tv-usb-fix) | Experimental kernel fix for a freeze that can occur while streaming the Vita screen over USB. | `vita2tv_usb_fix.skprx` |
| [Vita3g-disable by VictorGamer072YT](https://github.com/VictorGamer072YT/vita3g-disable) | This is the proper way of disabling 3g. This has the effect of essentially tricking the system into thinking this is a regular WiFi only Vita | `vita3g-disable.suprx` |
| [VitaCam by Divi-0](https://github.com/Divi-0/VitaCam) | Streams the Vita screen to a PC as a 60 FPS USB or Wi-Fi webcam, including audio. Do not load it together with VitaStream. | `vitacam.skprx`, `vitacam_settings.suprx` |
| [Vitacompanion (sleep allowed) by emheal](https://github.com/emheal/vitacompanion-nosleep-off) | vitacompanion that lets the Vita go to sleep: the original keeps it awake from the start. FTP on port 1337, commands on 1338. | `vitacompanion.suprx`, `vitacompanion_kernel.skprx` |
| [Vitacompanion by devnoname120](https://github.com/devnoname120/vitacompanion) | Plugin to ease the development of homebrews and plugins on the PS Vita | `vitacompanion.suprx`, `vitacompanion_kernel.skprx` |
| [VitaDock++ PS Fix by Streety-1](https://github.com/Streety-1/VitaDockPlusPlus) | Keeps the Vita screen off while using the VitaDock++ Raspberry Pi 5 USB dock. | `vitadock_psfix.skprx` |
| [VitaPresence by Electry](https://github.com/Electry/VitaPresence) | Change your Discord rich presence to your currently playing PS Vita game! | `VitaPresence.skprx` |
| VitaStream by devnoname120 & xerpi | USB UVC webcam and capture-card streaming from the Vita, with lossless audio. Do not load it together with another USB video-streaming plugin such as VitaCam. | `vitastream.skprx` |
| [Vitc by MainSilent](https://github.com/MainSilent/Vitc) | Experimental low-resolution Wi-Fi screen streamer (480x272, no audio) with a Python viewer for PC. | `vitc.skprx` |

### Storage

| Plugin | What it does | Files |
| --- | --- | --- |
| [EmergencyMount by teakhanirons](https://github.com/teakhanirons/EmergencyMount) *(older)* | This plugin provides a brick protection for Vita. Simply hold triangle on boot and you will be presented with a menu to mount partitions (the same ones as Vitashell plus... | `EmergencyMount.skprx` |
| [IOStaging Vita by bythos14](https://github.com/psv-plugins-archive/IOStaging) *(older)* | Plugin to improve PS Vita sequential I/O speeds | `iostaging.skprx` |
| [Turbo Storage by juanjsebgarcia](https://github.com/juanjsebgarcia/vita-turbo-storage) | Speeds up SD2Vita and official memory-card reads and writes. Requires kernel, Home screen and Settings modules; the QuickMenuReborn module is optional. | `storageturbo_kernel.skprx`, `storageturbo.suprx`, `storageturbo_settings.suprx` |
| [UMAO! by sirpips [SPDW Factory Lab]](https://github.com/SilverCrow2323/AutoPlugin-Rt3) | The plugin of UMAO!: games, homebrew, PSP and PS1 on uma0 start without swapping memories. From AutoPlugin Rt:3 3.7.0 everything is done in Games, UMA0! | `umabridge.skprx` |
| [usbmc by yifanlu](https://github.com/yifanlu/usbmc) | USB storage as Vita memory card | `usbmc.skprx` |
| [usbmc Mod by DevDavisNunez](https://github.com/yifanlu/usbmc) | USB storage as Vita memory card, Recommended for Psvsd v3.1 or Higher. | `usbmcm.skprx` |
| [Virtual mass storage by Princess of Sleeping](https://github.com/Princess-of-Sleeping/vmass) | Creates a temporary 32 MiB RAM disk mounted as uma0. Its contents are lost on reboot and it conflicts with other plugins that mount uma0, including common storage setups. | `vmass.skprx` |
| vita-memio by Osaul4ik | Experimental storage I/O optimization for SD2Vita and Sony memory cards. | `vitamemio_kernel.skprx`, `vitamemio_hud.skprx`, `vitamemio.suprx` |
| [vwmkdir by Buyukcaglar](https://github.com/Buyukcaglar/vwmkdir) | Faster folders on SD2Vita: VPKs install in less time. 3.65 only | `vwmkdir.skprx` |

### Games

| Plugin | What it does | Files |
| --- | --- | --- |
| [Adrenaline Native Res by Divi-0](https://github.com/Divi-0/adrenaline-native-res) | PSP games drawn at the full 960x544 of the Vita. Needs Adrenaline 8 | `adrenaline-native-res.suprx` |
| [Alien Shooter DLC unlocker by isage](https://github.com/isage/alienhook) | Alien Shooter DLC unlocker. You need to run the game at least once with plugin for DLCs to unlock. | `alienhook.suprx` |
| [Allefresher plugin by Beyley](https://github.com/LittleBigRefresh/Allefresher) | A set of CFW plugins for patching LittleBigPlanet games to allow connecting to custom servers. | `Allefresher_vita.suprx` |
| [ARK-4's ef2uma plugin](https://github.com/PSP-Archive/ARK-4) | Enabling PSP Go's ef0 (Internal Memory) and redirecting it to PS Vita's uma0:pspemu/, while leaving the original mapping of ms0 to ux0:pspemu/ intact, allowing both... | `ef2uma.suprx` |
| [ARK-4's ef2xmc plugin](https://github.com/PSP-Archive/ARK-4) | Enabling PSP Go's ef0 (Internal Memory) and redirecting it to PS Vita's xmc0:pspemu/, while leaving the original mapping of ms0 to ux0:pspemu/ intact, allowing both... | `ef2xmc.suprx` |
| [BetterTrackPlug by fmudanyali](https://github.com/fmudanyali/BetterTrackPlug) | Playtime tracker plugin for PSVITA. | `BetterTrackPlug.skprx` |
| [bl2perf by marksmytime](https://github.com/marksmytime/bl2perf) | Borderlands 2 runs faster: in its author's tests from 20 to over 33 FPS on average, together with VitaGrafix at 720x408 and overclock. | `bl2perf.suprx` |
| [Catherine Full Body HD 1280x720](https://github.com/psv-plugins-archive/catherinefbhd) | This patch changes the 3D render and framebuffer resolutions of Catherine Full Body on the Vita and PSTV to 1280x720. | `catherinefbhd.suprx` |
| [ColorfulDebug by Avellea](https://github.com/Avellea/ColorfulDebug) | Opens the debug menu left inside IA/VT Colorful. | `ColorfulDebug.suprx` |
| [divasplit by xpuska513](https://github.com/xpuska513/divasplit) | Steadier 60 fps in Project DIVA X, f and f 2nd, to use with their VitaGrafix patches. EU and US 1.00. Its switches are in the Quick Menu if you have QuickMenuReborn. | `divasplit.suprx` |
| Dumping addcont IDs by cuevavirus | Application that may be helpful locating fake DLC | `aciddumper.skprx` |
| [déjàvu: Vita SaveState Plugin by TheOfficialFloW](https://github.com/TheOfficialFloW/dejavu) | Allows you to make a snapshot of the RAM at any point and later restore it. It allows you save in games where it is officially not possible. | `dejavu.skprx` |
| [forcelang by xdanieldzd](https://github.com/xdanieldzd/forcelang) *(older)* | A taiHEN plugin for overriding an application's language | `forcelang.suprx` |
| [God of War 1 and 2 544p by Psdroid09](https://github.com/Psdroid09/GoW_PSD09V1) | God of War 1 and 2 at 544p, European and US versions: 1 with free FPS, 2 at 30. Turn VitaGrafix off for this game | `GoW_PSDV2.suprx` |
| [Gravity Rush 544p by junminlee2004](https://github.com/junminlee2004/GR544P) | 544p resolution and graphics optimizations for Gravity Rush only. Do not enable globally unless the game-specific patch is intended. | `GR544P.suprx` |
| [HELLDIVERS Third Person by CanOfPringles](https://github.com/CanOfPringles/hd1-vita-third-person) | HELLDIVERS in third person, camera behind the shoulder, as in the second one. US version with the last update. Beta: single player tried, co-op not much. | `hd1_tpv.suprx` |
| [HonRipper by GrapheneCt](https://github.com/GrapheneCt/HonRipper) | HonRipper is the plugin for PS Vita Sony Reader application (PCSC80012) that is designed to extract contents of Sony's .MNH (Marlin-Hon) book format. | `HonRipper.suprx` |
| [LiveSky by Li](https://silica.codes/Li/LiveSky) | Redirects LiveTweet api.twitter.com requests to a BlueSky bridge (tested with LiveTweet USA PCSA00045). Note: uses plaintext HTTP. | `LiveSky.suprx` |
| [Mikuar (Miku AR Stage) by Avellea](https://github.com/Avellea/mikuar) | Runs Miku AR Stage on any date | `mikuar.suprx` |
| [MK9HookVita by ermaccer](https://github.com/ermaccer/MK9HookVita) | Hook plugin for the European release of Mortal Kombat (PS Vita), title ID PCSB00106 only. | `mk9hook_vita.suprx` |
| [noPsLock by SilicaAndPina](https://github.com/psv-plugins-archive/nopslock) | Stops apps and games from locking the PS button. It works game by game: for all of them at once it would freeze the shell. | `noPsLock.suprx` |
| [Persona 4 Golden HD 1280x720](https://github.com/psv-plugins-archive/p4goldenhd) | 1280x720 can be output to HDMI or USB (udcd Xerpi) or Vita users can enjoy a supersampled image directly on the screen. | `p4goldenhd_1280x720.suprx` |
| [Persona 4 Golden HD 1920x1080](https://github.com/psv-plugins-archive/p4goldenhd) | 1920x1080 can be output to HDMI or Vita users can enjoy a supersampled image directly on the screen. | `p4goldenhd_1920x1080.suprx` |
| [PocketStationUnlocker by Li](https://github.com/psv-plugins-archive/PocketstationUnlocker) | Forces pocketstation support on all PS1 Classics | `pocketstationunlocker.skprx` |
| [Project Diva F 2nd 60FPS by Pucas01](https://github.com/Pucas01/Project-Diva-F2nd-60FPS-patcher) | 60 FPS patch for Hatsune Miku: Project DIVA F 2nd. Intended for that game only. | `f2nd60fps.suprx` |
| [Project DIVA f touch emulation by counter185](https://github.com/counter185/pjdf-touch-emu) | Project DIVA f: the scratches of the rear touch with the sticks. In the game choose the rear touch as Scratch Target. | `divaf-touch-emu.suprx` |
| [PSMPatch by Li](https://github.com/psv-plugins-archive/psmpatch) *(older)* | Allows you to modify PSM Games, and also can be used to load PSM Homebrew. | `PSMPatch.suprx` |
| [PSO2 PSN Bypass by MDashK](https://github.com/MDashK/pso2_psn_bypass) | Phantasy Star Online 2 goes to the list of servers without signing in to PSN. For private servers. | `pso2_psn_bypass.suprx` |
| [PSV-VSH MENU by joel16](https://github.com/joel16/PSV-VSH-Menu) | A VSH menu taiHEN plugin for the PS VITA games and homebrews (L+R+START or L+R+SELECT Open VSH menu) | `vsh.suprx` |
| [Ratchet & Clank Collection Patches by zm2283145](https://github.com/zm2283145/ratchet-and-clank-vita-patchs) | Fixes and 60 FPS for Ratchet & Clank Collection and the three European games. Loads only in those games. | `rc_collection_fixes.suprx` |
| [ReHomeArcade by technicaljicama](https://github.com/technicaljicama/ReHomeArcade) | A plugin for the psv to get all games in ps home arcade for free. European version only. | `ReHomeArcade.suprx` |
| [reSavedata by Princess of Sleeping](https://github.com/Princess-of-Sleeping/reSavedata) | Plugin that redirects savedata such as games to ux0:resavedata without pfs encryption. | `resavedata.skprx` |
| [reSkype by Li](https://silica.codes/Li/reskype) | Lets the official Skype app start on 3.65 and later. It only starts it: Microsoft closed Skype in May 2025 | `reSkype.suprx` |
| [ScoreHax by Li](https://github.com/KuromeSan/ScoreHax) | Instant pro at any game! | `ScoreHax.suprx` |
| [TouchOnVita by WolffsRoom](https://github.com/WolffsRoom/DD-TouchOnVita) | Touch controls for Darkest Dungeon. Start + L opens its panel. US version, update 1.17. | `DDTouchUI.suprx` |
| [TrackPlug by Rinnegatamante](https://github.com/Rinnegatamante/TrackPlug) *(older)* | Counts the hours played. BetterTrackPlug is its newer version. | `TrackPlug.suprx` |
| [TropHAX by Li](https://silica.codes/Li/trophax) | Universal trophy unlocker for PSVITA. (in game START + SELECT enable plugin, L+R unlock all or L+START unlock a specific trophy, L+UP or L+DOWN to make your selection... | `trophax2.0.suprx` |
| [VGi by Electry](https://github.com/Electry/VGi) | A simple taihen plugin that prints useful information about PS Vita games. (SELECT + L Open/Close VGi menu in your game) | `VGi.suprx` |
| [Vita JP Overlay by Dartv](https://github.com/Dartv/vita-jp-overlay) | Japanese dictionary over games. Needs Wi-Fi and an API key in ux0:data/VitaJPOverlay/config.ini. | `VitaJPOverlay_Kernel.skprx`, `VitaJPOverlay_Shell.suprx` |
| [Vita MP4 Recorder by Rinnegatamante](https://github.com/Rinnegatamante/Vita-MP4-Recorder) | Records MP4 videos of a game of your choice. The videos go to ux0:video. | `VitaMP4Recorder.suprx` |
| [Vitacraft HandItems by CanOfPringles](https://github.com/CanOfPringles/Vitacraft-handitems) | Shows your arm with whatever you hold in Minecraft, with its animations. US version with the last update; in the others it stays off. | `handitems.suprx` |
| [Walk by pathway27](https://github.com/pathway27/walk) | In-game text walkthrough reader. Put walk.txt in ux0:data/walks/TITLEID/ and open it with SELECT + R. Requires ioplus. | `walk.suprx` |
| WDNF by EchoDev & Rinnegatamante | Disable front touchscreen. | `WDNF.suprx` |
| [WDNR by Rinnegatamante](https://github.com/Rinnegatamante/WDNR) | Rear touchpad disabler for PSVITA. | `WDNR.suprx` |
| [YTRevive by HarommelRabbid](https://github.com/HarommelRabbid/YTRevive) | Brings the official YouTube app (2.30) back to life, if it is installed already: search, channels, comments, sign in, up to 720p. | `ytrevive.suprx` |

### System

| Plugin | What it does | Files |
| --- | --- | --- |
| [BootMenu by CreepNT](https://github.com/CreepNT/BootMenu) | GRUB-like boot menu for launching the VitaLinux Baremetal Loader. | `BootMenu.skprx` |
| [cidSpoofer by Li](https://silica.codes/Li/cidspoofer) | Spoof CID (ConsoleID) on PSVITA(Could possibly be used to unban your console from PSN) | `cidSpoof.skprx` |
| coldboot by Gcmilanez | Performs one automatic reset after a full power-on to work around cold-start instability on some consoles. Hold Select or R at startup to skip it once. | `coldboot_reset.skprx` |
| [DePlayEnabler by alpakeno](https://github.com/alpakeno/DePlayEnabler) *(older)* | Enable video debug play mode with the ability to change sd0 and ux0 folder path from configuration file. | `deplayenabler.suprx` |
| [DMR by GrapheneCt](https://github.com/GrapheneCt/DMR) | Kernel plugin that lets compatible homebrew games request a larger main-memory budget, up to 381 MiB. | `DMR.skprx` |
| [DolcePolce by Li](https://silica.codes/Li/dolcepolce) | Removes PSTV Blacklist Checks (VITA/PSP/PS1/PSM) | `DolcePolce.suprx` |
| [FuckPSSE by Li](https://github.com/psv-plugins-archive/fuckpsse) *(older)* | A plugin to Dump & Decrypt PSSE-Protected Games. | `FuckPSSE.suprx` |
| [hbRedirect by Rinnegatamante](https://github.com/Rinnegatamante/hbredirect) | Redirects homebrew ux0 file access to other mounted partitions such as uma0 or imc0, allowing data files to live on secondary storage. | `hbRedirect.suprx` |
| [JamaisVu by delon5](https://github.com/delon5/JamaisVu) | Saves the whole console at any moment and brings it back: Start + Up | `JamaisVu.skprx` |
| [Monaural by cuevavirus](https://github.com/psv-plugins-archive/monaural) *(older)* | Mono audio and channel balance for Playstation Vita (requires MonauralConfig.vpk) | `monaural.skprx` |
| Music Premium by cuevavirus | Enable background music play for any game or application. | `music_premium.skprx` |
| [NoAVLS by Li](https://silica.codes/Li/noavls) | Disables AVLS on AVLS-Forced vitas | `noavls.skprx` |
| [noled by reprep/falkenhawk](https://github.com/falkenhawk/noled) | noled is a simple plugin to turn off the home button led of PS Vita. | `noled.skprx` |
| [NoPsmWhitelist by SilicaAndPina](https://github.com/psv-plugins-archive/nopsmwhitelist) | Disables the PlayStation TV whitelist for PlayStation Mobile games. PlayStation TV hardware only. | `noPsmWhitelist.skprx` |
| [Retail RazorConnect by FlyingFoxEnt](https://github.com/FlyingFoxEnt/retail_razorconnect) | For developers: console output and profiling from the PC tools | `retail_razorconnect.suprx`, `rrc_tty.skprx`, `rrc_pa.skprx` |
| SoundPlayDisable by Princess of Sleeping | Automatically disables the camera shutter sound when taking photos or recording video. | `sceShutterSoundPlayDisable.suprx` |
| [StorageMgr by CelesteBlue & Yoti (SD2VITA)](https://github.com/RealYoti/StorageMgr) | Install Plugin SD2VITA (StorageMgr v3.4 by CelesteBlue & Yoti) | `storagemgr.skprx` |
| [Sysident by Princess of Sleeping](https://github.com/Princess-of-Sleeping/sysident) | Playstation Vita plugin to show system information in the settings app. | `sysident.suprx` |
| [VideoDebug by Li](https://silica.codes/Li/videodebug) | Puts video app into debug mode. | `videoDebug.skprx` |
| [VitaScrob by Slaapeling](https://github.com/Slaapeling/VitaScrob) | Music-app plugin that logs each track to ux0:data/Vitascrob/scrobbler.log for later import into QTScrobbler and Last.fm. Loads under the Music app title ID NPXS10009. | `vitascrob.suprx` |
| [Volume Control Pack by GrapheneCt](https://github.com/GrapheneCt/Volume-Control-Pack) | This pack consits of applications to control system audio volume on PS vita in real time without closing games SELECT+RIGHT (Require VolumeControl.vpk) | `ModalVol.suprx` |
| volume_profile by cuevavirus | Automatically switch between your preferred speaker and headphone volumes. | `jav.suprx` |
| [vshPatch by Li](https://github.com/LiEnby/vshPatch) | Like repatch, but for system applications. this is an emulated VS0, simply put your changes you want to make into ux0:/vshPatch/ and then the changes will be reflected... | `vshPatch.skprx` |

## PSP, for Adrenaline

| Plugin | What it does | Files |
| --- | --- | --- |
| [Adrenaline Disc Swap by shoui520](https://github.com/shoui520/adrenaline_disc_swap) | Changes the disc of games on more than one UMD, without leaving the game. SELECT + L + R | `adrenaline_disc_swap.prx` |
| Allefresher by Beyley | A set of CFW plugins for patching LittleBigPlanet games to allow connecting to custom servers. | `Allefresher.prx` |
| [Camera Patch Lite Alt by bosshunter](https://github.com/bosshunter/camera-patch-lite-alt) | Right stick camera for more PSP games | `camera_patch_lite_alt.prx` |
| Camera Patch Lite by TheFloW | This plugin can add right analog stick support to PSP games on the Adrenaline | `camera_patch_lite.prx` |
| Category Lite by Codestation | Organize all your games, emulators, homebrews, games, into their own folders under the Games Directory | `category_lite.prx` |
| [Category Lite for XMB Item Hider by wad11656](https://github.com/wad11656/game-categories-lite) | The Category Lite to use together with XMB Item Hider, in place of the usual one | `category_lite_xmbih.prx` |
| [Chili Con Carnage Remastered Controls by Ardetis](https://github.com/Ardetis/RemasteredControls_Chili-Con-Carnage_psp) | Two-stick controls for Chili Con Carnage | `ccc_remastered.prx` |
| CXMB by Poison | CXMB allows users to use custom CTF themes in PSP/THEMES | `cxmb.prx` |
| [GePatch 960x544 by Fevzy](https://github.com/Fevzy/GePatch-Adrenaline) | Newer GePatch at 960x544. Its author tested it on Tekken 6. | `ge_patch_2x.prx` |
| [GePatch by TheFloW](https://github.com/TheOfficialFloW/GePatch) | Adrenaline PSP plugin that enables native-resolution rendering in a limited list of PSP games. Experimental; some titles may have broken cutscenes or colours. | `ge_patch.prx` |
| [Grand Theft Auto Remastered Controls by TheFloW](https://github.com/TheOfficialFloW/RemasteredControls) | Dual Analogs Enabler for Grand Theft Auto: Liberty City Stories and Grand Theft Auto: Vice City Stories | `gta_remastered.prx` |
| [Grand Theft Auto V2 Remastered Controls by TheFloW](https://github.com/TheOfficialFloW/RemasteredControls) | Dual Analogs Enabler for Grand Theft Auto: Liberty City Stories and Grand Theft Auto: Vice City Stories | `gta_remastered_v2.prx` |
| GTA Native Resolution Patch by TheFloW | This plugin increases the internal resolution of the game to native 960x544 resolution. | `gta_native.prx` |
| [Kingdom Hearts BBS Remastered Controls by TheFloW](https://github.com/TheOfficialFloW/RemasteredControls) | Dual Analogs Enabler for Kingdom Hearts: Birth by Sleep and Kingdom Hearts: Birth by Sleep Final Mix | `khbbs_remastered.prx` |
| Kingdom Hearts BBS Undub | UNDUB version (Audio in Japanese) for the game Kingdom Hearts: Birth By Sleep/Final Mix | `bbsfmUndub.prx` |
| Lang Swapper | It sets games home menu and the save data utility to the language your PSP is set to on games with different region language | `LangSwapper.prx` |
| [langPatch by The Lemon Man / zSamyMan](https://github.com/zSamyMan/langPatch) | PSP games in the language of this app. To change it: the number in seplugins/language.txt | `langPatch.prx` |
| Leda by Dark Alex / Neur0n | LEDA is a plugin designed to provide compatibility with legacy software/homebrew that uses 1.50 kernel. | `leda.prx` |
| Manhunt Unlock by Freakler | Unlock for the Manhunt 2 prototype | `manhuntunlock.prx` |
| [Metal Gear Solid Remastered Controls by TheFloW](https://github.com/TheOfficialFloW/RemasteredControls) | Dual Analogs Enabler for Metal Gear Solid: Peace Walker and Metal Gear Solid: Portable Ops | `mgs_remastered.prx` |
| [missyhud by pebeto](https://github.com/pebeto/missyhud.prx) | Small on-screen HUD: FPS, battery, time | `missyhud.prx` |
| Npdrm free by qwikrazor87 | A PSP/ePSP plugin to run official NPDRM PS1/PSP content without need of a valid .rif license or act.dat. | `npdrm_free.prx` |
| [Npdrm free mod by qwikrazor87 / lusid1](https://github.com/lusid1/npdrm_free_mod) | A PSP/ePSP plugin to run official NPDRM PS1/PSP content without need of a valid .rif license or act.dat. | `npdrm_free_mod.prx` |
| [Prince of Persia Remastered Controls by TheFloW](https://github.com/TheOfficialFloW/RemasteredControls) | Dual Analogs Enabler for Prince of Persia: Revelations and Prince of Persia: Rival Swords | `pop_remastered.prx` |
| [PSP GTA Trophies by Freakler](https://github.com/Freakler/psp-gta_trophies) | Trophies for Liberty & Vice City Stories! | `gta_trophies.prx` |
| [pspdoc by qwikrazor87](https://github.com/qwikrazor87/pspdoc) | A PSP/ePSP plugin to dump PSP DOCUMENT.DAT manuals to PNG images. | `pspdoc.prx` |
| [pspemu inet multithread by Kethen](https://github.com/Kethen/pspemu_inet_multithread) | Another network for online PSP games. It puts in its Vita part too. Only 3.60 and 3.65 | `pspnet_inet_kermit_redirect.prx` |
| [Ratchet and Clank Size Matters Analog Camera by rafitalocotron](https://github.com/rafitalocotron/RatchetSizeMatters-RemasteredControls) | True analog camera, USA version only | `ratchet_remastered_analog.prx` |
| [Ratchet and Clank Size Matters Remastered Controls by TheFloW](https://github.com/TheOfficialFloW/RemasteredControls) | Dual Analogs Enabler for Ratchet & Clank: Size Matters (UCUS-98633 / USA) | `ratchet_remastered.prx` |
| [Resistance Retribution Infected Mode by thedooberdude](https://github.com/thedooberdude/resistance-retribution-infected-mode-eu) | Infected Mode without a PS3, European version only | `resistance_retribution_infected_eu.prx` |
| [Resistance Retribution Remastered Controls by TheFloW](https://github.com/TheOfficialFloW/RemasteredControls) | Dual Analogs Enabler for Resistance Retribution | `resistance_remastered.prx` |
| [Splinter Cell Essentials Remastered Controls by TheFloW](https://github.com/TheOfficialFloW/RemasteredControls) | Dual Analogs Enabler for Splinter Cell: Essentials | `splintercell_remastered.prx` |
| [The Warriors Remastered Controls by TheFloW](https://github.com/TheOfficialFloW/RemasteredControls) | Dual Analogs Enabler for The Warriors | `warriors_remastered.prx` |
| [Tomb Raider Remastered Controls by TheFloW](https://github.com/TheOfficialFloW/RemasteredControls) | Dual Analogs Enabler for Tomb Raider: Anniversary and Tomb Raider: Legend | `tombraider_remastered.prx` |
| [Tony Hawk Remastered Controls by TheFloW](https://github.com/TheOfficialFloW/RemasteredControls) | Dual Analogs Enabler for Tony Hawks Project 8 | `tonyhawk_remastered.prx` |
| [XMB Item Hider by wad11656](https://github.com/wad11656/XMB-Item-Hider-PSP) | Hides items and whole categories of the PSP menu. L + R + START opens its settings | `xmbih.prx` |

## Apps and installers

Downloaded from their authors when you choose them.

| App | Author | What it does |
| --- | --- | --- |
| [Accessory Mount Plugin](https://github.com/RT-Online/PSVSD_Accessory-Port-Plugin) | RT-Online | For the PSVSD card in the accessory port of a PCH-1000 |
| [Adrenaline 7](https://github.com/TheOfficialFloW/Adrenaline) | TheFloW | The last official Adrenaline, by TheFloW. It takes the place of version 8 and the other way round |
| [Adrenaline 8](https://github.com/isage/Adrenaline) | isage / TheFloW | PSP and PS1 on the Vita, isage's fork: Epinephrine firmware, or ARK |
| [Adrenaline Bubble Manager](https://github.com/ONElua/AdrenalineBubbleManager) | ONElua | Makes home screen bubbles for the PSP and PS1 games of Adrenaline |
| [AdrenalineRA](https://github.com/vhenwie/AdrenalineRA) | vhenwie | Adrenaline with RetroAchievements |
| [Area Play](https://github.com/NexArea-Official/AreaPlay) | NexArea-Official | All your games on one screen: Vita, PSP, PS1, retro consoles, with covers by itself |
| [AutoPlugin](https://github.com/theheroGAC/Autoplugin) | theheroGAC | The first AutoPlugin, last version 4.21 |
| [AutoPlugin II](https://github.com/ONElua/AutoPlugin2) | ONElua | ONElua's original AutoPlugin II, which this app comes from |
| [Battery Fixer](https://github.com/SKGleba/PSP2-batteryFixer) | SKGleba | Fixes most of PSVita's battery-related problems |
| [BGFTP](https://github.com/GrapheneCt/BGFTP) | GrapheneCt | FTP server that keeps running in the background |
| [BrewStore](https://github.com/theheroGAC/BrewStoreVita) | theheroGAC | The Brewology catalogue on the Vita |
| [Bubblix Manager](https://github.com/theheroGAC/Bubblix-Manager) | theheroGAC | Makes and manages bubbles for PSP and PS1 games, with Adrenaline 7 to 8.2 |
| [Caffeine](https://github.com/M-Essa11/Caffeine-for-Vita) | M-Essa11 | Quick Menu button that keeps the Vita awake |
| [Codi on Vita](https://github.com/SilverCrow2323/kodi-vita) | SilverCrow2323 [SPDW Factory Lab] | Media center based on Kodi, with skins and Python add-ons. Unofficial port, still being developed |
| [Content Manager Pro](https://github.com/shoui520/vita-content-manager-pro) | shoui520 | Music, videos and photos between PC and Vita |
| [Crystal PSM](https://github.com/EliCrystal2001/CrystalPSM) | EliCrystal2001 | Installs the PSM Runtime, needed by PlayStation Mobile games |
| [Dreamware](https://github.com/dreamware-app/dreamware) | dreamware-app | Your PS5 on the Vita with Remote Play, at home and away |
| [Emu4Vita++](https://github.com/noword/Emu4VitaPlus) | noword | Emulators in one app: consoles, handhelds, computers and arcade, from libretro |
| [Engram](https://github.com/chazzarchibald-ops/engram-vita) | chazzarchibald-ops | Fonts, themes and effects for the LiveArea |
| [EQVita](https://github.com/shev0k/EQVita) | shev0k | Equalizer for the whole system, with its plugin and an app |
| [FasterARK](https://github.com/PSP-Arkfive/FasterARK) | ARK CFW team | Puts the ARK firmware in Adrenaline 8. Then choose it in Adrenaline's menu > Settings |
| [FileManager](https://github.com/WolffsRoom/FileManager) | WolffsRoom | File manager with Sony's own look: FTP, VPK, music, photos, videos, text |
| [Fix User Permissions](https://github.com/endrift/vita-fix-permissions) | endrift | Repairs the file permissions of the memory card |
| [FTP for Vita](https://github.com/M-Essa11/FTP-for-Vita) | M-Essa11 | Quick Menu button that starts the FTP server |
| [GCToolKit](https://github.com/oestriot/GcToolKit) | oestriot | Backs up your own game cards |
| [HomeTidy](https://github.com/orenatobr/hometidy-vita) | orenatobr | Puts the bubbles of the home page in order |
| [Imago](https://github.com/SevyW/imago) | SevyW | Installs and manages custom themes |
| [iTLS-Enso](https://github.com/SKGleba/iTLS-Enso) | SKGleba | Adds TLS v1.2 to Enso enabled devices |
| [LinuxOnVita](https://github.com/devwithzachary/LinuxOnVita) | devwithzachary | Linux 6.12 with Alpine, started from an app. Beta |
| [LiveArea Designer](https://github.com/robin994/LiveAreaDesigner) | robin994 | Draws the LiveArea of your app and shows how it looks |
| [LumiVita](https://github.com/Shimakaze909/lumivita) | Shimakaze909 | The first version: presets, rhythm of the sound and equalizer |
| [LumiVita UI](https://github.com/Shimakaze909/lumivita) | Shimakaze909 | LEDs of the Vita with a touch interface: presets, rhythm of the sound, themes |
| [Moonlight](https://github.com/xyzz/vita-moonlight) | xyzz | PC games in streaming, from Sunshine |
| [Moonlight Tailscale](https://github.com/polarco/moonlight-tailscale-vita) | polarco | PC games from anywhere, through your private tunnel |
| [NeoVitaDB Downloader](https://github.com/robin994/NeoVitaDB-Downloader) | robin994 | The VitaDB catalogue, kept alive by the community |
| [nestfolder](https://github.com/emrhky/nestfolder) | emrhky | Folders inside folders on the LiveArea |
| [ONEMenu](https://github.com/ONElua/ONEMenu-for-PSVita) | ONElua | OneMenu for PSVita is a simple to use UI which separates the installed games and apps into categories. |
| [PIB Configuration Tool](https://github.com/SonicMastr/PIB-Configuration-Tool) | SonicMastr | OpenGL ES for homebrew (Pigs in a Blanket). Needs libshacccg.suprx. |
| [PKGj](https://github.com/blastrock/pkgj) | blastrock | PKG browser and installer |
| [PS Vita Recovery Menu](https://github.com/DrinkingSubset/PS-Vita-Recovery-Menu-Project) | DrinkingSubset | Repairs config.txt, database and storage, also at start with R |
| [PSP2 GameOS](https://github.com/shoui520/PSP2-GameOS) | shoui520 | A stripped system that leaves games more memory. For developers |
| [psp2wpp reload](https://github.com/Princess-of-Sleeping/psp2wpp-reload) | Princess of Sleeping | You can reload waveparam.txt while editing txt while editing txt |
| [PSV Cleaner](https://github.com/theheroGAC/PSV-Cleaner) | theheroGAC | Clears caches, crash dumps and what removed games left behind |
| [PSVita Alive Store](https://github.com/VegettoSan/PSVitaAlive) | VegettoSan | PSVita Alive: a store of homebrew for the Vita, on the console |
| [PSVSend](https://github.com/LinuxMint-User/PSVSend) | LinuxMint-User | Files over Wi-Fi with LocalSend on phone and PC |
| [Real Package Installer](https://github.com/LiEnby/real-package-installer) | Li | Installs PKG files copied to the memory card |
| [RepoHub](https://github.com/robDevs/RepoHub) | robDevs | Browses GitHub: users, projects and releases |
| [Return to Launcher](https://github.com/jimbob4000/Vita-Return-to-Launcher) | jimbob4000 | Reopens your launcher when a game closes |
| [Save Keeper](https://github.com/falkenhawk/vita-save-keeper) | falkenhawk | Saves on your Google Drive, with their history |
| [ShaRKBR33D](https://github.com/Rinnegatamante/ShaRKBR33D) | Rinnegatamante | Extracts libshacccg.suprx, needed by many ports and homebrew |
| [Speedtest](https://github.com/jajtic/vita-speedtest) | jajtic | Measures the speed of the Wi-Fi |
| [ssh-vita](https://github.com/ToastedFrog2/ssh-vita) | ToastedFrog2 | SSH server: a terminal of the Vita from your PC |
| [Syncthing](https://github.com/GeoffreyMetais/syncthing-vita) | GeoffreyMetais | Keeps folders equal to the ones of your other devices |
| [Tailvita MCP](https://github.com/liambsulliva/tailvita-mcp) | liambsulliva | The Vita on your Tailscale network, for vitacompanion |
| [TLS Fixer](https://github.com/devnoname120/vita_tls_fixer) | devnoname120 | TLS 1.2/1.3 for browser and system. It replaces iTLS and changes system modules. |
| [Trophies Fixer](https://github.com/Yoti/psv_trophfix) | Yoti | Repairs broken trophy data |
| [Tweaks Reborn](https://github.com/chazzarchibald-ops/vita-tweaks-plugins) | chazzarchibald-ops | Hidden options and plugin switches in Settings |
| [UMAO!](https://github.com/SilverCrow2323/AutoPlugin-Rt3) | sirpips [SPDW Factory Lab] | Starts what is on uma0 without swapping memories: Vita games, homebrew, PSP and PS1, with their bubbles |
| [VBackup](https://github.com/GrapheneCt/VBackup) | GrapheneCt | Backs up apps, games and saves |
| [Vita Auto Launcher](https://github.com/Fanatiikon/vita-auto-launcher) | Fanatiikon | Starts an app of your choice at boot and when a game closes |
| [Vita Storage Health](https://github.com/Holoflix/VitaStorageHealth) | Holoflix | Checks and measures the memory card |
| [Vita Turbo VPN](https://github.com/juanjsebgarcia/vita-turbo-vpn) | juanjsebgarcia | The app of Vita Turbo VPN. Not needed: the profile can also be chosen in Console > VPN |
| [vita-bootanim](https://github.com/SKGleba/VitaTools) | SKGleba | Original boot animation installer. You can also use Customize. |
| [VitaBootDiag](https://github.com/disp06/ps-rescue-app) | disp06 | Looks for the reason of a bad start: config, plugins, Enso |
| [VitaBright LUT Editor](https://github.com/devnoname120/vitabright-lut-editor) | devnoname120 | Edits the brightness table of VitaBright |
| [VitaCell](https://github.com/shadowmedicis/VitaCell) | shadowmedicis | Battery health, its history and a real duration test |
| [VitaCockpit](https://github.com/ghostmeson/vitacockpit) | ghostmeson | System dashboard and config.txt viewer |
| [VitaDbg](https://github.com/nas-t/VitaDbg) | nas-t | For who writes homebrew: debug an app on the Vita from VS Code or GDB |
| [VitaDeploy](https://github.com/SKGleba/VitaDeploy) | SKGleba | Firmware, formatting, downloads. SettingsDeploy uses it for the entries it puts in Settings |
| [VitaDoctor](https://github.com/theheroGAC/VitaDoctor) | theheroGAC | Tests the hardware: screen, buttons, touch, sound and more |
| [VitaDrive](https://github.com/v-man92-commits/VitaDrive) | v-man92-commits | The Vita as a USB drive or CD/DVD for the PC, from a disc image |
| [VitaForge](https://github.com/josephinoo/vitaForge) | josephinoo | Homebrew catalogue on the console |
| [VitaGrafix Configurator](https://github.com/Kirezar/VitaGrafixConfigurator) | Kirezar | Resolution and FPS options for VitaGrafix |
| [VITAident](https://github.com/joel16/VitaIdent) | joel16 | Model, firmware, battery and memories of the console in detail |
| [VitaJS](https://github.com/AlphaSystemsPL/PSVitaJS) | AlphaSystemsPL | Write Vita games in JavaScript |
| [vitals](https://github.com/nyirsh/vitals) | nyirsh | Modern secure connections (TLS 1.2 and 1.3) for browser, apps and games |
| [VitaNetView](https://github.com/radi7777/VitaNetView) | radi7777 | Small, fast web browser based on NetSurf: HTTPS, zoom and bookmarks, no JavaScript |
| [VitaShell](https://github.com/TheOfficialFloW/VitaShell) | TheFloW | VitaShell is an alternative replacement of the PS Vita's LiveArea. It offers you a file manager, package installer, built-in FTP and much more. |
| [VitaShell (Yoti)](https://github.com/RealYoti/VitaShell) | RealYoti | VitaShell is an alternative replacement of the PS Vita's LiveArea. It offers you a file manager, package installer, built-in FTP and much more. |
| [VitaShell Enhanced](https://github.com/Zushikina-kun/VitaShellEnhanced) | Zushikina-kun | VitaShell with a better QR reader. It installs beside the normal one |
| [VitaSSH](https://github.com/r3st1a/vitassh) | r3st1a | SSH terminal, with keyboard on screen |
| [VitaTuner Installer](https://github.com/WolffsRoom/VitaTuner) | WolffsRoom | Installs an overlay with frame rate, frame times and clock profiles |
| [VitaTweakBox](https://github.com/BMK-Studio/VitaTweakBox) | BMK-Studio | Many system tweaks in one app |
| [VitaUSBStream](https://github.com/BMK-Studio/VitaUSBStream) | BMK-Studio | The Vita's picture and sound over USB, turned on and off from the app |
| [VitDirStat](https://github.com/liambsulliva/vitdirstat) | liambsulliva | Shows what fills the memory, as a map |
| [Vitesin](https://github.com/isage/vitesin) | isage | Tests buttons, sticks, touch and motion |
| [ViViD](https://github.com/isage/vivid) | isage | The Vita as a DualShock for PC |
| [ViXEn Helper](https://github.com/isage/vixen-helper) | isage | Settings for the ViXEn plugin (Xbox controllers) |
| [VPK Direct](https://github.com/theheroGAC/Vita-VPKInstaller-Direct) | theheroGAC | Downloads and installs a VPK from a link |
| [Wolff's Store](https://github.com/WolffsRoom/WolffsStore) | WolffsRoom | The homebrew of Wolff's Room |
| [YAMT](https://github.com/SKGleba/yamt-vita) | SKGleba | Yet another (re)mount tool kernel plugin for PS Vita/PS TV (Requires Enso, compatible ONLY with firmware 3.60 and 3.65) |
