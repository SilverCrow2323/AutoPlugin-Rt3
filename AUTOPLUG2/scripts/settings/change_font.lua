--[[
	AutoPlugin Rt - the font of the app. Every line is written in the font it is about.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

local FONTS = "ux0:data/AUTOPLUGRT/font/"
local EAST = { JAPANESE = true, KOREAN = true, CHINESE_S = true, CHINESE_T = true }

local function plain(name) return (name:gsub("%.%w+$","")) end

function font_name()
	local now = __FONT or ""
	if now == "font.pvf" or (now == "" and type_fnt != __FONT_TYPE_PGF) then return LANGUAGE["FONT_DEFAULT_PVF"] end
	return now == "" and LANGUAGE["FONT_DEFAULT"] or plain(now)
end

-- The one in use, for everything else
local function mine() font.setdefault(fnt or type_fnt or __FONT_TYPE_PGF) end

local function font_list()
	-- the fonts of the app go next to those of the user, where they have the letters of this language
	if not EAST[__LANG] then
		local own = files.listfiles("resources/fonts/") or {}
		for i=1, #own do
			local name = own[i].name
			if name:lower():find("%.ttf$") and not (name:find("latin",1,true) and __LANG == "RUSSIAN") and not files.exists(FONTS..name) then files.copy("resources/fonts/"..name, FONTS) end
		end
	end
	local list = { { name = LANGUAGE["FONT_DEFAULT"], kind = __FONT_TYPE_PGF, id = "" }, { name = LANGUAGE["FONT_DEFAULT_PVF"], kind = __FONT_TYPE_PVF, id = "font.pvf" } }
	local all = files.listfiles(FONTS) or {}
	for i=1, #all do
		local ext = (all[i].name:match("%.(%w+)$") or ""):lower()
		if ext == "pgf" or ext == "pvf" or ext == "ttf" then list[#list+1] = { name = plain(all[i].name), id = all[i].name, file = FONTS..all[i].name } end
	end
	return list
end

function change_font()
	local list = font_list()
	local limit = 6
	local scroll = newScroll(list,limit)
	local now = __FONT or ""
	if now == "" and type_fnt == __FONT_TYPE_PVF then now = "font.pvf" end
	for i=1, #list do
		if list[i].id:lower() == now:lower() then for _=2, i do scroll:down() end break end
	end
	-- a font keeps its file open: only the ones on the screen are loaded
	local function open(it)
		if it.file and it.font == nil then it.font = font.load(it.file) or false end
		return it.kind or it.font
	end
	local function close(all)
		local freed = false
		for i=1, #list do
			if list[i].font and (all or i < scroll.ini or i > scroll.lim) then list[i].font, freed = nil, true end
		end
		if freed then collectgarbage("collect") end
	end
	buttons.interval(10,6)
	while true do
		ui.read()
		ui.header(T("MENU_SETTINGS_CHANGE_FONT"), scroll.sel.." / "..#list)
		local y = 62
		for i=scroll.ini, scroll.lim do
			local it = list[i]
			ui.row(20,y,920,58,i == scroll.sel)
			local f = open(it)
			if f then font.setdefault(f) end
			screen.print(40,y+7,it.name,1.15,f and ui.text or ui.dim,0x0,__ALEFT,600)
			screen.print(40,y+34,f and "AaBbCc  0123456789  ÀÈÌÒÙ  !?&@" or T("RT_FONT_BAD"),0.85,ui.dim,0x0,__ALEFT,700)
			mine()
			if it.id:lower() == now:lower() then screen.print(925,y+20,T("RT_FONT_NOW"),0.9,ui.cyan,0x0,__ARIGHT) end
			y += 62
		end
		ui.scrollbar(62,limit*62,scroll,limit)
		local it = list[scroll.sel]
		draw.fillrect(20,440,920,58,ui.panel)
		draw.fillrect(20,440,3,58,ui.cyan)
		if open(it) then font.setdefault(open(it)) end
		screen.print(40,458,T("MENU_SETTINGS_CHANGE_FONT_DESC"),1.0,ui.text,0x0,__ALEFT,880)
		mine()
		ui.footer({ {scancel,T("STRING_BACK")}, {saccept,T("RT_USE")} }, T("STRING_CLOSE"))
		screen.flip()

		if ui.up() then scroll:up() close() end
		if ui.down() then scroll:down() close() end
		if buttons.start then exit_bye_bye() end
		if buttons.accept and open(it) then
			now, __FONT = it.id, it.id
			if it.kind then fnt, type_fnt = nil, it.kind
			else fnt, type_fnt = it.font, font.type(it.font) end
			mine()
			write_config()
		end
		if ui.cancel() then
			close(true)
			return
		end
		vol_mp3()
	end
end
