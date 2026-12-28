--[[
	AutoPlugin Rt - one page for plugins about the same thing, and the check for plugins that fight each other.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

dofile("plugins/groups.lua")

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
	for i=1, #plugins do plugins[i].group = nil end
	for g=1, #GROUPS do
		local group = GROUPS[g]
		group.members, group.row = {}, nil
		for i=1, #group.items do
			local it = group.items[i]
			local obj = find(it.key)
			-- of the two "screen off" builds only the one for this console
			local oled = hw.model() == "Vita Fat"
			local other = obj and ((obj.path == "udcd_uvc_lcd_off.skprx" and oled) or (obj.path == "udcd_uvc_oled_off.skprx" and not oled))
			if obj and not obj.REMOVE and not other and not lab_hides(obj) then
				obj.group = group
				group.members[#group.members+1] = { key = it.key, obj = obj, x = it.x, needs = it.needs, alone = it.alone, no = it.no, note = it.note }
			end
		end
	end
end

function group_name(group) return group.name:sub(1,3) == "RT_" and T(group.name) or group.name end

-- What the group looks like in the main list
function group_row(group)
	if group.row then return group.row end
	local first, text = nil, {}
	local best = group.best and group.best[1]
	for i=1, #group.members do
		local m = group.members[i]
		if m.key == best or not first then first = m.obj end
		text[#text+1] = m.obj.name.." "..m.obj.path
	end
	group.row = { group = group, isgroup = true, KEY = "GROUP_"..group.id, name = group_name(group), path = table.concat(text," "),
		cat = first.cat, desc = first.desc, v = "+"..(#group.members-1) }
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

-- Keeps a choice free of conflicts: want is { key = true }
function group_choose(group, want, key, on)
	local m = member(group, key)
	if not on then
		want[key] = nil
		for i=1, #group.members do if group.members[i].needs == key then want[group.members[i].key] = nil end end
		return
	end
	for i=1, #group.members do
		local o = group.members[i]
		if o.key != key and (m.alone or o.alone or (m.x and m.x == o.x) or m.no == o.key or o.no == key) then want[o.key] = nil end
	end
	if m.needs then want[m.needs] = true end
	want[key] = true
	for i=1, #group.members do
		local o = group.members[i]
		if o.needs and not want[o.needs] then want[o.key] = nil end
	end
end

function group_start(group)
	local want, any = {}, false
	for i=1, #group.members do
		if plugin_state(group.members[i].obj) != "off" then want[group.members[i].key] = true any = true end
	end
	if not any then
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
			fights = #out > 0 and T("HUB_NOT_WITH")..": "..table.concat(out,", ") or nil }
	end
	return seen
end

-- from: the row it opens from, see ui.zoom. Inside nothing moves in the background
function group_page(group, from)
	local before = ui.still
	ui.still = true
	from = from or { x = 20, y = 253, w = 920, h = 38, paint = ui.back }
	ui.zoom(from, group_name(group))
	local want, seen = group_start(group), look_inside(group)
	-- "touched" is what whoever holds the console has changed; "pending" is also a plugin that was already there
	-- half installed or off, and that is no reason to ask before leaving
	local function mark() local out = {} for i=1, #group.members do out[i] = want[group.members[i].key] and "1" or "0" end return table.concat(out) end
	local opened = mark()
	local scroll, limit = newScroll(group.members,7), 7
	for i=1, #group.members do if is_best(group, group.members[i].key) then for _=2, i do scroll:down() end break end end
	buttons.interval(10,6)
	while true do
		ui.read()
		ui.header(group_name(group), T("RT_G_TITLE"))
		local pending = false
		for i=1, #group.members do if (want[group.members[i].key] == true) != (seen[i].state == "on") then pending = true end end
		local y = 58
		for i=scroll.ini, scroll.lim do
			local m = group.members[i]
			if m then
				local indent = m.needs and 26 or 0
				local on = want[m.key] == true
				ui.row(20,y,920,38,i == scroll.sel)
				if m.x then
					ui.radio(48+indent,y+19,on)
				else ui.check(48+indent,y+19,on) end
				ui.titled(72+indent,y+10,seen[i].title,1.0,on and ui.text or ui.dim,430,m.obj.lab)
				screen.print(700,y+12,(m.obj.v or "").."  "..plugin_day(m.obj),0.75,ui.dim,0x0,__ARIGHT,190)
				local tag, tint = "", ui.cyan
				if seen[i].look != "off" then tag, tint = state_text(seen[i].look)
				elseif is_best(group, m.key) then tag, tint = T("RT_G_BEST"), ui.magenta
				elseif m.needs then tag, tint = T("RT_G_ADDON"), ui.dim
				elseif m.obj.old then tag, tint = T("RT_OLD"), ui.dim end
				if tag != "" then ui.chip(934,y+12,tag,0.75,tint,200) end
			end
			y += 40
		end
		ui.scrollbar(58,limit*40,scroll,limit)
		local m = group.members[scroll.sel]
		if m then
			-- why this one and not the others, then what it does, then who it fights with
			draw.fillrect(20,346,920,150,ui.panel)
			local note = m.note and rawget(LANGUAGE,m.note) or ""
			local ty = 354
			if note != "" then ty += ui.wrap(34,ty,note,0.95,ui.cyan,__ALEFT,890,2) + 6 end
			ui.wrap(34,ty,m.obj.desc or "",0.85,ui.text,__ALEFT,890,note != "" and 3 or 5)
			if seen[scroll.sel].fights then screen.print(34,474,seen[scroll.sel].fights,0.85,ui.red,0x0,__ALEFT,890) end
		end
		ui.footer({ {scancel,T("STRING_BACK")}, {saccept,T("RT_G_SELECT")}, {__TRIANGLE,T("HUB_DETAILS")}, {__SQUARE,T("RT_G_APPLY")} }, T("STRING_CLOSE"))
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
		if m and buttons.accept then group_choose(group, want, m.key, not want[m.key]) end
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
		if buttons.start then exit_bye_bye() end
		vol_mp3()
	end
end

------------------------------------------------------------------ conflicts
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
	for g=1, #GROUPS do
		local ms = GROUPS[g].members or {}
		for i=1, #ms do
			for j=i+1, #ms do
				if (ms[i].x and ms[i].x == ms[j].x) or ms[i].alone or ms[j].alone or ms[i].no == ms[j].key or ms[j].no == ms[i].key then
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
	for i=1, #list do if settle(list[i]) then done = true end end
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
		for i=1, #list do if not c and not seen[list[i].a.."+"..list[i].b] then c = list[i] end end
		if not c then break end
		seen[c.a.."+"..c.b] = true
		local n = popup_menu(T("RT_CK_EXIT_PAIR"), { T("RT_CF_KEEP").."  "..c.a, T("RT_CF_KEEP").."  "..c.b, T("RT_CF_BOTH") })
		if n == 1 or n == 2 then drop_one(c, n) tai.sync() end
	end
end
function conflicts_menu()
	ui.menu(T("RT_CF"), function ()
		local items, list = {}, config_conflicts()
		for i=1, #list do
			local c = list[i]
			items[i] = { text = c.a.."   x   "..c.b, desc = T("RT_CF_PAIR"), tint = ui.amber, funct = function () settle(c) end }
		end
		if #items == 0 then items[1] = { text = T("RT_CF_NONE"), desc = T("RT_CF_DESC"), tint = ui.cyan } end
		return items
	end)
end
