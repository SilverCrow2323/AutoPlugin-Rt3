# Conflicts between plugins

[Home](../README.md) · [Plugins and apps](PLUGINS.md) · [User guide](GUIDE.md)

> Written by `scripts/release/make_docs.py`: do not edit it by hand.

![Conflict and possible conflict](../AUTOPLUG2/imgs/signs.png)

The red sign is a **conflict**: the author of one of the two says so, or both do the same job. The yellow one is a **possible conflict**:
somebody reported it, or its author has not tried them together. It may well work on your console, and the app lets you say so.
Plugins of which only one can be chosen in a folder of the app are not repeated here.

## Conflicts, written by their authors or seen on a console

| Plugin | Not with | Why | From |
| --- | --- | --- | --- |
| DSMotion | reVita, reVita Extended | reVita's author says that DSMotion is not compatible | [source](https://github.com/MERLev/reVita) |
| RePad | 8BitVita | Both take charge of Bluetooth or USB controllers | [source](https://github.com/Reyanon/RePad) |
| vita-ns-controller | 8BitVita, MiniVitaTV | Both take charge of Bluetooth or USB controllers | [source](https://github.com/kyokuheishin/vita-ns-controller) |
| `VitaUSBStream.skprx` | udcd_uvc, udcd_uvc OLED, udcd_uvc LCD | Both use the USB port as a device, one at a time | [source](https://github.com/BMK-Studio/VitaUSBStream) |
| VitaCam | `VitaUSBStream.skprx` | Both use the USB port as a device, one at a time | [source](https://github.com/Divi-0/VitaCam) |
| Start Screen Plus | Fruitpeel | Both change the picture behind the peel of the lock screen. Start Screen Plus has its own option for it: Peel Background | seen on our console |
| `tls_fixer.skprx` | `itls.skprx`, `vitals.skprx` | Both replace the certificates and the TLS of the system | [source](https://github.com/devnoname120/vita_tls_fixer) |

## Possible conflicts

| Plugin | Not with | Why | From |
| --- | --- | --- | --- |
| MiniVitaTV | ds34vita, ds4vita, ds4vita Japanese Layout, ds3vita | Both take charge of Bluetooth or USB controllers | [source](https://wololo.net/2020/11/15/psvita-release-ds34vita-released-allowing-one-to-connect-both-dualshock-3-4-controllers-together-with-some-extra-features-and-fixes/) |
| ViXEn | MiniVitaTV, X1Vita, 8BitVita | Both take charge of Bluetooth or USB controllers | [source](https://github.com/isage/vixen) |
| reVita | ds4vita, ds3vita | They work together only in part: reVita's author suggests ds34vita | [source](https://github.com/MERLev/reVita) |
| reVita Extended | ds4vita, ds3vita | They work together only in part: reVita's author suggests ds34vita | [source](https://github.com/JSilva6/reVita-Extended) |
| MiniVitaTV | Adrenaline | With MiniVitaTV, pressing the touchpad of a DualShock 4 closes Adrenaline | [source](https://github.com/TheOfficialFloW/MiniVitaTV) |
| Sharpscale | PSVshell, PSVshell | Reported: Persona 4 Golden in HD closes when the PSVshell menu is opened | [source](https://gbatemp.net/threads/just-bought-a-pstv-which-oc-plugin-to-use.575208/) |
| AnimBubble | Engram, vtatheme | Both change the home screen, and nobody has tried them together | [source](https://github.com/usineur/animbubble) |
| PSP2XMB | Engram | PSP2XMB takes the place of the bubbles: the effects of Engram on them are not seen | [source](https://github.com/originalflava/psp2xmb/issues/24) |
| God of War 1 and 2 544p | VitaGrafix | Turn VitaGrafix off for God of War Collection, or both change its resolution | [source](https://github.com/Psdroid09/GoW_PSD09V1) |
| Framecounter | VITABatteryPlus | Reported with VITABattery, on which VITABatteryPlus is based: together they freeze | [source](https://wololo.net/talk/viewtopic.php?p=418118) |
| vita-turbo-wifi | `vitaos_ps.suprx` | Both use the memory of the home screen: big games may close with C2-12828-1 | [source](https://github.com/juanjsebgarcia/vita-turbo-wifi/issues/26) |
| Vita2TV USB Fix | VitaStream, VitaCam, `VitaUSBStream.skprx`, udcd_uvc, udcd_uvc OLED, udcd_uvc LCD | Its author has not tried it with other USB video plugins | [source](https://github.com/agourdon/vita2tv-usb-fix) |
| `VitaUSBStream.skprx` | VitaStream, Vitc, vitastick, VitaPad, VitaKeyboard | Both use the USB port as a device, one at a time | [source](https://github.com/BMK-Studio/VitaUSBStream) |
| Vitacheat | LOLIcon | Reported with old versions of LOLIcon: the console freezes during a search in VitaCheat | [source](https://gbatemp.net/threads/vitacheat-freezes-the-ps-vita-on-go-search.534907/) |
| Vitacheat | LOLIcon | Reported with old versions of LOLIcon: the console freezes during a search in VitaCheat | [source](https://gbatemp.net/threads/vitacheat-freezes-the-ps-vita-on-go-search.534907/) |
| reRescaler | Adrenaline | Reported: closures and freezes in Adrenaline. Leave PSPEMUCFW out of reRescaler | [source](https://gbatemp.net/threads/adrenaline-ps1-issues.535915/) |
| StorageMgr | `yamt_helper.skprx`, `yamt.skprx` | Two plugins that mount memory cards: only one should do it | [source](https://github.com/RealYoti/StorageMgr) |
| LinuxOnVita | `VitaUSBStream.skprx`, StorageMgr, `yamt_helper.skprx` | Reported: after using Linux the console may keep restarting. Turn the plugin off before | [source](https://github.com/DevWithZachary/LinuxOnVita) |
| Imago | LiveArea NoLimits | Reported: changing theme with Imago closes the home screen | [source](https://github.com/SevyW/imago) |
| PKGj | `AntiBlackList.suprx` | PKGj gives an error with AntiBlackList: its author suggests DolcePolce | [source](https://github.com/blastrock/pkgj) |
| Vita Frame Gen | Framecapper 30 FPS, Framecapper 20 FPS, novsync, fpsvita | They all act on the frames of the game. A guess of ours: nobody has written about it | our guess |

## Conflicts written in the catalogue

| Plugin | Not with |
| --- | --- |
| (QuickMenuReborn) Caffeine | nosleep |
| (QuickMenuReborn) FTP for Vita | ftpeverywhere, Vitacompanion |
| (QuickMenuReborn) VitaConnectEverywhere | ftpeverywhere, USBDisable, Vitacompanion, Virtual mass storage |
| 8BitVita | ds34vita, ds4vita, ds4vita Japanese Layout, ds3vita, X1Vita, VitaControl, RePad, ViXEn, vita-ns-controller |
| ds4vita Japanese Layout | ds34vita, RePad, VitaControl |
| DSMotion | reVita, reVita Extended |
| DynClockVita | CPU Tweaks, Uclockvita, PSVshell, PSVshellPlus, Oclock Vita |
| fontRedirect | Engram |
| fpsvita | Framecapper 30 FPS, Framecapper 20 FPS |
| Framecapper 20 FPS | novsync |
| Framecapper 30 FPS | novsync |
| ftpeverywhere | Vitacompanion |
| LiveArea NoLimits | `nestfolder.suprx` |
| LOLIcon | DerInClocKS, lolita444, lolita500 |
| Mac address spoofer | randomize-mac |
| novsync | Framecapper 30 FPS, Framecapper 20 FPS |
| PadUnlock | NoLockScreen |
| PSMPatch | FuckPSSE |
| psvita-usb-audio-midi | VitaStream, VitaCam, Vitc, udcd_uvc, udcd_uvc OLED, udcd_uvc LCD, vitastick, VitaPad, VitaKeyboard |
| Quick Menu Minus | Quick Menu Plus, (QuickMenuReborn) |
| Quick Menu Plus | Quick Menu Minus |
| randomize-mac | Mac address spoofer |
| RePad | VitaControl, ds4vita, ds4vita Japanese Layout, ds34vita, ds3vita, X1Vita, vita-ns-controller, ViXEn, System-Integrated DualSense Driver for PlayStation TV, viimote |
| Return to Launcher | `areaplay_return.suprx`, `VitaAutoLauncher.suprx` |
| Shellsecbat | LastSeconds Fork |
| Turbo Storage | vita-memio |
| Uclockvita | CPU Tweaks, DynClockVita, PSVshell, PSVshellPlus, Oclock Vita |
| Virtual mass storage | `yamt_helper.skprx`, `yamt.skprx`, `yamt.suprx`, StorageMgr, vita-memio, Turbo Storage, usbmc, usbmc Mod |
| vita-memio | Turbo Storage |
| Vita-Nearest-Neighbour | VitaBilinear |
| vita-ns-controller | ds3vita, ds4vita, ds4vita Japanese Layout, ds34vita, X1Vita, VitaControl, viimote, RePad, System-Integrated DualSense Driver for PlayStation TV, ViXEn, Bluetooth Turbo, VitaBtFix |
| VitaBilinear | Vita-Nearest-Neighbour |
| VitaBrightEX | VitaFlux Night Light |
| VitaCam | VitaStream, Vitc, udcd_uvc, udcd_uvc OLED, udcd_uvc LCD, vitastick, VitaPad, VitaKeyboard |
| Vitacompanion (sleep allowed) | ftpeverywhere |
| Vitacompanion | ftpeverywhere |
| VitaControl | ds34vita, ds4vita, ds4vita Japanese Layout, ds3vita, X1Vita |
| VitaDisplayCalibration | Vitabright, VitaFlux Night Light, VitaWarm |
| VitaFlux Night Light | Vitabright, VitaDisplayCalibration, VitaWarm |
| VitaHomebrewUpdate | `vdb_daemon.suprx` |
| VitaStream | VitaCam, Vitc, udcd_uvc, udcd_uvc OLED, udcd_uvc LCD |
| VitaTuner | PSVshell, PSVshellPlus, LOLIcon, lolita500, lolita444 |
| VitaWarm | Vitabright, VitaFlux Night Light, VitaDisplayCalibration |
| Vitc | VitaStream, VitaCam, udcd_uvc, udcd_uvc OLED, udcd_uvc LCD |
| ViXEn | ds34vita, ds4vita, ds4vita Japanese Layout, ds3vita, VitaControl, X1Vita |
| X1Vita | ds34vita, ds4vita, ds4vita Japanese Layout, ds3vita |
