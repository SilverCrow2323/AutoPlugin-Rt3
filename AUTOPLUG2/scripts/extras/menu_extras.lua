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

function reset_config()
	if os.message(T("MENU_EXTRAS_QUESTION_RESET_CONFIG"),1) != 1 then return end
	files.write("ur0:tai/config.txt.bak",files.read("ur0:tai/config.txt") or "")
	files.copy("resources/config/config.txt","ur0:tai/")
	tai.load()
	change = true
end

-- Vita plugins: the list, what is on this Vita, the options of the plugins
function plugins_menu()
	ui.menu(T("RT_PLUGINS"), function ()
		local news = tonumber(cont_global:get())
		local items = {
			{ head = T("HUB_INSTALL"), icon = ICON.install },
			{ text = T("RT_VIEW"), desc = T("HUB_MENU_DESC"), value = T("RT_N_PLUGINS",hub_count()), funct = autoplugin },
			{ text = T("RT_APPS_PLUGINS"), desc = T("RT_APPS_DESC"), funct = function () downloads(2) end },
			{ text = T("MENU_PSVITA_CHECK_ONLINE_PLUGINS"), desc = T("MENU_PSVITA_CHECK_ONLINE_PLUGINS_DESC"), value = news > 0 and "+"..news or nil, funct = psvita_plugins_online },
		}
		config_items(items, "manage")
		items[#items+1] = { head = T("RT_S_OPTIONS"), icon = ICON.options }
		items[#items+1] = { text = T("RT_QUICKMENU"), desc = T("RT_QUICKMENU_DESC"), funct = quickmenu_editor }
		items[#items+1] = { text = T("RT_S_START"), desc = T("RT_S_START_DESC"), funct = startup_menu }
		items[#items+1] = { text = T("RT_S_SCREEN"), desc = "Sharpscale, VitaBrightEX, CPU Tweaks", funct = screen_menu }
		items[#items+1] = { text = "SD2Vita", desc = T("RT_SD_MENU_DESC"), funct = sd2vita }
		return config_items(items, "files")
	end)
end

-- Apps and games: get them, then look after what is on the memory
function apps_menu()
	ui.menu(T("RT_APPGAMES"), function ()
		local items = {
			{ head = T("HUB_INSTALL"), icon = ICON.install },
			{ text = T("RT_APPS"), tag = "RECOMMENDED", desc = T("RT_APPS_DESC"), value = tostring(#apps), funct = function () downloads() end },
			{ text = T("RT_PBP"), desc = T("RT_PBP_DESC"), value = pbp_there() and T("YES") or T("NO"), funct = download_pbp },
			{ text = T("MENU_EXTRAS_DOWNLOAD_TSV"), desc = T("MENU_EXTRAS_INSTALL_DESC_DOWNLOAD_TSV"), funct = downloadtsv_callback },
		}
		if game.exists("PKGJ00000") then items[#items+1] = { text = T("MENU_EXTRAS_PKGJ_TITLE"), desc = T("MENU_EXTRAS_CUSTOM_PKG_CONFIG_DESC"), funct = config_pkgj } end
		items[#items+1] = { head = T("RT_S_HERE"), icon = ICON.vita }
		items[#items+1] = { text = T("RT_AM"), desc = T("RT_AM_DESC"), funct = app_manager }
		items[#items+1] = { text = "VPN", dev = true, desc = T("RT_VPN_DESC"), funct = vpn_menu }
		items[#items+1] = { text = T("RT_CARE"), desc = T("RT_CARE_DESC"), value = #care_guards() > 0 and "!" or nil, funct = care_menu }
		return items
	end)
end
