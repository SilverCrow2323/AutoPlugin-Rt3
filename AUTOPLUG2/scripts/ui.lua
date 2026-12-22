--[[
	AutoPlugin Rt - shared look: header, footer, lists, cards.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

ui = {}

-- state: names and descriptions take the colour of the state of the plugin
-- layout "list": one centred column as in the first AutoPlugins; "tiles": icons
ui.themes = {
	{ id = "rt", name = "AutoPlugin Rt", layout = "tiles", row = "bar",
	  cyan = {0,255,204}, magenta = {255,60,200}, text = {230,240,255}, dim = {140,155,185}, panel = {8,14,30,170} },
	{ id = "classic", name = "AutoPlugin Classic", layout = "list", row = "shade", centre = true, state = true,
	  cyan = {120,200,255}, magenta = {255,200,60}, text = {255,255,255}, dim = {160,170,180}, panel = {0,0,0,110} },
	{ id = "ap2", name = "AutoPlugin 2", layout = "list", row = "shade", centre = true, state = true,
	  cyan = {255,230,90}, magenta = {120,255,120}, text = {255,255,255}, dim = {175,205,230}, panel = {0,20,50,110} },
	{ id = "mega", name = "Megastructure", layout = "tiles", row = "bar", ink = true,
	  cyan = {240,186,96}, magenta = {244,110,68}, text = {244,236,218}, dim = {176,164,142}, panel = {12,13,15,205} },
}

function ui.apply(id)
	local t = ui.themes[1]
	for i=1, #ui.themes do if ui.themes[i].id == id then t = ui.themes[i] end end
	local function tint(c, a) return color.new(c[1],c[2],c[3],a or c[4] or 255) end
	ui.theme, ui.name, ui.layout, ui.style, ui.centre, ui.ink = t.id, t.name, t.layout, t.row, t.centre, t.ink
	ui.by_state = t.state
	ui.cyan, ui.magenta, ui.text, ui.dim, ui.panel = tint(t.cyan), tint(t.magenta), tint(t.text), tint(t.dim), tint(t.panel)
	ui.line, ui.sel = tint(t.cyan,70), tint(t.cyan,45)
	ui.amber, ui.red, ui.green = color.new(255,190,60), color.new(255,90,90), color.new(70,230,110)
	ui.yellow, ui.orange = color.new(255,226,60), color.new(255,140,40)
	local dir = "imgs/themes/"..t.id.."/"
	back = image.load(files.exists(dir.."back1.png") and dir.."back1.png" or "imgs/back1.png")
	back2 = image.load(files.exists(dir.."back2.png") and dir.."back2.png" or "imgs/back2.png")
	motion.reset()
	ui.small = image.load(dir.."icons.png",28,28)
	ui.puzzle = image.load(files.exists(dir.."puzzle.png") and dir.."puzzle.png" or "imgs/themes/rt/puzzle.png")
	ui.icons = image.load(files.exists(dir.."tiles.png") and dir.."tiles.png" or "imgs/tiles.png",64,64)
	ui.art = { frame = image.load("imgs/frame.png"), holo = image.load(dir.."holo.png",34,34), word = image.load(dir.."word.png"), off = 4, side = 42, high = 24 }
	ui.art_big = { frame = image.load("imgs/frame_big.png"), holo = image.load(dir.."holo_big.png",54,54), word = image.load(dir.."word_big.png"), off = 5, side = 64, high = 42 }
end

-- Text size: every text of the app goes through these two functions
ui.sizes = { 90, 100, 110, 120, 130 }
ui.size = 110
local real_print, real_width, real_flip = screen.print, screen.textwidth, screen.flip
-- a little more than the engine says: some fonts are drawn wider than they are measured
local SAFE = 1.04
function screen.textwidth(text, size) return real_width(tostring(text), (size or 1)*ui.size/100)*SAFE end

-- The windows drawn in this frame: every text stays inside the last one drawn around it, or inside the screen
local boxes, nboxes = {}, 0
function ui.box(x, y, w, h)
	nboxes += 1
	local b = boxes[nboxes]
	if not b then b = {} boxes[nboxes] = b end
	b.x, b.y, b.r, b.b = x, y, x+w, y+h
end
function screen.flip()
	nboxes = 0
	motion.next_frame()
	return real_flip()
end
-- left and right edge for a text that starts, ends or is centred here
function ui.edges(x, y)
	for i=nboxes, 1, -1 do
		local b = boxes[i]
		if x >= b.x and x <= b.r and y >= b.y and y < b.b then return b.x+6, b.r-6 end
	end
	return 4, 956
end
local function room(x, y, align)
	local l, r = ui.edges(x, y)
	if align == __ACENTER then return 2*math.min(x-l,r-x) elseif align == __ARIGHT then return x-l end
	return r-x
end

-- Text cut to a width, remembered because it is asked again at every frame
local cuts, ncuts = {}, 0
local function cut(text, size, width)
	local key = size.."|"..width.."|"..ui.size.."|"..text
	if cuts[key] then return cuts[key] end
	local out = text
	if screen.textwidth(out,size) > width then
		local letters = {}
		for c in text:gmatch("[%z\1-\127\194-\244][\128-\191]*") do letters[#letters+1] = c end
		local lo, hi = 0, #letters
		while lo < hi do
			local mid = math.floor((lo+hi+1)/2)
			if screen.textwidth(table.concat(letters,"",1,mid).."...",size) <= width then lo = mid else hi = mid-1 end
		end
		out = table.concat(letters,"",1,lo).."..."
	end
	if ncuts > 400 then cuts, ncuts = {}, 0 end
	cuts[key] = out
	ncuts += 1
	return out
end

-- The size, not under 80 %, at which a text stays in a width
local sizes, nsizes = {}, 0
local function fits(text, size, width)
	local key = size.."|"..width.."|"..ui.size.."|"..text
	if not sizes[key] then
		if nsizes > 400 then sizes, nsizes = {}, 0 end
		local w = screen.textwidth(text,size)
		sizes[key] = w > width and math.max(size*width/w,size*0.8) or size
		nsizes += 1
	end
	return sizes[key]
end

function screen.print(x, y, text, size, tint, shadow, align, width)
	size, text = size or 1, tostring(text)
	if align == __SLEFT then return real_print(x, y, text, size*ui.size/100, tint, shadow, align, width) end
	-- first a little smaller, then cut
	local most = math.floor(room(x, y, align))
	if width and width < most then text = cut(text, size, width)
	elseif most > 0 then
		local small = fits(text, size, most)
		text, size = cut(text, small, most), small
	end
	if align then return real_print(x, y, text, size*ui.size/100, tint or color.white, shadow or 0x0, align) end
	if shadow then return real_print(x, y, text, size*ui.size/100, tint, shadow) end
	if tint then return real_print(x, y, text, size*ui.size/100, tint) end
	return real_print(x, y, text, size*ui.size/100)
end

-- Several lines inside a width. Languages without spaces break at any letter. Returns the height used.
local wraps, nwraps = {}, 0
function ui.lines(text, size, width)
	local key = size.."|"..width.."|"..ui.size.."|"..text
	local lines = wraps[key]
	if not lines then
		lines = {}
		for part in (text.."\n"):gmatch("(.-)\n") do
			local line = ""
			for word in part:gmatch("%s*[^%s]+") do
				if screen.textwidth(line..word,size) <= width then line = line..word
				elseif screen.textwidth(word,size) <= width and #word < 40 then
					lines[#lines+1] = line
					line = word:gsub("^%s+","")
				else
					for c in word:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
						if screen.textwidth(line..c,size) > width then lines[#lines+1] = line line = "" end
						line = line..c
					end
				end
			end
			lines[#lines+1] = line
		end
		if nwraps > 100 then wraps, nwraps = {}, 0 end
		wraps[key] = lines
		nwraps += 1
	end
	return lines
end

function ui.wrap(x, y, text, size, tint, align, width, most)
	local lines = ui.lines(text, size, width)
	local step = math.floor(21*size*ui.size/100+0.5)
	local n = math.min(#lines, most or #lines)
	for i=1, n do screen.print(x, y+(i-1)*step, (i == n and n < #lines) and lines[i].."..." or lines[i], size, tint, 0x0, align) end
	return n*step
end

function ui.load()
	ui.size = tonumber(ini.read(__PATH_INI,"LOOK","size","110")) or 110
	-- who had turned the wave off keeps a still background
	motion.set(ini.read(__PATH_INI,"LOOK","motion",ini.read(__PATH_INI,"LOOK","wave","1") == "1" and "dots" or "off"))
	sfx.set(tonumber(ini.read(__PATH_INI,"LOOK","sfx","0")) or 0)
	ui.apply(ini.read(__PATH_INI,"LOOK","theme","rt"))
end

function ui.back()
	local img = ui.main and back or back2
	if img then img:blit(0,0) end
	motion.draw()
end

-- ui.still: nothing moves by itself (background, snow, logo), for the pages that have enough to draw

-- A frame; in the ink theme two lines that do not quite meet
function ui.frame(x, y, w, h, tint)
	if w >= 120 and h >= 40 then ui.box(x,y,w,h) end
	draw.rect(x,y,w,h,tint)
	if ui.ink then draw.rect(x-2,y+2,w+3,h-3,ui.line) end
end

-- The hologram: a piece of a puzzle that turns in its metal frame, with the name of the app on its right
local turn = 0
function ui.logo(x, y, big)
	if not ui.still then turn = (turn + 0.2) % 24 end
	local a = big and ui.art_big or ui.art
	if a.frame then a.frame:blit(x,y) end
	-- a light that trembles, like a projection
	if a.holo then a.holo:blitsprite(x+a.off,y+a.off,math.floor(turn)) end
	if a.word then a.word:blit(x+a.side+8,y+(a.side-a.high)/2) end
end

local LOGO_X = 758	-- where the logo starts at the top right

-- Title bar of the screens that draw their own text
function ui.bar(h)
	draw.fillrect(0,0,960,h,ui.panel)
	draw.fillrect(0,h,960,2,ui.line)
	ui.logo(LOGO_X,math.floor((h-42)/2))
end

function ui.header(title, right)
	ui.back()
	ui.bar(44)
	local rw = right and math.min(screen.textwidth(right,0.85),420) or 0
	if ui.centre then screen.print((LOGO_X-rw)/2,13,title,1.0,ui.text,0x0,__ACENTER,LOGO_X-rw-60)
	else
		draw.fillrect(0,0,6,44,ui.cyan)
		screen.print(22,13,title,1.0,ui.text,0x0,__ALEFT,LOGO_X-rw-60)
	end
	if right then screen.print(LOGO_X-16,14,right,0.85,ui.cyan,0x0,__ARIGHT,420) end
end

-- Home page: the logo in the middle, what it runs on at the sides
function ui.home_header(left, right)
	ui.main = true
	ui.back()
	ui.main = false
	draw.fillrect(0,0,960,70,ui.panel)
	draw.fillrect(0,70,960,2,ui.line)
	local w = 64 + 8 + 252
	ui.logo(math.floor(480-w/2),3,true)
	screen.print(18,27,left,0.85,ui.dim,0x0,__ALEFT,260)
	screen.print(942,27,right,0.85,ui.dim,0x0,__ARIGHT,260)
end

-- keys: { {sprite, text}, ... }; right: text next to START
function ui.footer(keys, right, select_text)
	draw.fillrect(0,508,960,36,ui.panel)
	draw.fillrect(0,506,960,2,ui.line)
	ui.keys(keys,right,select_text)
end

-- The row of buttons at the bottom. When it is too long for the screen the text gets smaller
function ui.keys(keys, right, select_text)
	local size, wide = 0.9, 0
	repeat
		wide = 20
		for i=1, #keys do wide += 52 + screen.textwidth(keys[i][2],size) end
		if right then wide += 55 + screen.textwidth(right,size) end
		if select_text then wide += 55 + screen.textwidth(select_text,size) end
		if wide > 950 then size -= 0.05 end
	until wide <= 950 or size < 0.5
	draw_keys(keys,10,516,size)
	local x = 950
	if right then
		if buttonskey3 then buttonskey3:blitsprite(x-35,513,1) end
		screen.print(x-40,518,right,size,ui.text,0x0,__ARIGHT)
		x -= 55 + screen.textwidth(right,size)
	end
	if select_text then
		if buttonskey3 then buttonskey3:blitsprite(x-35,513,0) end
		screen.print(x-40,518,select_text,size,ui.text,0x0,__ARIGHT)
	end
end

-- For the places with no room to grow: the size that text has at most at 110 %
function ui.fit(size) return size*math.min(1,110/ui.size) end

-- The size, up to this one, at which the text fits in the width
function ui.fit_width(text, size, width)
	local w = screen.textwidth(text,size)
	return w > width and math.max(size*width/w,size*0.7) or size
end

function ui.row(x, y, w, h, selected)
	if not selected then return end
	if ui.style == "shade" then draw.offsetgradrect(x,y,w,h,color.shine:a(75),color.shine:a(135),0x0,0x0,h/2)
	else
		draw.fillrect(x,y,w,h,ui.sel)
		draw.fillrect(x,y,4,h,ui.cyan)
	end
end

function ui.scrollbar(y, h, scroll, limit)
	if scroll.maxim <= limit then return end
	draw.fillrect(952,y,4,h,ui.line)
	local size = math.max(h*limit/scroll.maxim,16)
	draw.fillrect(952,y+(h-size)*(scroll.sel-1)/(scroll.maxim-1),4,size,ui.cyan)
end

-- One line of text that scrolls by itself when it is too long
local slide = { text = nil, x = 20 }
function ui.desc(y, text, tint)
	text = text or ""
	if slide.text != text then slide.text = text slide.x = 20 end
	if screen.textwidth(text) > 920 then slide.x = screen.print(slide.x,y,text,1.0,tint or ui.cyan,0x0,__SLEFT,920)
	else screen.print(480,y,text,1.0,tint or ui.cyan,0x0,__ACENTER) end
end

-- One row of tabs, the current one in the middle
function ui.tabs(y, names, tab)
	local half = screen.textwidth(names[tab],1.0)/2
	draw.fillrect(480-half-14,y-6,half*2+28,30,ui.sel)
	screen.print(480,y,names[tab],1.0,ui.cyan,0x0,__ACENTER)
	local xl, xr = 480-half-34, 480+half+34
	for d=1, math.min(4, #names-1) do
		local p, n = (tab-1-d) % #names + 1, (tab-1+d) % #names + 1
		if d*2 <= #names and xl - screen.textwidth(names[p],0.8) > 40 then screen.print(xl,y+2,names[p],0.8,ui.dim,0x0,__ARIGHT) end
		if d*2 < #names and xr + screen.textwidth(names[n],0.8) < 920 then screen.print(xr,y+2,names[n],0.8,ui.dim,0x0,__ALEFT) end
		xl -= screen.textwidth(names[p],0.8) + 24
		xr += screen.textwidth(names[n],0.8) + 24
	end
	if buttonskey2 then buttonskey2:blitsprite(10,y-1,2) buttonskey2:blitsprite(930,y-1,3) end
end

-- A small light: green on, yellow turned off, orange when something is missing, only the ring when it is not installed
function ui.led(x, y, state)
	if state == "off" then
		draw.circle(x,y,6,ui.dim,20)
		draw.circle(x,y,4,ui.panel,20)
		return
	end
	local tint = (state == "on" and ui.green) or (state == "idle" and ui.yellow) or ui.orange
	draw.circle(x,y,9,tint:a(60),24)
	draw.circle(x,y,6,tint,24)
	draw.circle(x-2,y-2,2,color.white:a(170),12)
end

-- A small folder, 22 x 17: full when something inside is active
function ui.folder(x, y, full)
	local tint = full and ui.cyan or ui.amber
	draw.fillrect(x,y,10,4,tint)
	if full then draw.fillrect(x,y+4,22,13,tint)
	else
		draw.rect(x,y+4,22,13,tint)
		draw.fillrect(x+1,y+4,20,3,tint)
	end
end

function ui.up() return buttons.up or buttons.analogly < -60 end
function ui.down() return buttons.down or buttons.analogly > 60 end
function ui.read()
	buttons.read()
	if change or ReloadConfig then buttons.homepopup(0) else buttons.homepopup(1) end
end

-- What there is to do, for the percentage of the waiting box: ui.step(done, total, text) before each part,
-- ui.step() at the end. The progress of a download counts inside its part.
local job, pulse = nil, 0
function ui.step(done, total, text)
	job = done and total and total > 0 and { done = done, total = total, text = text } or nil
	if job and text then ui.back() ui.wait(text) end
end
-- The same for a long loop: it draws only when the number changes enough
local last = -1
function ui.tick(done, total, text)
	local now = math.floor(done*20/math.max(total,1))
	if done > 1 and now == last then return end
	last = now
	ui.back()
	ui.wait(text or LANGUAGE["STRING_PLEASE_WAIT"], nil, (done-1)/math.max(total,1))
end

-- The waiting box: always as large as what is written in it. part: 0 to 1, nil when nobody can tell
function ui.wait(text, detail, part, noflip)
	if job then
		if text != job.text and job.text then detail = detail and detail != "" and text.."   "..detail or text text = job.text end
		part = (job.done + math.min(math.max(part or 0,0),1))/job.total
	end
	if part then part = math.min(math.max(part,0),1) end
	local lines, most = ui.lines(tostring(text), 1.0, 780), 6
	local wide = 420
	for i=1, math.min(#lines,most) do wide = math.max(wide, screen.textwidth(lines[i],1.0)+60) end
	if detail and detail != "" then wide = math.max(wide, math.min(screen.textwidth(detail,0.8)+60,840)) end
	local step = math.floor(21*ui.size/100+0.5)
	local small = math.floor(21*0.8*ui.size/100+0.5)
	local h = 24 + math.min(#lines,most)*step + (detail and small+8 or 0) + 16 + 10 + (part and step+8 or 0) + 18
	local x, y = 480-wide/2, 272-h/2
	ui.window(x,y,wide,h)
	local ty = y + 20
	ty += ui.wrap(480,ty,tostring(text),1.0,ui.text,__ACENTER,780,most)
	if detail then
		ty += 6
		screen.print(480,ty,detail,0.8,ui.dim,0x0,__ACENTER,wide-40)
		ty += small + 2
	end
	ty += 14
	local bx, bw = x+30, wide-60
	draw.fillrect(bx,ty,bw,10,ui.sel)
	if part then
		if part > 0 then draw.fillrect(bx,ty,bw*part,10,ui.cyan) end
		screen.print(480,ty+16,math.floor(part*100+0.5).." %",1.0,ui.cyan,0x0,__ACENTER)
	else
		-- a light that goes to and fro: something is running, how much is left is not known
		pulse = (pulse + 7) % 200
		local at = pulse < 100 and pulse or 200-pulse
		draw.fillrect(bx+bw*0.75*at/100,ty,bw*0.25,10,ui.cyan)
	end
	if not noflip then screen.flip() end
end

-- A short message, without a bar
function ui.note(text)
	local lines, wide = ui.lines(tostring(text),1.0,780), 260
	for i=1, #lines do wide = math.max(wide, screen.textwidth(lines[i],1.0)+60) end
	local step = math.floor(21*ui.size/100+0.5)
	local most = math.min(#lines,math.floor(480/step))
	local h = most*step + 40
	ui.window(480-wide/2,272-h/2,wide,h)
	ui.wrap(480,272-h/2+20,tostring(text),1.0,ui.text,__ACENTER,780,most)
	screen.flip()
end

function ui.say(text, ms)
	sfx.play("done")
	ui.back()
	ui.note(text)
	os.delay(ms or 900)
end

-- The box of a window: dark, with its shadow and the corners of the look. light: 0 to 1, for the ones that are opening
function ui.window(x, y, w, h, light)
	light = light or 1
	ui.box(x,y,w,h)
	draw.fillrect(x+5,y+6,w,h,color.new(0,0,0,math.floor(90*light)))
	draw.fillrect(x,y,w,h,color.new(6,10,20,math.floor(150+90*light)))
	draw.rect(x,y,w,h,ui.line)
	local c = math.min(22,w/4,h/3)
	draw.fillrect(x,y,c,2,ui.cyan)
	draw.fillrect(x,y,2,c,ui.cyan)
	draw.fillrect(x+w-c,y+h-2,c,2,ui.cyan)
	draw.fillrect(x+w-2,y+h-c,2,c,ui.cyan)
end

-- Runs f(t) with t from 0 to 1, fast at first and then slower. The time counts, not the frames: a heavy page
-- behind makes fewer steps, not a longer wait
local function glide(ms, f)
	local start, most = os.clock(), math.ceil(ms/16)
	for i=1, most do
		local t = math.min(1,math.max(i/most,(os.clock()-start)*1000/ms))
		local left = 1-t
		f(1-left*left*left)
		screen.flip()
		if t >= 1 then return end
	end
end

-- A page that opens from the row it was chosen on, and closes on it. from: { x, y, w, h, paint = what is behind }
-- to: where the window ends up, the whole screen when it is not said; tx, ty, ts: where its title is and how large
function ui.zoom(from, title, closing, to)
	to = to or { x = 0, y = 0, w = 960, h = 544, tx = 22, ty = 13 }
	local tx, ty, ts = to.tx or to.x+20, to.ty or to.y+14, to.ts or 1.0
	glide(closing and 130 or 190, function (t)
		if closing then t = 1-t end
		from.paint()
		draw.fillrect(0,0,960,544,color.new(0,0,0,math.floor(110*t)))
		local x, y = from.x+(to.x-from.x)*t, from.y+(to.y-from.y)*t
		local w, h = from.w+(to.w-from.w)*t, from.h+(to.h-from.h)*t
		ui.window(x,y,w,h,t)
		-- the title goes from the row to its place in the window
		local size = math.floor((1+(ts-1)*t)*20+0.5)/20
		local px, py = from.x+40+(tx-from.x-40)*t, from.y+9+(ty-from.y-9)*t
		screen.print(px,py,title,size,ui.cyan,0x0,__ALEFT,math.max(60,math.floor((x+w-px-10)/20)*20))
	end)
end

-- A small window that unrolls from its middle, and rolls up again
function ui.unroll(x, y, w, h, paint, closing)
	glide(closing and 90 or 140, function (t)
		if closing then t = 1-t end
		paint()
		local hh = math.max(4,h*t)
		ui.window(x+w*0.06*(1-t),y+(h-hh)/2,w*(0.88+0.12*t),hh,t)
	end)
end

-- Position of the small icons in imgs/themes/<look>/icons.png
ICON = { install = 0, vita = 1, options = 2, quickmenu = 3, start = 4, screen = 5, speed = 6, memory = 7, file = 8, recovery = 9, language = 10,
	look = 11, files = 12, essential = 13, home = 14, controls = 15, network = 16, games = 17, system = 18, sound = 19, log = 20, disc = 21 }

-- Title of a section inside a list
function ui.section(x, y, w, h, row)
	if ui.small and row.icon then ui.small:blitsprite(x+8,y+math.floor((h-28)/2),row.icon) end
	screen.print(x+46,y+math.floor((h-20)/2),row.head,0.95,ui.cyan,0x0,__ALEFT,w-60)
	local tw = math.min(screen.textwidth(row.head,0.95),w-60)
	draw.fillrect(x+60+tw,y+math.floor(h/2),w-70-tw,1,ui.line)
end

-- Generic menu. items: a table or a function that builds it, each { text, desc, value, funct } or { head, icon } for the title of a section
function ui.menu(title, items)
	local build = type(items) == "function" and items or function () return items end
	local list = build()
	local limit = 9
	local scroll = newScroll(list,limit)
	buttons.interval(10,6)
	local function paint()
		ui.header(title)
		local y = 66
		for i=scroll.ini, scroll.lim do
			local it = list[i]
			if it and it.head then ui.section(20,y,920,38,it)
			elseif it then
				ui.row(20,y,920,38,i == scroll.sel)
				screen.print(list[1].head and 66 or 40,y+10,it.text or "",1.0,it.tint or ui.text,0x0,__ALEFT,it.value and 890-math.min(screen.textwidth(tostring(it.value),0.9),360)-(list[1].head and 66 or 40) or 850)
				if it.value then screen.print(925,y+11,tostring(it.value),0.9,ui.cyan,0x0,__ARIGHT,360) end
			end
			y += 42
		end
		ui.scrollbar(66,limit*42,scroll,limit)
		if list[scroll.sel] then ui.desc(466,list[scroll.sel].desc) end
		ui.footer({ {scancel,T("STRING_BACK")}, {saccept,T("RT_OPEN")} }, T("STRING_CLOSE"))
	end
	while true do
		ui.read()
		paint()
		screen.flip()

		if ui.up() then scroll:up() end
		if ui.down() then scroll:down() end
		if buttons.cancel then return end
		if buttons.start then exit_bye_bye() end
		if buttons.accept and list[scroll.sel] and list[scroll.sel].funct then
			list[scroll.sel].funct(list[scroll.sel], { x = 20, y = 66+(scroll.sel-scroll.ini)*42, w = 920, h = 38, paint = paint })
			local sel, ini, lim = scroll.sel, scroll.ini, scroll.lim
			list = build()
			scroll = newScroll(list,limit)
			if lim <= #list then scroll.sel, scroll.ini, scroll.lim = sel, ini, lim scroll:settle() end
		end
		vol_mp3()
	end
end

-- Pictures are read once and only when they come on screen
local pictures, npictures = {}, 0
function ui.picture(path, w, h)
	local key = path..w
	if pictures[key] == nil then
		if npictures > 40 then pictures, npictures = {}, 0 end
		local img = files.exists(path) and image.load(path) or false
		if img then
			img:resize(w,h)
			img:setfilter(__IMG_FILTER_LINEAR,__IMG_FILTER_LINEAR)
		end
		pictures[key] = img or false
		npictures += 1
	end
	return pictures[key] or nil
end
