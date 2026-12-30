--[[ 
	Autoinstall plugin

	Licensed by Creative Commons Attribution-ShareAlike 4.0
	http://creativecommons.org/licenses/by-sa/4.0/
	
	Dev: TheHeroeGAC
	Designed By Gdljjrod & DevDavisNunez.
	Collaborators: BaltazaR4 & Wzjk.
]]

---------------------------------------------------------------- after an update of the app
-- The app that updates itself brings newer plugins, and those already on the console stayed as they were. The version
-- of each one is written down when it is installed; for ours, that were there before this, the size of the file tells
-- With it, the lines it has in config.txt: a newer version can have other files, or want them in another section
local WAS = "ux0:data/AUTOPLUGRT/lines/"
local function lines_now(obj)
	local out, lines = {}, plugin_lines(obj)
	for i=1, #lines do
		local places = plugin_places(obj, lines[i].file)
		for j=1, #places do out[#out+1] = places[j].section.." "..places[j].path end
	end
	local idle = plugin_idle_lines(obj)
	for i=1, #idle do out[#out+1] = idle[i].section.." "..idle[i].path end
	return out
end
function plugin_mark(obj)
	ini.write(__PATH_INI,"PLUGV",obj.KEY,obj.version or "")
	if is_quick_addon(obj) then return end
	files.mkdir(WAS)
	files.write(WAS..obj.KEY..".txt",table.concat(lines_now(obj),"\n").."\n")
end

local function same_file(a, b) return files.nopath(a):lower() == files.nopath(b):lower() end
-- A file that is the first one of another plugin of the list, or that another active one uses, is not ours to touch
local function of_another(obj, file)
	for i=1, #plugins do
		local o = plugins[i]
		if o.KEY != obj.KEY and o.path and o.path:lower() == file:lower() then return true end
	end
	return plugin_file_wanted(obj, file)
