--[[ 
	Autoinstall plugin

	Licensed by Creative Commons Attribution-ShareAlike 4.0
	http://creativecommons.org/licenses/by-sa/4.0/
	
	Dev: TheHeroeGAC
	Designed By Gdljjrod & DevDavisNunez.
	Collaborators: BaltazaR4 & Wzjk.
]]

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
		if not sources[1].changes[i].new and not obj.REMOVE and plugin_state(obj) != "off" then installed[#installed+1] = obj end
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
		for i=1, #installed do names[i] = plugin_title(installed[i]).." "..(installed[i].v or "") end
		if os.message(T("HUB_UPDATE_INSTALLED", #installed).."\n\n"..table.concat(names, "\n"), 1) == 1 then
			for i=1, #installed do
				local obj = installed[i]
				ui.step(i-1,#installed,LANGUAGE["UPDATE_PLUGIN"].."\n\n"..plugin_title(obj))
				if plugins_installation(obj, { quiet = true, app = false, section = plugin_games(obj)[1] }) then updated[obj.KEY] = true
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
