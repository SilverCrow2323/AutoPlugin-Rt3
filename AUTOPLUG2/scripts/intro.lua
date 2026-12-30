--[[
	AutoPlugin Rt:3 - start: six animations, one at each start. All of them end on the same picture, imgs/splash.png.
	config.ini, LOOK: intros = the ones to choose among ("rips,burst"), all when it is not there; introlast = the last one,
	which does not come twice in a row. INTRO_ONLY: the one to show, for the preview in Settings.
	Any button skips it. Uses nothing of the app, so it can run before everything else.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

local INI = "ux0:data/AUTOPLUGRT/config.ini"
local IDS = { "rips", "burst", "term", "puzzle", "tube", "warp" }
local id = INTRO_ONLY
INTRO_ONLY = nil
math.randomseed(os.time())
for _=1, 5 do math.random() end
if not id then
	local want, last, can = ","..ini.read(INI,"LOOK","intros",table.concat(IDS,",")..",")..",", ini.read(INI,"LOOK","introlast",""), {}
	for _, n in ipairs(IDS) do if want:find(","..n..",",1,true) then can[#can+1] = n end end
	if #can == 0 then can = IDS end
	repeat id = can[math.random(1,#can)] until #can == 1 or id != last
	ini.write(INI,"LOOK","introlast",id)
end

local cyan, magenta = color.new(0,255,204), color.new(255,60,200)
local rnd, floor, min, max, abs = math.random, math.floor, math.min, math.max, math.abs
local function part(f, from, long) return (f-from)/long end
-- Shows a frame. True when a button has been pressed
local function shown()
	screen.flip()
	buttons.read()
	return buttons.accept or buttons.cancel or buttons.start or buttons.cross or buttons.circle
end
buttons.read()

---------------------------------------------------------------- the ones that go straight to the last picture
if id != "rips" and id != "burst" then
	local whole = image.load("imgs/splash.png")
	if not whole then return end
	local black = color.new(4,6,14)
	local function dark() draw.fillrect(0,0,960,544,black) end

	-- What the app is about to do, as a terminal would say it; then a line of light goes down and leaves the picture
	local function term()
		local SAY = { "rt3@vita:~$ autoplugin", "reading ur0:tai/config.txt", "looking for lines that fight", "opening the catalogue", "asking what is new", "drawing the home page", "ready." }
		local LINE, all = 19, 0
		for i=1, #SAY do all = all+#SAY[i]+10 end
		local typing = floor(all*0.62)
		for f=1, typing+90 do
			dark()
			local left, y = floor(f/0.62), 74
			for i=1, #SAY do
				if left > 0 then
					local text = SAY[i]:sub(1,left)
					text = (i > 1 and "> " or "")..text
					screen.print(70,y,text,1.4,i == #SAY and magenta or cyan)
					if left > #SAY[i]+4 and i > 1 and i < #SAY then screen.print(820,y,"ok",1.4,color.new(230,240,255)) end
					if left <= #SAY[i]+10 and f % 16 < 9 then draw.fillrect(78+floor(screen.textwidth(text,1.4)),y+3,13,23,cyan) end
				end
				left, y = left-#SAY[i]-10, y+56
			end
			for k=0, 543, 4 do draw.fillrect(0,k,960,1,color.new(0,0,0,70)) end
			if f > typing+14 then
				local h = min(544,floor((f-typing-14)*LINE*0.42))
				if h > 0 then whole:blit(0,0,0,0,960,h,255) end
				if h < 544 then
					draw.fillrect(0,h,960,3,cyan)
					for k=1, 26 do draw.fillrect(0,h+3+k*2,960,2,cyan:a(80-k*3)) end
				end
			end
			if shown() then return end
		end
	end

	-- The picture in pieces: each comes from outside, turns up over its place and clicks in
	local function puzzle()
		local W, H, all = 120, 136, {}
		for r=0, 3 do for c=0, 7 do all[#all+1] = { x = c*W, y = r*H } end end
		for i=#all, 2, -1 do local k = rnd(1,i) all[i], all[k] = all[k], all[i] end
		for i=1, #all do
			local p, side = all[i], rnd(1,4)
			p.from = i*4
			p.fx = side == 1 and -W-rnd(0,300) or side == 2 and 960+rnd(0,300) or rnd(0,840)
			p.fy = side == 3 and -H-rnd(0,200) or side == 4 and 544+rnd(0,200) or rnd(0,408)
		end
		local last = #all*4+30
		for f=1, last+46 do
			dark()
			for c=1, 7 do draw.fillrect(c*W,0,1,544,cyan:a(26)) end
			for r=1, 3 do draw.fillrect(0,r*H,960,1,cyan:a(26)) end
			for pass=1, 2 do -- those in their place first, the flying ones over them
				for i=1, #all do
					local p = all[i]
					local t = min(1,part(f,p.from,30))
					if t >= 1 and pass == 1 then
						whole:blit(p.x,p.y,p.x,p.y,W,H,255)
						local new = f-p.from-30
						if new < 12 then
							draw.fillrect(p.x,p.y,W,H,cyan:a(150-new*12))
							draw.rect(p.x,p.y,W,H,cyan)
						elseif f < last+6 then draw.rect(p.x,p.y,W,H,cyan:a(40)) end
					elseif t > 0 and t < 1 and pass == 2 then
						local e = 1-(1-t)*(1-t)*(1-t)
						local x, y = floor(p.fx+(p.x-p.fx)*e), floor(p.fy+(p.y-p.fy)*e-math.sin(t*3.14)*40)
						draw.fillrect(x+7,y+9,W,H,color.new(0,0,0,110))
						whole:blit(x,y,p.x,p.y,W,H,255)
						draw.rect(x,y,W,H,magenta)
					end
				end
			end
			if f > last then draw.fillrect(0,0,960,544,color.new(255,255,255,max(0,150-(f-last)*12))) end
			if shown() then return end
		end
	end

	-- An old television that is turned on: a dot, a line, then a picture that rolls until it holds
	local function tube()
		local roll, speed = 0, 46
		for f=1, 210 do
			dark()
			if f <= 12 then
				local w = f < 6 and 4 or floor(480*part(f,5,7))
				draw.fillrect(480-w,271,w*2,3,color.white)
				draw.fillrect(480-w,268,w*2,9,cyan:a(80))
			elseif f <= 30 then
				local h = floor(544*part(f,12,18))
				local y = 272-floor(h/2)
				whole:blit(0,y,0,y,960,h,255)
				draw.fillrect(0,y,960,h,color.new(255,255,255,floor(230*(1-part(f,12,18)))))
				draw.fillrect(0,y,960,2,cyan)
				draw.fillrect(0,y+h-2,960,2,cyan)
			else
				-- it rolls less and less, and stops where it should
				if f < 128 then roll = (roll+speed) % 544 speed = max(5,speed*0.965) elseif roll > 0 then roll = roll > 270 and min(544,roll+18) or max(0,roll-18) end
				if roll >= 544 then roll = 0 end
				local bad = f < 150 and 1-part(f,30,120) or 0
				local y = 0
				while y < 544 do
					local h = min(544-y,bad > 0 and rnd(10,70) or 544)
					local sy = (y+floor(roll)) % 544
					h = min(h,544-sy)
					local dx = bad > 0 and rnd() < 0.5 and floor((rnd()-0.5)*90*bad) or 0
					whole:blit(dx,y,0,sy,960,h,255)
					y = y+h
				end
				if roll > 0 then draw.fillrect(0,544-floor(roll)-9,960,18,color.new(0,0,0,230)) end
				for _=1, floor(150*bad) do draw.fillrect(rnd(0,950),rnd(0,540),rnd(2,26),rnd(1,3),color.new(255,255,255,rnd(20,150))) end
				if bad > 0 then draw.fillrect(0,(f*7) % 640-60,960,46,color.new(255,255,255,18)) end
				for k=0, 543, 4 do draw.fillrect(0,k,960,1,color.new(0,0,0,floor(30+50*bad))) end
			end
			if shown() then return end
		end
	end

	-- Through the stars, faster and faster, and out in front of the picture
	local function warp()
		local star, LONG = {}, 150
		for i=1, 130 do
			local a = rnd()*6.283
			star[i] = { x = math.cos(a), y = math.sin(a), d = rnd()*rnd()*560+8, s = 0.5+rnd(), tint = rnd() < 0.62 and cyan or rnd() < 0.5 and magenta or color.white }
		end
		for f=1, LONG+66 do
			if f <= LONG then
				dark()
				local p = part(f,0,LONG)
				local fast = 0.004+0.075*p*p*p
				for i=1, #star do
					local s = star[i]
					local was = s.d
					s.d = s.d*(1+fast*s.s)+0.4
					if s.d > 620 then s.d = 8+rnd()*40 was = s.d end
					-- its trail
					local trail, size = min(s.d-6,(s.d-was)*(1+7*p)+1), floor(s.d/210)
					for k=0, size do
						draw.line(floor(480+s.x*(s.d-trail)),floor(272+s.y*(s.d-trail)*0.62),floor(480+s.x*s.d)+k,floor(272+s.y*s.d*0.62)+k,s.tint:a(min(255,70+floor(s.d*0.4))))
					end
				end
				if p > 0.72 then
					local r = floor(330*(p-0.72)/0.28)
					for k=1, 7 do draw.circle(480,272,max(1,floor(r*k/7)),color.new(255,255,255,30),40) end
				end
				if f > LONG-8 then draw.fillrect(0,0,960,544,color.new(255,255,255,(f-LONG+8)*30)) end
			else
				whole:blit(0,0)
				local t = part(f,LONG,34)
				if t < 1 then draw.fillrect(0,0,960,544,color.new(255,255,255,floor(255*(1-t)*(1-t)))) end
			end
			if shown() then return end
		end
	end

	local play = { term = term, puzzle = puzzle, tube = tube, warp = warp }
	(play[id] or warp)()
	whole:blit(0,0)
	screen.flip()
	return
end

---------------------------------------------------------------- the two that start from the first AutoPlugin screen
-- As the LiveArea and the system have just shown it. Its word stays where it is, to the pixel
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

local function word(shake)
	local w = AT.word
	if shake then
		local s = rnd(2,9)
		P.word_a:blit(w[1]-s,w[2],0,0,w[3],w[4],150)
		P.word_b:blit(w[1]+s,w[2],0,0,w[3],w[4],150)
	end
	P.word:blit(w[1],w[2])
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

-- The new screen is there: its pieces come in, one after the other. f: from the moment it is whole
local function pieces(f)
	P.new:blit(0,0)
	local late = f == 92 or f == 93 or f == 126
	born("symbol",part(f,4,22))
	born("rt",late and 0.8 or part(f,20,26))
	born("factory",part(f,44,24))
	local fr = part(f,64,16)
	if fr > 0 and (fr >= 1 or f % 4 < 2) then P.frame:blit(0,0) end
	if f > 76 then P.credits:blit(AT.credits[1],AT.credits[2]) end
	if f < 66 or late then noise(0.18) end
	word(late or (f < 50 and f % 13 == 0))
end

-- It gives way in points scattered on the screen, each at its own moment; they grow until they meet
local function rips()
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

	local STILL, SHAKE, OPEN, HOLD = 40, 104, 184, 340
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
		else pieces(f-OPEN) end
		if shown() then return end
	end
end

-- The one of before: the whole picture shakes, then the new one opens from the word
local function burst()
	local MX, MY = 487, 253	-- the middle of the word: everything starts here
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

	-- The new screen opens from the word: every strip has its own width, the ones near the word go first
	local STRIP = 8
	local lead = {}
	for i=0, 67 do lead[i] = rnd()*0.22 end
	local function split(t)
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

	local STILL, SHAKE, OPEN, HOLD = 46, 96, 176, 332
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
			split(p)
			noise(0.8-0.6*p)
			word(rnd() < 0.5-0.4*p)
		else pieces(f-OPEN) end
		if shown() then return end
	end
end

if id == "burst" then burst() else rips() end
-- the last picture, whole, whatever moment it was skipped at
P.new:blit(0,0)
for _, n in ipairs({ "symbol", "rt", "factory", "credits", "word" }) do P[n]:blit(AT[n][1],AT[n][2]) end
P.frame:blit(0,0)
screen.flip()
