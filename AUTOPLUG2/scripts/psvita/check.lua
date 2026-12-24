--[[
	AutoPlugin Rt - check of config.txt, boot_config.txt and quicklauncher.txt at every start.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
	The safe repairs are made at start when the option is on, the others only when asked. No repair turns on a plugin that
	was not loading before (only a missing henkaku.suprx is put back).
]]

dofile("plugins/order.lua")

local function name_of(path) return files.nopath(path):lower() end

-- Takes a line out of its place and puts it above another line of the section (to = line number after removal)
local function move_line(section, file, target)
	local s = tai.gameid[section]
	local line = s.prx[tai.find(section, file)].line
	local text = table.remove(tai.raw, line)
	tai.parse()
	table.insert(tai.raw, target(tai.gameid[section]), text)
	tai.parse()
end

---------------------------------------------------------------- order
-- Rules that are not respected: { section, file, text, fix }
function config_order()
	local out = {}
	for r=1, #ORDER do
		local rule = ORDER[r]
		local id = rule.section
		local s = tai.gameid[id]
		local skip = not s
		for i=1, #(rule.unless or {}) do if tai.find(id, rule.unless[i]) then skip = true end end
		if skip then -- nothing to look at
		elseif rule.first then
			local at = tai.find(id, rule.first)
			local bad = false
			-- another plugin that also wants the first place may stay above
			for i=1, (at or 1)-1 do
				local same = false
				for k=1, #ORDER do if ORDER[k].first and ORDER[k].section == id and name_of(s.prx[i].path) == ORDER[k].first:lower() then same = true end end
				if not same then bad = true end
			end
			if bad then
				out[#out+1] = { section = id, file = rule.first, text = T("RT_CK_FIRST",rule.first,id), fix = function ()
					move_line(id, rule.first, function (x) return x.prx[1] and x.prx[1].line or x.line[1]+1 end)
				end }
			end
		elseif rule.last then
			local at = tai.find(id, rule.last)
			if at and at < #s.prx then
				out[#out+1] = { section = id, file = rule.last, text = T("RT_CK_LAST",rule.last,id), fix = function ()
					move_line(id, rule.last, function (x) return x.prx[#x.prx].line+1 end)
				end }
			end
		else
			local a = tai.find(id, rule.a)
			for i=1, #rule.b do
				local b = tai.find(id, rule.b[i])
				if a and b and a > b then
					local fa, fb = rule.a, rule.b[i]
					out[#out+1] = { section = id, file = rule.move == "b" and fb or fa, text = T("RT_CK_ABOVE",fa,fb,id), fix = function ()
						if rule.move == "b" then move_line(id, fb, function () return tai.gameid[id].prx[tai.find(id,fa)].line+1 end)
						else move_line(id, fa, function () return tai.gameid[id].prx[tai.find(id,fb)].line end) end
					end }
				end
			end
		end
	end
	return out
end

-- After an install: puts the lines of this plugin where their authors want them
function config_order_apply(names)
	for _=1, 20 do
		local list, done = config_order(), false
		for i=1, #list do
			for j=1, #names do
				if not done and list[i].file:lower() == names[j]:lower() then
					list[i].fix()
					done = true
				end
			end
		end
		if not done then return end
	end
end

---------------------------------------------------------------- config.txt
local function comment(i)
	return function ()
		tai.raw[i] = "#"..tai.raw[i]
		tai.parse()
	end
end

-- Every problem found: { file, section, text, fix (nil: only a note), boot }
function config_check()
	local out = {}
	-- auto: safe to repair without asking. The others depend on what the user wants
	local function add(file, section, text, fix, auto) out[#out+1] = { file = file, section = section, text = text, fix = fix, auto = auto } end

	-- the file as it is on the memory: marks at its start or empty bytes do not show in the lines
	local file = files.exists(tai.path) and files.read(tai.path)
	if file and (file:sub(1,3) == "\239\187\191" or file:find("%z")) then
		add("config.txt", "-", T("RT_CK_FILE"), function ()
			change = true
			tai.sync()
		end, true)
	end

	local section, seen, kernel = nil, {}, {}
	for i=1, #tai.raw do
		local line = tai.raw[i]
		local _, wrong = tai.broken({ "*x", line })
		if wrong then
			add(line:sub(1,60), section or "-", T(wrong == "name" and "RT_CK_SECTION" or "RT_CK_BYTES",line:sub(1,60)), function ()
				tai.raw[i] = tai.mute(tai.raw[i])
				tai.parse()
			end, true)
		elseif tai.classify(line) and line:find("#",1,true) then
			-- taiHEN takes the note as part of the name
			add(line:sub(1,60), section or "-", T("RT_CK_NOTE",line:sub(1,60)), function ()
				tai.raw[i] = tai.raw[i]:gsub("%s*#.*$","")
				tai.parse()
			end, true)
		end
		local clean = line:gsub("^%s+",""):gsub("%s+$","")
		local kind, value = tai.classify(line)
		if kind == "section" then section = value
			if not wrong and value:find("%s") then add(clean, "-", T("RT_CK_SECTION",clean), comment(i)) end
		elseif not wrong and clean != "" and clean:sub(1,1) != "#" then
			local low = (value or clean):lower()
			local ext = low:match("%.(s[ku]prx)$")
			local mem = low:match("^(%w+:)")
			if kind != "plugin" or not ext or not mem then add(clean, section or "-", T("RT_CK_LINE",clean), comment(i), true)
			elseif not section then add(clean, "-", T("RT_CK_NOSECTION",clean), comment(i), true)
			elseif ext == "skprx" and section != "KERNEL" then add(low, section, T("RT_CK_KERNEL",files.nopath(low)), comment(i), true)
			elseif ext == "suprx" and section == "KERNEL" then add(low, section, T("RT_CK_USER",files.nopath(low)), comment(i), true)
			elseif files.exists(mem) and not files.exists(low) and not files.exists(value) then add(low, section, T("RT_CK_MISSING",low), comment(i))
			else
				local key = section:lower().."|"..name_of(low)
				if seen[key] then add(low, section, T("RT_CK_TWICE",files.nopath(low),section), comment(i), true) end
				seen[key] = true
				if section == "KERNEL" then kernel[name_of(low)] = i end
			end
		end
	end
	if tai.hasHenkakuVariant() then
		for _, id in ipairs({ "main", "NPXS10015", "NPXS10016" }) do
			local found = false
			for i=1, #(tai.gameid[id] and tai.gameid[id].prx or {}) do if tai.gameid[id].prx[i].is_sys then found = true end end
			if not found then add("henkaku.suprx", id, T("RT_CK_HENKAKU",id), function () tai.put(id,"ur0:tai/henkaku.suprx",1) end, true) end
		end
	end
	local order = config_order()
	for i=1, #order do
		order[i].auto = true
		out[#out+1] = order[i]
	end

	-- boot_config.txt: only the user's own lines
	local boot, twice = boot_read() or {}, {}
	for i=1, #boot do
		local path, on = boot_plugin(boot[i])
		if path and on then
			local low = path:lower()
			if not files.exists(path) then out[#out+1] = { file = path, section = "boot_config.txt", text = T("RT_CK_MISSING",path), boot = true, fix = function () return boot_set(path,false) end }
			elseif twice[low] then out[#out+1] = { file = path, section = "boot_config.txt", text = T("RT_CK_TWICE",files.nopath(path),"boot_config.txt"), boot = true, fix = function () return boot_set(path,true) end }
			elseif kernel[name_of(path)] then
				local n = kernel[name_of(path)]
				add(path, "KERNEL", T("RT_CK_BOTH",files.nopath(path)), comment(n))
			end
			twice[low] = true
		elseif not path and boot[i]:match("^%s*%-?%s*u[rx]0:") then
			out[#out+1] = { file = boot[i], section = "boot_config.txt", text = T("RT_CK_BOOTLINE",boot[i]) }
		end
	end

	-- QuickLauncher stops at the first character it does not expect
	local ql = files.exists(QUICKLAUNCHER) and files.read(QUICKLAUNCHER) or nil
	if ql and ql:find("[^%w;]") then
		out[#out+1] = { file = "quicklauncher.txt", section = "ux0:data", text = T("RT_CK_LAUNCHER"), other = true, auto = true, fix = function () return quicklauncher_write(quicklauncher_read()) end }
	end
	return out
end

local function apply(issue)
	if issue.fix == nil then return false end
	if issue.boot or issue.other then return issue.fix() != false end
	issue.fix()
	change = true
	return true
end

-- Repairs change line numbers, so the file is read again after each one.
-- only_auto: just the safe ones. Returns how many, and for each its place and what was wrong
local REPAIRS = "ux0:data/AUTOPLUGRT/repairs.txt"
function config_repair_all(only_auto)
	local done, names, why = 0, {}, {}
	for _=1, 200 do
		local list, one = config_check(), nil
		for i=1, #list do
			if list[i].fix and not one and (list[i].auto or not only_auto) then one = list[i] end
		end
		if not one then break end
		local before = #list
		if not apply(one) or #config_check() >= before then break end
		done += 1
		names[#names+1] = files.nopath(one.file).."  ("..one.section..")"
		why[#why+1] = one.text
	end
	if done > 0 then
		tai.sync()
		local text = os.date("%Y-%m-%d %H:%M").."\n"
		for i=1, done do text = text.."- "..names[i]..": "..why[i]:gsub("\n"," ").."\n" end
		files.write(REPAIRS, (text.."\n"..(files.exists(REPAIRS) and files.read(REPAIRS) or "")):sub(1,20000))
	end
	return done, names, why
end

-- Says it: where, and what was wrong
local function repairs_window(done, names, why)
	if done == 0 then ui.say(T("RT_CK_DONE",0)) return end
	local parts = {}
	for i=1, math.min(done,6) do parts[i] = names[i].."\n"..why[i] end
	if done > 6 then parts[7] = "+ "..(done-6) end
	parts[#parts+1] = T("RT_CK_FIXED_END",REPAIRS)
	parts.amber = #parts
	text_window(T("RT_CK_FIXED")..": "..done, parts, { {saccept,"OK","accept"} })
end

local function signature(list)
	local t = {}
	for i=1, #list do t[i] = list[i].section..list[i].text end
	local sum = 0
	local s = table.concat(t,"|")
	for i=1, #s do sum = (sum*31 + s:byte(i)) % 1000000007 end
	return tostring(sum)
end

function check_menu()
	local limit = 9
	local list = config_check()
	local scroll = newScroll(list,limit)
	local function again()
		list = config_check()
		local old = scroll
		scroll = newScroll(list,limit)
		if old.lim <= #list then scroll.sel, scroll.ini, scroll.lim = old.sel, old.ini, old.lim end
	end
	buttons.interval(10,6)
	while true do
		ui.read()
		ui.header(T("RT_CK"), #list > 0 and (scroll.sel.." / "..#list) or "OK")
		local y = 58
		for i=scroll.ini, scroll.lim do
			local x = list[i]
			if x then
				ui.row(20,y,920,36,i == scroll.sel)
				screen.print(40,y+9,files.nopath(x.file),1.0,x.fix and ui.text or ui.dim,0x0,__ALEFT,560)
				screen.print(925,y+10,x.section,0.85,ui.amber,0x0,__ARIGHT,300)
			end
			y += 38
		end
		ui.scrollbar(58,limit*38,scroll,limit)
		local x = list[scroll.sel]
		if x then
			draw.fillrect(20,410,920,88,ui.panel)
			ui.wrap(34,418,x.text,0.95,x.fix and ui.cyan or ui.amber,__ALEFT,890,4)
		else screen.print(480,230,T("RT_CK_OK"),1.1,ui.cyan,0x0,__ACENTER) end
		local keys = { {scancel,T("RT_CK_LATER")} }
		if x and x.fix then keys[#keys+1] = {saccept,T("RT_CK_FIX")} end
		if #list > 0 then keys[#keys+1] = {__SQUARE,T("RT_CK_FIXALL")} end
		ui.footer(keys, T("STRING_CLOSE"))
		screen.flip()

		if ui.up() then scroll:up() end
		if ui.down() then scroll:down() end
		if buttons.cancel then
			ini.write(__PATH_INI,"CHECK","seen",signature(list))
			return
		end
		if buttons.start then exit_bye_bye() end
		if x and buttons.accept and x.fix then
			if apply(x) then tai.sync() end
			again()
		elseif #list > 0 and buttons.released.square and os.message(T("RT_CK_ASK"),1) == 1 then
			repairs_window(config_repair_all())
			again()
		end
		vol_mp3()
	end
end

-- Called at every start. What the user has already seen and left as it is does not open the page again
function check_start()
	ui.back()
	message_wait(T("RT_CK_RUN"))
	if __AUTO == 1 then
		local done, names, why = config_repair_all(true)
		if done > 0 then repairs_window(done, names, why) end
	end
	local list = config_check()
	if #list == 0 then return end
	if ini.read(__PATH_INI,"CHECK","seen","") != signature(list) then check_menu() end
end
