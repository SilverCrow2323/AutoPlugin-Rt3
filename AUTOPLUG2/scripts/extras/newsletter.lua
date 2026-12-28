--[[
	AutoPlugin Rt - Rt:Newsletter, its pages. And the two windows of the first start.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]
NEWS_BY = "Sir Pips aka SilverCrow23 [SPDW Factory]"
local list, heads = nil, {}

function news_list()
	if not list then list = news_load() end
	return list
end
-- Title and the line below it
local function head_of(it)
	local key = it.id..it.rev..__LANG
	if not heads[key] then
		local t = (news_text(it) or ""):gsub("\r","")
		local title, rest = t:match("^#%s*([^\n]+)\n+(.*)$")
		heads[key] = { title = title or it.id, line = rest and rest:match("^([^\n]+)") or "", text = rest or t }
	end
	return heads[key]
end
local function icon_of(it, side) return ui.picture(it.icon,side,side) or ui.picture("imgs/nocover.png",side,side) end
local function kind_of(it) return T("RT_NEWS_"..it.kind) end
local function date_of(it) local y, m, d = it.date:match("(%d+)%-(%d+)%-(%d+)") return d.."/"..m.."/"..y end

local function read_of(it) return ini.read(__PATH_INI,"NEWS",it.id,"") == tostring(it.rev) end
local unread = nil
function news_unread()
	if not unread then
		unread = 0
		for i=1, #news_list() do if not read_of(list[i]) then unread += 1 end end
	end
	return unread
end
local function mark(it) if it.know then return end ini.write(__PATH_INI,"NEWS",it.id,tostring(it.rev)) unread = nil end

-- The pictures of a page are downloaded once
local function pictures(text)
	if not wlan.isconnected() then return end
	local before = onNetGetFile
	onNetGetFile = nil
	for name in text:gmatch("%(screenshots/([%w%-_%.]+)%)") do
		if not files.exists(screenshots..name) and not files.exists("screenshots/"..name) then
			http_file(string.format("https://raw.githubusercontent.com/%s/%s/master/screenshots/%s",APP_REPO,APP_PROJECT,name),screenshots..name)
		end
	end
	onNetGetFile = before
end

local WIN = { x = 16, y = 10, w = 928, h = 524, tx = 112, ty = 24, ts = 1.3 }
local HEAD, FOOT = 92, 38
-- shelf: another list to read, instead of the news
function news_open(at, from, shelf)
	local pages = shelf or news_list()
	local it = pages[at]
	if not it then return at end
	local before = ui.still
	ui.still = true
	from = from or { x = 330, y = 230, w = 300, h = 60, paint = ui.back }
	ui.zoom(from,head_of(it).title,false,WIN)
	local rows, scroll, most = {}, 0, 0
	local function paint()
		local x, y, w = WIN.x, WIN.y, WIN.w
		ui.back()
		draw.fillrect(x,y,w,WIN.h,color.new(6,10,20,235))
		ui.box(x,y,w,WIN.h)
		doc_page.paint(rows,scroll,x+12,y+HEAD,w-24,WIN.h-HEAD-FOOT)
		draw.fillrect(x,y,w,HEAD,color.new(8,14,28))
		draw.fillrect(x,y+WIN.h-FOOT,w,FOOT,color.new(8,14,28))
		draw.fillrect(0,0,960,y,color.new(4,8,16))	-- pictures half way out go past the window too
		draw.fillrect(0,y+WIN.h,960,544-y-WIN.h,color.new(4,8,16))
		draw.fillrect(x,y+HEAD-3,w,2,ui.line)
		ui.frame(x,y,w,WIN.h,ui.cyan)
		local icon = icon_of(it,72)
		if icon then icon:blit(x+12,y+9) end
		local title = head_of(it).title
		screen.print(x+98,y+12,title,ui.fit_width(title,1.3,w-120),ui.text,0x0,__ALEFT,w-120)
		if it.kind == "LAB" then ui.dev(x+w-66,y+60) end
		screen.print(x+98,y+42,it.know and T("RT_KNOW") or date_of(it).."   "..kind_of(it),0.9,ui.cyan,0x0,__ALEFT,w-120)
		screen.print(x+98,y+65,NEWS_BY,0.8,ui.dim,0x0,__ALEFT,w-120)
		most = doc_page.bar(rows,scroll,x,w,y+HEAD,WIN.h-HEAD-FOOT)
		draw_keys({ {scancel,T("STRING_BACK")} },x+14,y+WIN.h-30)
		if #pages > 1 then screen.print(x+w-14,y+WIN.h-28,"L / R    "..at.." / "..#pages,0.85,ui.dim,0x0,__ARIGHT) end
	end
	local function load()
		it = pages[at]
		rows, scroll = {}, 0
		paint()
		ui.wait(T("STRING_PLEASE_WAIT"))
		pictures(head_of(it).text)
		rows = doc_page.rows(head_of(it).text,"news/")
		mark(it)
	end
	load()
	buttons.interval(10,6)
	while true do
		ui.press()
		paint()
		screen.flip()
		scroll = doc_page.scroll(scroll,most)
		local to = buttons.released.l and at-1 or buttons.released.r and at+1 or at
		if to != at and pages[to] then
			at = to
			load()
		end
		if ui.cancel() then
			ui.zoom(from,head_of(it).title,true,WIN)
			ui.still = before
			return at
		end
		vol_mp3()
	end
end

function news_page(from)
	if from and from.paint then ui.zoom(from,T("RT_NEWS")) end
	local limit, scroll = 4, newScroll(news_list(),4)
	buttons.interval(10,6)
	local function paint()
		ui.header(T("RT_NEWS"),scroll.sel.." / "..#news_list())
		for i=scroll.ini, scroll.lim do
			local it = news_list()[i]
			if it then
				local y = 58+(i-scroll.ini)*110
				local head = head_of(it)
				draw.fillrect(20,y,908,102,ui.panel)
				if i == scroll.sel then draw.fillrect(20,y,908,102,ui.sel) end
				ui.frame(20,y,908,102,i == scroll.sel and ui.cyan or ui.line)
				local icon = icon_of(it,80)
				if icon then icon:blit(32,y+11) end
				if it.kind == "LAB" then ui.dev(866,y+80) end
				local new = not read_of(it) and T("RT_NEWS_NEW") or nil
				local nw = new and screen.textwidth(new,0.7)+18 or 0
				if new then
					draw.fillrect(916-nw,y+10,nw,20,ui.magenta)
					screen.print(916-nw/2,y+13,new,0.7,color.black,0x0,__ACENTER,nw-4)
				end
				screen.print(128,y+9,head.title,ui.fit_width(head.title,1.1,770-nw),i == scroll.sel and ui.cyan or ui.text,0x0,__ALEFT,770-nw)
				screen.print(128,y+34,date_of(it).."   "..kind_of(it).."   "..NEWS_BY,ui.fit(0.75),ui.dim,0x0,__ALEFT,780)
				ui.wrap(128,y+57,head.line,ui.fit(0.85),ui.text,__ALEFT,it.kind == "LAB" and 720 or 770,2)
			end
		end
		ui.scrollbar(58,limit*110,scroll,limit)
		ui.footer({ {scancel,T("STRING_BACK")}, {saccept,T("RT_OPEN")} },T("STRING_CLOSE"))
	end
	while true do
		ui.read()
		paint()
		screen.flip()
		if ui.up() then scroll:up() end
		if ui.down() then scroll:down() end
		if ui.cancel() then return end
		if buttons.start then exit_bye_bye() end
		if buttons.accept and news_list()[scroll.sel] then
			local at = news_open(scroll.sel,{ x = 20, y = 58+(scroll.sel-scroll.ini)*110, w = 908, h = 102, paint = paint })
			while scroll.sel < at do scroll:down() end
			while scroll.sel > at do scroll:up() end
			buttons.interval(10,6)
		end
		vol_mp3()
	end
end

-- The latest one opens by itself, once
local shown = nil
local function open_latest()
	local it = news_list()[1]
	if not it or shown == it.id..it.rev or read_of(it) then return end
	shown = it.id..it.rev
	news_open(1)
end
function news_start() open_latest() end
function news_poll() -- the thread has found some
	if not files.exists(UPDATES.."news.txt") then return end
	files.delete(UPDATES.."news.txt")
	list, unread = nil, nil
	open_latest()
end

-- Guides and know-how: know/index.txt has their names, know/<LANGUAGE>/ the pages
function know_list()
	local out = {}
	for id in files.read("know/index.txt"):gmatch("[%w%-]+") do out[#out+1] = { id = id, rev = 1, know = true, icon = "news/images/app.png" } end
	return out
end
function know_menu()
	local shelf = know_list()
	ui.menu(T("RT_KNOW"), function ()
		local items = {}
		for i=1, #shelf do
			items[i] = { text = head_of(shelf[i]).title, desc = head_of(shelf[i]).line, funct = function (_, from) news_open(i, from, shelf) end }
		end
		return items
	end)
end

-- A window with a title and paragraphs, as high as they need, at a size that fits. keys: { {sprite, text, name of the button}, ... }
function text_window(title, parts, keys)
	local w, size = 800, 0.95
	local heads, lines, step, total
	repeat
		heads = ui.lines(title,1.1,w-60)
		step = math.floor(23*size*ui.size/100+0.5)
		lines, total = {}, 0
		for i=1, #parts do
			lines[i] = ui.lines(parts[i],size,w-60)
			total += #lines[i]*step + 10
		end
		if total > 370 then size -= 0.05 end
	until total <= 370 or size < 0.55
	local top = #heads*math.floor(23*ui.size/100+0.5)+22
	local h = top+total+72
	local x, y = 480-w/2, math.floor(272-h/2)
	buttons.interval(10,6)
	while true do
		ui.read()
		ui.back()
		ui.window(x,y,w,h)
		draw.fillrect(x,y,w,top-6,ui.sel)
		ui.wrap(480,y+9,title,1.1,ui.cyan,__ACENTER,w-60)
		local ty = y+top+4
		for i=1, #parts do
			for k=1, #lines[i] do
				screen.print(x+30,ty,lines[i][k],size,parts.amber == i and ui.amber or ui.text,0x0,__ALEFT)
				ty += step
			end
			ty += 10
		end
		draw.fillrect(x+16,y+h-60,w-32,1,ui.line)
		ui.buttons(y+h-49,36,keys)
		screen.flip()
		for i=1, #keys do if buttons[keys[i][3]] then return keys[i][3] end end
	end
end

function warning_page()
	local parts = { amber = 6 }
	for i=1, 6 do parts[i] = T("RT_WARN_"..i) end
	if text_window(T("RT_WARN_TITLE"),parts,{ {saccept,T("RT_WARN_OK"),"accept"}, {__SQUARE,T("RT_WARN_HIDE"),"square"} }) == "square" then ini.write(__PATH_INI,"WARNING","hide","1") end
end

-- Asked once: also what is still being tried?
-- The first time: the few choices that change what is seen, all in one window. The same ones are in Settings & About
function first_page()
	if ini.read(__PATH_INI,"LOOK","first","") != "" then return end
	ini.write(__PATH_INI,"LOOK","first","1")
	local lab, old, up, fix = ini.read(__PATH_INI,"LOOK","lab","0") == "1", ini.read(__PATH_INI,"LOOK","old","0") == "1", __UPDATE == 1, __AUTO == 1
	local rows = {
		{ "RT_SET_LAB", "RT_SET_LAB_DESC", function () return lab end, function () lab = not lab end },
		{ "RT_SET_OLD", "RT_SET_OLD_DESC", function () return old end, function () old = not old end },
		{ "RT_SET_UP", "RT_SET_PLUGINS_DESC", function () return up end, function () up = not up end },
		{ "RT_SET_FIX", "RT_SET_FIX_DESC", function () return fix end, function () fix = not fix end },
	}
	local sel, x, y, w = 1, 90, 72, 780
	local h = 128 + #rows*58
	buttons.interval(10,6)
	while true do
		ui.read()
		ui.back()
		ui.window(x,y,w,h)
		draw.fillrect(x,y,w,42,ui.sel)
		screen.print(480,y+11,T("RT_FIRST"),ui.fit(1.05),ui.cyan,0x0,__ACENTER,w-40)
		for i=1, #rows do
			local ry = y+54+(i-1)*58
			ui.row(x+12,ry,w-24,52,i == sel)
			screen.print(x+32,ry+7,T(rows[i][1]),ui.fit(1.0),ui.text,0x0,__ALEFT,w-150)
			screen.print(x+32,ry+31,(T(rows[i][2]):gsub("%s*\n%s*"," ")),ui.fit(0.7),ui.dim,0x0,__ALEFT,w-150)
			ui.switch(x+w-28,ry+26,rows[i][3]())
		end
		screen.print(480,y+h-66,T("RT_LAB_3"),ui.fit(0.75),ui.dim,0x0,__ACENTER,w-40)
		ui.buttons(y+h-44,34,{ {saccept,T("RT_CHANGE")}, {scancel,T("RT_FIRST_OK")} })
		screen.flip()
		if ui.up() then sel = sel > 1 and sel-1 or #rows end
		if ui.down() then sel = sel < #rows and sel+1 or 1 end
		if buttons.accept then rows[sel][4]() end
		if ui.cancel() or buttons.start then break end
	end
	ini.write(__PATH_INI,"LOOK","old",old and "1" or "0")
	lab_set(lab)
	__UPDATE, __AUTO = up and 1 or 0, fix and 1 or 0
	write_config()
end
