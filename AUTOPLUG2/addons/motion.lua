--[[
	AutoPlugin Rt - what moves behind the pages: small pictures drawn a few dozen times, nothing to calculate.
	The wave picture and the idea of it: DevDavis (Davis Nuñez), from a library of Nekerafa.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

motion = { kinds = { "off", "dots", "stars", "puzzle", "scan", "wave" }, kind = "dots" }

local pics, bits, step, done = {}, nil, 0, false

local function pic(name)
	if pics[name] == nil then
		local own = "imgs/themes/"..ui.theme.."/"..name..".png"
		pics[name] = image.load(files.exists(own) and own or "imgs/"..name..".png") or false
		-- the old wave turned its picture over again at every frame
		if name == "wave" and pics[name] then pics[name]:flipv() end
	end
	return pics[name]
end

-- n bits spread over the screen, each with its own speed (0.5 to 1.5) and light
local function spread(n)
	if not bits then
		bits = {}
		for i=1, n do bits[i] = { x = math.random(0,959), y = math.random(0,543), v = math.random(50,150)/100, a = math.random(40,130), p = math.random(0,199) } end
	end
	return bits
end

local kinds = {}
-- specks of light that go up slowly
function kinds.dots()
	local img, list = pic("dot"), spread(22)
	for i=1, img and #list or 0 do
		local b = list[i]
		b.y = b.y-b.v*0.6
		if b.y < -14 then b.y, b.x = 544, math.random(0,959) end
		img:blit(b.x,b.y,b.a)
	end
end
-- they stay where they are, only brighter and dimmer
function kinds.stars()
	local img, list = pic("dot"), spread(30)
	for i=1, img and #list or 0 do
		local b = list[i]
		local t = (step*b.v+b.p) % 200
		img:blit(b.x,b.y,math.floor(20+1.3*(t < 100 and t or 200-t)))
	end
end
-- a few pieces of the puzzle, hardly there
function kinds.puzzle()
	local img, list = pic("puzzle"), spread(5)
	for i=1, img and #list or 0 do
		local b = list[i]
		b.x, b.y = b.x+b.v*0.35, b.y-b.v*0.2
		if b.x > 960 then b.x = -92 end
		if b.y < -92 then b.y = 544 end
		img:blit(b.x,b.y,34)
	end
end
-- a line of light that comes down, with its trail
function kinds.scan()
	local y = (step*1.2) % 700 - 80
	for i=0, 4 do draw.fillrect(0,y-i*12,960,12,ui.cyan:a(26-i*5)) end
	draw.fillrect(0,y+12,960,1,ui.cyan:a(70))
end
function kinds.wave()
	local img = pic("wave")
	if not img then return end
	local x = math.floor(step*0.7) % 960
	img:blit(x,0,0,0,960-x,544,90)
	if x > 0 then img:blit(0,0,960-x,0,x,544,90) end
end

local flakes = nil
local function snowing()
	if not flakes then
		flakes = {}
		for i=1, 30 do flakes[i] = { x = math.random(0,959), y = math.random(0,543), k = i%3+1, p = math.random(0,199) } end
	end
	for i=1, #flakes do
		local f = flakes[i]
		local t = (step+f.p) % 200
		f.x, f.y = f.x+(t < 100 and 0.25 or -0.25)*f.k, f.y+0.5+f.k*0.45
		if f.y > 544 then f.y, f.x = -12, math.random(0,959) end
		local img = pic("snow"..f.k)
		if img then img:blit(f.x,f.y,90+f.k*45) end
	end
end

-- Another look: the pictures are read again
function motion.reset() pics, bits = {}, nil end
function motion.set(kind)
	motion.kind = kinds[kind] and kind or "off"
	bits = nil
end
-- Once for each frame, whoever asks. The snow takes the place of the rest
function motion.draw()
	if done or ui.still then return end
	done = true
	step += 1
	if snow then snowing() elseif kinds[motion.kind] then kinds[motion.kind]() end
end
function motion.next_frame() done = false end
