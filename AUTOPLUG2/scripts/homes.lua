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

-- The six places are knots of a net, each of its own colour, on an orbit round the name of the one in front. Threads keep
-- them together; a spark leaves the one that was chosen, goes along the orbit and lights the new one
local RGB = { {0,255,214}, {255,64,190}, {255,214,64}, {96,255,120}, {255,138,64}, {150,130,255} }
local KNOT = {}
for i=1, 6 do KNOT[i] = color.new(RGB[i][1],RGB[i][2],RGB[i][3]) end
local MIDX, MIDY, RX, RY = 480, 204, 350, 92
local threads, spark, heat = nil, nil, 1
-- Their pictures turn on themselves, as the one of the logo does: strips of 24, in two sizes
local spun = {}
function home_free() spun = {} end
local function spin(i, cx, cy, big)
	local key, side = i..(big and "" or "s"), big and 96 or 64
	if spun[key] == nil then spun[key] = files.exists("imgs/spin/"..key..".png") and image.load("imgs/spin/"..key..".png",side,side) or false end
	local x, y = math.floor(cx-side/2), math.floor(cy-side/2)
	if spun[key] then spun[key]:blitsprite(x,y,ui.anim and math.floor(ticks*0.22+i*4) % 24 or 2)
	elseif ui.icons then ui.icons:blitsprite(math.floor(cx-32),math.floor(cy-32),PLACES[i].icon) end
end
local function mix(a, b, t, alpha)
	local function one(k) return math.floor(a[k]+(b[k]-a[k])*t) end
	return color.new(one(1),one(2),one(3),alpha)
end
-- The corners of a frame, as an instrument marks what it looks at
local function corners(x, y, w, h, tint, long)
	for k=0, 3 do
		local right, low = k % 2 == 1, k > 1
		draw.fillrect(right and x+w-long or x,low and y+h-2 or y,long,2,tint)
		draw.fillrect(right and x+w-2 or x,low and y+h-long or y,2,long,tint)
	end
end
-- The point at the distance d along the edge of a rectangle
local function edge(x, y, w, h, d)
	d = d % (2*(w+h))
	if d < w then return x+d, y elseif d < w+h then return x+w, y+d-w elseif d < 2*w+h then return x+w-(d-w-h), y+h end
	return x, y+h-(d-2*w-h)
end
-- What both the homes with knots do: another one has been chosen, the threads, the spark. at(n) says where the knot n is,
-- also between two of them; off pushes the point out of the orbit
local function turn_to(sel, alive)
	if last and last != sel then
		local d = (sel-last+3) % 6 - 3
		turned += d
		if alive then spark, heat = { from = last, d = d, t = 0 }, 0 end
	end
	if not last then spark, heat = nil, 1 end
	last = sel
	turned = ui.anim and math.abs(turned) > 0.02 and turned*0.78 or 0
end
local function draw_threads(at, alive, low)
	local PARTS = homefx.level == 3 and 14 or 9
	if not threads or threads.parts != PARTS then
		threads = { parts = PARTS }
		for i=1, 6 do
			threads[i] = {}
			for k=1, PARTS do threads[i][k] = { mix(RGB[i],RGB[i % 6 + 1],k/PARTS,150), mix(RGB[i],RGB[i % 6 + 1],k/PARTS,70) } end
		end
	end
	for i=1, 6 do
		for n=1, alive and math.min(homefx.level+1,3) or 1 do
			local ox, oy = at(i)
			for k=1, PARTS do
				local t = k/PARTS
				local off = alive and math.sin(ticks/(17+n*6)+k*0.9+i*2+n*2.1)*math.sin(t*math.pi)*(3+n*4) or 0
				local x, y = at(i+t,off)
				if (x > -4 or ox > -4) and (not low or y < low and oy < low) then draw.line(ox,oy,x,y,threads[i][k][n == 1 and 1 or 2]) end
				ox, oy = x, y
			end
		end
	end
end
local function draw_spark(at, sel, alive)
	-- it waits until the orbit has nearly stopped, or it would seem to stay in the same place
	if spark and math.abs(turned) < 0.4 then
		spark.t += 1/16
		if spark.t >= 1 then spark, heat = nil, 1.6 end
	end
	if spark then
		for k=0, 9 do
			local t = spark.t-k*0.035
			if t > 0 then
				local x, y = at(spark.from+spark.d*t*t*(3-2*t))
				local r = k == 0 and 6 or math.max(2,5-math.floor(k/2))
				draw.fillrect(x-r/2,y-r/2,r,r,k == 0 and color.new(255,255,255,255) or KNOT[sel]:a(230-k*22))
			end
		end
	elseif heat > 1 then heat = math.max(1,heat-0.04) elseif not alive then heat = 1 end
