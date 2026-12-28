--[[
	AutoPlugin Rt - editor for config.txt and boot_config.txt, and profiles of config.txt.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
	Every line of the file is shown. Nothing is written until the user saves.
]]

BOOT_CONFIG = "ur0:tai/boot_config.txt"

function boot_read()
	if not files.exists(BOOT_CONFIG) then return nil end
	local lines = {}
	for line in io.lines(BOOT_CONFIG) do
		if line:byte(#line) == 13 then line = line:sub(1,#line-1) end
		lines[#lines+1] = line
	end
	return lines
end

-- "- load <TAB> ur0:tai/x.skprx" on the user's own storage: path, on. Anything else is system
function boot_plugin(line)
	local off, path = line:match("^%s*(#*)%s*%-%s*load%s+(u[rx]0:%S+%.skprx)%s*$")
	if not path then return nil end
	local file = files.nopath(path):lower()
	if file == "henkaku.skprx" or file == "taihen.skprx" then return nil end
	return path, off == ""
end

function boot_write(lines)
	local text = table.concat(lines,"\n").."\n"
	local before = files.read(BOOT_CONFIG)
	if not before then return false end
	if before == text then return true end
	-- every system line has to be there exactly as before
	local function system(source)
		local out = {}
		for line in (source:gsub("\r","").."\n"):gmatch("(.-)\n") do
			local clean = line:gsub("^%s+",""):gsub("%s+$","")
			if clean != "" and clean:sub(1,1) != "#" and not boot_plugin(line) then out[#out+1] = clean end
		end
		return table.concat(out,"\n")
	end
	if system(before) != system(text) then os.message(T("RT_BOOT_SYSTEM")) return false end
	if not files.exists(BOOT_CONFIG..".original") then files.write(BOOT_CONFIG..".original",before) end
	files.write(BOOT_CONFIG..".bak",before)
	files.write(BOOT_CONFIG..".tmp",text)
	local ok = files.read(BOOT_CONFIG..".tmp") == text and files.read(BOOT_CONFIG..".bak") == before
	files.delete(BOOT_CONFIG..".tmp")
	if ok then
		files.write(BOOT_CONFIG,text)
		ok = files.read(BOOT_CONFIG) == text
		if not ok then files.write(BOOT_CONFIG,before) end
	end
	if not ok then os.message(T("RT_WRITE_FAILED",BOOT_CONFIG)) return false end
	change = true
	return true
end

-- Adds, turns on/off (state true/false) or takes out (nil) a kernel plugin of boot_config.txt
function boot_set(path, state)
	local lines = boot_read()
	if not lines then return false end
	local found = false
	for i=#lines, 1, -1 do
		local p = boot_plugin(lines[i])
		if p and p:lower() == path:lower() then
			if state == nil or found then table.remove(lines,i)
			else lines[i] = (state and "" or "#").."- load\t"..p end
			found = true
		end
	end
	if state and not found then table.insert(lines,1,"- load\t"..path) end
	return boot_write(lines)
end

local function boot_restore()
	local bak = files.exists(BOOT_CONFIG..".bak") and files.read(BOOT_CONFIG..".bak")
	if not bak or os.message(T("RT_BOOT_RESTORE_Q"),1) != 1 then
		if not bak then os.message(T("HUB_RESTORE_NONE")) end
		return false
	end
	local now = files.read(BOOT_CONFIG)
	files.write(BOOT_CONFIG,bak)
	if files.read(BOOT_CONFIG) != bak then
		files.write(BOOT_CONFIG,now)
		os.message(T("RT_WRITE_FAILED",BOOT_CONFIG))
		return false
	end
	files.write(BOOT_CONFIG..".bak",now)
	change = true
	return true
end

-- mode "tai" or "boot"
local function edit_lines(mode)
	local boot = mode == "boot"
	local lines = {}
	local function reload()
		if boot then lines = boot_read() or {} else
			lines = {}
			for i=1, #tai.raw do lines[i] = tai.raw[i] end
		end
	end
	reload()
	if #lines == 0 then lines[1] = "" end
	local limit, dirty = 13, false
	local scroll = newScroll(lines,limit)
	local function rescroll()
		local sel, ini, lim = scroll.sel, scroll.ini, scroll.lim
		scroll = newScroll(lines,limit)
		if sel <= #lines and lim <= #lines then scroll.sel, scroll.ini, scroll.lim = sel, ini, lim
		else while scroll.sel < math.min(sel,#lines) do scroll:down() end end
	end
	local function locked(i) return boot and boot_plugin(lines[i]) == nil end
	local function check(text)
		if not boot then return text end
		if text:gsub("%s","") == "" or text:match("^%s*#") then return text end
		local path = text:match("(u[rx]0:%S+%.skprx)%s*$")
		if not path or not files.exists(path) then os.message(T("RT_BOOT_ONLY_SKPRX")) return nil end
		return "- load\t"..path
	end
	buttons.interval(10,6)
	while true do
		ui.read()
		ui.header((boot and "boot_config.txt" or "config.txt")..(dirty and "  *" or ""), scroll.sel.." / "..#lines)
		local y = 56
		for i=scroll.ini, scroll.lim do
			local text = lines[i]
			if text then
				ui.row(10,y,932,32,i == scroll.sel)
				screen.print(48,y+7,tostring(i),0.75,ui.dim,0x0,__ARIGHT)
				local tint = ui.text
				if text:match("^%s*#") then tint = ui.dim elseif text:match("^%s*%*") then tint = ui.magenta elseif locked(i) then tint = ui.amber end
				screen.print(60,y+7,(text:gsub("\t","    ")),0.95,tint,0x0,__ALEFT,870)
			end
			y += 33
		end
		ui.scrollbar(56,limit*33,scroll,limit)
		screen.print(480,488,locked(scroll.sel) and T("RT_BOOT_LOCKED") or T("RT_EDIT_HINT"),0.8,ui.dim,0x0,__ACENTER)
		local keys = { {scancel,T("STRING_BACK")} }
		if not locked(scroll.sel) then keys[2] = {saccept,"# "..T("HUB_TURN_ON").." / "..T("HUB_TURN_OFF")} end
		keys[#keys+1] = {__TRIANGLE,T("HUB_ACTIONS")}
		ui.footer(keys,T("RT_SAVE"))
		screen.flip()

		if ui.up() then scroll:up() end
		if ui.down() then scroll:down() end
		if buttons.released.l then for i=1, limit do scroll:up() end elseif buttons.released.r then for i=1, limit do scroll:down() end end
		local n = scroll.sel
		if buttons.accept and not locked(n) and lines[n]:gsub("%s","") != "" then
			if lines[n]:match("^%s*#") then lines[n] = lines[n]:gsub("^%s*#+%s*","") else lines[n] = "#"..lines[n] end
			dirty = true
		end
		if buttons.released.triangle then
			local items, what = { T("RT_LINE_ADD") }, { "add" }
			if not locked(n) then
				items = { T("RT_LINE_EDIT"), T("RT_LINE_ADD"), T("RT_LINE_UP"), T("RT_LINE_DOWN"), T("RT_LINE_DELETE") }
				what = { "edit", "add", "up", "down", "delete" }
			end
			local k = what[popup_menu(T("RT_LINE",n),items) or 0]
			if k == "edit" or k == "add" then
				local text = osk.init(T("RT_LINE",n),k == "edit" and lines[n] or (boot and "ur0:tai/.skprx" or "ur0:tai/"),200)
				if text then text = check(text) end
				if text then
					if k == "edit" then lines[n] = text else table.insert(lines,n+1,text) end
					dirty = true
				end
			elseif k == "delete" then table.remove(lines,n) if #lines == 0 then lines[1] = "" end dirty = true
			elseif k == "up" and n > 1 and not locked(n-1) then lines[n], lines[n-1] = lines[n-1], lines[n] scroll:up() dirty = true
			elseif k == "down" and n < #lines and not locked(n+1) then lines[n], lines[n+1] = lines[n+1], lines[n] scroll:down() dirty = true end
			rescroll()
		end
		local save = buttons.start
		if ui.cancel() then
			if not dirty then return end
			local k = popup_menu(T("RT_SAVE_Q"), { T("RT_SAVE"), T("RT_DISCARD"), T("STRING_BACK") })
			if k == 2 then return end
			save = k == 1
		end
		if save and dirty then
			if boot then
				if os.message(T("RT_BOOT_WARNING"),1) == 1 and boot_write(lines) then ui.say(T("RT_SAVED")) return end
			else
				local old = tai.raw
				tai.raw = lines
				tai.parse()
				if tai.sync() != false then change = true ui.say(T("RT_SAVED")) return end
				tai.raw = old
				tai.parse()
			end
		end
		vol_mp3()
	end
end

-- On/off list of the kernel plugins in boot_config.txt
local function boot_toggles()
	ui.menu("boot_config.txt", function ()
		local items, lines = {}, boot_read() or {}
		for i=1, #lines do
			local path, on = boot_plugin(lines[i])
			if path then
				items[#items+1] = { text = path, value = on and T("HUB_STATE_ON_SHORT") or T("HUB_LINE_OFF"), tint = files.exists(path) and ui.text or ui.amber,
					desc = files.exists(path) and T("RT_BOOT_TOGGLE") or LANGUAGE["MISSING_PLUGIN"],
					funct = function ()
						if on or files.exists(path) then boot_set(path,not on) else os.message(LANGUAGE["MISSING_PLUGIN"]) end
					end }
			end
		end
		if #items == 0 then items[1] = { text = T("RT_BOOT_EMPTY"), desc = "" } end
		return items
	end)
end

local function lines_of(text)
	local out = {}
	for line in (text:gsub("\r","").."\n"):gmatch("(.-)\n") do out[#out+1] = line end
	while #out > 0 and out[#out] == "" do out[#out] = nil end
	return out
end

-- Only to read. The lines that config.txt hasn't now are marked. keys: more of them, for the caller
function view_text(title, text, keys)
	local lines, now, limit = lines_of(text), {}, 13
	for i=1, #tai.raw do now[tai.raw[i]:gsub("%s+$","")] = true end
	if #lines == 0 then lines[1] = "" end
	local scroll = newScroll(lines,limit)
	buttons.interval(10,6)
	while true do
		ui.read()
		ui.header(title, scroll.sel.." / "..#lines)
		local y = 56
		for i=scroll.ini, scroll.lim do
			local line = lines[i]
			if line then
				ui.row(10,y,932,32,i == scroll.sel)
				screen.print(48,y+7,tostring(i),0.75,ui.dim,0x0,__ARIGHT)
				local tint = ui.text
				if keys and not now[line:gsub("%s+$","")] then tint = ui.amber elseif line:match("^%s*#") then tint = ui.dim elseif line:match("^%s*%*") then tint = ui.magenta end
				screen.print(60,y+7,(line:gsub("\t","    ")),0.95,tint,0x0,__ALEFT,870)
			end
			y += 33
		end
		ui.scrollbar(56,limit*33,scroll,limit)
		if keys then screen.print(480,488,T("RT_VIEW_HINT"),0.8,ui.dim,0x0,__ACENTER) end
		ui.footer({ {scancel,T("STRING_BACK")}, keys and {__TRIANGLE,T("RT_PF_RESTORE")} or nil },T("STRING_CLOSE"))
		screen.flip()
		if ui.up() then scroll:up() end
		if ui.down() then scroll:down() end
		if buttons.released.l then for i=1, limit do scroll:up() end elseif buttons.released.r then for i=1, limit do scroll:down() end end
		if ui.cancel() then return false end
		if buttons.start then exit_bye_bye() end
		if buttons.released.triangle and keys and keys() then return true end
		vol_mp3()
	end
end
local function view_last()
	local bak = tai.path..".bak"
	local text = files.exists(bak) and files.read(bak)
	if not text or text == "" then os.message(T("HUB_RESTORE_NONE")) return end
	view_text(T("RT_VIEW_LAST"),text,function () restore_config() return true end)
end

---------------------------------------------------------------- profiles: whole copies of config.txt, by name
PROFILES = "ur0:data/AUTOPLUGRT/profiles/"
local PROFILES_MOST = 20

-- A file name out of what was typed: letters without accents, figures, space, - and _
function profile_name(text)
	text = (text or ""):gsub("[^%w _%-]",""):gsub("%s+"," "):gsub("^ ",""):sub(1,24):gsub(" $","")
	return text != "" and text or nil
end
function profiles_list()
	local out, found = {}, files.exists(PROFILES) and files.list(PROFILES) or {}
	for i=1, #found do
		local n = (found[i].name or ""):match("^(.+)%.txt$")
		if n then out[#out+1] = n end
	end
	table.sort(out,function (a,b) return a:lower() < b:lower() end)
	return out
end
local function profile_text(name)
	local f = PROFILES..name..".txt"
	return files.exists(f) and files.read(f) or nil
end
function profile_save(name)
	files.mkdir(PROFILES)
	local text, f = table.concat(tai.raw,"\n").."\n", PROFILES..name..".txt"
	files.write(f,text)
	if files.read(f) != text then
		files.delete(f)
		os.message(T("RT_WRITE_FAILED",f))
		return false
	end
	return true
end
-- Plugins that a text turns on and that are not on this Vita
function profile_missing(text)
	local out, seen = {}, {}
	local lines = lines_of(text)
	for i=1, #lines do
		local path = lines[i]:match("^%s*(u%w+0:%S+%.[sS][kKuU][pP][rR][xX])%s*$")
		if path and not seen[path:lower()] and not files.exists(path) then
			seen[path:lower()] = true
			out[#out+1] = files.nopath(path)
		end
	end
	return out
end
-- The file goes through the same door as every other change: a backup first, and nothing taiHEN can't read
function profile_restore(name)
	local text = profile_text(name)
	if not text or not text:find("*",1,true) then os.message(T("RT_PF_BAD",name)) return false end
	local gone, ask = profile_missing(text), T("RT_PF_RESTORE_Q",name)
	if #gone > 0 then
		local most = {}
		for i=1, math.min(#gone,6) do most[i] = gone[i] end
		ask = ask.."\n\n"..T("RT_PF_MISSING",#gone).."\n"..table.concat(most,"\n")..(#gone > 6 and "\n..." or "")
	end
	if os.message(ask,1) != 1 then return false end
	local old = tai.raw
	tai.raw = lines_of(text)
	tai.parse()
	if tai.sync() != false then
		change = true
		ui.say(T("RT_PF_DONE",name))
		return true
	end
	tai.raw = old
	tai.parse()
	os.message(T("RT_WRITE_FAILED",tai.path))
	return false
end
local function ask_name(now)
	local typed = osk.init(T("RT_PF_NAME"),now or "",24)
	if not typed then return nil end
	local name = profile_name(typed)
	if not name then os.message(T("RT_PF_NAME_BAD")) end
	return name
end
local function taken(name, but)
	local list = profiles_list()
	for i=1, #list do if list[i]:lower() == name:lower() and list[i] != but then return list[i] end end
	return nil
end
local function profile_new()
	local name = ask_name(T("RT_PF_DEFAULT").." "..(#profiles_list()+1))
	if not name then return end
	local same = taken(name)
	if same then
		if os.message(T("RT_PF_OVER",same),1) != 1 then return end
		name = same
	end
	if profile_save(name) then ui.say(T("RT_PF_SAVED",name)) end
end
local function profile_menu(name)
	local n = popup_menu(name, { T("RT_PF_RESTORE"), T("RT_PF_VIEW"), T("RT_PF_UPDATE"), T("RT_PF_RENAME"), T("RT_LINE_DELETE") })
	if n == 1 then profile_restore(name)
	elseif n == 2 then view_text(name,profile_text(name) or "",function () return profile_restore(name) end)
	elseif n == 3 then if os.message(T("RT_PF_OVER",name),1) == 1 and profile_save(name) then ui.say(T("RT_PF_SAVED",name)) end
	elseif n == 4 then
		local new, text = ask_name(name), profile_text(name)
		if not new or new == name or not text then return end
		if taken(new,name) then os.message(T("RT_PF_TAKEN",new)) return end
		-- the memory does not tell capitals apart: the old one goes first when only they change
		if new:lower() == name:lower() then files.delete(PROFILES..name..".txt") end
		files.write(PROFILES..new..".txt",text)
		if files.read(PROFILES..new..".txt") != text then files.write(PROFILES..name..".txt",text) os.message(T("RT_WRITE_FAILED",new)) return end
		if new:lower() != name:lower() then files.delete(PROFILES..name..".txt") end
	elseif n == 5 then if os.message(name.."\n\n"..T("RT_LINE_DELETE").."?",1) == 1 then files.delete(PROFILES..name..".txt") end end
end
function profiles_menu()
	ui.menu(T("RT_PF"), function ()
		local list, items, now = profiles_list(), {}, table.concat(tai.raw,"\n").."\n"
		if #list < PROFILES_MOST then items[1] = { text = T("RT_PF_NEW"), desc = T("RT_PF_NEW_DESC"), value = #list.." / "..PROFILES_MOST, funct = profile_new } end
		if #list > 0 then items[#items+1] = { head = T("RT_PF"), icon = ICON.files } end
		for i=1, #list do
			local text = profile_text(list[i]) or ""
			local on = 0
			for line in text:gmatch("[^\r\n]+") do if line:match("^%s*%w+0:%S+%.[sS][kKuU][pP][rR][xX]") then on = on + 1 end end
			items[#items+1] = { text = list[i], value = text == now and T("RT_PF_NOW") or T("RT_N_PLUGINS",on), tint = text == now and ui.cyan or nil, desc = T("RT_PF_ITEM"), funct = function () profile_menu(list[i]) end }
		end
		return items
	end)
end

local function lines_on()
	local on, all, list = 0, 0, config_sections()
	for i=1, #list do
		for j=1, #list[i].items do
			all = all + 1
			if list[i].items[j].on then on = on + 1 end
		end
	end
	return on.." / "..all
end

-- The part of the plugin menu about the config files: "manage" is what one uses often, "files" the rest
function config_items(items, part)
	local function add(it) items[#items+1] = it end
	if part == "manage" then
		local bad, fights = #config_check(), #config_conflicts()
		add{ head = T("RT_S_MANAGE"), icon = ICON.vita }
		add{ text = T("UNINSTALLP_TITLE"), desc = T("HUB_MANAGER_DESC"), value = lines_on(), funct = pluginsmanager }
		add{ text = T("RT_PF"), desc = T("RT_PF_DESC"), value = tostring(#profiles_list()), funct = profiles_menu }
		add{ text = T("RT_CK"), desc = T("RT_CK_DESC"), value = tostring(bad), tint = bad > 0 and ui.red or nil, funct = check_menu }
		add{ text = T("RT_CF"), desc = T("RT_CF_DESC"), value = tostring(fights), tint = fights > 0 and ui.red or nil, funct = conflicts_menu }
		return items
	end
	add{ head = T("RT_S_RECOVERY"), icon = ICON.recovery }
	add{ text = T("RT_PS"), desc = T("RT_PS_DESC"), value = T(zeppelin_on() and "HUB_STATE_ON" or "HUB_STATE_OFF"), funct = zeppelin_menu }
	add{ text = T("RT_ZK_REPORT"), desc = T("RT_ZK_REPORT_D"), funct = zeppelin_report }
	add{ text = T("RT_VIEW_LAST"), desc = T("RT_VIEW_LAST_DESC"), funct = view_last }
	add{ text = T("HUB_RESTORE"), desc = T("HUB_RESTORE_DESC"), funct = restore_config }
	add{ text = T("MENU_EXTRAS_RESET_CONFIG"), desc = T("MENU_EXTRAS_INSTALL_DESC_RESET_CONFIG"), funct = reset_config }
	add{ head = "config.txt, boot_config.txt", icon = ICON.file }
	add{ text = "config.txt", desc = T("RT_EDIT_DESC"), funct = function () edit_lines("tai") end }
	if files.exists(BOOT_CONFIG) then
		add{ text = "boot_config.txt", desc = T("RT_BOOT_EDIT_DESC"), funct = function () edit_lines("boot") end }
		add{ text = T("RT_BOOT_PLUGINS"), desc = T("RT_BOOT_PLUGINS_DESC"), funct = boot_toggles }
		add{ text = T("RT_BOOT_RESTORE"), desc = T("RT_BOOT_RESTORE_DESC"), funct = function () if boot_restore() then ui.say(T("RT_SAVED")) end end }
	else
		add{ text = "boot_config.txt", desc = T("RT_BOOT_NONE"), tint = ui.dim, value = T("HUB_STATE_OFF") }
	end
	return items
end
