--[[
	AutoPlugin Rt - the installers of plugins, on a page of their own: the list on the left, the card of one on the right.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

-- Those that do the same thing stay together in a small panel: one of them, or none
local PANELS = { TLS = "RT_IN_ONE_TLS", FTP = "RT_IN_ONE_FTP", LAUNCH = "RT_IN_ONE_LAUNCH", SD = "RT_IN_ONE_SD", PSP = "RT_IN_ONE_PSP" }
local CONFIG = "ur0:tai/config.txt"

local function shared(a)
	for i=1, #apps do if apps[i] != a and apps[i].id == a.id then return true end end
	return false
end
-- Several with one place on the console (Adrenaline): the one that was put in from here, or all when nobody knows
function installer_there(a)
	if not game.exists(a.id) then return nil end
	if shared(a) and not app_followed(a) then
		for i=1, #apps do if apps[i].id == a.id and app_followed(apps[i]) then return nil end end
	end
	local d = game.details(a.id)
	return d and d.version or "?"
end

-- What its plugin looks like: on, idle (the files without their lines), off, or nil when it cannot be told from here
function installer_plugin(a)
	local add = app_addon(a)
	if add then
		local s = plugin_state(add)
		return s == "on" and "on" or s == "off" and "off" or "idle"
	end
	if not a.plugs then return nil end
	for i=1, #a.plugs do if plugin_file_active(a.plugs[i]) then return "on" end end
	for i=1, #a.plugs do if files.exists("ur0:tai/"..a.plugs[i]) then return "idle" end end
	return "off"
end

local function data()
	local list = {}
	for i=1, #apps do
		local a = apps[i]
		if a.cat == "PLUGIN" then
			local there = installer_there(a)
			if (not a.lab or lab_on() or there) and not device_hides(a) then
				local new = app_newest(a,false)
				local d = { a = a, there = there, plugin = installer_plugin(a), fights = installer_clashes(a), v = a.v or "", date = a.date or "" }
				if new and new.tag then d.v, d.date = new.tag, new.date or d.date end
				d.day = plugin_day({ date = d.date })
				d.due = there and app_followed(a) and d.v != "" and app_followed(a) != d.v or false
				list[#list+1] = d
			end
		end
	end
	return list
end

local SORTS = { "RT_IN_BY_NAME", "RT_IN_BY_DATE", "RT_IN_BY_THERE" }
local function before(by)
	return function (x, y)
		if by == 2 and x.date != y.date then return x.date > y.date end
		if by == 3 and (x.there != nil) != (y.there != nil) then return x.there != nil end
		local a, b = x.a.name:lower(), y.a.name:lower()
		if a != b then return a < b end
		return x.a.url < y.a.url
	end
end
-- Lines of the page: { head = letters of a panel } or { d = one of them, one = its panel, last = true }
-- First the panels, where one is chosen among some; below them all the others
local function lines_of(list, by)
	table.sort(list,before(by))
	local out, done = {}, {}
	for i=1, #list do
		local one = list[i].a.one
		if one and not done[one] then
			done[one] = true
			out[#out+1] = { head = one }
			for j=i, #list do if list[j].a.one == one then out[#out+1] = { d = list[j], one = one } end end
			out[#out].last = true
		end
	end
	for i=1, #list do if not list[i].a.one then out[#out+1] = { d = list[i] } end end
	return out
end

local X, W, TOP, BOTTOM = 14, 604, 54, 502
local CX, CW = 632, 316
local function tall(l) return l.head and 28 or l.last and 94 or 88 end

local function red_dot(x, y)
	draw.circle(x,y,9,ui.red:a(70),24)
	draw.circle(x,y,6,ui.red,24)
end

local function paint_row(l, y, on, focus)
	if l.head then
		draw.fillrect(X,y,W,28,ui.sel)
		draw.rect(X,y,W,29,ui.magenta)
		screen.print(X+12,y+6,T(PANELS[l.head]),ui.fit_width(T(PANELS[l.head]),ui.fit(0.8),W-24),ui.magenta,0x0,__ALEFT,W-24)
		return
	end
	local d, a = l.d, l.d.a
	local x, w = X, W
	if l.one then
		local h = l.last and 90 or 88
		draw.fillrect(X,y,W,h,ui.panel)
		draw.fillrect(X,y,1,h,ui.magenta)
		draw.fillrect(X+W-1,y,1,h,ui.magenta)
		if l.last then draw.fillrect(X,y+h-1,W,1,ui.magenta) end
		x, w = X+8, W-16
	end
	y += l.one and 3 or 2
	draw.fillrect(x,y,w,83,on and ui.sel or ui.panel)
	draw.rect(x,y,w,83,on and ui.cyan or ui.line)
	if on and focus then draw.rect(x+1,y+1,w-2,81,ui.cyan) end
	local icon = ui.picture("imgs/apps/"..a.id..".png",64,64) or ui.picture("imgs/nocover.png",64,64)
	if icon then icon:blit(x+10,y+9) end
	local chip = ui.chip(x+w-8,y+9,T(d.there and "HUB_STATE_ON" or "HUB_STATE_OFF"),0.7,d.there and ui.green or ui.dim,170)
	ui.titled(x+86,y+7,a.name,ui.fit_width(a.name,ui.fit(1.0),w-106-chip),ui.text,w-106-chip,a.lab)
	local more = a.author..(d.v != "" and "    "..d.v or "")..(d.day != "" and "    "..d.day or "")
	screen.print(x+86,y+32,more,ui.fit_width(more,ui.fit(0.75),w-100),ui.cyan,0x0,__ALEFT,w-100)
	local room = w-100
	if #d.fights > 0 then
		local word = T("RT_IN_CLASH")
		local tw = math.min(screen.textwidth(word,ui.fit(0.7)),130)
		screen.print(x+w-10,y+57,word,ui.fit(0.7),ui.red,0x0,__ARIGHT,130)
		red_dot(x+w-24-tw,y+65)
		room -= tw+36
	end
	screen.print(x+86,y+56,T(a.desc),ui.fit(0.75),ui.dim,0x0,__ALEFT,room)
end

local PLUG = { on = { "RT_IN_PLUG_ON", "green" }, idle = { "RT_IN_PLUG_IDLE", "red" }, off = { "RT_IN_PLUG_OFF", "dim" } }
local function commands(d)
	local p = d.plugin and PLUG[d.plugin]
	return {
		{ text = T("RT_IN_LAUNCH"), able = d.there != nil, id = "launch" },
		{ text = d.due and T("RT_UPDATE_APP") or T(d.there and "HUB_REINSTALL" or "HUB_INSTALL"), able = true, id = "get" },
		{ text = p and T(p[1]) or T("RT_IN_PLUG_ASK"), able = true, tint = p and ui[p[2]] or ui.dim, id = "plugin" },
		{ text = T("HUB_UNINSTALL"), able = d.there != nil, id = "drop" },
	}
end

local function paint_card(d, cmd, focus)
	local a, y = d.a, TOP
	draw.fillrect(CX,y,CW,BOTTOM-y-2,ui.panel)
	draw.rect(CX,y,CW,BOTTOM-y-2,focus and ui.cyan or ui.line)
	local icon = ui.picture("imgs/apps/"..a.id..".png",80,80) or ui.picture("imgs/nocover.png",80,80)
	if icon then icon:blit(CX+12,y+12) end
	local tx, tw = CX+104, CW-114
	screen.print(tx,y+12,a.name,ui.fit_width(a.name,ui.fit(1.0),tw),ui.text,0x0,__ALEFT,tw)
	screen.print(tx,y+36,a.author,ui.fit(0.75),ui.cyan,0x0,__ALEFT,tw)
	local v = d.v..(d.day != "" and "   "..d.day or "")
	screen.print(tx,y+56,v,ui.fit_width(v,ui.fit(0.75),tw),ui.text,0x0,__ALEFT,tw)
	screen.print(tx,y+76,d.there and T("RT_INSTALLED_V",d.there) or T("HUB_STATE_OFF"),ui.fit(0.75),d.there and ui.green or ui.dim,0x0,__ALEFT,tw)
	local at = y+106
	draw.fillrect(CX+12,at-4,CW-24,1,ui.line)
	at += ui.wrap(CX+12,at+4,T(a.desc),ui.fit(0.8),ui.text,__ALEFT,CW-24,4)+12
	if #d.fights > 0 then
		red_dot(CX+22,at+10)
		at += ui.wrap(CX+38,at,T("RT_IN_FIGHTS",table.concat(d.fights,", ")),ui.fit(0.75),ui.red,__ALEFT,CW-50,3)+6
	end
	if a.one and at < 306 then ui.wrap(CX+12,at,T("RT_IN_ONE_NOTE"),ui.fit(0.7),ui.magenta,__ALEFT,CW-24,2) end
	local list = commands(d)
	for i=1, #list do
		local c, cy = list[i], 336+(i-1)*40
		draw.fillrect(CX+8,cy,CW-16,36,focus and i == cmd and ui.sel or color.new(6,12,24,140))
		draw.rect(CX+8,cy,CW-16,36,focus and i == cmd and ui.cyan or ui.line)
		draw.fillrect(CX+8,cy,4,36,c.tint or c.able and ui.cyan or ui.line)
		screen.print(CX+22,cy+9,c.text,ui.fit_width(c.text,ui.fit(0.9),CW-44),c.tint and c.tint != ui.dim and c.tint or c.able and ui.text or ui.dim,0x0,__ALEFT,CW-44)
	end
end

-- An installer writes config.txt by itself: what is in memory here would put the old one back
local written = nil
local function look_again()
	local now = files.read(CONFIG) or ""
	if written and now != written then
		written = now
		tai.load()
		change = true
		return true
	end
	written = now
	return false
end

local function launch(d)
	if os.message(T("RT_IN_LAUNCH_ASK",d.a.name),1) != 1 then return end
	if change or ReloadConfig then tai.sync() end
	written = files.read(CONFIG) or ""
	game.launch(d.a.id)
end
function installer_drop(a)
	local on = installer_plugin(a) == "on" or a.hand
	if a.hand then
		if os.message(T("RT_IN_DROP_HAND",a.name),1) != 1 then return false end
	elseif os.message(T("RT_IN_DROP",a.name),1) != 1 then return false end
	-- the plugin can go with it only when it is nothing but lines and files
	if on and not a.hand and os.message(T("RT_IN_DROP_PLUGIN",a.name),1) == 1 then
		local add = app_addon(a)
		if add then plugin_uninstall_record(add)
		else for i=1, #a.plugs do if plugin_file_active(a.plugs[i]) then plugin_drop(a.plugs[i]) end end end
		tai.sync()
		change = true
	end
	game.delete(a.id)
	if game.exists(a.id) then os.message(T("RT_APP_FAILED",a.name)) return false end
	app_follow(a,"")
	return true
end
local function plugin_note(d)
	local a, add = d.a, app_addon(d.a)
	if add then os.message(plugin_title(add).."\n\n"..T(PLUG[d.plugin][1])) return end
	if not a.plugs then os.message(T("RT_IN_PLUG_UNKNOWN",a.name)) return end
	local text = ""
	for i=1, #a.plugs do
		local s = plugin_file_active(a.plugs[i]) and "on" or files.exists("ur0:tai/"..a.plugs[i]) and "idle" or "off"
		text = text.."\n"..a.plugs[i]..":  "..T(s == "on" and "HUB_STATE_ON" or s == "idle" and "HUB_LINE_OFF" or "HUB_STATE_OFF")
	end
	os.message(a.name.."\n"..text)
end

function installers_page()
	local by = tonumber(ini.read(__PATH_INI,"LOOK","installers","1")) or 1
	if not SORTS[by] then by = 1 end
	local list, lines, sel, top = nil, nil, 1, 1
	local focus, cmd, ticks = false, 1, 0
	local function build(keep)
		list = data()
		lines = lines_of(list,by)
		sel, top = 1, 1
		for i=1, #lines do if lines[i].d and (not keep or lines[i].d.a == keep) then sel = i break end end
	end
	local function move(step)
		local n = sel+step
		while lines[n] and lines[n].head do n += step end
		if lines[n] then sel = n end
	end
	build()
	written = files.read(CONFIG) or ""
	buttons.interval(10,6)
	local row_y = TOP
	local function paint()
		-- what is chosen, with the title of its panel, is always whole on the screen
		local first = lines[sel-1] and lines[sel-1].head and sel-1 or sel
		if first < top then top = first end
		local function fits()
			local y = TOP
			for i=top, sel do y += tall(lines[i]) end
			return y <= BOTTOM
		end
		while not fits() do top += 1 end
		local d, place = lines[sel].d, 0
		for i=1, sel do if lines[i].d then place += 1 end end
		ui.header(T("RT_APPS_PLUGINS"),T(SORTS[by]).."    "..place.." / "..#list)
		local y, i = TOP, top
		-- the title of a panel alone at the bottom says nothing
		while lines[i] and y+tall(lines[i])+(lines[i].head and 88 or 0) <= BOTTOM do
			paint_row(lines[i],y,i == sel,not focus)
			if i == sel then row_y = y end
			y += tall(lines[i])
			i += 1
		end
		if #lines > i-top then
			draw.fillrect(622,TOP,4,BOTTOM-TOP-2,ui.line)
			local h = math.floor((BOTTOM-TOP)*(i-top)/#lines)
			draw.fillrect(622,TOP+math.floor((BOTTOM-TOP-2-h)*(sel-1)/math.max(#lines-1,1)),4,h,ui.cyan)
		end
		paint_card(d,cmd,focus)
		if focus then ui.footer({ {scancel,T("STRING_BACK")}, {saccept,T("RT_G_SELECT")} })
		else ui.footer({ {scancel,T("STRING_BACK")}, {saccept,T("RT_IN_CARD")}, {__TRIANGLE,T("RT_AC_SHOTS")} },T("RT_IN_SORT")) end
		return d
	end
	while true do
		ui.read()
		local d = paint()
		screen.flip()

		ticks += 1
		if ticks % 90 == 0 and look_again() then build(d.a) end
		if focus then
			local all = commands(d)
			if ui.up() and cmd > 1 then cmd -= 1 end
			if ui.down() and cmd < #all then cmd += 1 end
			if ui.cancel() or buttons.left then focus = false
			elseif buttons.accept and all[cmd].able then
				local id, a = all[cmd].id, d.a
				if id == "launch" then launch(d)
				elseif id == "plugin" then plugin_note(d)
				elseif id == "drop" then installer_drop(a)
				elseif not a.warn or os.message(T(a.warn),1) == 1 then app_get(a) end
				build(a)
				written = files.read(CONFIG) or ""
				buttons.interval(10,6)
			end
		else
			if ui.up() then move(-1) end
			if ui.down() then move(1) end
			if ui.cancel() then return end
			if buttons.accept or buttons.right then focus, cmd = true, d.there and 1 or 2 end
			if buttons.released.triangle then
				local around, at = {}, 1
				for i=1, #lines do if lines[i].d then around[#around+1] = lines[i].d.a if i == sel then at = #around end end end
				local _, last = app_card(d.a,{ x = X, y = row_y, w = W, h = 83, paint = function () ui.back() paint() end },around,at)
				build(around[last or at])
				written = files.read(CONFIG) or ""
			end
			if buttons.start then
				by = by % #SORTS + 1
				ini.write(__PATH_INI,"LOOK","installers",tostring(by))
				lines = lines_of(list,by)
				top = 1
				for n=1, #lines do if lines[n].d == d then sel = n end end
			end
		end
		vol_mp3()
	end
end
