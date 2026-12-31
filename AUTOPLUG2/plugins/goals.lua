--[[
	AutoPlugin Rt - what one wants to do with the Vita, and what it takes. Read by scripts/extras/goals.lua.
	Licensed by Creative Commons Attribution-ShareAlike 4.0

	id: RT_GL_<id> is its name, RT_GL_<id>_D what it is about. hex: its colour. Its picture: imgs/goals/<id>.png
	steps, in the order in which they are done:
	  p = file of a plugin of the catalogue, app = title ID of an app of the catalogue
	  page = name of a function, text = the key of its name (desc: of what it does): something to be done by hand, it opens
	  on = chosen from the start, one = of those with the same letter only one can be chosen
	Nothing that is still being tried (DEV) and nothing old goes in here: tests/test_goals.py
]]
GOALS = {
	{ id = "BASE", hex = "00FFCC", steps = {
		{ p = "taizeppelin.skprx", on = true }, { p = "nonpdrm.skprx", on = true }, { p = "0syscall6.skprx", on = true }, { p = "kubridge.skprx", on = true },
		{ app = "VITASHELL", on = true }, { p = "repatch_ex.skprx" } } },
	{ id = "SPEED", hex = "FF9A3C", steps = {
		{ p = "PSVshellPlus_Kernel.skprx", on = true, one = "clock" }, { p = "VitaTuner_Kernel.skprx", one = "clock" }, { p = "NoPowerLimits.skprx", on = true }, { p = "CapUnlocker.skprx" }, { p = "cpu_tweaks.skprx" } } },
	{ id = "SCREEN", hex = "FF3CC8", steps = {
		{ p = "VitaGrafix.suprx", on = true }, { app = "VGCF00001", on = true }, { p = "sharpscale.skprx" }, { p = "vitabright.skprx" } } },
	{ id = "PAD", hex = "6AA8FF", steps = {
		{ p = "vitacontrol.skprx", on = true, one = "pad" }, { p = "ds34vita.skprx", one = "pad" }, { p = "vixen.skprx", one = "pad" }, { p = "AnalogsEnhancer.skprx" }, { p = "minivitatv.skprx" } } },
	{ id = "PSP", hex = "FFD84A", steps = {
		{ page = "psp_home", text = "RT_SU", desc = "RT_H_PSP_D" }, { app = "ADRBUBMAN", on = true }, { page = "psp_menu", text = "RT_PSP" } } },
	{ id = "SPACE", hex = "46E66E", steps = {
		{ page = "sd2vita", text = "RT_GL_SD" }, { app = "SPDWUMA01", on = true }, { app = "VDST00001", on = true }, { page = "junk_page", text = "RT_CARE_JUNK" }, { page = "cleaner", text = "RT_CLEAN" } } },
	{ id = "HOME", hex = "C08CFF", steps = {
		{ p = "quickmenuplus.suprx", on = true }, { p = "shellbat_mod.suprx", on = true }, { p = "livearea_search.suprx", on = true }, { p = "pngshot.suprx", on = true }, { p = "livearea_nolimits.suprx" }, { p = "nolockscreen.suprx" }, { p = "StartScreenPlus.suprx" } } },
	{ id = "PC", hex = "4AD8FF", steps = {
		{ p = "vitacompanion.suprx", on = true }, { p = "udcd_uvc.skprx", on = true }, { app = "VITASHELL", on = true }, { app = "PSVSEND01" }, { app = "XYZZ00002" } } },
	{ id = "SAFE", hex = "FF6A5A", steps = {
		{ p = "taizeppelin.skprx", on = true }, { page = "saves_menu", text = "RT_TK_SAVES" }, { page = "history_page", text = "RT_TM" }, { page = "profiles_menu", text = "RT_PF" }, { app = "GRVA00020", on = true }, { app = "RECM00001" } } },
}
