--[[
	AutoPlugin2 - install / uninstall engine (no drawing here).

	Licensed by Creative Commons Attribution-ShareAlike 4.0
	http://creativecommons.org/licenses/by-sa/4.0/

	Order of an install: check -> download -> copy -> verify -> config.txt.
	config.txt is only touched when every file is in place.
	The record fields are described in plugins/README.md.
]]

local QMR = "QuickMenuReborn.suprx"

-- LANGUAGE text with %s arguments
function T(key, ...)
	local text = LANGUAGE[key] or key
	if select("#", ...) > 0 then return string.format(text, ...) end
	return text
end

function plugin_title(obj)
	local name = obj.name or obj.path or "?"
	return name:match("^(.-)%s+by%s+.+$") or name
end

function plugin_author(obj)
	return (obj.name or ""):match("^.-%s+by%s+(.+)$") or ""
end

function quickmenu_reborn_data_path()
	-- Prefer the folder that already holds the host resource: older installs
	-- can leave an empty folder on the other storage.
	if files.exists("ux0:QuickMenuReborn/qmr_plugin.rco") then return "ux0:QuickMenuReborn/" end
	if files.exists("ur0:QuickMenuReborn/qmr_plugin.rco") then return "ur0:QuickMenuReborn/" end
	if files.exists("ux0:QuickMenuReborn/") then return "ux0:QuickMenuReborn/" end
	return "ur0:QuickMenuReborn/"
end

local function has(list, value)
	for i=1, #(list or {}) do
		if list[i]:lower() == value:lower() then return true end
	end
	return false
end

-- QuickLauncher, DolceWiFi... are files loaded by QuickMenuReborn, not lines of their own
local function is_addon(obj) return obj.path == QMR and obj.config != nil end
function is_quick_addon(obj) return is_addon(obj) end

local function is_binary(name)
	local ext = files.ext(name):lower()
	return ext == "skprx" or ext == "suprx"
end

---------------------------------------------------------------- what a record is made of

local function main_file(obj)
	if obj.path:find("udcd_uvc_", 1, true) then
		return hw.model() == "Vita Fat" and "udcd_uvc_oled_off.skprx" or "udcd_uvc_lcd_off.skprx"
	end
	return obj.path
end

