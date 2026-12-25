--[[
	AutoPlugin Rt:3rd - start: the first AutoPlugin screen, as the LiveArea and the system have just shown it.
	Its word stays where it is, to the pixel; the rest breaks up around it and the new screen opens from there.
	Any button skips it. Uses nothing of the app, so it can run before everything else.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

local DIR = "imgs/intro/"
local P = {}
for _, n in ipairs({ "old", "new", "word", "word_a", "word_b", "frame", "symbol", "rt", "rt_a", "rt_b", "factory", "credits" }) do
	P[n] = image.load(DIR..n..".png")
	if not P[n] then return end
end
-- x, y, w, h of each piece on the screen
local WORD, SYMBOL, RT, FACTORY, CREDITS = { 256, 216, 464, 100 }, { 407, 38, 160, 160 }, { 387, 301, 209, 131 }, { 413, 424, 148, 81 }, { 220, 520, 534, 15 }
local MX, MY = 487, 253 -- the middle of the word: everything starts here
local cyan, magenta = color.new(0,255,204), color.new(255,60,200)
local rnd, floor, min, max = math.random, math.floor, math.min, math.max

local function word(shake)
	if shake then
		local s = rnd(2,9)
		P.word_a:blit(WORD[1]-s,WORD[2],0,0,WORD[3],WORD[4],150)
		P.word_b:blit(WORD[1]+s,WORD[2],0,0,WORD[3],WORD[4],150)
	end
	P.word:blit(WORD[1],WORD[2])
end

-- A full screen in strips pushed sideways. The strips are rebuilt every few frames
local function torn(img, power, y0, y1)
	local y = y0 or 0
	y1 = y1 or 544
	while y < y1 do
		local h = min(rnd(6,60), y1-y)
		local dx = rnd() < 0.2+power*0.6 and floor((rnd()-0.5)*420*power) or 0
		img:blit(dx,y,0,y,960,h,255)
		if dx > 0 then img:blit(dx-960,y,0,y,960,h,255) elseif dx < 0 then img:blit(dx+960,y,0,y,960,h,255) end
		y = y+h
	end
end

local function noise(power)
	for _=1, floor(16*power) do draw.fillrect(rnd(0,900),rnd(0,540),rnd(20,320),rnd(1,4),(rnd() < 0.5 and cyan or magenta):a(rnd(40,180))) end
end

-- One piece comes in: first in slices beside its place, then whole. t: 0..1
local function born(img, r, t, a, b)
	if t <= 0 then return end
	if t >= 1 then img:blit(r[1],r[2]) return end
	local y = 0
	while y < r[4] do
		local h = min(rnd(4,18), r[4]-y)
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

-- The new screen opens from the word: every strip has its own width, the ones near the word go first
local STRIP = 8
local lead = {}
for i=0, 67 do lead[i] = rnd()*0.22 end
local function opened(t)
	for i=0, 67 do
		local y = i*STRIP
		local far = math.abs(y+STRIP/2-MY)/300
		local k = (t*1.75-far*0.75-lead[i])
		if k > 0 then
			local half = max(4, min(490, floor(490*k*k*1.6)+rnd(0,26)))
			local x = max(0, MX-half)
			local w = min(960, MX+half)-x
			P.new:blit(x,y,x,y,w,STRIP,255)
			if half < 480 then
				draw.fillrect(x,y,rnd(2,14),STRIP-rnd(0,5),rnd() < 0.6 and cyan or magenta)
				draw.fillrect(min(958,x+w-2),y,rnd(2,14),STRIP-rnd(0,5),rnd() < 0.6 and cyan or magenta)
			end
		end
	end
end

local STILL, SHAKE, OPEN, HOLD = 46, 96, 176, 340
local function part(f, from, long) return (f-from)/long end

buttons.read()
for f=1, HOLD do
	if f <= STILL then
		P.old:blit(0,0)
		word()
	elseif f <= SHAKE then
		-- the glitch: it lets go and grabs again
		local p = part(f,STILL,SHAKE-STILL)
		local kick = f % 15 < 9 and 0.25+0.75*p or 0.05
		torn(P.old,kick*0.8)
		noise(kick)
		word(f % 15 < 9)
	elseif f <= OPEN then
		local p = part(f,SHAKE,OPEN-SHAKE)
		torn(P.old,0.5-0.3*p)
		opened(p)
		noise(0.8-0.6*p)
		word(rnd() < 0.5-0.4*p)
	else
		P.new:blit(0,0)
		local late = f == OPEN+92 or f == OPEN+93 or f == OPEN+126
		born(P.symbol,SYMBOL,part(f,OPEN+4,22))
		born(P.rt,RT,late and 0.8 or part(f,OPEN+20,26),P.rt_a,P.rt_b)
		born(P.factory,FACTORY,part(f,OPEN+46,20))
		local fr = part(f,OPEN+62,16)
		if fr > 0 and (fr >= 1 or f % 4 < 2) then P.frame:blit(0,0) end
		if f > OPEN+74 then P.credits:blit(CREDITS[1],CREDITS[2]) end
		if f < OPEN+66 or late then noise(0.18) end
		word(late or (f < OPEN+50 and f % 13 == 0))
	end
	screen.flip()
	buttons.read()
	if buttons.accept or buttons.cancel or buttons.start or buttons.cross or buttons.circle then break end
end
-- the last picture, whole, whatever moment it was skipped at
P.new:blit(0,0)
P.symbol:blit(SYMBOL[1],SYMBOL[2])
P.rt:blit(RT[1],RT[2])
P.factory:blit(FACTORY[1],FACTORY[2])
P.frame:blit(0,0)
P.credits:blit(CREDITS[1],CREDITS[2])
word()
screen.flip()