end
local function halo(x, y, w, h, tint) if heat > 0 then for k=1, 6 do draw.fillrect(x-k*4,y-k*4,w+k*8,h+k*8,tint:a(math.floor(13*heat))) end end end
-- what runs along the edge of the chosen one
local function runner(x, y, w, h, tint)
	for run=1, homefx.level == 3 and 2 or 1 do
		for k=0, 13 do
			local px, py = edge(x,y,w,h,ticks*4+(run-1)*(w+h)-k*4)
			local r = k == 0 and 5 or k < 5 and 4 or 2
			draw.fillrect(px-r/2,py-r/2,r,r,k == 0 and color.new(255,255,255,255) or tint:a(240-k*17))
		end
	end
end
local function lively() return ui.anim and not ui.still and homefx.level > 0 end

HOMES[6] = { id = "orbit",
	rect = function () return 430, 246, 100, 100 end,
	move = left_right,
	paint = function (sel, state, choose)
		local alive = lively()
		turn_to(sel,alive)
		local open = 1-away(4)	-- they come out of the middle
		local rx, ry = RX*open, RY*open
		local function at(n, off)
			local a = (n-sel+turned)*math.pi/3
			return MIDX+math.sin(a)*(rx+(off or 0)), MIDY+math.cos(a)*(ry+(off or 0)*0.7), math.cos(a)
		end

		-- each thread goes from the colour of a knot to that of the next, and never stays still
		draw_threads(at,alive)
		draw_spark(at,sel,alive)

		-- the ones behind first
		local order = {}
		for i=1, 6 do
			local x, y, near = at(i)
			order[i] = { i = i, x = x, y = y, near = near }
		end
		table.sort(order,function (a, b) if a.near != b.near then return a.near < b.near end return a.i < b.i end)
		for n=1, 6 do
			local o = order[n]
			local on, big = o.i == sel, o.near > -0.2
			local side, tint = on and 100 or big and 72 or 48, KNOT[o.i]
			local x, y = math.floor(o.x-side/2), math.floor(o.y-side/2)
			-- no frame: a plate of its colour, and the light behind it
			if on then halo(x,y,side,side,tint) end
			draw.fillrect(x,y,side,side,color.new(6,10,20,235))
			draw.fillrect(x,y,side,side,tint:a(on and 52 or 30))
			if big then spin(o.i,o.x,o.y+(on and breath() or 0),on)
			elseif ui.small then ui.small:blitsprite(x+10,y+10,ICON[PLACES[o.i].small]) end
			if not on then screen.print(o.x,y+side+3,name(o.i),ui.fit_width(name(o.i),ui.fit(0.72),146),tint,0x0,__ACENTER,150) end
			if on and alive then runner(x,y,side,side,tint) end
			badges(o.i,x+side+18,y-6,state)
			choose(o.i,x,y,side,side)
		end

		-- the middle: its picture in a small frame, the rest is for its name
		local x, y, w, h, tint = 258, 160, 444, 84, KNOT[sel]
		draw.fillrect(x,y,w,h,color.new(4,8,18,225))
		draw.rect(x,y,w,h,tint:a(90))
		corners(x,y,w,h,tint,14)
		draw.fillrect(x+10,y+10,64,64,tint:a(26))
		draw.rect(x+10,y+10,64,64,tint)
		spin(sel,x+42,y+42)
		local tx, tw = x+88, w-100
		screen.print(tx,y+8,name(sel),ui.fit_width(name(sel),ui.fit(1.45),tw-50),tint,0x0,__ALEFT,tw-50)
		screen.print(x+w-12,y+10,"0"..sel.."/06",ui.fit(0.65),tint:a(170),0x0,__ARIGHT)
		ui.wrap(tx,y+42,desc(sel),ui.fit(0.75),ui.text,__ALEFT,tw,2)

		-- the numbers of the config files, on a plate that the net does not shine through
		local low = 350+far(6,200)
		draw.fillrect(20,low,920,110,color.new(4,8,18,225))
		status_panel(state.stats,20,low,920,110)
		corners(20,low,920,110,ui.cyan,14)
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

-- What there is to know of a place: { name, value, colour }. Looked for when it is the chosen one, and kept until a page
-- has been opened, that may have changed it
local function facts(i, state)
	state.facts = state.facts or {}
	if state.facts[i] then return state.facts[i] end
	local s, out = state.stats, {}
	local function add(key, value, tint) if value != nil and value != "" then out[#out+1] = { T(key), tostring(value), tint } end end
	local function bubbles(kind)
		if not state.kinds then
			state.kinds = { game = 0, app = 0, psp = 0 }
			local list = am_list()
			for k=1, #list do state.kinds[list[k].kind] = (state.kinds[list[k].kind] or 0)+1 end
		end
		return state.kinds[kind]
	end
	if i == 1 then
		add("RT_ST_ACTIVE",s.active.." / "..s.total,ui.green)
		add("RT_ST_ERRORS",s.errors,s.errors > 0 and ui.red)
		add("RT_CF",s.conflicts,s.conflicts > 0 and ui.amber)
		add("RT_H_UPDATES",state.news or 0,(state.news or 0) > 0 and ui.magenta)
	elseif i == 2 then
		add("RT_AM_APPS",bubbles("app"))
		add("RT_APPS",#apps)
	elseif i == 3 then
		add("RT_AM_GAMES",bubbles("game"))
		local n = 0
		for k=1, #plugins do if game_only(plugins[k]) then n += 1 end end
		add("RT_GAMES",n)
	elseif i == 4 then
		out[1] = { "Adrenaline", adrenaline_here() }
		out[2] = { "PSP / PS1", tostring(bubbles("psp")) }
		add("RT_PSP",#psp_catalog)
	elseif i == 5 then
		local b = state.battery
		add("RT_VERSION",tostring(__VERSION))
		add("RT_CARE_CHARGE",b.percent and b.percent.." %"..(b.charging and " +" or ""),b.percent and b.percent <= 15 and ui.red or ui.green)
		add("RT_CARE_TEMP",b.temp and string.format("%.1f C",b.temp),b.temp and b.temp >= 45 and ui.red)
	else
		add("RT_VERSION",APP_RELEASE)
		add("RT_S_LANGUAGE",T("RT_LN_"..__LANG))
		add("RT_HOMEFX",T("RT_HOMEFX_"..homefx.level))
	end
	state.facts[i] = out
	return out
end

-- A great orbit that lies on its side, mostly out of the screen on the left. The chosen place comes along it and stops in
-- its dock: its picture in the frame, what there is to know of it on the right. Below, what the console has to say
local DOCK = { x = 262, y = 82, w = 678, h = 196, cx = 358, cy = 180, side = 152 }
local LEAN = 0.70	-- how much it leans
local LONG, SHORT = 420, 132
HOMES[9] = { id = "nexus",
	rect = function () return DOCK.x, DOCK.y, DOCK.w, DOCK.h end,
	move = left_right,
	paint = function (sel, state, choose)
		local alive = lively()
		turn_to(sel,alive)
		local open = 1-away(3)
		local ux, uy = math.cos(LEAN), -math.sin(LEAN)
		local ox, oy = DOCK.cx-LONG*ux, DOCK.cy-LONG*uy
		local function at(n, off)
			local a = (n-sel+turned)*math.pi/3
			local l, s = math.cos(a)*(LONG*open+(off or 0)), math.sin(a)*(SHORT*open+(off or 0))
			return ox+l*ux-s*uy, oy+l*uy+s*ux, math.cos(a)
		end
		local d, tint = DOCK, KNOT[sel]
		-- the dock
		halo(d.x,d.y,d.w,d.h,tint)
		draw.fillrect(d.x,d.y,d.w,d.h,color.new(4,8,18,232))
		draw.fillrect(d.x,d.y,d.w,d.h,tint:a(16))
		draw_threads(at,alive,462)
		local fx, fy = d.cx-d.side/2, d.cy-d.side/2
		draw.fillrect(fx,fy,d.side,d.side,color.new(2,5,12,235))
		draw.rect(fx,fy,d.side,d.side,tint:a(150))
		corners(fx-3,fy-3,d.side+6,d.side+6,tint,22)
		if alive then -- a line that reads what is in the frame
			local y = fy+4+(ticks*1.5) % (d.side-10)
			draw.fillrect(fx+2,y,d.side-4,2,tint:a(80))
			draw.fillrect(fx+2,y-10,d.side-4,10,tint:a(16))
		end
		-- the places on the orbit, the nearest last
		local order = {}
		for i=1, 6 do
			local x, y, near = at(i)
			order[i] = { i = i, x = x, y = y, near = near }
		end
		table.sort(order,function (a, b) if a.near != b.near then return a.near < b.near end return a.i < b.i end)
		for n=1, 6 do
			local o = order[n]
			local on, big = o.i == sel, o.near > 0.85
			local side = big and 118 or 74
			if o.x > -60 and o.y < 450 then
				local x, y, c = math.floor(o.x-side/2), math.floor(o.y-side/2), KNOT[o.i]
				draw.fillrect(x,y,side,side,color.new(6,10,20,225))
				draw.fillrect(x,y,side,side,c:a(on and 50 or 30))
				spin(o.i,o.x,o.y,big)
				if not on then
					screen.print(math.max(o.x,64),y+side+3,name(o.i),ui.fit_width(name(o.i),ui.fit(0.72),120),c,0x0,__ACENTER,124)
					badges(o.i,x+side+18,y-6,state)
					choose(o.i,x,y,side,side)
				elseif alive and math.abs(turned) < 0.4 then runner(x,y,side,side,c) end
			end
		end
		draw_spark(at,sel,alive)
		choose(sel,d.x,d.y,d.w,d.h)

		-- its name and what there is to know of it: they come in when the knot has arrived
		local tx, tw = fx+d.side+22, d.x+d.w-(fx+d.side+22)-16
		local slide = math.floor(math.min(1,math.abs(turned))*60)
		local shown = math.floor(255*(1-math.min(1,math.abs(turned))))
		screen.print(tx+slide,d.y+10,name(sel),ui.fit_width(name(sel),ui.fit(1.6),tw-70),tint:a(shown),0x0,__ALEFT,tw-60)
		screen.print(d.x+d.w-14,d.y+12,"NODE 0"..sel.."/06",ui.fit(0.62),tint:a(170),0x0,__ARIGHT)
		ui.wrap(tx,d.y+46,desc(sel),ui.fit(0.78),ui.text:a(shown),__ALEFT,tw,2)
		draw.fillrect(tx,d.y+90,math.floor(tw*(shown/255)),1,tint:a(120))
		local list = facts(sel,state)
		local col = math.floor((tw-10)/2)
		for k=1, #list do
			local cx, cy = tx+((k-1) % 2)*(col+10), d.y+98+math.floor((k-1)/2)*46
			draw.fillrect(cx,cy,col,42,tint:a(18))
			draw.fillrect(cx,cy,3,42,tint)
			screen.print(cx+12,cy+3,list[k][1],ui.fit_width(list[k][1],ui.fit(0.66),col-20),ui.dim,0x0,__ALEFT,col-18)
			screen.print(cx+12,cy+19,list[k][2],ui.fit_width(list[k][2],ui.fit(0.95),col-20),list[k][3] or ui.text,0x0,__ALEFT,col-18)
		end

		-- the memories, the battery and what this session has done
		local px, pw, low = 330, 610, far(5,260)
		local cells = {}
		for i=1, math.min(#state.disks,3) do cells[i] = { t = state.disks[i].name, v = state.disks[i].free, part = state.disks[i].part, bad = state.disks[i].part > 0.95 } end
		local b = state.battery
		if b.percent then cells[#cells+1] = { t = T("RT_CARE_BATTERY"), v = b.percent.." %"..(b.charging and " +" or ""), part = b.percent/100, bad = b.percent <= 15 } end
		if #cells < 4 then cells[#cells+1] = { t = T("RT_QP_CHANGES"), v = tostring(state.changes) } end
		local cw = math.floor((pw-(#cells-1)*8)/math.max(1,#cells))
		for i=1, #cells do
			local c, x, y = cells[i], px+(i-1)*(cw+8), 286+low
			draw.fillrect(x,y,cw,54,color.new(4,8,18,225))
			draw.fillrect(x,y,cw,2,c.bad and ui.red or ui.cyan:a(150))
			screen.print(x+10,y+6,c.t,ui.fit_width(c.t,ui.fit(0.68),cw-16),ui.dim,0x0,__ALEFT,cw-14)
			screen.print(x+10,y+22,c.v,ui.fit_width(c.v,ui.fit(0.85),cw-16),c.bad and ui.red or ui.text,0x0,__ALEFT,cw-14)
			if c.part then
				draw.fillrect(x+10,y+45,cw-20,4,ui.line)
				draw.fillrect(x+10,y+45,math.floor((cw-20)*math.min(1,c.part)),4,c.bad and ui.red or ui.cyan)
			end
		end
		draw.fillrect(px,348+low,pw,110,color.new(4,8,18,225))
		status_panel(state.stats,px,348+low,pw,110)
		corners(px,348+low,pw,110,ui.cyan,14)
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
