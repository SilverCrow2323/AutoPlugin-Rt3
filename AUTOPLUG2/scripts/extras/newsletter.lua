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
		heads[key] = { title = title or it.id, line = rest and (rest:match("^([^\n]+)") or ""):match("^%-? ?(.*)$") or "", text = rest or t }
	end
	return heads[key]
end
know_head = head_of
local function icon_of(it, side) return ui.picture(it.icon,side,side) or ui.picture("imgs/nocover.png",side,side) end
local function kind_of(it) return T(it.kind == "APP" and news_topic(it.id) != "app" and "RT_H_APPS" or "RT_NEWS_"..it.kind) end
local function date_of(it) local y, m, d = it.date:match("(%d+)%-(%d+)%-(%d+)") return d.."/"..m.."/"..y end

local function read_of(it) return ini.read(__PATH_INI,"NEWS",it.id,"") == tostring(it.rev) end
local unread = nil
function news_unread()
	if not unread then
		unread = 0
		for i=1, #news_list() do if not read_of(list[i]) then unread += 1 end end
		local fresh = catalog_news()
		local some = 0
		for i=1, #fresh do if fresh[i].unread then some = 1 end end
		unread = unread + some
	end
	return unread
end
function news_forget() unread = nil end
local function mark(it) if it.know then ini.write(__PATH_INI,"KNOW",it.id,"1") return end ini.write(__PATH_INI,"NEWS",it.id,tostring(it.rev)) unread = nil end

-- After an update only what was not here before is to be read. NEWS/shelf: the ids that were already on the shelf.
-- The first time there is no shelf: the newest day stays to be read, all the rest is old
function news_settle()
	local all, ids = news_list(), {}
	local shelf = ini.read(__PATH_INI,"NEWS","shelf","")
	local had = {}
	for id in shelf:gmatch("[^,]+") do had[id] = true end
	for i=1, #all do
		local it = all[i]
		local key = it.id.."/"..it.rev
		ids[i] = key
		local old = shelf == "" and it.date < all[1].date or had[key]
		if ini.read(__PATH_INI,"NEWS","seen_release","") != APP_RELEASE and old then ini.write(__PATH_INI,"NEWS",it.id,tostring(it.rev)) end
	end
	ini.write(__PATH_INI,"NEWS","seen_release",APP_RELEASE)
	ini.write(__PATH_INI,"NEWS","shelf",table.concat(ids,","))
	unread = nil
end

-- What the page is about: a line "@open plugin KEY" or "@open app ID" of its text, taken out before it is shown.
-- Gives back the text, and { kind, obj }
local function linked(text)
	local kind, id = text:match("\n@open (%l+) ([%w_%-]+)")
	if not kind then return text end
	local obj = nil
	if kind == "plugin" then for i=1, #plugins do if plugins[i].KEY == id or plugins[i].KEY == "INSTALLP_DESC_"..id then obj = plugins[i] end end
	else for i=1, #apps do if apps[i].id == id then obj = obj or apps[i] end end end
	return (text:gsub("\n@open %l+ [%w_%-]+","")), obj and { kind = kind, obj = obj } or nil
end
local function open_link(link, from)
	if link.kind == "plugin" then plugin_info(link.obj,from) else app_card(link.obj,from) end
