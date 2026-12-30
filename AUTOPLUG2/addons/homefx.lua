--[[
	AutoPlugin Rt - what is alive behind the six places: each way of showing the home page has an effect of its own.
	Only plates and points, counted by the quality chosen in the settings: 0 off, 1 low, 2 medium, 3 high.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

homefx = { levels = { 0, 1, 2, 3 }, level = 2 }

local COUNT = { 10, 22, 44 }
local bits, whose, step, last, push = nil, nil, 0, nil, 0
local sin, cos, floor, rnd = math.sin, math.cos, math.floor, math.random

-- n bits with a place, a speed (0.4 to 1.4) and a colour: made once for each home and quality
local function make(id)
	local n = COUNT[homefx.level]
	bits, whose = {}, id..homefx.level
	for i=1, n do bits[i] = { x = rnd(0,959), y = rnd(80,500), v = rnd(40,140)/100, p = rnd(0,628)/100, s = rnd(2,4), hot = i % 4 == 0 } end
end
local function tint(b, a) return (b.hot and ui.magenta or ui.cyan):a(floor(a)) end
local function high() return homefx.level == 3 end

local function abs_wave(t, i) return math.abs(sin(t/23+i*0.55)*0.6+sin(t/11+i*1.3)*0.4) end

local kinds = {}
-- the current that runs between the squares
local ACROSS, DOWN = { 74, 210, 344, 466 }, { 13, 325, 635, 946 }
function kinds.tiles()
	for i=1, #bits do
		local b = bits[i]
		b.lane = b.lane or rnd(1,4)
		local flat = i % 3 != 0
		local long, way = flat and 960 or 420, i % 2 == 0 and 1 or -1
		b.at = ((b.at or rnd(0,long))+b.v*4*way) % long
		for k=0, high() and 7 or 4 do
			local at = b.at-k*7*way
			if at >= 0 and at < long then
				if flat then draw.fillrect(at,ACROSS[b.lane],7,2,tint(b,210-k*28)) else draw.fillrect(DOWN[b.lane],78+at,2,7,tint(b,210-k*28)) end
			end
		end
		-- now and then one turns into another street
		if rnd(1,160) == 1 then b.lane = rnd(1,4) end
	end
end
-- two columns of bars that rise and fall, at the sides of the names
function kinds.classic()
	local n = homefx.level == 1 and 8 or homefx.level == 2 and 14 or 20
	local w = floor(180/n)
	for i=1, n do
		local h = 30+abs_wave(step,i)*130
		local c = i % 4 == 0 and ui.magenta or ui.cyan
		for side=0, 1 do
			local x = side == 0 and (i-1)*w+10 or 950-i*w
			draw.fillrect(x,462-h,w-3,h,c:a(34))
			draw.fillrect(x,462-h,w-3,3,c:a(190))
			if high() then draw.fillrect(x,454-h-abs_wave(step+9,i)*16,w-3,2,c:a(90)) end
		end
	end
end
-- sheets that come up and get lost, like the pages of a file
function kinds.card()
	for i=1, #bits do
		local b = bits[i]
		b.y, b.x = b.y-b.v*0.8, b.x+sin(step/50+b.p)*0.5
		if b.y < 50 then b.y, b.x = 510, rnd(0,959) end
		local a = math.min(1,(510-b.y)/90,(b.y-50)/90)
		local w = 10+b.s*7
		draw.rect(b.x,b.y,w,w*1.3,tint(b,130*a))
		if homefx.level > 1 then for k=1, 3 do draw.fillrect(b.x+4,b.y+k*w*0.3,w-8,1,tint(b,90*a)) end end
	end
end
-- the speed at the sides of the strip: faster when it turns
function kinds.strip()
	push = push*0.9
	for i=1, #bits do
		local b = bits[i]
		local d = b.x-480
		local way = d < 0 and -1 or 1
		b.x = b.x+way*(b.v*1.5+math.abs(d)/160)+push*b.v*7
		if b.x < -60 or b.x > 1020 then b.x, b.y = 480+rnd(-60,60), rnd(74,330) end
		local far = math.min(1,math.abs(b.x-480)/300)
		draw.fillrect(b.x,b.y,8+far*46+math.abs(push)*30,b.s > 3 and 2 or 1,tint(b,30+far*170))
	end
end
-- the trace of an instrument, and a line that reads it
function kinds.dash()
	local gap = homefx.level == 1 and 14 or homefx.level == 2 and 8 or 5
	local at = step*5 % 1100
	for x=100, 950, gap do
		local beat = (x+step) % 260
		local y = 284+sin((x+step*2)/38)*6+(beat < 24 and sin(beat/24*6.283)*34 or 0)
		local age = (at-x) % 1100
		draw.fillrect(x,y,3,3,ui.cyan:a(math.max(40,230-age/4)))
		if high() then draw.fillrect(x,284+cos((x-step*3)/52)*12,2,2,ui.magenta:a(110)) end
	end
	draw.fillrect(at,76,2,388,ui.cyan:a(90))
	if homefx.level > 1 then for k=1, 6 do draw.fillrect(at-k*6,76,6,388,ui.cyan:a(26-k*4)) end end
end
-- a net without an end: its rings come out of the dark and pass by, and data runs along the threads
local net = nil
local TOP, LOW = 74, 504	-- not under the header nor on the keys
local function thread_line(x1, y1, x2, y2, tint)
	if y1 > y2 then x1, y1, x2, y2 = x2, y2, x1, y1 end
	if y2 < TOP or y1 > LOW then return end
	local k = (x2-x1)/math.max(0.001,y2-y1)
	if y1 < TOP then x1, y1 = x1+(TOP-y1)*k, TOP end
	if y2 > LOW then x2, y2 = x2-(y2-LOW)*k, LOW end
	draw.line(x1,y1,x2,y2,tint)
end
local function knot(x, y, s, tint) if y > TOP and y < LOW-s then draw.fillrect(x,y,s,s,tint) end end
function kinds.orbit()
	local rings, spokes = 4+homefx.level*2, 8+homefx.level*2
	if not net or net.rings != rings then
		net = { rings = rings }
		for r=1, rings do net[r] = { z = r/rings } end
	end
	for r=1, rings do
		local ring = net[r]
		if not ring.r then
			ring.r = {}
			for i=1, spokes do ring.r[i] = 0.88+rnd(0,24)/100 end
		end
		ring.z = ring.z-0.0035
		if ring.z <= 0.06 then ring.z, ring.r = ring.z+1, nil end
	end
	table.sort(net,function (a, b) return a.z > b.z end)
	-- the way ahead bends a little
	local bx, by = sin(step/170)*110, cos(step/130)*50
	local turn = step/900
	local before = nil
	for r=1, rings do
		local ring, now = net[r], {}
		if ring.r then
			local size = 62/ring.z
			local light = floor(math.min(1,(1-ring.z)*2.2)*math.min(1,(ring.z-0.04)*9)*120)
			local thread, cross = ui.cyan:a(light), ui.magenta:a(floor(light*0.55))
			for i=1, spokes do
				local a = turn+i*6.2832/spokes
				now[i] = { 480+bx*ring.z+cos(a)*size*ring.r[i]*1.7, 250+by*ring.z+sin(a)*size*ring.r[i] }
			end
			for i=1, spokes do
				local p, q = now[i], now[i % spokes+1]
				thread_line(p[1],p[2],q[1],q[2],thread)
				knot(p[1]-1,p[2]-1,3,ui.cyan:a(math.min(255,light*2)))
				if before then
					local o = before[i]
					thread_line(o[1],o[2],p[1],p[2],cross)
					-- a packet on one thread out of three
					if (i+r) % 3 == 0 then
						local t = (step*0.02+i*0.37) % 1
						knot(o[1]+(p[1]-o[1])*t-1,o[2]+(p[2]-o[2])*t-1,4,ui.text:a(math.min(255,light*2)))
					end
				end
			end
			before = now
		end
	end
	-- far lights that do not move with it
	for i=1, #bits do
		local b = bits[i]
		draw.fillrect(b.x,b.y,2,2,tint(b,70+60*sin(step/18+b.p)))
	end
end
-- streams of data along the lean of the great orbit, near ones fast and far ones slow, and signs that change in the dark
local COS, SIN = cos(0.70), -sin(0.70)
local HEX = "0123456789ABCDEF"
function kinds.nexus()
	for i=1, #bits do
		local b = bits[i]
		if not b.lane then b.lane, b.at, b.len = rnd(-300,760), rnd(0,1500), rnd(20,90) end
		b.at = (b.at+b.v*(b.s > 3 and 7 or 3)) % 1500
		local x, y = -200+b.at*COS-b.lane*SIN*0.9, 700+b.at*SIN+b.lane*COS*0.9-300
		local x2, y2 = x-b.len*COS, y-b.len*SIN
		thread_line(x2,y2,x,y,tint(b,b.s > 3 and 110 or 55))
		knot(x-1,y-1,b.s > 3 and 4 or 3,b.hot and ui.magenta or ui.text:a(190))
		if homefx.level > 1 and i % 3 == 0 then
			local gx, gy = 20+(i*97) % 920, 84+(i*61) % 370
			local n = (floor(step/(9+i % 5))+i*5) % 16+1
			screen.print(gx,gy,HEX:sub(n,n)..HEX:sub(17-n,17-n),0.6,ui.cyan:a(floor(46+34*sin(step/30+i))),0x0,__ALEFT)
		end
	end
	-- the grid far behind: a few long lines that lean with it, and move slowly across
	for k=0, 2+homefx.level*3 do
		local at = (k*140+step*0.35) % 1540-300
		thread_line(at,LOW,at+430/math.tan(0.70),TOP,ui.cyan:a(20))
	end
end
-- letters that fall, as on the old screens
local SIGNS = "0123456789ABCDEF<>/*#$"
function kinds.term()
	local n = homefx.level == 1 and 12 or homefx.level == 2 and 24 or 40
	for i=1, math.min(n,#bits) do
		local b = bits[i]
		b.x = floor((i-0.5)*960/n)
		b.y = b.y+b.v*3
		if b.y > 520 then b.y = 40-rnd(0,120) end
		for k=0, high() and 5 or 3 do
			local y = floor((b.y-k*17)/17)*17
			if y > 66 and y < 490 then
				local at = (floor(y/17)*7+i*3+(k == 0 and floor(step/5) or 0)) % #SIGNS+1
				screen.print(b.x,y,SIGNS:sub(at,at),0.6,k == 0 and ui.text:a(255) or ui.cyan:a(210-k*32),0x0,__ACENTER)
			end
		end
	end
end
-- sparks that rise from the open plate
function kinds.slats(x, w)
	for i=1, #bits do
		local b = bits[i]
		b.life = (b.life or rnd(0,99))+b.v*1.1
		if b.life > 100 or not b.from then b.life, b.from = 0, (x or 20)+rnd(0,w or 330) end
		local t = b.life/100
		draw.fillrect(b.from+sin(step/14+b.p)*16*t,344-t*(high() and 290 or 250),b.s,b.s+2,tint(b,230*(1-t)))
	end
	-- its light on the floor
	for k=1, homefx.level*2 do draw.fillrect((x or 20)-k*9,342,(w or 330)+k*18,2,ui.cyan:a(70-k*10)) end
end

function homefx.set(n) homefx.level = homefx.levels[(tonumber(n) or 2)+1] or 2 bits = nil end
-- The sparks go in front of the plate they come from, the others are behind the places
homefx.front = { slats = true }
-- Once for each frame of the home page. x, w: where the chosen one is
function homefx.draw(id, sel, x, w)
	if homefx.level == 0 or ui.still or not ui.anim or not kinds[id] then return end
	if whose != id..homefx.level or not bits then make(id) end
	step += 1
	if last and sel and last != sel then
		local d = (sel-last+3) % 6-3
		push = d > 0 and -1 or 1
	end
	last = sel
	kinds[id](x,w)
end
