--[[
	AutoPlugin Rt:3rd - start: the first AutoPlugin screen breaks up, goes dark and the new logo comes out of it.
	Any button skips it. Uses nothing of the app, so it can run before everything else.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

local old, new = image.load("imgs/intro/old.png"), image.load("imgs/intro/new.png")
if not old or not new then return end
local ghosts = {
	[old] = { image.load("imgs/intro/old_a.png"), image.load("imgs/intro/old_b.png") },
	[new] = { image.load("imgs/intro/new_a.png"), image.load("imgs/intro/new_b.png") },
}
local cyan, magenta = color.new(0,255,204), color.new(255,60,200)
local rnd = math.random

-- The picture in horizontal strips, each pushed sideways; power 0..1
local function torn(img, power)
	local y = 0
	while y < 544 do
		local h = math.min(rnd(6,70), 544-y)
		local dx = 0
		if rnd() < 0.25 + power*0.6 then dx = math.floor((rnd()-0.5)*460*power*(0.3+0.7*power)) end
		img:blit(dx,y,0,y,960,h,255)
		-- the strip leaves a hole on one side: fill it with the other end
		if dx > 0 then img:blit(dx-960,y,0,y,960,h,255) elseif dx < 0 then img:blit(dx+960,y,0,y,960,h,255) end
		local g = ghosts[img]
		if g[1] and g[2] and rnd() < power then
			local s = rnd(3,8+math.floor(26*power))
			g[1]:blit(dx-s,y,0,y,960,h,110)
			g[2]:blit(dx+s,y,0,y,960,h,110)
		end
		y = y + h
	end
end

local function noise(power)
	for _=1, math.floor(18*power) do
		local tint = rnd() < 0.5 and cyan or magenta
		draw.fillrect(rnd(0,900),rnd(0,540),rnd(20,340),rnd(1,5),tint:a(rnd(40,190)))
	end
	for _=1, math.floor(5*power) do draw.fillrect(0,rnd(0,520),960,rnd(4,26),color.black:a(rnd(60,170))) end
end

local function dark(a) if a > 0 then draw.fillrect(0,0,960,544,color.black:a(math.min(255,math.floor(a)))) end end

-- frame numbers of each part
local STILL, BREAK, BLACK, BORN, HOLD = 55, 145, 172, 222, 330
buttons.read()
for f=1, HOLD do
	if f <= STILL then
		old:blit(0,0)
		-- two short warnings before it breaks
		if (f > 30 and f < 34) or (f > 46 and f < 51) then torn(old,0.35) noise(0.3) end
	elseif f <= BREAK then
		local p = (f-STILL)/(BREAK-STILL)
		-- not a steady rise: it lets go and grabs again
		local kick = (f % 17 < 11) and p or p*0.25
		torn(old, 0.15+0.85*kick)
		noise(kick)
		dark(225*p*p)
		if p > 0.72 and rnd() < 0.3 then
			local y = rnd(60,400)
			new:blit(rnd(-30,30),y,0,y,960,rnd(20,90),220)
		end
	elseif f <= BLACK then
		draw.fillrect(0,0,960,544,color.black)
		noise(0.8-0.6*(f-BREAK)/(BLACK-BREAK))
		if f % 6 < 2 then
			local y = rnd(140,340)
			new:blit(rnd(-60,60),y,0,y,960,rnd(10,60),200)
		end
	elseif f <= BORN then
		local p = 1-(f-BLACK)/(BORN-BLACK)
		torn(new, p*(f % 9 < 6 and 1 or 0.2))
		noise(p*0.9)
		dark(120*p)
	else
		new:blit(0,0)
		if f == BORN+34 or f == BORN+35 or f == BORN+71 then torn(new,0.3) noise(0.2) end
	end
	screen.flip()
	buttons.read()
	if buttons.accept or buttons.cancel or buttons.start or buttons.cross or buttons.circle then break end
end
new:blit(0,0)
screen.flip()
