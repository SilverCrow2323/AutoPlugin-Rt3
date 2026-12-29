--[[
	AutoPlugin Rt:3 - start: the first AutoPlugin screen, as the LiveArea and the system have just shown it.
	Its word stays where it is, to the pixel. The picture around it gives way in points scattered on the screen, each at
	its own moment; they grow until they meet, and the new screen is there.
	Any button skips it. Uses nothing of the app, so it can run before everything else.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

local DIR = "imgs/intro/"
local P = {}
for _, n in ipairs({ "old", "new", "word", "word_a", "word_b", "frame", "symbol", "rt", "rt_a", "rt_b", "factory", "factory_a", "factory_b", "credits" }) do
	P[n] = image.load(DIR..n..".png")
	if not P[n] then return end
end
-- x, y, w, h of each piece on the screen: scripts/intro_art.py puts the last picture together from these
local AT = {
	word = { 256, 216, 464, 100 },
	symbol = { 403, 38, 168, 168 },
	rt = { 411, 312, 163, 131 },
	factory = { 343, 456, 288, 37 },
	credits = { 220, 520, 534, 15 },
}
local cyan, magenta = color.new(0,255,204), color.new(255,60,200)
local rnd, floor, min, max, abs = math.random, math.floor, math.min, math.max, math.abs

local function word(shake)
	local w = AT.word
	if shake then
		local s = rnd(2,9)
		P.word_a:blit(w[1]-s,w[2],0,0,w[3],w[4],150)
		P.word_b:blit(w[1]+s,w[2],0,0,w[3],w[4],150)
	end
	P.word:blit(w[1],w[2])
end

-- Where it starts: eight points far from each other, one for each part of the screen, never twice the same.
-- wait: how much later than the first each one begins, 0..1
local SEEDS = {}
do
	local order = { 6, 1, 8, 3, 2, 7, 4, 5 }
	for i=1, 8 do
		local cx, cy = ((i-1)%4)*240+120, i > 4 and 408 or 136
		SEEDS[i] = { x = cx+rnd(-85,85), y = cy+rnd(-95,95), wait = (order[i]-1)/8*0.55+rnd()*0.06 }
	end
end

-- The screen in small cells: each one changes when the nearest point reaches it, a little sooner or later than its neighbours
local CW, CH, COLS, ROWS = 32, 16, 30, 34
local when = {}
for r=0, ROWS-1 do
	when[r] = {}
	-- a whole row leans one way: the edges come out as torn strips, not as circles
	local lean = rnd()*0.10
	for c=0, COLS-1 do
		local best = 9
		for i=1, 8 do
			local s = SEEDS[i]
			local dx, dy = abs(c*CW+CW/2-s.x), abs(r*CH+CH/2-s.y)
			best = min(best,s.wait*0.6+(dx*0.55+dy*1.25)/520)
		end
		when[r][c] = best+lean+rnd()*0.05
	end
end
local last = 0
for r=0, ROWS-1 do for c=0, COLS-1 do last = max(last,when[r][c]) end end

-- What the new screen has taken at t, 0..1. The cells of a row that are together are drawn at once
local function opened(t)
	local now = t*(last+0.02)
	for r=0, ROWS-1 do
		local c = 0
		while c < COLS do
			if when[r][c] <= now then
				local from = c
				while c < COLS and when[r][c] <= now do c = c+1 end
				local x, y, w = from*CW, r*CH, (c-from)*CW
				P.new:blit(x,y,x,y,w,CH,255)
				-- the edges burn
				if from > 0 and rnd() < 0.75 then draw.fillrect(x-rnd(0,14),y+rnd(0,6),rnd(4,22),rnd(2,10),rnd() < 0.6 and cyan or magenta) end
				if c < COLS and rnd() < 0.75 then draw.fillrect(x+w-rnd(4,14),y+rnd(0,6),rnd(4,22),rnd(2,10),rnd() < 0.6 and cyan or magenta) end
			else c = c+1 end
		end
	end
end

-- Around a point the old picture is out of place, in small slices. power: 0..1, how far and how much
local function broken(s, power)
	for _=1, 3+floor(9*power) do
		local w, h = rnd(30,60+floor(190*power)), rnd(3,8+floor(16*power))
		local x = floor(max(0,min(960-w,s.x-w/2+(rnd()-0.5)*190*power)))
		local y = floor(max(0,min(544-h,s.y+(rnd()-0.5)*(40+170*power))))
		local dx = rnd(-10,10)+floor((rnd()-0.5)*110*power)
		P.old:blit(max(0,min(960-w,x+dx)),y,x,min(543-h,y+rnd(0,3)),w,h,255)
		if rnd() < 0.55 then draw.fillrect(x,y,rnd(8,w),rnd(1,3),(rnd() < 0.5 and cyan or magenta):a(rnd(90,210))) end
	end
end

local function noise(power)
	for _=1, floor(12*power) do draw.fillrect(rnd(0,900),rnd(0,540),rnd(20,220),rnd(1,3),(rnd() < 0.5 and cyan or magenta):a(rnd(40,160))) end
end

-- One piece comes in: first in slices beside its place, then whole. t: 0..1
local function born(name, t)
	if t <= 0 then return end
	local img, r, a, b = P[name], AT[name], P[name.."_a"], P[name.."_b"]
	if t >= 1 then img:blit(r[1],r[2]) return end
	local y = 0
	while y < r[4] do
		local h = min(rnd(3,max(4,floor(r[4]/8))), r[4]-y)
		if rnd() < 0.25+t then
			local dx = floor((rnd()-0.5)*260*(1-t))
			if a and rnd() < 0.7 then
				a:blit(r[1]+dx-rnd(2,10),r[2]+y,0,y,r[3],h,120)
				b:blit(r[1]+dx+rnd(2,10),r[2]+y,0,y,r[3],h,120)
			end
			img:blit(r[1]+dx,r[2]+y,0,y,r[3],h,255)
		end
		y = y+h
	end
end

local STILL, SHAKE, OPEN, HOLD = 40, 104, 184, 340
local function part(f, from, long) return (f-from)/long end

buttons.read()
for f=1, HOLD do
	if f <= STILL then
		P.old:blit(0,0)
		word()
	elseif f <= SHAKE then
		-- the points wake up one after the other, let go and grab again
		local p = part(f,STILL,SHAKE-STILL)
		P.old:blit(0,0)
		for i=1, 8 do
			local s = SEEDS[i]
			local mine = (p-s.wait)/(1-s.wait)
			if mine > 0 and (f+i*5) % 14 < 9 then broken(s,mine) end
		end
		word(p > 0.35 and f % 15 < 4)
	elseif f <= OPEN then
		local p = part(f,SHAKE,OPEN-SHAKE)
		P.old:blit(0,0)
		for i=1, 8 do if rnd() < 0.8-0.6*p then broken(SEEDS[i],1) end end
		opened(p)
		noise(0.7-0.5*p)
		word(rnd() < 0.4-0.3*p)
	else
		P.new:blit(0,0)
		local late = f == OPEN+92 or f == OPEN+93 or f == OPEN+126
		born("symbol",part(f,OPEN+4,22))
		born("rt",late and 0.8 or part(f,OPEN+20,26))
		born("factory",part(f,OPEN+44,24))
		local fr = part(f,OPEN+64,16)
		if fr > 0 and (fr >= 1 or f % 4 < 2) then P.frame:blit(0,0) end
		if f > OPEN+76 then P.credits:blit(AT.credits[1],AT.credits[2]) end
		if f < OPEN+66 or late then noise(0.18) end
		word(late or (f < OPEN+50 and f % 13 == 0))
	end
	screen.flip()
	buttons.read()
	if buttons.accept or buttons.cancel or buttons.start or buttons.cross or buttons.circle then break end
end
-- the last picture, whole, whatever moment it was skipped at
P.new:blit(0,0)
for _, n in ipairs({ "symbol", "rt", "factory", "credits", "word" }) do P[n]:blit(AT[n][1],AT[n][2]) end
P.frame:blit(0,0)
screen.flip()
