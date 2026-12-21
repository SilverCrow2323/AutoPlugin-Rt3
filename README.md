> **Current preview:** `v2.22.0-beta.1` introduces Vita Plugin Center. It is a prerelease and has not yet been validated on physical PS Vita / PlayStation TV hardware. Install the VPK from the [GitHub Releases](https://github.com/SilverCrow2323/Rt-AutoPlugin2/releases) page and back up your taiHEN configuration before testing.

# Autoplugin 2
Autoplugin for PS Vita and PlayStation TV.

## Supported plugins

These lists reflect active entries in the [bundled Vita catalog](AUTOPLUG2/plugins/plugins.lua) and [PSP/Adrenaline catalog](AUTOPLUG2/plugins/plugins_psp.lua). Names and author credits follow the catalogs; separate rows retain selectable variants. Names link to plugin documentation where the catalog provides a link.

The online-update catalogs are [Vita](plugins/plugins.lua) and [PSP/Adrenaline](plugins/plugins_psp.lua). Availability can differ with the installed app version and plugin updates. Being listed does not mean that a plugin works on every firmware or device, or that all plugins can be installed together. Check each plugin's requirements and the app's warnings before installing.

Dependencies such as ioPlus and kuio may be installed alongside a plugin; they are not separate entries in these lists. Files bundled in the resources directory but commented out or absent from the active catalogs are not advertised as supported plugins here. iTLS-Enso and Battery Fixer are separate VPK downloads (see Optional settings), not plugin entries.

### Vita Plugin Center — new catalogue additions

The current Vita hub groups plugins by purpose and supports category navigation with **L/R**, multi-selection with **□**, and batch actions with **START**. Boot tools (including AutoBoot and BootSound) appear under **BOOT**; in-game and system overlays (QuickMenu, reVita, PSVshell, VitaCheat, VitaShade, VitaFlux, PSP2XMB and related tools) appear under **OVERLAY MENU**.

Recent additions include CPU Tweaks, coldboot, VitaSaver, VitaShade 0.5.1, vita-memio 1.6.0, VitaCompanion 1.13, VitaStream 2.5, PSP2XMB 0.3.4, PadUnlock 1.0.2, Start Screen Music 1.1.5, UnityTweaks 1.0, VitaFlux 0.0.5 and Bluetooth Turbo 0.2.0 with optional AAC, aptX and LDAC modules.

Each plugin entry lists its required components and has an installation guide where available. Firmware support and hardware validation vary by project; a catalog entry is not a guarantee of compatibility with every Vita model or firmware.


### Vita kernel plugins

| Plugin | File(s) |
| --- | --- |
| [0syscall6 by SKGleba](https://raw.githubusercontent.com/SKGleba/0syscall6/master/README.md) | `0syscall6.skprx` |
| [8BitVita by Ibrahim778](https://raw.githubusercontent.com/Ibrahim778/8BitVita/master/README.md) | `8BitVita.skprx` |
| [Adrenaline by TheOfficialFloW (Fix double touch)](https://raw.githubusercontent.com/TheOfficialFloW/Adrenaline/master/readme.md) | `adrenaline_kernel.skprx` |
| [AnalogsEnhancer by Rinnegatamante/Yoti](https://raw.githubusercontent.com/Yoti/AnalogsEnhancer/master/README.md) | `AnalogsEnhancer.skprx` |
| [AnalogStickDisable by Hack-Usagi](https://raw.githubusercontent.com/Hack-Usagi/AnalogStickDisable/master/README.md) | `AnalogStickDisable.skprx` |
| [AnalogStickDisable Left Only by Hack-Usagi](https://raw.githubusercontent.com/Hack-Usagi/AnalogStickDisable/master/README.md) | `AnalogStickDisable_LeftOnly.skprx` |
| [AnalogStickDisable Left To Right by Yoti](https://raw.githubusercontent.com/Yoti/AnalogStickDisable/master/README.md) | `AnalogStickDisable_LeftToRight.skprx` |
| [AnalogStickDisable Right Only by Hack-Usagi](https://raw.githubusercontent.com/Hack-Usagi/AnalogStickDisable/master/README.md) | `AnalogStickDisable_RightOnly.skprx` |
| [AnalogStickDisable Right To Left by Yoti](https://raw.githubusercontent.com/Yoti/AnalogStickDisable/master/README.md) | `AnalogStickDisable_RightToLeft.skprx` |
| [AnalogStickDisable Swap Left To Right by Yoti](https://raw.githubusercontent.com/Yoti/AnalogStickDisable/master/README.md) | `AnalogStickDisable_SwapLeftAndRight.skprx` |
| [BetterTrackPlug by fmudanyali](https://raw.githubusercontent.com/fmudanyali/BetterTrackPlug/master/README.md) | `BetterTrackPlug.skprx` |
| [CapUnlocker by GrapheneCt](https://raw.githubusercontent.com/GrapheneCt/CapUnlocker/master/README.md) | `CapUnlocker.skprx` |
| [cidSpoofer by Li](https://silica.codes/Li/cidspoofer/raw/branch/master/README.md) | `cidSpoof.skprx` |
| [Cpu Affinity Changer by GrapheneCt](https://raw.githubusercontent.com/GrapheneCt/Affinity-Changer/master/README.md) | `CpuAffinityChanger.skprx` |
| [Custom Boot Splash by Princess of Sleeping](https://raw.githubusercontent.com/Princess-of-Sleeping/PSP2-CustomBootSplash/master/README.md) | `custom_boot_splash.skprx` |
| [ds34vita by MERLev](https://raw.githubusercontent.com/MERLev/ds34vita/master/README.md) | `ds34vita.skprx` |
| [ds3vita by xerpi](https://raw.githubusercontent.com/xerpi/ds3vita/hooks/README.md) | `ds3vita.skprx` |
| [ds4touch by MERLev](https://raw.githubusercontent.com/MERLev/ds4touch/master/README.md) | `ds4touch.skprx` |
| [ds4vita by xerpi](https://raw.githubusercontent.com/xerpi/ds4vita/master/README.md) | `ds4vita.skprx` |
| [DSMotion by OperationNT414C](https://raw.githubusercontent.com/OperationNT414C/DSMotion/master/README.md) | `dsmotion.skprx`, `dsmotion.suprx` |
| [Dumping addcont IDs by cuevavirus](https://raw.githubusercontent.com/cuevavirus/AddcontIDDumper/master/README.md) | `aciddumper.skprx` |
| [déjàvu: Vita SaveState Plugin by TheOfficialFloW](https://raw.githubusercontent.com/TheOfficialFloW/dejavu/master/README.md) | `dejavu.skprx` |
| [FdFix by TheOfficialFloW](https://raw.githubusercontent.com/TheOfficialFloW/FdFix/master/README.md) | `fd_fix.skprx` |
| [lolita444 by teakhanirons](https://raw.githubusercontent.com/teakhanirons/lolita500/master/README.md) | `lolita444.skprx` |
| [lolita500 by teakhanirons](https://raw.githubusercontent.com/teakhanirons/lolita500/master/README.md) | `lolita500.skprx` |
| [Magic Automatic Fake User Input by Rufis01](https://raw.githubusercontent.com/Rufis01/MAFU-I/refs/heads/master/README.MD) | `MAFUinput.skprx` |
| [MiniVitaTV by TheOfficialFloW](https://raw.githubusercontent.com/TheOfficialFloW/MiniVitaTV/master/README.md) | `minivitatv.skprx`, `ds3.skprx` |
| [Music Premium by cuevavirus](https://raw.githubusercontent.com/cuevavirus/MusicPremium/master/README.md) | `music_premium.skprx` |
| [NoAVLS by Li](https://silica.codes/Li/noavls/raw/branch/master/README.md) | `noavls.skprx` |
| [noled by reprep/falkenhawk](https://raw.githubusercontent.com/falkenhawk/noled/refs/heads/master/README.md) | `noled.skprx` |
| [NoNpDrm by TheOfficialFloW](https://raw.githubusercontent.com/TheOfficialFloW/NoNpDrm/master/readme.md) | `nonpdrm.skprx` |
| [NoNpDrm Unofficial by LMAN/SuleMareVientu](https://raw.githubusercontent.com/SuleMareVientu/NoNpDrm-LMAN/refs/heads/main/readme.md) | `nonpdrm_un.skprx` |
| [NoPowerLimits by Electry](https://raw.githubusercontent.com/Electry/NoPowerLimitsVita/master/README.md) | `NoPowerLimits.skprx` |
| [NoPsmDrm by frangarcj](https://raw.githubusercontent.com/frangarcj/NoPsmDrm/master/README.md) | `nopsmdrm.skprx` |
| [NoPspEmuDrm by Li](https://raw.githubusercontent.com/LiEnby/NoPspEmuDrm/main/README.md) | `NoPspEmuDrm_kern.skprx`, `NoPspEmuDrm_user.suprx` |
| [NoPspEmuDrm Mod ARK-V](https://raw.githubusercontent.com/PSP-Arkfive/NoPspEmuDrmArkMod/refs/heads/main/README.md) | `NoPspEmuDrm_kern_mod.skprx`, `NoPspEmuDrm_user_mod.suprx` |
| [nosleep by NamelessGhoul0](https://raw.githubusercontent.com/NamelessGhoul0/nosleep/master/README.md) | `nosleep.skprx` |
| [PocketStationUnlocker by Li](https://raw.githubusercontent.com/psv-plugins-archive/PocketstationUnlocker/refs/heads/master/README.md) | `pocketstationunlocker.skprx` |
| [PSOneScrot by cuevavirus](https://raw.githubusercontent.com/psv-plugins-archive/psonescrot/refs/heads/master/README.md) | `psonescrot.skprx` |
| [PSVshell by Electry](https://raw.githubusercontent.com/Electry/PSVshell/master/README.md) | `PSVshell.skprx` |
| [PSVshell by RaanGi](https://raw.githubusercontent.com/RaanGi/PSVshell/refs/heads/master/README.md) | `PSVshell_mod.skprx` |
| [PSVshellPlus by GrapheneCt](https://raw.githubusercontent.com/GrapheneCt/PSVshellPlus/main/README.md) | `PSVshellPlus_Kernel.skprx`, `PSVshellPlus_Shell.suprx` |
| [reF00D by FAPS Team](https://raw.githubusercontent.com/dots-tb/reF00D/master/README.md) | `reF00D.skprx` |
| [Repatch by dots-tb](https://raw.githubusercontent.com/dots-tb/rePatch-reDux0/master/README.md) | `repatch.skprx` |
| [Repatch by dots-tb](https://raw.githubusercontent.com/dots-tb/rePatch-reDux0/master/README.md) | `repatch_4.skprx` |
| [Repatch reLoaded by SonicMastr](https://raw.githubusercontent.com/SonicMastr/rePatch-reLoaded/master/README.md) | `repatch_ex.skprx` |
| [reVita by MERLev](https://raw.githubusercontent.com/MERLev/reVita/master/README.md) | `reVita.skprx`, `ioplus.skprx` |
| [Sharpscale by cuevavirus](https://raw.githubusercontent.com/psv-plugins-archive/sharpscale/refs/heads/master/README.md) | `sharpscale.skprx` |
| [Staybrightby cuevavirus](https://raw.githubusercontent.com/psv-plugins-archive/staybright/refs/heads/master/README.md) | `staybright.skprx` |
| [StorageMgr by CelesteBlue & Yoti (SD2VITA)](https://raw.githubusercontent.com/RealYoti/StorageMgr/master/README.md) | `storagemgr.skprx` |
| [tvikey by isage](https://raw.githubusercontent.com/isage/tvikey/master/README.md) | `tvikey.skprx` |
| [udcd_uvc by xerpi](https://raw.githubusercontent.com/xerpi/vita-udcd-uvc/master/README.md) | `udcd_uvc.skprx` |
| [udcd_uvc LCD by xerpi](https://raw.githubusercontent.com/xerpi/vita-udcd-uvc/master/README.md) | `udcd_uvc_lcd_off.skprx` |
| [udcd_uvc OLED by xerpi](https://raw.githubusercontent.com/xerpi/vita-udcd-uvc/master/README.md) | `udcd_uvc_oled_off.skprx` |
| [usbmc by yifanlu](https://raw.githubusercontent.com/yifanlu/usbmc/master/README.md) | `usbmc.skprx` |
| [usbmc Mod by DevDavisNunez](https://raw.githubusercontent.com/yifanlu/usbmc/master/README.md) | `usbmcm.skprx` |
| [VideoDebug by Li](https://silica.codes/Li/videodebug/raw/branch/master/README.md) | `videoDebug.skprx` |
| [viimote by xerpi](https://raw.githubusercontent.com/xerpi/viimote/master/README.md) | `viimote.skprx` |
| [vita-turbo-wifi by juanjsebgarcia](https://raw.githubusercontent.com/juanjsebgarcia/vita-turbo-wifi/main/README.md) | `wifiturbo_kernel.skprx`, `wifiturbo.suprx`, `wifiturbo_settings.suprx` |
| [Vitabright by devnoname120](https://raw.githubusercontent.com/devnoname120/vitabright/master/README.md) | `vitabright.skprx` |
| [VitaBtFix by gabew100](https://raw.githubusercontent.com/gabew100/VitaBtFix/refs/heads/main/README.md) | `vitabtfix.skprx` |
| [Vitacheat by FinalCheat](https://raw.githubusercontent.com/r0ah/vitacheat/master/README.md) | `vitacheat.skprx` |
| [Vitacheat by FinalCheat](https://raw.githubusercontent.com/r0ah/vitacheat/master/README.md) | `vitacheat360.skprx` |
| [VitaControl by Hydr8gon](https://raw.githubusercontent.com/Hydr8gon/VitaControl/master/README.md) | `vitacontrol.skprx` |
| [VitaKeyboard by MarkOfTheLand](https://raw.githubusercontent.com/mswlandi/vitakeyboard/master/README.md) | `hidkeyboard.skprx` |
| [VitaPad by carlelieser](https://raw.githubusercontent.com/carlelieser/vitapad/main/README.md) | `vitapad.skprx` |
| [VitaPresence by Electry](https://raw.githubusercontent.com/Electry/VitaPresence/refs/heads/master/README.md) | `VitaPresence.skprx` |
| [vitastick by xerpi](https://raw.githubusercontent.com/xerpi/vitastick/master/README.md) | `vitastick.skprx` |
| [ViXEn by isage](https://raw.githubusercontent.com/isage/vixen/master/README.md) | `vixen.skprx` |
| [VolLightbarCtrlWithDS4 by CallmeBK](https://raw.githubusercontent.com/CallmeBK/VolLightbarCtrlWithDS4/master/README.md) | `VolLightbarCtrlWithDS4.skprx` |
| [vshPatch by Li](https://raw.githubusercontent.com/LiEnby/vshPatch/master/README.md) | `vshPatch.skprx` |
| [X1Vita by Ibrahim778](https://raw.githubusercontent.com/Ibrahim778/X1Vita/master/README.md) | `X1Vita.skprx` |

### Vita shell plugins

| Plugin | File(s) |
| --- | --- |
| [(QuickMenuReborn) by Ibrahim778](https://raw.githubusercontent.com/Ibrahim778/QuickMenuReborn/vdsuite/README.md) | `QuickMenuReborn.suprx` |
| [(QuickMenuReborn) DolceWiFi by Ibrahim778](https://raw.githubusercontent.com/Ibrahim778/DolceWiFi/master/README.md) | `QuickMenuReborn.suprx` |
| [(QuickMenuReborn) QuickLauncher by Ibrahim778](https://raw.githubusercontent.com/Ibrahim778/QuickLauncher/master/README.md) | `QuickMenuReborn.suprx` |
| [(QuickMenuReborn) vitaQmBluetooth by Robpol86](https://raw.githubusercontent.com/Robpol86/vitaQmBluetooth/master/README.md) | `QuickMenuReborn.suprx`, `vitaQmBluetooth.skprx` |
| [Custom Warning by TheOfficialFloW (VitaTweaks)](https://raw.githubusercontent.com/TheOfficialFloW/VitaTweaks/master/README.md) | `custom_warning.suprx` |
| [DolcePolce by Li](https://silica.codes/Li/dolcepolce/raw/branch/master/README.md) | `DolcePolce.suprx` |
| [Download Enabler by TheOfficialFloW (VitaTweaks)](https://raw.githubusercontent.com/TheOfficialFloW/VitaTweaks/master/README.md) | `download_enabler.suprx` |
| [dt2s-vita by joel16](https://raw.githubusercontent.com/joel16/dt2s-vita/main/README.md) | `dt2s_statusbar.suprx` |
| [ftpeverywhere by teakhanirons](https://raw.githubusercontent.com/teakhanirons/ftpeverywhere/master/README.md) | `ftpeverywhere.suprx` |
| [LiveArea NoLimits by devnoname120](https://raw.githubusercontent.com/devnoname120/livearea_nolimits/master/README.md) | `livearea_nolimits.suprx` |
| [LowMemMode by GrapheneCt](https://raw.githubusercontent.com/GrapheneCt/LowMemMode/master/README.md) | `LowMemMode.suprx` |
| [NoLockScreen by TheOfficialFloW (VitaTweaks)](https://raw.githubusercontent.com/TheOfficialFloW/VitaTweaks/master/README.md) | `nolockscreen.suprx` |
| [NoSharedFb by GrapheneCt](https://raw.githubusercontent.com/GrapheneCt/NoSharedFb/master/README.md) | `NoSharedFb.suprx` |
| [NoTrophyMsg by TheOfficialFloW (VitaTweaks)](https://raw.githubusercontent.com/TheOfficialFloW/VitaTweaks/master/README.md) | `notrophymsg.suprx` |
| [NoTrpDrm by Rinnegatamante](https://raw.githubusercontent.com/Rinnegatamante/NoTrpDrm/master/README.md) | `NoTrpDrm.suprx` |
| [PasteUnlock by GrapheneCt](https://raw.githubusercontent.com/GrapheneCt/PasteUnlock/main/README.md) | `PasteUnlock.suprx` |
| [pngshot by xyzz](https://raw.githubusercontent.com/xyzz/pngshot/master/README.md) | `pngshot.suprx` |
| [psp2wpp by Princess of Sleeping](https://raw.githubusercontent.com/Princess-of-Sleeping/psp2wpp/master/README.md) | `psp2wpp.suprx`, `ux0:data/waveparams/` |
| [QAscreenshot by GrapheneCt](https://raw.githubusercontent.com/GrapheneCt/QAscreenshot/master/README.md) | `QAscreenshot.suprx` |
| [Quick Menu Plus by GrayJack (Original by cuevavirus)](https://raw.githubusercontent.com/VitaArchive/QuickMenuPlus/refs/heads/main/README.md) | `quickmenuplus.suprx` |
| [Quietshot by cuevavirus](https://raw.githubusercontent.com/cuevavirus/Quietshot/master/README.md) | `quietshot.suprx`, `quietshot.suprx` |
| [reSkype by Li](https://silica.codes/Li/reskype/raw/branch/master/README.md) | `reSkype.suprx` |
| [Shellbat by nowrep](https://raw.githubusercontent.com/nowrep/vita-shellbat/master/README.md) | `shellbat.suprx` |
| [Shellbat Mod by devnoname120](https://raw.githubusercontent.com/nowrep/vita-shellbat/master/README.md) | `shellbat_mod.suprx` |
| [Shellsecbat by OperationNT414C](https://raw.githubusercontent.com/OperationNT414C/ShellSecBat/master/README.md) | `shellsecbat.suprx` |
| [TransparentImpose by GrapheneCt](https://raw.githubusercontent.com/GrapheneCt/TransparentImpose/master/README.md) | `TrImpose.suprx` |
| [TrophyShot by FMudanyali](https://raw.githubusercontent.com/FMudanyali/TrophyShot/master/README.md) | `TrophyShot.suprx` |
| [USBDisable by Ibrahim778](https://raw.githubusercontent.com/Ibrahim778/USBDisable/master/README.md) | `USBDisable.suprx` |
| [Vflux by Applelo](https://raw.githubusercontent.com/Applelo/vFlux/master/README.md) | `vflux.suprx` |
| [Vitacompanion by devnoname120](https://raw.githubusercontent.com/devnoname120/vitacompanion/master/README.md) | `vitacompanion.suprx`, `vitacompanion_kernel.skprx` |
| [volume_profile by cuevavirus](https://raw.githubusercontent.com/cuevavirus/jav/master/README.md) | `jav.suprx` |

### Vita application and title-specific plugins

| Plugin | File(s) |
| --- | --- |
| [Adrenaline usb enabler by isage](https://raw.githubusercontent.com/isage/adrenaline_usb_enabler/master/README.md) | `adrenaline_usb_enabler.suprx` |
| [Alien Shooter DLC unlocker by isage](https://raw.githubusercontent.com/isage/alienhook/master/README.md) | `alienhook.suprx` |
| [FreePSM by Li](https://silica.codes/Li/freepsm/raw/branch/master/README.md) | `FreePSM.suprx` |
| [Gravity Rush 544p by junminlee2004](https://raw.githubusercontent.com/junminlee2004/GR544P/refs/heads/main/README.md) | `GR544P.suprx` |
| [HonRipper by GrapheneCt](https://raw.githubusercontent.com/GrapheneCt/HonRipper/master/README.md) | `HonRipper.suprx` |
| [LiveSky by Li](https://silica.codes/Li/LiveSky/raw/branch/main/README.md) | `LiveSky.suprx` |
| [PSV-VSH MENU by joel16](https://raw.githubusercontent.com/joel16/PSV-VSH-Menu/master/README.md) | `vsh.suprx`, `kuio.skprx` |
| [ReHomeArcade by technicaljicama](https://raw.githubusercontent.com/technicaljicama/ReHomeArcade/refs/heads/main/README.md) | `ReHomeArcade.suprx` |
| [remaPSV by MERLev](https://raw.githubusercontent.com/MERLev/remaPSV2/master/README.md) | `remaPSV2.suprx`, `ioplus.skprx` |
| [reScreeny by dots_tb](https://raw.githubusercontent.com/dots-tb/reScreeny/master/README.md) | `reScreeny.suprx` |
| [restorepsmdev by Li](https://silica.codes/Li/restorepsmdev/raw/branch/main/README.md) | `restorepsmdev.suprx`, `restorepsmdev.suprx` |
| [ScoreHax by Li](https://raw.githubusercontent.com/KuromeSan/ScoreHax/master/README.md) | `ScoreHax.suprx` |
| [Sysident by Princess of Sleeping](https://raw.githubusercontent.com/Princess-of-Sleeping/sysident/refs/heads/master/README.md) | `sysident.suprx`, `sysident.suprx` |
| [TropHAX by Li](https://silica.codes/Li/trophax/raw/branch/master/README.md) | `trophax2.0.suprx` |
| [VGi by Electry](https://raw.githubusercontent.com/Electry/VGi/master/README.md) | `VGi.suprx` |
| [vita-macspoofer by Freakler](https://raw.githubusercontent.com/Freakler/vita-macspoofer/master/README.md) | `macspoofer.suprx`, `macspoofer.suprx` |
| [Vita-Nearest-Neighbour by MuxaJlbl4](https://raw.githubusercontent.com/MuxaJlbl4/Vita-Nearest-Neighbour/main/README.md) | `VitaNearestNeighbour.suprx` |
| [vita-ps4linkcontrols by nowrep](https://raw.githubusercontent.com/nowrep/vita-ps4linkcontrols/master/README.md) | `ps4linkcontrols.suprx` |
| [Vita3g-disable by VictorGamer072YT](https://raw.githubusercontent.com/VictorGamer072YT/vita3g-disable/main/README.md) | `vita3g-disable.suprx` |
| [VitaGrafix by Electry](https://raw.githubusercontent.com/Electry/VitaGrafix/master/README.md) | `VitaGrafix.suprx`, `ioplus.skprx` |
| [Volume Control Pack by GrapheneCt](https://raw.githubusercontent.com/GrapheneCt/Volume-Control-Pack/master/README.md) | `ModalVol.suprx` |

### Changelog 2.20 ###
## New Plugins
- **vita-turbo-wifi** by juanjsebgarcia (v0.7.0) — kernel + main + NPXS10015 settings
- **LiveArea NoLimits** by devnoname120 (v2.1.0) — raises LiveArea limits (50 pages, 500 top-level icons, 4000 apps)

## Fixes
- **Multi-section plugins**: install/uninstall support for plugins with 3 paths (path/path2/path3) and for plugins that reuse path2 in a third section
- **ioplus dependency**: uninstalling ioplus shows dependents and asks to remove them; uninstalling a dependent keeps ioplus if another plugin still needs it
- **NoPspEmuDrm mutual exclusion**: fixed incorrect path (`mod_NoPspEmuDrm_user_mod.suprx` → `NoPspEmuDrm_user_mod.suprx`); uninstalling one version removes the other
- **README**: no longer loads automatically on plugin info; press Triangle to show it
- **Atomic config write**: `tai.sync()` writes to a temp file, verifies, then replaces (prevents corrupted config.txt on power loss)
- **tai.repair**: converted from recursive to loop (same result, safer on large configs)

## Improvements
- **Autoboot**: "Current:" label now uses language string (`AUTOBOOT_CURRENT`)
- **README indicator**: triangle button shows "Show README" (translated in all langs)

### Changelog 2.19 ###
## Version Updates
- **NoNpDrm Unofficial**: `v1.4` → `v1.5` — now credited to **SuleMareVientu** (current maintainer of the fork).
- **noled**: `v1.1` → `v2.2` — now credited to **falkenhawk** (current maintainer of the fork)..
- **vixen**: `v1.5` → **`v2.0`** (major update).
- **Vitacompanion**: `v1.00` → `v1.06` — now includes a **second file** (`vitacompanion_kernel.skprx`), adding kernel-level support.
- **USBDisable**: `v3.02` → `v3.03`.
- **ioplus.skprx** (shared file, a dependency for several plugins): standardized on the **FAPS Team / CelesteBlue** version (ioPlus 0.1)

## Fixes
- **VPKs**: fixed a bug in the downloads section that prevented `.vpk` files from downloading correctly.

### Changelog 2.18 ###
- Search plugin option for TheHeroGAC
- Updated NoPspEmuDrm mod for ARK-V (Acid_Snake)
- Added GR544P plugin by junminlee2004 (Miscellaneous plugins section)

### Changelog 2.17 ###
- Added ARK-4's ef2uma and ef2xmc plugins.
- Updated Quick Menu Plus v3.0.0 plugin by GrayJack (Original by Cuevavirus).

### Changelog 2.16 ###
- Fixed error Portuguese language

### Changelog 2.15 ###
- Default pvf font for Polish.
- Added PSVshell mod by RaanGi.
- Added NoPspEmuDrm mod by Kethen.

### Changelog 2.14 ###
- Removed IOStaging plugin by bythos14.

### Changelog 2.13 ###
- FIX LittleBigPlanet cartridge detection.

### Changelog 2.12 ###
- Update Allefresher to v1.0.1 (custom servers for lbp)

### Changelog 2.11 ###
- Added Miscellaneous plugins section, available High-Def enhancer, DLC enabler & LBP server access plugins 

### Changelog 2.10 ###
- Fixed error when you do not have the games installed: Persona 4 Golden, Catherine and Alien Shooter

### Changelog 2.09 ###
- Fix Vitacheat plugins for 3.65/3.60
- Added Iostaging, vitapad and alienhook plugins
- Section HD patches and DLC Unlocker: Here you will find the HD plugins for persona 4 golden and catherine. Also the Alien Shooter DLC Unlocker plugin.
- Section Customize plugins: Here you can customize some plugins that you have installed: Autoboot, Custom Warning, Custom Boot Splash, Quickmenu Plus, Trimpose

### Changelog 2.08 ###
- Re-Added plugins updates for autoplugin II v2.00+
-  Fix plugins updates with the Catherine: Full Body HD, Persona 4 Golden HD and Vita Nearest Neighbour.

### Changelog 2.07 ###
- Fixed error when installing the Quicklauncher plugin

### Changelog 2.06 ###
- Added pspdoc plugin by qwikrazor87
- Removed MikuAR v1.0 plugin by Avellea

### Changelog 2.05 ###
- Fixed bug with online download of plugins for psp
- Added tvikey by Isagi
- Added adrenaline_usb_enabler by Isagi
- Added NoPspEmuDrm by LiEnby
- Added psp_gta_trophies by Freakler

### Changelog 2.04 ###
- Re-Added Vita Nearest Neighbour plugin by MuxaJlbl4
- Added MikuAR v1.0 plugin by Avellea
- Updated Vixen v1.4 plugin by isage

### Changelog 2.03 ###
- Added support for QuickmenuReborn addons
- Added Dolcewifi plugin (PSVita TV)
- Updated QuickLauncher plugin 
- Updated VolLightbarCtrlWithDS4 plugin 

### Changelog 2.02 ###
- Added npdrm free mod and nploader mod (psp plugins)-
- Updated vixen and psp2wpp plugins

### Changelog 2.01 ###
- Goodbye snow (only at late december)

### Changelog 2.00 ###
- Now the installed plugins will display their installed version, for older plugin versions will be displayed as unknown.
- Automatic plugins updates will happen only if the newest Autoplugin2 version is installed.
- Sharkf00 replaced by ShaRKBR33D.
- Added ONEMenu for psvita in the download section.

### Changelog 1.29 ###
- Fixed error when updating languages.
- Added korean language support.

### Changelog 1.28 ###
- Multiselection for bundle plugin installation has been disabled. 
- When installing a plugin, the corresponding readme file will be shown if it has one at github. 
- Autoplugin2 will download plugin updates (if nedeed) when the app is started.
- Download section works again.

### Changelog 1.27 ###
- Added PSVshellPlus v1.2 by GrapheneCt
- Fixed Revita v1.08 by MERLev

### Changelog 1.26 ###
- Added QuickLauncher v1.3 (QuickMenuReborn) by Ibrahim778
- Added CapUnlocker v1.4 by GrapheneCt
- Added PasteUnlock v1.0 by GrapheneCt
- Added Repatch reLoaded v1.2 Hotfix by SonicMastr
- Updated VitaBright v2.0 by devnoname120

### Changelog 1.25 ###
- Delete ds5vita.skprx
- Another useless system update

### Changelog 1.24 ###
- Added option "Downloads"
- Added ReSavedata plugin by Princess of Sleeping v1.0
- Added option to install Yamt vpk (Downloads option)
- Removed Lolicon plugin

### Changelog 1.23 ###
- Added option to configure Vita Nearest Neighbour plugin by gameid or in section ALL
- Updated Music Premium plugin to v1.06 
- Turbopad plugin got replaced by Turbopad mod by yoti
- Updated Ref00d plugin to v1.1
- Added Fruitpeel plugin
- Warning message on how to boot the psvita disabling all plugins just in case
- Added option to download tsv files for pkgj

### Changelog 1.22 ###
- Added option to install sharkF00d.
- Added Kubridge plugin for TheOfficialFloW
- Fixed bug that will close the app after changing mount points for sd2vita and pressing triangle.

### Changelog 1.21 ###
- Fixed error when downloading plugins and languages updates

### Changelog 1.20 ###
- Added option in Extras section: Install Vitashell
- Some plugins corrections thanks to Yoti

### Changelog 1.19 ###
- [Fix] Only some inner corrections
- Support for http.download (without ITLs enso)

### Changelog 1.18 ###
- Update VitaBright v1.1 and vitabright-lut-editor-1.1.vpk
- [Fix] Plugins duplicates in Plugins Manager (PSP)

### Changelog 1.17 ###
- Added support to show pics of selected plugin function (will be uploaded eventually)
- Update DoubleTap2Sleep by Joel v1.1
- Added reVita plugin for MERLEV v1.07
- Added ds34vita plugin for MERLEV v1.0.1

### Changelog 1.16 ###
- Added new option at Extras for Autoboot plugin
- Added support to show pics of selected plugin function (will be uploaded eventually)
- Added HonRipper by GrapheneCt v1.0
- Added DoubleTap2Sleep by Joel v1.0

### Changelog 1.15 ###
- Added FdFix by TheOfficialFloW v1.0 (Required for GTA3)
- Added PVF Font as option to change font
- Fix Sharpscale Config Crash (so hope)

### Changelog 1.14 ###
- Added Catherine Full Body HD 1280x720 (Vita Plugins).

### Changelog 1.13 ###
- If you don't want to have background music, delete bg.mp3 file from ux0: data/autoplugin2/bg
- Background music controls: Right analog up/down for volume up/down and left/right for stop/play
- Update ds4touch by MERLev v1.1.3
- Update GE Patch plugin by TheOfficialFloW v0.2

### Changelog 1.12 ###
- Add Background Music (put your bg.mp3 in ux0:data/Autoplugin2/bg/bg.mp3)
- Add VolLightbarCtrlWithDS4 by CallmeBK v1.1
- Add LCD Colour Space Changer by cuevavirus 1.1.0
- Update ds4touch by MERLev v1.1.2
- Update TrophyShot v1.1.1 by FMudanyali
- Update GE Patch plugin by TheOfficialFloW v0.19

# Small note for bg.mp3
Size must be less than 20MB

### Changelog 1.11 ###
- Update GE Patch plugin by TheOfficialFloW v0.18.1
- Update GTA Native Resolution Patch by TheOfficialFloW v0.3
- Update BetterTrackPlug by fmudanyali v1.0.3.1
- Update udcd_uvc by xerpi v1.7
- Update ds4touch by MERLev v1.1.1
- Add new function PSP Plugin Manager

### Changelog 1.10 ###
- Added Ge patch plugin from TheOfficialFloW in PSP plugins for Adrenaline section
- Added plugins from CBPS: QuickMenu Plus
- Update Sysident v1.1
- Added ds4touch from MERLev
- Added the new option Configuration for QuicMenu Plus to Extras section

### Changelog 1.09 ###
- Fix Updater Plugins Online
- Added missing plugin CoreUnlocker80000H by GrapheneCt

### Changelog 1.08 ###
- Added MiniVitaTV by TheOfficialFloW beta 0.4
- Added more plugins from CBPS: EmergencyMount, MAFUinput, TrophyShot, BootSound, ScoreHax, Sysident, DePlayEnabler.
- Added Persona 4 Golden HD plugin (Vita Plugins).
- Fix VitaGrafix PatchList.

### Changelog 1.07 ###
- Minnor fix sharpscale install.

### Changelog 1.06 ###
- Lib tai updated.
- Reimplemented the new tai library in all parts of the application.
- Re-implemented plugin manager.
- Added support to update plugins of PSP.
- Now the plugins will be installed in ur0 only.
- If you have a config.txt in some other partition, this will be unified with ur0.
- If you have a config.txt with any fault, such as an error of lowercase and capital letters or lack of parts of the system or absence of it, it will be repaired / written.

### Changelog 1.03 ###
+ Added support to install extra applications that require some plugins<br>

### Changelog 1.02 ###
- Fix missing string in Chinese and Turkish Systems<br>
- Update Russian by Yoti<br>
- Update Italian by TheHeroGAC<br>
- Update Chinese by yexun1995<br>

### Changelog 1.01 ###
- Chinese font download path error fixed<br>
- New option to switch between custom fonts<br>
- Fix missing config.txt for pkgj (no folder found) and removed line for PSM Games<br>
- New Languages:<br>
  Yoti/Aleksandr112 for translation in Russian<br>
  Chronoss09 for translation in French<br>
  Schn1ek3 for translation in German<br>
- Update Spanish by gvaldebenit<br>
- Update English by Gadgetoid<br>

# Credits:
 Thank you
- Team OneLua

	*([BaltazaR4](https://twitter.com/baltazarregala4)).*<br>
	*([HAM](https://twitter.com/holdandmodify)).*<br>
	*([Dev Devis](https://twitter.com/DevDavisNunez)).*<br>
	*([gdljjrod](https://twitter.com/gdljjrod)).*<br>
	*RG<br>

- HAM for new resources
- TheFloW
- yifanlu
- qwikrazor87
- CelesteBlue
- FAPS Team
- devnoname120
- bamhm182
- nowrep
- frangarcj
- xyzz
- xerpi
- Rinnegatamante
- Applelo
- joel16
- dots-tb
- Princess of sleeping
- Hack-Usagi
- Li
- OperationNT414C
- Electry
- SKGleba
- chronoss09
- Yoti
- teakhanirons
- MERLev
# Testers:
- *([NanospeedGamer](https://twitter.com/NanospeedGamer)).*<br>
- *([HAM](https://twitter.com/holdandmodify)).*<br>
- *([BaltazaR4](https://twitter.com/baltazarregala4)).*<br>
# Translators:
- HAM/NanospeedGamer/gvaldebenit for translation in Spanish
- Kouchan for translation in Japanese
- yexun1995 for translation in Chinese
- theheroGAC for translation in Italian
- Chronoss09 for translation in French
- Schn1ek3 for translation in German
- allanaln2009 for translation in Portuguese (PT-BR)
- DDinghoya for translation in Korean

## Donation ##
In case you want to support the work of the team on the vita, you can always donate for some coffee. Any amount is highly appreciated:

[![Donate](https://www.paypalobjects.com/en_US/i/btn/btn_donateCC_LG.gif)](https://ko-fi.com/R6R6XDBE)

## New Brewology integrations (online catalog)

The online Vita catalog adds these verified releases. The app downloads their assets from the upstream release or Brewology when the user checks for online plugins; the files are not copied into the bundled catalog until that update is run.

| Plugin | Version | Install layout | Notes |
| --- | --- | --- | --- |
| [CPU Tweaks](https://github.com/devnoname120/vita_cpu_tweaks) | 2.0.1 | `*KERNEL` `cpu_tweaks.skprx` | Includes a conservative `cpu_tweaks.ini` profile set to `enable = once` for the first boot. Firmware 3.60–3.74. |
| [coldboot](https://github.com/gcmilanez/vita-coldboot) | 1.0.0 | `*KERNEL` `coldboot_reset.skprx` | Performs one reset after a full power-on on systems affected by cold-start instability. |
| [VitaSaver](https://github.com/Tobic-99/vitasaver) | 1.0 | `*KERNEL` `vitasaver.skprx` | Idle LiveArea screensaver; it consumes input while active. |
| [vita-memio](https://github.com/Osaul4ik/vita-memio) | 1.6.0 | `*KERNEL` `vitamemio_kernel.skprx`; `*NPXS10015` `vitamemio.suprx`; `vitamemio_hud.skprx` | Install all three files together. Back up storage first. **Do not use with Vita Turbo Storage.** |
| [VitaShade](https://github.com/ToastedFrog2/VitaShade) | 0.4.2 | `*KERNEL` `VitaShade.skprx`; `*main` `VitaShadeAudio.suprx` | Quick-settings panel for handheld Vita systems; not intended for PS TV. |

FTP Everywhere is already present in the existing catalog and is not duplicated. vita-memio is blocked at install time if Turbo Storage is detected.

### Additional first-pass imports from Brewology

| Plugin | Version | Layout / special handling |
| --- | --- | --- |
| vitastream | 2.5 | `*KERNEL`; conflicts with VitaCam / other USB video-streaming modules. |
| psp2xmb | 0.3.4 | `*main` plus its data ZIP extracted to `ux0:`. |
| vitaflux | 0.0.5 | `*KERNEL`, `*NPXS10015`, plus `vitaflux.suprx` copied into QuickMenuReborn; requires QMR 2.5+ and conflicts with VitaBright colour filters. |
| Ratchet & Clank Collection Vita Patches | 1.3.0 | `*ALL`; plugin checks supported game title IDs. |
| PadUnlock | 1.0.2 | `*KERNEL`. |
| Start Screen Music | 1.1.5 | `*main`. |
| UnityTweaks | 1.0 | `*ALL`. |
| Project Diva F2nd 60FPS | 1.0.0 | `*ALL`; game-specific patch. |
| Bluetooth Turbo | 0.2.0 | `*KERNEL` + notification module in `*main` + separate Settings module in `*NPXS10015`; optional AAC/aptX/LDAC add-ons are not installed. With YAMT, keep its line last in `*NPXS10015`. |
| DMR | 1.00 | `*KERNEL`. |
| VitaCam | 0.1.0 | `*KERNEL` + `*main`; mutually exclusive with VitaStream. |
| VitaDock++ PS Fix | 1.5.2 | `*KERNEL`; intended for the Raspberry Pi 5 dock setup. |
| RePad | 1.0 | `*KERNEL`. |
| LiveArea No Confirmation | 1.1.0 | `*main`; skips the close-app confirmation when launching another app. |
| LiveArea NoLimits | 2.1.0 | `*main`; validates SceShell patch sites and expands LiveArea library limits on supported builds. |
| NoLockScreen | 1.0.0 | `*main`; bypasses lock screen at boot and after standby. |
| vitaQmBluetooth | 1.0.0 | `*KERNEL` + two QuickMenuReborn folder companions; requires an existing QuickMenuReborn installation. |
| Turbo Storage | 0.4.0 | `*KERNEL`, `*main`, `*NPXS10015`, optional QuickMenuReborn module; mutually exclusive with vita-memio. |
| ComboPeel | 1.1 | `*KERNEL` plus optional companion VPK. |

Existing online entries updated: VitaCompanion 1.06 → 1.13 and Wi-Fi Turbo 0.7.0 → 0.7.2. Wi-Fi Turbo's QuickMenuReborn module is now refreshed when that plugin is updated.

VPK-only entries (for example Accessory Mount Plugin) are deliberately not inserted into the taiHEN plugin list. They belong in a separate homebrew-app catalogue so the app does not mistake a VPK for a loadable SKPRX/SUPRX.

### Further Brewology page 2 imports

| Plugin | Version | Layout / special handling |
| --- | --- | --- |
| Quick Menu Minus | 1.0.0 | `*main`; installer blocks it when Quick Menu Plus or QuickMenuReborn is active. |
| Screenshot NoShard | 1.2.0 | `*NPXS10036` (Photos app). |
| randomize-mac | 0.1 | `*KERNEL`; changes MAC on every boot and may affect Wi-Fi/router rules. |
| Vita2TV USB Fix | 0.1.0 | `*KERNEL`; experimental USB streaming fix. |
| ds4vita Japanese Layout Edition | 1.0 | `*KERNEL`; replaces the standard `ds4vita.skprx` build. |
| uac-pstv | 1.4 | `*KERNEL`; restricted to PlayStation TV hardware. |
| psvita-usb-audio-midi | 0.2 | `*KERNEL`; USB MIDI/audio gadget. |
| PasteUnlockFix | h-encore1 | `*main`; h-encore-specific clipboard popup fix. |
| ps-vita-mqtt | 0.1.3 | `*main`; requires a manually created MQTT config and uses plain HTTP without TLS. |
| pngshot-ssu | 1.0.0 | `*main` + `*NPXS10004`; external screenshot uploads use plain HTTP. |
| Vita MP4 Recorder | 0.5 | `*KERNEL` + `*main`. |
| GR544P | 4.0 | `*ALL`; Gravity Rush-specific patch. |
| novsync | 1.0 | `*ALL`; per-game VSync disable. |

reVita was updated to the Extended 1.1 fork, including `reVitaMotion.suprx` under `*main` and its ioplus dependency.

### Adrenaline / PSP plugin imports

- Adrenaline Disc Swap 0.2.0 (`adrenaline_disc_swap.prx`, `game.txt`).
- UMD Driver Probe 0.1.0 (`umd_driver_probe.prx`, `game.txt`; SELECT + L + R writes a diagnostic log).

These are stored in the separate PSP plugin catalogue and installed under `ux0:pspemu/seplugins/`, not taiHEN.

### Brewology page 3 imports

| Plugin | Version | Layout / special handling |
| --- | --- | --- |
| VitaScrob Public | 1.1 | `*NPXS10009` (Music app). |
| Vitc | 0.0.1 | `*KERNEL`; low-resolution Wi-Fi streamer, conflicts with VitaStream/VitaCam/UDCD UVC. |
| ViBeS | 1.0 | `*ALL`; commercial games need ioplus or rePatch reLoaded. |
| ds3ext | 1.0 | `*KERNEL`; blocked unless `ds3.skprx` is already active. |
| FakeCamera | 1.2.1 | `*KERNEL` + `*main`; PlayStation TV only. |
| AnalogsEnhancer MOD | 1.0 | `*KERNEL`; alternative build that replaces the original AnalogsEnhancer binary. |

Not imported from this page: CheatDevice Remastered is VPK-only; VitaShellBat IRS-1001 is pre-release; https_checks_disable is intentionally excluded from automatic installation because it disables HTTPS certificate validation and should be manually scoped to a specific game title ID. Existing entries already cover ViXEn, rePatch reLoaded, kubridge, NoTrpDrm, NoPsmDrm, Tvikey, Adrenaline USB Enabler, VitaKeyboard and MAFU-I.

### Brewology page 4 imports

| Plugin | Version | Layout / special handling |
| --- | --- | --- |
| VitaBilinear | 1.0 | `*ALL`; mutually exclusive with Vita Nearest Neighbour. |
| MK9HookVita | 0.1 | `*PCSB00106` only (European Mortal Kombat Vita release). |
| VITABatteryPlus | 1.8 | `*ALL`; battery percentage, temperature and time estimates. |
| Walk | 1.0 | `*ALL`; requires ioplus and a per-title `walk.txt` file. |
| Mac address spoofer | 1.0 | `*KERNEL`; mutually exclusive with randomize-mac. |
| DS4Ambi | 1.0 | `*KERNEL` + `*ALL`; requires a connected DS4 controller. |
| hbRedirect | 1.0 | `*main`; redirects homebrew ux0 file access to secondary partitions. |
| Vita Nearest Neighbour | 1.0 | `*ALL`; mutually exclusive with VitaBilinear. |
| Virtual mass storage | 1.40 | `*KERNEL`; mounts a temporary RAM disk as uma0; blocked when YAMT/StorageMgr is active. |

Vita Recorder is deliberately not auto-installed: its author warns that `*ALL` can crash some apps, and it should be scoped to an individual game's title ID. Moonshine is VPK-only and belongs in the separate homebrew-app catalogue.

### Brewology page 5 imports

| Plugin | Version | Layout / special handling |
| --- | --- | --- |
| Vita-SysDualTouch | 0.1 | `*KERNEL`; rear touchpad navigation in system menus. |
| BootMenu | 0.2 | `*KERNEL`; Ensō/VitaLinux boot menu. App adds it after existing kernel plugins; SD2Vita users must preserve that order. |
| PSV VSH Menu | 3.50 | `kuio.skprx` under `*KERNEL` + `vsh.suprx` under `*ALL`; hotkey L + R + START. |
| Trigger Remap | 1.0 | `*ALL` plus optional configurator VPK; remaps R2/L2 to rear touchpad. |
| Vita-BootSound | 1.0 | `*main`; user must supply `ur0:tai/bootsound.wav`. |
| MakePsmGreatAgain | 1.5 | `*main`; only useful with PlayStation Mobile Developer tools. |

Added to the separate Adrenaline catalogue: GE Patch 0.2 and RemasteredControls TonyHawkRemastered. Both are PSP PRX plugins installed under `ux0:pspemu/seplugins/`, not taiHEN.

### Brewology page 6 imports

| Plugin | Version | Layout / special handling |
| --- | --- | --- |
| Addcont ID Dumper | 1.0.0 | `*KERNEL`; logs IDs seen by `sceAppMgrDrmOpen`. |
| gamecard-microsd | 1.6U | `*KERNEL`; legacy storage driver, blocked when YAMT/StorageMgr/PSVita-StorageMgr/Memio/Turbo Storage is active. |

SharedFb-PSV is a developer sample rather than a user-facing feature, so it is not in the installer. MusicNonStop is intentionally manual-only because its author recommends a per-game title-ID section and warns it can break audio in some games. The VitaTweaks bundle is not duplicated because its individual features are already represented in the catalogue.

## Plugin Store: categories, load targets and icons

The Vita installer list now supports category browsing with LEFT/RIGHT, text search with L, and clearing the search with R. Categories are inferred from plugin name/path metadata, so existing and newly synced entries are classified without requiring a hand-maintained category field on every single row.

Categories:
- All plugins
- Quick Menu
- Boot Sequence
- CFW Essentials
- HENkaku / Ensō
- SD2Vita & Storage
- Display & Screen
- Performance
- Bluetooth & Controllers
- Network & USB
- Game-specific
- PSP / Adrenaline
- System & Utilities

Each row has a generated compact icon. Its glyph identifies the functional category; its background colour identifies the taiHEN load destination:
- Red: `*KERNEL`
- Blue: `*main`
- Green: `*ALL`
- Orange: Settings modules such as `*NPXS10015` / `*NPXS10036`
- Cyan: multi-part installs (two or more sections/files)
- Purple: title-specific or other sections

The list also shows the target section beside the plugin name and retains the installed/missing indicator. Existing catalogue `id` artwork is not yet bundled in the app, so the current implementation uses generated icons rather than silently showing broken image placeholders.

### CFW category policy

"CFW Essentials" is a curated discovery category, not an instruction to install every item in it. The correct baseline depends on firmware, model, storage layout and the features actually needed. In particular:
- Choose one SD2Vita/storage manager (for example YAMT or StorageMgr); never stack storage drivers.
- `ioplus` is a dependency for plugins that explicitly require it, not a universal prerequisite.
- `0syscall6`, NoNpDrm, rePatch and iTLS serve different purposes; they are not all mandatory for taiHEN/Ensō to boot.
- Ensō is the persistent CFW boot exploit/installer path, not an ordinary taiHEN plugin entry. The store must not present it as a harmless one-click plugin.

A future guided setup screen should ask for firmware, model and storage choice before proposing a minimal profile, and should check conflicts before installing anything.

### Brewology page 7 imports

| Plugin | Version | Layout / special handling |
| --- | --- | --- |
| psvgamesd | 2.0 | `*KERNEL`; game-card dump/run support; companion user app required. |
| NoPsmWhitelist | 1.0 | `*KERNEL`; PlayStation TV only. |
| ShipLog | 2.0 | `*KERNEL` + companion VPK; file/network logging. |
| DynClockVita | 1.0 | `*main`; dynamic CPU/GPU clocks; blocked alongside CPU Tweaks or VSH clock menus. |
| VitaStorage | 0.1 | `*KERNEL`; legacy StorageMgr fork, blocked with YAMT/StorageMgr/Memio/Turbo Storage. |
| noPsLock | 1.0 | `*main` only; author explicitly warns against `*ALL`. |

Already present: NoNpDrm, pngshot, FreePSM, Vita-Shellbat, VGi, reRescaler, TurboPad, reSkype, AnalogStickDisable, cidSpoofer, PSMPatch, rePatch, FuckPSSE, Custom Boot Splash, LOLIcon, vita-ps4linkcontrols, Framecounter and Download Enabler.

### Brewology page 8 imports

| Plugin | Version | Layout / special handling |
| --- | --- | --- |
| SoundPlayDisable | 1.0 | `*main`; disables camera shutter sound. |
| Mac-Address-Hidden | 1.0 | `*main`; hides the MAC in system UI but does not change it. |
| HENkaku Settings Mod | 1.0 | `*NPXS10015`. |
| Vita-FPS | 1.0 | `*ALL`; simple FPS overlay. |
| Uclockvita | 1.0 | `*main`; blocked alongside CPU Tweaks, DynClockVita, PSV VSH Menu and PSVshell clock control. |
| AdrBubbleBooter | 0.5 | `*main`; boots PSP/PS1 content directly from Adrenaline bubbles. |
| LastSeconds Fork | 1.1 | `*main`; adds seconds to the LiveArea clock. |

SavedataPlus is excluded from automatic installation because its author warns about crashes with retail cartridges and NoNpDrm. VITA2PC is manual-only because it requires a game-specific title-ID section and has clock/streaming side effects. imc0-mount is hardware-specific to models with the internal memory partition; unmount is omitted because it can detach active storage.
