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

local function switch(text, desc, on, funct) return { text = text, desc = desc, on = on, funct = funct } end

local function updates_menu()
	ui.menu(T("RT_H_UPDATES"), function ()
		return {
			{ head = T("RT_S_MANUAL"), icon = ICON.install },
			{ text = "AutoPlugin Rt:3", desc = T("RT_NOW_SELF"), value = APP_RELEASE, funct = update_self_now },
			{ text = T("RT_W_PLUGINS"), desc = T("RT_NOW_PLUGINS"), funct = psvita_plugins_online },
			{ text = T("RT_W_APPS"), desc = T("RT_NOW_APPS"), funct = update_apps_now },
			{ head = T("RT_S_AUTOUP"), icon = ICON.network },
			switch("AutoPlugin Rt:3",T("RT_SET_SELF_DESC"),__SELF,function ()
				__SELF = not __SELF
				update_set("self",__SELF)
			end),
			switch(T("RT_W_PLUGINS"),T("RT_SET_PLUGINS_DESC"),__UPDATE == 1,function ()
				__UPDATE = 1 - __UPDATE
				write_config()
			end),
			switch(T("RT_W_APPS"),T("RT_SET_APPS_DESC"),__APPS,function ()
				__APPS = not __APPS
				update_set("apps",__APPS)
			end),
			{ head = "AutoPlugin Rt:3  "..APP_RELEASE, icon = ICON.system },
			{ text = T("RT_UP_CHANGE"), desc = T("RT_UP_CHANGE_DESC"), funct = self_change_page },
		}
	end)
end

local function more_menu()
	ui.back()
	message_wait()
	local here, total = assets_count()
	ui.menu(T("RT_H_MORE"), function ()
		local warn = ini.read(__PATH_INI,"WARNING","hide","0") != "1"
		return {
			{ head = T("RT_S_LIST"), icon = ICON.options },
			{ text = T("RT_SET_LAB"), dev = true, desc = T("RT_SET_LAB_DESC"), on = lab_on(), funct = function () lab_set(not lab_on()) end },
			switch(T("RT_SET_OLD"),T("RT_SET_OLD_DESC"),old_on(),function () old_set(not old_on()) end),
			{ head = T("RT_S_APP"), icon = ICON.system },
			switch(T("RT_SET_FIX"),T("RT_SET_FIX_DESC"),__AUTO == 1,function ()
				__AUTO = 1 - __AUTO
				write_config()
			end),
			switch(T("RT_SET_WARNING"),T("RT_SET_WARNING_DESC"),warn,function () ini.write(__PATH_INI,"WARNING","hide",warn and "1" or "0") end),
			{ text = T("MENU_SETTINGS_LANG_ONLINE"), desc = T("MENU_SETTINGS_LANG_ONLINE_DESC"), funct = lang_online },
			{ head = T("HUB_CAT_STORAGE"), icon = ICON.files },
			{ text = T("RT_ALL"), desc = T("RT_ALL_DESC"), value = here.." / "..total, funct = function ()
				assets_all()
				here, total = assets_count()
			end },
			{ text = T("RT_SET_CACHE"), desc = T("RT_SET_CACHE_DESC"), value = am_text(tonumber((files.size(VPKS))) or 0), funct = function ()
				if not ui.sure(T("RT_SET_CACHE"),T("RT_SET_CACHE_DESC")) then return end
				files.delete(VPKS.."/")
				files.mkdir(VPKS.."/")
			end },
		}
	end)
end

-- Which button does what. Two functions exchange their buttons: none stays without
local ACTIONS = { { "accept", "RT_KEY_OK", "check" }, { "cancel", "RT_KEY_BACK", "exit" }, { "triangle", "RT_KEY_CARD", "card" }, { "square", "RT_KEY_MORE", "tiles" },
	{ "l", "RT_KEY_L", "move" }, { "r", "RT_KEY_R", "move" }, { "start", "RT_KEY_START", "options" }, { "select", "RT_KEY_SELECT", "rocket" } }
