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

-- A row with a choice among a list: say(one) is its name, take(one) puts it in use
local function choice(row, list, now, say, take, tint)
	local names, at, tints = {}, 1, tint and {} or nil
	for i=1, #list do
		names[i] = say(list[i])
		if list[i] == now then at = i end
		if tint then tints[i] = tint(list[i]) end
	end
	return ui.several(row,names,at,function (i) take(list[i]) end,tints)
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
			out[#out+1] = choice({ text = T(a[2]), desc = T("RT_KEYS_SWAP"), icon = ICON[a[3]] },input.choices(a[1]),input.button(a[1]),function (b) return input.names[b] end,function (b) input.give(a[1],b) end)
		end
		out[#out+1] = { head = T("HUB_RESTORE"), icon = ICON.refresh }
		out[#out+1] = { text = T("RT_KEYS_RESET"), desc = T("RT_KEYS_RESET_DESC"), icon = ICON.refresh, funct = function () if ui.sure(T("RT_KEYS_RESET"),T("RT_KEYS_RESET_DESC")) then input.usual() end end }
		return out
	end)
end

-- The animations of the start: at each one a different one among those chosen here. scripts/intro.lua has the same names
local INTROS = { "rips", "burst", "term", "puzzle", "tube", "warp" }
local INTRO_ICON = { rips = "sun", burst = "wave", term = "log", puzzle = "tiles", tube = "screen", warp = "rocket" }
local function intros_on()
	local said, out = ","..look("intros",table.concat(INTROS,","))..",", {}
	for i=1, #INTROS do if said:find(","..INTROS[i]..",",1,true) then out[#out+1] = INTROS[i] end end
	return #out > 0 and out or INTROS
end
local function intro_show(id)
	INTRO_ONLY = id
	pcall(dofile,"scripts/intro.lua")
	INTRO_ONLY = nil
	os.delay(500)
	collectgarbage("collect")
	input.clear()
end
local function intros_menu()
	ui.menu(T("RT_SET_INTRO"), function ()
		local on, chosen, many = look("intro","1") == "1", {}, intros_on()
		for i=1, #many do chosen[many[i]] = true end
		local out = { { text = T("RT_SET_INTRO"), desc = T("RT_IA_DESC"), icon = ICON.start, on = on, funct = function () keep("intro",on and "0" or "1") end },
			{ head = T("RT_IA_WHICH"), icon = ICON.image } }
		for i=1, #INTROS do
			local id = INTROS[i]
			out[#out+1] = { text = T("RT_IA_"..id:upper()), desc = T("RT_IA_"..id:upper().."_D"), icon = ICON[INTRO_ICON[id]], mark = "check", picked = chosen[id] == true, tint = not on and ui.dim or nil, key = T("RT_CHOOSE"),
				square = { T("RT_PLAY"), function () intro_show(id) end }, funct = function ()
					if chosen[id] and #many == 1 then ui.say(T("RT_IA_ONE")) return end
					chosen[id] = not chosen[id]
					local list = {}
					for k=1, #INTROS do if chosen[INTROS[k]] then list[#list+1] = INTROS[k] end end
					keep("intros",table.concat(list,","))
				end }
		end
		return out
	end)
end

-- What people change, on one page; the rest behind two doors. at: the name of the row to start from
function menu_settings(at)
	local function rows()
		local intro = look("intro","1") == "1"
		local homes, models, theme, real = { "theme" }, { "" }, nil, DEVICE_NAMES[device_real()] or tostring(device_real())
		for i=1, #HOMES do homes[i+1] = HOMES[i].id end
		for i=1, #DEVICES do models[i+1] = DEVICES[i] end
		for i=1, #ui.themes do if ui.themes[i].id == ui.theme then theme = ui.themes[i] end end
		local out = {
			{ head = T("RT_S_LANGUAGE"), icon = ICON.language },
			{ text = T("MENU_SETTINGS_CHANGE_LANGUAGE"), desc = T("MENU_SETTINGS_CHANGE_LANGUAGE_DESC"), value = lang_name(__LANG), funct = change_lang },
			choice({ text = T("RT_SET_SIZE"), desc = T("RT_SET_SIZE_DESC") },ui.sizes,ui.size,function (n) return n.." %" end,function (n)
				ui.size = n
				keep("size",n)
			end),
			{ text = T("MENU_SETTINGS_CHANGE_FONT"), desc = T("MENU_SETTINGS_CHANGE_FONT_DESC"), value = font_name(), funct = change_font },

			{ head = T("RT_S_STYLE"), icon = ICON.look },
			choice({ text = T("RT_SET_THEME"), desc = T("RT_SET_THEME_DESC") },ui.themes,theme,function (t) return t.name end,function (t)
				keep("theme",t.id)
				ui.apply(t.id)
			end,function (t) return { color.new(t.cyan[1],t.cyan[2],t.cyan[3]), color.new(t.magenta[1],t.magenta[2],t.magenta[3]) } end),
			choice({ text = T("RT_SET_HOME"), desc = T("RT_SET_HOME_DESC") },homes,home_choice(),home_name,function (id)
				home_set(id)
				home_enter()
			end),
			choice({ text = T("RT_HOMEFX"), desc = T("RT_HOMEFX_DESC"), icon = ICON.flask },homefx.levels,homefx.level,function (n) return T("RT_HOMEFX_"..n) end,function (n)
				homefx.set(n)
				keep("homefx",n)
			end),
			choice({ text = T("RT_SET_WAVE"), desc = T("RT_MOTION_DESC") },motion.kinds,motion.kind,function (k) return T("RT_MOTION_"..k:upper()) end,function (k)
				motion.set(k)
				keep("motion",k)
			end),
			switch(T("RT_SFX"),T("RT_SFX_DESC"),sfx.level > 0,function ()
				sfx.set(sfx.level > 0 and 0 or 2)
				keep("sfx",sfx.level)
				sfx.play("ok")
			end),
			{ text = T("RT_SET_ANIM"), desc = T("RT_SET_ANIM_DESC"), icon = ICON.move, on = ui.anim, funct = function () ui.anim = not ui.anim keep("anim",ui.anim and "1" or "0") end },
			{ text = T("RT_SET_INTRO"), desc = T("RT_IA_DESC"), value = intro and T("RT_IA_COUNT",#intros_on()) or T("HUB_LINE_OFF"), funct = intros_menu },

			{ head = T("RT_S_CONTROLS"), icon = ICON.controls },
			{ text = T("RT_KEYS"), desc = T("RT_KEYS_DESC"), icon = ICON.controls, value = T(input.changed() and "RT_KEYS_MINE" or "RT_KEYS_USUAL"), funct = keys_menu },
			{ text = T("RT_TOUCH"), desc = T("RT_TOUCH_DESC"), icon = ICON.phone, on = input.touch, funct = function () input.set("touch",not input.touch) end },
			{ text = T("RT_STICK_L"), desc = T("RT_STICK_L_DESC"), icon = ICON.move, on = input.left, funct = function () input.set("left",not input.left) end },
			{ text = T("RT_STICK_R"), desc = T("RT_STICK_R_DESC"), icon = ICON.speed, on = input.right, funct = function () input.set("right",not input.right) end },

			{ head = T("RT_DV"), icon = ICON.vita },
			{ text = T("RT_DV_FILTER"), desc = T("RT_DV_FILTER_DESC"), value = nil, on = device_filtered(), tag = device_filtered() and T("RT_DV_HIDDEN",device_hidden()) or nil, funct = function () device_filter_set(not device_filtered()) end },
			choice({ text = T("RT_DV_MODEL"), desc = T("RT_DV_MODEL_DESC",real,__VERSION) },models,device_choice(),function (m) return m == "" and T("RT_DV_AUTO",real) or DEVICE_NAMES[m] end,device_set),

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
	end
	local sel
	if type(at) == "string" then
		local list, n = rows(), 0
		for i=1, #list do
			if not list[i].head then n += 1 end
			if list[i].text == at then sel = n end
		end
	end
	ui.menu(T("RT_H_SETTINGS"),rows,{ sel = sel })
end