end
-- The lines written by the version before that this one does not have: { section, path, line, on }
function plugin_former(obj)
	local out = {}
	local text = files.exists(WAS..obj.KEY..".txt") and files.read(WAS..obj.KEY..".txt") or nil
	if not text or is_quick_addon(obj) then return out end
	local lines = plugin_lines(obj)
	local old = {}
	for section, path in text:gmatch("(%S+) ([^\r\n]+)") do
		local kept = false
		for i=1, #lines do
			if same_file(lines[i].file, path) then
				kept = #lines[i].sections == 0
				for j=1, #lines[i].sections do
					local s = lines[i].sections[j]
					if s:sub(1,1) == "?" or s:lower() == section:lower() then kept = true end
				end
			end
		end
		if not kept and not of_another(obj, files.nopath(path)) then old[#old+1] = { section = section, path = path } end
	end
	if #old == 0 then return out end
	local section
	for n=1, #tai.raw do
		local kind, id = tai.classify(tai.raw[n])
		if kind == "section" then section = id
		elseif section then
			local hash, path = tai.raw[n]:match("^%s*(#*)%s*(%S+%.[sS][kKuU][pP][rR][xX])%s*$")
			for i=1, #old do
				if path and path:lower() == old[i].path:lower() and section:lower() == old[i].section:lower() then
					out[#out+1] = { section = section, path = path, line = n, on = hash == "" }
					break
				end
			end
		end
	end
	return out
end
function plugin_former_drop(obj)
	local old = plugin_former(obj)
	for i=#old, 1, -1 do table.remove(tai.raw, old[i].line) end
	if #old > 0 then
		tai.parse()
		change = true
		rt_log("- "..plugin_title(obj).." "..#old.." old lines")
	end
	return #old
end
-- "on", "idle" or "off", also when its first file has another name now
local function here(obj)
	local look = plugin_look(obj)
	if look != "off" then return look end
	local old = plugin_former(obj)
	for i=1, #old do if old[i].on then return "on" end end
	return #old > 0 and "idle" or "off"
end

-- One plugin that is on the console, brought to the version of the list: files, new parts, sections. It stays on or
-- off as it was, in the games it was in
function plugin_renew(obj)
	local look = here(obj)
	if look == "off" then return false end
	local games = plugin_games(obj)
	if obj.archive then drop_plugin_assets(obj) end
	if look == "idle" then
		if plugin_blocked(obj) or not ensure_plugin_assets(obj) then return false end
		-- everything as if it were on, then off again: the new parts have their line too
		local idle, lines, seen = plugin_idle_lines(obj), plugin_lines(obj), {}
		for i=1, #idle do
			for j=1, #lines do
				if lines[j].file == idle[i].file and lines[j].sections[1]:sub(1,1) == "?" and not seen[idle[i].section] then
					seen[idle[i].section] = true
					games[#games+1] = idle[i].section
				end
			end
		end
	end
	if #games == 0 then	-- its first file had another name
		local old = plugin_former(obj)
		for i=1, #old do games[#games+1] = old[i].section end
	end
	local pick, done = plugin_pick(obj), false
	for i=1, pick and math.max(#games,1) or 1 do
		if pick and not games[i] then return false end
		if not plugins_installation(obj, { quiet = true, app = false, update = true, section = pick and games[i] or nil }) then return done end
		done = true
	end
	if look == "idle" then plugin_switch_off(obj) end
	plugin_mark(obj)
	return true
end
local function files_of(obj)
	local out, lines = {}, plugin_lines(obj)
	for i=1, #lines do
		local places = plugin_places(obj, lines[i].file)
		local path = places[1] and places[1].path or path_tai..(obj.dir or "")..lines[i].file	-- turned off: where it was put
		if files.exists(path) then out[#out+1] = { rel = "plugins/"..lines[i].file, path = path } end
	end
	return out
end
function plugin_stale(obj)
	if obj.REMOVE or not obj.version or here(obj) == "off" or plugin_blocked(obj) then return false end
	local was = ini.read(__PATH_INI,"PLUGV",obj.KEY,"")
	-- a finished one whose new version is still being tried: only who wants it
	if was != "" and obj.dev_from and was < obj.dev_from then return false, true end
	if was != "" then return was < obj.version or #plugin_former(obj) > 0 end
	if obj.archive then return false end
	-- of others, put there before versions were written down or by hand: only who holds the console knows
	local ask = obj.repo != APP_REPO.."/"..APP_PROJECT and not (obj.name or ""):find("sirpips",1,true)
	local list = files_of(obj)
	for i=1, #list do
		local size = asset_size(list[i].rel)
		if size and size != file_size(list[i].path) then return not ask, ask end
	end
	return false
end
-- Withdrawn, but the one on the console is the new one that is being tried: gone is the last version that is no good
local function came_back(p) return (tonumber(ini.read(__PATH_INI,"LAB","has_"..p.path:match("^[^%.]+"),"0")) or 0) > p.gone end
-- Once for each version of the app, from the home page. No question: they were chosen already, and config.txt keeps its choices
function plugins_refresh()
	if ini.read(__PATH_INI,"UPDATE","plugins","") == APP_RELEASE then return end
	for i=1, #plugins do
		local p = plugins[i]
		if p.gone and not came_back(p) and plugin_look(p) != "off" and os.message(T("RT_PU_GONE",plugin_title(p)),1) == 1 then
			plugin_erase(p)
			if #tai.findALL(p.path) == 0 then files.delete(path_tai..p.path) end
			change = true
			tai.sync()
		end
	end
	local list, ready, asked, names = {}, true, {}, {}
	for i=1, #plugins do
		local stale, ask = plugin_stale(plugins[i])
		if stale then list[#list+1] = plugins[i]
		elseif ask then asked[#asked+1] = plugins[i] names[#names+1] = plugin_title(plugins[i])..(plugins[i].lab and "  "..(plugins[i].v or "").."  (DEV)" or "") end
	end
	for i=1, #list + #asked do
		local obj = list[i] or asked[i-#list]
		asset_forget(obj)
		local need, sub = needed_files(obj), (obj.archive or obj.own) and obj.KEY:lower().."/" or ""
		for j=1, #need do if obj.archive or not asset_here("plugins/"..sub..need[j]) then ready = false end end
	end
	if #list + #asked > 0 and not ready and not wlan.isconnected() then return end	-- the next time
	ini.write(__PATH_INI,"UPDATE","plugins",APP_RELEASE)
	if #asked > 0 then
		local yes = os.message(T("RT_PU_ASK").."\n\n"..table.concat(names,"\n"),1) == 1
		for i=1, #asked do if yes then list[#list+1] = asked[i] else plugin_mark(asked[i]) end end
	end
	-- from here on their lines are known, also of those that need nothing now
	for i=1, #plugins do
		local p = plugins[i]
		if not p.REMOVE and plugin_look(p) != "off" and not files.exists(WAS..p.KEY..".txt") then
			local wait = false
			for j=1, #list do if list[j] == p then wait = true end end
			if not wait then plugin_mark(p) end
		end
	end
	if #list == 0 then return end
	local done, failed = {}, {}
	for i=1, #list do
		local obj = list[i]
		ui.back()
		ui.wait(LANGUAGE["UPDATE_PLUGIN"],plugin_title(obj),(i-1)/#list)
		if plugin_renew(obj) then done[#done+1] = plugin_title(obj).."  "..(obj.v or "") else failed[#failed+1] = plugin_title(obj) end
	end
	if #done > 0 then
		change = true
		tai.sync()
		os.message(T("RT_PU_DONE").."\n\n"..table.concat(done,"\n"))
	end
	if #failed > 0 then os.message(T("HUB_BATCH_SKIPPED").."\n"..table.concat(failed,"\n")) end
end

-- Refreshes the list of plugins and offers the update of the installed ones.
-- Nothing else is downloaded: the files of a plugin come when it is installed.
function psvita_plugins_online()

	if back then back:blit(0,0) end
	message_wait(LANGUAGE["MENU_PSVITA_CHECK_ONLINE_PLUGINS"])

	local onNetGetFileOld = onNetGetFile
	onNetGetFile = nil
	local sources = { { file = "plugins.lua", var = "plugins", list = plugins }, { file = "psp.lua", var = "psp_catalog", list = psp_catalog } }
	local changes, installed, failure = {}, {}, nil
	for s=1, #sources do
		local src = sources[s]
		ui.step(s-1,#sources,LANGUAGE["MENU_PSVITA_CHECK_ONLINE_PLUGINS"])
		local text, why = catalog_download(src.file)
		if text then
			src.text, src.changes = text, catalog_changes(src.list, Online_Plugins)
			for i=1, #src.changes do changes[#changes+1] = src.changes[i] end
		else failure = why end
	end
	ui.step()
	onNetGetFile = onNetGetFileOld
	if failure then
		os.message(failure == "app" and T("HUB_CATALOG_APP") or (LANGUAGE["LANG_ONLINE_FAILDB"].."\n\n"..LANGUAGE["UPDATE_WIFI_IS_ON"]))
		return
	end
	if #changes == 0 then
		cont_global:set(0)
		os.message(LANGUAGE["PLUGINS_NO_ONLINE"])
		return
	end

	for i=1, #sources[1].changes do
		local obj = sources[1].changes[i].obj
		if not sources[1].changes[i].new and not obj.REMOVE and here(obj) != "off" then installed[#installed+1] = obj end
	end
	for s=1, #sources do
		local src, path = sources[s], "plugins/"..sources[s].file
		if #src.changes > 0 then
			local content = src.var.." = {"..src.text:sub(#"Online_Plugins = {"+1):gsub("%s+Online_Format = %d+%s*$", "\n")
			files.write(path..".new", content)
			local ok = files.read(path..".new") == content
			files.delete(path..".new")
			if not ok then os.message(T("HUB_CATALOG_WRITE")) return end
			files.write(path, content)
			-- the next install takes the new files
			for i=1, #src.changes do
				if not src.changes[i].new then
					if s == 1 then drop_plugin_assets(src.changes[i].obj) else psp_drop_assets(src.changes[i].obj) end
				end
			end
		end
	end
	assets_refresh()
	update_lang(nil)
	dofile("plugins/plugins.lua")
	groups_build()
	plugins_sort()
	dofile("plugins/psp.lua")
	psp_sort()
	cont_global:set(0)

	local updated, failed = {}, {}
	if #installed > 0 then
		local names = {}
		for i=1, #installed do names[i] = plugin_title(installed[i]).." "..(installed[i].v or "")..(installed[i].lab and "  (DEV)" or "") end
		if os.message(T("HUB_UPDATE_INSTALLED", #installed).."\n\n"..table.concat(names, "\n"), 1) == 1 then
			for i=1, #installed do
				local obj = installed[i]
				ui.step(i-1,#installed,LANGUAGE["UPDATE_PLUGIN"].."\n\n"..plugin_title(obj))
				if plugin_renew(obj) then updated[obj.KEY] = true
				else failed[#failed+1] = plugin_title(obj) end
			end
			ui.step()
		end
	end
	if #failed > 0 then os.message(T("HUB_BATCH_SKIPPED").."\n"..table.concat(failed, "\n")) end

	table.sort(changes, function (a,b) return string.lower(a.obj.name)<string.lower(b.obj.name) end)
	ui.menu(LANGUAGE["MENU_TITLE_PLUGINS_ONLINE"], function ()
		local items = {}
		for i=1, #changes do
			local obj, new = changes[i].obj, changes[i].new
			local label, tint = LANGUAGE["LANG_FILE_UPDATE"], ui.magenta
			if new then label, tint = LANGUAGE["LANG_FILE_NEW"], ui.cyan
			elseif updated[obj.KEY] then label, tint = T("HUB_STATE_ON"), ui.green
			elseif plugin_state(obj) != "off" then label = T("RT_TO_UPDATE") end
			items[i] = { text = plugin_title(obj).."  "..(obj.v or ""), desc = plugin_day(obj) != "" and plugin_day(obj).."  -  "..(obj.desc or "") or obj.desc, value = label, chip = tint, funct = function () plugin_info(obj) end }
		end
		return items
	end, { right = tostring(#changes) })
end
