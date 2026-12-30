--[[ 
	Autoinstall plugin

	Licensed by Creative Commons Attribution-ShareAlike 4.0
	http://creativecommons.org/licenses/by-sa/4.0/
	
	Dev: TheHeroeGAC
	Designed By Gdljjrod & DevDavisNunez.
	Collaborators: BaltazaR4 & Wzjk.
]]

day = tonumber(os.date("%d"))
month = tonumber(os.date("%m"))
snow = false
if (month == 12 and (day >= 20 and day <= 25)) and ini.read(__PATH_INI,"LOOK","snow","1") == "1" then snow = true end

screenshots = "ux0:data/AUTOPLUGRT/screenshots/"
files.mkdir(screenshots)

local CAT_ICON = { ESSENTIAL = "essential", HOME = "home", SCREEN = "screen", PERF = "speed", CONTROLS = "controls", NETWORK = "network", STORAGE = "memory", GAMES = "games", SYSTEM = "system" }
local ALL_TABS = { "ALL", "ON", "ESSENTIAL", "HOME", "SCREEN", "PERF", "CONTROLS", "NETWORK", "STORAGE", "GAMES", "SYSTEM" }

-- Plugins shown in the list (the REMOVE ones have a menu of their own)
-- How many plugins the list holds, those for single games left out
function hub_count()
	local n = 0
	for i=1, #plugins do if not plugins[i].REMOVE and not plugins[i].other and not game_only(plugins[i]) and not lab_hides(plugins[i]) then n += 1 end end
	return n
end

