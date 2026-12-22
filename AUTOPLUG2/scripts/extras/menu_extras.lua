--[[ 
	Autoinstall plugin

	Licensed by Creative Commons Attribution-ShareAlike 4.0
	http://creativecommons.org/licenses/by-sa/4.0/
	
	Dev: TheHeroeGAC
	Designed By Gdljjrod & DevDavisNunez.
	Collaborators: BaltazaR4 & Wzjk.
]]

--Funciones EXTRAS
dofile("scripts/extras/quickmenu.lua")
dofile("scripts/extras/pkgj.lua")
dofile("scripts/extras/customsplash.lua")
dofile("scripts/extras/translate.lua")
dofile("scripts/extras/autoboot.lua")

function menu_extras()
	ui.menu(T("RT_TOOLS"), function ()
		local sd = tai.find("KERNEL","storagemgr.skprx") and "MENU_PSVITA_CONFIGURE_SD2VITA" or "MENU_PSVITA_INSTALL_SD2VITA"
		local items = {
			{ text = T("MENU_PSVITA_CHECK_ONLINE_PLUGINS"), desc = T("MENU_PSVITA_CHECK_ONLINE_PLUGINS_DESC"), value = tonumber(cont_global:get()) > 0 and cont_global:get() or nil, funct = psvita_plugins_online },
			{ text = T(sd), desc = T("MENU_PSVITA_INSTALL_SD2VITA_DESC"), funct = sd2vita },
			{ text = T("MENU_EXTRAS_DOWNLOAD_TSV"), desc = T("MENU_EXTRAS_INSTALL_DESC_DOWNLOAD_TSV"), funct = downloadtsv_callback },
		}
		if game.exists("PKGJ00000") then items[#items+1] = { text = T("MENU_EXTRAS_PKGJ_TITLE"), desc = T("MENU_EXTRAS_CUSTOM_PKG_CONFIG_DESC"), funct = config_pkgj } end
		items[#items+1] = { text = T("MENU_EXTRAS_RESET_CONFIG"), desc = T("MENU_EXTRAS_INSTALL_DESC_RESET_CONFIG"),
			funct = function ()
				if os.message(T("MENU_EXTRAS_QUESTION_RESET_CONFIG"),1) == 1 then
					files.write("ur0:tai/config.txt.bak",files.read("ur0:tai/config.txt") or "")
					files.copy("resources/config/config.txt","ur0:tai/")
					tai.load()
					change = true
				end
			end }
		return items
	end)
end
