--[[
	AutoPlugin Rt - releases on GitHub: asking, reading, comparing. Also used by the thread.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

UPDATES = "ux0:data/AUTOPLUGRT/updates/"

local function read_all(path)
	local fp = io.open(path, "r")
	if not fp then return nil end
	local text = fp:read("*a")
	fp:close()
	return text
end

-- 3.0.0-beta.10 -> { 3, 0, 0 }, 10; a version without a "-" comes after all its betas
local function parts(v)
	v = tostring(v or "")
	local cut = v:find("%-")
	local main, tail = cut and v:sub(1,cut-1) or v, cut and v:sub(cut+1) or nil
	local a = {}
	for n in main:gmatch("%d+") do a[#a+1] = tonumber(n) end
	return a, tail and (tonumber(tail:match("%d+")) or 0) or nil
end

-- true when a is a later version than b
function release_newer(a, b)
	local x, bx = parts(a)
	local y, by = parts(b)
	for i=1, math.max(#x,#y) do
		local m, n = x[i] or 0, y[i] or 0
		if m != n then return m > n end
	end
	if bx == nil or by == nil then return bx == nil and by != nil end
	return bx > by
end

-- The answer of GitHub -> { { tag, pre, files = { { name, size, url } } } }
function release_read(path)
	local text, list, at = read_all(path), {}, 1
	if not text then return list end
	while true do
		local _, b, tag = text:find('"tag_name":%s*"([^"]+)"', at)
		if not b then break end
		local stop = text:find('"tag_name":', b, true) or #text+1
		local chunk = text:sub(b, stop-1)
		local rel = { tag = tag, pre = chunk:match('"prerelease":%s*(%a+)') == "true", date = chunk:match('"published_at":%s*"(%d+%-%d+%-%d+)'), files = {} }
		local from = 1
		while true do
			local s, e, url = chunk:find('"browser_download_url":%s*"([^"]+)"', from)
			if not s then break end
			rel.files[#rel.files+1] = { name = url:match("([^/]+)$"), size = tonumber(chunk:sub(from,s):match('.*"size":%s*(%d+)')) or 0,
				sha = chunk:sub(from,s):match('.*"digest":%s*"sha256:(%x+)"'), url = url }
			from = e
		end
		list[#list+1] = rel
		at = stop
	end
	return list
end

-- what: "releases?per_page=8" or "releases/latest"
function release_ask(repo, what, name)
	files.mkdir(UPDATES)
	files.delete(UPDATES..name)
	local res = http.download("https://api.github.com/repos/"..repo.."/"..what, UPDATES..name)
	if res and res.headers and res.headers.status_code == 200 and files.exists(UPDATES..name) then return true end
	files.delete(UPDATES..name)
	return false
end

-- Apps of plugins/apps.lua ------------------------------------------------------------------
-- Not by themselves: the ones that ask something before (warn), and Adrenaline, whose folder holds the PSP firmware
-- fixed: an old version that is kept on purpose. The newest release of its repository is another app
function app_can_follow(a) return not a.fixed and not a.warn and a.id != "PSPEMUCFW" and a.repo != nil and a.url:find("/releases/",1,true) != nil end
function app_key(a) return (a.repo:gsub("[^%w]","_"))..(a.fixed and "_"..a.id or "") end

-- What is only a preview: the newest release or prerelease that has a VPK -> { tag, file }, or nil
function preview_name(a) return "preview_"..app_key(a)..".json" end
function preview_ask(a) return release_ask(a.repo,"releases?per_page=10",preview_name(a)) end
function preview_read(a)
	local list, best = release_read(UPDATES..preview_name(a)), nil
	for i=1, #list do
		for k=1, #list[i].files do
			local n = list[i].files[k].name:lower()
			if not best and n:match("%.vpk$") and not n:find("debug",1,true) then best = { tag = list[i].tag, file = list[i].files[k] } end
		end
	end
	-- none out yet: the build that is being tried
	return best or a.try and { tag = a.try.tag, file = { name = a.try.url:match("([^/]+)$"), url = a.try.url, size = a.try.size } } or nil
end

-- The VPK of a release: the name asked for, or the one that is the same but for the version, or the only one
function app_file(a, rel)
	local function plain(n) return (n:lower():gsub("%d+","#"):gsub("[%.#]+","#")) end
	local want = a.latest or a.url:match("([^/]+)$")
	for i=1, #rel.files do if rel.files[i].name == want then return rel.files[i] end end
	for i=1, #rel.files do if rel.files[i].name:lower():match("%.vpk$") and plain(rel.files[i].name) == plain(want) then return rel.files[i] end end
	-- another name altogether: no doubt when it is the only package of the release
	local only, many = nil, 0
	for i=1, #rel.files do if rel.files[i].name:lower():match("%.vpk$") then only, many = rel.files[i], many+1 end end
	return many == 1 and only or nil
end
