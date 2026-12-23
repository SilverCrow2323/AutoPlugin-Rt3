--[[
	AutoPlugin Rt - Tai Zeppelin: what happened at the last starts of the Vita.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
	taizeppelin.skprx (source in /zeppelin) writes ur0:tai/zeppelin/boot.txt at every start:
	"> id K path" before a plugin loads, "= id result start" after it, "- 0 K path" when it is left out,
	"M name" for the memory put on ux0:, "DONE" when the start is over. boot.1.txt is the start before, up to 5.
]]

local DIR, FILE = "ur0:tai/zeppelin/", "taizeppelin.skprx"
local BOOT_LANGS = { ITALIAN = "it", FRENCH = "fr", GERMAN = "de", SPANISH = "es", PORTUGUESE_BR = "pt" }

local REASONS = { ["80010002"] = "RT_PS_MISSING", ["8002D01C"] = "RT_PS_MISSING", ["8002D003"] = "RT_PS_NEEDS", ["8002D081"] = "RT_PS_NEEDS",
	["8002D00B"] = "RT_PS_NEEDS", ["8002D00C"] = "RT_PS_NEEDS", ["8002D000"] = "RT_PS_REFUSED", ["8002D005"] = "RT_PS_MEMORY", ["8002D006"] = "RT_PS_MEMORY",
	["8002D007"] = "RT_PS_MEMORY", ["8002D008"] = "RT_PS_MEMORY", ["8002D014"] = "RT_PS_TWICE" }

