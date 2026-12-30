--[[
	Plugins that should not be together, found by reading what their authors write and what who uses them reports.
	Beside this there are clash and replaces in plugins.lua, one in apps.lua and the letters of groups.lua.
	{ a, { b, ... }, why, where it is written, sure, hand }
	a, b   file of the plugin; "app:TITLEID" is an app that is installed
	why    key of the text that says what happens
	sure   true: its author says that they do not go together, or it was seen here on a console ("SPDW Factory" as the place). Without it: a possible conflict (yellow sign)
	hand   true: not to be taken out of config.txt from here (memory cards, system files): it is only said
	docs/CONFLICTS.md is written from here by scripts/release/make_docs.py
]]
CONFLICTS = {
{ "dsmotion.skprx", { "reVita.skprx", "reVita_extended.skprx" }, "RT_CM_MOTION", "https://github.com/MERLev/reVita", true },
{ "repad.skprx", { "8BitVita.skprx" }, "RT_CM_PADS", "https://github.com/Reyanon/RePad", true },
{ "vita_ns_controller.skprx", { "8BitVita.skprx", "minivitatv.skprx" }, "RT_CM_PADS", "https://github.com/kyokuheishin/vita-ns-controller", true },
{ "VitaUSBStream.skprx", { "udcd_uvc.skprx", "udcd_uvc_oled_off.skprx", "udcd_uvc_lcd_off.skprx" }, "RT_CM_USB", "https://github.com/BMK-Studio/VitaUSBStream", true },
{ "vitacam.skprx", { "VitaUSBStream.skprx" }, "RT_CM_USB", "https://github.com/Divi-0/VitaCam", true },
{ "StartScreenPlus.suprx", { "fruitpeel.suprx" }, "RT_CM_PEEL", "SPDW Factory", true },
{ "tls_fixer.skprx", { "itls.skprx", "vitals.skprx" }, "RT_CM_TLS", "https://github.com/devnoname120/vita_tls_fixer", true, true },

{ "minivitatv.skprx", { "ds34vita.skprx", "ds4vita.skprx", "ds4vita_jp.skprx", "ds3vita.skprx" }, "RT_CM_PADS", "https://wololo.net/2020/11/15/psvita-release-ds34vita-released-allowing-one-to-connect-both-dualshock-3-4-controllers-together-with-some-extra-features-and-fixes/" },
{ "vixen.skprx", { "minivitatv.skprx", "X1Vita.skprx", "8BitVita.skprx" }, "RT_CM_PADS", "https://github.com/isage/vixen" },
{ "reVita.skprx", { "ds4vita.skprx", "ds3vita.skprx" }, "RT_CM_PARTIAL", "https://github.com/MERLev/reVita" },
{ "reVita_extended.skprx", { "ds4vita.skprx", "ds3vita.skprx" }, "RT_CM_PARTIAL", "https://github.com/JSilva6/reVita-Extended" },
{ "minivitatv.skprx", { "adrenaline_kernel.skprx" }, "RT_CM_DS4ADR", "https://github.com/TheOfficialFloW/MiniVitaTV" },
{ "sharpscale.skprx", { "PSVshell.skprx", "PSVshell_mod.skprx" }, "RT_CM_SHARP", "https://gbatemp.net/threads/just-bought-a-pstv-which-oc-plugin-to-use.575208/" },
{ "animbubble.suprx", { "engram.suprx", "vtatheme.suprx" }, "RT_CM_HOME", "https://github.com/usineur/animbubble" },
{ "psp2xmb.suprx", { "engram.suprx" }, "RT_CM_XMB", "https://github.com/originalflava/psp2xmb/issues/24" },
{ "GoW_PSDV2.suprx", { "VitaGrafix.suprx" }, "RT_CM_GOW", "https://github.com/Psdroid09/GoW_PSD09V1" },
{ "Framecounter.suprx", { "vitabatteryplus.suprx" }, "RT_CM_COUNTER", "https://wololo.net/talk/viewtopic.php?p=418118" },
{ "wifiturbo_kernel.skprx", { "vitaos_ps.suprx" }, "RT_CM_MEMORY", "https://github.com/juanjsebgarcia/vita-turbo-wifi/issues/26" },
{ "vita2tv_usb_fix.skprx", { "vitastream.skprx", "vitacam.skprx", "VitaUSBStream.skprx", "udcd_uvc.skprx", "udcd_uvc_oled_off.skprx", "udcd_uvc_lcd_off.skprx" }, "RT_CM_USBTRY", "https://github.com/agourdon/vita2tv-usb-fix" },
{ "VitaUSBStream.skprx", { "vitastream.skprx", "vitc.skprx", "vitastick.skprx", "vitapad.skprx", "hidkeyboard.skprx" }, "RT_CM_USB", "https://github.com/BMK-Studio/VitaUSBStream" },
{ "vitacheat.skprx", { "LOLIcon.skprx" }, "RT_CM_CHEAT", "https://gbatemp.net/threads/vitacheat-freezes-the-ps-vita-on-go-search.534907/" },
{ "vitacheat360.skprx", { "LOLIcon.skprx" }, "RT_CM_CHEAT", "https://gbatemp.net/threads/vitacheat-freezes-the-ps-vita-on-go-search.534907/" },
{ "reRescaler.suprx", { "adrenaline_kernel.skprx" }, "RT_CM_RESC", "https://gbatemp.net/threads/adrenaline-ps1-issues.535915/" },
{ "storagemgr.skprx", { "yamt_helper.skprx", "yamt.skprx" }, "RT_CM_CARDS", "https://github.com/RealYoti/StorageMgr", nil, true },
{ "app:LNXONVITA", { "VitaUSBStream.skprx", "storagemgr.skprx", "yamt_helper.skprx" }, "RT_CM_LINUX", "https://github.com/DevWithZachary/LinuxOnVita", nil, true },
{ "app:IMAG00001", { "livearea_nolimits.suprx" }, "RT_CM_IMAGO", "https://github.com/SevyW/imago" },
{ "app:PKGJ00000", { "AntiBlackList.suprx" }, "RT_CM_PKGJ", "https://github.com/blastrock/pkgj" },
-- nobody has written about these: they do their work in the same place, so it is only a guess of ours
{ "framegen.suprx", { "Framecapper30.suprx", "Framecapper20.suprx", "novsync.suprx", "fpsvita-kernel.skprx" }, "RT_CM_FRAMES" },
}
