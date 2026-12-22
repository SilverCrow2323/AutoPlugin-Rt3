--[[
	AutoPlugin Rt - the app and the apps it installed keep themselves up to date from GitHub.
	The thread asks GitHub while the home page is already there; here is what follows.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

dofile("git/release.lua")

__SELF = ini.read(__PATH_INI,"UPDATE","self","1") == "1"
__APPS = ini.read(__PATH_INI,"UPDATE","apps","1") == "1"
function update_set(what, on) ini.write(__PATH_INI,"UPDATE",what,on and "1" or "0") end

local function today() return os.date("%Y%m%d") end

-- A download that the user can put off with the back button. True, or false and "later" / "net"
local function fetch(url, dest, text, size)
	__file, __later = text.."\n"..T("RT_UP_LATER"), "on"
	local ok = http_file(url, dest)
	local later = __later == "stop"
	__file, __later = "", nil
	if ok and size > 0 and file_size(dest) != size then ok = false files.delete(dest) end
	return ok, later and "later" or "net"
end

------------------------------------------------------------------ AutoPlugin Rt
-- The files of the plugins are all here in the full edition
local function edition()
	for rel in pairs(FILES) do if not asset_here(rel) then return "standard" end end
	return "full"
end

-- The newest version after this one: { tag, file }. A beta looks at the betas too
function self_newest(list)
	local best = nil
	for i=1, #list do
		local rel = list[i]
		if (not rel.pre or APP_RELEASE:find("-",1,true)) and release_newer(rel.tag, best and best.tag or APP_RELEASE) then best = rel end
	end
	if not best then return nil end
	local kind = edition()
	for i=1, #best.files do
		if best.files[i].name:find("-"..kind..".vpk",1,true) and best.files[i].name:match("%.vpk$") then return { tag = best.tag, file = best.files[i] } end
	end
	return nil
end

-- Unpacks next to the app and looks at every file before touching anything
local function self_prepare(vpk, new)
	local dir = UPDATES.."new/"
	files.delete(UPDATES.."ready.txt")
	files.delete(dir)
	files.mkdir(dir)
	files.extract(vpk, dir)
	files.delete(vpk)
	local list = files.read(dir.."git/files.txt") or ""
	local n = 0
	for size, name in list:gmatch("(%d+) ([^\r\n]+)") do
		n += 1
		if file_size(dir..name) != tonumber(size) then return false end
	end
	-- a release with the wrong number inside would be installed again at every start
	local shared = files.read(dir.."git/shared.lua") or ""
	local inside = shared:match('APP_RELEASE = "([^"]+)"')
	if n < 20 or not inside or not release_newer(inside, APP_RELEASE) or file_size(dir.."eboot.bin") == 0 or file_size(dir.."script.lua") == 0 then return false end
	files.delete(UPDATES.."apply.lua")
	files.copy(dir.."git/apply.lua", UPDATES)
	files.copy(dir.."git/files.txt", UPDATES)
	if not files.exists(UPDATES.."apply.lua") or not files.exists(UPDATES.."files.txt") then return false end
	files.write(UPDATES.."ready.txt", new.tag)
	return files.exists(UPDATES.."ready.txt")
end

function self_update(new)
	ini.write(__PATH_INI,"UPDATE","tried",new.tag.." "..today())
	local free = os.devinfo("ux0:")
	if free and tonumber(free.free) and tonumber(free.free) < new.file.size*4 then os.message(T("RT_AM_NO_SPACE","ux0:")) return false end
	local vpk = UPDATES.."new.vpk"
	files.mkdir(UPDATES)
	local ok, why = fetch(new.file.url, vpk, T("RT_UP_GET",new.tag), new.file.size)
	if not ok then
		if why != "later" then os.message(T("RT_UP_FAILED",new.tag)) end
		return false
	end
	buttons.homepopup(0)
	ok = self_prepare(vpk, new)
	buttons.homepopup(1)
	if not ok then
		files.delete(UPDATES.."new/")
		os.message(T("RT_UP_FAILED",new.tag))
		return false
	end
	-- what was changed in config.txt is written before leaving
	if change or ReloadConfig then tai.sync() end
	UPDATE_TEXT = T("RT_UP_COPY",new.tag)
	dofile(UPDATES.."apply.lua")
	if update_apply() != true then os.message(T("RT_UP_HALF")) return false end
	ini.write(__PATH_INI,"UPDATE","done",new.tag)
	ui.say(T("RT_UP_DONE",new.tag),1200)
	os.restart()
	os.delay(3000)
	-- still here: the user opens it again
	os.message(T("RT_UP_REOPEN"))
	os.exit()
end

------------------------------------------------------------------ the apps
function app_followed(a)
	local tag = ini.read(__PATH_INI,"APPTAG",app_key(a),"")
	return tag != "" and tag != "no" and tag or nil
end

-- Two apps of the list can have the same place on the console: only the last one installed is followed
function app_follow(a, tag)
	for i=1, #apps do
		if apps[i].id == a.id and apps[i] != a and app_followed(apps[i]) then ini.write(__PATH_INI,"APPTAG",app_key(apps[i]),"") end
	end
	ini.write(__PATH_INI,"APPTAG",app_key(a),tag)
end

local function only_one(a)
	for i=1, #apps do if apps[i].id == a.id and apps[i] != a then return false end end
	return true
end

-- The newest file of an app: { tag, file }, from what the thread left or asking now
function app_newest(a, ask)
	local name = app_key(a)..".json"
	if ask and not release_ask(a.repo,"releases/latest",name) then return nil end
	local rel = release_read(UPDATES..name)[1]
	local file = rel and app_file(a, rel)
	return file and { tag = rel.tag, file = file } or nil
end

local function app_update(a, new)
	local dir = "ux0:data/AUTOPLUGRT/vpks/"
	files.mkdir(dir)
	local vpk = dir..a.id..".vpk"
	local ok, why = fetch(new.file.url, vpk, T("RT_UP_GET",a.name.." "..new.tag), new.file.size)
	if not ok then return false, why end
	__file = a.name
	__icon = image.load("imgs/apps/"..a.id..".png")
	if __icon then __icon:center() end
	local res = game.install(vpk,false)
	__icon, __file = nil, ""
	files.delete(vpk)
	-- the old one stays when the installation fails, so being there is not enough
	if not game.exists(a.id) or res == false or (type(res) == "number" and res < 0) then return false, "net" end
	app_follow(a, new.tag)
	return true
end

-- list: { { app, new } }. Says at the end what has been done
local function apps_update(list)
	local done, failed = {}, {}
	for i=1, #list do
		local ok, why = app_update(list[i].app, list[i].new)
		if ok then done[#done+1] = list[i].app.name.." "..list[i].new.tag
		elseif why == "later" then break
		else failed[#failed+1] = list[i].app.name end
	end
	local text = #done > 0 and T("RT_UP_APPS").."\n"..table.concat(done,"\n") or ""
	if #failed > 0 then text = text..(text != "" and "\n\n" or "")..T("RT_UP_APPS_FAILED").."\n"..table.concat(failed,"\n") end
	if text != "" then os.message(text) end
	return #done
end

-- Installed apps with something newer; and the ones whose version nobody wrote down
function apps_newer(ask)
	local list, unknown = {}, {}
	for i=1, #apps do
		local a = apps[i]
		if app_can_follow(a) and game.exists(a.id) then
			local tag = app_followed(a)
			if ask then
				ui.back()
				ui.wait(T("RT_UP_LOOK"),a.name,i/#apps)
			end
			if tag then
				local new = app_newest(a, ask)
				if new and new.tag != tag and not release_newer(tag, new.tag) then list[#list+1] = { app = a, new = new } end
			elseif only_one(a) and ini.read(__PATH_INI,"APPTAG",app_key(a),"") != "no" then unknown[#unknown+1] = a end
		end
	end
	return list, unknown
end

-- Apps installed before this, or by other means: asked about once
local function adopt(unknown, list)
	if #unknown == 0 then return end
	local names = {}
	for i=1, #unknown do names[i] = unknown[i].name end
	local yes = os.message(T("RT_UP_FOLLOW",table.concat(names,", ")),1) == 1
	for i=1, #unknown do
		if yes then
			ui.back()
			ui.wait(T("RT_UP_LOOK"),unknown[i].name,i/#unknown)
			local new = app_newest(unknown[i], true)
			if new then list[#list+1] = { app = unknown[i], new = new } end
		else ini.write(__PATH_INI,"APPTAG",app_key(unknown[i]),"no") end
	end
end

------------------------------------------------------------------ when
-- From the home page, now and then, until the thread has answered
local self_seen, apps_seen = false, false
function update_poll()
	if not self_seen and files.exists(UPDATES.."self.txt") then
		self_seen = true
		local new = __SELF and self_newest(release_read(UPDATES.."self.json"))
		-- once a day for each version: a download put off or gone wrong does not come back at every start
		if new and ini.read(__PATH_INI,"UPDATE","tried","") != new.tag.." "..today() then self_update(new) end
	end
	if self_seen and not apps_seen and files.exists(UPDATES.."apps.txt") then
		apps_seen = true
		if __APPS then
			local list, unknown = apps_newer(false)
			adopt(unknown, list)
			if #list > 0 then apps_update(list) end
		end
	end
end

-- After the restart: what is new
function update_welcome()
	local done = ini.read(__PATH_INI,"UPDATE","done","")
	if done == "" then return end
	ini.write(__PATH_INI,"UPDATE","done","")
	os.message(T("RT_UP_DONE",APP_RELEASE))
end

-- Settings: all of it, now
function update_now()
	ui.back()
	ui.wait(T("RT_UP_LOOK"),"AutoPlugin Rt",0)
	if not wlan.isconnected() or not release_ask(APP_REPO.."/"..APP_PROJECT,"releases?per_page=5","self.json") then os.message(T("RT_UP_NET")) return end
	local new = self_newest(release_read(UPDATES.."self.json"))
	local list, unknown = apps_newer(true)
	adopt(unknown, list)
	local any = #list > 0 or new != nil
	if #list > 0 then apps_update(list) end
	if new then self_update(new) end
	if not any then os.message(T("RT_UP_NONE").."\n\nAutoPlugin Rt "..APP_RELEASE) end
end
