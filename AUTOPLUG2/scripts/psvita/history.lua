--[[
	AutoPlugin Rt - the time machine: every change of config.txt stays here, whoever made it, and one can go back to any.
	A point is a whole copy of the file: ur0:data/AUTOPLUGRT/history/<date and time>[-<tag>].txt
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

HISTORY = "ur0:data/AUTOPLUGRT/history/"
HISTORY_MOST = 40
history_tag = nil	-- what is being done, while it is done: "G_SPEED" for an aim
local TOGETHER = 20	-- seconds: what is done in one go is one point
local last, cache = nil, {}

-- Each plugin of a config.txt: "section|file" = "on" or "off"
function config_lines(text)
	local out, section = {}, "?"
	for raw in (text:gsub("\r","").."\n"):gmatch("(.-)\n") do
		local line = raw:gsub("^%s+",""):gsub("%s+$","")
		if line:sub(1,1) == "*" then section = line:sub(2):upper()
		else
			local off = line:match("^#+%s*(%S+%.[sS][kKuU][pP][rR][xX])$")
			local path = off or line:match("^(%S+%.[sS][kKuU][pP][rR][xX])$")
			if path then out[section.."|"..path:lower()] = off and "off" or "on" end
		end
	end
	return out
end
-- From one text to another: { { path, section, what } }, what is "+", "-", "on" or "off"
function config_changes(before, after)
	local old, new, out = config_lines(before), config_lines(after), {}
	local function add(key, what)
		local section, path = key:match("^(.-)|(.+)$")
		out[#out+1] = { path = path, section = section, what = what }
	end
	for key, state in pairs(new) do
		if not old[key] then add(key,"+") elseif old[key] != state then add(key,state) end
	end
	for key in pairs(old) do if not new[key] then add(key,"-") end end
	table.sort(out, function (a, b) if a.path != b.path then return a.path < b.path end return a.section < b.section end)
	return out
end

-- The names, the oldest first
function history_list()
	local out, found = {}, files.exists(HISTORY) and files.list(HISTORY) or {}
	for i=1, #found do
		local n = (found[i].name or ""):match("^(%d+[%w_%-]*)%.txt$")
		if n and #n:match("^%d+") == 14 then out[#out+1] = n end
	end
	table.sort(out)
	return out
end
function history_text(name)
	if cache[name] == nil then local f = HISTORY..name..".txt" cache[name] = files.exists(f) and files.read(f) or false end
	return cache[name] or nil
end
local function drop(name) files.delete(HISTORY..name..".txt") cache[name] = nil end

local function put(text, tag)
	files.mkdir("ur0:data/") files.mkdir("ur0:data/AUTOPLUGRT/") files.mkdir(HISTORY)
	local list, stamp = history_list(), os.date("%Y%m%d%H%M%S")
	-- the clock went back, or two in the same second: it still comes after the others
	local newest = list[#list] and list[#list]:sub(1,14)
	if newest and newest >= stamp then stamp = string.format("%.0f",tonumber(newest)+1) end
	local name = stamp..(tag and "-"..tag or "")
	files.write(HISTORY..name..".txt",text)
	if files.read(HISTORY..name..".txt") != text then drop(name) return nil end
	cache[name] = text
	for i=1, #list+1-HISTORY_MOST do drop(list[i]) end
	return name
end

-- Called by tai.sync after it has written: what there was, what there is
function history_add(before, after)
	local list = history_list()
	local tail = list[#list]
	if not tail and before and before != "" then tail = put(before,"FIRST") end
	if tail and history_text(tail) == after then return end
	local tag, now = history_tag, os.time()
	local name = put(after,tag)
	-- the lines of one job make one point
	if name and last and last.name == tail and last.tag == tag and now-last.at <= TOGETHER then drop(last.name) end
	if name then last = { name = name, tag = tag, at = now } end
end
-- The point of now, made if it is not there. What comes after it is another one
function history_point()
	last = nil
	local text = files.exists(tai.path) and files.read(tai.path) or nil
	if not text or text == "" then return nil end
	local list = history_list()
	if #list > 0 and history_text(list[#list]) == text then return list[#list] end
	return put(text,#list == 0 and "FIRST" or "OUT")
end
-- At every start: did somebody else change the file? And the one with which the last start went well, said by Tai Zeppelin
local GOOD, PROVED = "ur0:tai/zeppelin/config.good", HISTORY.."proved.lst"
function history_start()
	history_point()
	local good = files.exists(GOOD) and files.read(GOOD)
	if not good or good == "" then return end
	local list = history_list()
	for i=#list, 1, -1 do
		if history_text(list[i]) == good then
			local said = files.exists(PROVED) and files.read(PROVED) or ""
			if not said:find(list[i],1,true) then files.write(PROVED,(list[i].."\n"..said):sub(1,2000)) end
			return
		end
	end
end
local function proved() return files.exists(PROVED) and files.read(PROVED) or "" end

-- Goes back. Plugins that are no longer on the Vita are said first
function history_back(name, ask)
	local text = history_text(name)
	if not text or not text:find("*",1,true) then os.message(T("RT_PF_BAD",name)) return false end
	local gone = profile_missing(text)
	if ask or #gone > 0 then
		local most = {}
		for i=1, math.min(#gone,6) do most[i] = gone[i] end
		if os.message(T("RT_TM_ASK")..(#gone > 0 and "\n\n"..T("RT_PF_MISSING",#gone).."\n"..table.concat(most,"\n")..(#gone > 6 and "\n..." or "") or ""),1) != 1 then return false end
	end
	last, history_tag = nil, "BACK"
	local ok = config_take(text)
	last, history_tag = nil, nil
	if ok then ui.say(T("RT_TM_DONE")) else os.message(T("RT_WRITE_FAILED",tai.path)) end
	return ok
end

-- When, as one says it
local function when(name)
	local y, m, d, h, i = name:match("^(%d%d%d%d)(%d%d)(%d%d)(%d%d)(%d%d)")
	local day = y..m..d
	if day == os.date("%Y%m%d") then return T("RT_TM_TODAY"), h..":"..i end
	if day == os.date("%Y%m%d",os.time()-86400) then return T("RT_TM_YESTERDAY"), h..":"..i end
	return plugin_day({ date = y.."-"..m.."-"..d }), h..":"..i
end
local WORD = { ["+"] = "RT_QP_ADDED", ["-"] = "RT_QP_REMOVED", on = "HUB_STATE_ON_SHORT", off = "HUB_LINE_OFF" }
local MARK = { ["+"] = "+ ", ["-"] = "- ", on = "ON ", off = "OFF " }
local function tint_of(what) return (what == "+" or what == "on") and ui.green or what == "-" and ui.red or ui.amber end

local function point_menu(name)
	local now = table.concat(tai.raw,"\n").."\n"
	local day, hour = when(name)
	local back = false
	ui.menu(day.."  "..hour, function ()
		if back then return { { text = T("RT_TM_DONE"), icon = ICON.check, tint = ui.green } } end
		local list = config_changes(now,history_text(name) or "")
		local out = { { text = T("RT_TM_BACK"), desc = T("RT_TM_BACK_D"), icon = ICON.refresh, tint = ui.cyan, funct = function () back = history_back(name,true) end },
			{ text = T("RT_PF_VIEW"), desc = "config.txt", icon = ICON.eye, funct = function () view_text(day.."  "..hour,history_text(name) or "",function () back = history_back(name,true) return back end) end },
			{ head = T("RT_TM_WHAT"), icon = ICON.list } }
		for i=1, #list do
			local c = list[i]
			out[#out+1] = { text = plugin_name_of(c.path), desc = "*"..c.section.."   "..c.path, value = T(WORD[c.what]), chip = tint_of(c.what), icon = c.what == "+" and ICON.plus or c.what == "-" and ICON.trash or ICON.start }
		end
		if #list == 0 then out[#out+1] = { text = T("RT_TM_SAME"), icon = ICON.check, tint = ui.dim } end
		return out
	end)
end

function history_page(_, from)
	local title = T("RT_TM")
	history_point()
	if from and from.paint then ui.zoom(from,title) end
	local LIMIT, HIGH = 6, 73
	local list, scroll, good
	local function build(at)
		local names = history_list()
		good, list = proved(), {}
		for i=#names, 1, -1 do
			local it = { name = names[i], tag = names[i]:match("^%d+%-(.+)$") }
			it.day, it.hour = when(it.name)
			it.list = i > 1 and config_changes(history_text(names[i-1]) or "",history_text(it.name) or "") or {}
			it.plus, it.minus = 0, 0
			local words, seen = {}, {}
			for k=1, #it.list do	-- a plugin of more than one file, or in more than one section, is one
				local c = it.list[k]
				local word = MARK[c.what]..plugin_name_of(c.path)
				if not seen[word] then
					seen[word] = true
					if c.what == "+" or c.what == "on" then it.plus += 1 else it.minus += 1 end
					if #words < 6 then words[#words+1] = word end
				end
			end
			it.words = #words > 0 and table.concat(words,"   ") or T(i == 1 and "RT_TM_FIRST_D" or "RT_TM_ORDER")
			local goal = it.tag and it.tag:match("^G_(%u+)$")
			it.title = goal and T("RT_GL_"..goal) or T(it.tag == "FIRST" and "RT_TM_FIRST" or it.tag == "OUT" and "RT_TM_OUT" or it.tag == "BACK" and "RT_TM_WENT" or "RT_TM_CHANGE")
			it.good = good:find(it.name,1,true) != nil
			list[#list+1] = it
		end
		scroll = newScroll(list,LIMIT)
		for _=2, math.min(at or 1,#list) do scroll:down() end
	end
	build()
	local function paint()
		ui.header(title,#list.." / "..HISTORY_MOST)
		for i=scroll.ini, scroll.lim do
			local it = list[i]
			if it then
				local y, on = 58+(i-scroll.ini)*HIGH, i == scroll.sel
				local tint = i == 1 and ui.cyan or it.good and ui.green or ui.dim
				-- the line of time
				screen.print(122,y+12,it.day,ui.fit_width(it.day,ui.fit(0.8),108),on and ui.text or ui.dim,0x0,__ARIGHT,112)
				screen.print(122,y+34,it.hour,ui.fit(1.0),on and ui.cyan or ui.text,0x0,__ARIGHT)
				if i > 1 then draw.fillrect(145,y-6,3,34,ui.line) end
				if i < #list then draw.fillrect(145,y+34,3,34,ui.line) end
				draw.circle(146,y+32,11,tint,28)
				draw.circle(146,y+32,8,color.new(8,14,30),28)
				if i == 1 or it.good then draw.circle(146,y+32,5,tint,24) end
				draw.fillrect(172,y,768,66,ui.panel)
				ui.row(172,y,768,66,on)
				draw.rect(172,y,768,66,on and ui.cyan or ui.line)
				local x = 930
				if i == 1 then x -= ui.chip(x,y+10,T("RT_PF_NOW"),0.7,ui.cyan,170)+8 end
				if it.good then x -= ui.chip(x,y+10,T("RT_TM_GOOD"),0.7,ui.green,220)+8 end
				if it.minus > 0 then x -= ui.chip(x,y+10,"-"..it.minus,0.7,ui.red,60)+8 end
				if it.plus > 0 then x -= ui.chip(x,y+10,"+"..it.plus,0.7,ui.green,60)+8 end
				screen.print(188,y+9,it.title,ui.fit_width(it.title,ui.fit(1.0),x-196),on and ui.cyan or ui.text,0x0,__ALEFT,x-192)
				screen.print(188,y+38,it.words,ui.fit(0.78),ui.dim,0x0,__ALEFT,736)
			end
		end
		ui.scrollbar(58,LIMIT*HIGH-7,scroll,LIMIT)
		if #list == 0 then screen.print(480,240,T("RT_TM_EMPTY"),ui.fit(1.0),ui.dim,0x0,__ACENTER,900) end
		ui.footer({ {scancel,T("STRING_BACK")}, {saccept,T("RT_OPEN")} })
	end
	buttons.interval(10,6)
	while true do
		ui.read()
		paint()
		screen.flip()
		if ui.up() then scroll:up() end
		if ui.down() then scroll:down() end
		if buttons.released.l then for _=1, LIMIT do scroll:up() end elseif buttons.released.r then for _=1, LIMIT do scroll:down() end end
		if ui.cancel() then break end
		if buttons.accept and list[scroll.sel] then
			local at = scroll.sel
			ui.open({ x = 172, y = 58+(at-scroll.ini)*HIGH, w = 768, h = 66, paint = paint },function () point_menu(list[at].name) end)
			build(at)
			buttons.interval(10,6)
		end
		vol_mp3()
	end
	if from and from.paint then ui.zoom(from,title,true) end
end
