--[[
	AutoPlugin Rt - editor for config.txt and boot_config.txt.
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
		if buttons.cancel then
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

function config_menu()
	ui.menu(T("RT_CONFIG"), function ()
		local items = {
			{ head = "config.txt", icon = ICON.file },
			{ text = T("RT_EDIT_FILE"), desc = T("RT_EDIT_DESC"), funct = function () edit_lines("tai") end },
			{ text = T("RT_CK"), desc = T("RT_CK_DESC"), value = tostring(#config_check()), funct = check_menu },
			{ text = T("RT_CF"), desc = T("RT_CF_DESC"), value = tostring(#config_conflicts()), funct = conflicts_menu },
			{ head = T("RT_S_RECOVERY"), icon = ICON.recovery },
			{ text = T("RT_PS"), desc = T("RT_PS_DESC"), value = T(zeppelin_on() and "HUB_STATE_ON" or "HUB_STATE_OFF"), funct = zeppelin_menu },
			{ text = T("HUB_RESTORE"), desc = T("HUB_RESTORE_DESC"), funct = restore_config },
			{ text = T("MENU_EXTRAS_RESET_CONFIG"), desc = T("MENU_EXTRAS_INSTALL_DESC_RESET_CONFIG"), funct = reset_config },
			{ head = "boot_config.txt", icon = ICON.start },
		}
		if files.exists(BOOT_CONFIG) then
			items[#items+1] = { text = T("RT_BOOT_PLUGINS"), desc = T("RT_BOOT_PLUGINS_DESC"), funct = boot_toggles }
			items[#items+1] = { text = T("RT_EDIT_FILE"), desc = T("RT_BOOT_EDIT_DESC"), funct = function () edit_lines("boot") end }
			items[#items+1] = { text = T("RT_BOOT_RESTORE"), desc = T("RT_BOOT_RESTORE_DESC"), funct = function () if boot_restore() then ui.say(T("RT_SAVED")) end end }
		else
			items[#items+1] = { text = T("HUB_STATE_OFF"), desc = T("RT_BOOT_NONE"), tint = ui.dim, value = "-" }
		end
		return items
	end)
end
