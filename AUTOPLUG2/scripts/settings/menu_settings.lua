--[[ 
	Autoinstall plugin

	Licensed by Creative Commons Attribution-ShareAlike 4.0
	http://creativecommons.org/licenses/by-sa/4.0/
	
	Dev: TheHeroeGAC
	Designed By Gdljjrod & DevDavisNunez.
	Collaborators: BaltazaR4 & Wzjk.
]]

--Funciones Settings
dofile("scripts/settings/lang_online.lua")
dofile("scripts/settings/change_lang.lua")
dofile("scripts/settings/change_font.lua")
dofile("scripts/settings/credits.lua")

function restore_config()
	if os.message(T("HUB_RESTORE_QUESTION"),1) != 1 then return end
	if tai.restore_backup() then
		change = true
		os.message(T("HUB_RESTORE_DONE"))
	else
		os.message(T("HUB_RESTORE_NONE"))
	end
end

local function yes(on) return on and T("YES") or T("NO") end

function menu_settings()
	ui.back()
	message_wait()
	local here, total = assets_count()
	local back = self_can_go_back()
	ui.menu(T("MENU_SETTINGS"), function ()
		local warn = ini.read(__PATH_INI,"WARNING","hide","0") != "1"
		local rows, out = {
			{ head = "About", icon = ICON.log },
			{ text = T("RT_NEWS"), desc = T("RT_NEWS_DESC"), value = tostring(#news_list()), funct = news_page },
			{ text = T("RT_KNOW"), desc = T("RT_KNOW_DESC"), value = tostring(#know_list()), funct = know_menu },
			{ text = T("RT_RP"), desc = T("RT_RP_DESC"), funct = report_menu },
			{ text = T("RT_CR"), desc = T("RT_CR_DESC"), value = APP_RELEASE, funct = credits_menu },
			{ head = T("RT_S_LANGUAGE"), icon = ICON.language },
			{ text = T("MENU_SETTINGS_CHANGE_LANGUAGE"), desc = T("MENU_SETTINGS_CHANGE_LANGUAGE_DESC"), value = __LANG, funct = change_lang },
			{ text = T("MENU_SETTINGS_LANG_ONLINE"), desc = T("MENU_SETTINGS_LANG_ONLINE_DESC"), funct = lang_online },
			{ text = T("MENU_SETTINGS_CHANGE_FONT"), desc = T("MENU_SETTINGS_CHANGE_FONT_DESC"), funct = change_font },
			{ text = T("RT_SET_SIZE"), desc = T("RT_SET_SIZE_DESC"), value = ui.size.." %", funct = function ()
				local n = 3
				for i=1, #ui.sizes do if ui.sizes[i] == ui.size then n = i % #ui.sizes + 1 end end
				ui.size = ui.sizes[n]
				ini.write(__PATH_INI,"LOOK","size",tostring(ui.size))
			end },
			{ head = T("RT_SET_THEME"), icon = ICON.look },
			{ text = T("RT_SET_THEME"), desc = T("RT_SET_THEME_DESC"), value = ui.name, funct = function ()
				local n = 1
				for i=1, #ui.themes do if ui.themes[i].id == ui.theme then n = i % #ui.themes + 1 end end
				ini.write(__PATH_INI,"LOOK","theme",ui.themes[n].id)
				ui.apply(ui.themes[n].id)
			end },
			{ text = T("RT_SET_INTRO"), desc = T("RT_SET_INTRO_DESC"), value = yes(ini.read(__PATH_INI,"LOOK","intro","1") == "1"), funct = function ()
				ini.write(__PATH_INI,"LOOK","intro",ini.read(__PATH_INI,"LOOK","intro","1") == "1" and "0" or "1")
			end },
			{ text = T("RT_SET_WAVE"), desc = T("RT_MOTION_DESC"), value = T("RT_MOTION_"..motion.kind:upper()), funct = function ()
				local n = 1
				for i=1, #motion.kinds do if motion.kinds[i] == motion.kind then n = i % #motion.kinds + 1 end end
				motion.set(motion.kinds[n])
				ini.write(__PATH_INI,"LOOK","motion",motion.kind)
			end },
			{ text = T("RT_SFX"), desc = T("RT_SFX_DESC"), value = T("RT_SFX_"..sfx.level), funct = function ()
				sfx.set((sfx.level+1) % 4)
				ini.write(__PATH_INI,"LOOK","sfx",tostring(sfx.level))
				sfx.play("ok")
			end },
			{ text = T("RT_SET_SNOW"), desc = T("RT_SET_SNOW_DESC"), value = yes(ini.read(__PATH_INI,"LOOK","snow","1") == "1"), funct = function ()
				local on = ini.read(__PATH_INI,"LOOK","snow","1") != "1"
				ini.write(__PATH_INI,"LOOK","snow",on and "1" or "0")
				snow = on and month == 12 and day >= 20 and day <= 25
			end },
			{ text = T("RT_SET_WARNING"), desc = T("RT_SET_WARNING_DESC"), value = yes(warn), funct = function ()
				ini.write(__PATH_INI,"WARNING","hide",warn and "1" or "0")
			end },
			{ head = T("RT_PLUGINS"), icon = ICON.options },
			{ text = T("RT_SET_LAB"), dev = true, desc = T("RT_SET_LAB_DESC"), value = yes(lab_on()), funct = function () lab_set(not lab_on()) end },
			{ text = T("RT_VIEW"), desc = T("RT_VIEW_DESC"), value = view_name(), funct = view_next },
			{ text = T("RT_ORDER"), desc = T("RT_ORDER_DESC"), value = order_name(), funct = order_next },
			{ text = T("RT_SET_UPDATE"), desc = T("MENU_SETTINGS_AUTOUPDATE_DESC"), value = yes(__UPDATE == 1), funct = function ()
				__UPDATE = 1 - __UPDATE
				_update = yes(__UPDATE == 1)
				write_config()
			end },
			{ text = T("RT_SET_FIX"), desc = T("RT_SET_FIX_DESC"), value = yes(__AUTO == 1), funct = function ()
				__AUTO = 1 - __AUTO
				_autotai = yes(__AUTO == 1)
				write_config()
			end },
			{ head = T("RT_S_UPDATES"), icon = ICON.network },
			{ text = T("RT_SET_SELF"), desc = T("RT_SET_SELF_DESC"), value = yes(__SELF), funct = function ()
				__SELF = not __SELF
				update_set("self",__SELF)
			end },
			{ text = T("RT_SET_APPS"), desc = T("RT_SET_APPS_DESC"), value = yes(__APPS), funct = function ()
				__APPS = not __APPS
				update_set("apps",__APPS)
			end },
			{ text = T("RT_SET_NOW"), desc = T("RT_SET_NOW_DESC"), value = APP_RELEASE, funct = update_now },
			back and { text = T("RT_UP_BACK"), desc = T("RT_UP_BACK_DESC"), funct = self_go_back } or false,
			{ head = T("RT_S_FILES"), icon = ICON.files },
			{ text = T("RT_ALL"), desc = T("RT_ALL_DESC"), value = here.." / "..total, funct = function ()
				assets_all()
				here, total = assets_count()
			end },
			{ text = T("RT_SET_CACHE"), desc = T("RT_SET_CACHE_DESC"), value = am_text(tonumber((files.size("ux0:data/AUTOPLUGRT/vpks"))) or 0), funct = function ()
				files.delete("ux0:data/AUTOPLUGRT/vpks/")
				files.mkdir("ux0:data/AUTOPLUGRT/vpks/")
			end },
		}, {}
		for i=1, #rows do if rows[i] then out[#out+1] = rows[i] end end
		return out
	end)
end
