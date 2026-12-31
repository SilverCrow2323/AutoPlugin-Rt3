--[[
	AutoPlugin Rt - what moves behind one page only: a power that grows. Flames that rise from the floor, lines of light that
	leave the horizon, rings that grow, and now and then a lightning. Only plates and lines; as much as the quality of
	the effects of the home page says, nothing when they are off.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

powerfx = {}
local sin, cos, floor, rnd, max, min = math.sin, math.cos, math.floor, math.random, math.max, math.min
local step, sparks, rays, bolt, wait = 0, nil, nil, nil, 60
local GOLD, FIRE, SKY, WHITE = color.new(255,214,64), color.new(255,110,20), color.new(130,190,255), color.new(255,255,255)
local MIDX, MIDY, FLOOR = 705, 500, 506	-- where the light of the picture behind comes from, and where the keys begin

-- The colour of the power, RRGGBB: nil is the usual fire
local usual_gold, usual_fire, worn = GOLD, FIRE, nil
function powerfx.aura(hex)
	if hex == worn then return end
	worn, sparks = hex, nil
	GOLD, FIRE = usual_gold, usual_fire
	if not hex then return end
	local r, g, b = hex:match("^(%x%x)(%x%x)(%x%x)$")
	r, g, b = tonumber(r,16), tonumber(g,16), tonumber(b,16)
	FIRE, GOLD = color.new(r,g,b), color.new(floor(r+(255-r)*0.45),floor(g+(255-g)*0.45),floor(b+(255-b)*0.45))
end

local function born(s, low)
	s.x, s.y, s.v, s.s, s.p, s.tint = rnd(0,959), low and rnd(120,500) or 508, rnd(20,60)/10, rnd(1,3), rnd(0,628)/100, rnd(1,4) == 1 and SKY or rnd(1,2) == 1 and FIRE or GOLD
	return s
end
local function far(r)
	r.a, r.d, r.v, r.l = 3.1416+rnd(0,3141)/1000, rnd(60,900), rnd(6,16), rnd(50,160)
	return r
end
-- A broken line from the top to the floor, that lasts a few frames
local function strike()
	local out, x, y = { t = 10 }, rnd(120,840), 0
	while y < 500 do
		local nx, ny = x+rnd(-60,60), y+rnd(30,70)
		out[#out+1] = { x, y, nx, ny }
		if rnd(1,4) == 1 then out[#out+1] = { nx, ny, nx+rnd(-90,90), ny+rnd(20,60) } end
		x, y = nx, ny
	end
	return out
end

function powerfx.draw()
	local q = homefx.level
	if q == 0 or ui.still or not ui.anim then return end
	step += 1
	if not sparks or sparks.q != q then
		sparks, rays = { q = q }, {}
		for i=1, q*18 do sparks[i] = born({},true) end
		for i=1, q*10 do rays[i] = far({}) end
	end
	-- the light of the middle, that beats
	local beat = 0.6+0.4*sin(step/13)
	for k=1, 3+q do
		local w, h = 60+k*60, 20+k*26
		draw.fillrect(MIDX-w,FLOOR-h,w*2,h,FIRE:a(floor((14-k)*beat)))
	end
	-- the lines of speed
	for i=1, #rays do
		local r = rays[i]
		r.d = r.d+r.v*(0.6+r.d/500)
		if r.d > 900 then far(r) r.d = 60 end
		local c, s = cos(r.a), sin(r.a)
		local e = r.d+r.l
		draw.line(MIDX+c*r.d,MIDY+s*r.d,MIDX+c*e,MIDY+s*e,(i % 3 == 0 and SKY or GOLD):a(floor(min(1,r.d/200)*max(0,1-r.d/900)*150)))
	end
	-- the rings
	for k=1, q do
		local t = (step+k*47) % 141/141
		local n, w, h = 14+q*6, 820*t, 520*t
		local ox, oy = MIDX-w, MIDY
		for i=1, n do
			local a = 3.1416+i*3.1416/n
			local x, y = MIDX+cos(a)*w, MIDY+sin(a)*h
			draw.line(ox,oy,x,y,GOLD:a(floor(130*(1-t))))
			ox, oy = x, y
		end
	end
	-- the flames: tongues along the floor, each with its own breath
	local wide = q == 3 and 8 or q == 2 and 12 or 24
	for x=0, 959, wide do
		local h = 26+34*math.abs(sin(x*0.021+step/9))+24*math.abs(sin(x*0.047-step/6))
		draw.gradrect(x,FLOOR-h,wide,h,FIRE:a(0),FIRE:a(0),FIRE:a(120),FIRE:a(120))
		draw.gradrect(x,FLOOR-h*0.55,wide,h*0.55,GOLD:a(0),GOLD:a(0),GOLD:a(150),GOLD:a(150))
	end
	-- the sparks that rise, faster the higher they are
	for i=1, #sparks do
		local s = sparks[i]
		s.y = s.y-s.v*(1+(FLOOR-s.y)/420)
		if s.y < 40 then born(s) end
		local a = floor(230*min(1,max(0,(s.y-40)/260)))
		local x = s.x+sin(step/12+s.p)*8
		draw.fillrect(x,s.y,s.s,s.s*2.4,s.tint:a(a))
		if q > 1 then draw.fillrect(x+s.s/2-0.5,s.y+s.s*2.4,1,s.v*4,s.tint:a(floor(a/3))) end
	end
	-- a lightning, not too often
	wait = wait-1
	if wait <= 0 and q > 1 then bolt, wait = strike(), rnd(110,260) end
	if bolt then
		local a = bolt.t*22
		if bolt.t == 10 then draw.fillrect(0,0,960,544,SKY:a(26)) end
		for i=1, #bolt do
			local b = bolt[i]
			draw.line(b[1]-1,b[2],b[3]-1,b[4],SKY:a(a))
			draw.line(b[1]+1,b[2],b[3]+1,b[4],SKY:a(a))
			draw.line(b[1],b[2],b[3],b[4],WHITE:a(a))
		end
		bolt.t = bolt.t-1
		if bolt.t <= 0 then bolt = nil end
	end
end
