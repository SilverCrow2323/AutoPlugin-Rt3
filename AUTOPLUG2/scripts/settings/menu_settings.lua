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

-- One step along a list of choices, both ways
local function other(list, is, way)
	for i=1, #list do if is(list[i]) then return list[(i-1+way) % #list + 1] end end
	return list[1]
end
local function look(key, default) return ini.read(__PATH_INI,"LOOK",key,default) end
local function keep(key, value) ini.write(__PATH_INI,"LOOK",key,tostring(value)) end
local VPKS = "ux0:data/AUTOPLUGRT/vpks"

function menu_settings()
	ui.back()
	message_wait()
	local here, total = assets_count()
	local back = self_can_go_back()
	ui.menu(T("MENU_SETTINGS"), function ()
		local warn, intro, snows = ini.read(__PATH_INI,"WARNING","hide","0") != "1", look("intro","1") == "1", look("snow","1") == "1"
		local rows, out = {
			{ head = T("RT_S_LANGUAGE"), icon = ICON.language },
			{ text = T("MENU_SETTINGS_CHANGE_LANGUAGE"), desc = T("MENU_SETTINGS_CHANGE_LANGUAGE_DESC"), value = __LANG, funct = change_lang },
			{ text = T("MENU_SETTINGS_LANG_ONLINE"), desc = T("MENU_SETTINGS_LANG_ONLINE_DESC"), funct = lang_online },
			{ text = T("MENU_SETTINGS_CHANGE_FONT"), desc = T("MENU_SETTINGS_CHANGE_FONT_DESC"), value = font_name(), funct = change_font },
			{ text = T("RT_SET_SIZE"), desc = T("RT_SET_SIZE_DESC"), value = ui.size.." %", step = function (way)
				ui.size = other(ui.sizes, function (n) return n == ui.size end, way)
				keep("size",ui.size)
			end },

			{ head = T("RT_S_STYLE"), icon = ICON.look },
			{ text = T("RT_SET_THEME"), desc = T("RT_SET_THEME_DESC"), value = ui.name, step = function (way)
				local t = other(ui.themes, function (t) return t.id == ui.theme end, way)
				keep("theme",t.id)
				ui.apply(t.id)
			end },
			{ text = T("RT_SET_WAVE"), desc = T("RT_MOTION_DESC"), value = T("RT_MOTION_"..motion.kind:upper()), step = function (way)
				motion.set(other(motion.kinds, function (k) return k == motion.kind end, way))
				keep("motion",motion.kind)
			end },
			{ text = T("RT_SET_INTRO"), desc = T("RT_SET_INTRO_DESC"), on = intro, funct = function () keep("intro",intro and "0" or "1") end },
			{ text = T("RT_SFX"), desc = T("RT_SFX_DESC"), on = sfx.level > 0, funct = function ()
				sfx.set(sfx.level > 0 and 0 or 2)
				keep("sfx",sfx.level)
				sfx.play("ok")
			end },
			{ text = T("RT_SET_SNOW"), desc = T("RT_SET_SNOW_DESC"), on = snows, funct = function ()
				keep("snow",snows and "0" or "1")
				snow = not snows and month == 12 and day >= 20 and day <= 25
			end },

			{ head = T("RT_S_AUTOUP"), icon = ICON.network },
			{ text = "AutoPlugin Rt:3rd", desc = T("RT_SET_SELF_DESC"), on = __SELF, funct = function ()
				__SELF = not __SELF
				update_set("self",__SELF)
			end },
			{ text = T("RT_W_PLUGINS"), desc = T("RT_SET_PLUGINS_DESC"), on = __UPDATE == 1, funct = function ()
				__UPDATE = 1 - __UPDATE
				write_config()
			end },
			{ text = T("RT_W_APPS"), desc = T("RT_SET_APPS_DESC"), on = __APPS, funct = function ()
				__APPS = not __APPS
				update_set("apps",__APPS)
			end },

			{ head = T("RT_S_LIST"), icon = ICON.options },
			{ text = T("RT_SET_VIEW"), desc = T("RT_VIEW_DESC"), value = view_name(), step = view_step },
			{ text = T("RT_ORDER"), desc = T("RT_ORDER_DESC"), value = order_name(), step = order_step },
			{ text = T("RT_SET_LAB"), dev = true, desc = T("RT_SET_LAB_DESC"), on = lab_on(), funct = function () lab_set(not lab_on()) end },

			{ text = T("RT_SET_OLD"), desc = T("RT_SET_OLD_DESC"), on = old_on(), funct = function () old_set(not old_on()) end },

			{ head = T("RT_S_APP"), icon = ICON.system },
			{ text = T("RT_SET_FIX"), desc = T("RT_SET_FIX_DESC"), on = __AUTO == 1, funct = function ()
				__AUTO = 1 - __AUTO
				write_config()
			end },
			{ text = T("RT_SET_WARNING"), desc = T("RT_SET_WARNING_DESC"), on = warn, funct = function () ini.write(__PATH_INI,"WARNING","hide",warn and "1" or "0") end },

			{ head = T("RT_S_MANUAL"), icon = ICON.install },
			{ text = "AutoPlugin Rt:3rd", desc = T("RT_NOW_SELF"), value = APP_RELEASE, funct = update_self_now },
			{ text = T("RT_W_PLUGINS"), desc = T("RT_NOW_PLUGINS"), funct = psvita_plugins_online },
			{ text = T("RT_W_APPS"), desc = T("RT_NOW_APPS"), funct = update_apps_now },
			{ text = T("RT_ALL"), desc = T("RT_ALL_DESC"), value = here.." / "..total, funct = function ()
				assets_all()
				here, total = assets_count()
			end },
			{ text = T("RT_SET_CACHE"), desc = T("RT_SET_CACHE_DESC"), value = am_text(tonumber((files.size(VPKS))) or 0), funct = function ()
				files.delete(VPKS.."/")
				files.mkdir(VPKS.."/")
			end },
			back and { text = T("RT_UP_BACK"), desc = T("RT_UP_BACK_DESC"), funct = self_go_back } or false,

			{ head = "Info & About", icon = ICON.log },
			{ text = T("RT_NEWS"), desc = T("RT_NEWS_DESC"), value = tostring(#news_list()), funct = news_page },
			{ text = T("RT_KNOW"), desc = T("RT_KNOW_DESC"), value = tostring(#know_list()), funct = know_menu },
			{ text = T("RT_RP"), desc = T("RT_RP_DESC"), funct = report_menu },
			{ text = T("RT_CR"), desc = T("RT_CR_DESC"), value = APP_RELEASE, funct = credits_menu },
		}, {}
		for i=1, #rows do if rows[i] then out[#out+1] = rows[i] end end
		lab_rows(out)
		return out
	end)
end
