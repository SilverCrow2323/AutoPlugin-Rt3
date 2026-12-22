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
	local maxim, y1 = 10, 85
	local scroll = newScroll(changes, maxim)
	buttons.interval(10,6)
	while true do
		buttons.read()
		if change or ReloadConfig then buttons.homepopup(0) else buttons.homepopup(1) end
		if back then back:blit(0,0) end
		if snow then stars.render() end
		wave:blit(0.7,50)

		ui.bar(55)
		screen.print(480,20,LANGUAGE["MENU_TITLE_PLUGINS_ONLINE"].." ("..#changes..")",1.0,ui.text,0x0,__ACENTER)
		local y = y1
		for i=scroll.ini, scroll.lim do
			if i == scroll.sel then ui.row(17,y-12,925,40,true) end
			local obj = changes[i].obj
			screen.print(30,y,plugin_title(obj).." "..(obj.v or ""),1.0,ui.text,0x0,__ALEFT,640)
			local label = changes[i].new and LANGUAGE["LANG_FILE_NEW"] or (updated[obj.KEY] and LANGUAGE["STRING_INSTALLED"] or LANGUAGE["LANG_FILE_UPDATE"])
			screen.print(935,y,label,1.0,ui.cyan,0x0,__ARIGHT)
			y += 40
		end
		draw_keys({ {scancel, T("STRING_BACK")} },10,516)
		screen.flip()

		if buttons.up or buttons.analogly < -60 then scroll:up() end
		if buttons.down or buttons.analogly > 60 then scroll:down() end
		if buttons.start then exit_bye_bye() end
		if buttons.cancel then break end
		vol_mp3()
	end
end
