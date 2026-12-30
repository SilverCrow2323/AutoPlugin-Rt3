--[[
	AutoPlugin Rt - Tai Zeppelin: what happened at the last starts of the Vita.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
	taizeppelin.skprx (source in /zeppelin) writes ur0:tai/zeppelin/boot.txt at every start:
	"> id K path" before a plugin loads, "= id result start" after it, "- 0 K path" when it is left out,
	"M name" for the memory put on ux0:, "DONE" when the start is over. boot.1.txt is the start before, up to 5.
	From 2.0 also "D day hour" for the start and "T hour" before each plugin. settings.txt holds its options.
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
	local log, by_id, hour = { bad = 0, text = text }, {}, nil
	for line in (text:gsub("\r","").."\n"):gmatch("(.-)\n") do
		local id, kind, file = line:match("^> (%d+) (%a) (.+)$")
		if id then
			by_id[id] = { path = file, kernel = kind == "K", hour = hour }
			log[#log+1] = by_id[id]
		elseif line:sub(1,2) == "T " then hour = line:sub(3)
		elseif line:sub(1,2) == "D " then log.day = line:sub(3)
		elseif line:sub(1,4) == "DONE" then log.done = true
		elseif line:sub(1,5) == "STILL" then log.still = true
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
	-- every plugin had loaded, and the LiveArea did not come: those of SceShell go on working after that, and are the ones to look at
	log.halt = not log.stuck and (log.still or (not log.done and back > 0)) or nil
	if log.halt then
		log.suspects = {}
		for i=1, #log do
			local e = log[i]
			if e.path and e.kernel == false and not e.why and files.nopath(e.path):lower() != "henkaku.suprx" and tai.find("main",files.nopath(e.path)) then e.suspect = true log.suspects[#log.suspects+1] = e.path end
		end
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
	if log.halt then return T("RT_PS_HALT"), ui.red end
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

-- The report of a start. The same order as config.txt, section by section, with what happened to each plugin: the ones
-- that failed in red with the reason under them, the ones that are off in grey. It is only for reading: plugins are turned on and off in the manager
local function report_page(back)
	local log = zeppelin_log(back)
	if not log then os.message(T("RT_PS_EMPTY")) return end
	local seen = {}
	for i=1, #log do
		local key = log[i].path:lower()
		-- one that loads in many places: the worst result
		if not seen[key] or log[i].why or not log[i].ended then seen[key] = log[i] log[i].place = i end
	end
	ui.menu("TAI ZEPPELIN FRONTBERICHT", function ()
		local text, tint = summary(log,back)
		local items, sections, last = { { head = text, icon = ICON.log } }, config_sections(), 0
		items[2] = { text = log.day or (back == 0 and T("RT_PS_NOW") or T("RT_PS_AGO",back)), desc = log.mount and "ux0: "..log.mount or T("RT_N_PLUGINS",#log), tint = tint, say = log.halt and T("RT_PS_HALT_WHY") or nil }
		local here = {}
		for i=1, #sections do
			items[#items+1] = { head = section_name(sections[i].id), icon = ICON.file }
			for j=1, #sections[i].items do
				local item = sections[i].items[j]
				local e = seen[item.path:lower()]
				here[item.path:lower()] = true
				local bad = item.on and e and (e.why or (not e.ended and back > 0) or (e.suspect and sections[i].id == "main"))
				local why = e and (e.suspect and T("RT_PS_SUSPECT") or reason(e))
				last += 1
				items[#items+1] = { text = last..".  "..plugin_name_of(item.path), value = item.on and "ON" or "OFF", chip = item.on and ui.green or ui.dim,
					tint = not item.on and ui.dim or bad and ui.red or nil,
					desc = (e and e.hour and e.hour.."   " or "")..item.path..(e and e.skipped and "   "..why or ""),
					say = bad and (e.hour and e.hour.."   " or "")..why.."   "..item.path or nil }
			end
		end
		-- loaded then, and no longer in the file
		local first = true
		for i=1, #log do
			if not here[log[i].path:lower()] then
				here[log[i].path:lower()] = true
				if first then items[#items+1] = { head = T("RT_PS_GONE"), icon = ICON.file } first = false end
				items[#items+1] = { text = plugin_name_of(log[i].path), desc = (log[i].hour and log[i].hour.."   " or "")..log[i].path, say = log[i].why and T(log[i].why).."   "..log[i].path or nil, tint = log[i].why and ui.red or ui.dim }
			end
		end
		local fights = config_conflicts()
		if #fights > 0 then
			items[#items+1] = { head = T("RT_CF"), icon = ICON.recovery }
			for i=1, #fights do items[#items+1] = { text = fights[i].a.."   x   "..fights[i].b, say = T("RT_CK_EXIT_PAIR"), tint = ui.red } end
		end
		return items
	end, { right = log.day })
end
-- From the page of the config files
function zeppelin_report()
	if not zeppelin_on() then os.message(T("RT_PS_HOW")) return zeppelin_menu() end
	-- the start that is going on has opened the app, so it went well: the one before is shown when it did not
	local before = zeppelin_log(1)
	report_page(before and (before.stuck or before.halt) and 1 or 0)
end

-- ---- its options, that it reads while the Vita starts: name = value
local KEYS = { "square", "triangle", "circle", "cross", "up", "down", "left", "right", "select", "start", "r", "r+square", "r+triangle", "r+circle", "r+cross", "r+up", "r+down", "r+left", "r+right" }
function zeppelin_settings()
	local text, out = files.exists(DIR.."settings.txt") and files.read(DIR.."settings.txt") or "", { graphic = "square", text = "r+square", ux0 = "auto", wait = "20" }
	for key, value in text:lower():gmatch("(%w+)%s*=%s*([%w%+]+)") do if out[key] then out[key] = value end end
	return out
end
local function settings_write(o)
	files.mkdir(DIR)
	files.write(DIR.."settings.txt","graphic="..o.graphic.."\ntext="..o.text.."\nux0="..o.ux0.."\nwait="..o.wait.."\n")
end
local function key_name(k) return k == "off" and T("RT_ZK_OFF") or (k:gsub("^%l",string.upper):gsub("%+(%l)",function (c) return " + "..c:upper() end)) end
local function key_row(o, which, other, name)
	local list, names, at = {}, {}, 1
	for i=1, #KEYS do if KEYS[i] != o[other] then list[#list+1] = KEYS[i] end end
	if o[other] != "off" then list[#list+1] = "off" end
	for i=1, #list do
		names[i] = key_name(list[i])
		if list[i] == o[which] then at = i end
	end
	return ui.several({ text = T(name), desc = T("RT_ZK_DESC") },names,at,function (i)
		o[which] = list[i]
		settings_write(o)
	end)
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
			{ text = T(on and "RT_PS_REMOVE" or "RT_PS_INSTALL"), desc = T("RT_PS_HOW"), value = T(on and "HUB_STATE_ON" or "HUB_STATE_OFF"), key = T("RT_CHANGE"), funct = function ()
				if on then
					if os.message(T("RT_PS_REMOVE").."?",1) == 1 then plugin_uninstall_record(record()) tai.sync() end
				elseif plugins_installation(record()) then zeppelin_language() end
			end },
		}
		if on then
			local o = zeppelin_settings()
			items[#items+1] = key_row(o,"graphic","text","RT_ZK_GFX")
			items[#items+1] = key_row(o,"text","graphic","RT_ZK_TUI")
		end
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
					value = #log > 0 and tostring(#log) or "-", funct = function () report_page(back) end }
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
	if log and log.halt then
		local mark = "halt"..(log.day or "")..#log
		if ini.read(__PATH_INI,"ZEPPELIN","seen","") == mark then return end
		ini.write(__PATH_INI,"ZEPPELIN","seen",mark)
		if #log.suspects > 0 and os.message(T("RT_PS_HALT").."\n\n"..T("RT_PS_HALT_WHY").."\n\n"..table.concat(log.suspects,"\n",1,math.min(6,#log.suspects)).."\n\n"..T("RT_ZK_REPORT").."?",1) == 1 then report_page(1) end
		return
	end
	if not log or not log.stuck then return end
	local path = log.stuck.path
	local mark = path..#log
	if ini.read(__PATH_INI,"ZEPPELIN","seen","") == mark then return end
	ini.write(__PATH_INI,"ZEPPELIN","seen",mark)
	if #tai.findALL(files.nopath(path)) == 0 then return end
	if os.message(T("RT_PS_STOPPED",path).."\n\n"..T("RT_PS_ASK_OFF",path),1) == 1 then turn_off(path) end
end
