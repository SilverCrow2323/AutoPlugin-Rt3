--[[ 
	Autoinstall plugin

	Licensed by Creative Commons Attribution-ShareAlike 4.0
	http://creativecommons.org/licenses/by-sa/4.0/
	
	Dev: TheHeroeGAC
	Designed By Gdljjrod & DevDavisNunez.
	Collaborators: BaltazaR4 & Wzjk.
]]

--Activamos Paleta de Colores Precargados
color.loadpalette()
dofile("scripts/settings_file.lua")

snd = sound.load("ux0:data/AUTOPLUGRT/bg/bg.mp3",1) or sound.load("ux0:data/AUTOPLUGRT/bg/bg.ogg")
-- An error in the intro must never keep the app from starting
if ini.read("ux0:data/AUTOPLUGRT/config.ini","LOOK","intro","1") == "1" then
	pcall(dofile,"scripts/intro.lua")
	collectgarbage("collect")	-- gives back the memory of its pictures
else splash.zoom("imgs/splash.png") end

--Imagen de Fondo
back = image.load("imgs/back1.png")
back2 = image.load("imgs/back2.png")

dofile("git/shared.lua")

-- An update that was left half way goes on from where it was; one that does not start makes way for the old version
if files.exists("ux0:data/AUTOPLUGRT/updates/apply.lua") then
	dofile("ux0:data/AUTOPLUGRT/updates/apply.lua")
	if update_resume() then os.restart() os.delay(3000) end
end
files.delete("ux0:data/AUTOPLUGRT/updates/self.txt")
files.delete("ux0:data/AUTOPLUGRT/updates/apps.txt")
files.delete("ux0:data/AUTOPLUGRT/updates/news.txt")

PLUGINS_PORT = channel.new("PLUGINS_PORT")
cont_global = atomic.new(0)
PLUGINS_PORT:push(cont_global)
NET_BACK, NET_FRONT = atomic.new(0), atomic.new(0)	-- who is using the network: see scripts/net.lua
-- one box each: the order cannot be mistaken. They have a name of their own because a box that nobody holds can be
-- thrown away before the thread opens it, and then the thread waits for ever
BACK_PORT, FRONT_PORT = channel.new("NET_BACK"), channel.new("NET_FRONT")
BACK_PORT:push(NET_BACK)
FRONT_PORT:push(NET_FRONT)
files.delete("ux0:data/AUTOPLUGRT/updates/thread.txt")
dofile("scripts/net.lua")
net_guard(NET_FRONT,NET_BACK)
THIDS = thread.new("scripts/thread/thread_plugins.lua")

if files.exists("ux0:/app/ONEUPDATE") then
	game.delete("ONEUPDATE") -- Exists delete update app
end

--Creamos nuestra carpeta principal de Trabajo
files.mkdir("ux0:data/AUTOPLUGRT/")
__PATH_INI    = "ux0:data/AUTOPLUGRT/config.ini"

--Sprites para Botones
buttonskey = image.load("imgs/buttons.png",20,20)
buttonskey2 = image.load("imgs/buttons2.png",20,20)
buttonskey3 = image.load("imgs/buttons3.png",35,25)

__LANG = ini.read(__PATH_INI,"LANGUAGE","lang","")
if __LANG == "" then __LANG = os.language() end
dofile("scripts/language.lua")

if snd then
	sound.loop(snd)
	snd:play(1)
end

dofile("addons/motion.lua")
dofile("addons/homefx.lua")
dofile("scripts/commons.lua")
dofile("scripts/report.lua")
rt_trail_start()
dofile("scripts/scroll.lua")
dofile("scripts/ui.lua")
os.message, os.dialog = ui.message, ui.dialog	-- the engine's own windows let long texts out
dofile("scripts/sfx.lua")
ui.load()

-- Loading font
files.mkdir("ux0:data/AUTOPLUGRT/font/")
fnt,type_fnt = nil, __FONT_TYPE_PGF
__FONT = ini.read(__PATH_INI,"FONT","font","")

if __FONT != "" then
	if __FONT == "font.pvf" then
		font.setdefault(__FONT_TYPE_PVF)
		type_fnt = __FONT_TYPE_PVF
	else
		fnt = font.load("ux0:data/AUTOPLUGRT/font/"..__FONT)
		if fnt then
			font.setdefault(fnt)
			type_fnt = font.type(fnt)
		end
	end
