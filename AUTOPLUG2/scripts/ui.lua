--[[
	AutoPlugin Rt - shared look: header, footer, lists, cards.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

ui = {}

dofile("scripts/input.lua")

-- Colours and background. The pages are the same in all of them
ui.themes = {
	{ id = "rt", name = "AutoPlugin Rt", 
	  cyan = {0,255,204}, magenta = {255,60,200}, text = {230,240,255}, dim = {140,155,185}, panel = {8,14,30,170} },
	{ id = "classic", name = "AutoPlugin Classic", 
	  cyan = {120,200,255}, magenta = {255,200,60}, text = {255,255,255}, dim = {160,170,180}, panel = {0,0,0,110} },
	{ id = "ap2", name = "AutoPlugin 2", 
	  cyan = {255,230,90}, magenta = {120,255,120}, text = {255,255,255}, dim = {175,205,230}, panel = {0,20,50,110} },
	{ id = "mega", name = "Megastructure", ink = true,
	  cyan = {240,186,96}, magenta = {244,110,68}, text = {244,236,218}, dim = {176,164,142}, panel = {12,13,15,205} },
	-- these are drawn by scripts/themes.py, which has the same first two colours
	{ id = "neon", name = "Neon Rain", 
	  cyan = {255,96,196}, magenta = {84,224,255}, text = {248,238,255}, dim = {182,164,204}, panel = {14,6,28,190} },
	{ id = "phosphor", name = "Phosphor", 
	  cyan = {124,255,132}, magenta = {214,255,120}, text = {226,255,226}, dim = {128,178,134}, panel = {2,12,6,190} },
	{ id = "wires", name = "Power Lines", 
	  cyan = {255,142,112}, magenta = {150,196,255}, text = {255,240,232}, dim = {204,168,164}, panel = {24,10,20,195} },
	{ id = "wave", name = "Midnight Wave", 
	  cyan = {150,200,255}, magenta = {196,160,255}, text = {244,248,255}, dim = {164,178,216}, panel = {6,12,40,180} },
	{ id = "sakura", name = "Sakura", 
	  cyan = {255,168,204}, magenta = {255,220,150}, text = {255,242,248}, dim = {202,170,192}, panel = {24,10,34,200} },
}

function ui.apply(id)
	local t = ui.themes[1]
	for i=1, #ui.themes do if ui.themes[i].id == id then t = ui.themes[i] end end
	local function tint(c, a) return color.new(c[1],c[2],c[3],a or c[4] or 255) end
	ui.theme, ui.name, ui.ink = t.id, t.name, t.ink
	ui.cyan, ui.magenta, ui.text, ui.dim, ui.panel = tint(t.cyan), tint(t.magenta), tint(t.text), tint(t.dim), tint(t.panel)
	ui.line, ui.sel = tint(t.cyan,70), tint(t.cyan,45)
	ui.amber, ui.red, ui.green = color.new(255,190,60), color.new(255,90,90), color.new(70,230,110)
	ui.yellow, ui.orange = color.new(255,226,60), color.new(255,140,40)
	local dir = "imgs/themes/"..t.id.."/"
	back = image.load(files.exists(dir.."back1.png") and dir.."back1.png" or "imgs/back1.png")
	back2 = image.load(files.exists(dir.."back2.png") and dir.."back2.png" or "imgs/back2.png")
	motion.reset()
	ui.small = image.load(dir.."icons.png",28,28)
	ui.signs = ui.signs or image.load("imgs/signs.png",22,22)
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
-- The engine measures a text letter by letter, and pages ask for the same ones at every frame
local widths, nwidths = {}, 0
function screen.textwidth(text, size)
	text, size = tostring(text), (size or 1)*ui.size/100
	local of = widths[size]
	if not of then of = {} widths[size] = of end
	local w = of[text]
	if not w then
		if nwidths > 900 then
			widths, nwidths, of = {}, 0, {}
			widths[size] = of
		end
		w = real_width(text,size)*SAFE
		of[text] = w
		nwidths += 1
	end
	return w
end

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
	input.frame()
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
	local key = width*65536+size*ui.size
	local of = cuts[key]
	if of and of[text] then return of[text] end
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
	if ncuts > 400 then cuts, ncuts, of = {}, 0, nil end
	if not of then of = {} cuts[key] = of end
	of[text] = out
	ncuts += 1
	return out
end

-- The size, not under 80 %, at which a text stays in a width
local sizes, nsizes = {}, 0
local function fits(text, size, width)
	local key = width*65536+size*ui.size
	local of = sizes[key]
	if not of or not of[text] then
		if nsizes > 400 then sizes, nsizes, of = {}, 0, nil end
		if not of then of = {} sizes[key] = of end
		local w = screen.textwidth(text,size)
		of[text] = w > width and math.max(size*width/w,size*0.8) or size
		nsizes += 1
	end
	return of[text]
end
-- Another font: everything has other measures
local real_font = font.setdefault
function font.setdefault(...)
	widths, nwidths, cuts, ncuts, sizes, nsizes = {}, 0, {}, 0, {}, 0
	return real_font(...)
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
	input.load()
	ui.size = tonumber(ini.read(__PATH_INI,"LOOK","size","110")) or 110
	-- who had turned the wave off keeps a still background
	homefx.set(ini.read(__PATH_INI,"LOOK","homefx","2"))
	motion.set(ini.read(__PATH_INI,"LOOK","motion",ini.read(__PATH_INI,"LOOK","wave","1") == "1" and "dots" or "off"))
	sfx.set(tonumber(ini.read(__PATH_INI,"LOOK","sfx","0")) or 0)
	ui.apply(ini.read(__PATH_INI,"LOOK","theme","rt"))
	ui.anim = ini.read(__PATH_INI,"LOOK","anim","1") == "1"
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
	-- it turns on the main page only
	if big and not ui.still then turn = (turn + 0.2) % 24 end
	local a = big and ui.art_big or ui.art
	if a.frame then a.frame:blit(x,y) end
	-- a light that trembles, like a projection
	if a.holo then a.holo:blitsprite(x+a.off,y+a.off,big and math.floor(turn) or 0) end
	if a.word then a.word:blit(x+a.side+8,y+(a.side-a.high)/2) end
end

local LOGO_X = 769	-- where the logo starts at the top right

-- Title bar of the screens that draw their own text
function ui.bar(h)
	draw.fillrect(0,0,960,h,ui.panel)
	draw.fillrect(0,h,960,2,ui.line)
	ui.logo(LOGO_X,math.floor((h-42)/2))
end

-- The name of the page at the top left, with its picture. room: how far to the right it can go
ui.HEAD = 1.3
local seen_icon = {}
local function head_icon(title, icon)
	icon = icon or ui.icon_of(title) or seen_icon[title]
	if not icon then
		-- a page without a picture of its own takes the one of the row that opened it
		icon = ui.from_icon or tostring(title):find("%.%a%a%a$") and ICON.file or ICON.options
		seen_icon[title] = icon
	end
	return icon
end
-- What the page is for, in a few words: said beside its name, in italics
local seen_note = {}
local function head_note(title, note)
	note = note or ui.note_of(title) or seen_note[title]
	if note == nil then
		note = ui.from_note or false
		seen_note[title] = note
	end
	return note and tostring(note):match("^[^\n]+")
end
local italic, ready = nil, {}
local EAST = { JAPANESE = true, KOREAN = true, CHINESE_S = true, CHINESE_T = true }	-- their letters are not in it
local function slant(on)
	if EAST[__LANG] then return end
	if italic == nil then
		local ok, f = pcall(font.load,"resources/italic.ttf")
		italic = ok and f or false
	end
	if not italic then return end
	-- the real one: the measures of the other texts are kept
	if on then real_font(italic) else real_font(fnt or type_fnt or __FONT_TYPE_PGF) end
end
-- As much of it as there is room for: whole, its first sentence, up to a comma, or cut
local function shorten(text, size, width)
	local key = __LANG..ui.size..width..text
	if ready[key] == nil then
		local best, whole = nil, text:gsub("%.$","")
		local tries = { whole, whole:match("^(.-)[%.:;] ") or whole, whole:match("^(.*), ") }
		for i=1, 3 do if not best and tries[i] and #tries[i] > 3 and screen.textwidth(tries[i],size) <= width then best = tries[i] end end
		ready[key] = best or width > 160 and cut(whole,size,width) or false
	end
	return ready[key]
end
function ui.heading(title, h, room, icon, note)
	local top, high = math.floor((h-34)/2), 34
	local size = ui.fit_width(title,ui.fit(ui.HEAD),room-66)
	local wide = math.min(math.ceil(screen.textwidth(title,size)),room-66)+58
	draw.fillrect(8,top,wide,high,ui.sel)
	draw.rect(8,top,wide,high,ui.line)
	draw.fillrect(8,top,4,high,ui.cyan)
	if ui.small then ui.small:blitsprite(18,math.floor((h-28)/2),head_icon(title,icon)) end
	screen.print(54,math.floor((h-18*size*ui.size/100)/2),title,size,ui.text,0x0,__ALEFT,room-54)
	note = head_note(title,note)
	local x, small = 8+wide+14, ui.fit(0.78)
	if not note or note == title or room-x < 60 then return end
	slant(true)
	note = shorten(note,small,room-x)
	if note then screen.print(x,math.floor((h-18*small*ui.size/100)/2)+2,note,small,ui.dim,0x0,__ALEFT) end
	slant(false)
end
function ui.header(title, right, icon, note)
	if rt_trail then rt_trail(title) end
	ui.opened(title)
	ui.back()
	ui.bar(44)
	local rw = right and math.min(screen.textwidth(right,0.85),420) or 0
	ui.heading(title,44,LOGO_X-rw-(rw > 0 and 32 or 12),icon,note)
	if right then screen.print(LOGO_X-16,14,right,0.85,ui.cyan,0x0,__ARIGHT,420) end
end

-- What it runs on: the kind of console, once
local device = nil
function ui.device_forget() device = nil end
local function device_of()
	if device then return device end
	local m = tostring(hw.model()):lower()
	local tv, slim = m:find("tv",1,true) != nil or m:find("dolce",1,true) != nil, m:find("slim",1,true) != nil or m:find("2000",1,true) != nil
	local dir = "imgs/device/"
	device = {
		name = image.load(dir..(tv and "name_tv.png" or "name_vita.png")), wide = tv and 133 or 96,
		shape = image.load(dir..(tv and "tv.png" or slim and "vita2000.png" or "vita1000.png")),
		model = tv and "VTE-1000" or slim and "2000  LCD" or "1000  OLED",
		fw = tostring(__VERSION), cfw = files.exists("ur0:tai/boot_config.txt") and "Enso" or "HENkaku",
	}
	return device
end
-- A small plate, with a light on its edge
local function plate(x, y, w, h)
	draw.fillrect(x,y,w,h,ui.panel)
	draw.fillrect(x,y,w,h,ui.sel)
	draw.rect(x,y,w,h,ui.line)
	draw.fillrect(x,y,3,h,ui.cyan)
end
local function mid(cx, y, text, size, tint, w) screen.print(cx,y,text,ui.fit_width(text,size,w),tint,0x0,__ACENTER,w+4) end

-- Home page: the logo in the middle, its version on the left and the console on the right
function ui.home_header()
	if rt_trail then rt_trail("Home") end
	ui.main = true
	ui.back()
	ui.main = false
	draw.fillrect(0,0,960,70,ui.panel)
	draw.fillrect(0,70,960,2,ui.line)
	local w = 64 + 8 + 232
	ui.logo(math.floor(480-w/2),3,true)
	mid(75,8,T("RT_VERSION"),0.65,ui.dim,106)
	plate(20,27,110,34)
	mid(76,35,APP_RELEASE,1.0,ui.text,96)
	-- the console: its name and model, and the firmware on its screen
	local d = device_of()
	local pw = d.wide+152
	local x = 940-pw
	plate(x,6,pw,58)
	if d.name then d.name:blit(x+14,11) end
	mid(x+14+d.wide/2,41,d.model,0.7,ui.dim,d.wide)
	if d.shape then d.shape:blit(x+d.wide+27,9) end
	mid(x+d.wide+85,17,d.fw,0.8,ui.cyan,54)
	mid(x+d.wide+85,36,d.cfw,0.6,ui.text,54)
end

-- The same button does the same thing on every page:
--   X opens or confirms, the back button goes back, Triangle opens the card, Square is the second action of the row
--   (the footer says which), L and R change tab, START has the options of the page, SELECT the quick panel
-- keys: { {sprite, text}, ... }; start: true or a word, for the pages that have options
-- more: { pad, text, tint }, one more button, in the middle of what the others leave free
function ui.footer(keys, start, more)
	draw.fillrect(0,508,960,36,ui.panel)
	draw.fillrect(0,506,960,2,ui.line)
	ui.keys(keys,start and (start == true and T("RT_OPTIONS") or start) or nil,T("RT_QP"),more)
end
-- For the pages that write their buttons one above the other
function ui.panel_hint()
	input.pad(920,521,"select")
	screen.print(915,522,T("RT_QP"),1,ui.text,0x0,__ARIGHT)
	input.spot(780,512,180,32,"select")
end

-- The row of buttons at the bottom. When it is too long for the screen the text gets smaller
function ui.keys(keys, right, select_text, more)
	local size, wide = 0.9, 0
	repeat
		wide = 20
		for i=1, #keys do wide += 52 + screen.textwidth(keys[i][2],size) end
		if more then wide += 62 + screen.textwidth(more[2],size) end
		if right then wide += 55 + screen.textwidth(right,size) end
		if select_text then wide += 55 + screen.textwidth(select_text,size) end
		if wide > 950 then size -= 0.05 end
	until wide <= 950 or size < 0.5
	local left = draw_keys(keys,10,516,size)
	local x = 950
	if right then
		input.pad(x-35,516,"start")
		screen.print(x-40,518,right,size,ui.text,0x0,__ARIGHT)
		input.spot(x-44-screen.textwidth(right,size),506,48+screen.textwidth(right,size),38,"start")
		x -= 55 + screen.textwidth(right,size)
	end
	if select_text then
		input.pad(x-35,516,"select")
		screen.print(x-40,518,select_text,size,ui.text,0x0,__ARIGHT)
		input.spot(x-44-screen.textwidth(select_text,size),506,48+screen.textwidth(select_text,size),38,"select")
		x -= 55 + screen.textwidth(select_text,size)
	end
	if more then
		local w = 34+screen.textwidth(more[2],size)
		local at = math.max(left,math.floor((left+x-w)/2))
		input.pad(at,516,more[1])
		screen.print(at+34,518,more[2],size,more[3] or ui.text,0x0,__ALEFT)
		input.spot(at-6,506,w+12,38,more[1])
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
	input.row(x,y,w,h,selected)
	if not selected then return end
	draw.fillrect(x,y,w,h,ui.sel)
	draw.fillrect(x,y,4,h,ui.cyan)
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
	input.pad(10,y-1,"l")
	input.pad(930,y-1,"r")
	input.spot(0,y-12,380,42,"l")
	input.spot(580,y-12,380,42,"r")
end

-- A small light: green on, yellow turned off, orange when something is missing, only the ring when it is not installed
function ui.led(x, y, state)
	if state == "off" then
		draw.circle(x,y,6,ui.dim,20)
		draw.circle(x,y,4,ui.panel,20)
		return
	end
	local tint = (state == "on" and ui.green) or (state == "idle" and ui.red) or ui.orange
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

-- the sticks and the finger are already in here: scripts/input.lua
function ui.up() return buttons.up end
function ui.down() return buttons.down end
-- The back button counts when it is pressed, not while it stays down: the press that closes a page must not
-- close the one below too. ui.press: the buttons, ui.read: the same for the pages with the PS button
-- It is watched in buttons.read itself, so that dialogs and downloads, which read on their own, are counted too
local down, was_down, used, stale, last_read = false, false, false, false, os.clock()
local raw_read = buttons.read
function buttons.read(...)
	local now = os.clock()
	local r = raw_read(...)
	was_down, down, used = down, input.held(), false
	-- pressed while the app was busy and nobody was reading: it was meant for what was on the screen before
	if not down then stale = false
	elseif not was_down and now-last_read > 0.3 then stale = true end
	last_read = os.clock()
	return r
end
function ui.press()
	buttons.read()
	if buttons.released.select and quick_panel then quick_panel() end
end
function ui.read()
	ui.press()
	ps_button()
end
-- and one press answers once: a page that closes gives the control back in the same turn, and the one below asks too
function ui.cancel()
	if used or stale or not buttons.cancel or (was_down and down) then return false end
	used = true
	return true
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

-- A button in its frame, icon and text on the same middle line. x: its left side. Returns its width
function ui.button(x, y, h, key, text, tint)
	local size = ui.fit(0.95)
	local w = screen.textwidth(text,size)+66
	if x then
		draw.fillrect(x,y,w,h,ui.sel)
		draw.rect(x,y,w,h,tint or ui.cyan)
		if buttonskey then buttonskey:blitsprite(x+14,y+math.floor(h/2)-10,key) end
		input.spot(x,y-4,w,h+8,input.action(key))
		screen.print(x+42,y+math.floor(h/2-10*size*ui.size/100),text,size,ui.text)
	end
	return w
end
function ui.buttons(y, h, keys) -- a row of them, in the middle of the screen
	local wide = -16
	for i=1, #keys do wide += ui.button(nil,0,0,keys[i][1],keys[i][2])+16 end
	local x = math.floor(480-wide/2)
	for i=1, #keys do x += ui.button(x,y,h,keys[i][1],keys[i][2])+16 end
end

-- In place of os.message and os.dialog of the engine, whose windows let long texts out. mode 1: yes or no.
-- Returns 1 for yes. A text that is still too long scrolls
local engine_message = os.message
function ui.message(text, mode, title)
	text = tostring(text)
	if not ui.text or not draw_keys then return engine_message(text, mode) end
	sfx.play("done")
	local size, lines, step, most = 1.0
	repeat
		lines, step = ui.lines(text,size,790), math.floor(23*size*ui.size/100+0.5)	-- the console's font is taller than its size
		most = math.floor(340/step)
		if #lines > most then size -= 0.05 end
	until #lines <= most or size < 0.75
	local n = math.min(#lines,most)
	local wide = title and screen.textwidth(title,1.0)+70 or 320
	for i=1, #lines do wide = math.max(wide, screen.textwidth(lines[i],size)+70) end
	wide = math.min(wide,880)
	local top = title and 56 or 24
	local h = top + n*step + 78
	local x, y = 480-wide/2, math.floor(272-h/2)
	local keys = mode == 1 and { {saccept,T("YES")}, {scancel,T("NO")} } or { {saccept,"OK"} }
	local first, before = 1, ui.still
	ui.still = true
	local held = input.held
	ui.unroll(x,y,wide,h,ui.back)
	-- who holds the button that brought here has not answered yet
	buttons.interval(600,6)
	local answer
	while answer == nil do
		buttons.read()
		ui.back()
		input.cover()
		ui.window(x,y,wide,h)
		if title then
			draw.fillrect(x,y,wide,40,ui.sel)
			screen.print(480,y+11,title,1.0,ui.cyan,0x0,__ACENTER,wide-30)
		end
		for i=1, n do screen.print(480,y+top+(i-1)*step,lines[first+i-1],size,ui.text,0x0,__ACENTER) end
		if #lines > n then
			draw.fillrect(x+wide-10,y+top,4,n*step,ui.line)
			draw.fillrect(x+wide-10,y+top+n*step*(first-1)/#lines,4,n*step*n/#lines,ui.cyan)
		end
		draw.fillrect(x+16,y+h-62,wide-32,1,ui.line)
		ui.buttons(y+h-50,36,keys)
		screen.flip()
		if buttons.up and first > 1 then first -= 1 end
		if buttons.down and first+n <= #lines then first += 1 end
		if buttons.accept then answer = 1
		elseif buttons.cancel then answer = 0 end
	end
	ui.unroll(x,y,wide,h,ui.back,true)
	for i=1, 120 do if not held() then break end buttons.read() ui.back() screen.flip() end
	ui.still = before
	buttons.interval(10,6)
	return answer
end
function ui.dialog(text, title, mode) return ui.message(text, mode != nil and 1 or nil, title) == 1 end

-- Before anything that puts back, empties, deletes or takes away. what: the row that was chosen, more: what it is about
function ui.sure(what, more) return os.message(what.."?"..(more and more != "" and "\n\n"..more or ""),1) == 1 end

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
ui.anim = ini.read(__PATH_INI,"LOOK","anim","1") == "1"
local function glide(ms, f)
	if not ui.anim then return end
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
-- Every page chosen from another one opens from there, also those that know nothing about it: ui.open keeps where, and
-- the first header the page draws starts the movement. A page with a window of its own (ui.zoom) does it by itself
local opening, muted = nil, false
function ui.open(from, page)
	local before, paint, icon, note = opening, from.paint, ui.from_icon, ui.from_note
	ui.from_icon, ui.from_note = from.icon or icon, from.note
	local mine = { from = { x = from.x, y = from.y, w = from.w, h = from.h, paint = function ()
		local was = muted
		muted = true
		paint()
		muted = was
	end } }
	opening = mine
	page(mine.from)
	opening, ui.from_icon, ui.from_note = before, icon, note
	if mine.title then ui.zoom(mine.from,mine.title,true) end
end
function ui.opened(title)
	if not opening or opening.done or muted then return end
	opening.done, opening.title = true, title
	ui.zoom(opening.from,title)
end
function ui.open_forget() opening, muted, ui.from_icon, ui.from_note = nil, false, nil, nil end	-- a page left by the quick panel does not come back to who opened it

function ui.zoom(from, title, closing, to)
	if opening and not closing then opening.done = true end
	to = to or { x = 0, y = 0, w = 960, h = 544, tx = 54, ty = 10, ts = ui.fit(ui.HEAD) }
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

-- Position of the small icons in imgs/themes/<look>/icons.png. From 22 on they are drawn by scripts/icons.py
ICON = {
	install = 0, vita = 1, options = 2, quickmenu = 3, start = 4, screen = 5, speed = 6, memory = 7, file = 8, recovery = 9, language = 10,
	look = 11, files = 12, essential = 13, home = 14, controls = 15, network = 16, games = 17, system = 18, sound = 19, log = 20, disc = 21,
	refresh = 22, search = 23, store = 24, note = 25, warning = 26, guide = 27, news = 28, people = 29, bug = 30, size = 31,
	font = 32, wave = 33, music = 34, list = 35, check = 36, stack = 37, rocket = 38, trash = 39, box = 40, battery = 41,
	wrench = 42, flask = 43, broom = 44, usb = 45, shield = 46, sun = 47, cpu = 48, image = 49, eye = 50, lock = 51,
	save = 52, move = 53, plus = 54, psp = 55, cloud = 56, bluetooth = 57, sort = 58, exit = 59, phone = 60, card = 61,
	tiles = 62, fight = 63, path = 64, trophy = 65,
}

-- Title of a section inside a list: a small plate with its icon, and a line that closes it on the right
function ui.section(x, y, w, h, row)
	local size = ui.fit(0.92)
	local tx = ui.small and row.icon and 46 or 18
	local tw = math.min(screen.textwidth(row.head,size),w-tx-40)
	local pw, ph = tx+tw+18, math.min(h-4,34)
	local py = y+math.floor((h-ph)/2)
	draw.fillrect(x,py,pw,ph,color.new(6,12,24,235))
	draw.fillrect(x,py,pw,ph,ui.sel)
	draw.rect(x,py,pw,ph,ui.line)
	draw.fillrect(x,py,5,ph,ui.magenta)
	draw.fillrect(x+pw-3,py,3,ph,ui.cyan)
	draw.fillrect(x+pw,py+ph-2,w-pw-10,2,ui.line)
	if ui.small and row.icon then ui.small:blitsprite(x+12,py+math.floor((ph-28)/2),row.icon) end
	screen.print(x+tx,py+math.floor((ph-20*size*ui.size/110)/2),row.head,size,ui.cyan,0x0,__ALEFT,w-tx-40)
end

-- The icon of each entry of the menus, by the name of its text; the others say theirs, or have the one of their section
local ROW_ICON = {
	RT_H_PLUGINS = "vita", RT_H_APPS = "tiles", RT_H_CONSOLE = "system", RT_H_SETTINGS = "options", RT_GAMES = "games", RT_PSP_TITLE = "psp", RT_CK = "warning", RT_CF = "fight", RT_KEYS = "controls", RT_WAVE = "wave", MENU_PSVITA_INSTALL_PLUGINS = "store",
	MENU_TITLE_LANGUAGE = "language", MENU_TITLE_LANG_ONLINE = "language", MENU_TITLE_PLUGINS_ONLINE = "refresh", RT_QP_CHANGES = "log", RT_NEWS_LOG = "news", RT_NEWS_CAT = "news", MENU_EXTRAS_QUICKMENU_PLUS = "options",
	RT_GL = "rocket", RT_TM = "refresh", RT_FN = "search", RT_VIEW = "store", RT_APPS_PLUGINS = "box", MENU_PSVITA_CHECK_ONLINE_PLUGINS = "refresh", UNINSTALLP_TITLE = "list", RT_H_CHECK = "warning", RT_PF = "stack", RT_H_CONFIG = "file",
	RT_APPS = "tiles", RT_AM = "games", RT_AM_NOTHING = "eye", RT_PSP = "psp", RT_PBP = "install", RT_ADR = "disc",
	RT_TK_SAVES = "trophy", RT_CARE = "wrench", RT_S_SCREEN = "sun", RT_S_START = "start", RT_QUICKMENU = "quickmenu", RT_TF = "note", RT_TK_SPEED = "speed", RT_ZK_REPORT = "recovery", RT_TK_LOGS = "log", RT_KNOW = "guide",
	MENU_SETTINGS_CHANGE_LANGUAGE = "language", RT_SET_SIZE = "size", MENU_SETTINGS_CHANGE_FONT = "font", RT_SET_THEME = "look", RT_SET_HOME = "home", RT_SET_WAVE = "wave", RT_SFX = "sound", RT_SET_INTRO = "start",
	RT_H_UPDATES = "refresh", RT_H_MORE = "options", RT_NEWS = "news", RT_RP = "bug", RT_CR = "people", RT_NOTES = "note", RT_DV = "vita", RT_DV_FILTER = "sort", RT_DV_MODEL = "psp", RT_QP = "rocket",
	RT_W_PLUGINS = "vita", RT_W_APPS = "tiles", RT_UP_CHANGE = "news", RT_SET_LAB = "flask", RT_SET_OLD = "log", RT_SET_FIX = "wrench", RT_SET_WARNING = "warning", MENU_SETTINGS_LANG_ONLINE = "language", RT_ALL = "install", RT_SET_CACHE = "trash",
	RT_CARE_STATE = "battery", RT_CARE_JUNK = "trash", RT_CLEAN = "broom", RT_CARE_GUARDS = "shield", RT_CARE_ALL = "check", RT_CARE_G_WHAT = "guide", RT_CARE_G_NONE = "check", RT_CF_NONE = "check", RT_CK_OK = "check", RT_CK_LAUNCHER = "home",
	RT_AM_SAVE_BACKUP = "save", RT_AM_SAVE_RESTORE = "refresh", RT_TK_ALL = "save", RT_PLAY_ALL = "eye", RT_ANIM_CHOOSE = "image", RT_ANIM_TITLE = "image", RT_SOUND_CHOOSE = "music", CUSTOMBOOTSPLASH_TITLE = "image",
	RT_PS = "recovery", HUB_RESTORE = "refresh", RT_VIEW_LAST = "eye", MENU_EXTRAS_RESET_CONFIG = "trash", RT_BOOT_PLUGINS = "cpu", RT_BOOT_RESTORE = "refresh", RT_BOOT_EMPTY = "eye", RT_PF_NEW = "plus",
	MENU_EXTRAS_DOWNLOAD_TSV = "install", MENU_EXTRAS_PKGJ_TITLE = "options", RT_QL_ADD = "plus", RT_QL_TYPE = "note", RT_QL_SORT = "sort", RT_QL_EMPTY = "eye", RT_QM_BUTTONS = "tiles", RT_QM_OPTIONS = "options", HUB_STATE = "check",
	RT_RP_NEW = "phone", RT_RP_READ = "eye", RT_RP_SEND = "cloud", RT_RP_DIARY = "log", RT_SS_MODE = "screen", RT_SS_PS1 = "disc", RT_SS_FILTER = "wave", RT_SS_UNLOCK = "lock", RT_WAVE_CUSTOM = "look",
	RT_TF_BACK = "refresh", RT_TF_FIELD = "plus", RT_TF_LINES = "list", RT_TF_NONE = "eye", RT_TK_NOLOGS = "eye", RT_VPN_FREE = "essential", RT_VPN_HOW = "guide", RT_VPN_NONE = "eye", RT_YM_ON = "start", RT_YM_SWAP = "move", RT_YM_BORN = "memory",
	RT_CPU_N_ENABLE = "start", RT_CPU_N_CPU = "cpu", RT_CPU_N_CACHE = "memory", RT_CPU_N_LOG = "log", RT_CPU_OFFSET = "options", RT_CPU_BENCH = "speed", RT_CPU_CLOCKS = "log", RT_CPU_PROBE = "search",
	RT_VB_N_NIGHT = "eye", RT_VB_N_LEVEL = "sun", RT_VB_N_RED = "look", RT_VB_N_GREEN = "look", RT_VB_N_BLUE = "look", RT_VB_N_DIM = "battery", RT_NEWS_LOG = "log", RT_NEWS_LAST = "news", RT_NEWS_OLD = "box",
}
local PLAIN_ICON = { PSP = "psp", Sharpscale = "screen", AnalogsEnhancer = "controls", QuickMenuReborn = "quickmenu", ["TAI ZEPPELIN FRONTBERICHT"] = "recovery", ["Custom Warning"] = "warning", PKGj = "store", SD2Vita = "memory", StorageMgr = "options", YAMT = "move", VPN = "shield", QuickLauncher = "rocket", ["AutoPlugin Rt:3"] = "vita", ["config.txt"] = "file", ["boot_config.txt"] = "cpu", ["Vita Turbo VPN"] = "shield", LinuxOnVita = "system" }
local by_text, by_lang, notes = {}, nil, {}
-- Pages whose words are not under their own name with _D or _DESC
local NOTES = { MENU_PSVITA_INSTALL_PLUGINS = "HUB_MENU_DESC", UNINSTALLP_TITLE = "HUB_MANAGER_DESC", RT_APPS_PLUGINS = "RT_IN_DESC", RT_CK = "RT_H_CHECK_D", MENU_TITLE_LANGUAGE = "MENU_SETTINGS_CHANGE_LANGUAGE_DESC", RT_PSP_TITLE = "RT_PSP_DESC" }
local function read_names()
	if by_lang == __LANG then return end
	by_text, by_lang, notes = {}, __LANG, {}
	for key, name in pairs(ROW_ICON) do
		by_text[T(key)] = ICON[name]
		-- two names can be the same word: the one that has a note keeps it
		notes[T(key)] = rawget(LANGUAGE,NOTES[key] or "") or rawget(LANGUAGE,key.."_D") or rawget(LANGUAGE,key.."_DESC") or notes[T(key)]
	end
	for name, key in pairs({ PSP = "RT_H_PSP_D", SD2Vita = "RT_SD_MENU_DESC", StorageMgr = "RT_TK_MGR_D", YAMT = "RT_TK_YAMT_D", QuickLauncher = "RT_QL_DESC", VPN = "RT_VPN_DESC", PKGj = "MENU_EXTRAS_INSTALL_DESC_DOWNLOAD_TSV" }) do
		notes[name] = rawget(LANGUAGE,key)
	end
end
function ui.icon_of(text)
	read_names()
	return by_text[text] or PLAIN_ICON[text] and ICON[PLAIN_ICON[text]]
end
function ui.note_of(text)
	read_names()
	return notes[text]
end

-- ON or OFF, the same everywhere. x: its right side, y: its middle
function ui.switch(x, y, on)
	local tint = on and ui.green or ui.red
	draw.fillrect(x-58,y-12,58,24,on and color.new(16,84,44) or color.new(84,22,32))
	draw.rect(x-58,y-12,58,24,tint)
	draw.fillrect(on and x-14 or x-55,y-9,11,18,tint)
	screen.print(on and x-36 or x-21,y-8,on and "ON" or "OFF",0.75,color.white,0x0,__ACENTER)
end

-- A bar from the least to the most, with - and + at its ends and the number beside it. When it goes below zero it
-- fills from the middle. x: its right side, y: its middle
function ui.slider(x, y, bar, tint, on)
	local from, to, now = bar[1], bar[2], bar[3]
	local x1, w = x-262, 200
	local function at(v) return x1+math.floor(w*(v-from)/(to-from)) end
	local zero = from < 0 and at(0) or x1
	screen.print(x1-16,y-10,"-",1.0,on and ui.text or ui.dim,0x0,__ACENTER)
	screen.print(x1+w+16,y-10,"+",1.0,on and ui.text or ui.dim,0x0,__ACENTER)
	draw.fillrect(x1,y-4,w,8,ui.sel)
	local a, b = math.min(zero,at(now)), math.max(zero,at(now))
	if b > a then draw.fillrect(a,y-4,b-a,8,tint) end
	if from < 0 then draw.fillrect(zero-1,y-9,2,18,ui.dim) end
	draw.fillrect(at(now)-4,y-10,8,20,on and color.white or tint)
	screen.print(x,y-9,(from < 0 and now > 0 and "+" or "")..now,0.85,on and ui.text or ui.dim,0x0,__ARIGHT)
end

-- The words that say how something is, each with its colour, the same in every page: green for what is there and works,
-- red for off, orange for half there, magenta for what waits for an update, grey for what is not there
local STATE = { HUB_STATE_ON = "green", HUB_STATE_ON_SHORT = "green", HUB_LINE_OFF = "red", HUB_STATE_PART = "orange", HUB_STATE_OFF = "dim", LANG_FILE_UPDATE = "magenta", LANG_FILE_NEW = "cyan" }
function ui.state_of(text)
	for key, tint in pairs(STATE) do if text == T(key) then return ui[tint] end end
end
-- A word in a box of its colour. x: its right side, y: the top of the word. Gives back how wide it is
function ui.chip(x, y, text, size, tint, width)
	text = tostring(text)
	size = ui.fit(size or 0.8)
	local w = math.min(screen.textwidth(text,size),(width or 200)-16)+16
	local h = math.floor(22*size*ui.size/100)+6
	draw.fillrect(x-w,y-4,w,h,color.new(6,12,24))
	draw.rect(x-w,y-4,w,h,tint)
	draw.fillrect(x-w,y-4,4,h,tint)
	screen.print(x-7,y,text,size,tint == ui.dim and ui.text or tint,0x0,__ARIGHT,w-14)
	return w
end

-- One of several: a ring, full for the one that is chosen. x, y: its middle
function ui.radio(x, y, on)
	draw.circle(x,y,10,on and ui.green or ui.dim,28)
	draw.circle(x,y,8,color.new(8,14,30),28)
	if on then draw.circle(x,y,5,ui.green,24) end
end
-- Around the ones of which only one can be chosen
function ui.choice(x, y, w, h)
	draw.fillrect(x,y,w,h,color.new(255,176,32,16))
	draw.rect(x,y,w,h,ui.amber)
end
-- Any of several: a box with a mark
function ui.check(x, y, on)
	local tint = on and ui.green or ui.dim
	draw.fillrect(x-9,y-9,18,18,tint)
	draw.fillrect(x-7,y-7,14,14,color.new(8,14,30))
	if on then draw.fillrect(x-4,y-4,8,8,tint) end
end

-- The stamp on what is still being tried, a little crooked. y: the middle of the line
ui.DEV = 54
function ui.dev(x, y)
	ui.stamp = ui.stamp or image.load("imgs/dev.png")
	if ui.stamp then ui.stamp:blit(math.floor(x),math.floor(y)-16) end
end
-- A name, and the stamp after it
-- Road signs: 1 conflict (no entry), 2 possible conflict (yellow triangle)
function ui.sign(x, y, kind) if ui.signs then ui.signs:blitsprite(x,y,kind-1) end end
function ui.titled(x, y, text, size, tint, width, lab)
	if lab then width -= ui.DEV+10 end
	screen.print(x,y,text,size,tint,0x0,__ALEFT,width)
	if lab then ui.dev(x+math.min(screen.textwidth(text,size),width)+8,y+math.floor(9*size*ui.size/100)) end
end

-- Generic menu. items: a table or a function that builds it, each { text, desc, value, funct } or { head, icon } for the title of a section
-- The names, and in the panel at the bottom what the chosen one does. Only what is wrong is said on the row itself
local ROW = 47
-- opts: right (what the header says at its right), sel (the row to start from)
-- of a row: square = { word, funct } the square button, say = what is wrong with it, in red in the place of desc
-- An option with several choices: left and right take the next one, X opens a window with all of them (ui.pick)
-- A colour shown as it is: a plate of it, and its code written with it (on a light plate when it is too dark to be read).
-- hex: "00FFCC"
function ui.hex(hex)
	local r, g, b = hex:match("^(%x%x)(%x%x)(%x%x)$")
	r, g, b = tonumber(r,16), tonumber(g,16), tonumber(b,16)
	return color.new(r,g,b), r*0.3+g*0.59+b*0.11 < 75
end
function ui.swatch(x, y, w, h, hex)
	draw.fillrect(x,y,w,h,ui.hex(hex))
	draw.rect(x-1,y-1,w+2,h+2,color.new(255,255,255,150))
end
-- right: where it ends. Gives back where it starts
function ui.hexcode(right, y, hex, size)
	local tint, dark = ui.hex(hex)
	local w = math.floor(screen.textwidth("#"..hex,size))
	if dark then draw.fillrect(right-w-14,y-2,w+14,math.floor(24*size)+4,color.new(225,232,240)) right -= 7 end
	screen.print(right-w,y,"#"..hex,size,tint)
	return right-w-(dark and 7 or 0)
end

-- names: what each is called, at: the one in use, pick(i): takes one, tints: a colour or two beside each
function ui.several(it, names, at, pick, tints)
	it.names, it.at, it.pick, it.tints = names, at, pick, tints
	it.value = it.value or names[at]
	it.step = function (way) pick((at-1+way) % #names + 1) end
	return it
end
function ui.pick(it, behind)
	if not it.names then it.step(1) return end
	local n = popup_menu(it.text,it.names,behind,{ at = it.at, tints = it.tints })
	if n and n != it.at then it.pick(n) end
end

function ui.menu(title, items, opts)
	opts = opts or {}
	local build = type(items) == "function" and items or function () return items end
	local list = build()
	local limit = 8
	local scroll = newScroll(list,limit)
	for _=2, opts.sel or 1 do scroll:down() end
	buttons.interval(10,6)
	local function icon_of(n) -- its own, or the one of its section
		local it = list[n]
		local mine = it and (it.icon or ui.icon_of(it.text))
		if mine then return mine end
		for i=n, 1, -1 do if list[i] and list[i].head then return list[i].icon end end
	end
	-- one with an icon: all the names start at the same place
	local function names_at()
		for i=1, #list do if not list[i].head and (list[i].hex or icon_of(i)) then return 80 end end
		return list[1] and list[1].head and 66 or 40
	end
	local function panel()
		local it = list[scroll.sel]
		if not it or it.head then return end
		draw.fillrect(20,448,920,54,ui.panel)
		draw.fillrect(20,448,920,1,ui.line)
		draw.fillrect(20,448,3,54,ui.cyan)
		local icon = icon_of(scroll.sel)
		local x = 36
		if it.hex then ui.swatch(35,460,30,30,it.hex) x = 80
		elseif ui.small and icon then ui.small:blitsprite(34,461,icon) x = 76 end
		local text = it.desc and tostring(it.desc) or it.text or ""
		local size = ui.fit(0.85)
		while size > 0.6 and #ui.lines(text,size,924-x) > (it.hex and 1 or 2) do size -= 0.05 end
		local lines = math.min(#ui.lines(text,size,924-x),2)
		if lines < 2 and it.desc then
			screen.print(x,454,it.text or "",ui.fit(0.8),ui.cyan,0x0,__ALEFT,700)
			if it.hex then ui.hexcode(925,454,it.hex,ui.fit(0.85))
			elseif it.value then screen.print(925,454,tostring(it.value),ui.fit(0.8),ui.dim,0x0,__ARIGHT,200) end
			screen.print(x,477,text,size,ui.text,0x0,__ALEFT,924-x)
		else ui.wrap(x,475-lines*math.floor(21*size*ui.size/100+0.5)/2,text,size,ui.text,__ALEFT,924-x,2) end
	end
	local function paint()
		ui.header(title, type(opts.right) == "function" and opts.right() or opts.right or #list > limit*2 and "L / R" or nil)
		draw.fillrect(20,56,920,limit*ROW+4,ui.panel)	-- the background does not cross the words
		local y = 58
		local x = names_at()
		-- the rows with the same letter in box are in one frame: only one of them can be chosen
		for i=scroll.ini, scroll.lim do
			local b = list[i] and list[i].box
			if b and (i == scroll.ini or list[i-1].box != b) then
				local n = 1
				while i+n <= scroll.lim and list[i+n] and list[i+n].box == b do n += 1 end
				ui.choice(14,58+(i-scroll.ini)*ROW-1,930,n*ROW-1)
			end
		end
		for i=scroll.ini, scroll.lim do
			local it = list[i]
			if it and it.head then ui.section(20,y+6,920,ROW-10,it)
			elseif it then
				ui.row(20,y,920,ROW-4,i == scroll.sel)
				local pic = icon_of(i)
				if it.hex then ui.swatch(41,y+10,24,24,it.hex)
				elseif it.paint then it.paint(41,y+5)
				elseif it.sign then ui.sign(41,y+11,it.sign)
				elseif ui.small and pic then ui.small:blitsprite(38,y+8,pic,i == scroll.sel and 255 or 190) end
				local vw = it.on != nil and 58 or it.value and math.min(screen.textwidth(tostring(it.value),0.9),360) or 0
				if it.step and i == scroll.sel then vw += 40 end
				if it.bar then vw = 330 end
				local room = vw > 0 and 890-vw-x or 850
				local name = it.paint and "" or it.text or ""
				if it.mark then vw = 40 room = (it.plate and 600 or 850)-x end
				if it.plate then -- its colour, large, with the code
					ui.swatch(785,y+9,100,26,it.hex)
					ui.hexcode(770,y+12,it.hex,0.9)
				end
				local under = it.say or it.sub
				screen.print(x,y+(under and 2 or 12),name,ui.fit(1.0),it.tint or ui.text,0x0,__ALEFT,room)
				if it.tag then -- a small label after the name
					local tx = x+screen.textwidth(name,ui.fit(1.0))+14
					local w = screen.textwidth(it.tag,ui.fit(0.6))+14
					if tx+w < 890-vw then
						draw.rect(tx,y+13,w,18,ui.cyan)
						screen.print(tx+7,y+16,it.tag,ui.fit(0.6),ui.cyan)
					end
				end
				if it.dev then ui.dev(x+screen.textwidth(name,ui.fit(1.0))+10,y+21) end
				if it.sub then screen.print(x,y+25,it.sub,ui.fit(0.72),ui.dim,0x0,__ALEFT,room)
				elseif under then
					screen.print(x+8,y+25,(tostring(under):gsub("%s*\n%s*"," ")),ui.fit(0.72),ui.red,0x0,__ALEFT,room)
					draw.fillrect(x,y+26,3,14,ui.red)
				end
				if it.mark then ui[it.mark](915,y+math.floor((ROW-4)/2),it.picked)
				elseif it.on != nil then ui.switch(925,y+math.floor((ROW-4)/2),it.on)
				elseif it.bar then ui.slider(925,y+math.floor((ROW-4)/2),it.bar,it.tint or ui.cyan,i == scroll.sel)
				elseif it.step and i == scroll.sel then
					screen.print(925,y+12,">",0.9,ui.magenta,0x0,__ARIGHT)
					screen.print(905,y+12,tostring(it.value),0.9,ui.cyan,0x0,__ARIGHT,340)
					screen.print(905-vw+20,y+12,"<",0.9,ui.magenta,0x0,__ARIGHT)
				elseif it.value and (it.chip or ui.state_of(it.value)) then ui.chip(925,y+12,it.value,0.85,it.chip or ui.state_of(it.value),360)
				elseif it.value then screen.print(925,y+12,tostring(it.value),0.9,ui.cyan,0x0,__ARIGHT,360) end
			end
			y += ROW
		end
		ui.scrollbar(58,limit*ROW,scroll,limit)
		panel()
		local it = list[scroll.sel]
		local keys = { {scancel,T("STRING_BACK")} }
		if it and (it.funct or it.step) then keys[2] = {saccept,it.key or it.names and T("RT_CHOOSE") or (it.step or it.on != nil) and T("RT_CHANGE") or T("RT_OPEN")} end
		if it and it.square then keys[#keys+1] = {__SQUARE,it.square[1]} end
		if it and it.triangle then keys[#keys+1] = {__TRIANGLE,it.triangle[1]} end
		if opts.triangle then keys[#keys+1] = {__TRIANGLE,opts.triangle[1]} end	-- for the whole page
		ui.footer(keys,opts.start != nil)
	end
	-- L and R: the first entry of the section before or after
	local function jump(step)
		local firsts, here = {}, 0
		for i=1, #list do
			if list[i].head and list[i+1] then firsts[#firsts+1] = i+1 end
			if i == scroll.sel then here = #firsts end
		end
		if #firsts < 2 then return end
		local to = firsts[(here-1+step) % #firsts + 1]
		scroll.ini = math.max(1, math.min(to-1, #list-limit+1))
		scroll.lim = math.min(scroll.ini+limit-1, #list)
		scroll.sel = to
	end
	while true do
		ui.read()
		paint()
		screen.flip()

		if ui.up() then scroll:up() end
		if ui.down() then scroll:down() end
		if buttons.released.l then jump(-1) elseif buttons.released.r then jump(1) end
		-- an option: left and right choose, a switch turns with them too
		local now = list[scroll.sel]
		local way = buttons.released.left and -1 or buttons.released.right and 1 or 0
		if way != 0 and now and (now.step or now.on != nil) then
			if now.step then now.step(way) elseif now.on != (way == 1) then now.funct(now) end
			list = build()
		end
		if ui.cancel() then return end
		if buttons.accept and list[scroll.sel] and list[scroll.sel].step then
			ui.pick(list[scroll.sel],paint)
			list = build()
		elseif buttons.accept and list[scroll.sel] and list[scroll.sel].funct then
			local it = list[scroll.sel]
			ui.open({ x = 20, y = 58+(scroll.sel-scroll.ini)*ROW, w = 920, h = ROW-4, icon = icon_of(scroll.sel), note = it.desc, paint = paint },function (from) it.funct(it,from) end)
			local sel, ini, lim = scroll.sel, scroll.ini, scroll.lim
			list = build()
			scroll = newScroll(list,limit)
			if lim <= #list then scroll.sel, scroll.ini, scroll.lim = sel, ini, lim scroll:settle() end
			if #list == 0 then return end
		elseif buttons.released.square and list[scroll.sel] and list[scroll.sel].square then
			list[scroll.sel].square[2](list[scroll.sel])
			local sel, ini, lim = scroll.sel, scroll.ini, scroll.lim
			list = build()
			scroll = newScroll(list,limit)
			if lim <= #list then scroll.sel, scroll.ini, scroll.lim = sel, ini, lim scroll:settle() end
			if #list == 0 then return end
		end
		if opts.triangle and buttons.released.triangle then opts.triangle[2]() end
		if list[scroll.sel] and list[scroll.sel].triangle and buttons.released.triangle then
			-- it may change place: it says by how many rows, and stays the one that is chosen
			local by = list[scroll.sel].triangle[2](list[scroll.sel]) or 0
			local sel, ini, lim = scroll.sel, scroll.ini, scroll.lim
			list = build()
			scroll = newScroll(list,limit)
			if lim <= #list then scroll.sel, scroll.ini, scroll.lim = sel, ini, lim scroll:settle() end
			for _=1, math.abs(by) do if by > 0 then scroll:down() else scroll:up() end end
		end
		if opts.start and buttons.start then opts.start() list = build() scroll = newScroll(list,limit) end
		vol_mp3()
	end
end

-- Pictures are read once and only when they come on screen
local pictures, npictures = {}, 0
-- Before something that needs memory, as installing a big app: every picture is given back, and read again when it is drawn
function ui.free()
	pictures, npictures = {}, 0
	if home_free then home_free() end
	collectgarbage("collect")
	collectgarbage("collect")
end
function ui.picture_forget(path, w) pictures[path..w] = nil end	-- it has been downloaded, or is another one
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
