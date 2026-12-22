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
	for i=1, #plugins do if not plugins[i].REMOVE and not plugins[i].games then n += 1 end end
	return n
end

function hub_plugins()
	local list = {}
	for i=1, #plugins do
		local obj = plugins[i]
		local adrenaline = obj.path == "adrenaline_kernel.skprx" and not files.exists("ux0:app/PSPEMUCFW")
		if not obj.REMOVE and not adrenaline then
			if not obj.group or __VIEW == 1 or __VIEW == 2 then list[#list+1] = obj
			elseif obj.group.members[1].obj == obj then list[#list+1] = group_row(obj.group) end
		end
	end
	return list
end

-- 1 one list, 2 categories, 3 one list with groups, 4 categories and groups
__VIEW = tonumber(ini.read(__PATH_INI,"VIEW","plugins","4")) or 4
function view_name() return T("RT_VIEW_"..__VIEW) end
function view_next()
	__VIEW = __VIEW % 4 + 1
	ini.write(__PATH_INI,"VIEW","plugins",tostring(__VIEW))
end

function game_only(obj)
	if not obj.isgroup then return obj.games != nil end
	for i=1, #obj.group.members do if not obj.group.members[i].obj.games then return false end end
	return true
end

function autoplugin()

	local TABS = (__VIEW == 1 or __VIEW == 3) and { "ALL", "ON" } or ALL_TABS

	local all, states = hub_plugins(), {}
	local tab, query = 1, ""
	local marked, nmarked = {}, 0
	local list, scroll = {}, nil
	local place, count = {}, 0	-- number of each row without the titles
	local limit, xdesc = 9, 15

	local function refresh_states()
		for i=1, #all do states[all[i].KEY] = all[i].isgroup and group_state(all[i].group) or plugin_look(all[i]) end
	end

	local function rebuild(keep)
		local sel, ini, lim = 1, 1, 1
		if keep and scroll then sel, ini, lim = scroll.sel, scroll.ini, scroll.lim end
		list, place, count = {}, {}, 0
		local q = query:lower()
		for i=1, #all do
			local obj, key = all[i], TABS[tab]
			local ok = key == "ALL" or obj.cat == key or (key == "ON" and states[obj.KEY] != "off")
			-- the ones for single games: only when they are active or searched for
			if game_only(obj) and key != "ON" and q == "" then ok = false end
			if ok and q != "" then
				local text = (plugin_title(obj).." "..(obj.name or "").." "..(obj.path or "").." "..(obj.path2 or "").." "..(obj.desc or "")):lower()
				ok = text:find(q, 1, true) != nil
			end
			if ok then list[#list+1] = obj end
		end
		-- everything together: one section for each category, when the view has them
		if q == "" and #TABS > 2 and (TABS[tab] == "ALL" or TABS[tab] == "ON") then
			local rows = {}
			for c=3, #ALL_TABS do
				local first = true
				for i=1, #list do
					if list[i].cat == ALL_TABS[c] then
						if first then rows[#rows+1] = { head = T("HUB_CAT_"..ALL_TABS[c]), icon = ICON[CAT_ICON[ALL_TABS[c]]] } first = false end
						rows[#rows+1] = list[i]
					end
				end
			end
			list = rows
		end
		for i=1, #list do
			if not list[i].head then
				count += 1
				place[i] = count
			end
		end
		scroll = newScroll(list, limit)
		-- stay on the same row when it is still there
		if keep and sel <= #list and lim <= #list then scroll.sel, scroll.ini, scroll.lim = sel, ini, lim scroll:settle() end
		xdesc = 15
	end

	local function clear_marks() marked, nmarked = {}, 0 end

	local function batch()
		local n = popup_menu(T("HUB_MARKED", nmarked), { T("HUB_INSTALL"), T("HUB_UNINSTALL"), T("HUB_TURN_ON"), T("HUB_TURN_OFF"), T("HUB_UNMARK") })
		if not n then return end
		if n == 5 then clear_marks() return end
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

	refresh_states()
	rebuild()
	buttons.interval(10,6)

	while true do
		buttons.read()
		if change or ReloadConfig then buttons.homepopup(0) else buttons.homepopup(1) end

		if back2 then back2:blit(0,0) end
		if snow then stars.render() end
		wave:blit(0.7,50)

		-- Title
		ui.bar(44)
		screen.print(400,13,LANGUAGE["MENU_PSVITA_INSTALL_PLUGINS"],1.0,ui.text,0x0,__ACENTER)
		screen.print(742,13,count > 0 and ((place[scroll.sel] or 1).." / "..count) or "0",0.9,ui.cyan,0x0,__ARIGHT)
		if query != "" then screen.print(15,13,"\""..query.."\"",0.9,ui.cyan,0x0,__ALEFT,280)
		elseif nmarked > 0 then screen.print(15,13,T("HUB_MARKED", nmarked),0.9,ui.cyan,0x0,__ALEFT) end

		-- One row of categories, the current one always in the middle
		screen.print(480,55,T("HUB_CAT_"..TABS[tab]),1.0,ui.cyan,0x0,__ACENTER)
		local half = screen.textwidth(T("HUB_CAT_"..TABS[tab]),1.0)/2 + 28
		local xl, xr = 480-half, 480+half
		for d=1, math.min(4,#TABS-1) do
			local prev, nxt = tab-d, tab+d
			if prev < 1 then prev += #TABS end
			if nxt > #TABS then nxt -= #TABS end
			local tl, tr = T("HUB_CAT_"..TABS[prev]), T("HUB_CAT_"..TABS[nxt])
			if xl - screen.textwidth(tl,0.8) > 40 then screen.print(xl,57,tl,0.8,ui.dim,0x0,__ARIGHT) end
			if xr + screen.textwidth(tr,0.8) < 920 then screen.print(xr,57,tr,0.8,ui.dim,0x0,__ALEFT) end
			xl -= screen.textwidth(tl,0.8) + 24
			xr += screen.textwidth(tr,0.8) + 24
		end
		if buttonskey2 then buttonskey2:blitsprite(10,53,2) buttonskey2:blitsprite(930,53,3) end

		-- List
		local y = 88
		for i=scroll.ini, scroll.lim do
			local obj = list[i]
			if obj and obj.head then ui.section(5,y-7,938,36,obj)
			elseif obj then
				local state, tint = state_text(states[obj.KEY])
				if i == scroll.sel then ui.row(5,y-7,938,36,true) end
				if marked[obj.KEY] then draw.fillrect(5,y-7,5,36,ui.cyan) end
				if obj.isgroup then ui.folder(14,y+2,states[obj.KEY] != "off") else ui.led(25,y+10,states[obj.KEY]) end
				screen.print(46,y,plugin_title(obj),1.0,ui.by_state and states[obj.KEY] != "off" and tint or ui.text,0x0,__ALEFT,530)
				screen.print(735,y+2,obj.isgroup and T("RT_N_PLUGINS",#obj.group.members) or obj.old and (T("RT_OLD").."  "..(obj.v or "")) or obj.v or "",0.85,ui.dim,0x0,__ARIGHT,150)
				if states[obj.KEY] != "off" then
					screen.print(930,y+2,state,0.8,tint,0x0,__ARIGHT,160)
					if obj.isgroup then ui.led(752,y+10,states[obj.KEY]) end
				end
			end
			y += 38
		end
		if #list == 0 then screen.print(480,230,T("HUB_EMPTY"),1.0,ui.text,ui.red,__ACENTER) end

		if #list > limit then
			local ybar, h = 81, limit*38
			draw.fillrect(950,ybar,6,h,color.shine)
			local size = math.max(h*limit/#list, 16)
			draw.fillrect(950,ybar+(h-size)*(scroll.sel-1)/(#list-1),6,size,ui.cyan)
		end

		-- Description of the selected plugin
		local obj = list[scroll.sel]
		if obj then
			local desc = obj.desc or ""
			local tint = ui.cyan
			if ui.by_state and states[obj.KEY] != "off" then local _, c = state_text(states[obj.KEY]) tint = c end
			if screen.textwidth(desc) > 925 then
				xdesc = screen.print(xdesc,440,desc,1.0,tint,0x0,__SLEFT,930)
			else
				screen.print(480,440,desc,1.0,tint,0x0,__ACENTER)
			end
			local info = obj.isgroup and T("RT_G_ROW",#obj.group.members) or plugin_author(obj)
			local pick = not obj.isgroup and plugin_pick(obj)
			if pick then
				local games = plugin_games(obj)
				local where = #games > 0 and (T("HUB_ACTIVE_IN")..": "..table.concat(games,", ")) or (pick == "list" and table.concat(obj.games,"  ") or T(pick == "all" and "HUB_PICK_ANY" or "HUB_PICK_GAME"))
				info = info != "" and (info.."  -  "..where) or where
			end
			screen.print(480,468,info,0.8,ui.dim,0x0,__ACENTER,920)
		end

		-- Buttons. Select turns an installed plugin on or off; on the other rows it searches
		local can = obj and not obj.isgroup and states[obj.KEY] != "off" and plugin_can_switch(obj)
		local keys = { {scancel, T("STRING_BACK")} }
		if obj then
			keys[2] = {saccept, obj.isgroup and T("RT_OPEN") or states[obj.KEY] == "off" and T("HUB_INSTALL") or T("HUB_ACTIONS")}
			if not obj.isgroup then
				keys[3] = {__TRIANGLE, T("HUB_DETAILS")}
				keys[4] = {__SQUARE, T("HUB_MARK")}
			end
		end
		ui.keys(keys,nmarked > 0 and T("HUB_ACTIONS") or LANGUAGE["STRING_CLOSE"],can and T(states[obj.KEY] == "idle" and "HUB_TURN_ON" or "HUB_TURN_OFF") or T("RT_SEARCH_VIEW"))

		screen.flip()

		-- Controls
		if buttons.up or buttons.analogly < -60 then if scroll:up() then xdesc = 15 end end
		if buttons.down or buttons.analogly > 60 then if scroll:down() then xdesc = 15 end end

		if buttons.released.l or buttons.released.left then
			tab = tab - 1 if tab < 1 then tab = #TABS end
			rebuild()
		elseif buttons.released.r or buttons.released.right then
			tab = tab + 1 if tab > #TABS then tab = 1 end
			rebuild()
		end

		if buttons.cancel then
			if query != "" then query = "" rebuild() else break end
		end

		if buttons.released.square and obj and not obj.isgroup then
			if marked[obj.KEY] then marked[obj.KEY] = nil nmarked = nmarked - 1 else marked[obj.KEY] = true nmarked = nmarked + 1 end
			if scroll:down() then xdesc = 15 end
		end

		if buttons.start then
			if nmarked > 0 then batch() refresh_states() rebuild(true) else exit_bye_bye() end
		end

		if buttons.accept and obj then
			if obj.isgroup then group_page(obj.group) else plugin_action(obj) end
			refresh_states()
			rebuild(true)
		end

		if buttons.released.triangle and obj and not obj.isgroup then
			message_wait()
			plugin_info(obj)
			refresh_states()
			rebuild(true)
		end

		-- last: the button that closes the popup must not act on the list too
		if buttons.released.select and can then
			plugin_switch(obj)
			refresh_states()
			rebuild(true)
		elseif buttons.released.select then
			local items = { T("HUB_SEARCH") }
			for i=1, 4 do items[i+1] = T("RT_VIEW")..": "..T("RT_VIEW_"..i)..(i == __VIEW and "  <" or "") end
			local n = popup_menu(T("RT_SEARCH_VIEW"), items)
			if n == 1 then
				local text = osk.init(T("HUB_SEARCH"), query)
				if text != nil then query = text rebuild() end
			elseif n and n-1 != __VIEW then
				__VIEW = n-1
				ini.write(__PATH_INI,"VIEW","plugins",tostring(__VIEW))
				return autoplugin()
			end
		end

		vol_mp3()
	end
end
