--[[
	Plugins about the same thing share one page.
	key   KEY of the plugin, without INSTALLP_DESC_
	x     only one plugin with the same letter can be active
	needs plugin that must be active too (an add-on)
	alone cannot stay with any other plugin of the group
	note  what makes it different; best = the one that is already chosen when none is active
]]
GROUPS = {
{ id = "QUICKMENU", name = "Quick Menu", best = { "QUICKMENU" }, items = {
	{ key = "QUICKMENU", note = "RT_G_QMP" }, { key = "QUICKMENUREBORN", note = "RT_G_QMR" },
	{ key = "QUICKLAUNCHER", needs = "QUICKMENUREBORN" }, { key = "CAFFEINE", needs = "QUICKMENUREBORN" }, { key = "FTPFORVITA", needs = "QUICKMENUREBORN", x = "f" },
	{ key = "VITACONNECT", needs = "QUICKMENUREBORN", x = "f" }, { key = "VITAQMBLUETOOTH", needs = "QUICKMENUREBORN" }, { key = "VITAFLUX", needs = "QUICKMENUREBORN" },
	{ key = "DOLCEWIFI", needs = "QUICKMENUREBORN" }, { key = "QUICKMENUMINUS", alone = true, note = "RT_G_QMM" },
	{ key = "QUICKPOWER", no = "QUICKMENU" }, { key = "QUICKVOLUME", no = "QUICKMENU" }, { key = "RAPIDMENU", no = "QUICKMENU" } } },
{ id = "BTTURBO", name = "Bluetooth Turbo", best = { "BLUETOOTHTURBO" }, items = {
	{ key = "BLUETOOTHTURBO" }, { key = "BLUETOOTHTURBO_AAC", needs = "BLUETOOTHTURBO", note = "RT_G_AAC" }, { key = "BLUETOOTHTURBO_APTX", needs = "BLUETOOTHTURBO", note = "RT_G_APTX" },
	{ key = "BLUETOOTHTURBO_LDAC", needs = "BLUETOOTHTURBO", note = "RT_G_LDAC" } } },
{ id = "REPATCH", name = "rePatch", best = { "REPATCHEX" }, items = {
	{ key = "REPATCHEX", x = "a", note = "RT_G_REPATCHEX" }, { key = "REPATCH", x = "a", note = "RT_G_REPATCH3" }, { key = "REPATCH271", x = "a", note = "RT_G_REPATCH2" } } },
{ id = "NONPDRM", name = "NoNpDrm", best = { "NONPDRM" }, items = {
	{ key = "NONPDRM", x = "a", note = "RT_G_NONP" }, { key = "NONPDRMU", x = "a", note = "RT_G_NONPU" } } },
{ id = "PSPEMUDRM", name = "NoPspEmuDrm", best = { "NOPSPEMUDRM_MOD" }, items = {
	{ key = "NOPSPEMUDRM_MOD", x = "a", note = "RT_G_PSPM" }, { key = "NOPSPEMUDRM", x = "a", note = "RT_G_PSPO" } } },
{ id = "SELF", name = "0syscall6 / reF00D", best = { "SYSCALL6" }, items = {
	{ key = "SYSCALL6", x = "a", note = "RT_G_SYS6" }, { key = "REFOOD", x = "a", note = "RT_G_REFOOD" } } },
{ id = "VITACHEAT", name = "VitaCheat", best = { "VITACHEAT" }, best360 = { "VITACHEAT2" }, items = {
	{ key = "VITACHEAT", x = "a" }, { key = "VITACHEAT2", x = "a" } } },
{ id = "PSVSHELL", name = "PSVshell / clock", best = { "PSVSHELLPLUS" }, items = {
	{ key = "PSVSHELLPLUS", x = "a", note = "RT_G_PSVP" }, { key = "PSVSHELL_MOD", x = "a", note = "RT_G_PSVM" }, { key = "PSVSHELL", x = "a", note = "RT_G_PSVO" },
	{ key = "DYNCLOCKVITA", x = "a" }, { key = "UCLOCKVITA", x = "a" }, { key = "LOLICON", x = "a" }, { key = "OVERCLOCK", x = "a" } } },
{ id = "USBVIDEO", name = "RT_GN_USBVIDEO", best = { "VITASTREAM" }, items = {
	{ key = "VITASTREAM", x = "a", note = "RT_G_VSTREAM" }, { key = "VITACAM", x = "a", note = "RT_G_VCAM" }, { key = "UDCDUVC", x = "a", note = "RT_G_UVC" },
	{ key = "UDCDUVCO", x = "a" }, { key = "UDCDUVCL", x = "a" }, { key = "VITC", x = "a" } } },
{ id = "PADS", name = "RT_GN_PADS", best = { "DS34VITA" }, items = {
	{ key = "DS34VITA", x = "a", note = "RT_G_DS34" }, { key = "DS4VITA", x = "a", note = "RT_G_DS4" }, { key = "DS4VITAJAPANESE", x = "a", note = "RT_G_DS4J" }, { key = "DS3VITA", x = "a", note = "RT_G_DS3" } } },
{ id = "STICKS", name = "RT_GN_STICKS", items = {
	{ key = "ANALOGSTICK4", x = "a" }, { key = "ANALOGSTICK5", x = "a" }, { key = "ANALOGSTICK", x = "a" }, { key = "ANALOGSTICK1", x = "a" }, { key = "ANALOGSTICK2", x = "a" }, { key = "ANALOGSTICK3", x = "a" } } },
{ id = "STORAGESPEED", name = "RT_GN_STORAGE", best = { "VITAMEMIO" }, items = {
	{ key = "VITAMEMIO", x = "a", note = "RT_G_MEMIO" }, { key = "TURBOSTORAGE", x = "a", note = "RT_G_TURBOST" } } },
{ id = "SHELLBAT", name = "RT_GN_BATTERY", best = { "SHELLBATM" }, items = {
	{ key = "SHELLBATM", x = "a", note = "RT_G_BATM" }, { key = "SHELLBAT", x = "a", note = "RT_G_BAT" }, { key = "SHELLSECBAT", x = "a", note = "RT_G_BATS" } } },
{ id = "VITABRIGHT", name = "VitaBright", best = { "VITABRIGHT" }, items = {
	{ key = "VITABRIGHT", x = "a", note = "RT_G_BRIGHT" }, { key = "VITABRIGHTEX", x = "a", note = "RT_G_BRIGHTEX" } } },
{ id = "REVITA", name = "reVita / remaPSV", best = { "REVITA" }, items = {
	{ key = "REVITA", x = "a", note = "RT_G_REVITA" }, { key = "REVITAEX", x = "a", note = "RT_G_REVITAEX" }, { key = "REMAPSV2", x = "a", note = "RT_G_REMAP2" }, { key = "REMAPSV", x = "a", note = "RT_G_REMAP1" } } },
{ id = "FTP", name = "RT_GN_FTP", best = { "FTPEVERYWHERE" }, items = {
	{ key = "FTPEVERYWHERE", x = "a", note = "RT_G_FTPE" }, { key = "VITACOMPA", x = "a", note = "RT_G_VCOMP" } } },
{ id = "LOLITA", name = "LOLITA", best = { "LOLITA4" }, items = { { key = "LOLITA4", x = "a" }, { key = "LOLITA", x = "a" } } },
{ id = "USBMC", name = "usbmc", best = { "USBMC" }, items = { { key = "USBMC", x = "a" }, { key = "USBMCMOD", x = "a" } } },
{ id = "PASTE", name = "PasteUnlock", best = { "PASTEUNLOCK" }, items = {
	{ key = "PASTEUNLOCK", x = "a", note = "RT_G_PASTE" }, { key = "PASTEUNLOCKFIX", x = "a", note = "RT_G_PASTEFIX" } } },
{ id = "PNGSHOT", name = "pngshot", best = { "PNGSHOT" }, items = { { key = "PNGSHOT", x = "a" }, { key = "PNGSHOTSSU", x = "a" } } },
{ id = "SHOWINFO", name = "ShowInfo", best = { "SHOWINFOFU" }, items = { { key = "SHOWINFOFU", x = "a" }, { key = "SHOWINFO", x = "a" } } },
{ id = "ANALOGSENH", name = "AnalogsEnhancer", best = { "ANALOGSENHANCER" }, items = { { key = "ANALOGSENHANCER", x = "a" }, { key = "ANALOGSENHANCER_MOD", x = "a" } } },
{ id = "MAC", name = "RT_GN_MAC", best = { "RANDOMIZEMAC" }, items = { { key = "RANDOMIZEMAC", x = "a" }, { key = "MACSPOOFER", x = "a" }, { key = "MACSPOOF" }, { key = "MACADDRESSHIDDEN" } } },
{ id = "FILTER", name = "RT_GN_FILTER", items = { { key = "VITANEARESTN", x = "a" }, { key = "VITABILINEAR", x = "a" } } },
{ id = "P4G", name = "Persona 4 Golden HD", best = { "P4G_1280x720_DESC" }, items = { { key = "P4G_1280x720_DESC", x = "a", note = "RT_G_P4720" }, { key = "P4G_1920x1080_DESC", x = "a", note = "RT_G_P41080" } } },
{ id = "FRAMECAP", name = "Framecapper", best = { "FRAMECAPPER30" }, items = { { key = "FRAMECAPPER30", x = "a" }, { key = "FRAMECAPPER20", x = "a" } } },
{ id = "PSM", name = "PlayStation Mobile", best = { "NOPSMDRM" }, items = {
	{ key = "NOPSMDRM" }, { key = "FREEPSM" }, { key = "PSMPATCH" }, { key = "MAKEPSM", x = "a", note = "RT_G_PSMDEV" }, { key = "MAKEPSMGREATAGAIN", x = "a", note = "RT_G_PSMGREAT" }, { key = "NOPSMWHITELIST" } } },
{ id = "DT2S", name = "dt2s", best = { "DT2S_STATUSBAR" }, items = { { key = "DT2S_STATUSBAR", x = "a" }, { key = "DT2S", x = "a" } } },
{ id = "TRACKPLUG", name = "TrackPlug", best = { "TRACKPLUGMOD" }, items = { { key = "TRACKPLUGMOD", x = "a" }, { key = "TRACKPLUG", x = "a" } } },
{ id = "TOUCH", name = "RT_GN_TOUCH", items = { { key = "WDNR" }, { key = "WDNF" } } },
}