function keys_menu()
	ui.menu(T("RT_KEYS"), function ()
		local out = { { head = T("RT_KEYS_FACE"), icon = ICON.controls } }
		for i=1, #ACTIONS do
			local a = ACTIONS[i]
			if i == 5 then out[#out+1] = { head = T("RT_KEYS_OTHER"), icon = ICON.controls } end
			out[#out+1] = { text = T(a[2]), desc = T("RT_KEYS_SWAP"), icon = ICON[a[3]], value = input.names[input.button(a[1])], step = function (way) input.step(a[1],way) end }
		end
		out[#out+1] = { head = T("HUB_RESTORE"), icon = ICON.refresh }
		out[#out+1] = { text = T("RT_KEYS_RESET"), desc = T("RT_KEYS_RESET_DESC"), icon = ICON.refresh, funct = function () if ui.sure(T("RT_KEYS_RESET"),T("RT_KEYS_RESET_DESC")) then input.usual() end end }
		return out
	end)
end

-- What people change, on one page; the rest behind two doors
function menu_settings()
	ui.menu(T("RT_H_SETTINGS"), function ()
		local intro = look("intro","1") == "1"
		local out = {
			{ head = T("RT_S_LANGUAGE"), icon = ICON.language },
			{ text = T("MENU_SETTINGS_CHANGE_LANGUAGE"), desc = T("MENU_SETTINGS_CHANGE_LANGUAGE_DESC"), value = __LANG, funct = change_lang },
			{ text = T("RT_SET_SIZE"), desc = T("RT_SET_SIZE_DESC"), value = ui.size.." %", step = function (way)
				ui.size = other(ui.sizes, function (n) return n == ui.size end, way)
				keep("size",ui.size)
			end },
			{ text = T("MENU_SETTINGS_CHANGE_FONT"), desc = T("MENU_SETTINGS_CHANGE_FONT_DESC"), value = font_name(), funct = change_font },

			{ head = T("RT_S_STYLE"), icon = ICON.look },
			{ text = T("RT_SET_THEME"), desc = T("RT_SET_THEME_DESC"), value = ui.name, step = function (way)
				local t = other(ui.themes, function (t) return t.id == ui.theme end, way)
				keep("theme",t.id)
				ui.apply(t.id)
			end },
			{ text = T("RT_SET_HOME"), desc = T("RT_SET_HOME_DESC"), value = home_name(home_choice()), step = home_step },
			{ text = T("RT_SET_WAVE"), desc = T("RT_MOTION_DESC"), value = T("RT_MOTION_"..motion.kind:upper()), step = function (way)
				motion.set(other(motion.kinds, function (k) return k == motion.kind end, way))
				keep("motion",motion.kind)
			end },
			switch(T("RT_SFX"),T("RT_SFX_DESC"),sfx.level > 0,function ()
				sfx.set(sfx.level > 0 and 0 or 2)
				keep("sfx",sfx.level)
				sfx.play("ok")
			end),
			{ text = T("RT_SET_ANIM"), desc = T("RT_SET_ANIM_DESC"), icon = ICON.move, on = ui.anim, funct = function () ui.anim = not ui.anim keep("anim",ui.anim and "1" or "0") end },
			switch(T("RT_SET_INTRO"),T("RT_SET_INTRO_DESC"),intro,function () keep("intro",intro and "0" or "1") end),

			{ head = T("RT_S_CONTROLS"), icon = ICON.controls },
			{ text = T("RT_KEYS"), desc = T("RT_KEYS_DESC"), icon = ICON.controls, value = T(input.changed() and "RT_KEYS_MINE" or "RT_KEYS_USUAL"), funct = keys_menu },
			{ text = T("RT_TOUCH"), desc = T("RT_TOUCH_DESC"), icon = ICON.phone, on = input.touch, funct = function () input.set("touch",not input.touch) end },
			{ text = T("RT_STICK_L"), desc = T("RT_STICK_L_DESC"), icon = ICON.move, on = input.left, funct = function () input.set("left",not input.left) end },
			{ text = T("RT_STICK_R"), desc = T("RT_STICK_R_DESC"), icon = ICON.speed, on = input.right, funct = function () input.set("right",not input.right) end },

			{ head = T("RT_DV"), icon = ICON.vita },
			{ text = T("RT_DV_FILTER"), desc = T("RT_DV_FILTER_DESC"), value = nil, on = device_filtered(), tag = device_filtered() and T("RT_DV_HIDDEN",device_hidden()) or nil, funct = function () device_filter_set(not device_filtered()) end },
			{ text = T("RT_DV_MODEL"), desc = T("RT_DV_MODEL_DESC",DEVICE_NAMES[device_real()] or tostring(device_real()),__VERSION), value = device_choice() == "" and T("RT_DV_AUTO",DEVICE_NAMES[device_real()] or tostring(device_real())) or DEVICE_NAMES[device_choice()], step = function (way)
				local list = { "" }
				for i=1, #DEVICES do list[i+1] = DEVICES[i] end
				device_set(other(list, function (m) return m == device_choice() end, way))
			end },

			{ head = "AutoPlugin Rt:3", icon = ICON.system },
			{ text = T("RT_NOTES"), desc = T("RT_NOTES_DESC"), value = tostring(#notes_list()), funct = notes_menu },
			{ text = T("RT_H_UPDATES"), desc = T("RT_H_UPDATES_D"), value = APP_RELEASE, funct = updates_menu },
			{ text = T("RT_H_MORE"), desc = T("RT_H_MORE_D"), funct = more_menu },

			{ head = T("RT_H_HELP"), icon = ICON.log },
			{ text = T("RT_KNOW"), desc = T("RT_KNOW_DESC"), value = know_done().." / "..#know_list(), funct = know_menu },
			{ text = T("RT_NEWS"), desc = T("RT_NEWS_DESC"), value = tostring(#news_list()), funct = news_page },
			{ text = T("RT_RP"), desc = T("RT_RP_DESC"), funct = report_menu },
			{ text = T("RT_CR"), desc = T("RT_CR_DESC"), funct = credits_menu },
		}
		lab_rows(out)
		return out
	end)
end
