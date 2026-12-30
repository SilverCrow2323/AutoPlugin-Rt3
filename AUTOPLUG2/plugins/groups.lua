--[[
	Plugins about the same thing share one page.
	cat   the category the folder is in
	topic plugins that do different things, so none is chosen before who holds the console does. Without it: versions of one plugin
	key   KEY of the plugin, without INSTALLP_DESC_
	x     only one plugin with the same letter can be active: they are drawn in a frame. The letter counts in the whole group
	needs plugin that must be active too (an add-on)
	alone cannot stay with any other plugin of the group
	no    cannot stay with this one
	sec   title of the part it is in
	both  it is for other things too: it shows in the main list as well as in here
	guest its folder is another one: it shows in here too, because it has a page in there
	note  what makes it different; best = the one that is advised
	This file is made for reading: every plugin of the list may be in one folder only (tests/test_app.py checks it)
]]
GROUPS = {
-- versions of one plugin: the folder has its name
{ id = "NONPDRM", name = "NoNpDrm", cat = "ESSENTIAL", best = { "NONPDRM" }, items = {
	{ key = "NONPDRM", x = "a", note = "RT_G_NONP" }, { key = "NONPDRMU", x = "a", note = "RT_G_NONPU" },
} },
{ id = "REPATCH", name = "rePatch", cat = "ESSENTIAL", best = { "REPATCHEX" }, items = {
	{ key = "REPATCHEX", x = "a", note = "RT_G_REPATCHEX" }, { key = "REPATCH", x = "a", note = "RT_G_REPATCH3" }, { key = "REPATCH271", x = "a", note = "RT_G_REPATCH2" },
} },
{ id = "PSPEMUDRM", name = "NoPspEmuDrm", cat = "ESSENTIAL", best = { "NOPSPEMUDRM_MOD" }, items = {
	{ key = "NOPSPEMUDRM_MOD", x = "a", note = "RT_G_PSPM" }, { key = "NOPSPEMUDRM", x = "a", note = "RT_G_PSPO" },
} },
{ id = "VITACHEAT", name = "VitaCheat", cat = "ESSENTIAL", best = { "VITACHEAT" }, best360 = { "VITACHEAT2" }, items = {
	{ key = "VITACHEAT", x = "a" }, { key = "VITACHEAT2", x = "a" },
} },
{ id = "PASTE", name = "PasteUnlock", cat = "HOME", best = { "PASTEUNLOCK" }, items = {
	{ key = "PASTEUNLOCK", x = "a", note = "RT_G_PASTE" }, { key = "PASTEUNLOCKFIX", x = "a", note = "RT_G_PASTEFIX" },
} },
{ id = "USBMC", name = "usbmc", cat = "STORAGE", best = { "USBMC" }, items = {
	{ key = "USBMC", x = "a" }, { key = "USBMCMOD", x = "a" },
} },
{ id = "TRACKPLUG", name = "TrackPlug", cat = "GAMES", best = { "TRACKPLUGMOD" }, items = {
	{ key = "TRACKPLUGMOD", x = "a" }, { key = "TRACKPLUG", x = "a" },
} },
{ id = "P4G", name = "Persona 4 Golden HD", cat = "GAMES", best = { "P4G_1280x720_DESC" }, items = {
	{ key = "P4G_1280x720_DESC", x = "a", note = "RT_G_P4720" }, { key = "P4G_1920x1080_DESC", x = "a", note = "RT_G_P41080" },
} },
-- plugins about the same thing: the folder says which
{ id = "QUICKMENU", name = "Quick Menu", cat = "ESSENTIAL", topic = true, best = { "QUICKMENU" }, items = {
	{ key = "QUICKMENU", sec = "RT_GS_QM_BASE", note = "RT_G_QMP" }, { key = "QUICKMENUREBORN", sec = "RT_GS_QM_BASE", note = "RT_G_QMR" }, { key = "QUICKMENUMINUS", alone = true, sec = "RT_GS_QM_BASE", note = "RT_G_QMM" },
	{ key = "FTPFORVITA", x = "f", needs = "QUICKMENUREBORN", sec = "RT_GS_QM_FTP" }, { key = "VITACONNECT", x = "f", needs = "QUICKMENUREBORN", sec = "RT_GS_QM_FTP" },
	{ key = "VITATUNER", guest = true, x = "c", sec = "RT_GS_QM_CLK", note = "RT_G_VTUN" }, { key = "PSVSHELLPLUS", guest = true, x = "c", sec = "RT_GS_QM_CLK", note = "RT_G_PSVP" },
	{ key = "QUICKLAUNCHER", needs = "QUICKMENUREBORN", sec = "RT_GS_QM_ADD" },
	{ key = "CAFFEINE", needs = "QUICKMENUREBORN", sec = "RT_GS_QM_ADD" }, { key = "VITAQMBLUETOOTH", needs = "QUICKMENUREBORN", sec = "RT_GS_QM_ADD" }, { key = "VITAFLUX", needs = "QUICKMENUREBORN", sec = "RT_GS_QM_ADD" },
	{ key = "DOLCEWIFI", needs = "QUICKMENUREBORN", sec = "RT_GS_QM_ADD" }, { key = "QUICKPOWER", no = "QUICKMENU", sec = "RT_GS_QM_OLD" }, { key = "QUICKVOLUME", no = "QUICKMENU", sec = "RT_GS_QM_OLD" },
	{ key = "RAPIDMENU", no = "QUICKMENU", sec = "RT_GS_QM_OLD" },
} },
{ id = "SELF", name = "RT_GN_SELF", cat = "ESSENTIAL", topic = true, best = { "SYSCALL6" }, items = {
	{ key = "SYSCALL6", x = "a", note = "RT_G_SYS6" }, { key = "REFOOD", x = "a", note = "RT_G_REFOOD" },
} },
{ id = "PSM", name = "PlayStation Mobile", cat = "ESSENTIAL", topic = true, best = { "NOPSMDRM" }, items = {
	{ key = "MAKEPSM", x = "a", sec = "RT_GS_PSMDEV", note = "RT_G_PSMDEV" }, { key = "MAKEPSMGREATAGAIN", x = "a", sec = "RT_GS_PSMDEV", note = "RT_G_PSMGREAT" }, { key = "NOPSMDRM", sec = "RT_GS_PSMPLAY" },
	{ key = "FREEPSM", sec = "RT_GS_PSMPLAY" }, { key = "PSMPATCH", sec = "RT_GS_PSMPLAY" }, { key = "NOPSMWHITELIST", sec = "RT_GS_PSMPLAY" },
} },
{ id = "STATUSBAR", name = "RT_GN_STATUSBAR", cat = "HOME", topic = true, best = { "SHELLBATM" }, items = {
	{ key = "SHELLBATM", x = "a", sec = "RT_GS_BATTERY", note = "RT_G_BATM" }, { key = "SHELLBAT", x = "a", sec = "RT_GS_BATTERY", note = "RT_G_BAT" }, { key = "SHELLSECBAT", x = "a", sec = "RT_GS_BATTERY", note = "RT_G_BATS" },
	{ key = "LASTSECONDS", sec = "RT_GS_CLOCK" },
} },
{ id = "SCREENSHOT", name = "RT_GN_SCREENSHOT", cat = "HOME", topic = true, best = { "PNGSHOT" }, items = {
	{ key = "PNGSHOT", x = "a", sec = "RT_GS_PNG" }, { key = "PNGSHOTSSU", x = "a", sec = "RT_GS_PNG" }, { key = "RESCREENY", x = "b", sec = "RT_GS_SHOTDIR" },
	{ key = "SCREENSHOTNOSHARD", x = "b", sec = "RT_GS_SHOTDIR" }, { key = "QASCREEN", sec = "RT_GS_SHOTMORE" }, { key = "PSONESCROT", sec = "RT_GS_SHOTMORE" },
	{ key = "TROPHYSHOT", sec = "RT_GS_SHOTMORE" }, { key = "QUIETSHOT", sec = "RT_GS_SHOTMORE" }, { key = "SOUNDPLAYDISABLE", sec = "RT_GS_SHOTMORE" },
} },
{ id = "LOCK", name = "RT_GN_LOCK", cat = "HOME", topic = true, items = {
	{ key = "COMBOPEEL", x = "a", sec = "RT_GS_UNLOCK" }, { key = "PADUNLOCK", x = "a", sec = "RT_GS_UNLOCK" }, { key = "NOLOCKSCREEN", x = "a", sec = "RT_GS_UNLOCK" },
	{ key = "FRUITPEEL", sec = "RT_GS_LOCKLOOK" }, { key = "STARTSCREENMUSIC", sec = "RT_GS_LOCKLOOK" },
} },
{ id = "LIVEAREA", name = "RT_GN_LIVEAREA", cat = "HOME", topic = true, items = {
	{ key = "PSP2XMB", sec = "RT_GS_OTHERHOME" }, { key = "LIVEAREANOCONFIRMATION", sec = "RT_GS_LAMORE" }, { key = "LIVEAREANOLIMITS", sec = "RT_GS_LAMORE" },
	{ key = "LIVEAREASEARCH", sec = "RT_GS_LAMORE" }, { key = "RETURNTOLAUNCHER", sec = "RT_GS_LAMORE" }, { key = "HOMEBREWUPDATE", sec = "RT_GS_LAMORE" },
} },
{ id = "LOOKS", name = "RT_GN_LOOKS", cat = "HOME", topic = true, items = {
	{ key = "ENGRAM" }, { key = "VTATHEME" }, { key = "WAVE" },
	{ key = "ANIMBUBBLE" }, { key = "FONTREDIRECT" }, { key = "TRIMPOSE" },
	{ key = "VITASAVER" },
} },
{ id = "BOOT", name = "RT_GN_BOOT", cat = "HOME", topic = true, items = {
	{ key = "CUSTOMBOOTSPLASH" }, { key = "BOOTSOUND" }, { key = "CUSTOMWARNING" },
	{ key = "AUTOBOOT" }, { key = "BOOTMENU" }, { key = "COLDBOOT" },
	{ key = "EMERGENCYMOUNT" },
} },
{ id = "COLORS", name = "RT_GN_COLORS", cat = "SCREEN", topic = true, best = { "VITABRIGHT" }, items = {
	{ key = "VITABRIGHT", x = "a", sec = "RT_GS_PANEL", note = "RT_G_BRIGHT" }, { key = "VITABRIGHTEX", x = "a", sec = "RT_GS_PANEL", note = "RT_G_BRIGHTEX" }, { key = "VITAWARM", x = "a", sec = "RT_GS_PANEL" },
	{ key = "DISPLAYCAL", x = "a", sec = "RT_GS_PANEL" }, { key = "VFLUX" }, { key = "LCDSPACE" },
} },
{ id = "AWAKE", name = "RT_GN_AWAKE", cat = "SCREEN", topic = true, best = { "DT2S_STATUSBAR" }, items = {
	{ key = "DT2S_STATUSBAR", x = "a", sec = "RT_GS_DT2S" }, { key = "DT2S", x = "a", sec = "RT_GS_DT2S" }, { key = "NOSLEEP", sec = "RT_GS_AWAKE" },
	{ key = "STAYBRIGHT", sec = "RT_GS_AWAKE" },
} },
{ id = "GAMEGFX", name = "RT_GN_GAMEGFX", cat = "SCREEN", topic = true, items = {
	{ key = "VITANEARESTN", x = "a", sec = "RT_GS_FILTER" }, { key = "VITABILINEAR", x = "a", sec = "RT_GS_FILTER" }, { key = "VITAGRAFIX", sec = "RT_GS_RES" },
	{ key = "RESCALER", sec = "RT_GS_RES" }, { key = "SHARPSCALE", sec = "RT_GS_RES" }, { key = "VITAZOOM", sec = "RT_GS_RES" },
} },
{ id = "INFO", name = "RT_GN_INFO", cat = "SCREEN", topic = true, best = { "SHOWINFOFU" }, items = {
	{ key = "SHOWINFOFU", x = "a", sec = "ShowInfo" }, { key = "SHOWINFO", x = "a", sec = "ShowInfo" }, { key = "VGI" },
	{ key = "VITABATTERYPLUS" }, { key = "SYSIDENT" },
} },
{ id = "CLOCKS", name = "RT_GN_CLOCKS", cat = "PERF", topic = true, best = { "VITATUNER" }, items = {
	{ key = "VITATUNER", x = "a", sec = "RT_GS_CLOCKS", note = "RT_G_VTUN" },
	{ key = "PSVSHELLPLUS", x = "a", sec = "RT_GS_CLOCKS", note = "RT_G_PSVP" }, { key = "PSVSHELL_MOD", x = "a", sec = "RT_GS_CLOCKS", note = "RT_G_PSVM" }, { key = "PSVSHELL", x = "a", sec = "RT_GS_CLOCKS", note = "RT_G_PSVO" },
	{ key = "DYNCLOCKVITA", x = "a", sec = "RT_GS_CLOCKS" }, { key = "UCLOCKVITA", x = "a", sec = "RT_GS_CLOCKS" },
	{ key = "LOLITA4", x = "a", sec = "RT_GS_CLOCKS" }, { key = "LOLITA", x = "a", sec = "RT_GS_CLOCKS" }, { key = "LOLICON", x = "a", sec = "RT_GS_CLOCKS" },
	{ key = "OVERCLOCK", x = "a", sec = "RT_GS_CLOCKS" }, { key = "NOPOWERL" }, { key = "DERIN" },
} },
{ id = "FPS", name = "RT_GN_FPS", cat = "PERF", topic = true, items = {
	{ key = "FRAMECAPPER30", x = "a", sec = "RT_GS_LIMIT" }, { key = "FRAMECAPPER20", x = "a", sec = "RT_GS_LIMIT" }, { key = "NOVSYNC", x = "a", sec = "RT_GS_LIMIT" },
	{ key = "FPSVITA", sec = "RT_GS_COUNTER" }, { key = "VITAFPS", sec = "RT_GS_COUNTER" }, { key = "VIBES", sec = "RT_GS_COUNTER" },
	{ key = "FRAMECOUNTER", sec = "RT_GS_COUNTER" },
} },
{ id = "CPUMEM", name = "RT_GN_CPUMEM", cat = "PERF", topic = true, items = {
	{ key = "CPUTWEAKS" }, { key = "CPUAFFCHANGER" }, { key = "COREUNLOCK" },
	{ key = "LOWMEMMODE" }, { key = "DMR" }, { key = "NOSHAREDFB" },
	{ key = "UNITYTWEAKS" },
} },
{ id = "PADS", name = "RT_GN_PADS", cat = "CONTROLS", topic = true, best = { "DS34VITA" }, items = {
	{ key = "DS34VITA", x = "a", sec = "RT_GS_DRIVER", note = "RT_G_DS34" }, { key = "VITACONTROL", x = "a", sec = "RT_GS_DRIVER", both = true }, { key = "REPAD", x = "a", sec = "RT_GS_DRIVER", both = true },
	{ key = "DS4VITA", x = "a", sec = "RT_GS_DRIVER", note = "RT_G_DS4" }, { key = "DS4VITAJAPANESE", x = "a", sec = "RT_GS_DRIVER", note = "RT_G_DS4J" }, { key = "DS3VITA", x = "a", sec = "RT_GS_DRIVER", note = "RT_G_DS3" },
	{ key = "VIXEN", x = "a", sec = "RT_GS_DRIVER", both = true }, { key = "MINIVITATV", sec = "RT_GS_TV" }, { key = "DUALSENSE", sec = "RT_GS_TV" },
	{ key = "DS3EXT", sec = "RT_GS_TV" }, { key = "DS4TOUCH", sec = "RT_GS_EXTRA" }, { key = "DSMOTION", sec = "RT_GS_EXTRA" },
	{ key = "VOLLIGHTBAR_DS4", sec = "RT_GS_EXTRA" }, { key = "DS4AMBI", sec = "RT_GS_EXTRA" },
} },
{ id = "OTHERPADS", name = "RT_GN_OTHERPADS", cat = "CONTROLS", topic = true, items = {
	{ key = "X1VITA", x = "a", sec = "RT_GS_DRIVER" }, { key = "8BIVITA", x = "a", sec = "RT_GS_DRIVER" }, { key = "NSCONTROLLER", x = "a", sec = "RT_GS_DRIVER" },
	{ key = "VIIMOTE", x = "a", sec = "RT_GS_DRIVER" }, { key = "CONSOLEDOCK", sec = "RT_GS_WIRED" }, { key = "TVIKEY", sec = "RT_GS_WIRED" },
} },
{ id = "STICKS", name = "RT_GN_STICKS", cat = "CONTROLS", topic = true, items = {
	{ key = "ANALOGSTICK4", x = "a", sec = "RT_GS_OFF" }, { key = "ANALOGSTICK5", x = "a", sec = "RT_GS_OFF" }, { key = "ANALOGSTICK", x = "a", sec = "RT_GS_OFF" },
	{ key = "ANALOGSTICK1", x = "a", sec = "RT_GS_OFF" }, { key = "ANALOGSTICK2", x = "a", sec = "RT_GS_OFF" }, { key = "ANALOGSTICK3", x = "a", sec = "RT_GS_OFF" },
	{ key = "ANALOGSENHANCER", x = "b", sec = "RT_GS_BETTER" }, { key = "ANALOGSENHANCER_MOD", x = "b", sec = "RT_GS_BETTER" },
} },
{ id = "BUTTONS", name = "RT_GN_BUTTONS", cat = "CONTROLS", topic = true, best = { "REVITA" }, items = {
	{ key = "REVITA", x = "a", sec = "RT_GS_REMAP", note = "RT_G_REVITA" }, { key = "REVITAEX", x = "a", sec = "RT_GS_REMAP", note = "RT_G_REVITAEX" }, { key = "REMAPSV2", x = "a", sec = "RT_GS_REMAP", note = "RT_G_REMAP2" },
	{ key = "REMAPSV", x = "a", sec = "RT_GS_REMAP", note = "RT_G_REMAP1" }, { key = "TURBOPAD", sec = "RT_GS_KEYS" }, { key = "MAFUINPUT", sec = "RT_GS_KEYS" },
	{ key = "PS4LINK", sec = "RT_GS_KEYS" }, { key = "TRIGGERREMAP", sec = "Touch" }, { key = "SYSDUALTOUCH", sec = "Touch" },
	{ key = "WDNR", sec = "Touch" }, { key = "WDNF", sec = "Touch" },
} },
{ id = "BTTURBO", name = "RT_GN_BTAUDIO", cat = "NETWORK", topic = true, best = { "BLUETOOTHTURBO" }, items = {
	{ key = "BLUETOOTHTURBO" }, { key = "BLUETOOTHTURBO_AAC", needs = "BLUETOOTHTURBO", note = "RT_G_AAC" }, { key = "BLUETOOTHTURBO_APTX", needs = "BLUETOOTHTURBO", note = "RT_G_APTX" },
	{ key = "BLUETOOTHTURBO_LDAC", needs = "BLUETOOTHTURBO", note = "RT_G_LDAC" }, { key = "VITABTFIX" },
} },
{ id = "WIFI", name = "RT_GN_WIFI", cat = "NETWORK", topic = true, items = {
	{ key = "WIFITURBO" }, { key = "VPNTURBO" }, { key = "INFINITENET" },
	{ key = "3GDISABLE" },
} },
{ id = "FTP", name = "RT_GN_FTP", cat = "NETWORK", topic = true, best = { "FTPEVERYWHERE" }, items = {
	{ key = "FTPEVERYWHERE", x = "a", note = "RT_G_FTPE" }, { key = "VITACOMPA", x = "a", note = "RT_G_VCOMP" }, { key = "VITACOMPANOSLEEP", x = "a", note = "RT_G_VCOMPNS" },
} },
{ id = "USBVIDEO", name = "RT_GN_USBVIDEO", cat = "NETWORK", topic = true, best = { "VITASTREAM" }, items = {
	{ key = "VITASTREAM", x = "a", sec = "RT_GS_USBVIDEO", note = "RT_G_VSTREAM" }, { key = "VITACAM", x = "a", sec = "RT_GS_USBVIDEO", note = "RT_G_VCAM" }, { key = "UDCDUVC", x = "a", sec = "RT_GS_USBVIDEO", note = "RT_G_UVC" },
	{ key = "UDCDUVCO", x = "a", sec = "RT_GS_USBVIDEO" }, { key = "UDCDUVCL", x = "a", sec = "RT_GS_USBVIDEO" }, { key = "VITC", x = "a", sec = "RT_GS_USBVIDEO" },
	{ key = "VITAPAD", x = "a", sec = "RT_GS_USBPAD" }, { key = "VITASTICK", x = "a", sec = "RT_GS_USBPAD" }, { key = "VITAKEYBOARD", x = "a", sec = "RT_GS_USBPAD" },
	{ key = "USBAUDIOMIDI", x = "a", sec = "RT_GS_USBPAD" }, { key = "VITADOCK", needs = "VITASTREAM", sec = "RT_GS_USBMORE" }, { key = "VITA2TVUSBFIX", sec = "RT_GS_USBMORE" },
	{ key = "USBDISABLE", sec = "RT_GS_USBMORE" },
} },
{ id = "MAC", name = "RT_GN_MAC", cat = "NETWORK", topic = true, best = { "RANDOMIZEMAC" }, items = {
	{ key = "RANDOMIZEMAC", x = "a", sec = "RT_GS_MACREAL" }, { key = "MACSPOOFER", x = "a", sec = "RT_GS_MACREAL" }, { key = "MACSPOOF", sec = "RT_GS_MACSEEN" },
	{ key = "MACADDRESSHIDDEN", sec = "RT_GS_MACSEEN" },
} },
{ id = "PRESENCE", name = "RT_GN_PRESENCE", cat = "NETWORK", topic = true, items = {
	{ key = "VITAPRESENCE" }, { key = "PLUGINRPC" }, { key = "PSVITAMQTT" },
} },
{ id = "STORAGESPEED", name = "RT_GN_STORAGE", cat = "STORAGE", topic = true, best = { "VITAMEMIO" }, items = {
	{ key = "VITAMEMIO", x = "a", sec = "RT_GS_DRIVE", note = "RT_G_MEMIO" }, { key = "TURBOSTORAGE", x = "a", sec = "RT_GS_DRIVE", note = "RT_G_TURBOST" }, { key = "VWMKDIR" },
	{ key = "IOSTAGING" },
} },
{ id = "SAVES", name = "RT_GN_SAVES", cat = "GAMES", topic = true, items = {
	{ key = "JAMAISVU", x = "a", sec = "RT_GS_STATES" }, { key = "DEJAVU", x = "a", sec = "RT_GS_STATES" }, { key = "RESAVEDATA" },
} },
{ id = "TROPHIES", name = "RT_GN_TROPHIES", cat = "GAMES", topic = true, items = {
	{ key = "TROPHAX" }, { key = "SCOREHAX" }, { key = "NOTROPHYMSG" },
} },
{ id = "PSPPS1", name = "RT_GN_PSPPS1", cat = "GAMES", topic = true, items = {
	{ key = "EF2UMAF", x = "a", sec = "RT_GS_EF0" }, { key = "EF2XMC", x = "a", sec = "RT_GS_EF0" }, { key = "NATIVERES" },
	{ key = "POCKETSTATION" }, { key = "PSPINET" }, { key = "ADRUSBENABLER" },
} },
{ id = "GAMEHELP", name = "RT_GN_GAMEHELP", cat = "GAMES", topic = true, items = {
	{ key = "FORCELANG" }, { key = "VITAJPOVERLAY" }, { key = "WALK" },
} },
{ id = "AUDIO", name = "RT_GN_AUDIO", cat = "SYSTEM", topic = true, items = {
	{ key = "MODALVOL" }, { key = "VOLUPROF" }, { key = "MONAURAL" },
	{ key = "NOAVLS" }, { key = "MUPREMIUM" }, { key = "VITASCROB" },
	{ key = "UACPSTV" },
} },
{ id = "DEV", name = "RT_GN_DEV", cat = "SYSTEM", topic = true, items = {
	{ key = "RAZORCONNECT" }, { key = "VSHPATCH" }, { key = "VIDEODBG" },
	{ key = "DEPLAYENABLER" }, { key = "ACIDDUMPER" }, { key = "FUCKPSSE" },
	{ key = "CIDSPOOF" },
} },
}
