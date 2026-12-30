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
	home_enter()
end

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
local ticks, light, turned, last = 0, nil, 0, nil
function home_enter() ticks, light, turned, last = 0, nil, 0, nil end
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
