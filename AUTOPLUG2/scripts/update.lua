--[[
	AutoPlugin Rt - the app and the apps it installed keep themselves up to date from GitHub.
	The thread asks GitHub while the home page is already there; here is what follows.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

dofile("git/release.lua")
dofile("git/sha256.lua")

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
	return self_files(best)
end
-- What a release has for the edition that is here: { tag, date, file, sha }, nil without a package that can be checked
function self_files(rel, kind)
	local out, name = { tag = rel.tag, date = rel.date }, "-"..(kind or edition())..".vpk"
	for i=1, #rel.files do
		local f = rel.files[i]
		if f.name:sub(-#name) == name then out.file = f
		-- the list of what is inside: its SHA-256 comes from GitHub, not from the package
		elseif f.name:sub(-#name-10) == name..".files.txt" then out.sha, out.list = f.sha, f
		elseif f.name:sub(-11) == "-update.zip" then out.small = f end
	end
	return out.file and out or nil
end

-- CRC of a file as eight digits, or nil when the engine answers in a way that is not understood
local crc_ok = nil
local function crc_of(path)
	local ok, r = pcall(files.crc32, path)
	if not ok or not r then return nil end
	if type(r) == "string" then r = tonumber((r:gsub("^0x","")),16) end
	if type(r) != "number" then return nil end
	r = r % 4294967296
	return string.format("%04x%04x",math.floor(r/65536),r % 65536)
end
local function crc_works()
	if crc_ok == nil then
		files.write(UPDATES.."crc.txt","123456789")
		crc_ok = crc_of(UPDATES.."crc.txt") == "cbf43926"
		files.delete(UPDATES.."crc.txt")
	end
	return crc_ok
end

-- Unpacks next to the app and looks at every file before touching anything. true, or false and why
function self_prepare(vpk, new)
	local dir = UPDATES.."new/"
	files.delete(UPDATES.."ready.txt")
	files.delete(dir)
	files.mkdir(dir)
	files.extract(vpk, dir)
	local fp, list = io.open(dir.."git/files.txt","rb"), ""
	if fp then
		list = fp:read("*a") or ""
		fp:close()
	end
	if not new.sha or sha256(list) != new.sha then return false, "sha256" end
	if file_size(dir.."eboot.bin") == 0 or file_size(dir.."script.lua") == 0 then return false, "eboot.bin" end
	local rows, crc = {}, crc_works()
	for size, sum, name in list:gmatch("(%d+) (%x+) ([^\r\n]+)") do rows[#rows+1] = { size = tonumber(size), sum = sum, name = name } end
	for i=1, #rows do
		if i % 20 == 1 then ui.back() ui.wait(T("RT_UP_CHECK",new.tag),nil,i/#rows) end
		local r = rows[i]
		if file_size(dir..r.name) != r.size or (crc and r.size > 0 and crc_of(dir..r.name) != r.sum) then return false, r.name end
	end
	return self_ready(new, list, #rows)
end

-- What is in updates/new is good: from here on it can be put in place, also after a stop
function self_ready(new, list, count)
	local dir = UPDATES.."new/"
	-- a release with the wrong number inside would be installed again at every start
	local shared = files.read(dir.."git/shared.lua") or ""
	local inside = shared:match('APP_RELEASE = "([^"]+)"')
	if count < 20 or not inside or new.any and "v"..inside != new.tag or not new.any and not release_newer(inside, APP_RELEASE) then return false, "git/shared.lua" end
	files.delete(UPDATES.."apply.lua")
	files.delete(UPDATES.."files.txt")
	files.copy(dir.."git/apply.lua", UPDATES)
	files.copy(dir.."git/files.txt", UPDATES)
	if file_size(UPDATES.."apply.lua") != file_size(dir.."git/apply.lua") or file_size(UPDATES.."files.txt") != #list then return false, "apply.lua" end
	-- the way back of the update before this one ends here
	files.delete(UPDATES.."undo.txt")
	files.delete(UPDATES.."old/")
	files.delete(UPDATES.."trial.txt")
	files.write(UPDATES.."tag.txt", new.tag)
	files.write(UPDATES.."ready.txt", new.tag)
	return files.exists(UPDATES.."ready.txt")
end

-- Only the files that are not the same: the list of the release first, then the small package, and one by one what is not
-- in it. true when it is all here and good; "later" when it was put off; false: the whole VPK does it
local RAW, ONE_BY_ONE = "https://raw.githubusercontent.com/"..APP_REPO.."/"..APP_PROJECT.."/", 40
function self_small(new)
	if not new.small or not new.list or not new.sha or not files.exists("git/apply.lua") or not crc_works() then return false end
	local dir, text = UPDATES.."new/", T("RT_UP_GET",new.tag)
	files.delete(UPDATES.."ready.txt")
	files.delete(dir)
	files.mkdir(dir.."git/")
	local function no(why)
		files.delete(dir)
		files.delete(UPDATES.."new.zip")
		if why != "later" then rt_log("update "..new.tag..": the whole VPK, because "..why) end
		return why == "later" and "later" or false
	end
	local ok, why = fetch(new.list.url, dir.."git/files.txt", text, new.list.size)
	if not ok then return no(why) end
	local fp = io.open(dir.."git/files.txt","rb")
	local list = fp and fp:read("*a") or ""
	if fp then fp:close() end
	if sha256(list) != new.sha then return no("the list is not the one of the release") end
	ui.back()
	ui.wait(T("RT_UP_CHECK",new.tag))
	dofile("git/apply.lua")
	local need, count = update_need(list)
	if not need or #need == 0 then return no("nothing to compare") end
	ok, why = fetch(new.small.url, UPDATES.."new.zip", text.."\n"..T("RT_UP_SMALL",#need,count), new.small.size)
	if not ok then return no(why) end
	files.extract(UPDATES.."new.zip",dir)
	files.delete(UPDATES.."new.zip")
	local function good(f) return file_size(dir..f.name) == f.size and files.exists(dir..f.name) and (f.size == 0 or crc_of(dir..f.name) == f.crc) end
	local miss = {}
	for i=1, #need do
		if i % 20 == 1 then ui.back() ui.wait(T("RT_UP_CHECK",new.tag),nil,i/#need) end
		if not good(need[i]) then miss[#miss+1] = need[i] end
	end
	if #miss > ONE_BY_ONE then return no(#miss.." files are not in the small one") end
	for i=1, #miss do
		local f = miss[i]
		files.delete(dir..f.name)
		files.mkdir(dir..(f.name:match("^(.*/)") or ""))
		ok, why = fetch(RAW..new.tag.."/AUTOPLUG2/"..f.name:gsub("[^%w%-%._/]",function (c) return string.format("%%%02X",c:byte()) end), dir..f.name, text.."\n"..i.." / "..#miss, f.size)
		if not ok or not good(f) then return no(why == "later" and not ok and why or f.name) end
	end
	-- the one that puts it in place comes from the new version, or is the same
	if not files.exists(dir.."git/apply.lua") then files.copy("git/apply.lua",dir.."git/") end
	ok, why = self_ready(new, list, count)
	if not ok then return no(tostring(why)) end
	rt_log("update "..new.tag..": "..#need.." files of "..count)
	return true
end

function self_restart()
	if rt_trail_end then rt_trail_end() end	-- it is meant: not a crash
	os.restart()
	os.delay(3000)
	-- still here: the user opens it again
	os.message(T("RT_UP_REOPEN"))
	os.exit()
end

-- The version before the last update
function self_can_go_back()
	if not files.exists(UPDATES.."apply.lua") then return false end
	dofile(UPDATES.."apply.lua")
	return update_can_undo()
end
function self_go_back()
	local tag = files.read(UPDATES.."tag.txt") or APP_RELEASE
	if os.message(T("RT_UP_BACK_ASK",APP_RELEASE),1) != 1 then return end
	if change or ReloadConfig then tai.sync() end
	UPDATE_TEXT = T("RT_UP_BACK")
	if not update_undo() then os.message(T("RT_UP_HALF")) return end
	-- this one does not come back by itself
	files.write(UPDATES.."bad.txt",tag)
	rt_log("back from "..APP_RELEASE)
	self_restart()
end
-- A version that did not start here, or that the user sent away
local function refused(tag) return files.exists(UPDATES.."bad.txt") and files.read(UPDATES.."bad.txt") == tag end

-- Said when an update cannot be put in place. The package stays, for VitaShell, unless it is not ours
local function not_done(new, vpk, why, whole)
	local room, keep = files_room(), nil
	rt_log("update "..new.tag.." not done: "..tostring(why)..", files that can be opened: "..room)
	if whole and files.exists(vpk) then
		local name = "AutoPluginRt3-"..new.tag..".vpk"
		files.delete("ux0:data/"..name)
		files.rename(vpk,name)
		files.move(UPDATES..name,"ux0:data/")
		if file_size("ux0:data/"..name) > 0 or files.exists("ux0:data/"..name) then keep = "ux0:data/"..name end
	end
	files.delete(vpk)
	local text = T("RT_UP_FAILED",new.tag).."\n\n"..tostring(why)
	if room < 8 then text = text.."\n\n"..T("RT_FD_FULL") end
	if keep then text = text.."\n\n"..T("RT_UP_BY_HAND",keep) end
	os.message(text)
end

function self_update(new)
	-- objects nobody uses may still hold a file
	collectgarbage("collect")
	if files_room() < 8 then
		rt_log("update "..new.tag..": files that can be opened: "..files_room())
		os.message(T("RT_FD_FULL"))
		return false
	end
	ini.write(__PATH_INI,"UPDATE","tried",new.tag.." "..today())
	files.mkdir(UPDATES)
	buttons.homepopup(0)
	local small = self_small(new)
	buttons.homepopup(1)
	if small == "later" then return false end
	local free = os.devinfo("ux0:")
	if not small and free and tonumber(free.free) and tonumber(free.free) < new.file.size*5 then os.message(T("RT_AM_NO_SPACE","ux0:")) return false end
	local vpk = UPDATES.."new.vpk"
	local ok, why = small
	if not small then
		ok, why = fetch(new.file.url, vpk, T("RT_UP_GET",new.tag), new.file.size)
		if not ok then
			if why != "later" then
				ini.write(__PATH_INI,"UPDATE","tried","")	-- the network, not the version: again at the next start
				os.message(T("RT_UP_FAILED",new.tag))
			end
			return false
		end
		buttons.homepopup(0)
		ok, why = self_prepare(vpk, new)
		buttons.homepopup(1)
		if not ok then
			files.delete(UPDATES.."new/")
			not_done(new, vpk, why, why != "sha256")
			return false
		end
	end
	-- what was changed in config.txt is written before leaving
	if change or ReloadConfig then tai.sync() end
	UPDATE_TEXT = T("RT_UP_COPY",new.tag)
	dofile(UPDATES.."apply.lua")
	if update_apply() != true then
		if update_undo() then not_done(new, vpk, "apply", true)
		else rt_log("update "..new.tag.." half written") os.message(T("RT_UP_HALF",new.tag)) end
		return false
	end
	files.delete(vpk)
	-- a version chosen by hand stays: the newest one of today is not put back by itself, the next one is offered
	if new.newest and new.newest != new.tag then
		files.write(UPDATES.."bad.txt",new.newest)
		ini.write(__PATH_INI,"UPDATE","told",new.newest)
	else files.delete(UPDATES.."bad.txt") end
	rt_log("update "..APP_RELEASE.." -> "..new.tag)
	ini.write(__PATH_INI,"UPDATE","done",new.tag)
	ui.say(T("RT_UP_DONE",new.tag),1200)
	self_restart()
end

-- Every version that can take the place of this one. The betas before 3.0.0 have no list to be checked with
function self_versions()
	local list, all, kind = {}, release_read(UPDATES.."all.json"), edition()
	for i=1, #all do
		local v = all[i].tag:match("^v%d") and self_files(all[i],kind)
		if v and v.sha then list[#list+1] = v end
	end
	table.sort(list, function (a,b) return release_newer(a.tag,b.tag) end)
	return list
end
function self_change_page()
	ui.back()
	ui.wait(T("RT_UP_LOOK"),"AutoPlugin Rt:3",0)
	files.delete(UPDATES.."all.json")
	local there = wlan.isconnected() and release_ask(APP_REPO.."/"..APP_PROJECT,"releases?per_page=100","all.json")
	local list = there and self_versions() or {}
	files.delete(UPDATES.."all.json")
	if #list == 0 then
		-- without the network there is still the version before the last update, if it was kept
		if self_can_go_back() then self_go_back() else os.message(T("RT_UP_NET")) end
		return
	end
	ui.menu(T("RT_UP_CHANGE"), function ()
		local rows = {}
		for i=1, #list do
			local v = list[i]
			local here = v.tag == "v"..APP_RELEASE
			rows[i] = { text = "AutoPlugin Rt:3  "..v.tag:sub(2), icon = ICON.install, tint = here and ui.cyan or nil,
				desc = (v.date or "").."   "..tostring(files.sizeformat(v.file.size)), value = here and T("RT_UP_HERE") or i == 1 and T("RT_UP_NEWEST") or nil, chip = here and ui.green or i == 1 and ui.amber or nil,
				key = T("HUB_INSTALL"), funct = not here and function ()
					if os.message(T("RT_UP_CHANGE_ASK",v.tag:sub(2),APP_RELEASE),1) != 1 then return end
					v.any, v.newest = true, list[1].tag
					self_update(v)
				end or nil }
		end
		return rows
	end)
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
	if a.fixed then return nil end
	local name = app_key(a)..".json"
	if ask and not release_ask(a.repo,"releases/latest",name) then return nil end
	local rel = release_read(UPDATES..name)[1]
	local file = rel and app_file(a, rel)
	return file and { tag = rel.tag, date = rel.date, file = file } or nil
end

local function app_vpk_matches(vpk,id)
	local dir = UPDATES.."app-title-check/"
	files.delete(dir); files.mkdir(dir)
	local extracted = pcall(files.extract,vpk,dir)
	local matches = false
	if extracted and files.exists(dir.."sce_sys/param.sfo") then
		local title_path = dir:gsub("/+$","")
		local ok,info = pcall(game.info,title_path)
		matches = ok and type(info) == "table" and info.TITLE_ID == id
	end
	files.delete(dir)
	return matches
end

local function app_update(a, new)
	local dir = "ux0:data/AUTOPLUGRT/vpks/"
	files.mkdir(dir)
	local vpk = dir..a.id..".vpk"
	local ok, why = fetch(new.file.url, vpk, T("RT_UP_GET",a.name.." "..new.tag), new.file.size)
	if not ok then return false, why end
	if not vpk_whole(vpk) or not app_vpk_matches(vpk,a.id) then files.delete(vpk) return false, "net" end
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
function apps_update(list)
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
local self_seen, apps_seen, waited = false, false, 0
local PATIENCE = 24	-- twelve seconds of home page
function update_poll()
	if not self_seen and not files.exists(UPDATES.."self.txt") and wlan.isconnected() then
		waited += 1
		if waited == PATIENCE then -- the thread has not answered: asked from here, once
			rt_log("nothing from the thread, at: "..tostring(files.exists(UPDATES.."thread.txt") and files.read(UPDATES.."thread.txt") or "not started"))
			if __SELF then
				__file = T("RT_UP_LOOK")
				release_ask(APP_REPO.."/"..APP_PROJECT,"releases?per_page=8","self.json")
				__file = ""
			end
			files.mkdir(UPDATES)
			files.write(UPDATES.."self.txt","1")
		end
	end
	if not self_seen and files.exists(UPDATES.."self.txt") then
		self_seen = true
		local new = __SELF and self_newest(release_read(UPDATES.."self.json"))
		-- once a day for each version: a download put off or gone wrong does not come back at every start
		if new and not refused(new.tag) and ini.read(__PATH_INI,"UPDATE","tried","") != new.tag.." "..today() then self_update(new) end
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

-- The system keeps its own copy of the pictures of the LiveArea, made when the app was installed. An update from
-- here changes only ours: the pictures that differ go there too. Nothing is added, and the layout is left alone
function livearea_pictures()
	local meta = "ur0:appmeta/"..os.titleid().."/"
	local names, done = { "icon0.png", "pic0.png", "livearea/contents/bg0.png", "livearea/contents/startup.png" }, 0
	for i=1, #names do
		local ours, theirs = "sce_sys/"..names[i], meta..names[i]
		if files.exists(ours) and files.exists(theirs) and files.read(ours) != files.read(theirs) then
			files.copy(ours, (theirs:match("^(.*/)")))
			-- a copy that does not take the place of the one there: written over it
			if files.read(ours) != files.read(theirs) then
				local fp = io.open(theirs,"wb")
				if fp then fp:write(files.read(ours)) fp:close() end
			end
			done += 1
		end
	end
	return done
end

-- After the restart: what is new
function update_welcome()
	local bad = files.exists(UPDATES.."bad.txt") and files.read(UPDATES.."bad.txt")
	if bad and ini.read(__PATH_INI,"UPDATE","told","") != bad then
		ini.write(__PATH_INI,"UPDATE","told",bad)
		ini.write(__PATH_INI,"UPDATE","done","")
		os.message(T("RT_UP_CAME_BACK",bad,APP_RELEASE))
		return
	end
	local done = ini.read(__PATH_INI,"UPDATE","done","")
	if done == "" then return end
	ini.write(__PATH_INI,"UPDATE","done","")
	os.message(T("RT_UP_DONE",APP_RELEASE))
end

-- Settings: by hand, one thing at a time
function update_self_now()
	ui.back()
	ui.wait(T("RT_UP_LOOK"),"AutoPlugin Rt:3",0)
	if not wlan.isconnected() or not release_ask(APP_REPO.."/"..APP_PROJECT,"releases?per_page=8","self.json") then os.message(T("RT_UP_NET")) return end
	local new = self_newest(release_read(UPDATES.."self.json"))
	if new then self_update(new) else os.message(T("RT_UP_NONE").."\n\nAutoPlugin Rt:3 "..APP_RELEASE) end
end
function update_apps_now()
	if not wlan.isconnected() then os.message(T("RT_UP_NET")) return end
	local list, unknown = apps_newer(true)
	adopt(unknown, list)
	if #list > 0 then apps_update(list) else os.message(T("RT_UP_NONE")) end
end
