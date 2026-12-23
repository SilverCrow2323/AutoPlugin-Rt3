--[[
	AutoPlugin Rt - RtLiveArea: its styles, PSP2XMB and the app that can take the place of the home screen, news and
	descriptions downloaded for it, one's own sources.
	All the options are in Sony's Settings > Theme & Background > Home Screen, added there by the plugin itself
	(source in /rtlivearea). Both write the same file, which the plugin reads again every second.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

local DIR = "ur0:data/rtlivearea/"
local FILE, OFF = DIR.."config.txt", DIR.."disabled"

-- One value of the file; the last line wins, as in the plugin
function livearea_get(key)
	local value = nil
	for line in ((files.exists(FILE) and files.read(FILE) or "").."\n"):gmatch("(.-)\n") do
		local k, v = line:match("^%s*(%w+)%s*=%s*(.-)%s*$")
		if k == key then value = v end
	end
	return value
end

-- Changes one line and leaves the others as they are. An empty value takes the line away
function livearea_set(key, value)
	files.mkdir(DIR)
	local out = {}
	for line in ((files.exists(FILE) and files.read(FILE) or ""):gsub("\r","").."\n"):gmatch("(.-)\n") do
		if line != "" and line:match("^%s*(%w+)%s*=") != key then out[#out+1] = line end
	end
	if value != "" then out[#out+1] = key.."="..value end
	local text = table.concat(out,"\n").."\n"
	files.write(FILE,text)
	if files.read(FILE) != text then os.message(T("RT_WRITE_FAILED",FILE)) return false end
	return true
end

-- What each one is called in the file; 1 was Custom of 1.3 and is no longer there
LIVEAREA_STYLES = { "original", "android", "vitaflix", "psvbbn", "osdps2", "psp2xmb", "custom" }
LIVEAREA_NUMBERS = { original = 0, android = 2, vitaflix = 3, psvbbn = 4, osdps2 = 7, psp2xmb = 5, custom = 6 }
-- Its place in the list. A file from before 1.3 has no style: the plugin works it out in the same way
function livearea_style()
	local v = tonumber(livearea_get("style") or "")
	if not v and (livearea_get("pages") or "0") != "0" then return 2 end
	for i=1, #LIVEAREA_STYLES do if LIVEAREA_NUMBERS[LIVEAREA_STYLES[i]] == v then return i end end
	return 1
end

local function name(id) return T("RT_LA_"..id:upper()) end

-- A list with a picture of the one under the cursor
local function pictures_menu(title, desc, list, now, folder, use)
	local limit = 9
	local scroll = newScroll(list,limit)
	while list[scroll.sel] != now and scroll:down() do end
	buttons.interval(10,6)
	while true do
		ui.read()
		ui.header(title)
		for i=scroll.ini, scroll.lim do
			local id, y = list[i], 62 + (i-scroll.ini)*44
			ui.row(20,y,410,40,i == scroll.sel)
			if id == now then ui.led(38,y+20,"on") end
			screen.print(56,y+11,name(id),1.0,id == now and ui.cyan or ui.text,0x0,__ALEFT,360)
		end
		if #list > limit then
			local all = limit*44
			draw.fillrect(434,62,4,all,ui.line)
			draw.fillrect(434,62+all*(scroll.ini-1)/#list,4,all*limit/#list,ui.cyan)
		end
		local img = ui.picture("imgs/livearea/"..folder..list[scroll.sel]..".png",480,272)
		draw.fillrect(454,114,484,276,ui.line)
		if img then img:blit(456,116) end
		ui.desc(470,desc(list[scroll.sel]))
		ui.footer({ {scancel,T("STRING_BACK")}, {saccept,T("RT_LA_USE")} }, T("STRING_CLOSE"))
		screen.flip()

		if ui.up() then scroll:up() end
		if ui.down() then scroll:down() end
		if buttons.cancel then return end
		if buttons.start then exit_bye_bye() end
		if buttons.accept and use(list[scroll.sel],scroll.sel) then now = list[scroll.sel] end
		vol_mp3()
	end
end

-- The apps that can take the place of the home screen: all but Sony's
local function app_menu()
	local all, list = game.list(__GAME_LIST_ALL) or {}, {}
	for i=1, #all do if all[i].id and #all[i].id == 9 and not all[i].id:match("^NPXS") then list[#list+1] = { id = all[i].id, title = (all[i].title or all[i].id):gsub("[\r\n]"," ") } end end
	table.sort(list,function (a,b) return a.title:lower() < b.title:lower() end)
	if #list == 0 then os.message(T("RT_LA_NO_APPS")) return end
	ui.menu(T("RT_LA_APP"), function ()
		local items, now = {}, livearea_get("launcher")
		for i=1, #list do
			items[i] = { text = list[i].title, value = list[i].id == now and T("HUB_STATE_ON") or list[i].id, tint = list[i].id == now and ui.cyan or nil, desc = T("RT_LA_APP_DESC"),
				funct = function () livearea_set("launcher",list[i].id) end }
		end
		return items
	end)
end

-- PSP2XMB is started by RtLiveArea when it is the style: its files are needed, its line in config.txt isn't
local XMB = "psp2xmb.suprx"
function xmb_there() return files.exists("ur0:tai/"..XMB) and files.exists("ur0:data/psp2xmb/psp2xmb.rco") end
function xmb_get()
	for i=1, #plugins do
		if plugins[i].path == XMB then
			if not plugins_installation(plugins[i]) then return false end
			remove_line(XMB)
			tai.sync()
			return xmb_there()
		end
	end
	return false
end
-- Settings > Theme & Background > ... > Install PSP2XMB leaves this file and opens the app
function livearea_start()
	local want = DIR.."want_psp2xmb"
	if not files.exists(want) then return end
	files.delete(want)
	if xmb_there() then os.message(T("RT_LA_XMB_THERE")) return end
	if os.message(T("RT_LA_XMB_ASK"),1) == 1 and xmb_get() then os.message(T("RT_LA_XMB_DONE")) end
end

local function use_style(id)
	if id == "psp2xmb" and not xmb_there() and (os.message(T("RT_LA_XMB_ASK"),1) != 1 or not xmb_get()) then return false end
	if id == "custom" then
		app_menu()
		if not livearea_get("launcher") then return false end
	end
	-- a line left in config.txt would give PSP2XMB the home screen whatever the style
	if id != "psp2xmb" and #tai.findALL(XMB) > 0 then remove_line(XMB) tai.sync() change = true end
	if not livearea_set("style",tostring(LIVEAREA_NUMBERS[id])) then return false end
	if id == "psp2xmb" then change = true os.message(T("RT_LA_XMB_DONE")) end
	return true
end
local function styles_menu()
	pictures_menu(T("RT_LA_STYLE"), function (id) return T("RT_LA_S_"..id:upper()) end, LIVEAREA_STYLES, LIVEAREA_STYLES[livearea_style()], "style-", use_style)
end

-- 24 bytes at most, without cutting a letter in half
local function short(text)
	local out = ""
	for c in text:gsub("[\r\n=]"," "):gmatch("[%z\1-\127\194-\244][\128-\191]*") do
		if #out + #c > 24 then break end
		out = out..c
	end
	return (out:gsub("^%s+",""):gsub("%s+$",""))
end

-- Vita Discover: feeds of one's own, "Name|address" a line, six at most
local FEEDS = DIR.."feeds.txt"
function feeds_read()
	local out = {}
	for line in ((files.exists(FEEDS) and files.read(FEEDS) or ""):gsub("\r","").."\n"):gmatch("(.-)\n") do
		local n, url = line:match("^([^#|][^|]*)|(https?://%S+)%s*$")
		if n then out[#out+1] = { name = n, url = url } end
	end
	return out
end
function feeds_write(list)
	files.mkdir(DIR)
	local text = ""
	for i=1, #list do text = text..list[i].name.."|"..list[i].url.."\n" end
	files.write(FEEDS,text)
	if (files.read(FEEDS) or "") != text then os.message(T("RT_WRITE_FAILED",FEEDS)) return false end
	return true
end
-- "site.it/feed" as somebody types it; nil if it can't be an address
function feed_url(text)
	text = (text or ""):gsub("%s","")
	if text != "" and not text:find("://",1,true) then text = "https://"..text end
	return text:match("^https?://[%w%-%.]+%.%w+[%w%p]*$") and not text:find("|",1,true) and #text < 160 and text or nil
end
local function feeds_menu()
	ui.menu("Vita Discover", function ()
		local list, items = feeds_read(), {}
		if #list < 6 then
			items[1] = { text = T("RT_LA_FEED_ADD"), value = #list.." / 6", desc = T("RT_LA_FEED_DESC"), funct = function ()
				local typed = osk.init(T("RT_LA_FEED_URL"),"https://",159)
				if not typed or typed == "" or typed == "https://" then return end
				local url = feed_url(typed)
				if not url then os.message(T("RT_LA_FEED_BAD",typed)) return end
				local n = osk.init(T("RT_LA_FEED_NAME"),url:match("://w*%.?([%w%-%.]+)") or "",23)
				n = short((n or ""):gsub("[|#]"," "))
				if n == "" then return end
				list[#list+1] = { name = n, url = url }
				feeds_write(list)
			end }
		end
		for i=1, #list do
			items[#items+1] = { text = list[i].name, value = T("RT_LINE_DELETE"), desc = list[i].url, funct = function ()
				if os.message(list[i].name.."\n\n"..T("RT_LINE_DELETE").."?",1) == 1 then table.remove(list,i) feeds_write(list) end
			end }
		end
		return items
	end)
end

------------------------------------------------------------------ news and descriptions, for a Vita that can't get them by itself
-- The same list as FEED in rtlivearea/src/news.c
LIVEAREA_FEEDS = { "ANSA", "https://www.ansa.it/sito/ansait_rss.xml", "Multiplayer.it", "https://multiplayer.it/feed/rss/articoli/", "Eurogamer", "https://www.eurogamer.net/feed",
	"BBC News", "https://feeds.bbci.co.uk/news/rss.xml", "BBC Technology", "https://feeds.bbci.co.uk/news/technology/rss.xml", "Wololo", "https://wololo.net/feed/",
	"BiteYourConsole", "https://www.biteyourconsole.net/feed/", "PSX-Place", "https://www.psx-place.com/forums/-/index.rss", "GBAtemp", "https://gbatemp.net/forums/-/index.rss",
	"AnimeClick", "https://www.animeclick.it/rss", "Anime News Network", "https://www.animenewsnetwork.com/all/rss.xml", "Siliconera", "https://www.siliconera.com/feed/",
	"Il Post", "https://www.ilpost.it/feed/", "HDblog", "https://www.hdblog.it/feed/" }
local FEED_ON = { [1] = true, [7] = true, [8] = true, [10] = true }	-- as in config_defaults
local function get_page(url, path)
	files.delete(path)
	local res = http.download(url,path)
	local ok = res and res.headers and res.headers.status_code == 200 and file_size(path) > 200
	if not ok then files.delete(path) end
	return ok
end
function livearea_news()
	files.mkdir(DIR.."feeds/")
	local list = {}
	for i=1, #LIVEAREA_FEEDS/2 do
		local on = livearea_get("feed"..i)
		if on == "1" or (on == nil and FEED_ON[i]) then list[#list+1] = { name = LIVEAREA_FEEDS[i*2-1], url = LIVEAREA_FEEDS[i*2] } end
	end
	local own = feeds_read()
	for i=1, #own do list[#list+1] = own[i] end
	local done = 0
	for i=1, #list do
		ui.step(i-1,#list,list[i].name)
		if get_page(list[i].url,DIR.."feeds/"..list[i].name:gsub("[^%w]","_")..".xml") then done = done + 1 end
	end
	ui.step()
	return done, #list
end

-- A text of JSON as it is read
local function json_text(s)
	s = s:gsub("\\u(%x%x%x%x)",function (h)
		local n = tonumber(h,16)
		if n < 128 then return string.char(n) elseif n < 2048 then return string.char(192+math.floor(n/64),128+n%64) end
		if n >= 55296 and n < 57344 then return "" end
		return string.char(224+math.floor(n/4096),128+math.floor(n/64)%64,128+n%64)
	end)
	return (s:gsub("\\n"," "):gsub("\\t"," "):gsub("\\(.)","%1"):gsub("%s+"," "))
end
-- The answer of Wikipedia -> title, text. nil when it speaks of something else: no word of the name is in the title
function wiki_read(text, name)
	local title, extract = (text or ""):match('"title":"(.-[^\\])"'), (text or ""):match('"extract":"(.-[^\\])"')
	if not title or not extract then return nil end
	title, extract = json_text(title), json_text(extract)
	local low, same = title:lower(), false
	for w in name:lower():gmatch("%w+") do if (#w > 3 or (#w > 0 and #name < 6)) and low:find(w,1,true) then same = true break end end
	if not same or #extract < 40 then return nil end
	return title, extract
end
local function plain_name(name) return (name:gsub("\226\132\162",""):gsub("\194\174",""):gsub("[\r\n]"," "):gsub("%s+"," ")) end
local function url_text(s) return (s:gsub("[^%w%-%._~]",function (c) return string.format("%%%02X",c:byte()) end)) end
local WIKI = { ITALIAN = "it", FRENCH = "fr", GERMAN = "de", SPANISH = "es", PORTUGUESE_BR = "pt", RUSSIAN = "ru", POLISH = "pl", JAPANESE = "ja", KOREAN = "ko", CHINESE_S = "zh" }
-- One file for each app that has none yet: a short line, then the description. What the user wrote is left alone
function livearea_infos()
	files.mkdir(DIR.."info/")
	local list, tmp, done = {}, "ux0:data/AUTOPLUGRT/tmp.txt", 0
	local all = game.list(__GAME_LIST_ALL) or {}
	for i=1, #all do
		local a = all[i]
		if a.id and a.id:match("^PCS%u%d%d%d%d%d$") and not files.exists(DIR.."info/"..a.id..".txt") then list[#list+1] = a end
	end
	for i=1, #list do
		local name = plain_name(list[i].title or "")
		ui.step(i-1,#list,name)
		local title, text = nil, nil
		local langs = { WIKI[__LANG] or "en", "en" }
		for k=1, #langs do
			if name != "" and not title and (k == 1 or langs[1] != "en") then
				local ask = "https://"..langs[k]..".wikipedia.org/w/api.php?action=query&format=json&formatversion=2&generator=search&gsrlimit=1&prop=extracts&exintro=1&explaintext=1&exchars=600&gsrsearch="..url_text(name.." video game")
				if langs[k] == "it" then ask = ask:gsub("video%%20game$","videogioco") end
				if get_page(ask,tmp) then title, text = wiki_read(files.read(tmp),name) end
			end
		end
		if title then
			while #text > 620 do text = text:sub(1,-2) end
			text = text:gsub("[\194-\244][\128-\191]*$","")
			files.write(DIR.."info/"..list[i].id..".txt","Wikipedia\n"..text)
			done = done + 1
		end
		if buttons.cancel then break end
	end
	files.delete(tmp)
	ui.step()
	return done, #list
end
local function downloads_menu()
	local function go(what)
		if not wlan.isconnected() then os.message(T("RT_LA_NO_NET")) return end
		local old = onNetGetFile
		onNetGetFile = nil
		local done, all = what()
		onNetGetFile = old
		os.message(T("RT_LA_GOT",done,all))
	end
	ui.menu(T("RT_LA_GET"), function ()
		return { { text = T("RT_LA_GET_NEWS"), desc = T("RT_LA_GET_NEWS_DESC"), funct = function () go(livearea_news) end },
			{ text = T("RT_LA_GET_INFO"), desc = T("RT_LA_GET_INFO_DESC"), funct = function () go(livearea_infos) end } }
	end)
end

function livearea_menu()
	ui.menu(T("RT_LA_NAME"), function ()
		local items = {
			{ text = T("RT_LA_STYLE"), value = name(LIVEAREA_STYLES[livearea_style()]), desc = T("RT_LA_STYLE_DESC"), funct = styles_menu },
			{ text = T("RT_LA_GET"), desc = T("RT_LA_GET_DESC"), funct = downloads_menu },
			{ text = "Vita Discover", desc = T("RT_LA_FEED_DESC"), value = #feeds_read().." / 6", funct = feeds_menu },
			{ text = T("RT_LA_SONY"), desc = T("RT_LA_SONY_DESC"), funct = function () os.message(T("RT_LA_SONY_DESC")) end },
		}
		if LIVEAREA_STYLES[livearea_style()] == "custom" then table.insert(items,2,{ text = T("RT_LA_APP"), value = livearea_get("launcher") or "-", desc = T("RT_LA_APP_DESC"), funct = app_menu }) end
		-- The plugin turns itself off after two starts that did not finish
		if files.exists(OFF) then
			table.insert(items,1,{ text = T("RT_LA_STOPPED"), value = T("RT_LA_AGAIN"), tint = ui.red, desc = T("RT_LA_STOPPED_DESC"),
				funct = function () files.delete(OFF) change = true end })
		end
		return items
	end)
end
