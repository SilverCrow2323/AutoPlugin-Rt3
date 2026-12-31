--[[

    Licensed by Creative Commons Attribution-ShareAlike 4.0
   http://creativecommons.org/licenses/by-sa/4.0/
   
   Designed By RG & Gdljjrod.
   
]]

-- Looks for what is new: this app, the lists, the newsletter, the apps
dofile("git/shared.lua")

-- How far it has got: the diary says it when the home page waits in vain
local function step(text)
	files.mkdir("ux0:data/AUTOPLUGRT/updates/")
	local fp = io.open("ux0:data/AUTOPLUGRT/updates/thread.txt","w")
	if fp then fp:write(text) fp:close() end
end
step("start")
PLUGINS_PORT = channel.new("PLUGINS_PORT")
cont_global = PLUGINS_PORT:pop()
step("network")
BACK_PORT, FRONT_PORT = channel.new("NET_BACK"), channel.new("NET_FRONT")
NET_BACK, NET_FRONT = BACK_PORT:pop(), FRONT_PORT:pop()
dofile("scripts/net.lua")
net_guard(NET_BACK,NET_FRONT,true)
-- After a standby the Wi-Fi takes a while: up to a minute and a half
step("wifi")
for _=1, 90 do
	if wlan.isconnected() or NET_FRONT and (tonumber(NET_FRONT:get()) or 0) > 1 then break end
	os.delay(1000)
end
step("self")

-- Newer versions of this app and of the apps it follows. The home page reads the answers when the .txt is there
local INI = "ux0:data/AUTOPLUGRT/config.ini"
local function said(name)
	local fp = io.open(UPDATES..name, "w")
	if fp then fp:write("1") fp:close() end
end
local function look_self()
	dofile("git/release.lua")
	if ini.read(INI,"UPDATE","self","1") == "1" then release_ask(APP_REPO.."/"..APP_PROJECT,"releases?per_page=8","self.json") end
	files.mkdir(UPDATES)
	if ini.read(INI,"UPDATE","self","1") != "1" or files.exists(UPDATES.."self.json") then said("self.txt") end	-- no answer: the home page asks
end
local function look_apps()
	-- GitHub answers sixty questions an hour to who has no account: the apps once a day
	local today = os.date("%Y%m%d")
	if ini.read(INI,"UPDATE","apps","1") != "1" or ini.read(INI,"UPDATE","day","") == today then return end
	dofile("plugins/apps.lua")
	for i=1, #apps do
		local tag = app_can_follow(apps[i]) and ini.read(INI,"APPTAG",app_key(apps[i]),"") or ""
		if tag != "" and tag != "no" then release_ask(apps[i].repo,"releases/latest",app_key(apps[i])..".json") end
	end
	ini.write(INI,"UPDATE","day",today)
	said("apps.txt")
end
if wlan.isconnected() then pcall(look_self) end
step("plugins")

-- The lists and the newsletter: what is newer than this version of the app
if wlan.isconnected() then pcall(function ()
	dofile("scripts/feed.lua")
	local feed, new = feed_fetch()
	if not feed then return end
	if new then said("feed.txt") end
	dofile("scripts/extras/newsfiles.lua")
	if news_fetch(feed_news(feed)) then said("news.txt") end
end) end
cont_global:lost()
if wlan.isconnected() then pcall(look_apps) end
-- the previews at every start: they show as soon as they are out
if wlan.isconnected() then pcall(function ()
	dofile("plugins/apps.lua")
	for i=1, #apps do if apps[i].cat == "PREVIEW" then preview_ask(apps[i]) end end
end) end
if wlan.isconnected() then pcall(function ()
	if ini.read(INI,"LAB","open","") != "1" or ini.read(INI,"LAB","look","1") != "1" then return end
	dofile("scripts/extras/lab.lua")
	if lab_fetch() then said("lab.txt") end
end) end
step("end")
