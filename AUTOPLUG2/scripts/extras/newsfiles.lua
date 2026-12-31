--[[
	AutoPlugin Rt - Rt:Newsletter, its files. Also run by the thread that looks for news.
	news/index.txt: one a line, the newest first: id|date|revision|icon|kind   (kind: APP, PLUGIN, LAB, CATALOG, FEATURE)
	The id says whose changelog it is: "3.6.0" of this app, "zeppelin-3.0" of Tai Zeppelin: each has one box, with all of
	its versions. An id that does not end with a version is a piece of news on its own.
	news/<LANGUAGE>/<id>.md: "# title", a line that sums it up, the text. English when a language has none.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]
NEWS_DIR = "ux0:data/AUTOPLUGRT/news/"
local MOST = 40

local function whole(path)
	local fp = io.open(path,"rb")
	if not fp then return nil end
	local t = fp:read("*a")
	fp:close()
	return t
end

-- Whose changelog: "app", "zeppelin"... or nil for what stands on its own
local SAME = { taizeppelin = "zeppelin" }
function news_topic(id)
	if id:match("^%d+%.%d") then return "app" end
	local name = id:match("^(.-)%-v?%d+%.[%w%.%-]*$")
	return name and (SAME[name] or name) or nil
end

function news_index(text)
	local list = {}
	for line in ((text or "").."\n"):gmatch("(.-)\r?\n") do
		local id, date, rev, icon, kind = line:match("^([%w%-_%.]+)|(%d%d%d%d%-%d%d%-%d%d)|(%d+)|([^|]*)|(%u+)%s*$")
		if id and #list < MOST and not id:find("..",1,true) then list[#list+1] = { id = id, date = date, rev = tonumber(rev), icon = icon, kind = kind } end
	end
	return list
end

-- Those of the app and those downloaded: the later revision of each, the newest first
function news_merge(ours, theirs)
	local at, out = {}, {}
	for i=1, #theirs do theirs[i].online = true at[theirs[i].id] = theirs[i] out[#out+1] = theirs[i] end
	for i=1, #ours do
		local o = at[ours[i].id]
		if not o then out[#out+1] = ours[i]
		elseif ours[i].rev >= o.rev then for k=1, #out do if out[k] == o then out[k] = ours[i] end end end
	end
	for i=1, #out do out[i].place = i end
	table.sort(out,function (a, b) if a.date != b.date then return a.date > b.date end return a.place < b.place end)
	return out
end

-- The language of the app, for the thread that has none
local function language()
	return __LANG or ini.read("ux0:data/AUTOPLUGRT/config.ini","LANGUAGE","lang","ENGLISH_US")
end

function news_text(it)
	if it.know then
		local own = "know/"..language().."/"..it.id..".md"
		return whole(files.exists(own) and own or "know/ENGLISH_US/"..it.id..".md")
	end
	local dirs = it.online and { NEWS_DIR..language().."_"..it.rev.."_", NEWS_DIR.."ENGLISH_US_"..it.rev.."_" } or {}
	dirs[#dirs+1] = "news/"..language().."/"
	dirs[#dirs+1] = "news/ENGLISH_US/"
	for i=1, #dirs do
		local t = files.exists(dirs[i]..it.id..".md") and whole(dirs[i]..it.id..".md")
		if t then return t end
	end
	return nil
end

function news_load()
	return news_merge(news_index(whole("news/index.txt")), news_index(files.exists(NEWS_DIR.."index.txt") and whole(NEWS_DIR.."index.txt") or ""))
end

-- In the thread: the texts of the list that are not here yet. index: the list, as news/index.txt has it (scripts/feed.lua).
-- True when there is something new to show
function news_fetch(index)
	local from = string.format("https://raw.githubusercontent.com/%s/%s/master/%s/news/",APP_REPO,APP_PROJECT,APP_FOLDER)
	local function get(url, to)
		files.delete(NEWS_DIR.."part")
		local res = http.download(url,NEWS_DIR.."part")
		if not (res and res.headers and res.headers.status_code == 200) then files.delete(NEWS_DIR.."part") return false end
		local t = whole(NEWS_DIR.."part")
		files.delete(NEWS_DIR.."part")
		if not t or t == "" then return false end
		local fp = io.open(to,"wb")
		if not fp then return false end
		fp:write(t)
		fp:close()
		return true
	end
	files.mkdir(NEWS_DIR)
	local ours, have, new = news_index(whole("news/index.txt")), {}, news_index(index)
	for i=1, #ours do have[ours[i].id] = ours[i].rev end
	local fresh, ok, lang = false, #new > 0, language()
	for i=1, #new do
		local it = new[i]
		if (have[it.id] or 0) < it.rev then
			local mine, english = NEWS_DIR..lang.."_"..it.rev.."_"..it.id..".md", NEWS_DIR.."ENGLISH_US_"..it.rev.."_"..it.id..".md"
			if not files.exists(mine) then
				if get(from..lang.."/"..it.id..".md",mine) then fresh = true
				elseif not files.exists(english) then
					if get(from.."ENGLISH_US/"..it.id..".md",english) then fresh = true else ok = false end
				end
			end
		end
	end
	-- the list only with its texts
	if ok then
		local fp = io.open(NEWS_DIR.."index.txt","wb")
		if fp then fp:write(index) fp:close() end
	end
	return ok and fresh
end
