--[[
	AutoPlugin Rt - what has changed in the lists of plugins and apps since the last time, for Rt:Newsletter.
	Licensed by Creative Commons Attribution-ShareAlike 4.0

	catalog_seen.txt has the lists as they were: kind|id|version. catalog_news.txt what came after:
	date|kind|id|version it had, empty for a new one|1 when it has been read
]]

local DIR = "ux0:data/AUTOPLUGRT/"
local SEEN, NEWS = DIR.."catalog_seen.txt", DIR.."catalog_news.txt"
local MOST = 60
local kept = nil

local function app_name(a) return a.id.."/"..(a.repo or a.name):gsub("[|%s]","") end
local function now()
	local out = {}
	for i=1, #plugins do if not plugins[i].REMOVE then out[#out+1] = { kind = "plugin", id = plugins[i].KEY, v = plugins[i].v or "", obj = plugins[i] } end end
	for i=1, #apps do if apps[i].cat != "PREVIEW" then out[#out+1] = { kind = "app", id = app_name(apps[i]), v = apps[i].v or "", obj = apps[i] } end end
	return out
end
local function write_seen(list)
	local text = {}
	for i=1, #list do text[i] = list[i].kind.."|"..list[i].id.."|"..list[i].v end
	files.write(SEEN,table.concat(text,"\n").."\n")
end
local function read_news()
	local out = {}
	local text = files.exists(NEWS) and files.read(NEWS) or ""
	for date, kind, id, old, read in text:gmatch("([%d%-]+)|(%l+)|([^|\n]+)|([^|\n]*)|(%d)") do out[#out+1] = { date = date, kind = kind, id = id, old = old, read = read } end
	return out
end
local function write_news(list)
	local text = {}
	for i=1, math.min(#list,MOST) do local n = list[i] text[i] = n.date.."|"..n.kind.."|"..n.id.."|"..n.old.."|"..n.read end
	files.write(NEWS,table.concat(text,"\n").."\n")
	kept = nil
end

-- At the start: the lists may have come with an update of the app, or from the net
function catalog_news_start()
	local list = now()
	if not files.exists(SEEN) then
		-- the first time everything would be new: only what came out in the last days before this version is
		local newest = ""
		for i=1, #list do if (list[i].obj.date or "") > newest then newest = list[i].obj.date end end
		local out = {}
		for i=1, #list do if list[i].obj.date == newest and newest != "" then out[#out+1] = { date = newest, kind = list[i].kind, id = list[i].id, old = "", read = "0" } end end
		write_news(out)
		write_seen(list)
		return
	end
	local had, out, day = {}, {}, os.date("%Y-%m-%d")
	for kind, id, v in (files.read(SEEN) or ""):gmatch("(%l+)|([^|\n]+)|([^\n]*)") do had[kind..id] = v end
	for i=1, #list do
		local old = had[list[i].kind..list[i].id]
		if old == nil then out[#out+1] = { date = day, kind = list[i].kind, id = list[i].id, old = "", read = "0" }
		elseif old != list[i].v and list[i].v != "" then out[#out+1] = { date = day, kind = list[i].kind, id = list[i].id, old = old == "" and "?" or old, read = "0" } end
	end
	if #out == 0 then return end
	-- the ones that were there, but for those that have changed again
	local again, before = {}, read_news()
	for i=1, #out do again[out[i].kind..out[i].id] = true end
	for i=1, #before do if not again[before[i].kind..before[i].id] then out[#out+1] = before[i] end end
	write_news(out)
	write_seen(list)
end
-- { { date, kind, obj, old, unread } }, the newest first. What is not for this console is left out
function catalog_news()
	if kept then return kept end
	local by, list = {}, now()
	for i=1, #list do by[list[i].kind..list[i].id] = list[i].obj end
	kept = {}
	local all = read_news()
	for i=1, #all do
		local obj = by[all[i].kind..all[i].id]
		if obj and not device_hides(obj) and not (obj.lab and not lab_on()) then kept[#kept+1] = { date = all[i].date, kind = all[i].kind, obj = obj, old = all[i].old, unread = all[i].read == "0" } end
	end
	return kept
end
function catalog_news_read()
	local all, some = read_news(), false
	for i=1, #all do if all[i].read == "0" then all[i].read, some = "1", true end end
	if some then write_news(all) news_forget() end
end