-- back: 0 is the start that is running now
function zeppelin_log(back)
	local path = DIR..(back == 0 and "boot.txt" or "boot."..back..".txt")
	local text = files.exists(path) and files.read(path)
	if not text or text == "" then return nil end
	local log, by_id = { bad = 0, text = text }, {}
	for line in (text:gsub("\r","").."\n"):gmatch("(.-)\n") do
		local id, kind, file = line:match("^> (%d+) (%a) (.+)$")
		if id then
			by_id[id] = { path = file, kernel = kind == "K" }
			log[#log+1] = by_id[id]
		elseif line:sub(1,4) == "DONE" then log.done = true
		elseif line:sub(1,2) == "M " then log.mount = line:sub(3)
		elseif line:sub(1,2) == "- " then log[#log+1] = { path = line:match("^%- %d+ %a (.+)$") or "?", skipped = true, ended = true }
		else
			local rid, ret, start = line:match("^= (%d+) (%x+) (%x+)$")
			local e = rid and by_id[rid]
			if e then
				e.ended = true
				-- results from 80000000 on are errors; start 2 means that the plugin refused
				if tonumber(ret:sub(1,1),16) >= 8 then e.why, e.code = REASONS[ret] or "RT_PS_ERROR", ret
				elseif start == "00000002" or tonumber(start:sub(1,1),16) >= 8 then e.why = "RT_PS_REFUSED" end
				if e.why then log.bad += 1 end
			end
		end
	end
	local last = log[#log]
	if last and not last.ended and files.nopath(last.path):lower() == "coldboot_reset.skprx" then last.ended, log.done = true, true end
	if not log.done and back > 0 then
		for i=1, #log do if not log[i].ended then log.stuck = log[i] end end
	end
	return log
end

function zeppelin_on() return tai.find("KERNEL",FILE) != nil end

local function reason(e)
	if e.skipped then return T("RT_PS_SKIPPED"), ui.amber end
	if not e.ended then return T("RT_PS_STUCK"), ui.red end
	if e.why then return T(e.why)..(e.why == "RT_PS_ERROR" and " 0x"..e.code or ""), ui.red end
	return T("RT_PS_FINE"), ui.dim
end

local function summary(log, back)
	if not log then return "-", ui.dim end
	if log.stuck then return T("RT_PS_STOPPED",files.nopath(log.stuck.path)), ui.red end
	if log.bad > 0 then return T("RT_PS_BAD",log.bad,#log), ui.red end
	if not log.done and back > 0 then return T("RT_PS_CUT"), ui.amber end
	return T("RT_PS_GOOD",#log), ui.cyan
end

-- Turns off every line of config.txt that loads this file
local function turn_off(path)
	local done = false
	for i=1, #tai.raw do
		local kind, value = tai.classify(tai.raw[i])
		if kind == "plugin" and tai.raw[i]:gsub("%s",""):lower() == path:lower() then
			tai.raw[i] = "#"..tai.raw[i]
			done = true
		end
	end
	if not done then os.message(T("RT_PS_NOT_IN")) return false end
	tai.parse()
	change = true
	return tai.sync() != false
end

local function ask_off(path)
	if os.message(T("RT_PS_ASK_OFF",path),1) == 1 and turn_off(path) then ui.say(T("RT_SAVED")) end
end

-- Every plugin that stopped a start or gave an error at the last one, and is still on
local function troubles()
	local out, seen = {}, {}
	local function add(path)
		if seen[path:lower()] then return end
		seen[path:lower()] = true
		for i=1, #tai.raw do
			if tai.classify(tai.raw[i]) == "plugin" and tai.raw[i]:gsub("%s",""):lower() == path:lower() then out[#out+1] = path return end
		end
	end
	local now, before = zeppelin_log(0), zeppelin_log(1)
	for i=1, #(now or {}) do if now[i].why then add(now[i].path) end end
	if before and before.stuck then add(before.stuck.path) end
	return out
end

local function log_page(back)
	local log = zeppelin_log(back)
	if not log then os.message(T("RT_PS_EMPTY")) return end
	local limit = 11
	local scroll = newScroll(log,limit)
	buttons.interval(10,6)
	while true do
		ui.read()
		ui.header(T("RT_PS"), back == 0 and T("RT_PS_NOW") or T("RT_PS_AGO",back))
		local text, tint = summary(log,back)
		screen.print(20,58,text,0.95,tint,0x0,__ALEFT,640)
		if log.mount then screen.print(940,58,"ux0: "..log.mount,0.85,ui.amber,0x0,__ARIGHT) end
		local y = 86
		for i=scroll.ini, scroll.lim do
			local e = log[i]
			if e then
				local why, col = reason(e)
				ui.row(10,y,932,32,i == scroll.sel)
				screen.print(48,y+7,tostring(i),0.75,ui.dim,0x0,__ARIGHT)
				draw.fillrect(58,y+11,9,9,col == ui.dim and ui.cyan or col)
				screen.print(78,y+7,e.path,0.95,ui.text,0x0,__ALEFT,500)
				screen.print(930,y+8,why,0.85,col,0x0,__ARIGHT,330)
			end
			y += 34
		end
		ui.scrollbar(86,limit*34,scroll,limit)
		local e = log[scroll.sel]
		local keys = { {scancel,T("STRING_BACK")} }
		if e then keys[2] = {saccept,T("HUB_TURN_OFF")} end
		ui.footer(keys, T("STRING_CLOSE"))
		screen.flip()
		if ui.up() then scroll:up() end
		if ui.down() then scroll:down() end
		if buttons.cancel then return end
		if buttons.start then exit_bye_bye() end
		if buttons.accept and e then ask_off(e.path) end
		vol_mp3()
	end
end

local function record()
	for i=1, #plugins do if plugins[i].path == FILE then return plugins[i] end end
end

-- The menu of the start reads its language from a file
function zeppelin_language()
	local want = BOOT_LANGS[__LANG] or "en"
	if files.exists(DIR.."lang.txt") and files.read(DIR.."lang.txt") == want then return end
	files.mkdir(DIR)
	files.write(DIR.."lang.txt", want)
end

function zeppelin_menu()
	ui.menu(T("RT_PS"), function ()
		local on = zeppelin_on()
		local items = {
			{ head = T("RT_S_RECOVERY"), icon = ICON.recovery },
			{ text = T(on and "RT_PS_REMOVE" or "RT_PS_INSTALL"), desc = T("RT_PS_HOW"), value = T(on and "HUB_STATE_ON" or "HUB_STATE_OFF"), funct = function ()
				if on then
					if os.message(T("RT_PS_REMOVE").."?",1) == 1 then plugin_uninstall_record(record()) tai.sync() end
				elseif plugins_installation(record()) then zeppelin_language() end
			end },
		}
		local bad = troubles()
		if #bad > 0 then
			items[#items+1] = { text = T("RT_PS_OFF_ALL",#bad), desc = table.concat(bad,"   "), tint = ui.amber, funct = function ()
				if os.message(T("RT_PS_OFF_ALL",#bad).."\n\n"..table.concat(bad,"\n"),1) != 1 then return end
				local ok = true
				for i=1, #bad do if not turn_off(bad[i]) then ok = false end end
				if ok then ui.say(T("RT_SAVED")) end
			end }
		end
		local first = true
		for back=0, 5 do
			local log = zeppelin_log(back)
			if log then
				if first then items[#items+1] = { head = T("RT_S_LOGS"), icon = ICON.log } first = false end
				local value, tint = summary(log,back)
				items[#items+1] = { text = back == 0 and T("RT_PS_NOW") or T("RT_PS_AGO",back), desc = value, tint = tint != ui.cyan and tint or nil,
					value = #log > 0 and tostring(#log) or "-", funct = function () log_page(back) end }
			end
		end
		return items
	end)
end

-- When the app opens: if the start before this one was stopped by a plugin, offer to turn it off. Asked once for each case.
function zeppelin_start()
	-- beta 6 and 7 had it under another name
	if tai.find("KERNEL","pitstop.skprx") then plugins_installation(record(), { quiet = true }) tai.sync() end
	-- Build Boot was only in 3.0.4: Tai Zeppelin chooses the memory too. Its file goes after its line is out
	if tai.find("KERNEL","buildboot.skprx") then
		tai.del("KERNEL","buildboot.skprx") tai.sync()
		rt_log("- Build Boot")
	elseif files.exists("ur0:tai/buildboot.skprx") then files.delete("ur0:tai/buildboot.skprx") end
	if not zeppelin_on() then return end
	zeppelin_language()
	local log = zeppelin_log(1)
	if not log or not log.stuck then return end
	local path = log.stuck.path
	local mark = path..#log
	if ini.read(__PATH_INI,"ZEPPELIN","seen","") == mark then return end
	ini.write(__PATH_INI,"ZEPPELIN","seen",mark)
	if #tai.findALL(files.nopath(path)) == 0 then return end
	if os.message(T("RT_PS_STOPPED",path).."\n\n"..T("RT_PS_ASK_OFF",path),1) == 1 then turn_off(path) end
end