end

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
	local rows, scroll, most, link = {}, 0, 0, nil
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
		local icon = (it.know and ui.picture(it.icon,72,72) or icon_of(it,72))
		if icon then icon:blit(x+12,y+9) end
		local title = head_of(it).title
		screen.print(x+98,y+12,title,ui.fit_width(title,1.3,w-120),ui.text,0x0,__ALEFT,w-120)
		if it.kind == "LAB" then ui.dev(x+w-66,y+60) end
		screen.print(x+98,y+42,it.know and T("RT_KNOW_STEP",at,#pages) or date_of(it).."   "..kind_of(it),0.9,ui.cyan,0x0,__ALEFT,w-120)
		screen.print(x+98,y+65,it.know and head_of(it).line or NEWS_BY,0.8,ui.dim,0x0,__ALEFT,w-120)
		most = doc_page.bar(rows,scroll,x,w,y+HEAD,WIN.h-HEAD-FOOT)
		local keys = { {scancel,T("STRING_BACK")} }
		if link then keys[2] = {saccept,T("RT_NEWS_CARD",link.kind == "plugin" and plugin_title(link.obj) or link.obj.name)} end
		draw_keys(keys,x+14,y+WIN.h-30)
		if #pages > 1 then screen.print(x+w-14,y+WIN.h-28,"L / R    "..at.." / "..#pages,0.85,ui.dim,0x0,__ARIGHT) end
	end
	local function load()
		it = pages[at]
		rows, scroll = {}, 0
		paint()
		ui.wait(T("STRING_PLEASE_WAIT"))
		pictures(head_of(it).text)
		local text, about = linked("\n"..head_of(it).text)
		link = about
		rows = doc_page.rows((text:gsub("^\n","")),"news/")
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
		if link and buttons.accept then open_link(link,{ x = WIN.x, y = WIN.y, w = WIN.w, h = WIN.h, paint = paint }) buttons.interval(10,6) end
		if ui.cancel() then
			ui.zoom(from,head_of(it).title,true,WIN)
			ui.still = before
			return at
		end
		vol_mp3()
	end
end

-- What the page lists: a box for what is new in the catalogue, one for each app or plugin with all of its changelogs,
-- one for each piece of news on its own. Each is where its last message puts it, the newest first
local function shelves()
	local all, out, by = news_list(), {}, {}
	local fresh = catalog_news()
	if #fresh > 0 then out[1] = { catalog = fresh, date = fresh[1].date } end
	for i=1, #all do
		local topic = news_topic(all[i].id)
		local box = topic and by[topic]
		if not box then
			box = { logs = {}, date = all[i].date }
			out[#out+1] = box
			if topic then by[topic] = box end
		end
		box.logs[#box.logs+1] = all[i]
	end
	for i=1, #out do out[i].place = i end
	table.sort(out,function (a, b) if a.date != b.date then return a.date > b.date end return a.place < b.place end)
	return out
end
-- "Tai Zeppelin 3.0" -> "Tai Zeppelin"
local function name_of(logs)
	local title = head_of(logs[1]).title
	return news_topic(logs[1].id) and title:gsub("%s+v?%d[%w%.%-]*$","") or title
end
-- The changelogs of one: the last, and the whole archive
local function logs_menu(logs)
	ui.menu(name_of(logs), function ()
		local out = {
			{ head = T("RT_NEWS_LAST"), icon = ICON.news },
			{ text = head_of(logs[1]).title, desc = head_of(logs[1]).line, icon = ICON.news, value = date_of(logs[1]), tint = not read_of(logs[1]) and ui.magenta or ui.cyan, funct = function (_, from) news_open(1,from,logs) end },
		}
		if #logs > 1 then out[3] = { head = T("RT_NEWS_OLD"), icon = ICON.box } end
		for i=2, #logs do
			local it = logs[i]
			out[#out+1] = { text = head_of(it).title, desc = head_of(it).line, icon = ICON.log, value = read_of(it) and date_of(it) or T("RT_NEWS_NEW"), chip = not read_of(it) and ui.magenta or nil, funct = function (_, from) news_open(i,from,logs) end }
		end
		return out
	end)
end
local function catalog_menu()
	ui.menu(T("RT_NEWS_CAT"), function ()
		local list, out, day = catalog_news(), {}, nil
		for i=1, #list do
			local n = list[i]
			if n.date != day then day = n.date out[#out+1] = { head = date_of(n), icon = ICON.store } end
			local plugin = n.kind == "plugin"
			out[#out+1] = { text = plugin and plugin_title(n.obj) or n.obj.name, desc = plugin and n.obj.desc or T(n.obj.desc), icon = plugin and ICON.vita or ICON.tiles, dev = n.obj.lab,
				value = n.old == "" and T("RT_NEWS_NEW") or n.old.."  >  "..(n.obj.v or ""), chip = n.old == "" and ui.magenta or ui.cyan, key = T("HUB_DETAILS"), funct = function (_, from) open_link(n,from) end }
		end
		catalog_news_read()
		return out
	end)
end

function news_page(from)
	if from and from.paint then ui.zoom(from,T("RT_NEWS")) end
	local rows = shelves()
	local limit, scroll = 4, newScroll(rows,4)
	buttons.interval(10,6)
	local function paint()
		ui.header(T("RT_NEWS"),scroll.sel.." / "..#rows)
		for i=scroll.ini, scroll.lim do
			local it = rows[i]
			if it then
				local y, on = 58+(i-scroll.ini)*110, i == scroll.sel
				local head, new, line, icon = nil, nil, nil, nil
				if it.catalog then
					local n, first = 0, 0
					for k=1, #it.catalog do if it.catalog[k].unread then n += 1 end if it.catalog[k].old == "" then first += 1 end end
					head = { title = T("RT_NEWS_CAT"), line = T("RT_NEWS_CAT_N",first,#it.catalog-first) }
					new = n > 0 and T("RT_NEWS_NEW").."  "..n or nil
					line, icon = date_of(it.catalog[1]).."   "..NEWS_BY, ICON.store
				else
					local last, n = it.logs[1], 0
					for k=1, #it.logs do if not read_of(it.logs[k]) then n += 1 end end
					if #it.logs > 1 then
						head = { title = name_of(it.logs), line = head_of(last).title..": "..head_of(last).line }
						new = n > 0 and T("RT_NEWS_NEW").."  "..n or nil
						line = date_of(last).."   "..T("RT_NEWS_LOG_D",#it.logs).."   "..NEWS_BY
					else
						head, new, line = head_of(last), n > 0 and T("RT_NEWS_NEW") or nil, date_of(last).."   "..kind_of(last).."   "..NEWS_BY
					end
				end
				draw.fillrect(20,y,908,102,ui.panel)
				ui.row(20,y,908,102,on)
				ui.frame(20,y,908,102,on and ui.cyan or ui.line)
				if icon then
					draw.fillrect(32,y+11,80,80,ui.sel)
					draw.rect(32,y+11,80,80,ui.line)
					if ui.small then ui.small:blitsprite(58,y+37,icon) end
				else
					local pic = icon_of(it.logs[1],80)
					if pic then pic:blit(32,y+11) end
				end
				local lab = it.logs and it.logs[1].kind == "LAB"
				if lab then ui.dev(866,y+80) end
				local nw = new and screen.textwidth(new,0.7)+18 or 0
				if new then
					draw.fillrect(916-nw,y+10,nw,20,ui.magenta)
					screen.print(916-nw/2,y+13,new,0.7,color.black,0x0,__ACENTER,nw-4)
				end
				screen.print(128,y+9,head.title,ui.fit_width(head.title,1.1,770-nw),on and ui.cyan or ui.text,0x0,__ALEFT,770-nw)
				screen.print(128,y+34,line,ui.fit(0.75),ui.dim,0x0,__ALEFT,780)
				ui.wrap(128,y+57,head.line,ui.fit(0.85),ui.text,__ALEFT,lab and 720 or 770,2)
			end
		end
		ui.scrollbar(58,limit*110,scroll,limit)
		ui.footer({ {scancel,T("STRING_BACK")}, {saccept,T("RT_OPEN")} },T("RT_NEWS_ALL_READ"))
	end
	while true do
		ui.read()
		paint()
		screen.flip()
		if ui.up() then scroll:up() end
		if ui.down() then scroll:down() end
		if ui.cancel() then
			if from and from.paint then ui.zoom(from,T("RT_NEWS"),true) end
			return
		end
		if buttons.start then
			local all = news_list()
			for i=1, #all do mark(all[i]) end
			catalog_news_read()
		end
		local it = rows[scroll.sel]
		if buttons.accept and it then
			if it.catalog then catalog_menu()
			elseif #it.logs > 1 then logs_menu(it.logs)
			else news_open(1,{ x = 20, y = 58+(scroll.sel-scroll.ini)*110, w = 908, h = 102, paint = paint },it.logs) end
			local sel, ini, lim = scroll.sel, scroll.ini, scroll.lim
			rows = shelves()
			scroll = newScroll(rows,limit)
			if lim <= #rows then scroll.sel, scroll.ini, scroll.lim = sel, ini, lim end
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
function news_start()
	news_settle()
	catalog_news_start()
	open_latest()
end
function news_reload() list, unread = nil, nil end
function news_poll() -- the thread has found some
	if not files.exists(UPDATES.."news.txt") then return end
	files.delete(UPDATES.."news.txt")
	list, unread = nil, nil
	open_latest()
end

-- Guides and know-how, a path to follow: know/index.txt has their names in the order they are to be read,
-- know/<LANGUAGE>/ the pages, imgs/know/ an icon for each
function know_list()
	local out = {}
	for id in files.read("know/index.txt"):gmatch("[%w%-]+") do out[#out+1] = { id = id, rev = 1, know = true, icon = "imgs/know/"..id..".png" } end
	return out
end
local function studied(it) return ini.read(__PATH_INI,"KNOW",it.id,"0") == "1" end
function know_done()
	local list, n = know_list(), 0
	for i=1, #list do if studied(list[i]) then n += 1 end end
	return n, #list
end
function know_menu(_, from)
	local title, shelf = T("RT_KNOW"), know_list()
	if from and from.paint then ui.zoom(from,title) end
	local limit, high = 4, 104
	local scroll, next_one = newScroll(#shelf,limit), nil
	-- it opens on the first one that has not been read
	local function find() next_one = nil for i=1, #shelf do if not studied(shelf[i]) then next_one = next_one or i end end end
	find()
	for _=2, next_one or 1 do scroll:down() end
	buttons.interval(10,6)
	local function paint()
		local done, all = know_done()
		ui.header(title,T("RT_KNOW_DONE",done,all))
		for i=scroll.ini, scroll.lim do
			local it, on, y = shelf[i], i == scroll.sel, 62+(i-scroll.ini)*high
			local read, head = studied(it), head_of(it)
			-- the road, with a stop for each one
			local tint = read and ui.green or i == next_one and ui.magenta or ui.dim
			if i > 1 then draw.fillrect(52,y-8,4,28,studied(shelf[i-1]) and ui.green or ui.line) end
			if i < #shelf then draw.fillrect(52,y+68,4,28,read and ui.green or ui.line) end
			draw.circle(54,y+44,25,tint,32)
			draw.circle(54,y+44,22,color.new(8,14,30),32)
			screen.print(54,y+33,tostring(i),1.15,tint,0x0,__ACENTER)
			draw.fillrect(94,y,838,92,ui.panel)
			ui.row(94,y,838,92,on)
			ui.frame(94,y,838,92,on and ui.cyan or ui.line)
			local icon = ui.picture(it.icon,72,72)
			if icon then icon:blit(106,y+10) end
			local word = read and T("RT_KNOW_READ") or i == next_one and T("RT_KNOW_NEXT") or nil
			local cw = word and ui.chip(920,y+12,word,0.7,tint,170) or 0
			screen.print(194,y+12,head.title,ui.fit_width(head.title,1.15,700-cw),on and ui.cyan or ui.text,0x0,__ALEFT,710-cw)
			ui.wrap(194,y+44,head.line,ui.fit(0.85),ui.dim,__ALEFT,720,2)
		end
		ui.scrollbar(62,limit*high,scroll,limit)
		ui.footer({ {scancel,T("STRING_BACK")}, {saccept,T("RT_OPEN")}, {__SQUARE,T(studied(shelf[scroll.sel]) and "RT_KNOW_AGAIN" or "RT_KNOW_MARK")} })
	end
	while true do
		ui.read()
		paint()
		screen.flip()
		if ui.up() then scroll:up() end
		if ui.down() then scroll:down() end
		if ui.cancel() then
			if from and from.paint then ui.zoom(from,title,true) end
			return
		end
		if buttons.released.square then
			ini.write(__PATH_INI,"KNOW",shelf[scroll.sel].id,studied(shelf[scroll.sel]) and "0" or "1")
			find()
		end
		if buttons.accept then
			local at = news_open(scroll.sel,{ x = 94, y = 62+(scroll.sel-scroll.ini)*high, w = 838, h = 92, paint = paint },shelf)
			while scroll.sel < at do scroll:down() end
			while scroll.sel > at do scroll:up() end
			find()
			buttons.interval(10,6)
		end
		vol_mp3()
	end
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
-- The first time: the few choices that change what is seen, all in one window. The same ones are in Settings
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
		if ui.cancel() then break end
	end
	ini.write(__PATH_INI,"LOOK","old",old and "1" or "0")
	lab_set(lab)
	__UPDATE, __AUTO = up and 1 or 0, fix and 1 or 0
	write_config()
end
