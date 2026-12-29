--[[
	AutoPlugin Rt - the ways the home page can look. Each theme has one of its own, and Settings can mix them.
	Licensed by Creative Commons Attribution-ShareAlike 4.0

	A home: { id, move(sel), rect(sel), paint(sel, state, choose) }. choose(i): what a finger on the place i does.
	state: { stats, fights, news }. The place for the six goes from y 80 to 460.
]]

HOMES = {}
HOME_OF = { rt = "tiles", classic = "classic", ap2 = "card", mega = "strip" }
local chosen = nil
-- "theme": the one of the theme
function home_choice() chosen = chosen or ini.read(__PATH_INI,"LOOK","home","theme") return chosen end
function home_set(id) chosen = id ini.write(__PATH_INI,"LOOK","home",id) end
function home_now()
	local id = home_choice()
	if id == "theme" then id = HOME_OF[ui.theme] or "tiles" end
	for i=1, #HOMES do if HOMES[i].id == id then return HOMES[i] end end
	return HOMES[1]
end
function home_name(id) return id == "theme" and T("RT_HOME_THEME",T("RT_HOME_"..home_now().id:upper())) or T("RT_HOME_"..id:upper()) end
function home_step(way)
	local list, at = { "theme" }, 1
	for i=1, #HOMES do list[i+1] = HOMES[i].id end
	for i=1, #list do if list[i] == home_choice() then at = i end end
	home_set(list[(at-1+way) % #list + 1])
end

local function box(x, y, w, h, on)
	draw.fillrect(x,y,w,h,ui.panel)
	if on then draw.fillrect(x,y,w,h,ui.sel) end
	ui.frame(x,y,w,h,on and ui.cyan or ui.line)
end
-- How many things wait there: only the plugins have some
local function badges(i, x, y, state)
	if i > 1 then return end
	local function one(n, tint)
		if n == 0 then return end
		draw.fillrect(x-34,y,34,24,tint)
		screen.print(x-17,y+4,tostring(n),0.8,ui.text,0x0,__ACENTER)
		x -= 40
	end
	one(state.fights,ui.red)
	one(state.news,ui.magenta)
end
local function name(i) return T(PLACES[i].text) end
local function desc(i) return T(PLACES[i].desc) end
local function up_down(sel) if ui.up() then return (sel-2) % 6 + 1 elseif ui.down() then return sel % 6 + 1 end return sel end

-- Six squares with the panel of the config files
HOMES[1] = { id = "tiles",
	rect = function (i) return 20+(i-1)%3*310, i > 3 and 214 or 80, 300, 126 end,
	move = function (sel)
		if buttons.left then return (sel-2) % 6 + 1 elseif buttons.right then return sel % 6 + 1 end
		if ui.up() or ui.down() then return (sel+2) % 6 + 1 end
		return sel
	end,
	paint = function (sel, state, choose)
		for i=1, 6 do
			local x, y, w, h = HOMES[1].rect(i)
			box(x,y,w,h,i == sel)
			if i == sel then draw.fillrect(x,y+122,w,4,ui.cyan) end
			if ui.icons then ui.icons:blitsprite(x+12,y+12,PLACES[i].icon) end
			screen.print(x+88,y+34,name(i),ui.fit_width(name(i),1.05,w-100),i == sel and ui.cyan or ui.text,0x0,__ALEFT,w-100)
			ui.wrap(x+16,y+82,desc(i),ui.fit(0.75),ui.dim,__ALEFT,w-28,2)
			badges(i,x+w-8,y+8,state)
			choose(i,x,y,w,h)
		end
		status_panel(state.stats,20,350,920,110)
	end,
}

-- One name below the other in the middle, as in the first AutoPlugin
HOMES[2] = { id = "classic",
	rect = function (i) return 210, 82+(i-1)*58, 540, 52 end,
	move = up_down,
	paint = function (sel, state, choose)
		for i=1, 6 do
			local x, y, w, h = HOMES[2].rect(i)
			local on = i == sel
			if on then
				draw.fillrect(x,y,w,h,ui.sel)
				draw.fillrect(x,y,w,2,ui.cyan)
				draw.fillrect(x,y+h-2,w,2,ui.cyan)
			end
			screen.print(480,y+13,name(i),on and 1.35 or 1.1,on and ui.cyan or ui.text,0x0,__ACENTER,w-60)
			badges(i,x+w-8,y+14,state)
			choose(i,x,y,w,h)
		end
		screen.print(480,436,desc(sel),0.9,ui.dim,0x0,__ACENTER,880)
	end,
}

-- The list on the left, a card on the right
HOMES[3] = { id = "card",
	rect = function (i) return 20, 82+(i-1)*62, 330, 56 end,
	move = up_down,
	paint = function (sel, state, choose)
		for i=1, 6 do
			local x, y, w, h = HOMES[3].rect(i)
			local on = i == sel
			box(x,y,w,h,on)
			if on then draw.fillrect(x,y,5,h,ui.cyan) end
			if ui.small then ui.small:blitsprite(x+16,y+14,ICON[PLACES[i].small]) end
			screen.print(x+58,y+18,name(i),ui.fit_width(name(i),1.0,w-110),on and ui.cyan or ui.text,0x0,__ALEFT,w-70)
			badges(i,x+w-8,y+16,state)
			choose(i,x,y,w,h)
		end
		local x, y, w, h = 366, 82, 574, 366
		draw.fillrect(x,y,w,h,ui.panel)
		ui.frame(x,y,w,h,ui.line)
		draw.fillrect(x,y,w,88,ui.sel)
		if ui.icons then ui.icons:blitsprite(x+16,y+12,PLACES[sel].icon) end
		screen.print(x+98,y+30,name(sel),1.4,ui.cyan,0x0,__ALEFT,w-120)
		local ty = y+104 + ui.wrap(x+20,y+104,desc(sel),0.95,ui.text,__ALEFT,w-40,3) + 10
		draw.fillrect(x+20,ty,w-40,1,ui.line)
		local s = state.stats
		local rows = sel == 1 and { { "RT_ST_ACTIVE", s.active, ui.green }, { "RT_ST_OFF", s.off }, { "RT_ST_ERRORS", s.errors, s.errors > 0 and ui.red }, { "RT_CF", s.conflicts, s.conflicts > 0 and ui.amber } }
			or sel == 2 and { { "RT_APPS", #apps } } or sel == 6 and { { "RT_NOTES", #notes_list() }, { "RT_KNOW", #know_list() } } or {}
		for i=1, math.min(#s.free,6-#rows) do rows[#rows+1] = { "RT_AM_FREE", s.free[i], nil, true } end
		for i=1, #rows do
			local r = rows[i]
			local ry = ty+12+(i-1)*32
			screen.print(x+20,ry,r[4] and T(r[1],r[2]) or T(r[1]),0.9,ui.dim,0x0,__ALEFT,w-160)
			if not r[4] then screen.print(x+w-20,ry,tostring(r[2]),1.0,r[3] or ui.text,0x0,__ARIGHT) end
		end
	end,
}

-- A strip that turns, the chosen place in the middle and large
HOMES[4] = { id = "strip",
	rect = function () return 350, 106, 260, 200 end,
	move = function (sel)
		if buttons.left or ui.up() then return (sel-2) % 6 + 1 elseif buttons.right or ui.down() then return sel % 6 + 1 end
		return sel
	end,
	paint = function (sel, state, choose)
		draw.fillrect(0,142,960,128,ui.panel)
		draw.fillrect(0,142,960,1,ui.line)
		draw.fillrect(0,269,960,1,ui.line)
		for d=-2, 2 do
			local i = (sel-1+d) % 6 + 1
			if d != 0 then
				local x, y, w, h = 480+d*190+(d > 0 and 45 or -45)-75, 156, 150, 100
				box(x,y,w,h,false)
				if ui.icons then ui.icons:blitsprite(x+43,y+6,PLACES[i].icon) end
				screen.print(x+w/2,y+75,name(i),ui.fit_width(name(i),0.8,w-10),ui.dim,0x0,__ACENTER,w-8)
				choose(i,x,y,w,h)
			end
		end
		local x, y, w, h = HOMES[4].rect(sel)
		draw.fillrect(x,y,w,h,color.new(6,12,24,240))
		box(x,y,w,h,true)
		draw.fillrect(x,y+h-5,w,5,ui.cyan)
		if ui.icons then ui.icons:blitsprite(x+98,y+20,PLACES[sel].icon) end
		screen.print(480,y+98,name(sel),ui.fit_width(name(sel),1.3,w-20),ui.cyan,0x0,__ACENTER,w-16)
		ui.wrap(480,y+138,desc(sel),ui.fit(0.75),ui.text,__ACENTER,w-24,2)
		badges(sel,x+w-8,y+8,state)
		choose(sel,x,y,w,h)
		for i=1, 6 do draw.fillrect(480+(i-3.5)*22-7,324,14,4,i == sel and ui.cyan or ui.line) end
		status_panel(state.stats,20,350,920,110)
	end,
}

-- What the console is doing takes the page, the six places are a column of icons
HOMES[5] = { id = "dash",
	rect = function (i) return 20, 82+(i-1)*62, 72, 56 end,
	move = up_down,
	paint = function (sel, state, choose)
		for i=1, 6 do
			local x, y, w, h = HOMES[5].rect(i)
			box(x,y,w,h,i == sel)
			if ui.small then ui.small:blitsprite(x+22,y+14,ICON[PLACES[i].small]) end
			badges(i,x+w+18,y-4,state)
			choose(i,x,y,w,h)
		end
		draw.fillrect(108,82,832,76,ui.panel)
		ui.frame(108,82,832,76,ui.cyan)
		screen.print(128,94,name(sel),1.3,ui.cyan,0x0,__ALEFT,560)
		screen.print(128,128,desc(sel),0.8,ui.dim,0x0,__ALEFT,790)
		status_panel(state.stats,108,168,832,110)
		-- the memories, how full each one is
		local list = state.disks
		draw.fillrect(108,290,408,158,ui.panel)
		ui.frame(108,290,408,158,ui.line)
		screen.print(122,298,T("RT_H_MEMORY"),ui.fit(0.8),ui.cyan,0x0,__ALEFT,380)
		for i=1, math.min(#list,4) do
			local d, y = list[i], 322+(i-1)*31
			screen.print(122,y,d.name,ui.fit(0.8),ui.text,0x0,__ALEFT,60)
			draw.fillrect(180,y+6,200,8,ui.line)
			draw.fillrect(180,y+6,math.floor(200*d.part),8,d.part > 0.95 and ui.red or d.part > 0.85 and ui.amber or ui.cyan)
			screen.print(504,y,d.free,ui.fit(0.75),ui.dim,0x0,__ARIGHT,116)
		end
		-- the battery and this session
		draw.fillrect(528,290,412,158,ui.panel)
		ui.frame(528,290,412,158,ui.line)
		local b, n = state.battery, state.changes
		local out = {}
		if b.percent then out[1] = { T("RT_CARE_CHARGE"), b.percent.." %"..(b.charging and " +" or "") } end
		if b.temp then out[#out+1] = { T("RT_CARE_TEMP"), string.format("%.1f C",b.temp), b.temp >= 45 and ui.red } end
		out[#out+1] = { T("RT_QP_CHANGES"), tostring(n), n > 0 and ui.magenta }
		out[#out+1] = { T("RT_NOTES"), tostring(#notes_list()) }
		for i=1, #out do
			screen.print(542,302+(i-1)*34,out[i][1],ui.fit(0.85),ui.dim,0x0,__ALEFT,260)
			screen.print(926,302+(i-1)*34,out[i][2],ui.fit(0.9),out[i][3] or ui.text,0x0,__ARIGHT)
		end
	end,
}
