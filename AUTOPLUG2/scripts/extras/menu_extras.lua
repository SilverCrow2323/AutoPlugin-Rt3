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

-- One page for each thing that people come here to do. What serves once in a while is one step further in

-- What is wrong in the config files, whichever of the two kinds it is
local function check_all()
	if #config_check() > 0 then check_menu() elseif #config_conflicts() + #config_maybe() > 0 then conflicts_menu() else ui.say(T("RT_CK_OK")) end
end
function config_menu() ui.menu(T("RT_H_CONFIG"), function () return config_items({}) end) end

function plugins_menu()
	ui.menu(T("RT_H_PLUGINS"), function ()
		local news, bad = tonumber(cont_global:get()), #config_check() + #config_conflicts()
		return {
			{ text = T("RT_GL"), desc = T("RT_GL_D"), funct = goals_page },
			{ head = T("HUB_INSTALL"), icon = ICON.install },
			{ text = T("RT_VIEW"), desc = T("HUB_MENU_DESC"), value = T("RT_N_PLUGINS",hub_count()), funct = autoplugin },
			{ text = T("RT_APPS_PLUGINS"), desc = T("RT_IN_DESC"), funct = installers_page },
			{ text = T("MENU_PSVITA_CHECK_ONLINE_PLUGINS"), desc = T("MENU_PSVITA_CHECK_ONLINE_PLUGINS_DESC"), value = news > 0 and "+"..news or nil, funct = psvita_plugins_online },
			{ head = T("RT_S_HERE"), icon = ICON.vita },
			{ text = T("UNINSTALLP_TITLE"), desc = T("HUB_MANAGER_DESC"), value = lines_on(), funct = pluginsmanager },
			{ text = T("RT_H_CHECK"), desc = T("RT_H_CHECK_D"), value = tostring(bad), tint = bad > 0 and ui.red or nil, funct = check_all },
			{ text = T("RT_TM"), desc = T("RT_TM_D"), value = tostring(#history_list()), funct = history_page },
			{ text = T("RT_PF"), desc = T("RT_PF_DESC"), value = tostring(#profiles_list()), funct = profiles_menu },
			{ text = T("RT_H_CONFIG"), desc = T("RT_H_CONFIG_D"), funct = config_menu },
		}
	end)
end

local function pkgj_menu()
	ui.menu("PKGj", function ()
		local out = { { text = T("MENU_EXTRAS_DOWNLOAD_TSV"), desc = T("MENU_EXTRAS_INSTALL_DESC_DOWNLOAD_TSV"), funct = downloadtsv_callback } }
		if game.exists("PKGJ00000") then out[2] = { text = T("MENU_EXTRAS_PKGJ_TITLE"), desc = T("MENU_EXTRAS_CUSTOM_PKG_CONFIG_DESC"), funct = config_pkgj } end
		return out
	end)
end
function apps_menu()
	ui.menu(T("RT_H_APPS"), {
		{ head = T("HUB_INSTALL"), icon = ICON.install },
		{ text = T("RT_APPS"), desc = T("RT_APPS_DESC"), value = tostring(#apps), funct = function () downloads() end },
		{ text = "PKGj", desc = T("MENU_EXTRAS_INSTALL_DESC_DOWNLOAD_TSV"), funct = pkgj_menu },
		{ head = T("RT_S_HERE"), icon = ICON.vita },
		{ text = T("RT_AM"), desc = T("RT_AM_DESC"), funct = app_manager },
	})
end

function psp_home()
	ui.menu("PSP", function ()
		local kind, state = booter_look()
		return {
			{ head = T("RT_SU"), icon = ICON.rocket },
			{ text = T("RT_SU_V7"), desc = T("RT_SU_V7_D"), icon = ICON.disc, funct = function () setup_page(SETUPS[1]) end },
			{ text = T("RT_SU_V8"), desc = T("RT_SU_V8_D"), icon = ICON.disc, funct = function () setup_page(SETUPS[2]) end },
			{ text = T("RT_SU_ARK"), desc = T("RT_SU_ARK_D"), icon = ICON.disc, funct = function () setup_page(SETUPS[3]) end },
			{ head = "Adrenaline", icon = ICON.disc },
			{ text = "AdrBubbleBooter", desc = T("RT_BB_D"), icon = ICON.psp, value = T(state == "on" and "HUB_STATE_ON" or "HUB_STATE_OFF"), funct = booter_page },
			{ text = T("RT_ADR"), desc = T("RT_ADR_DESC"), value = adrenaline_here(), funct = adrenaline_page },
			{ text = T("RT_PSP"), desc = T("RT_PSP_DESC"), funct = psp_menu },
			{ text = T("RT_PBP"), desc = T("RT_PBP_DESC"), value = T(pbp_there() and "HUB_STATE_ON" or "HUB_STATE_OFF"), funct = download_pbp },
		}
	end)
end

-- The workshop: the memories, what makes the console faster or nicer, how to try and how to understand it
function console_menu()
	ui.menu(T("RT_H_CONSOLE"), function ()
		local guards, out = #care_guards(), {}
		local function add(it) out[#out+1] = it end
		add{ head = T("RT_H_MEMORY"), icon = ICON.memory }
		add{ text = "SD2Vita", desc = T("RT_SD_MENU_DESC"), funct = sd2vita }
		if files.exists("ur0:tai/storagemgr.skprx") then add{ text = "StorageMgr", desc = T("RT_TK_MGR_D"), value = "storage_config.txt", funct = sd_config_editor } end
		if files.exists("ur0:tai/yamt.skprx") then add{ text = "YAMT", desc = T("RT_TK_YAMT_D"), value = T(yamt_state() == "on" and "HUB_STATE_ON_SHORT" or "HUB_LINE_OFF"), funct = yamt_editor } end
		add{ text = T("RT_TK_SAVES"), desc = T("RT_TK_SAVES_D"), funct = saves_menu }
		add{ text = T("RT_CARE"), desc = T("RT_CARE_DESC"), value = guards > 0 and "! "..guards or nil, funct = care_menu }
		add{ head = T("RT_TK_TUNE"), icon = ICON.speed }
		add{ text = T("RT_S_SCREEN"), desc = "Sharpscale, VitaBrightEX, CPU Tweaks", funct = screen_menu }
		add{ text = T("RT_S_START"), desc = T("RT_S_START_DESC"), funct = startup_menu }
		add{ text = T("RT_QUICKMENU"), desc = T("RT_QUICKMENU_DESC"), funct = quickmenu_editor }
		add{ text = "QuickLauncher", desc = T("RT_QL_DESC").."\n"..QUICKLAUNCHER, value = quicklauncher_value(), funct = quicklauncher_menu }
		add{ text = T("RT_TF"), desc = T("RT_TF_D"), funct = textconfig_menu }
		add{ text = "VPN", dev = true, desc = T("RT_VPN_DESC"), funct = vpn_menu }
		add{ head = T("RT_TK_TEST"), icon = ICON.log }
		add{ text = T("RT_TK_SPEED"), desc = T("RT_TK_SPEED_D"), funct = speed_menu }
		add{ text = T("RT_ZK_REPORT"), desc = T("RT_ZK_REPORT_D"), funct = zeppelin_report }
		add{ text = T("RT_TK_LOGS"), desc = T("RT_TK_LOGS_D"), funct = logs_menu }
		add{ text = T("RT_KNOW"), desc = T("RT_KNOW_DESC"), value = know_done().." / "..#know_list(), funct = know_menu }
		return out
	end)
end
