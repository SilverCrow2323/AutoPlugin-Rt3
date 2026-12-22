--[[
	Load order asked for by the authors of the plugins (their READMEs). Everything else can stay in any order.
	first / last: place in the section;  a above b: a has to be read before b;  move: which of the two is moved
]]
ORDER = {
	{ section = "KERNEL", first = "taizeppelin.skprx" },
	{ section = "KERNEL", first = "randomize_mac.skprx" },
	{ section = "KERNEL", first = "vixen.skprx", unless = { "reVita.skprx", "reVita_extended.skprx" } },
	{ section = "KERNEL", a = "reVita.skprx", b = { "ds34vita.skprx", "ds4touch.skprx", "vixen.skprx" } },
	{ section = "KERNEL", a = "reVita_extended.skprx", b = { "ds34vita.skprx", "ds4touch.skprx", "vixen.skprx" } },
	{ section = "KERNEL", a = "uac_pstv.skprx", b = { "storagemgr.skprx" } },
	{ section = "KERNEL", a = "storagemgr.skprx", b = { "BootMenu.skprx" }, move = "b" },
	{ section = "KERNEL", a = "gamesd.skprx", b = { "BootMenu.skprx" }, move = "b" },
	{ section = "KERNEL", a = "ds3.skprx", b = { "ds3ext.skprx" } },
	{ section = "KERNEL", a = "vita2tv_usb_fix.skprx", b = { "udcd_uvc.skprx", "udcd_uvc_oled_off.skprx", "udcd_uvc_lcd_off.skprx", "vitastream.skprx", "vitacam.skprx", "vitc.skprx", "psvita_usb_audio_midi.skprx" } },
	{ section = "NPXS10015", first = "tweaks.suprx" },
	{ section = "NPXS10015", a = "henkaku.suprx", b = { "engram.suprx" }, move = "b" },
	{ section = "NPXS10016", a = "henkaku.suprx", b = { "engram.suprx" }, move = "b" },
	{ section = "NPXS10015", a = "engram.suprx", b = { "storageturbo_settings.suprx" }, move = "b" },
	{ section = "NPXS10016", a = "engram.suprx", b = { "storageturbo_settings.suprx" }, move = "b" },
	{ section = "NPXS10015", last = "yamt.suprx" },
}
