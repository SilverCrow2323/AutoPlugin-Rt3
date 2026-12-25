--[[
	AutoPlugin Rt - RtLiveArea: what the app does for it. The styles and every option are in Sony's Settings > Theme &
	Background > Home Screen, added there by the plugin itself (source in /rtlivearea); here the news and the descriptions
	are downloaded, for a Vita that can't by itself. When and which is decided there too: the page writes config.txt, and
	"want_news" or "want_info" when they are asked for at once.
	Also run by the thread, which has no pages, no tai and no texts.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

local DIR = "ur0:data/rtlivearea/"
local FILE = DIR.."config.txt"
local JOB = "ux0:data/AUTOPLUGRT/livearea.txt"	-- what the thread has to look for

local function whole(path)
	local fp = io.open(path,"rb")
	if not fp then return nil end
	local t = fp:read("*a")
	fp:close()
	return t
end
local function put(path, text)
	local fp = io.open(path,"wb")
	if not fp then return false end
	fp:write(text)
	fp:close()
	return true
end

-- One value of the file; the last line wins, as in the plugin
function livearea_get(key)
	local value = nil
	for line in ((whole(FILE) or "").."\n"):gmatch("(.-)\n") do
		local k, v = line:match("^%s*([%w_]+)%s*=%s*(.-)%s*$")
		if k == key then value = v end
	end
	return value
end

-- Vita Discover: feeds of one's own, "Name|address" a line, six at most
local FEEDS = DIR.."feeds.txt"
function feeds_read()
	local out = {}
	for line in ((whole(FEEDS) or ""):gsub("\r","").."\n"):gmatch("(.-)\n") do
		local n, url = line:match("^([^#|][^|]*)|(https?://%S+)%s*$")
		if n then out[#out+1] = { name = n, url = url } end
	end
	return out
end

------------------------------------------------------------------ the downloads. quiet: in the thread, without a word
-- The same list as FEED in rtlivearea/src/news.c
LIVEAREA_FEEDS = { "ANSA", "https://www.ansa.it/sito/ansait_rss.xml", "Multiplayer.it", "https://multiplayer.it/feed/rss/articoli/", "Eurogamer", "https://www.eurogamer.net/feed",
	"BBC News", "https://feeds.bbci.co.uk/news/rss.xml", "BBC Technology", "https://feeds.bbci.co.uk/news/technology/rss.xml", "Wololo", "https://wololo.net/feed/",
	"BiteYourConsole", "https://www.biteyourconsole.net/feed/", "PSX-Place", "https://www.psx-place.com/forums/-/index.rss", "GBAtemp", "https://gbatemp.net/forums/-/index.rss",
	"AnimeClick", "https://www.animeclick.it/rss", "Anime News Network", "https://www.animenewsnetwork.com/all/rss.xml", "Siliconera", "https://www.siliconera.com/feed/",
	"Il Post", "https://www.ilpost.it/feed/", "HDblog", "https://www.hdblog.it/feed/" }
local FEED_ON = { [1] = true, [7] = true, [8] = true, [10] = true }	-- as in config_defaults
local function get_page(url, quiet)
	local path = DIR..(quiet and "part2" or "part")
	files.delete(path)
	local res = http.download(url,path)
	local t = res and res.headers and res.headers.status_code == 200 and whole(path) or nil
	files.delete(path)
	return t and #t > 200 and t or nil
end
function livearea_news(quiet)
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
		if not quiet then ui.step(i-1,#list,list[i].name) end
		local t = get_page(list[i].url,quiet)
		if t and put(DIR.."feeds/"..list[i].name:gsub("[^%w]","_")..".xml",t) then done = done + 1 end
	end
	if not quiet then ui.step() end
	if done > 0 then put(DIR.."feeds/new","1") end	-- the home screen reads them again when it finds this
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
-- The games without a description: { id, title }
local function games_without()
	local list, all = {}, game.list(__GAME_LIST_ALL) or {}
	for i=1, #all do
		local a = all[i]
		if a.id and a.id:match("^PCS%u%d%d%d%d%d$") and not files.exists(DIR.."info/"..a.id..".txt") then list[#list+1] = { id = a.id, title = plain_name(a.title or "") } end
	end
	return list
end
-- One file for each game that has none yet: a short line, then the description. What the user wrote is left alone
function livearea_infos(list, quiet)
	files.mkdir(DIR.."info/")
	list = list or games_without()
	local none, done = whole(DIR.."info/none.txt") or "", 0	-- those Wikipedia doesn't have: only looked for again by hand
	local lang = WIKI[__LANG or ini.read("ux0:data/AUTOPLUGRT/config.ini","LANGUAGE","lang","ENGLISH_US")] or "en"
	for i=1, #list do
		local id, name = list[i].id, list[i].title
		if not quiet then ui.step(i-1,#list,name) end
		local title, text, answers = nil, nil, 0
		local langs = lang != "en" and { lang, "en" } or { "en" }
		for k=1, #langs do
			if name != "" and not title then
				local ask = "https://"..langs[k]..".wikipedia.org/w/api.php?action=query&format=json&formatversion=2&generator=search&gsrlimit=1&prop=extracts&exintro=1&explaintext=1&exchars=600&gsrsearch="..url_text(name.." video game")
				if langs[k] == "it" then ask = ask:gsub("video%%20game$","videogioco") end
				local page = get_page(ask,quiet)
				if page then answers = answers + 1 title, text = wiki_read(page,name) end
			end
		end
		if title then
			while #text > 620 do text = text:sub(1,-2) end
			text = text:gsub("[\194-\244][\128-\191]*$","")
			if put(DIR.."info/"..id..".txt","Wikipedia\n"..text) then done = done + 1 end
		elseif answers == #langs and not none:find(id,1,true) then
			none = none..id.."\n"
			put(DIR.."info/none.txt",none)
		end
		if not quiet and ui.cancel() then break end
	end
	if not quiet then ui.step() end
	return done, #list
end

------------------------------------------------------------------ by itself
-- Writes down for the thread what there is to do. If it has gone by already, it finds it at the next start
function livearea_job()
	files.delete(JOB)
	if #tai.findALL("rtlivearea.suprx") == 0 then return end
	local text = livearea_get("auto_news") != "0" and livearea_get("news") != "0" and "news\n" or ""
	if livearea_get("auto_info") != "0" then
		local list, none = games_without(), whole(DIR.."info/none.txt") or ""
		for i=1, #list do if list[i].title != "" and not none:find(list[i].id,1,true) then text = text..list[i].id.."|"..list[i].title.."\n" end end
	end
	if text != "" then put(JOB,text) end
end
-- In the thread: the news every six hours, the descriptions once a day, twenty at a time
function livearea_auto()
	local job = whole(JOB)
	if not job then return end
	files.delete(JOB)
	local day, list = os.date("%Y%m%d"), {}
	local now = day.."-"..math.floor((tonumber(os.date("%H")) or 0)/6)
	files.mkdir(DIR)
	if job:find("^news\n") and whole(DIR.."when_news") != now and livearea_news(true) > 0 then put(DIR.."when_news",now) end
	for id, title in job:gmatch("(PCS%u%d+)|([^\n]+)") do if #list < 20 then list[#list+1] = { id = id, title = title } end end
	if #list > 0 and whole(DIR.."when_info") != day then
		livearea_infos(list,true)
		put(DIR.."when_info",day)
	end
end

------------------------------------------------------------------ asked for in Settings
function livearea_start()
	local function want(name, what)
		if not files.exists(DIR.."want_"..name) then return end
		files.delete(DIR.."want_"..name)
		if not wlan.isconnected() then os.message(T("RT_LA_NO_NET")) return end
		local old = onNetGetFile
		onNetGetFile = nil
		local done, all = what()
		onNetGetFile = old
		os.message(T("RT_LA_GET_"..name:upper()).."\n\n"..T("RT_LA_GOT",done,all))
	end
	want("news",livearea_news)
	want("info",livearea_infos)
end
-- In the menus: where the options are
function livearea_where() os.message(T("RT_LA_SONY_DESC")) end