else
	if __LANG == "POLISH" then
		font.setdefault(__FONT_TYPE_PVF)
		type_fnt = __FONT_TYPE_PVF
	end
end

if __LANG == "CHINESE_T" or __LANG == "CHINESE_S" or __LANG == "TURKISH" then
	if not files.exists("ux0:data/AUTOPLUGRT/font/font.pgf") then
		if back then back:blit(0,0) end
			message_wait(LANGUAGE["CHINESE_FONT_DOWNLOAD"])
		os.delay(500)
		__file = "font.pgf"
			http.download(string.format("https://raw.githubusercontent.com/%s/%s/master/font/font.pgf", APP_REPO, APP_PROJECT), "ux0:data/AUTOPLUGRT/font/font.pgf")
		__file = ""
	end
	if not fnt then
		fnt, __FONT = font.load("ux0:data/AUTOPLUGRT/font/font.pgf"), "font.pgf"
		if fnt then
			font.setdefault(fnt)
			type_fnt = font.type(fnt)
		end
	end
end

if os.access() == 0 then
	if back then back:blit(0,0) end
	screen.flip()
	os.message(LANGUAGE["STRING_UNSAFE_MODE"])
	os.exit()
end

__AUTO = tonumber(ini.read(__PATH_INI,"TAI","auto","1"))
if __AUTO == 1 then _autotai = LANGUAGE["YES"] else _autotai = LANGUAGE["NO"] end

__UPDATE = tonumber(ini.read(__PATH_INI,"UPDATE","update","1"))
_update = LANGUAGE["NO"]
if __UPDATE == 1 then
	_update = LANGUAGE["YES"]
end
write_config()

dofile("scripts/tai.lua")
tai.load()
CONFIG_START = table.concat(tai.raw or {},"\n")

if tai.find("KERNEL", "sharpscale.skprx") and not tai.check("!AKRK00005") then
	tai.putBeforeSection("ALL","*!AKRK00005")
	tai.sync()
	change = true
	if back then back:blit(0,0) end
	screen.flip()
	os.message(LANGUAGE["REPAIR_CONFIG_SHARPSCALE"])
end

-- A config.txt without HENkaku is repaired by tai.sync(), which tells the user
if not tai.hasHenkakuVariant() then
	if back then back:blit(0,0) end
	screen.flip()
	if tai.sync() then change = true end
end

dofile("scripts/psvita/history.lua")
dofile("scripts/psvita/menu_psvita.lua")
dofile("scripts/psp/psp.lua")
dofile("scripts/psp/adrenaline.lua")
dofile("scripts/psp/setup.lua")
dofile("scripts/extras/menu_extras.lua")
dofile("scripts/settings/menu_settings.lua")
dofile("scripts/extras/downloads.lua")
dofile("scripts/extras/jpoverlay.lua")
dofile("scripts/extras/apps.lua")
dofile("scripts/extras/installers.lua")
dofile("scripts/extras/appcard.lua")
dofile("scripts/update.lua")
dofile("scripts/extras/appmanager.lua")
dofile("scripts/extras/uma0.lua")
dofile("scripts/extras/care.lua")
dofile("scripts/extras/toolkit.lua")
-- Save data created by UMAO! bubbles is backed up on the next AutoPlugin Rt:3 start.
-- A failed backup must never prevent the rest of the app from opening.
local save_ok, save_made, save_failed = pcall(saves_auto_backup)
if not save_ok then rt_log("save backup: "..tostring(save_made)) end
dofile("scripts/extras/notes.lua")
dofile("scripts/extras/newsfiles.lua")
dofile("scripts/extras/catalognews.lua")
dofile("scripts/extras/newsletter.lua")
dofile("scripts/extras/vpn.lua")
dofile("scripts/extras/lab.lua")
dofile("scripts/extras/updates.lua")
dofile("scripts/extras/quick.lua")
dofile("scripts/extras/finder.lua")
dofile("scripts/extras/restart.lua")
dofile("scripts/homes.lua")
-- what came after this version of the app
dofile("scripts/feed.lua")
feed_apply()


-- Shown after the logo until the user asks not to see it again
if ini.read(__PATH_INI,"WARNING","hide","0") != "1" then
	warning_page()
end
first_page()
news_start()
history_start()

care_start()
check_start()
conflicts_start()
zeppelin_start()
deploy_start()
pcall(livearea_pictures)
update_welcome()
crash_notice()

--Main Cycle
-- An error in a page does not close the app: it is written down and the home page comes back
report_guard(function () dofile("menu.lua") end)
