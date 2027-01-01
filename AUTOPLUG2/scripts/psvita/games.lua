--[[
	AutoPlugin Rt - plugins by game: titles on this Vita, with what can be added to each.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

dofile("plugins/vitagrafix.lua")

local function in_list(list, value)
	for i=1, #(list or {}) do if list[i] == value then return true end end
	return false
end

-- Plugins of the catalogue made for this title
function game_plugins(id)
	local list = {}
	for i=1, #plugins do
		if in_list(plugins[i].games, id) or (plugins[i].revived and in_list(app_ids(plugins[i]), id)) then list[#list+1] = plugins[i] end
	end
	return list
end

-- Lines of config.txt for this title only
function game_active(id)
	return tai.gameid[id] and #tai.gameid[id].prx or 0
end

function games_installed()
	local list, out = game.list(__GAME_LIST_APP) or {}, {}
	for i=1, #list do
		local id = list[i].id
		ui.tick(i,#list)
		if id and id != os.titleid() then
			out[#out+1] = { id = id, title = (list[i].title or id):gsub("[\r\n]+"," "), mine = #game_plugins(id), vg = VITAGRAFIX[id] }
		end
	end
	table.sort(out, function (a,b)
		local pa, pb = a.mine > 0 and 2 or (a.vg and 1 or 0), b.mine > 0 and 2 or (b.vg and 1 or 0)
		if pa != pb then return pa > pb end
		if a.title:lower() != b.title:lower() then return a.title:lower() < b.title:lower() end
		return a.id < b.id
	end)
	return out
end

function game_cover(id, size)
	return ui.picture("ur0:appmeta/"..id.."/icon0.png", size, size) or ui.picture("imgs/nocover.png", size, size)
end

local function active_in(obj, id)
	local lines = plugin_lines(obj)
	for i=1, #lines do
		if lines[i].sections[1]:sub(1,1) == "?" then
			if tai.find(id, lines[i].file) then return "on" end
			if tai.find("ALL", lines[i].file) then return "all" end
		end
	end
	return "off"
end

local function game_page(g)
	local rows, scroll = {}, nil
	local limit = 7
	local function build()
		rows = {}
		local own = game_plugins(g.id)
		for i=1, #own do rows[#rows+1] = { obj = own[i], tag = T("RT_FOR_THIS_GAME") } end
		if g.vg then
			for i=1, #plugins do
				if plugins[i].path == "VitaGrafix.suprx" then rows[#rows+1] = { obj = plugins[i], tag = g.vg, all = true } end
			end
		end
		for i=1, #plugins do
			if not plugins[i].games and plugin_pick(plugins[i]) then rows[#rows+1] = { obj = plugins[i], tag = T("RT_ANY_GAME") } end
		end
		for i=1, #rows do
			local r = rows[i]
			if r.all then r.state = plugin_state(r.obj) == "on" and "on" or "off" else r.state = active_in(r.obj, g.id) end
		end
		local old = scroll
		scroll = newScroll(rows, limit)
		if old and old.lim <= #rows then scroll.sel, scroll.ini, scroll.lim = old.sel, old.ini, old.lim end
	end
	build()
	buttons.interval(10,6)
	while true do
		ui.read()
		ui.header(g.title, g.id)
		draw.fillrect(20,60,920,104,ui.panel)
		local cover = game_cover(g.id, 88)
		if cover then cover:blit(28,68) end
		screen.print(136,74,g.title,1.1,ui.text,0x0,__ALEFT,780)
		screen.print(136,104,g.id,0.9,ui.dim,0x0,__ALEFT)
		screen.print(136,130,T("RT_GAME_COUNT", g.mine, game_active(g.id)),0.9,ui.cyan,0x0,__ALEFT)
		local y = 178
		for i=scroll.ini, scroll.lim do
			local r = rows[i]
			if r then
				ui.row(20,y,920,36,i == scroll.sel)
				ui.led(43,y+18,r.state == "off" and "off" or "on")
				screen.print(62,y+9,plugin_title(r.obj),1.0,ui.text,0x0,__ALEFT,560)
				screen.print(925,y+10,r.state == "all" and T("HUB_ALL_GAMES") or r.tag,0.8,r.state == "off" and ui.dim or ui.cyan,0x0,__ARIGHT,270)
			end
			y += 38
		end
		ui.scrollbar(178,limit*38,scroll,limit)
		local r = rows[scroll.sel]
		if r then ui.desc(468,r.obj.desc) end
		ui.footer({ {scancel,T("STRING_BACK")}, {saccept,(r and r.state == "on") and T("HUB_UNINSTALL") or T("HUB_INSTALL")}, {__TRIANGLE,T("HUB_DETAILS")} })
		screen.flip()

		if ui.up() then scroll:up() end
		if ui.down() then scroll:down() end
		if ui.cancel() then return end
		if r and buttons.accept then
			if r.all then plugin_action(r.obj)
			elseif r.state == "on" then if ui.sure(T("HUB_UNINSTALL"),plugin_title(r.obj).."\n"..g.title) then plugin_remove_from(r.obj, g.id) end
			elseif r.state == "all" then os.message(T("RT_ACTIVE_EVERYWHERE", plugin_title(r.obj)))
			else plugins_installation(r.obj, { section = g.id }) end
			build()
		elseif r and buttons.released.triangle then
			plugin_info(r.obj, { x = 20, y = 178+(scroll.sel-scroll.ini)*38, w = 920, h = 36, paint = ui.back })
			build()
		end
		vol_mp3()
	end
end

-- The same page from the app manager
function game_page_of(a)
	game_page({ id = a.id, title = a.title, mine = #game_plugins(a.id), vg = VITAGRAFIX[a.id] })
end

function games_menu()
	ui.back()
	message_wait()
	local all = games_installed()
	-- the whole catalogue first: what exists, also for games that are not here
	local names, tab, query = { T("RT_GAME_LIST"), T("RT_WITH_PLUGINS"), T("HUB_CAT_ALL") }, 1, ""
	local made = {}
	for i=1, #plugins do if game_only(plugins[i]) and not plugins[i].REMOVE and not device_hides(plugins[i]) then made[#made+1] = plugins[i] end end
	table.sort(made, function (a,b)
		local x, y = (a.game or plugin_title(a)):lower(), (b.game or plugin_title(b)):lower()
		if x == y then return plugin_title(a):lower() < plugin_title(b):lower() end
		return x < y
	end)
	local function one_here(ids) for i=1, #ids do if game.exists(ids[i]) then return ids[i] end end end
	local grafix = nil
	for i=1, #plugins do if plugins[i].path == "VitaGrafix.suprx" then grafix = plugins[i] end end
	for i=1, #made do made[i].here = app_ids(made[i])[1] end
	for i=1, #VITAGRAFIX_GAMES do VITAGRAFIX_GAMES[i].here = one_here(VITAGRAFIX_GAMES[i].ids) end
	local list, scroll, limit = {}, nil, 6
	local only = ini.read(__PATH_INI,"LOOK","gameshere","0") == "1"	-- square: those of the games that are here, or all
	local function build(keep)
		local old = keep and scroll or nil
		list = query == "" and { { toolset = true } } or {}
		if tab == 1 then
			local q = query:lower()
			local function part(title, icon, from, want)
				local first = true
				for i=1, #from do
					local r = from[i]
					local text = r.ids and r.name.." "..table.concat(r.ids," ") or plugin_title(r).." "..(r.game or "").." "..table.concat(r.games or {}," ").." "..(r.revived or "")
					if want(r) and (q == "" or text:lower():find(q,1,true)) then
						if first then list[#list+1] = { head = title, icon = icon } first = false end
						list[#list+1] = r
					end
				end
			end
			part("Official Apps Revived", ICON.network, made, function (r) return r.revived != nil and (not only or r.here != nil) end)
			part(T("RT_GM_HERE"), ICON.vita, made, function (r) return r.here != nil and not r.revived end)
			if not only then part(T("RT_GM_OTHER"), ICON.games, made, function (r) return r.here == nil and not r.revived end) end
			part(T("RT_GM_GRAFIX"), ICON.screen, VITAGRAFIX_GAMES, function (r) return not only or r.here != nil end)
		end
		for i=1, tab == 1 and 0 or #all do
			local g = all[i]
			local ok = tab == 3 or g.mine > 0 or g.vg or game_active(g.id) > 0
			if ok and query != "" then ok = (g.title.." "..g.id):lower():find(query:lower(),1,true) != nil end
			if ok then list[#list+1] = g end
		end
		scroll = newScroll(list,limit)
		if old and old.lim <= #list then scroll.sel, scroll.ini, scroll.lim = old.sel, old.ini, old.lim end
	end
	build()
	buttons.interval(10,6)
	while true do
		ui.read()
		ui.header(T("RT_GAMES"), #list > 0 and (scroll.sel.." / "..#list) or "0")
		ui.tabs(58,names,tab)
		local y = 90
		for i=scroll.ini, scroll.lim do
			local g = list[i]
			if g and g.head then ui.section(20,y+12,920,38,g)
			elseif g and g.toolset then
				draw.fillrect(20,y,920,60,ui.panel)
				ui.row(20,y,920,60,i == scroll.sel)
				local pic = ui.picture("imgs/uma0/sony.png",46,54)
				if pic then pic:blit(35,y+3) end
				screen.print(100,y+9,"UMA0! Toolset",1.0,ui.cyan,0x0,__ALEFT,600)
				screen.print(100,y+34,T("RT_U0_MENU_D"),0.8,ui.dim,0x0,__ALEFT,800)
			elseif g and g.ids then
				draw.fillrect(20,y,920,60,ui.panel)
				ui.row(20,y,920,60,i == scroll.sel)
				local cover = game_cover(g.here or "-",52)
				if cover then cover:blit(32,y+4) end
				screen.print(100,y+9,g.name,1.0,ui.text,0x0,__ALEFT,620)
				screen.print(100,y+34,table.concat(g.ids,"  "),0.8,g.here and ui.cyan or ui.dim,0x0,__ALEFT,600)
				screen.print(925,y+9,"VitaGrafix",0.9,ui.dim,0x0,__ARIGHT)
				screen.print(925,y+34,g.what,0.8,ui.cyan,0x0,__ARIGHT)
			elseif g and tab == 1 then
				local state, tint = state_text(plugin_look(g))
				draw.fillrect(20,y,920,60,ui.panel)
				ui.row(20,y,920,60,i == scroll.sel)
				local here = g.here
				local cover = game_cover(here or "-",52)
				if cover then cover:blit(32,y+4) end
				screen.print(100,y+9,plugin_title(g),1.0,ui.text,0x0,__ALEFT,600)
				screen.print(100,y+34,((g.revived or g.game) and (g.revived or g.game).."   " or "")..(g.revived and g.here or table.concat(g.games or {},"  ")),0.8,here and ui.cyan or ui.dim,0x0,__ALEFT,600)
				ui.chip(932,y+9,state,0.8,tint,200)
				screen.print(925,y+36,(g.v or "").."  "..plugin_day(g),0.75,ui.dim,0x0,__ARIGHT)
			elseif g then
				draw.fillrect(20,y,920,60,ui.panel)
				ui.row(20,y,920,60,i == scroll.sel)
				local cover = game_cover(g.id,52)
				if cover then cover:blit(32,y+4) end
				screen.print(100,y+9,g.title,1.0,ui.text,0x0,__ALEFT,560)
				screen.print(100,y+34,g.id,0.8,ui.dim,0x0,__ALEFT)
				local active = game_active(g.id)
				if g.mine > 0 then screen.print(925,y+9,T("RT_N_PLUGINS",g.mine),0.9,ui.cyan,0x0,__ARIGHT) end
				local info = g.vg and "VitaGrafix" or ""
				if active > 0 then info = (info != "" and info.."  -  " or "")..T("RT_N_ACTIVE",active) end
				screen.print(925,y+34,info,0.8,active > 0 and ui.magenta or ui.dim,0x0,__ARIGHT)
			end
			y += 64
		end
		ui.scrollbar(90,limit*64,scroll,limit)
		if #list == (list[1] and list[1].toolset and 1 or 0) then screen.print(480,250,T("HUB_NO_GAMES"),1.0,ui.text,0x0,__ACENTER) end
		local keys = { {scancel,T("STRING_BACK")}, {saccept,T("RT_OPEN")} }
		if tab == 1 and list[scroll.sel] and not list[scroll.sel].toolset then keys = { keys[1], {saccept,plugin_look(list[scroll.sel].ids and grafix or list[scroll.sel]) == "off" and T("HUB_INSTALL") or T("HUB_ACTIONS")}, {__TRIANGLE,T("HUB_DETAILS")} } end
		if tab == 1 then keys[#keys+1] = {__SQUARE,T(only and "RT_GM_ALL" or "RT_GM_ONLY")} end
		ui.footer(keys, T("HUB_SEARCH"))
		screen.flip()

		if ui.up() then scroll:up() end
		if ui.down() then scroll:down() end
		if buttons.released.l or buttons.released.left then tab = tab > 1 and tab-1 or 3 build() end
		if buttons.released.r or buttons.released.right then tab = tab % 3 + 1 build() end
		if tab == 1 and buttons.released.square then
			only = not only
			ini.write(__PATH_INI,"LOOK","gameshere",only and "1" or "0")
			build()
		end
		if buttons.start then
			local text = osk.init(T("HUB_SEARCH"),query)
			if text != nil then query = text build() end
		end
		if ui.cancel() then
			if query != "" then query = "" build() else return end
		end
		local g = list[scroll.sel]
		if g and g.toolset then
			if buttons.accept then uma0_menu() build(true) end
		elseif g and tab == 1 and not g.head then
			-- a patch of VitaGrafix comes with VitaGrafix
			local obj = g.ids and grafix or g
			if obj and buttons.accept then plugin_action(obj) build(true)
			elseif obj and buttons.released.triangle then
				plugin_info(obj, { x = 20, y = 90+(scroll.sel-scroll.ini)*64, w = 920, h = 60, paint = ui.back })
				build(true)
			end
		elseif g and not g.head and buttons.accept then game_page(g) build(true) end
		vol_mp3()
	end
end
