--[[
	AutoPlugin Rt - the ways the home page can look. Each theme has one of its own, and Settings can mix them.
	Licensed by Creative Commons Attribution-ShareAlike 4.0

	A home: { id, move(sel), rect(sel), paint(sel, state, choose) }. choose(i): what a finger on the place i does.
	state: { stats, fights, news }. The place for the six goes from y 80 to 460.
]]

HOMES = {}
HOME_OF = { rt = "tiles", classic = "classic", ap2 = "card", mega = "strip", neon = "slats", phosphor = "term", wires = "dash", wave = "orbit", sakura = "card" }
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
function home_name(id) return id == "theme" and T("RT_HOME_THEME",T("RT_HOME_"..(HOME_OF[ui.theme] or "tiles"):upper())) or T("RT_HOME_"..id:upper()) end
-- L on the home page: the next way of showing it, each once whichever theme it is
function home_next()
	local at = 1
	for i=1, #HOMES do if HOMES[i] == home_now() then at = i end end
	home_set(HOMES[at % #HOMES + 1].id)
	home_enter()
	sfx.play("page")
end

------------------------------------------------------------------ what moves
-- The parts come in from the sides, one after the other; then the light goes from a place to the next, and the picture of
-- the chosen one breathes. All of it stops with the switch of the animations
local ticks, light, turned, last, wide = 0, nil, 0, nil, nil
function home_enter() ticks, light, turned, last, wide = 0, nil, 0, nil, nil end
function home_tick() ticks += 1 end
-- 1 when the part n has not come in yet, 0 when it is in its place
local function away(n)
	if not ui.anim then return 0 end
	local t = math.max(0,math.min(1,(ticks-(n-1)*2)/14))
	return (1-t)*(1-t)*(1-t)
end
local function far(n, dots) return math.floor(away(n)*dots) end
local function breath() return ui.anim and math.floor(math.sin(ticks/16)*3+0.5) or 0 end
local function glow(x, y, w, h)
	if not light or not ui.anim or away(6) > 0 then light = { x = x, y = y, w = w, h = h } end
	for k, v in pairs({ x = x, y = y, w = w, h = h }) do
		light[k] = light[k]+(v-light[k])*0.35
		if math.abs(v-light[k]) < 1 then light[k] = v end
	end
	return math.floor(light.x), math.floor(light.y), math.floor(light.w), math.floor(light.h)
end
local function lit(x, y, w, h)
	x, y, w, h = glow(x,y,w,h)
	draw.fillrect(x,y,w,h,ui.sel)
	ui.frame(x,y,w,h,ui.cyan)
	return x, y, w, h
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
		-- the ones at the sides from the sides, those in the middle from below
		local function at(i)
			local x, y, w, h = HOMES[1].rect(i)
			local col = (i-1)%3-1
			return x+col*far(i,360), col == 0 and y+far(i,420) or y, w, h
		end
		for i=1, 6 do box(at(i)) end
		local lx, ly, lw, lh = lit(at(sel))
		draw.fillrect(lx,ly+lh-4,lw,4,ui.cyan)
		for i=1, 6 do
			local x, y, w, h = at(i)
			if ui.icons then ui.icons:blitsprite(x+12,y+12+(i == sel and breath() or 0),PLACES[i].icon) end
			screen.print(x+88,y+34,name(i),ui.fit_width(name(i),1.05,w-100),i == sel and ui.cyan or ui.text,0x0,__ALEFT,w-100)
			ui.wrap(x+16,y+82,desc(i),ui.fit(0.75),ui.dim,__ALEFT,w-28,2)
			badges(i,x+w-8,y+8,state)
			choose(i,x,y,w,h)
		end
		status_panel(state.stats,20,350+far(6,200),920,110)
	end,
}

-- One name below the other in the middle, as in the first AutoPlugin
HOMES[2] = { id = "classic",
	rect = function (i) return 210, 82+(i-1)*58, 540, 52 end,
	move = up_down,
	paint = function (sel, state, choose)
		if away(6) == 0 or not ui.anim then
			local x, y, w, h = glow(HOMES[2].rect(sel))
			draw.fillrect(x,y,w,h,ui.sel)
			draw.fillrect(x,y,w,2,ui.cyan)
			draw.fillrect(x,y+h-2,w,2,ui.cyan)
		end
		for i=1, 6 do
			local x, y, w, h = HOMES[2].rect(i)
			local on = i == sel
			screen.print(480+far(i,i % 2 == 0 and 700 or -700),y+13,name(i),on and 1.35 or 1.1,on and ui.cyan or ui.text,0x0,__ACENTER,w-60)
			badges(i,x+w-8,y+14,state)
			choose(i,x,y,w,h)
		end
		screen.print(480,436,desc(sel),0.9,ui.dim,0x0,__ACENTER,880)
	end,
}

-- The list on the left, each with what it holds; a narrow card on the right
HOMES[3] = { id = "card",
	rect = function (i) return 20, 82+(i-1)*62, 548, 56 end,
	move = up_down,
	paint = function (sel, state, choose)
		for i=1, 6 do
			local x, y, w, h = HOMES[3].rect(i)
			box(x-far(i,600),y,w,h)
		end
		local lx, ly, _, lh = HOMES[3].rect(sel)
		lx, ly, _, lh = lit(lx-far(sel,600),ly,548,lh)
		draw.fillrect(lx,ly,5,lh,ui.cyan)
		for i=1, 6 do
			local x, y, w, h = HOMES[3].rect(i)
			x -= far(i,600)
			local on = i == sel
			draw.fillrect(x+12,y+7,42,42,ui.sel)
			draw.rect(x+12,y+7,42,42,on and ui.cyan or ui.line)
			if ui.small then ui.small:blitsprite(x+19,y+14,ICON[PLACES[i].small]) end
			screen.print(x+68,y+6,name(i),ui.fit_width(name(i),ui.fit(1.15),w-130),on and ui.cyan or ui.text,0x0,__ALEFT,w-130)
			screen.print(x+68,y+33,desc(i),ui.fit_width(desc(i),ui.fit(0.75),w-84),on and ui.text or ui.dim,0x0,__ALEFT,w-84)
			badges(i,x+w-8,y+16,state)
			choose(i,x,y,w,h)
		end
		local x, y, w, h = 580+far(4,400), 82, 360, 366
		draw.fillrect(x,y,w,h,ui.panel)
		ui.frame(x,y,w,h,ui.line)
		draw.fillrect(x,y,w,88,ui.sel)
		if ui.icons then ui.icons:blitsprite(x+16,y+12+breath(),PLACES[sel].icon) end
		screen.print(x+92,y+30,name(sel),ui.fit_width(name(sel),ui.fit(1.3),w-104),ui.cyan,0x0,__ALEFT,w-104)
		local ty = y+92
		local s = state.stats
		local rows = sel == 1 and { { "RT_ST_ACTIVE", s.active, ui.green }, { "RT_ST_OFF", s.off }, { "RT_ST_ERRORS", s.errors, s.errors > 0 and ui.red }, { "RT_CF", s.conflicts, s.conflicts > 0 and ui.amber } }
			or sel == 2 and { { "RT_APPS", #apps } } or sel == 6 and { { "RT_NOTES", #notes_list() }, { "RT_KNOW", #know_list() } } or {}
		for i=1, math.min(#s.free,6-#rows) do rows[#rows+1] = { "RT_AM_FREE", s.free[i], nil, true } end
		for i=1, #rows do
			local r = rows[i]
			local ry = ty+14+(i-1)*38
			screen.print(x+20,ry,r[4] and T(r[1],r[2]) or T(r[1]),0.9,ui.dim,0x0,__ALEFT,r[4] and w-40 or w-110)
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
		-- the strip turns: a card grows as it comes to the middle
		if last and last != sel then turned += (sel-last+3) % 6 - 3 end
		last = sel
		turned = ui.anim and math.abs(turned) > 0.02 and turned*0.72 or 0
		for n=3, 0, -1 do
			for way=-1, 1, 2 do
				local d = n*way
				local i, p = (sel-1+d) % 6 + 1, d+turned
				local near = math.max(0,1-math.abs(p))
				local w, h = math.floor(150+110*near), math.floor(100+100*near)
				local x = math.floor(480+p*190+45*math.max(-1,math.min(1,p))-w/2)+far(4-n,d < 0 and -700 or 700)
				local y = 206-math.floor(h/2)
				if (n > 0 or way == 1) and x < 960 and x+w > 0 then
					local on = near > 0.5
					draw.fillrect(x,y,w,h,color.new(6,12,24,240))
					box(x,y,w,h,on)
					if on then draw.fillrect(x,y+h-5,w,5,ui.cyan) end
					if ui.icons then ui.icons:blitsprite(x+math.floor(w/2)-32,y+6+math.floor(14*near)+(near == 1 and breath() or 0),PLACES[i].icon) end
					local size = 0.8+0.5*near
					screen.print(x+w/2,y+75+23*near,name(i),ui.fit_width(name(i),math.floor(size*20+0.5)/20,w-10),on and ui.cyan or ui.dim,0x0,__ACENTER,w-8)
					if near > 0.95 then ui.wrap(x+w/2,y+138,desc(i),ui.fit(0.75),ui.text,__ACENTER,w-24,2) end
					if i == sel then badges(sel,x+w-8,y+8,state) end
					choose(i,x,y,w,h)
				end
			end
		end
		for i=1, 6 do draw.fillrect(480+(i-3.5)*22-7,324,14,4,i == sel and ui.cyan or ui.line) end
		status_panel(state.stats,20,350+far(5,200),920,110)
	end,
}

-- What the console is doing takes the page, the six places are a column of icons
HOMES[5] = { id = "dash",
	rect = function (i) return 20, 82+(i-1)*62, 72, 56 end,
	move = up_down,
	paint = function (sel, state, choose)
		for i=1, 6 do
			local x, y, w, h = HOMES[5].rect(i)
			box(x-far(i,120),y,w,h)
		end
		local lx, ly, lw, lh = HOMES[5].rect(sel)
		lit(lx-far(sel,120),ly,lw,lh)
		for i=1, 6 do
			local x, y, w, h = HOMES[5].rect(i)
			x -= far(i,120)
			if ui.small then ui.small:blitsprite(x+22,y+14,ICON[PLACES[i].small]) end
			badges(i,x+w+18,y-4,state)
			choose(i,x,y,w,h)
		end
		local r = far(3,880)
		draw.fillrect(108+r,82,832,76,ui.panel)
		ui.frame(108+r,82,832,76,ui.cyan)
		screen.print(128+r,94,name(sel),1.3,ui.cyan,0x0,__ALEFT,560)
		screen.print(128+r,128,desc(sel),0.8,ui.dim,0x0,__ALEFT,790)
		status_panel(state.stats,108+far(4,880),168,832,110)
		-- the memories, how full each one is
		local list, b1, b2 = state.disks, far(5,260), far(6,260)
		draw.fillrect(108,290+b1,408,158,ui.panel)
		ui.frame(108,290+b1,408,158,ui.line)
		screen.print(122,298+b1,T("RT_H_MEMORY"),ui.fit(0.8),ui.cyan,0x0,__ALEFT,380)
		for i=1, math.min(#list,4) do
			local d, y = list[i], 322+b1+(i-1)*31
			screen.print(122,y,d.name,ui.fit(0.8),ui.text,0x0,__ALEFT,60)
			draw.fillrect(180,y+6,200,8,ui.line)
			draw.fillrect(180,y+6,math.floor(200*d.part),8,d.part > 0.95 and ui.red or d.part > 0.85 and ui.amber or ui.cyan)
			screen.print(504,y,d.free,ui.fit(0.75),ui.dim,0x0,__ARIGHT,116)
		end
		-- the battery and this session
		draw.fillrect(528,290+b2,412,158,ui.panel)
		ui.frame(528,290+b2,412,158,ui.line)
		local b, n = state.battery, state.changes
		local out = {}
		if b.percent then out[1] = { T("RT_CARE_CHARGE"), b.percent.." %"..(b.charging and " +" or "") } end
		if b.temp then out[#out+1] = { T("RT_CARE_TEMP"), string.format("%.1f C",b.temp), b.temp >= 45 and ui.red } end
		out[#out+1] = { T("RT_QP_CHANGES"), tostring(n), n > 0 and ui.magenta }
		out[#out+1] = { T("RT_NOTES"), tostring(#notes_list()) }
		for i=1, #out do
			screen.print(542,302+b2+(i-1)*34,out[i][1],ui.fit(0.85),ui.dim,0x0,__ALEFT,260)
			screen.print(926,302+b2+(i-1)*34,out[i][2],ui.fit(0.9),out[i][3] or ui.text,0x0,__ARIGHT)
		end
	end,
}

local function left_right(sel)
	if buttons.left or ui.up() then return (sel-2) % 6 + 1 elseif buttons.right or ui.down() then return sel % 6 + 1 end
	return sel
end

-- The six places go round the name of the one in front
HOMES[6] = { id = "orbit",
	rect = function () return 424, 290, 112, 112 end,
	move = left_right,
	paint = function (sel, state, choose)
		if last and last != sel then turned += (sel-last+3) % 6 - 3 end
		last = sel
		turned = ui.anim and math.abs(turned) > 0.02 and turned*0.78 or 0
		local open = 1-away(4)	-- they come out of the middle
		local rx, ry = 340*open, 108*open
		for k=0, 71 do
			local a = k*math.pi/36
			draw.fillrect(480+math.floor(math.sin(a)*rx),238+math.floor(math.cos(a)*ry),2,2,ui.line)
		end
		-- the ones behind first
		local order = {}
		for i=1, 6 do
			local a = (i-sel+turned)*math.pi/3
			order[i] = { i = i, x = 480+math.sin(a)*rx, y = 238+math.cos(a)*ry, near = math.cos(a) }
		end
		table.sort(order,function (a, b) if a.near != b.near then return a.near < b.near end return a.i < b.i end)
		for n=1, 6 do
			local o = order[n]
			local on, big = o.i == sel, o.near > -0.2
			local side = on and 112 or big and 88 or 48
			local x, y = math.floor(o.x-side/2), math.floor(o.y-side/2)
			draw.fillrect(x,y,side,side,color.new(6,10,20,200))
			box(x,y,side,side,on)
			if big then
				if ui.icons then ui.icons:blitsprite(x+math.floor(side/2)-32,y+math.floor(side/2)-32+(on and breath() or 0),PLACES[o.i].icon) end
			elseif ui.small then ui.small:blitsprite(x+10,y+10,ICON[PLACES[o.i].small]) end
			if on then draw.fillrect(x,y+side-4,side,4,ui.cyan)
			else screen.print(o.x,y+side+4,name(o.i),ui.fit(0.72),ui.dim,0x0,__ACENTER,150) end
			badges(o.i,x+side+18,y-6,state)
			choose(o.i,x,y,side,side)
		end
		screen.print(480,196,name(sel),ui.fit(1.6),ui.cyan,0x0,__ACENTER,400)
		ui.wrap(480,234,desc(sel),ui.fit(0.8),ui.text,__ACENTER,380,2)
		-- the numbers of the config files, in one line
		local s = state.stats
		local parts = { { "RT_ST_ACTIVE", s.active, ui.green }, { "RT_ST_OFF", s.off, ui.text }, { "RT_ST_ERRORS", s.errors, s.errors > 0 and ui.red or ui.text }, { "RT_CF", s.conflicts, s.conflicts > 0 and ui.amber or ui.text } }
		for i=1, 4 do
			local cx = 480+(i-2.5)*170
			screen.print(cx,416,T(parts[i][1]).."  "..parts[i][2],ui.fit(0.8),parts[i][3],0x0,__ACENTER,160)
		end
	end,
}

-- A terminal: the places are what it lists, and the last line is the one that would be typed
HOMES[7] = { id = "term",
	rect = function (i) return 32, 110+(i-1)*33, 896, 32 end,
	move = up_down,
	paint = function (sel, state, choose)
		draw.fillrect(20,80,920,262,ui.panel)
		ui.frame(20,80,920,262,ui.line)
		draw.fillrect(20,80,920,24,ui.sel)
		screen.print(34,83,"rt3@vita:~$ ls",ui.fit(0.75),ui.cyan,0x0,__ALEFT,400)
		screen.print(926,83,state.stats.active.." / "..(state.stats.active+state.stats.off).."  "..T("RT_H_PLUGINS"),ui.fit(0.75),ui.dim,0x0,__ARIGHT,400)
		local x, y, w, h = glow(HOMES[7].rect(sel))
		draw.fillrect(x,y,w,h,ui.sel)
		draw.fillrect(x,y,4,h,ui.cyan)
		for i=1, 6 do
			-- one line after the other, as they are printed
			if not ui.anim or ticks >= i*3 then
				local x, y, w, h = HOMES[7].rect(i)
				local on = i == sel
				screen.print(x+14,y+7,on and ">" or tostring(i),ui.fit(0.9),on and ui.cyan or ui.dim,0x0,__ALEFT)
				if ui.small then ui.small:blitsprite(x+40,y+2,ICON[PLACES[i].small],on and 255 or 170) end
				screen.print(x+82,y+6,name(i),ui.fit_width(name(i),ui.fit(1.0),200),on and ui.cyan or ui.text,0x0,__ALEFT,200)
				screen.print(x+296,y+8,desc(i),ui.fit(0.75),on and ui.text or ui.dim,0x0,__ALEFT,540)
				badges(i,x+w-8,y+4,state)
				choose(i,x,y,w,h)
			end
		end
		local typed = "rt3@vita:~$ open "..name(sel)
		screen.print(46,315,typed,ui.fit(0.85),ui.cyan,0x0,__ALEFT,700)
		if not ui.anim or ticks % 40 < 24 then draw.fillrect(50+math.floor(math.min(screen.textwidth(typed,ui.fit(0.85)),700)),316,9,17,ui.cyan) end
		status_panel(state.stats,20,350+far(6,200),920,110)
	end,
}

-- Six upright plates: the chosen one opens and pushes the others aside
local OPEN, SHUT = 330, 110
HOMES[8] = { id = "slats",
	rect = function (i) return 20+(i-1)*(SHUT+8), 80, OPEN, 260 end,
	move = left_right,
	paint = function (sel, state, choose)
		if not wide then wide = {} for i=1, 6 do wide[i] = i == sel and OPEN or SHUT end end
		-- the widths always make the whole row: what one loses another one takes
		local rest = 0
		for i=1, 6 do
			if i != sel then
				wide[i] = ui.anim and wide[i]-SHUT > 1 and wide[i]+(SHUT-wide[i])*0.3 or SHUT
				rest += math.floor(wide[i])+8
			end
		end
		wide[sel] = 920-rest
		local x = 20
		for i=1, 6 do
			local w, on = math.floor(wide[i]), i == sel
			local y, h = 80+far(i,i % 2 == 0 and 420 or -380), 260
			draw.fillrect(x,y,w,h,color.new(6,10,20,150))
			box(x,y,w,h,on)
			local cx = x+math.floor(w/2)
			if ui.icons then ui.icons:blitsprite(cx-32,y+(on and 34 or 70)+(on and breath() or 0),PLACES[i].icon) end
			if on and w > OPEN-60 then
				draw.fillrect(x,y+h-5,w,5,ui.cyan)
				screen.print(cx,y+118,name(i),ui.fit_width(name(i),ui.fit(1.45),w-30),ui.cyan,0x0,__ACENTER,w-24)
				ui.wrap(cx,y+164,desc(i),ui.fit(0.8),ui.text,__ACENTER,w-40,3)
			elseif not on then screen.print(cx,y+150,name(i),ui.fit_width(name(i),ui.fit(0.8),w-12),ui.dim,0x0,__ACENTER,w-8) end
			badges(i,x+w-8,y+8,state)
			choose(i,x,y,w,h)
			x += w+8
		end
		status_panel(state.stats,20,350+far(6,200),920,110)
	end,
}

-- What moves behind them: addons/homefx.lua
function home_fx(sel, front)
	local id = home_now().id
	if (homefx.front[id] or false) != (front or false) then return end
	local x, w = nil, nil
	if id == "slats" and wide then
		x = 20
		for i=1, sel-1 do x += math.floor(wide[i])+8 end
		w = math.floor(wide[sel])
	end
	homefx.draw(id,sel,x,w)
end
