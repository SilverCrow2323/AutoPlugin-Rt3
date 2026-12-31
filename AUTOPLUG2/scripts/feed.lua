--[[
	AutoPlugin Rt - what is new without a new version of the app. Also run by the thread behind it.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
	feed/catalog.json is in the repository, written by scripts/release/feed.py. It is read at every start:
	  rev                  how many times something has changed. CATALOG_REV (plugins/rev.lua) is where this app stands:
	                       what has n up to that is already in here, only the rest counts
	  plugins, psp, apps   { n, k, after, r }: a record r, new or in the place of the one with the same key k
	  gone                 { n, list, k }: taken out
	  tables               name -> { n, t }: groups, conflicts, order... whole
	  texts                KEY -> { n, t = { LANGUAGE = text } }
	  files                file of resources -> { n, size }
	  assets               guides and pictures -> { n, size }, downloaded into the app
	  news                 the pages of the newsletter, their texts are in news/
	It is data: read, never run. One that is not whole or not understood changes nothing.
]]
FEED_FORMAT = 1
FEED_DIR = "ux0:data/AUTOPLUGRT/feed/"
local FILE, GOT = FEED_DIR.."catalog.json", FEED_DIR.."got.txt"
dofile("plugins/rev.lua")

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

---------------------------------------------------------------- JSON
local ESC = { b = "\b", f = "\f", n = "\n", r = "\r", t = "\t" }
local function utf8_of(n)
	if n < 128 then return string.char(n) end
	if n < 2048 then return string.char(192+math.floor(n/64),128+n%64) end
	return string.char(224+math.floor(n/4096),128+math.floor(n/64)%64,128+n%64)
