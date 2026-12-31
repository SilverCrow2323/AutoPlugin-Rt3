--[[
	AutoPlugin Rt - the files of the plugins. The full edition carries them all, the standard one asks the
	repository for each when it is needed. plugins/files.lua lists them with their size.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

local LIST = "plugins/files.lua"
local TMP = "ux0:data/AUTOPLUGRT/asset_download/"
-- The memory card does not care about capital letters, the repository does
local real = {}
local function read_list()
	dofile(LIST)
	real = {}
	for rel in pairs(FILES) do real[rel:lower()] = rel end
end
read_list()

-- One more, or with another size: see scripts/feed.lua
function asset_known(rel, size)
	local old = real[rel:lower()]
	if old and old != rel then FILES[old] = nil end
	FILES[rel], real[rel:lower()] = size, rel
end

-- The file as the repository writes it, or nil when it does not have it
function asset_name(rel) return real[rel:lower()] end

function asset_url(rel)
	return string.format("https://raw.githubusercontent.com/%s/%s/master/%s/resources/%s", APP_REPO, APP_PROJECT, APP_FOLDER, rel)
end

-- How large the repository's is, or nil
function asset_size(rel) local name = asset_name(rel) return name and FILES[name] end
-- The files of a plugin that were kept from an older version of the list
function asset_forget(obj)
	if obj.archive then return end
	local list, sub = needed_files(obj), obj.own and obj.KEY:lower().."/" or ""
	for i=1, #list do
		local size = asset_size("plugins/"..sub..list[i])
		if size and files.exists(path_plugins..sub..list[i]) and file_size(path_plugins..sub..list[i]) != size then files.delete(path_plugins..sub..list[i]) end
	end
end

function asset_here(rel) return file_ok("resources/"..rel) end

-- The list of the repository, when the one in the app is older than the files
function assets_refresh()
	files.mkdir(TMP)
	local ok = http_file(string.format("https://raw.githubusercontent.com/%s/%s/master/%s/%s", APP_REPO, APP_PROJECT, APP_FOLDER, LIST), TMP.."files.lua")
	local text = ok and files.read(TMP.."files.lua") or nil
	files.delete(TMP.."files.lua")
	if not text or not text:match("^FILES = {.*}%s*$") then return false end
	files.write(LIST,text)
	read_list()
	return true
end

-- Makes sure that resources/<rel> is in the app. A file with the wrong size is never kept.
local refreshed = false
function asset(rel)
	if asset_here(rel) then return true end
	rel = asset_name(rel)
	if rel == nil then return false end
	files.mkdir(TMP)
	local name = files.nopath(rel)
	local old = __file
	if not __batch then __file = name end
	local ok = http_file(asset_url(rel),TMP..name)
	if ok and file_size(TMP..name) != FILES[rel] and not refreshed then
		refreshed = true
		assets_refresh()
	end
	ok = ok and file_size(TMP..name) == FILES[rel]
	if ok then
		local dir = "resources/"..files.nofile(rel)
		files.mkdir(dir)
		files.delete("resources/"..rel)
		files.move(TMP..name,dir)
		ok = asset_here(rel)
	end
	files.delete(TMP..name)
	if not __batch then __file = old end
	return ok
end

-- Path of a file of resources/plugins, downloaded first if it is not here
function plug(name)
	asset("plugins/"..name)
	return path_plugins..name
end

------------------------------------------------------------------ all of them
-- How many are here, how many there are, and the bytes that are missing
-- Only names: a file with the wrong size never gets into these folders
local function names_in(dir)
	local out, list = {}, files.exists(dir) and files.list(dir) or {}
	for i=1, #(list or {}) do if list[i].name then out[list[i].name:lower()] = true end end
	return out
end
function assets_count()
	local here, total, bytes, dirs = 0, 0, 0, {}
	for rel, size in pairs(FILES) do
		local dir = files.nofile(rel)
		if not dirs[dir] then dirs[dir] = names_in("resources/"..dir) end
		total += 1
		if dirs[dir][files.nopath(rel):lower()] then here += 1 else bytes += size end
	end
	return here, total, bytes
end

function assets_all()
	ui.back()
	message_wait()
	local here, total, bytes = assets_count()
	if here == total then os.message(T("RT_ALL_HERE")) return end
	local free = os.devinfo("ux0:")
	if free and tonumber(free.free) and tonumber(free.free) < bytes*2 then os.message(T("RT_AM_NO_SPACE","ux0:")) return end
	if os.message(T("RT_ALL_ASK",total-here,am_text(bytes)),1) != 1 then return end
	local list = {}
	for rel in pairs(FILES) do if not asset_here(rel) then list[#list+1] = rel end end
	table.sort(list)
	local done, row, stopped = 0, 0, false
	__batch = true
	buttons.homepopup(0)
	for i=1, #list do
		__file = i.." / "..#list.."   "..files.nopath(list[i])
		ui.step(i-1,#list)
		ui.header(T("RT_ALL"))
		ui.footer({ {scancel,T("RT_ALL_STOP")} })
		ui.wait(__file)
		ui.press()
		if ui.cancel() then stopped = true break end
		if asset(list[i]) then done += 1 row = 0 else row += 1 end
		-- no connection: there is no point in trying hundreds of times
		if row == 5 then break end
	end
	ui.step()
	buttons.homepopup(1)
	__batch, __file = nil, ""
	local left = #list-done
	os.message(left == 0 and T("RT_ALL_HERE") or T(stopped and "RT_ALL_STOPPED" or "RT_ALL_LEFT",done,left))
end