-- Lines written in config.txt: { file, line, sections }
function plugin_lines(obj)
	local lines, dir = {}, path_tai..(obj.dir or "")
	local function add(file, section, more)
		for i=1, #lines do
			if lines[i].file:lower() == file:lower() then
				table.insert(lines[i].sections, section)
				return
			end
		end
		local sections = { section }
		for i=1, #(more or {}) do sections[#sections+1] = more[i] end
		lines[#lines+1] = { file = file, line = dir..file, sections = sections }
	end
	if not is_addon(obj) then add(main_file(obj), obj.section or "ALL", obj.sections) end
	if obj.path2 and obj.section2 then add(obj.path2, obj.section2) end
	if obj.path3 and obj.section3 then add(obj.path3, obj.section3)
	elseif obj.section3 and obj.path2 then add(obj.path2, obj.section3) end
	if obj.path == "sysident.suprx" then add("sysident.skprx", "KERNEL") end
	if obj.path == "adrenaline_kernel.skprx" then lines[1].line = "ux0:app/PSPEMUCFW/sce_module/adrenaline_kernel.skprx" end
	return lines
end

-- Files copied to ur0:tai
local function tai_files(obj)
	local list = {}
	if obj.path == "adrenaline_kernel.skprx" then return list end
	if is_addon(obj) then list[1] = QMR else list[1] = main_file(obj) end
	if obj.path2 then list[#list+1] = obj.path2 end
	if obj.path3 then list[#list+1] = obj.path3 end
	if obj.path == "sysident.suprx" then list[#list+1] = "sysident.skprx" end
	return list
end

-- "?" lets the user choose a game, "?*" a game or *ALL
-- The titles of a plugin that are on this console. An official app has another ID in each region: its name counts too
function app_ids(obj)
	local out, seen = {}, {}
	local function add(id)
		if not seen[id] then seen[id] = true out[#out+1] = id end
	end
	for i=1, #(obj.games or {}) do if game.exists(obj.games[i]) then add(obj.games[i]) end end
	local list = obj.revived and game.list(__GAME_LIST_APP) or {}
	for i=1, #list do
		local id = list[i].id
		if id and id:match("^PCS") and (list[i].title or ""):lower():find(obj.revived:lower(),1,true) then add(id) end
	end
	return out
end

function plugin_pick(obj)
	if obj.games then return "list" end
	if obj.section == "?*" or obj.section2 == "?*" then return "all" end
	if obj.section == "?" or obj.section2 == "?" then return "game" end
	return nil
end

-- Every place where a file is loaded: { section, path }
function plugin_places(obj, file)
	local found, all = {}, tai.findALL(file)
	for i=1, #all do
		local path = tai.gameid[all[i].section].prx[all[i].index].path
		local mine = true
		if obj.dir and not path:lower():find(obj.dir:lower(), 1, true) then mine = false end
		if obj.not_in and path:lower():find(obj.not_in:lower(), 1, true) then mine = false end
		if mine then found[#found+1] = { section = all[i].section, path = path } end
	end
	return found
end

-- "on", "part" (something is missing) or "off"
function plugin_state(obj)
	local lines, total, ok, main_on = plugin_lines(obj), 0, 0, false
	for i=1, #lines do
		total += 1
		local places, good = plugin_places(obj, lines[i].file), false
		for j=1, #places do
			if files.exists(places[j].path) then good = true end
		end
		if good then ok += 1 end
		if #places > 0 and i == 1 then main_on = true end
	end
	if is_addon(obj) then
		main_on = files.exists(quickmenu_reborn_data_path()..obj.config)
		total += 1
		if main_on then ok += 1 end
	end
	if total > 0 and ok == total then
		-- without its libraries it is there and does not work
		for i=1, #(obj.needs or {}) do if not file_loaded(obj.needs[i]) then return "part" end end
		return "on"
	end
	-- a shared helper (ioplus...) alone does not make the plugin installed
	if main_on then return "part" end
	return "off"
end

-- Titles where the plugin is active, when the user chose them
function plugin_games(obj)
	local out = {}
	if not plugin_pick(obj) then return out end
	local lines = plugin_lines(obj)
	for i=1, #lines do
		if lines[i].sections[1]:sub(1,1) == "?" then
			local places = plugin_places(obj, lines[i].file)
			for j=1, #places do out[#out+1] = places[j].section end
		end
	end
	return out
end

---------------------------------------------------------------- files

function file_size(path)
	local fp = io.open(path, "rb")
	if not fp then return 0 end
	local size = fp:seek("end")
	fp:close()
	return size or 0
end

-- A page saved instead of a plugin (wrong Wi-Fi, moved link) must never reach ur0:tai
function file_ok(path)
	if not files.exists(path) then return false end
	local ext = files.ext(path):lower()
	local want = nil
	if ext == "skprx" or ext == "suprx" then want = "SCE" elseif ext == "prx" then want = "prx" elseif ext == "zip" or ext == "vpk" then want = "PK" end
	if not want then return file_size(path) > 0 end
	local fp = io.open(path, "rb")
	if not fp then return false end
	local head = fp:read(4) or ""
	fp:close()
	-- PSP modules are either plain ELF or signed (~PSP)
	if want == "prx" then return head:sub(2, 4) == "ELF" or head == "~PSP" end
	return head:sub(1, #want) == want
end

function http_file(url, dest)
	files.delete(dest)
	local res = http.download(url, dest)
	if res and res.headers and res.headers.status_code == 200 then
		local expected = tonumber(res.headers.content_length or res.headers["content-length"] or res.headers["Content-Length"])
		local actual = file_size(dest)
		if (not expected or expected == actual) and file_ok(dest) then return true end
	end
	files.delete(dest)
	return false
end

-- A VPK that is there from its first byte to its last. What a site gives in its place (a page, half a file) must not
-- get to the engine: it does not check, and may close the app
function vpk_whole(path)
	local fp = io.open(path,"rb")
	if not fp then return false end
	local head = fp:read(4)
	local size = fp:seek("end") or 0
	local start = math.max(0,size-66000)
	fp:seek("set",start)
	local tail = fp:read("*a") or ""
	local eocd, pos = nil, 1
	while true do
		local found = tail:find("PK\5\6",pos,true)
		if not found then break end
		eocd, pos = found, found + 1
	end
	local function u16(s,i)
		local a,b = s:byte(i,i+1)
		if not b then return nil end
		return a + b*256
	end
	local function u32(s,i)
		local a,b,c,d = s:byte(i,i+3)
		if not d then return nil end
		return a + b*256 + c*65536 + d*16777216
	end
	if not eocd or #tail < eocd + 21 then fp:close(); return false end
	local disk, first_disk = u16(tail,eocd+4), u16(tail,eocd+6)
	local disk_entries, entries = u16(tail,eocd+8), u16(tail,eocd+10)
	local cd_size, cd_offset = u32(tail,eocd+12), u32(tail,eocd+16)
	local comment = u16(tail,eocd+20)
	local eocd_abs = start + eocd - 1
	local valid = head == "PK\3\4" and size > 1000
		and disk == 0 and first_disk == 0 and entries and entries > 0
		and disk_entries == entries and cd_size and cd_size > 0
		and cd_offset and cd_offset + cd_size <= eocd_abs
		and comment and eocd + 21 + comment == #tail
	local cd_sig
	if valid then
		if cd_offset >= start and cd_offset + 4 <= start + #tail then
			cd_sig = tail:sub(cd_offset - start + 1, cd_offset - start + 4)
		else
			fp:seek("set",cd_offset)
			cd_sig = fp:read(4)
		end
	end
	fp:close()
	return valid and cd_sig == "PK\1\2"
end

-- Archives keep their own folder, so two plugins can ship a file with the same name
function plugin_cache(obj)
	if obj.archive or obj.own then return path_plugins..obj.KEY:lower().."/" end
	return path_plugins
end

function needed_files(obj)
	local list = tai_files(obj)
	if obj.config then list[#list+1] = obj.config end
	if obj.config2 then list[#list+1] = obj.config2 end
	if obj.dl then list[#list+1] = obj.dl end
	for i=1, #(obj.extra or {}) do list[#list+1] = obj.extra[i].file end
	return list
end

local function url_of(obj, file)
	local fields = { "path", "path2", "path3", "qm", "qm2", "config", "config2", "dl" }
	for i=1, #fields do
		if obj[fields[i]] == file and obj[fields[i].."_url"] then return obj[fields[i].."_url"] end
	end
	return string.format("https://raw.githubusercontent.com/%s/%s/master/%s/resources/plugins/%s", APP_REPO, APP_PROJECT, APP_FOLDER, file)
end

local function qm_files(obj)
	local list = {}
	if obj.qm then list[#list+1] = obj.qm end
	if obj.qm2 then list[#list+1] = obj.qm2 end
	return list
end

-- Looks for a file in all the folders of an unpacked archive
local function is_dir(e) return e.directory == true or e.directory == 1 end
local function find_file(dir, name, depth)
	local list = files.exists(dir) and files.list(dir) or {}
	for i=1, #list do
		if not is_dir(list[i]) and list[i].name:lower() == name:lower() then return dir..list[i].name end
	end
	for i=1, #list do
		local found = is_dir(list[i]) and depth > 0 and find_file(dir..list[i].name.."/", name, depth-1)
		if found then return found end
	end
	return nil
end

-- Makes sure every file is in the app; downloads only what is missing.
-- Returns true, or false and the file that could not be had.
function ensure_plugin_assets(obj)
	local cache, wanted = plugin_cache(obj), needed_files(obj)
	local optional = qm_files(obj)
	local tmp = "ux0:data/AUTOPLUGRT/plugin_download/"

	-- one kept from before an update of the app is not the one of the list
	if wlan.isconnected() then asset_forget(obj) end
	local missing = {}
	for i=1, #wanted do
		if not file_ok(cache..wanted[i]) and not files.exists(cache..wanted[i].."/") then missing[#missing+1] = wanted[i] end
	end
	for i=1, #optional do
		if not file_ok(cache..optional[i]) then missing[#missing+1] = optional[i] end
	end
	if #missing == 0 then return true end

	-- the repository of the app first: one place, sizes known. Then the page of the author
	local sub = (obj.archive or obj.own) and "plugins/"..obj.KEY:lower().."/" or "plugins/"
	local left = {}
	for i=1, #missing do if not asset(sub..missing[i]) then left[#left+1] = missing[i] end end
	missing = left
	if #missing == 0 then return true end

	files.mkdir(tmp)
	if obj.archive then
		__file = obj.archive
		local ok, bad = http_file(obj.archive_url, tmp..obj.archive), obj.archive
		if ok then
			files.mkdir(tmp.."x/")
			files.extract(tmp..obj.archive, tmp.."x/")
			files.mkdir(cache)
			local dirs = obj.archive_dirs or { "" }
			for i=1, #missing do
				local from = nil
				for d=1, #dirs do
					if files.exists(tmp.."x/"..dirs[d]..missing[i]) then from = tmp.."x/"..dirs[d]..missing[i] break end
				end
				from = from or find_file(tmp.."x/", missing[i], 5)
				if from then
					files.delete(cache..missing[i])
					files.move(from, cache)
				end
				if not file_ok(cache..missing[i]) and not has(optional, missing[i]) then ok, bad = false, missing[i] end
			end
		end
		files.delete(tmp)
		return ok, bad
	end

	if obj.own then files.mkdir(cache) end
	for i=1, #missing do
		__file = missing[i]
		local url = url_of(obj, missing[i])
		-- what the repository has was already tried, with its size checked
		local tried = asset_name("plugins/"..missing[i]) and url:find("/"..APP_PROJECT.."/", 1, true)
		if not tried and http_file(url, tmp..missing[i]) then
			files.delete(cache..missing[i])
			files.move(tmp..missing[i], cache)
		elseif not has(optional, missing[i]) then
			files.delete(tmp)
			return false, missing[i]
		end
	end
	files.delete(tmp)
	return true
end

-- Forgets the files kept in the app, so the next install downloads them again
function drop_plugin_assets(obj)
	local cache, list, qm = plugin_cache(obj), needed_files(obj), qm_files(obj)
	for i=1, #qm do list[#list+1] = qm[i] end
	for i=1, #list do files.delete(cache..list[i]) end
end

-- Copies and checks the result
function put_file(src, dir)
	files.mkdir(dir)
	files.copy(src, dir)
	local dest = dir..files.nopath(src)
	return files.exists(dest) and file_size(dest) == file_size(src)
end

---------------------------------------------------------------- checks

-- True when another active plugin of the catalogue uses this file
local function used_by_others(obj, file)
	for i=1, #plugins do
		local other = plugins[i]
		if other.KEY != obj.KEY and other.path and other.path:lower() != file:lower() and other.path:lower() != obj.path:lower() then
			local uses = has(other.needs, file) or has({ other.path2 or "", other.path3 or "" }, file)
			if uses and #tai.findALL(other.path) > 0 then return true end
		end
	end
	return false
end

-- A line of config.txt that loads it, and the file it names
function file_loaded(file)
	local all = tai.findALL(file)
	for i=1, #all do if files.exists(tai.gameid[all[i].section].prx[all[i].index].path) then return true end end
	return false
end

function plugin_file_wanted(obj, file) return used_by_others(obj, file) end

-- First reason why the plugin cannot run on this console, or nil
function plugin_blocked(obj)
	if obj.hw and hw.model() != obj.hw then return T("HUB_ONLY_HW", obj.hw) end
	if obj.path:lower():find("udcd_uvc", 1, true) and hw.model() == "PlayStation TV" then return T("INSTALLP_WARNING_UDCD") end
	if obj.path == "pspemu-colour-crunch.skprx" and hw.model() != "Vita Slim" then return T("INSTALLP_LCDCOLOURSPACECHANGE") end
	if obj.fw and not has(obj.fw, __VERSION) then return T("HUB_ONLY_FW", table.concat(obj.fw, " / "), __VERSION) end
	if (obj.qm_required or is_addon(obj)) and #tai.findALL(QMR) == 0 and not is_addon(obj) then return T("INSTALLP_WARNING_QMR_REQUIRED") end
	if obj.path == "AutoBoot.suprx" and tai.find("main", "vdb_daemon.suprx") then return T("INSTALLP_WARNING_AUTOBOOT") end
	if obj.requires and #tai.findALL(obj.requires) == 0 then return T("HUB_REQUIRES", obj.requires) end
	return nil
end

-- The plugin of the list whose main file is this one
local function record_of(file)
	local first
	for i=1, #plugins do
		if plugins[i].path and plugins[i].path:lower() == file:lower() and not is_addon(plugins[i]) then
			-- two can have the same file name in two folders: the one that is active
			if plugin_state(plugins[i]) != "off" then return plugins[i] end
			first = first or plugins[i]
		end
	end
	return first
end
-- The name of a file of the lists, for who reads
function plugin_of(file)
	local obj = record_of(file)
	return obj and plugin_title(obj) or file
end

---------------------------------------------------------------- prerequisites
-- What a plugin or an app cannot do without, and is not one of its files:
--   needs = the libraries of a plugin (ioPlus, kuio...), requires / qm_required = another plugin of the list,
--   needs of an app = files of plugins, libshacccg.suprx, "app:TITLEID"
local SHACC = { "ur0:data/libshacccg.suprx", "ur0:data/external/libshacccg.suprx" }
local function app_of(id) for i=1, #(apps or {}) do if apps[i].id == id then return apps[i] end end end
-- Gives back { { file = its name, have = it is there and works, rec = its plugin, app = the app that brings it } },
-- each with its own before it
function plugin_pre(obj)
	local out, seen = {}, {}
	local function add(file)
		if seen[file:lower()] then return end
		seen[file:lower()] = true
		local id = file:match("^app:(%w+)$")
		if id then
			local a = app_of(id)
			out[#out+1] = { file = a and (a.name:gsub("%s+%d+$","")) or id, have = game.exists(id), app = a }
		elseif file == "libshacccg.suprx" then
			out[#out+1] = { file = file, have = files.exists(SHACC[1]) or files.exists(SHACC[2]), app = app_of("SHRKBR33D") }
		else
			local rec = record_of(file)
			if rec then
				for i=1, #(rec.needs or {}) do add(rec.needs[i]) end
				if rec.requires then add(rec.requires) end
			end
			out[#out+1] = { file = file, have = file_loaded(file), rec = rec }
		end
	end
	if (obj.qm_required or is_addon(obj)) then add(QMR) end
	if obj.requires then add(obj.requires) end
	for i=1, #(obj.needs or {}) do add(obj.needs[i]) end
	return out
end
-- Puts in what is missing. first: only the other plugins, before the files of this one. False when one could not be had
function pre_install(obj)
	local list = plugin_pre(obj)
	for i=1, #list do
		local p = list[i]
		if not p.have and p.rec and p.rec.path != "adrenaline_kernel.skprx" then
			-- its line can be there with the file gone: installing puts back both
			if not plugins_installation(p.rec, { quiet = true, app = false }) then return false, p.file end
		elseif not p.have and p.app then
			if os.message(T("RT_PRE_ASK",obj.title or obj.name,p.file,p.app.name),1) == 1 then
				app_get(p.app)
				if p.file == "libshacccg.suprx" and game.exists(p.app.id) then os.message(T("RT_PRE_SHARK",p.app.name)) end
			end
		end
	end
	return true
end
-- The active plugins and the apps that need this file
function plugin_users(file)
	local out, low = {}, file:lower()
	for i=1, #plugins do
		local p = plugins[i]
		local uses = p.requires and p.requires:lower() == low or low == QMR:lower() and (p.qm_required or is_addon(p))
		for k=1, #(p.needs or {}) do uses = uses or p.needs[k]:lower() == low end
		if uses and p.path and p.path:lower() != low and #tai.findALL(p.path) > 0 then out[#out+1] = plugin_title(p) end
	end
	for i=1, #(apps or {}) do
		for k=1, #(apps[i].needs or {}) do if apps[i].needs[k]:lower() == low and game.exists(apps[i].id) then out[#out+1] = apps[i].name end end
	end
	return out
end
-- Before a library is taken away or turned off: who stops working
function pre_leave(obj)
	local users = obj.path and plugin_users(obj.path) or {}
	return #users == 0 or os.message(T("RT_PRE_USED",plugin_title(obj),table.concat(users,", ")),1) == 1
end

-- The rules of the groups say it too: same letter, alone, no
local function group_fight(a, b)
	return a.x and a.x == b.x or a.alone or b.alone or a.no == b.key or b.no == a.key
end
local function group_enemies(obj)
	local out, me = {}, nil
	for g=1, #GROUPS do
		local items = GROUPS[g].items
		for i=1, #items do if "INSTALLP_DESC_"..items[i].key == obj.KEY or items[i].key == obj.KEY then me = items[i] end end
		if me then
			for i=1, #items do
				if items[i] != me and group_fight(me,items[i]) then
					for p=1, #plugins do if plugins[p].KEY == "INSTALLP_DESC_"..items[i].key or plugins[p].KEY == items[i].key then out[#out+1] = plugins[p] end end
				end
			end
			return out
		end
	end
	return out
end

-- Every plugin this one is known to fight with, whichever of the two says it, installed or not: names for its card
function plugin_fights(obj)
	local names, seen = {}, { [plugin_title(obj)] = true }
	local function add(name) if not seen[name] then seen[name] = true names[#names+1] = name end end
	for i=1, #(obj.clash or {}) do add(plugin_of(obj.clash[i])) end
	local known = file_conflicts(obj.path)
	for i=1, #known do if known[i].sure then add(known[i].name) end end
	for i=1, #(obj.replaces or {}) do if record_of(obj.replaces[i]) then add(plugin_of(obj.replaces[i])) end end
	local own = is_addon(obj) and {} or tai_files(obj)
	for i=1, #plugins do
		local other = plugins[i]
		if other.KEY != obj.KEY then
			for j=1, #(other.clash or {}) do if has(own,other.clash[j]) then add(plugin_title(other)) end end
			for j=1, #(other.replaces or {}) do if has(own,other.replaces[j]) then add(plugin_title(other)) end end
		end
	end
	local group = group_enemies(obj)
	for i=1, #group do add(plugin_title(group[i])) end
	table.sort(names, function (a, b) return a:lower() < b:lower() end)
	return names
end

-- A file that more than one plugin brings (ioplus, kuio): being there does not say which of them is
local function shared_file(obj, file)
	for i=1, #plugins do
		local other = plugins[i]
		if other.path and other.path:lower() != obj.path:lower() and (has(other.needs, file) or has({ other.path2 or "", other.path3 or "" }, file)) then return true end
	end
	return false
end

-- True also when only its settings page or its second file has been left in config.txt
function plugin_file_active(file)
	if #tai.findALL(file) > 0 then return true end
	local obj = record_of(file)
	local lines = obj and plugin_lines(obj) or {}
	for i=2, #lines do
		if #tai.findALL(lines[i].file) > 0 and not shared_file(obj, lines[i].file) then return true end
	end
	return false
end

-- Takes a plugin out of config.txt with all its lines
function plugin_drop(file)
	local obj = record_of(file)
	if obj and plugin_uninstall_record(obj) then return true end
	return remove_line(file)
end

-- Active plugins that cannot run together with this one, whichever of the two says so
function plugin_clashes(obj)
	local found = {}
	local function add(file)
		file = file:lower()
		if plugin_file_active(file) and not has(found, file) then found[#found+1] = file end
	end
	for i=1, #(obj.clash or {}) do add(obj.clash[i]) end
	for i=1, #CONFLICTS do
		local c = CONFLICTS[i]
		if c[5] and not c[6] then
			for j=1, #c[2] do
				if c[1]:lower() == obj.path:lower() then add(c[2][j]) elseif c[2][j]:lower() == obj.path:lower() then add(c[1]) end
			end
		end
	end
	local own = tai_files(obj)
	for i=1, #own do own[i] = own[i]:lower() end
	for i=1, #plugins do
		local other = plugins[i]
		if other.clash and other.KEY != obj.KEY and other.path != QMR and not has(own, other.path:lower()) and plugin_file_active(other.path) then
			for j=1, #other.clash do
				if has(own, other.clash[j]:lower()) then add(other.path) end
			end
		end
	end
	-- and those of its group, or another version of it. The add-ons of QuickMenuReborn: plugin_rivals
	if not is_addon(obj) then
		local group = group_enemies(obj)
		for i=1, #group do if not is_addon(group[i]) and not has(own, group[i].path:lower()) then add(group[i].path) end end
		for i=1, #(obj.replaces or {}) do if record_of(obj.replaces[i]) and not has(own, obj.replaces[i]:lower()) then add(obj.replaces[i]) end end
	end
	return found
end

-- Add-ons of QuickMenuReborn have no line in config.txt: the group page says which ones cannot stay together
function plugin_rivals(obj)
	local found, me = {}, nil
	local ms = obj.group and obj.group.members or {}
	for i=1, #ms do if ms[i].obj == obj then me = ms[i] end end
	if not me or not is_addon(obj) then return found end
	for i=1, #ms do
		local o = ms[i]
		if o != me and me.x and me.x == o.x and is_addon(o.obj) and plugin_state(o.obj) != "off" then found[#found+1] = o.obj end
	end
	return found
end

---------------------------------------------------------------- config.txt

local function mark(section)
	if section:upper() == "KERNEL" or section:upper() == "MAIN" then change = true else ReloadConfig = true end
end

function remove_line(file)
	local all = tai.findALL(file)
	for i=1, #all do
		tai.del(all[i].section, file)
		mark(all[i].section)
	end
	return #all > 0
end

-- Lines above which / below which the new one has to go
local function position(obj, section)
	local sect = tai.gameid[section]
	if not sect then return nil end
	if obj.top then return 1 end
	local function below_header(file, plus)
		local idx = tai.find(section, file)
		return idx and (sect.prx[idx].line - sect.line[1] + plus) or nil
	end
	local pos = nil
	local above = type(obj.after) == "table" and obj.after or { obj.after } -- the first of them that is there
	for i=1, #above do pos = pos or below_header(above[i], 1) end
	if obj.before then pos = pos or below_header(obj.before, 0) end
	-- YAMT replaces a whole Settings page: it has to stay last there
	if not pos and section == "NPXS10015" then pos = below_header("yamt.suprx", 0) end
	return pos
end

local function put_line(obj, section, line)
	if not tai.find(section, line) then tai.put(section, line, position(obj, section))
	else tai.put(section, line) end
	mark(section)
end

-- Where a memory driver goes in *KERNEL: first, but below Tai Zeppelin, which has to come before it
function driver_position()
	local sect = tai.gameid["KERNEL"]
	local idx = sect and tai.find("KERNEL","taizeppelin.skprx")
	return idx and sect.prx[idx].line - sect.line[1] + 1 or 1
end

function plugin_put_line(section, line) put_line({}, section, line) end

---------------------------------------------------------------- plugins that need something of their own

-- Runs before config.txt is written; false stops the install
local function prepare(obj)
	local p = obj.path
	if p == "vitacheat.skprx" or p == "vitacheat360.skprx" then
		local dir = p == "vitacheat.skprx" and "vitacheat365/" or "vitacheat360/"
		if not asset("plugins/vitacheat.zip") then return false, "vitacheat.zip" end
		if not asset("plugins/"..dir.."vitacheat.suprx") then return false, "vitacheat.suprx" end
	end
	if p == "vitacheat.skprx" then
		local font = "ux0:data/AUTOPLUGRT/font365.zip"
		if not file_ok(font) and file_ok(plug("font365.zip")) then files.copy(path_plugins.."font365.zip", "ux0:data/AUTOPLUGRT/") end
		if not file_ok(font) then
			__file = "Vitacheat (Font)"
			if not http_file(url_of({}, "font365.zip"), font) then return false, "font365.zip" end
		end
		files.extract(path_plugins.."vitacheat.zip", "ux0:")
		files.delete("ux0:vitacheat/font/font.dat")
		files.extract(font, "ux0:vitacheat/font/")
		files.copy(path_plugins.."vitacheat365/vitacheat.suprx", "ux0:vitacheat/")
	elseif p == "vitacheat360.skprx" then
		files.delete("ux0:vitacheat/font/font.dat")
		files.extract(path_plugins.."vitacheat.zip", "ux0:")
		files.copy(path_plugins.."vitacheat360/vitacheat.suprx", "ux0:vitacheat/")
	elseif p == QMR then
		local qm_path = quickmenu_reborn_data_path()
		if not put_file(path_plugins.."qmr_plugin.rco", qm_path) then return false, "qmr_plugin.rco" end
		if obj.config == "QuickLauncher.suprx" and not files.exists("ux0:data/quicklauncher.txt") then
			files.copy(path_plugins.."quicklauncher.txt", "ux0:data/")
		elseif obj.config == "DolceWiFi.suprx" and not files.exists("ur0:data/wifi.png") then
			files.copy(path_plugins.."wifi.png", "ur0:data/")
		end
	elseif p == "psp2wpp.suprx" then
		if not files.exists("ux0:data/waveparam.bin") then files.copy(path_plugins.."waveparam.bin", "ux0:data/") end
	elseif p == "EmergencyMount.skprx" then
		if not files.exists("ur0:tai/EmergencyMount.bmp") then http_file(url_of({}, "EmergencyMount.bmp"), "ur0:tai/EmergencyMount.bmp") end
	elseif p == "taizeppelin.skprx" then zeppelin_language() zeppelin_learn()
	elseif p == "HonRipper.suprx" then files.mkdir("ux0:HonRipper")
	elseif p == "vsh.suprx" then files.delete("ur0:data/vsh/")
	elseif p == "custom_boot_splash.skprx" then
		if not files.exists("ur0:tai/boot_splash.bin") then
			local splash = image.load("imgs/boot_splash.png")
			if splash then img2splashbin(splash, false) end
		end
	elseif p == "AutoBoot.suprx" then
		if not files.exists("ux0:data/AutoBoot/boot.cfg") then files.extract(path_plugins.."AutoBoot.zip", "ux0:") end
	elseif p == "ps4linkcontrols.suprx" then
		if not files.exists("ux0:ps4linkcontrols.txt") then files.extract(path_plugins.."ps4linkcontrols.zip", "ux0:") end
	elseif p == "fruitpeel.suprx" then
		if not files.exists("ur0:data/fruitpeel.png") then files.copy("imgs/fruitpeel.png", "ur0:data/") end
	elseif p == "VitaGrafix.suprx" then
		files.copy(path_plugins.."vitagrafix/patch/", "ux0:data/VitaGrafix/")
	end
	return true
end

local function settle(obj, update)
	if obj.path == "sharpscale.skprx" and not tai.check("!AKRK00005") then tai.putBeforeSection("ALL", "*!AKRK00005")
	elseif obj.path == "vsh.suprx" and not tai.check("!PSPEMUCFW") then tai.putBeforeSection("ALL", "*!PSPEMUCFW")
	elseif obj.path == "ds4touch.skprx" then tai.del("ALL", "ds4touch.suprx")
	elseif obj.path:sub(1,7) == "reVita_" or obj.path == "reVita.skprx" then
		local gyro
		if update then gyro = #tai.findALL("reVitaMotion.suprx") > 0 else gyro = os.message(T("INSTALLP_DESC_REVITA_GYRO").."\n", 1) == 1 end
		if gyro and asset("plugins/reVitaMotion.suprx") then
			if put_file(path_plugins.."reVitaMotion.suprx", path_tai) then
				tai.put("main", path_tai.."reVitaMotion.suprx")
				change = true
			end
		end
	end
	if obj.tai_del1 then remove_line(obj.tai_del1) end
	if obj.tai_del2 then remove_line(obj.tai_del2) end
end

---------------------------------------------------------------- companion apps

function plugin_companion(obj)
	local p = obj.path
	if p == "monaural.skprx" then return { id = "AKRK00003", name = "Monaural Config", file = "MonauralConfig.vpk" }
	elseif p == "vitastick.skprx" then return { id = "VITASTICK", name = "VitaStick", file = "vitastick.vpk" }
	elseif p == "ModalVol.suprx" then return { id = "MODALVOLM", name = "Volume Control", file = "VolumeControl.vpk" }
	elseif p == "pspemu-colour-crunch.skprx" then return { id = "AKRK00006", name = "LCD Colour Space Changer", file = "lcd-colour-crunch.vpk" }
	elseif p == "vitabright.skprx" and not obj.dir then
		return { id = "VBRIGHTTL", name = "VitaBright LUT Editor", latest = "https://github.com/devnoname120/vitabright-lut-editor/releases/latest/", vpk = "vitabright-lut-editor-1.1.vpk" }
	elseif p == "VitaGrafix.suprx" then
		return { id = "VGCF00001", name = "VitaGrafix Configurator", latest = "https://github.com/Kirezar/VitaGrafixConfigurator/releases/latest/", vpk = "VitaGrafixConfigurator.vpk" }
	elseif p == "BootMenu.skprx" then return nil
	elseif obj.down then return { id = obj.vpk_id, name = obj.name_vpk, latest = obj.down, vpk = obj.name_vpk }
	elseif obj.vpk then return { id = obj.vpk_id, name = files.nopath(obj.vpk), url = obj.vpk } end
	return nil
end

-- The same way as every other app: the file on ux0: first, whole, then the installation. The page of the release on GitHub
-- is no longer read to find it: the engine closed the app on it. GitHub leads to the newest by itself
local function install_companion(obj, app)
	local dir = "ux0:data/AUTOPLUGRT/vpks/"
	files.mkdir(dir)
	local name = app.file or app.vpk or files.nopath(app.url)
	local vpk, ok = dir..name, false
	__file = app.name or name
	if app.file then
		files.delete(vpk)
		ok = asset("plugins/"..app.file) and files.copy(path_plugins..app.file, dir) and files.exists(vpk)
	else
		if obj.path == "VitaGrafix.suprx" then
			__file = "patchlist.txt"
			local list = "ux0:data/AUTOPLUGRT/patchlist.txt"
			if http_file("https://raw.githubusercontent.com/Electry/VitaGrafixPatchlist/master/patchlist.txt", list) then files.move(list, "ux0:data/VitaGrafix/") end
			__file = app.name or name
		end
		ok = http_file(app.latest and app.latest.."download/"..app.vpk or app.url, vpk)
	end
	if ok and vpk_whole(vpk) then
		game.install(vpk, false)
	else os.message(T("INSTALLP_NO_VPK")) end
	files.delete(vpk)
	__file = ""
end

---------------------------------------------------------------- install

-- Only the app that goes with a plugin
function plugin_install_app(obj)
	local app = plugin_companion(obj)
	if app then install_companion(obj, app) end
end

-- One file of a plugin out of config.txt, the others stay
function plugin_drop_file(obj, file)
	local places = plugin_places(obj, file)
	for j=1, #places do
		tai.del(places[j].section, file)
		mark(places[j].section)
	end
	return #places > 0
end

-- opts: section (skips the game picker), app (true/false, nil asks), quiet, skip (files left out of config.txt),
-- update (it is here already: what was chosen about its rivals and its extras stays, and nothing is asked)
-- Returns true when the plugin is in config.txt
-- The app of the author that installs this plugin: got if it is not here, then opened. It writes config.txt by itself,
-- so nothing of ours is left waiting
function installer_run(obj, title)
	local a
	for i=1, #apps do if apps[i].id == obj.installer then a = apps[i] end end
	if not a or os.message(T("RT_ASK_INSTALLER", title), 1) != 1 then return false end
	if not game.exists(a.id) then app_get(a) end
	if not game.exists(a.id) or os.message(T("RT_LAUNCH", a.name), 1) != 1 then return false end
	if change or ReloadConfig then tai.sync() end
	game.launch(a.id)
	return false
end

function plugins_installation(obj, opts)
	opts = opts or {}
	local title = plugin_title(obj)

	-- first what it cannot do without, when it is another plugin: QuickMenuReborn, vitastream...
	if not opts.update and (obj.requires or obj.qm_required) and not (obj.hw and hw.model() != obj.hw) and not (obj.fw and not has(obj.fw, __VERSION)) then
		local ok, bad = pre_install({ requires = obj.requires, qm_required = obj.qm_required, name = title })
		if not ok then os.message(T("HUB_DOWNLOAD_FAILED", title, bad)) return false end
	end
	local reason = plugin_blocked(obj)
	if reason then os.message(title.."\n\n"..reason); return false end

	local clashes, rivals = opts.update and {} or plugin_clashes(obj), opts.update and {} or plugin_rivals(obj)
	if #clashes + #rivals > 0 then
		local names = ""
		for i=1, #clashes do names = names..(i > 1 and "\n" or "")..plugin_of(clashes[i]) end
		for i=1, #rivals do names = names..(names != "" and "\n" or "")..plugin_title(rivals[i]) end
		-- storage drivers: removing the active one could hide the memory card
		if obj.hard then os.message(T("HUB_CLASH_HARD", title, names)); return false end
		if os.message(T("HUB_CLASH", title, names), 1) != 1 then return false end
	end

	if not opts.update and not opts.quiet then
		local soft, why = plugin_maybes(obj.path,true)
		if #soft > 0 and os.message(T("RT_CM_ASK",title,table.concat(soft,", ")).."\n\n"..T(why),1) != 1 then return false end
	end

	local pick, target = plugin_pick(obj), opts.section
	if pick and not target then
		if pick == "list" then
			-- made for some titles only: no question when one of them is here
			local here, names = {}, {}
			local ids = app_ids(obj)
			for i=1, #ids do
				local d = game.details(ids[i])
				here[#here+1] = ids[i]
				names[#names+1] = ((d and d.title) or ids[i]).."  "..ids[i]
			end
			if #here == 0 then os.message(T("RT_GAME_MISSING", title, table.concat(obj.games, "  "))) return false end
			target = here[#here == 1 and 1 or (popup_menu(title, names) or 0)]
		else
			target = search_gameid(pick == "all", title, obj.desc)
		end
		if not target then return false end
	end

	if obj.note and not opts.update and not opts.setup then os.message(title.."\n\n"..T(obj.note)) end

	local app, with_app = plugin_companion(obj), opts.app
	if app and with_app == nil then with_app = os.message(T("HUB_APP_QUESTION", title, app.name), 1) == 1 end

	if obj.path == "BootMenu.skprx" and not bootmenu_prepare() then return false end

	-- 1. files
	local ok, bad = ensure_plugin_assets(obj)
	if not ok then
		-- its files are gone from where the author kept them, but there is an installer of his
		if obj.installer and not opts.quiet and wlan.isconnected() then return installer_run(obj, title) end
		os.message(T("HUB_DOWNLOAD_FAILED", title, bad or "?"))
		return false
	end

	local cache, dir = plugin_cache(obj), path_tai..(obj.dir or "")
	local function fail(file)
		os.message(T("HUB_COPY_FAILED", title, file))
		return false
	end
	local list = tai_files(obj)
	for i=1, #list do
		if not put_file(cache..list[i], dir) then return fail(list[i]) end
	end
	local needs = obj.needs or {}
	for i=1, #needs do
		if not file_loaded(needs[i]) and not put_file(plug(needs[i]), path_tai) then return fail(needs[i]) end
	end
	for i=1, #(obj.extra or {}) do
		local e = obj.extra[i]
		local to = e.to:gsub("^QMR:", quickmenu_reborn_data_path())
		if not (e.keep and files.exists(to..e.file)) then
			if not put_file(cache..e.file, to) then return fail(e.file) end
		end
	end

	-- 2. settings: what the user already has is never overwritten
	if obj.config then
		local to = obj.configpath or path_tai
		if is_addon(obj) then to = quickmenu_reborn_data_path() end
		if files.ext(obj.config):upper() == "ZIP" then files.extract(cache..obj.config, to)
		elseif is_binary(obj.config) or not files.exists(to..obj.config) then
			if not put_file(cache..obj.config, to) then return fail(obj.config) end
		end
	end
	if is_addon(obj) and obj.config2 then put_file(cache..obj.config2, quickmenu_reborn_data_path())
	elseif obj.config2 and obj.configpath2 and not files.exists(obj.configpath2..obj.config2) then
		put_file(cache..obj.config2, obj.configpath2)
	end
	local qm_path, qm = quickmenu_reborn_data_path(), qm_files(obj)
	if files.exists(qm_path) then
		for i=1, #qm do
			if files.exists(cache..qm[i]) then files.copy(cache..qm[i], qm_path) end
		end
	end
	ok, bad = prepare(obj)
	if not ok then return fail(bad) end

	-- 3. config.txt
	for i=1, #clashes do plugin_drop(clashes[i]) end
	for i=1, #rivals do plugin_uninstall_record(rivals[i]) end
	for i=1, #(obj.replaces or {}) do remove_line(obj.replaces[i]) end
	settle(obj, opts.update)
	for i=1, #needs do
		if #tai.findALL(needs[i]) == 0 then
			tai.put("KERNEL", path_tai..needs[i])
			change = true
		end
	end
	if is_addon(obj) and #tai.findALL(QMR) == 0 then
		tai.put("main", path_tai..QMR)
		change = true
	end
	local lines = plugin_lines(obj)
	for i=1, #lines do
		local l = lines[i]
		for s=1, #l.sections do
			local section = l.sections[s]
			if section:sub(1,1) == "?" then
				section = target
				if target == "ALL" then remove_line(l.file)
				elseif tai.find("ALL", l.file) then tai.del("ALL", l.file) end
			end
			if not (opts.skip and opts.skip[l.file:lower()]) then put_line(obj, section, l.line) end
		end
	end
	if is_addon(obj) then change = true end
	-- the same line turned off, from before: this one takes its place
	local idle = plugin_idle_lines(obj)
	for i=#idle, 1, -1 do
		if tai.find(idle[i].section, idle[i].file) then
			table.remove(tai.raw, idle[i].line)
			tai.parse()
		end
	end
	local names = tai_files(obj)
	for i=1, #needs do names[#names+1] = needs[i] end
	config_order_apply(names)
	-- the new line may have gone below one that has to stay last
	config_order_apply({ "yamt.suprx" })

	-- 4. the app is optional: if it fails, the plugin stays
	if app and with_app then install_companion(obj, app) end

	rt_log("+ "..title.." "..(obj.v or ""))
	plugin_former_drop(obj)	-- the lines that only the version before had
	plugin_mark(obj)
	if not opts.quiet then
		if back2 then back2:blit(0,0) end
		ui.note(title.."\n\n"..T("STRING_INSTALLED"))
		os.delay(1200)
	end
	return true
end

---------------------------------------------------------------- uninstall

-- Takes the plugin out of one title and leaves the others alone
function plugin_remove_from(obj, id)
	local lines = plugin_lines(obj)
	for i=1, #lines do
		if lines[i].sections[1]:sub(1,1) == "?" and tai.find(id, lines[i].file) then
			tai.del(id, lines[i].file)
			mark(id)
		end
	end
	if #plugin_games(obj) == 0 then plugin_uninstall_record(obj) end
end

-- Takes the lines out of config.txt. Plugin files and user settings stay on the Vita.
function plugin_uninstall_record(obj)
	local removed = false

	if obj.path == QMR then
		local qm_path = quickmenu_reborn_data_path()
		if is_addon(obj) then
			if files.exists(qm_path..obj.config) then
				files.delete(qm_path..obj.config)
				if obj.config2 then files.delete(qm_path..obj.config2) end
				removed, change = true, true
			end
		else
			for i=1, #plugins do
				if is_addon(plugins[i]) and files.exists(qm_path..plugins[i].config) then return false, T("HUB_QMR_ADDONS", plugin_title(plugins[i])) end
			end
		end
	end

	local lines = plugin_lines(obj)
	for i=1, #lines do
		if i == 1 or not used_by_others(obj, lines[i].file) then
			local places = plugin_places(obj, lines[i].file)
			for j=1, #places do
				tai.del(places[j].section, lines[i].file)
				mark(places[j].section)
				removed = true
			end
		end
	end
	if obj.path:sub(1,6) == "reVita" and remove_line("reVitaMotion.suprx") then removed = true end

	local qm_path, qm = quickmenu_reborn_data_path(), qm_files(obj)
	for i=1, #qm do files.delete(qm_path..qm[i]) end
	return removed
end

---------------------------------------------------------------- on and off, without uninstalling

-- Lines of this plugin that are in config.txt behind a #: { line, path, section }
function plugin_idle_lines(obj)
	local out, section = {}, nil
	local lines = plugin_lines(obj)
	for n=1, #tai.raw do
		local kind, id = tai.classify(tai.raw[n])
		if kind == "section" then section = id
		elseif section then
			local path = tai.raw[n]:match("^%s*#+%s*(%S+%.[sS][kKuU][pP][rR][xX])%s*$")
			local low = path and path:lower()
			for i=1, #lines do
				if low and low:find(":",1,true) and files.nopath(low) == lines[i].file:lower()
				  and not (obj.dir and not low:find(obj.dir:lower(),1,true)) and not (obj.not_in and low:find(obj.not_in:lower(),1,true)) then
					out[#out+1] = { line = n, path = path, section = section, file = lines[i].file, main = i == 1 }
					break
				end
			end
		end
	end
	return out
end

-- As plugin_state, with "idle" for a plugin that is installed but turned off
function plugin_look(obj)
	local state = plugin_state(obj)
	if state != "off" or is_addon(obj) then return state end
	local lines = plugin_idle_lines(obj)
	for i=1, #lines do if lines[i].main then return "idle" end end
	return "off"
end

-- Add-ons of QuickMenuReborn have no line of their own to turn off
function plugin_can_switch(obj) return not is_addon(obj) and plugin_look(obj) != "off" end

function plugin_switch_off(obj)
	local lines, done = plugin_lines(obj), false
	for i=1, #lines do
		if i == 1 or not used_by_others(obj, lines[i].file) then
			local places = plugin_places(obj, lines[i].file)
			for j=1, #places do
				local section = places[j].section
				local n = tai.gameid[section].prx[tai.find(section, lines[i].file)].line
				tai.raw[n] = "#"..tai.raw[n]:gsub("^%s+","")
				tai.parse()
				mark(section)
				done = true
			end
		end
	end
	return done
end

local function uncomment(obj)
	local lines = plugin_idle_lines(obj)
	for i=#lines, 1, -1 do
		-- a line that is already there, active, must not come twice
		if tai.find(lines[i].section, lines[i].file) then table.remove(tai.raw, lines[i].line)
		else tai.raw[lines[i].line] = lines[i].path end
		tai.parse()
		mark(lines[i].section)
	end
	local needs = obj.needs or {}
	for i=1, #needs do
		if not file_loaded(needs[i]) and (files.exists(path_tai..needs[i]) or put_file(plug(needs[i]), path_tai)) then
			if #tai.findALL(needs[i]) == 0 then tai.put("KERNEL", path_tai..needs[i]) end
			change = true
		end
	end
	local names = tai_files(obj)
	for i=1, #needs do names[#names+1] = needs[i] end
	config_order_apply(names)
	return #lines > 0
end

-- Turns an installed plugin on or off. True when something changed.
function plugin_switch(obj, quiet)
	local look, title = plugin_look(obj), plugin_title(obj)
	if look == "off" or is_addon(obj) then return false end
	if look != "idle" then
		if obj.hard and (quiet or os.message(T("RT_SW_HARD", title), 1) != 1) then return false end
		if not quiet and not pre_leave(obj) then return false end
		return plugin_switch_off(obj)
	end
	if (obj.requires or obj.qm_required) and not quiet then pre_install({ requires = obj.requires, qm_required = obj.qm_required, name = title }) end
	local reason = plugin_blocked(obj)
	if reason then if not quiet then os.message(title.."\n\n"..reason) end return false end
	-- the files were deleted by hand: only an install brings them back
	local lines = plugin_idle_lines(obj)
	for i=1, #lines do
		if not files.exists(lines[i].path) then return not quiet and plugins_installation(obj, { section = lines[i].section }) or false end
	end
	local clashes = plugin_clashes(obj)
	if #clashes > 0 then
		if quiet then return false end
		local names = {}
		for i=1, #clashes do names[i] = plugin_of(clashes[i]) end
		if obj.hard then os.message(T("HUB_CLASH_HARD", title, table.concat(names, "\n"))) return false end
		if os.message(T("RT_SW_CLASH", title, table.concat(names, "\n")), 1) != 1 then return false end
		for i=1, #clashes do
			local other = record_of(clashes[i])
			if not other or not plugin_switch_off(other) then remove_line(clashes[i]) end
		end
	end
	return uncomment(obj)
end

-- Uninstall, also of a plugin that is turned off
function plugin_erase(obj)
	local lines, gone = plugin_idle_lines(obj), false
	for i=#lines, 1, -1 do
		if lines[i].main or not used_by_others(obj, lines[i].file) then
			table.remove(tai.raw, lines[i].line)
			tai.parse()
			mark(lines[i].section)
			gone = true
		end
	end
	local removed, reason = plugin_uninstall_record(obj)
	if removed or gone then rt_log("- "..plugin_title(obj)) end
	return removed or gone, reason
end
