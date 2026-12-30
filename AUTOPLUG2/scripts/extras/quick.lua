--[[
	AutoPlugin Rt - the quick panel: SELECT, from any page. The six places of the app, quick launch, what the console
	is doing and what this session has changed.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

local FILE = "ux0:data/AUTOPLUGRT/launchers.txt"
local X, Y, W, H = 40, 26, 880, 474

-- The six places, the same for the home page. icon: imgs/tiles.png, small: icons.png
PLACES = {
	{ text = "RT_H_PLUGINS",	desc = "RT_H_PLUGINS_D",	icon = 0, small = "games", funct = plugins_menu },
	{ text = "RT_H_APPS",		desc = "RT_H_APPS_D",		icon = 8, small = "tiles", funct = apps_menu },
	{ text = "RT_H_GAMES",		desc = "RT_GAMES_DESC",		icon = 1, small = "controls", funct = games_menu },
	{ text = "PSP",				desc = "RT_H_PSP_D",		icon = 2, small = "psp", funct = psp_home },
	{ text = "RT_H_CONSOLE",	desc = "RT_H_CONSOLE_D",	icon = 6, small = "wrench", funct = console_menu },
	{ text = "RT_H_SETTINGS",	desc = "RT_H_SETTINGS_D",	icon = 7, small = "options", funct = menu_settings },
}

------------------------------------------------------------------ what this session has changed
-- Each plugin of config.txt: "section|file" = "on" or "off"
local function lines_of(raw)
	local out, section = {}, "?"
	for i=1, #raw do
		local text = raw[i]:gsub("^%s+",""):gsub("%s+$","")
		if text:sub(1,1) == "*" then section = text:sub(2):upper()
		else
			local off = text:match("^#+%s*(%S+%.[sS][kKuU][pP][rR][xX])$")
			local path = off or text:match("^(%S+%.[sS][kKuU][pP][rR][xX])$")
			if path then out[section.."|"..path:lower()] = off and "off" or "on" end
		end
	end
	return out
end
-- { { path, section, what } }: what is "+", "-", "on" or "off"
function session_changes()
	if not CONFIG_START or not tai or type(tai.raw) != "table" then return {} end
	local old, new, out = {}, lines_of(tai.raw), {}
	local raw = {}
	for l in (CONFIG_START.."\n"):gmatch("(.-)\n") do raw[#raw+1] = l end
	old = lines_of(raw)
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
local WORD = { ["+"] = "RT_QP_ADDED", ["-"] = "RT_QP_REMOVED", on = "HUB_STATE_ON_SHORT", off = "HUB_LINE_OFF" }
function session_menu()
	ui.menu(T("RT_QP_CHANGES"), function ()
		local list, out = session_changes(), {}
		for i=1, #list do
			local c = list[i]
			out[i] = { text = plugin_name_of(c.path), desc = "*"..c.section.."   "..c.path, icon = c.what == "+" and ICON.plus or c.what == "-" and ICON.trash or ICON.start,
				value = T(WORD[c.what]), chip = (c.what == "+" or c.what == "on") and ui.green or c.what == "-" and ui.red or ui.amber }
		end
		if #out == 0 then out[1] = { text = T("RT_QP_SAME"), icon = ICON.check, tint = ui.cyan } end
		return out
	end)
end

------------------------------------------------------------------ quick launch
local function launchers()
	local out, seen = {}, {}
	local text = files.exists(FILE) and files.read(FILE) or "VITASHELL PKGJ00000"
	for id in text:gmatch("[%w]+") do if not seen[id] then seen[id] = true out[#out+1] = id end end
	return out
end
local function keep(list) files.write(FILE,table.concat(list," ").." ") end
local titles = {}
local function title_of(id)
	if titles[id] == nil then
		local d = game.exists(id) and game.details(id)
		titles[id] = d and d.title and (d.title:gsub("[\r\n]+"," ")) or false
	end
	return titles[id] or id
end
local function add_one()
	ui.back()
	message_wait()
	local have, all, options = {}, am_list(), {}
	local now = launchers()
	for i=1, #now do have[now[i]] = true end
	table.sort(all, function (a, b) return a.title:lower()..a.id < b.title:lower()..b.id end)
	for i=1, #all do if not have[all[i].id] and not all[i].self then options[#options+1] = { text = all[i].title, value = all[i].id, id = all[i].id } end end
	if #options == 0 then os.message(T("RT_AM_NOTHING")) return end
	local pick = ui.choose(T("RT_QP_ADD"), options)
	if pick then now[#now+1] = pick.id keep(now) end
end

------------------------------------------------------------------ going elsewhere from the middle of a page
-- The page that is open is left as it is, with an error that only the home page takes: see home_open in menu.lua
JUMP = { }
home_ready = false
-- What a page has not saved yet is asked about first
local function free_to_go()
	return not (ui.unsaved and ui.unsaved()) or os.message(T("RT_G_LEAVE"),1) == 1
end

local open = false
function quick_panel()
	if open or not ui.text then return end
	open = true
	local still, main = ui.still, ui.main
	ui.still = true
	input.cover()
	-- the page that was there, darker. An engine without this function has the usual background
	local able, under = pcall(screen.buffertoimage)
	if not able or type(under) != "table" and type(under) != "userdata" then under = nil end
	local function behind()
		if under then under:blit(0,0) else ui.back() end
		draw.fillrect(0,0,960,544,color.new(0,0,0,130))
	end
	local apps_here, changes, battery = launchers(), session_changes(), care_battery()
	local mem = am_memories()
	local rows, row, col = nil, home_ready and 1 or 2, { 1, 1, 1 }
	local function build()
		apps_here, changes = launchers(), session_changes()
		rows = { {}, {}, {} }
		for i=1, #PLACES do rows[1][i] = { place = i } end
		for i=1, #apps_here do rows[2][i] = { id = apps_here[i] } end
		rows[2][#rows[2]+1] = { add = true }
		rows[3] = {
			{ text = "RT_QP_CHANGES", icon = "list", funct = session_menu },
			{ text = "RT_H_CHECK", icon = "warning", funct = function () if #config_check() > 0 then check_menu() elseif #config_conflicts() + #config_maybe() > 0 then conflicts_menu() else ui.say(T("RT_CK_OK")) end end },
			{ text = "RT_H_UPDATES", icon = "refresh", funct = updates_page },
			{ text = "RT_NOTES", icon = "note", funct = notes_menu },
			{ text = "RT_NEWS", icon = "news", funct = function () news_page() end },
			{ text = "STRING_CLOSE", icon = "exit", leave = true },
		}
		for r=1, 3 do col[r] = math.min(col[r],#rows[r]) end
	end
	build()
	local function paint()
		behind()
		ui.window(X,Y,W,H)
		draw.fillrect(X,Y,W,38,ui.sel)
		screen.print(X+16,Y+10,T("RT_QP"),1.05,ui.cyan,0x0,__ALEFT,360)
		screen.print(X+W-16,Y+11,os.date("%H:%M")..(battery.percent and "     "..battery.percent.." %"..(battery.charging and " +" or "") or ""),0.95,ui.text,0x0,__ARIGHT)
		local function cell(r, i, x, y, w, h)
			local on = r == row and i == col[r]
			draw.fillrect(x,y,w,h,on and ui.sel or color.new(6,12,24,170))
			draw.rect(x,y,w,h,on and ui.cyan or ui.line)
			if on then draw.fillrect(x,y+h-3,w,3,ui.cyan) end
			input.spot(x,y,w,h,function () if on then input.press("accept") else row, col[r] = r, i end end)
			return on
		end
		local function label(x, y, w, text, on) screen.print(x+w/2,y,text,ui.fit_width(text,ui.fit(0.75),w-8),on and ui.cyan or ui.text,0x0,__ACENTER,w-6) end
		-- the six places
		local w = math.floor((W-32-5*8)/6)
		for i=1, 6 do
			local x = X+16+(i-1)*(w+8)
			local on = cell(1,i,x,Y+50,w,74)
			if ui.small then ui.small:blitsprite(x+math.floor(w/2)-14,Y+60,ICON[PLACES[i].small]) end
			label(x,Y+98,w,T(PLACES[i].text),on)
		end
		-- quick launch
		screen.print(X+16,Y+136,T("RT_QP_LAUNCH"),ui.fit(0.8),ui.dim,0x0,__ALEFT,500)
		local first = math.max(1,math.min(col[2]-6,#rows[2]-6))
		w = math.floor((W-32-6*8)/7)
		for i=first, math.min(#rows[2],first+6) do
			local it, x = rows[2][i], X+16+(i-first)*(w+8)
			local on = cell(2,i,x,Y+158,w,96)
			if it.add then
				if ui.small then ui.small:blitsprite(x+math.floor(w/2)-14,Y+178,ICON.plus) end
				label(x,Y+230,w,T("RT_QP_ADD"),on)
			else
				local icon = ui.picture("imgs/apps/"..it.id..".png",56,56) or game_cover(it.id,56)
				if icon then icon:blit(x+math.floor(w/2)-28,Y+166) end
				label(x,Y+230,w,title_of(it.id),on)
				if not game.exists(it.id) then draw.fillrect(x+1,Y+159,w-2,66,color.new(0,0,0,150)) end
			end
		end
		-- what can be done from here
		w = math.floor((W-32-(#rows[3]-1)*8)/#rows[3])
		for i=1, #rows[3] do
			local it, x = rows[3][i], X+16+(i-1)*(w+8)
			local on = cell(3,i,x,Y+268,w,44)
			if ui.small then ui.small:blitsprite(x+8,Y+276,ICON[it.icon]) end
			screen.print(x+42,Y+282,T(it.text),ui.fit_width(T(it.text),ui.fit(0.8),w-50),on and ui.cyan or ui.text,0x0,__ALEFT,w-48)
		end
		-- the console, and the session
		local cy, half = Y+324, math.floor((W-40)/2)
		draw.fillrect(X+16,cy,half,108,ui.panel)
		draw.rect(X+16,cy,half,108,ui.line)
		draw.fillrect(X+24+half,cy,half,108,ui.panel)
		draw.rect(X+24+half,cy,half,108,ui.line)
		local model = hw.model()
		local info = { (DEVICE_NAMES[model] or tostring(model)).."   "..__VERSION, "AutoPlugin Rt:3  "..APP_RELEASE }
		local free = ""
		for i=1, math.min(#mem,3) do free = free..(i > 1 and "    " or "")..mem[i].name.." "..am_text(mem[i].free) end
		info[3] = T("RT_AM_FREE",free)
		info[4] = (battery.temp and string.format("%.1f C   ",battery.temp) or "")..(battery.minutes and battery.minutes > 0 and string.format("%d h %02d",math.floor(battery.minutes/60),battery.minutes%60) or "")
		for i=1, 4 do screen.print(X+28,cy+9+(i-1)*24,info[i],ui.fit(0.8),i == 1 and ui.text or ui.dim,0x0,__ALEFT,half-24) end
		local n = #changes
		screen.print(X+40+half,cy+9,n == 0 and T("RT_QP_SAME") or T("RT_QP_N",n),ui.fit(0.9),n > 0 and ui.magenta or ui.text,0x0,__ALEFT,half-30)
		for i=1, math.min(n,2) do
			local c = changes[i]
			screen.print(X+40+half,cy+12+i*22,T(WORD[c.what]).."   "..plugin_name_of(c.path),ui.fit(0.75),ui.dim,0x0,__ALEFT,half-30)
		end
		if n > 2 then screen.print(X+W-30,cy+34,"+"..(n-2),ui.fit(0.75),ui.dim,0x0,__ARIGHT) end
		if change or ReloadConfig then screen.print(X+40+half,cy+83,T(change and "RT_QP_RESTART" or "RT_QP_RELOAD"),ui.fit(0.75),ui.amber,0x0,__ALEFT,half-30) end
		local it = rows[row][col[row]]
		local keys = { {scancel,T("STRING_BACK")}, {saccept,T("RT_OPEN")} }
		if it.id then keys[3] = {__SQUARE,T("RT_QP_DROP")} end
		draw_keys(keys,X+16,Y+H-31)
	end
	ui.unroll(X,Y,W,H,behind)
	buttons.interval(10,6)
	local go = nil
	while true do
		buttons.read()
		ps_button()
		paint()
		screen.flip()
		if ui.up() and row > (home_ready and 1 or 2) then row -= 1 end
		if ui.down() and row < 3 then row += 1 end
		if buttons.left and col[row] > 1 then col[row] -= 1 end
		if buttons.right and col[row] < #rows[row] then col[row] += 1 end
		-- L and R run along the six places from wherever one is
		if home_ready and (buttons.released.l or buttons.released.r) then row, col[1] = 1, (col[1]-1+(buttons.released.r and 1 or -1)) % 6 + 1 end
		if ui.cancel() or buttons.released.select then break end
		local it = rows[row][col[row]]
		if buttons.released.square and it.id then
			for i=#apps_here, 1, -1 do if apps_here[i] == it.id then table.remove(apps_here,i) end end
			keep(apps_here)
			build()
		elseif buttons.accept then
			if it.place then
				if free_to_go() then go = it.place break end
			elseif it.add then add_one() build()
			elseif it.id then
				if not game.exists(it.id) then os.message(T("RT_QP_GONE",it.id))
				elseif free_to_go() and os.message(T("RT_LAUNCH",title_of(it.id)),1) == 1 then
					if change or ReloadConfig then tai.sync() end
					rt_trail_end()
					game.launch(it.id)
				end
			elseif it.leave then
				if free_to_go() and os.message(T("STRING_CLOSE").."?",1) == 1 then exit_bye_bye() end
			else
				it.funct()
				build()
			end
			buttons.interval(10,6)
		end
		vol_mp3()
	end
	ui.unroll(X,Y,W,H,behind,true)
	ui.still, ui.main, open = still, main, false
	input.clear()
	buttons.interval(10,6)
	if go then
		JUMP.go = go
		error(JUMP,0)
	end
	-- the press that closes the panel is not for the page below
	buttons.read()
end