function hub_plugins()
	local list = {}
	for i=1, #plugins do
		local obj = plugins[i]
		local adrenaline = obj.path == "adrenaline_kernel.skprx" and not files.exists("ux0:app/PSPEMUCFW")
		if not obj.REMOVE and not obj.other and not adrenaline and not lab_hides(obj) then
			-- in a folder, but good for other things too: also by itself
			if obj.both and __VIEW == 1 and obj.group and obj.group.members[1].obj != obj then list[#list+1] = obj
			elseif not obj.group or __VIEW != 1 or #obj.group.members == 1 then list[#list+1] = obj
			elseif obj.group.members[1].obj == obj then list[#list+1] = group_row(obj.group) end
		end
	end
	return list
end

-- 1 categories with the similar ones in a folder, 2 cards, 3 list and details, 4 by state
VIEWS = 4
local SECTIONS = { "cat", "", "", "state" }
-- 1 as in the catalogue, 2 A to Z, 3 by author, 4 the newest first
ORDERS = 4
__VIEW = tonumber(ini.read(__PATH_INI,"VIEW","kind","0")) or 0
__ORDER = tonumber(ini.read(__PATH_INI,"VIEW","order","1")) or 1
if __ORDER < 1 or __ORDER > ORDERS then __ORDER = 1 end
if __VIEW < 1 or __VIEW > VIEWS then
	-- up to beta 9 there were four, the first a plain list; beta 10 had eight
	local ten = tonumber(ini.read(__PATH_INI,"VIEW","list","0")) or 0
	local nine = tonumber(ini.read(__PATH_INI,"VIEW","plugins","4")) or 4
	__VIEW = ({ 3, 1, 1, 2, 3, 4, 3, 3 })[ten] or (nine == 1 and 3 or 1)
	if ten == 7 then __ORDER = 2 elseif ten == 8 then __ORDER = 3 end
end
function view_name() return T("RT_VIEW_"..__VIEW) end
function view_set(n)
	__VIEW = n
	ini.write(__PATH_INI,"VIEW","kind",tostring(n))
end

function order_name() return T("RT_ORDER_"..__ORDER) end
function order_set(n)
	__ORDER = n
	ini.write(__PATH_INI,"VIEW","order",tostring(n))
end


local function math_max_text(a, b) return a > b and a or b end
-- The list in the order chosen. Whoever has no author goes last
function view_sort(list)
	if __ORDER == 1 then return list end
	local key, out = {}, {}
	for i=1, #list do
		local obj = list[i]
		local title = plugin_title(obj):lower():gsub("^[^%w]+","")
		if __ORDER == 3 then
			local who = obj.isgroup and plugin_author(obj.group.members[1].obj) or plugin_author(obj)
			title = (who == "" and "~" or who:lower()).."\1"..title
		end
		if __ORDER == 4 then -- of a group, its newest one. Who has no date goes last
			local day = obj.date or obj.upd or ""
			if obj.isgroup then for j=1, #obj.group.members do local m = obj.group.members[j].obj day = math_max_text(day,m.date or m.upd or "") end end
			title = string.format("%09d",99999999-(tonumber((day:gsub("%-",""))) or 0)).."\1"..title
		end
		key[obj], out[i] = title.."\1"..obj.KEY, obj
	end
	table.sort(out, function (a, b) return key[a] < key[b] end)
	return out
end

-- The day it came out, as it is written in this language. Without a release: the last change of its source
local DAY_FIRST = { ITALIAN = "/", FRENCH = "/", SPANISH = "/", PORTUGUESE_BR = "/", GERMAN = ".", POLISH = ".", RUSSIAN = "." }
function plugin_day(obj)
	local y, m, d = (obj.date or obj.upd or ""):match("^(%d+)%-(%d+)%-(%d+)$")
	if not y then return "", "RT_I_DATE" end
	local s = DAY_FIRST[__LANG]
	return s and d..s..m..s..y or y.."-"..m.."-"..d, obj.date and "RT_I_DATE" or "RT_I_UPD"
end

function game_only(obj)
	if not obj.isgroup then return obj.games != nil or obj.revived != nil end
	for i=1, #obj.group.members do if not game_only(obj.group.members[i].obj) then return false end end
	return true
end

-- The essential ones in their box, or only in their categories
function essentials_on() return ini.read(__PATH_INI,"VIEW","ess","1") == "1" end
-- Which ones the list shows: 1 all, then by their state. Until the app is closed
local SHOW, STATE = 1, { "", "on", "idle", "part", "off" }
local function shown(obj, states)
	if SHOW == 1 or states[obj.KEY] == STATE[SHOW] and not obj.isgroup then return true end
	if obj.isgroup then for i=1, #obj.group.members do if plugin_look(obj.group.members[i].obj) == STATE[SHOW] then return true end end end
	return false
end

-- The list again, with a title above each part
function view_sections(list, kind, states)
	if kind == "" then return list end
	local names, icons, parts, order = {}, {}, {}, {}
	local function put(key, name, icon, obj)
		if not parts[key] then parts[key] = {} names[key], icons[key] = name, icon order[#order+1] = key end
		parts[key][#parts[key]+1] = obj
	end
	for i=1, #list do
		local obj = list[i]
		if kind == "cat" and obj.also and not essentials_on() then put(obj.also, T("HUB_CAT_"..obj.also), ICON[CAT_ICON[obj.also]], obj)
		elseif kind == "cat" then
			put(obj.cat, T("HUB_CAT_"..obj.cat), ICON[CAT_ICON[obj.cat]], obj)
			-- the essential ones have a box of their own, and are in their category like the others
			if obj.also then put(obj.also, T("HUB_CAT_"..obj.also), ICON[CAT_ICON[obj.also]], obj) end
		else
			local st = states[obj.KEY]
			put(st, st == "off" and T("HUB_STATE_OFF") or (state_text(st)), nil, obj)
		end
	end
	local rank = { on = 1, idle = 2, part = 3, off = 4 }
	if kind == "cat" then
		rank = {}
		for i=1, #ALL_TABS do rank[ALL_TABS[i]] = i end
	end
	table.sort(order, function (a, b) return rank[a] < rank[b] end)
	local rows = {}
	for i=1, #order do
		local part = parts[order[i]]
		rows[#rows+1] = { head = names[order[i]], icon = icons[order[i]], box = order[i] == "ESSENTIAL" }
		for j=1, #part do rows[#rows+1] = part[j] end
	end
	return rows
end

-- ask: what to look for from the start
function autoplugin(ask)

	local TABS = __VIEW != 4 and ALL_TABS or { "ALL", "ON" }
	local grid, split = __VIEW == 2, __VIEW == 3
	local card = nil	-- what the details at the side say, made again only when the row changes

	local all, states = hub_plugins(), {}
	local tab, query = 1, type(ask) == "string" and ask or ""
	local marked, nmarked = {}, 0
	local list, scroll = {}, nil
	local box = nil	-- first and last row of the essential ones, when they have their box
	local place, count = {}, 0	-- number of each row without the titles
	local limit, xdesc = 9, 15

	local signs = {}
	-- 1 conflict, 2 possible, nil: of the plugin, or the worst of its folder
	local function sign_of(obj)
		if not obj.isgroup then return signs[obj.KEY] or signs[(obj.path or ""):lower()] end
		local worst
		for i=1, #obj.group.members do
			local s = signs[obj.group.members[i].key] or signs[obj.group.members[i].obj.path:lower()]
			if s and (not worst or s < worst) then worst = s end
		end
		return worst
	end
	local function refresh_states()
		card = nil
		for i=1, #all do states[all[i].KEY] = all[i].isgroup and group_state(all[i].group) or plugin_look(all[i]) end
		signs = conflict_signs()
	end

	local function rebuild(keep)
		local sel, ini, lim = 1, 1, 1
		if keep and scroll then sel, ini, lim = scroll.sel, scroll.ini, scroll.lim end
		list, place, count = {}, {}, 0
		local q = query:lower()
		for i=1, #all do
			local obj, key = all[i], TABS[tab]
			local ok = key == "ALL" or obj.cat == key or obj.also == key or (key == "ON" and states[obj.KEY] != "off")
			-- the ones for single games: only when they are active or searched for
			if game_only(obj) and key != "ON" and q == "" and (SHOW == 1 or SHOW == 5) then ok = false end
			ok = ok and shown(obj,states)
			if ok and q != "" then
				local text = (plugin_title(obj).." "..(obj.name or "").." "..(obj.path or "").." "..(obj.path2 or "").." "..(obj.desc or "")):lower()
				ok = text:find(q, 1, true) != nil
			end
			if ok then list[#list+1] = obj end
		end
		list = view_sort(list)
		-- everything together: the sections of the view
		if q == "" and (TABS[tab] == "ALL" or TABS[tab] == "ON") then list = view_sections(list, SECTIONS[__VIEW], states) end
		-- the rows of the box have a count of their own, so a plugin that is there and in its category counts once
		local inside = false
		box = nil
		for i=1, #list do
			if list[i].head then
				inside = list[i].box == true
				if inside then box = { i, i } end
			elseif inside then
				box[2] = i
				place[i] = i-box[1]
			else
				count += 1
				place[i] = count
			end
		end
		scroll = newScroll(list, grid and math.max(#list,1) or limit)
		-- stay on the same row when it is still there
		if keep and sel <= #list and lim <= #list then scroll.sel, scroll.ini, scroll.lim = sel, ini, lim scroll:settle() end
		xdesc = 15
	end

	local function clear_marks() marked, nmarked = {}, 0 end

	local function batch()
		local n = popup_menu(T("HUB_MARKED", nmarked), { T("HUB_INSTALL"), T("HUB_UNINSTALL"), T("HUB_TURN_ON"), T("HUB_TURN_OFF"), T("HUB_UNMARK") })
		if not n then return end
		if n == 5 then clear_marks() return end
		if n == 2 then
			local names = {}
			for i=1, #all do if marked[all[i].KEY] and #names < 8 then names[#names+1] = #names == 7 and nmarked > 8 and "..." or plugin_title(all[i]) end end
			if not ui.sure(T("HUB_UNINSTALL"),table.concat(names,"\n")) then return end
		end
		local done, failed, at = 0, {}, 0
		for i=1, #all do
			local obj = all[i]
			if marked[obj.KEY] then
				ui.step(at,nmarked,plugin_title(obj))
				at += 1
				local ok
				if n == 1 then ok = plugins_installation(obj, { quiet = true, section = plugin_games(obj)[1] })
				elseif n == 2 then ok = plugin_erase(obj)
				-- only the ones that are not that way already
				else ok = states[obj.KEY] != "off" and (states[obj.KEY] == "idle") == (n == 3) and plugin_switch(obj, true) end
				if ok then done += 1 else failed[#failed+1] = plugin_title(obj) end
			end
		end
		ui.step()
		clear_marks()
		local text = n < 3 and T(n == 1 and "HUB_BATCH_INSTALLED" or "HUB_BATCH_REMOVED", done) or T(n == 3 and "HUB_TURN_ON" or "HUB_TURN_OFF")..": "..done
		if #failed > 0 then text = text.."\n\n"..T("HUB_BATCH_SKIPPED").."\n"..table.concat(failed, "\n") end
		os.message(text)
	end

	-- Who made it, and in which games it is
	local function about(obj)
		local info = obj.isgroup and T("RT_G_ROW",#obj.group.members) or plugin_author(obj)
		local pick = not obj.isgroup and plugin_pick(obj)
		if pick then
			local games = plugin_games(obj)
			local where = #games > 0 and (T("HUB_ACTIVE_IN")..": "..table.concat(games,", ")) or (pick == "list" and table.concat(obj.games,"  ") or T(pick == "all" and "HUB_PICK_ANY" or "HUB_PICK_GAME"))
			info = info != "" and (info.."  -  "..where) or where
		end
		return info
	end

	local function paint_rows()
		local y = 88
		if box and box[1] <= scroll.lim and box[2] >= scroll.ini then
			local a, b = math.max(box[1],scroll.ini), math.min(box[2],scroll.lim)
			local top, high = 80+(a-scroll.ini)*38, (b-a+1)*38
			draw.fillrect(1,top,946,high,ui.amber:a(22))
			draw.fillrect(1,top,2,high,ui.amber)
			draw.fillrect(945,top,2,high,ui.amber)
			-- open above or below when it goes on out of the page
			if a == box[1] then draw.fillrect(1,top,946,2,ui.amber) end
			if b == box[2] then draw.fillrect(1,top+high-2,946,2,ui.amber) end
		end
		for i=scroll.ini, scroll.lim do
			local obj = list[i]
			if obj and obj.head then ui.section(5,y-7,938,36,obj)
			elseif obj then
				local state, tint = state_text(states[obj.KEY])
				ui.row(5,y-7,938,36,i == scroll.sel)
				if marked[obj.KEY] then draw.fillrect(5,y-7,5,36,ui.cyan) end
				if obj.isgroup then ui.folder(14,y+2,states[obj.KEY] != "off") else ui.led(25,y+10,states[obj.KEY]) end
				ui.titled(46,y,plugin_title(obj),1.0,ui.text,obj.isgroup and 530 or 430,obj.lab)
				local sign = sign_of(obj)
				if sign then ui.sign(obj.isgroup and 584 or 504,y,sign) end
				if not obj.isgroup and note_of(obj) and ui.small then ui.small:blitsprite(476,y-3,ICON.note) end
				if not obj.isgroup then screen.print(580,y+3,plugin_day(obj),0.75,ui.dim,0x0,__ARIGHT) end
				screen.print(735,y+2,obj.isgroup and T("RT_N_PLUGINS",#obj.group.members) or obj.old and (T("RT_OLD").."  "..(obj.v or "")) or obj.v or "",0.85,ui.dim,0x0,__ARIGHT,150)
				if states[obj.KEY] != "off" then
					ui.chip(934,y+2,state,0.75,tint,170)
					if obj.isgroup then ui.led(752,y+10,states[obj.KEY]) end
				end
			end
			y += 38
		end
		if #list > limit then
			local ybar, h = 81, limit*38
			draw.fillrect(950,ybar,6,h,color.shine)
			local size = math.max(h*limit/#list, 16)
			draw.fillrect(950,ybar+(h-size)*(scroll.sel-1)/(#list-1),6,size,ui.cyan)
		end

	end

	-- Cards, three in a row and four rows
	local top = 0
	local function paint_grid()
		local row = math.floor((scroll.sel-1)/3)
		if row < top then top = row elseif row > top+3 then top = row-3 end
		for i=top*3+1, math.min(#list,top*3+12) do
			local obj, on = list[i], i == scroll.sel
			local x, y = 14 + ((i-1)%3)*312, 82 + (math.floor((i-1)/3)-top)*87
			local state, tint = state_text(states[obj.KEY])
			draw.fillrect(x,y,304,81,on and ui.sel or ui.panel)
			ui.frame(x,y,304,81,on and ui.cyan or ui.line)
			input.spot(x,y,304,81,function () if i == scroll.sel then input.press("accept") else scroll.sel = i end end)
			if marked[obj.KEY] then draw.fillrect(x,y,5,81,ui.cyan) end
			ui.led(x+22,y+22,states[obj.KEY])
			local sign = sign_of(obj)
			screen.print(x+40,y+12,plugin_title(obj),0.95,ui.text,0x0,__ALEFT,sign and 226 or 254)
			if sign then ui.sign(x+276,y+9,sign) end
			if obj.lab then ui.dev(x+244,y+42) end
			screen.print(x+40,y+36,plugin_author(obj),0.75,ui.dim,0x0,__ALEFT,obj.lab and 198 or 254)
			if ui.small then ui.small:blitsprite(x+8,y+46,ICON[CAT_ICON[obj.cat]] or 0) end
			screen.print(x+40,y+57,states[obj.KEY] == "off" and plugin_day(obj) != "" and (obj.v or "").."  "..plugin_day(obj) or obj.v or "",0.75,ui.dim,0x0,__ALEFT,states[obj.KEY] == "off" and 250 or 110)
			if states[obj.KEY] != "off" then ui.chip(x+296,y+56,state,0.7,tint,150) end
		end
		local lines = math.ceil(#list/3)
		if lines > 4 then
			local size = math.max(342*4/lines,16)
			draw.fillrect(950,82,6,342,color.shine)
			draw.fillrect(950,82+(342-size)*row/(lines-1),6,size,ui.cyan)
		end
	end

	-- Names on the left, everything about the selected one on the right
	local function paint_split()
		local y = 88
		for i=scroll.ini, scroll.lim do
			local obj = list[i]
			if obj then
				local _, tint = state_text(states[obj.KEY])
				ui.row(5,y-7,404,42,i == scroll.sel)
				if marked[obj.KEY] then draw.fillrect(5,y-7,5,42,ui.cyan) end
				ui.led(25,y+13,states[obj.KEY])
				local sign = sign_of(obj)
				ui.titled(44,y+4,plugin_title(obj),1.0,ui.text,sign and 326 or 356,obj.lab)
				if sign then ui.sign(382,y+3,sign) end
			end
			y += 45
		end
		if #list > limit then
			local size = math.max(405*limit/#list,16)
			draw.fillrect(414,81,4,405,color.shine)
			draw.fillrect(414,81+(405-size)*(scroll.sel-1)/(#list-1),4,size,ui.cyan)
		end
		local obj = list[scroll.sel]
		if not obj then return end
		if not card or card.obj != obj then
			local clash = plugin_fights(obj)
			card = { obj = obj, about = about(obj), needs = obj.needs and T("HUB_NEEDS")..": "..table.concat(obj.needs,", "), clash = #clash > 0 and T("HUB_NOT_WITH")..": "..table.concat(clash,", ") }
			local soft = plugin_maybes(obj.path)
			card.soft = #soft > 0 and T("RT_CM")..": "..table.concat(soft,", ")
		end
		local state, tint = state_text(states[obj.KEY])
		draw.fillrect(428,81,518,405,ui.panel)
		ui.frame(428,81,518,405,ui.line)
		if ui.small then ui.small:blitsprite(442,94,ICON[CAT_ICON[obj.cat]] or 0) end
		ui.titled(480,98,plugin_title(obj),1.05,ui.cyan,452,obj.lab)
		screen.print(442,130,T("HUB_CAT_"..obj.cat)..(obj.v and obj.v != "" and "   "..obj.v or "")..(plugin_day(obj) != "" and "   "..plugin_day(obj) or "")..(obj.old and "   "..T("RT_OLD") or ""),0.8,ui.dim,0x0,__ALEFT,300)
		ui.chip(934,130,state,0.75,tint,190)
		draw.fillrect(442,154,490,1,ui.line)
		local ty = 166
		ty += ui.wrap(442,ty,obj.desc or "",0.9,ui.text,__ALEFT,490,7) + 12
		if card.about != "" then ty += ui.wrap(442,ty,card.about,0.8,ui.dim,__ALEFT,490,3) + 8 end
		if card.needs and ty < 440 then ty += ui.wrap(442,ty,card.needs,0.8,ui.amber,__ALEFT,490,2) + 8 end
		if card.clash and ty < 440 then
			ui.sign(442,ty-2,1)
			ty += ui.wrap(470,ty,card.clash,0.8,ui.red,__ALEFT,462,2) + 8
		end
		if card.soft and ty < 456 then
			ui.sign(442,ty-2,2)
			ui.wrap(470,ty,card.soft,0.8,ui.amber,__ALEFT,462,ty < 440 and 2 or 1)
		end
	end


	local function paint()
		ui.opened(LANGUAGE["MENU_PSVITA_INSTALL_PLUGINS"])
		if back2 then back2:blit(0,0) end
		motion.draw()

		-- Title
		ui.bar(44)
		ui.heading(LANGUAGE["MENU_PSVITA_INSTALL_PLUGINS"],44,(query != "" or SHOW > 1 or nmarked > 0) and 390 or 620)
		screen.print(742,13,count > 0 and ((place[scroll.sel] or 1).." / "..(box and scroll.sel > box[1] and scroll.sel <= box[2] and box[2]-box[1] or count)) or "0",0.9,ui.cyan,0x0,__ARIGHT)
		if query != "" then screen.print(640,13,"\""..query.."\"",0.9,ui.cyan,0x0,__ARIGHT,240)
		elseif SHOW > 1 then screen.print(640,13,T("RT_OP_S_"..SHOW),0.9,ui.amber,0x0,__ARIGHT,240)
		elseif nmarked > 0 then screen.print(640,13,T("HUB_MARKED", nmarked),0.9,ui.cyan,0x0,__ARIGHT,240) end

		-- One row of categories, the current one always in the middle
		screen.print(480,55,T("HUB_CAT_"..TABS[tab]),1.0,ui.cyan,0x0,__ACENTER)
		local half = screen.textwidth(T("HUB_CAT_"..TABS[tab]),1.0)/2 + 28
		local xl, xr = 480-half, 480+half
		for d=1, math.min(4,#TABS-1) do
			local prev, nxt = tab-d, tab+d
			if prev < 1 then prev += #TABS end
			if nxt > #TABS then nxt -= #TABS end
			local tl, tr = T("HUB_CAT_"..TABS[prev]), T("HUB_CAT_"..TABS[nxt])
			if d*2 < #TABS and xl - screen.textwidth(tl,0.8) > 40 then screen.print(xl,57,tl,0.8,ui.dim,0x0,__ARIGHT) end
			if d*2 <= #TABS and xr + screen.textwidth(tr,0.8) < 920 then screen.print(xr,57,tr,0.8,ui.dim,0x0,__ALEFT) end
			xl -= screen.textwidth(tl,0.8) + 24
			xr += screen.textwidth(tr,0.8) + 24
		end
		input.pad(10,53,"l") input.pad(930,53,"r") input.spot(0,44,380,36,"l") input.spot(580,44,380,36,"r")

		if grid then paint_grid() elseif split then paint_split() else paint_rows() end
		if #list == 0 then screen.print(480,230,T("HUB_EMPTY"),1.0,ui.text,ui.red,__ACENTER) end


		-- Description of the selected plugin
		local obj = list[scroll.sel]
		if obj and not split then
			local desc = obj.desc or ""
			local tint = ui.cyan
			if screen.textwidth(desc) > 925 then
				xdesc = screen.print(xdesc,440,desc,1.0,tint,0x0,__SLEFT,930)
			else
				screen.print(480,440,desc,1.0,tint,0x0,__ACENTER)
			end
			screen.print(480,468,about(obj),0.8,ui.dim,0x0,__ACENTER,920)
		end

		local keys = { {scancel, T("STRING_BACK")} }
		if obj then
			keys[2] = {saccept, obj.isgroup and T("RT_OPEN") or states[obj.KEY] == "off" and T("HUB_INSTALL") or T("HUB_ACTIONS")}
			if not obj.isgroup then
				keys[3] = {__TRIANGLE, T("HUB_DETAILS")}
				keys[4] = {__SQUARE, T("HUB_MARK")}
			end
		end
		ui.keys(keys,T("RT_OPTIONS"),T("RT_QP"))

	end

	refresh_states()
	rebuild()
	buttons.interval(10,6)

	while true do
		ui.press()
		ps_button()

		paint()
		local obj = list[scroll.sel]
		screen.flip()

		-- Controls
		if grid then
			local at = scroll.sel
			local want = at
			if buttons.left then want = at-1 elseif buttons.right then want = at+1
			elseif ui.up() then want = at > 3 and at-3 or at
			elseif ui.down() then want = (at+3 <= #list or math.floor((at-1)/3) < math.floor((#list-1)/3)) and math.min(at+3,#list) or at end
			while scroll.sel < want and scroll:down() do xdesc = 15 end
			while scroll.sel > want and scroll:up() do xdesc = 15 end
		else
			if ui.up() then if scroll:up() then xdesc = 15 end end
			if ui.down() then if scroll:down() then xdesc = 15 end end
		end

		-- among the cards left and right change card
		if buttons.released.l or (buttons.released.left and not grid) then
			tab = tab - 1 if tab < 1 then tab = #TABS end
			rebuild()
		elseif buttons.released.r or (buttons.released.right and not grid) then
			tab = tab + 1 if tab > #TABS then tab = 1 end
			rebuild()
		end

		if ui.cancel() then
			if query != "" then query = "" rebuild() else break end
		end

		if buttons.released.square and obj and not obj.isgroup then
			if marked[obj.KEY] then marked[obj.KEY] = nil nmarked = nmarked - 1 else marked[obj.KEY] = true nmarked = nmarked + 1 end
			if scroll:down() then xdesc = 15 end
		end

		if buttons.accept and obj then
			if obj.isgroup then group_page(obj.group, { x = 5, y = 81+(scroll.sel-scroll.ini)*38, w = 938, h = 36, paint = paint }) else plugin_action(obj, paint) end
			refresh_states()
			rebuild(true)
		end

		if buttons.released.triangle and obj and not obj.isgroup then
			local from = { x = 5, y = 81+(scroll.sel-scroll.ini)*(split and 45 or 38), w = split and 404 or 938, h = 36, paint = paint }
			if grid then from.x, from.y, from.w, from.h = 14+((scroll.sel-1)%3)*312, 82+(math.floor((scroll.sel-1)/3)-top)*87, 304, 81 end
			plugin_info(obj, from)
			refresh_states()
			rebuild(true)
		end

		-- last: the button that closes the popup must not act on the list too
		if buttons.start then
			local kind = __VIEW
			options_window(T("RT_OP_TITLE"),function ()
				local rows = {}
				local function add(r) rows[#rows+1] = r end
				local function switch(text, icon, desc, on, funct) add({ text = T(text), icon = icon, desc = desc and T(desc), on = on, funct = funct }) end
				if nmarked > 0 then add({ text = T("HUB_ACTIONS"), icon = ICON.check, value = T("HUB_MARKED",nmarked), leave = true, funct = batch }) end
				add({ text = T("HUB_SEARCH"), icon = ICON.search, value = query != "" and "\""..query.."\"" or nil, leave = true, funct = function ()
					local text = osk.init(T("HUB_SEARCH"), query)
					if text != nil then query = text end
				end })
				if query != "" then add({ text = T("RT_OP_CLEAR"), icon = ICON.search, leave = true, funct = function () query = "" end }) end
				local function named(key, n) local out = {} for i=1, n do out[i] = T(key..i) end return out end
				add(ui.several({ text = T("RT_OP_VIEW"), icon = ICON.look, desc = T("RT_VIEW_DESC") },named("RT_VIEW_",VIEWS),__VIEW,view_set))
				add(ui.several({ text = T("RT_OP_ORDER"), icon = ICON.sort, desc = T("RT_ORDER_DESC") },named("RT_OP_O_",ORDERS),__ORDER,order_set))
				add(ui.several({ text = T("RT_OP_SHOW"), icon = ICON.eye },named("RT_OP_S_",#STATE),SHOW,function (n) SHOW = n end))
				if __VIEW == 1 then switch("RT_OP_ESS",ICON.essential,nil,essentials_on(),function () ini.write(__PATH_INI,"VIEW","ess",essentials_on() and "0" or "1") end) end
				switch("RT_DV_FILTER",ICON.vita,"RT_DV_FILTER_DESC",device_filtered(),function () device_filter_set(not device_filtered()) end)
				switch("RT_OP_LAB",ICON.flask,"RT_SET_LAB_DESC",lab_on(),function () lab_set(not lab_on()) end)
				switch("RT_OP_OLD",ICON.box,"RT_SET_OLD_DESC",old_on(),function () old_set(not old_on()) end)
				add({ text = T("RT_OP_RESET"), icon = ICON.refresh, leave = true, funct = function ()
					if not ui.sure(T("RT_OP_RESET")) then return end
					view_set(1) order_set(1)
					SHOW, query = 1, ""
					ini.write(__PATH_INI,"VIEW","ess","1")
					device_filter_set(true) lab_set(true) old_set(true)
				end })
				return rows
			end,paint)
			if __VIEW != kind then return autoplugin(query) end
			all = hub_plugins()
			refresh_states()
			rebuild(true)
		end

		vol_mp3()
	end
end
