--[[ 
	Autoinstall plugin

	Licensed by Creative Commons Attribution-ShareAlike 4.0
	http://creativecommons.org/licenses/by-sa/4.0/
	
	Dev: TheHeroeGAC
	Designed By Gdljjrod & DevDavisNunez.
	Collaborators: BaltazaR4 & Wzjk.
]]

--Plugins!!!
dofile("scripts/psvita/catalog.lua")
dofile("plugins/plugins.lua")
plugins_sort()

--Funciones PSVITA
dofile("scripts/psvita/sd2vita.lua")
dofile("scripts/psvita/bootmenu.lua")
dofile("scripts/psvita/installer.lua")
dofile("scripts/psvita/assets.lua")
dofile("scripts/psvita/groups.lua")
groups_build()
dofile("scripts/psvita/pmanager.lua")
dofile("scripts/psvita/configedit.lua")
dofile("scripts/psvita/check.lua")
dofile("scripts/psvita/zeppelin.lua")
dofile("scripts/psvita/status.lua")
dofile("scripts/psvita/autoplugin.lua")
dofile("scripts/psvita/plugins_online.lua")
dofile("scripts/extras/nearest.lua")
dofile("scripts/qr.lua")
dofile("scripts/psvita/info.lua")
dofile("scripts/psvita/games.lua")
dofile("scripts/psvita/menu_personalize.lua")
