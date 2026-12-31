--[[
	AutoPlugin Rt - one page for plugins about the same thing, and the check for plugins that fight each other.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

dofile("plugins/groups.lua")
dofile("plugins/conflicts.lua")

local function find(key)
	for i=1, #plugins do
		if plugins[i].KEY == key or plugins[i].KEY == "INSTALLP_DESC_"..key then return plugins[i] end
	end
	return nil
end

-- What is still being tried (lab = true in the lists) shows only to who wants it, or has it installed
function lab_on() return ini.read(__PATH_INI,"LOOK","lab","1") == "1" end
-- The same for those that a newer one has replaced (old = true)
function old_on() return ini.read(__PATH_INI,"LOOK","old","1") == "1" end
function old_set(on)
	ini.write(__PATH_INI,"LOOK","old",on and "1" or "0")
	groups_build()
end
function lab_hides(obj)
	if device_hides(obj) then return true end
	if not (obj.lab and not lab_on()) and not (obj.old and not old_on()) then return false end
	if obj.isgroup or not plugin_look then return false end
	return plugin_look(obj) == "off"
end
function lab_set(on)
	ini.write(__PATH_INI,"LOOK","lab",on and "1" or "0")
	groups_build()
end

-- Links the records of the list to their group; run again when the list changes
function groups_build()
	for i=1, #plugins do plugins[i].group, plugins[i].both, plugins[i].other = nil, nil, nil end
	for g=1, #GROUPS do
		local group = GROUPS[g]
		group.members, group.row = {}, nil
		for i=1, #group.items do
			local it = group.items[i]
			local obj = find(it.key)
			-- of the two "screen off" builds only the one for this console
			local oled = hw.model() == "Vita Fat"
			local other = obj and ((obj.path == "udcd_uvc_lcd_off.skprx" and oled) or (obj.path == "udcd_uvc_oled_off.skprx" and not oled))
			if other then obj.other = true end
			if obj and not obj.REMOVE and not other and not lab_hides(obj) then
				if not it.guest then obj.group = group end
				group.members[#group.members+1] = { key = it.key, obj = obj, x = it.x, needs = it.needs, alone = it.alone, no = it.no, note = it.note, sec = it.sec, both = it.both }
				if it.both then obj.both = true end
			end
		end
	end
end

function group_name(group) return group.name:sub(1,3) == "RT_" and T(group.name) or group.name end

-- What the group looks like in the main list
function group_row(group)
	if group.row then return group.row end
	local first, text, names = nil, {}, {}
	local best = group.best and group.best[1]
	for i=1, #group.members do
		local m = group.members[i]
		if m.key == best or not first then first = m.obj end
		text[#text+1] = m.obj.name.." "..m.obj.path
		names[#names+1] = (plugin_title(m.obj):gsub("^%(QuickMenuReborn%)%s*",""))
	end
	group.row = { group = group, isgroup = true, KEY = "GROUP_"..group.id, name = group_name(group), path = table.concat(text," "),
		cat = group.cat or first.cat, also = (group.cat or first.cat) == "ESSENTIAL" and first.also or nil, desc = table.concat(names,", "), v = "+"..(#group.members-1) }
	return group.row
end

function group_state(group)
	local best = "off"
	for i=1, #group.members do
		local s = plugin_look(group.members[i].obj)
		if s == "on" then return "on" elseif s == "part" or (s == "idle" and best == "off") then best = s end
	end
	return best
end

local function member(group, key)
	for i=1, #group.members do if group.members[i].key == key then return group.members[i] end end
end

-- Written in the lists: one of the two names a file of the other
local function names_it(a, b)
	local own = b.obj.path:lower()
	if own == "quickmenureborn.suprx" and (a.needs or b.needs) then return false end
	for i=1, #(a.obj.clash or {}) do if a.obj.clash[i]:lower() == own then return true end end
	for i=1, #(a.obj.replaces or {}) do if a.obj.replaces[i]:lower() == own then return true end end
	return false
end
local function fight(m, o)
	return m.alone or o.alone or (m.x and m.x == o.x) or m.no == o.key or o.no == m.key or names_it(m, o) or names_it(o, m)
end

function members_fight(m, o) return m.obj and o.obj and fight(m, o) end

-- Keeps a choice free of conflicts: want is { key = true }. Gives back who had to leave, those of the same frame aside
function group_choose(group, want, key, on)
	local m = member(group, key)
	if not on then
		want[key] = nil
		for i=1, #group.members do if group.members[i].needs == key then want[group.members[i].key] = nil end end
		return
	end
	local left = {}
	for i=1, #group.members do
		local o = group.members[i]
		if o.key != key and fight(m, o) then
			if want[o.key] and not (m.x and m.x == o.x) then left[#left+1] = plugin_title(o.obj) end
			want[o.key] = nil
		end
	end
	if m.needs then
		want[m.needs] = true
		local base = member(group, m.needs)
		for i=1, #group.members do
			local o = group.members[i]
			if base and o.key != base.key and o.key != key and want[o.key] and fight(base, o) then left[#left+1] = plugin_title(o.obj) want[o.key] = nil end
		end
	end
	want[key] = true
	for i=1, #group.members do
		local o = group.members[i]
		if o.needs and not want[o.needs] then want[o.key] = nil end
	end
	return left
end

function group_start(group)
	local want, any = {}, false
	for i=1, #group.members do
		if plugin_state(group.members[i].obj) != "off" then want[group.members[i].key] = true any = true end
	end
	if not any and not group.topic then
		local best = __VERSION == "3.60" and group.best360 or group.best or {}
		for i=1, #best do if member(group, best[i]) then want[best[i]] = true end end
	end
	return want
end

local function is_best(group, key)
	local best = __VERSION == "3.60" and group.best360 or group.best or {}
	for i=1, #best do if best[i] == key then return true end end
	return false
end

-- Installs and removes what is needed to reach the choice. New files come first: without them nothing changes.
function group_apply(group, want)
	local add, drop = {}, {}
	for i=1, #group.members do
		local m = group.members[i]
		local state = plugin_state(m.obj)
		if want[m.key] and state != "on" then add[#add+1] = m elseif not want[m.key] and state != "off" then drop[#drop+1] = m end
	end
	if #add == 0 and #drop == 0 then return true end
	-- when something comes in, what leaves its place has already been said
	if #add == 0 then
		local names = {}
		for i=1, #drop do names[i] = plugin_title(drop[i].obj) end
		if not ui.sure(T("HUB_UNINSTALL"),table.concat(names,"\n")) then return false end
	end
	for i=1, #add do
		local reason = plugin_blocked(add[i].obj)
		if reason and not add[i].needs and not add[i].obj.requires then os.message(plugin_title(add[i].obj).."\n\n"..reason) return false end
		ui.step(i-1,#add,plugin_title(add[i].obj))
		local ok, bad = ensure_plugin_assets(add[i].obj)
		ui.step()
		if not ok then os.message(T("HUB_DOWNLOAD_FAILED",plugin_title(add[i].obj),bad or "?")) return false end
	end
	-- add-ons leave before the plugin they need, and arrive after it
	for pass=1, 2 do
		for i=1, #drop do
			if (pass == 1) == (drop[i].needs != nil) then
				local ok, why = plugin_uninstall_record(drop[i].obj)
				if not ok and why then os.message(why) return false end
			end
		end
	end
	local failed = {}
	for pass=1, 2 do
		for i=1, #add do
			if (pass == 2) == (add[i].needs != nil) then
				if not plugins_installation(add[i].obj, { quiet = true }) then failed[#failed+1] = plugin_title(add[i].obj) end
			end
		end
	end
	if #failed > 0 then os.message(T("HUB_BATCH_SKIPPED").."\n"..table.concat(failed,"\n")) return false end
	ui.say(T("RT_AM_DONE"))
	return true
end

-- What the page says about each plugin. Asking the config at every frame is what made it slow
local function look_inside(group)
	local seen = {}
	for i=1, #group.members do
		local obj = group.members[i].obj
		local out, rivals, fights = {}, plugin_rivals(obj), plugin_clashes(obj)
		for j=1, #rivals do out[j] = plugin_title(rivals[j]) end
		for j=1, #fights do
			local inside = false
			for k=1, #group.members do if group.members[k].obj.path:lower() == fights[j]:lower() then inside = true end end
			if not inside then out[#out+1] = fights[j] end
		end
		seen[i] = { state = plugin_state(obj), look = plugin_look(obj), title = (plugin_title(obj):gsub("^%(QuickMenuReborn%)%s*(.+)$","%1"):gsub("^%((.+)%)$","%1")),
			fights = #out > 0 and T("HUB_NOT_WITH")..": "..table.concat(out,", ") or nil, maybe = (function () local m = plugin_maybes(obj.path,true) return #m > 0 and T("RT_CM")..": "..table.concat(m,", ") or nil end)() }
	end
	return seen
end

-- from: the row it opens from, see ui.zoom. Inside nothing moves in the background
local page
function group_page(group, from)
	page(group, from)
	ui.unsaved = nil
end
local PICTURE = { ESSENTIAL = "essential", HOME = "home", SCREEN = "screen", PERF = "speed", CONTROLS = "controls", NETWORK = "network", STORAGE = "memory", GAMES = "games", SYSTEM = "system", LIBRARY = "stack" }
page = function (group, from)
	local icon = ICON[group.id == "QUICKMENU" and "quickmenu" or PICTURE[group.cat] or "options"]
	local before = ui.still
	ui.still = true
	from = from or { x = 20, y = 253, w = 920, h = 38, paint = ui.back }
	ui.zoom(from, group_name(group))
	local want, seen = group_start(group), look_inside(group)
	-- "touched" is what whoever holds the console has changed; "pending" is also a plugin that was already there
	-- half installed or off, and that is no reason to ask before leaving
	local function mark() local out = {} for i=1, #group.members do out[i] = want[group.members[i].key] and "1" or "0" end return table.concat(out) end
	local opened = mark()
	ui.unsaved = function () return mark() != opened end
	-- the rows of the page: the members, and the title of each part before its first one. A part where one leaves the
	-- place to the other is drawn in a frame (box = its letter)
	local rows, limit, told = {}, 7, {}
	for i=1, #group.members do
		local m, p = group.members[i], group.members[i-1]
		if i == 1 or p.sec != m.sec or p.x != m.x then
			local rival = false
			for j=1, #group.members do if m.x and j != i and group.members[j].x == m.x then rival = true end end
			local name = m.sec and (m.sec:sub(1,3) == "RT_" and T(m.sec) or m.sec) or nil
			-- the title once in one frame. How many can be chosen is told by the marks: round, one only; square, any
			if rival and told[m.x] == (name or "") then name = nil end
			if rival then told[m.x] = m.sec and name or told[m.x] or "" end
			if name then rows[#rows+1] = { head = name, icon = rival and ICON.lock or ICON.options, box = rival and m.x or nil } end
			rows.now = rival and m.x or nil
		end
		rows[#rows+1] = { m = m, at = i, box = rows.now }
	end
	local scroll = newScroll(rows,limit)
	for i=1, #rows do
		if rows[i].m and is_best(group, rows[i].m.key) then
			while scroll.sel < i and scroll:down() do end
			break
		end
	end
	buttons.interval(10,6)
	while true do
		ui.read()
		ui.header(group_name(group), nil, icon, T("RT_G_TITLE"))
		local pending = false
		for i=1, #group.members do if (want[group.members[i].key] == true) != (seen[i].state == "on") then pending = true end end
		local y = 58
		local i = scroll.ini
		while i <= scroll.lim do
			local b, n = rows[i] and rows[i].box, 1
			while b and i+n <= scroll.lim and rows[i+n] and rows[i+n].box == b do n += 1 end
			if b then
				ui.choice(14,58+(i-scroll.ini)*40-1,930,n*40)
			end
			i += n
		end
		for i=scroll.ini, scroll.lim do
			local m, n = rows[i] and rows[i].m, rows[i] and rows[i].at
			if rows[i] and rows[i].head then ui.section(20,y+1,920,38,rows[i])
			elseif m then
				local indent = m.needs and 26 or 0
				local on = want[m.key] == true
				ui.row(20,y,920,38,i == scroll.sel)
				if rows[i].box then
					ui.radio(48+indent,y+19,on)
				else ui.check(48+indent,y+19,on) end
				ui.titled(72+indent,y+10,seen[n].title,1.0,on and ui.text or ui.dim,430,m.obj.lab)
				screen.print(700,y+12,(m.obj.v or "").."  "..plugin_day(m.obj),0.75,ui.dim,0x0,__ARIGHT,190)
				local tag, tint = "", ui.cyan
				if seen[n].look != "off" then tag, tint = state_text(seen[n].look)
				elseif is_best(group, m.key) then tag, tint = T("RT_G_BEST"), ui.magenta
				elseif m.needs then tag, tint = T("RT_G_ADDON"), ui.dim
				elseif m.obj.old then tag, tint = T("RT_OLD"), ui.dim end
				if tag != "" then ui.chip(934,y+12,tag,0.75,tint,200) end
			end
			y += 40
		end
		ui.scrollbar(58,limit*40,scroll,limit)
		local m = rows[scroll.sel] and rows[scroll.sel].m
		if m then
			-- why this one and not the others, then what it does, then who it fights with
			draw.fillrect(20,346,920,150,ui.panel)
			local note = m.note and rawget(LANGUAGE,m.note) or ""
			local ty = 354
			if note != "" then ty += ui.wrap(34,ty,note,0.95,ui.cyan,__ALEFT,890,2) + 6 end
			ui.wrap(34,ty,m.obj.desc or "",0.85,ui.text,__ALEFT,890,note != "" and 3 or 5)
			local s = seen[rows[scroll.sel].at]
			if s.fights or s.maybe then
				ui.sign(34,472,s.fights and 1 or 2)
				screen.print(62,474,s.fights or s.maybe,0.85,s.fights and ui.red or ui.amber,0x0,__ALEFT,862)
			end
		end
		ui.footer({ {scancel,T("STRING_BACK")}, {saccept,T("RT_G_SELECT")}, {__TRIANGLE,T("HUB_DETAILS")}, {__SQUARE,T("RT_G_APPLY")} })
		screen.flip()

		if ui.up() then scroll:up() end
		if ui.down() then scroll:down() end
		if ui.cancel() then
			if not pending or mark() == opened or os.message(T("RT_G_LEAVE"),1) == 1 then
				ui.zoom(from, group_name(group), true)
				ui.still = before
				return
			end
		end
		if m and buttons.accept then
			local left = group_choose(group, want, m.key, not want[m.key])
			if left and #left > 0 then ui.say(T("RT_GS_SWAP",table.concat(left,", "))) end
		end
		if m and buttons.released.triangle then
			local same = mark() == opened
			plugin_info(m.obj, { x = 20, y = 58+(scroll.sel-scroll.ini)*40, w = 920, h = 38, paint = ui.back })
			seen = look_inside(group)
			-- it can be installed or removed from its own page
			if same then want = group_start(group) opened = mark() end
		end
		if buttons.released.square and pending then
			group_apply(group, want)
			want, seen = group_start(group), look_inside(group)
			opened = mark()
		end
		vol_mp3()
	end
end

------------------------------------------------------------------ conflicts
-- One side of CONFLICTS: a file of config.txt, or an app
local function side_on(x)
	local id = x:match("^app:(.+)$")
	if id then return game.exists(id) end
	return plugin_file_active(x)
end
function side_name(x)
	local id = x:match("^app:(.+)$")
	if not id then return plugin_of(x) end
	for i=1, #apps do if apps[i].id == id then return apps[i].name end end
	return id
end
local function pair_key(a, b)
	a, b = a:lower(), b:lower()
	return a < b and a.."|"..b or b.."|"..a
end
local function each_pair(sure, funct)
	for i=1, #CONFLICTS do
		local c = CONFLICTS[i]
		if (c[5] == true) == sure then for j=1, #c[2] do funct(c[1], c[2][j], c) end end
	end
end
-- Pairs that may give trouble: { a, b, why, hand }. all: also those of which it was said that they are fine
function config_maybe(all)
	local out = {}
	each_pair(false, function (a, b, c)
		if side_on(a) and side_on(b) and (all or ini.read(__PATH_INI,"MAYBE",pair_key(a, b),"") != "ok") then out[#out+1] = { a = a, b = b, why = c[3], hand = c[6] } end
	end)
	return out
end
-- Everything a file is known to go badly with: { { name, why, sure, on } }
function file_conflicts(file)
	local out = {}
	file = file:lower()
	for k=1, 2 do
		each_pair(k == 1, function (a, b, c)
			local o = a:lower() == file and b or b:lower() == file and a or nil
			if o then out[#out+1] = { name = side_name(o), why = c[3], sure = k == 1, on = side_on(o) } end
		end)
	end
	return out
end
-- Names of the possible ones, for a card; only: just those that are there now
function plugin_maybes(file, only)
	local out, seen, why, list = {}, {}, nil, file_conflicts(file)
	for i=1, #list do
		local c = list[i]
		if not c.sure and (c.on or not only) and not seen[c.name] then seen[c.name] = true out[#out+1] = c.name why = why or c.why end
	end
	return out, why
end
-- { file or KEY = 1 (conflict) or 2 (possible) } of what is active: the road signs of the lists
function conflict_signs()
	local out, list, soft = {}, config_conflicts(), config_maybe()
	for i=1, #soft do out[soft[i].a:lower()] = 2 out[soft[i].b:lower()] = 2 end
	for i=1, #list do
		local c = list[i]
		out[c.oa and c.oa.KEY or c.a:lower()] = 1
		out[c.ob and c.ob.KEY or c.b:lower()] = 1
	end
	return out
end
-- Pairs of active plugins that should not be together: { a = file, b = file }
function config_conflicts()
	local out, seen = {}, {}
	local function add(a, b)
		a, b = a:lower(), b:lower()
		if a == b or not plugin_file_active(a) or not plugin_file_active(b) then return end
		local key = a < b and a.."|"..b or b.."|"..a
		if not seen[key] then seen[key] = true out[#out+1] = { a = a, b = b } end
	end
	for i=1, #plugins do
		local p = plugins[i]
		if p.path and plugin_file_active(p.path) then
			for j=1, #(p.clash or {}) do add(p.path, p.clash[j]) end
			-- two versions of one plugin; second files of the same package are not a conflict
			for j=1, #(p.replaces or {}) do
				local r = p.replaces[j]:lower()
				if r != (p.path2 or ""):lower() then add(p.path, r) end
			end
		end
	end
	for i=1, #plugins do
		if plugin_state(plugins[i]) != "off" then
			local rivals = plugin_rivals(plugins[i])
			for j=1, #rivals do
				local a, b = plugins[i], rivals[j]
				local key = a.KEY < b.KEY and a.KEY..b.KEY or b.KEY..a.KEY
				if not seen[key] then seen[key] = true out[#out+1] = { a = plugin_title(a), b = plugin_title(b), oa = a, ob = b } end
			end
		end
	end
	each_pair(true, function (a, b, c)
		if side_on(a) and side_on(b) then add(a, b) if out[#out] and pair_key(out[#out].a,out[#out].b) == pair_key(a, b) then out[#out].why, out[#out].hand = c[3], c[6] end end
	end)
	for g=1, #GROUPS do
		local ms = GROUPS[g].members or {}
		for i=1, #ms do
			for j=i+1, #ms do
				if fight(ms[i], ms[j]) then
					if plugin_state(ms[i].obj) != "off" and plugin_state(ms[j].obj) != "off" then add(ms[i].obj.path, ms[j].obj.path) end
				end
			end
		end
	end
	return out
end

-- n: the one that stays
local function drop_one(c, n)
	if c.oa then plugin_uninstall_record(n == 1 and c.ob or c.oa) else plugin_drop(n == 1 and c.b or c.a) end
end

-- Asks which of the two stays
local function settle(c)
	if c.hand then os.message(T(c.why).."\n\n"..T("RT_CM_HAND")) return false end
	local n = popup_menu(T("RT_CF_KEEP"), { c.a, c.b })
	if not n then return false end
	drop_one(c, n)
	return true
end

-- When the app opens: each pair is asked about once
function conflicts_start()
	local list, names = config_conflicts(), {}
	for i=1, #list do names[i] = list[i].a.."+"..list[i].b end
	table.sort(names)
	local mark = table.concat(names,",")
	if mark == ini.read(__PATH_INI,"CHECK","conflicts","") then return end
	ini.write(__PATH_INI,"CHECK","conflicts",mark)
	local done = false
	for i=1, #list do if not list[i].hand and settle(list[i]) then done = true end end
	if done then tai.sync() end
end

-- Before the restart. First the repairs that need no choice, then each pair of plugins that cannot stay together: who is
-- there decides.
function conflicts_exit()
	ui.back()
	message_wait(T("RT_CK_EXIT"))
	if __AUTO == 1 then config_repair_all(true) end
	local seen = {}
	for _=1, 12 do
		local list, c = config_conflicts(), nil
		for i=1, #list do if not c and not list[i].hand and not seen[list[i].a.."+"..list[i].b] then c = list[i] end end
		if not c then break end
		seen[c.a.."+"..c.b] = true
		local n = popup_menu(T("RT_CK_EXIT_PAIR"), { T("RT_CF_KEEP").."  "..c.a, T("RT_CF_KEEP").."  "..c.b, T("RT_CF_BOTH") })
		if n == 1 or n == 2 then drop_one(c, n) tai.sync() end
	end
end
-- After config.txt has been changed by hand or by a profile: only the pairs that were not there before
function conflicts_new(before)
	local old, list = {}, config_conflicts()
	for i=1, #before do old[before[i].a.."+"..before[i].b] = true end
	for i=1, #list do
		local c = list[i]
		if not old[c.a.."+"..c.b] and not c.hand then
			local n = popup_menu(T("RT_CK_EXIT_PAIR"), { T("RT_CF_KEEP").."  "..plugin_of(c.a), T("RT_CF_KEEP").."  "..plugin_of(c.b), T("RT_CF_BOTH") })
			if n == 1 or n == 2 then drop_one(c, n) tai.sync() end
		end
	end
end
function conflicts_menu()
	ui.menu(T("RT_CF"), function ()
		local items, list, soft = {}, config_conflicts(), config_maybe()
		if #list > 0 then items[1] = { head = T("RT_CF"), icon = ICON.fight } end
		for i=1, #list do
			local c = list[i]
			items[#items+1] = { text = (c.oa and c.a or side_name(c.a)).."   x   "..(c.ob and c.b or side_name(c.b)), sub = c.why and T(c.why), desc = T(c.hand and "RT_CM_HAND" or "RT_CF_PAIR"), sign = 1, tint = ui.red, funct = function () if settle(c) then tai.sync() change = true end end }
		end
		if #soft > 0 then items[#items+1] = { head = T("RT_CM"), icon = ICON.warning } end
		for i=1, #soft do
			local c = soft[i]
			items[#items+1] = { text = side_name(c.a).."   +   "..side_name(c.b), sub = T(c.why), desc = T(c.why), sign = 2, tint = ui.amber, funct = function ()
				local names, drop = {}, {}
				for k=1, 2 do
					local x = k == 1 and c.a or c.b
					if not c.hand and not x:find("^app:") then names[#names+1] = T("RT_CM_DROP",side_name(x)) drop[#drop+1] = x end
				end
				names[#names+1] = T("RT_CM_FINE")
				local n = popup_menu(T("RT_CM").."\n"..T(c.why), names)
				if not n then return end
				if drop[n] then plugin_drop(drop[n]) tai.sync() change = true else ini.write(__PATH_INI,"MAYBE",pair_key(c.a, c.b),"ok") end
			end }
		end
		local main = config_stats().main
		if #items > 0 and main > 0 then items[#items+1] = { text = T("RT_CM_MAIN",main), sub = T("RT_CM_MAIN_D"), desc = T("RT_CM_MAIN_D"), icon = ICON.memory } end
		if #items == 0 then items[1] = { text = T("RT_CF_NONE"), desc = T("RT_CF_DESC"), tint = ui.cyan } end
		return items
	end)
end