end
-- The value, or nil when the text is not whole
function json_read(text)
	local value
	local function skip(at) return text:find("[^ \t\r\n]",at) or #text+1 end
	local function str(at)
		local from, out = at+1, {}
		while true do
			local stop = text:find('["\\]',from) or error("text")
			out[#out+1] = text:sub(from,stop-1)
			if text:byte(stop) == 34 then return table.concat(out), stop+1 end
			local c = text:sub(stop+1,stop+1)
			if c == "u" then
				out[#out+1] = utf8_of(tonumber(text:sub(stop+2,stop+5),16) or error("text"))
				from = stop+6
			else
				out[#out+1] = ESC[c] or c
				from = stop+2
			end
		end
	end
	value = function (at, deep)
		if deep > 20 then error("deep") end
		at = skip(at)
		local c = text:sub(at,at)
		if c == '"' then return str(at) end
		if c == "{" or c == "[" then
			local out, n, close = {}, 0, c == "{" and "}" or "]"
			at = skip(at+1)
			if text:sub(at,at) == close then return out, at+1 end
			while true do
				local key
				if c == "{" then
					if text:sub(at,at) != '"' then error("key") end
					key, at = str(at)
					at = skip(at)
					if text:sub(at,at) != ":" then error("key") end
					at = at+1
				else
					n = n+1
					key = n
				end
				out[key], at = value(at,deep+1)
				at = skip(at)
				local sign = text:sub(at,at)
				if sign == close then return out, at+1 end
				if sign != "," then error("list") end
				at = skip(at+1)
			end
		end
		local word = text:match("^[%w%.%+%-]+",at) or error("value")
		at = at+#word
		if word == "true" then return true, at end
		if word == "false" then return false, at end
		if word == "null" then return nil, at end
		return tonumber(word) or error("number"), at
	end
	local ok, out, stop = pcall(value,1,1)
	if not ok or skip(stop) <= #text then return nil end
	return out
end

---------------------------------------------------------------- reading
local PARTS = { "plugins", "psp", "apps", "gone", "tables", "texts", "files", "assets", "news" }
-- Or nil and "net" (not whole) / "app" (made for a newer app)
function feed_read(text)
	local f = text and json_read(text)
	if type(f) != "table" or type(f.rev) != "number" or type(f.format) != "number" then return nil, "net" end
	if f.format != FEED_FORMAT then return nil, "app" end
	for i=1, #PARTS do if type(f[PARTS[i]]) != "table" then return nil, "net" end end
	return f
end
local function kept() return files.exists(FILE) and feed_read(whole(FILE)) or nil end

-- What the app shows by itself: guides in its language, pictures. Nothing else may be written
local function asset_ok(path, lang)
	if path:find("..",1,true) or not path:match("^[%w_%-%./]+$") then return false end
	local folder = path:match("^guides/([%u_]+)/[^/]+%.md$")
	if folder then return folder == lang or folder == "ENGLISH_US" end
	return path:match("^imgs/apps/[^/]+%.png$") != nil or path:match("^news/images/[^/]+%.png$") != nil
end
local function got_put(had)
	local out = {}
	for path, n in pairs(had) do out[#out+1] = path.."|"..n end
	put(GOT,table.concat(out,"\n").."\n")
end
local function assets_fetch(feed)
	local lang, had, some = __LANG or ini.read("ux0:data/AUTOPLUGRT/config.ini","LANGUAGE","lang","ENGLISH_US"), {}, 0
	for path, n in (whole(GOT) or ""):gmatch("([^|\n]+)|(%d+)") do had[path] = tonumber(n) end
	for path, it in pairs(feed.assets) do
		if type(it) == "table" and (tonumber(it.n) or 0) > CATALOG_REV and had[path] != it.n and asset_ok(path,lang)
			-- the English one only where there is none in the language of the app
			and not (lang != "ENGLISH_US" and path:find("guides/ENGLISH_US/",1,true) == 1 and feed.assets["guides/"..lang.."/"..path:match("[^/]+$")]) then
			local dir, name = path:match("^(.*/)([^/]+)$")
			files.delete(FEED_DIR..name)
			local res = http.download(string.format("https://raw.githubusercontent.com/%s/%s/master/%s/%s",APP_REPO,APP_PROJECT,APP_FOLDER,path),FEED_DIR..name)
			local text = res and res.headers and res.headers.status_code == 200 and whole(FEED_DIR..name)
			if text and #text == it.size then
				files.mkdir(dir)
				files.delete(path)
				files.move(FEED_DIR..name,dir)
				had[path], some = it.n, some+1
				-- many at once: what is here is not asked for again if the app is closed halfway
				if some % 10 == 0 then got_put(had) end
			end
			files.delete(FEED_DIR..name)
		end
	end
	if some > 0 then got_put(had) end
end

-- Asks for the list. The feed and true when it is another one, the feed and false when it is the same;
-- nil and "net" / "app" when there is none
function feed_fetch()
	files.mkdir(FEED_DIR)
	files.delete(FEED_DIR.."new")
	local res = http.download(string.format("https://raw.githubusercontent.com/%s/%s/master/feed/catalog.json",APP_REPO,APP_PROJECT),FEED_DIR.."new")
	local text = res and res.headers and res.headers.status_code == 200 and whole(FEED_DIR.."new") or nil
	files.delete(FEED_DIR.."new")
	local feed, why = feed_read(text)
	if not feed then return nil, why end
	local before = whole(FILE)
	local old = before != text and kept() or nil
	-- the servers of GitHub do not all change at the same moment: never back to an older one
	if old and old.rev > feed.rev then return old, false end
	pcall(assets_fetch,feed)
	if before == text then return feed, false end
	if not put(FILE,text) then return nil, "net" end
	return feed, true
end
-- The index of the newsletter, as news/index.txt has it
function feed_news(feed)
	local out = {}
	for i=1, #feed.news do
		local it = feed.news[i]
		if type(it) == "table" then out[#out+1] = table.concat({ tostring(it.id), tostring(it.date), tostring(it.rev), tostring(it.icon), tostring(it.kind) },"|") end
	end
	return table.concat(out,"\n").."\n"
end
if not ui then return end	-- the thread needs no more than this

---------------------------------------------------------------- putting it in place
local TABLES = { GROUPS = true, CONFLICTS = true, ORDER = true, DATAFOLDERS = true, VITAGRAFIX_GAMES = true, CREDITS = true, app_shots = true }
local LISTS = { "plugins", "psp", "apps" }
local MUST = { plugins = { "KEY", "name", "path", "section", "cat", "version" }, psp = { "KEY", "name", "file", "path", "cat", "version" }, apps = { "id", "name", "cat", "desc", "url" } }
local function list_of(kind) if kind == "plugins" then return plugins elseif kind == "psp" then return psp_catalog end return apps end
local function key_of(kind, r) return kind == "apps" and r.id.."|"..r.name or r.KEY end

-- "@@KEY" stands for a text of the app
local function alive(v)
	if type(v) == "string" then return (v:gsub("@@([%w_]+)",function (k) return LANGUAGE[k] end)) end
	if type(v) != "table" then return v end
	local out = {}
	for k, x in pairs(v) do out[k] = alive(x) end
	return out
end
local function same(a, b)
	if type(a) != "table" or type(b) != "table" then return a == b end
	for k, x in pairs(a) do if k != "fed" and not same(x,b[k]) then return false end end
	for k in pairs(b) do if a[k] == nil then return false end end
	return true
end
local function news_for_us(it) return type(it) == "table" and (tonumber(it.n) or 0) > CATALOG_REV end
local function record_ok(kind, r)
	if type(r) != "table" or type(r.min_app) == "string" and release_newer(r.min_app,APP_RELEASE) then return false end
	for i=1, #MUST[kind] do if type(r[MUST[kind][i]]) != "string" then return false end end
	return true
end
-- Files kept from the version before: once for each one
local function files_forget(kind, obj)
	if kind == "apps" then return end
	local key = "drop_"..obj.KEY
	if ini.read(__PATH_INI,"FEED",key,"") == obj.version then return end
	ini.write(__PATH_INI,"FEED",key,obj.version)
	if kind == "plugins" then drop_plugin_assets(obj) else psp_drop_assets(obj) end
end

local function texts_in(feed)
	for key, it in pairs(feed.texts) do
		if news_for_us(it) and type(it.t) == "table" then
			local t = it.t[__LANG] or it.t.ENGLISH_US
			if type(t) == "string" then LANGUAGE[key] = t end
		end
	end
end
-- After the language has been read again
function feed_texts()
	local feed = kept()
	if feed then texts_in(feed) end
end

-- { { obj, new, kind } }: what is not as it was a moment ago
local function apply(feed)
	local changes = {}
	texts_in(feed)
	for rel, it in pairs(feed.files) do if news_for_us(it) and type(it.size) == "number" then asset_known(rel,it.size) end end
	for name, it in pairs(feed.tables) do if TABLES[name] and news_for_us(it) and type(it.t) == "table" then _G[name] = alive(it.t) end end
	for l=1, #LISTS do
		local kind = LISTS[l]
		local list, at = list_of(kind), {}
		for i=1, #list do at[key_of(kind,list[i])] = i end
		for i=1, #feed[kind] do
			local it = feed[kind][i]
			if news_for_us(it) and record_ok(kind,it.r) then
				local r = alive(it.r)
				local key = key_of(kind,r)
				local was = at[key] and list[at[key]]
				if not was then
					local place = at[it.after or ""] or #list
					table.insert(list,place+1,r)
					for k, p in pairs(at) do if p > place then at[k] = p+1 end end
					at[key] = place+1
				elseif not same(was,r) then list[at[key]] = r end
				if not was or was.version != r.version or was.v != r.v then
					files_forget(kind,r)
					changes[#changes+1] = { obj = r, new = not was, kind = kind }
				end
				list[at[key]].fed = true
			end
		end
	end
	for i=1, #feed.gone do
		local it = feed.gone[i]
		if news_for_us(it) and MUST[it.list or ""] then
			local list = list_of(it.list)
			for k=#list, 1, -1 do if key_of(it.list,list[k]) == it.k then table.remove(list,k) end end
		end
	end
	vitagrafix_index()
	groups_build()
	plugins_sort()
	psp_sort()
	return changes
end

-- Installed plugins that the list has in a newer version. ask: also those that were left as they are
function feed_mine(ask)
	local out = {}
	for i=1, #plugins do
		local p = plugins[i]
		if p.fed then
			local stale, unsure = plugin_stale(p)
			if (stale or unsure) and (ask or ini.read(__PATH_INI,"FEED","no_"..p.KEY,"") != p.version) then out[#out+1] = p end
		end
	end
	return out
end
function feed_leave(obj) ini.write(__PATH_INI,"FEED","no_"..obj.KEY,obj.version) end

-- At the start, and when a new one has come
function feed_apply()
	local feed = kept()
	if not feed then return {} end
	local ok, changes = pcall(apply,feed)
	if not ok then
		if rt_log then rt_log("feed: "..tostring(changes)) end
		files.delete(FILE)
		return {}
	end
	cont_global:set(#feed_mine())
	return changes
end
-- The thread has found something: from the home page, where nothing that is open can change under the hand
function feed_poll()
	if not files.exists(UPDATES.."feed.txt") then return end
	files.delete(UPDATES.."feed.txt")
	local changes, n = feed_apply(), 0
	if #changes == 0 then return end
	catalog_news_start()
	news_forget()
	for i=1, #changes do if not (changes[i].obj.lab and not lab_on()) then n += 1 end end
	if n > 0 then ui.say(T("RT_FD_NEW",n),1400) end
end
