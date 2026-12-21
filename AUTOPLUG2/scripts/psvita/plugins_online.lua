--[[ 
	Autoinstall plugin

	Licensed by Creative Commons Attribution-ShareAlike 4.0
	http://creativecommons.org/licenses/by-sa/4.0/
	
	Dev: TheHeroeGAC
	Designed By Gdljjrod & DevDavisNunez.
	Collaborators: BaltazaR4 & Wzjk.
]]

-- Download a plugin bundle either from this repository (legacy entries) or
-- from an explicit upstream release URL (new Brewology integrations).
local function download_plugin_assets(obj, tmpdir)
	local function download_one(field, filename)
		if not filename then return true end
		local url = obj[field.."_url"]
		if not url then
			url = string.format("https://raw.githubusercontent.com/%s/%s/master/%s/resources/plugins/%s", APP_REPO, APP_PROJECT, APP_FOLDER, filename)
		end
		local target = tmpdir..filename
		local res = http.download(url, target)
		if not (res and res.headers and res.headers.status_code == 200 and files.exists(target)) then return false end
		files.delete(path_plugins..filename)
		files.move(target, path_plugins)
		return true
	end

	if obj.archive and obj.archive_url then
		local archive_path = tmpdir..obj.archive
		local res = http.download(obj.archive_url, archive_path)
		if not (res and res.headers and res.headers.status_code == 200 and files.exists(archive_path)) then return false end
		local extract_path = tmpdir.."extract_"..obj.path.."/"
		files.delete(extract_path)
		files.mkdir(extract_path)
		files.extract(archive_path, extract_path)
		files.delete(archive_path)
		local fields = {"path", "path2", "path3", "qm", "qm2", "config", "dl"}
		for i=1,#fields do
			local filename = obj[fields[i]]
			if filename and not files.exists(extract_path..filename) then
				files.delete(extract_path)
				return false
			end
		end
		for i=1,#fields do
			local filename = obj[fields[i]]
			if filename then
				files.delete(path_plugins..filename)
				files.move(extract_path..filename, path_plugins)
			end
		end
		files.delete(extract_path)
		return true
	end

	local fields = {"path", "path2", "path3", "qm", "config", "dl"}
	for i=1,#fields do
		if not download_one(fields[i], obj[fields[i]]) then return false end
	end
	return true
end

function psvita_plugins_online()

	files.delete("ux0:data/AUTOPLUGIN2/plugins/")
	files.delete("ux0:data/AUTOPLUGIN2/lang/")

	if back then back:blit(0,0) end
		draw.fillrect(0,0,960,55,color.black:a(100))
		draw.offsetgradrect(0,0,960,55,color.black:a(85),color.black:a(135),0x0,0x0,20)
		screen.print(480,20,LANGUAGE["MENU_PSVITA_CHECK_ONLINE_PLUGINS"],1.0,color.white,color.blue,__ACENTER)
		screen.flip()
	os.delay(500)

	buttons.homepopup(0)

	local tmp_plugins = {}
	local tmpdir = "ux0:data/AUTOPLUGIN2/plugins/"

	__file = "Database Plugins"
	--Online_Plugins
	local res = http.download(string.format("https://raw.githubusercontent.com/%s/%s/master/plugins/plugins.lua", APP_REPO, APP_PROJECT), tmpdir.."plugins.lua")
	if res.headers and res.headers.status_code == 200 and files.exists(tmpdir.."plugins.lua") then
		dofile(tmpdir.."plugins.lua")
	else
		os.message(LANGUAGE["LANG_ONLINE_FAILDB"].."\n\n"..LANGUAGE["UPDATE_WIFI_IS_ON"])
		return
	end

	local __flag = false
	if #Online_Plugins > 0 then

		draw.fillrect(0,0,960,55,color.black:a(100))
		draw.offsetgradrect(0,0,960,55,color.black:a(85),color.black:a(135),0x0,0x0,20)
		screen.print(480,20,LANGUAGE["MENU_TITLE_PLUGINS_ONLINE"],1.0,color.white,color.blue,__ACENTER)

		local onNetGetFileOld = onNetGetFile
		onNetGetFile = nil

		for i=1,#plugins do

			for j=1,#Online_Plugins do
				if string.upper(plugins[i].KEY) == string.upper(Online_Plugins[j].KEY) then

					if tonumber(plugins[i].version) < tonumber(Online_Plugins[j].version) then

						--os.message("Plugin\n"..Online_Plugins[j].name)

						local vitacheat_path = nil
						if Online_Plugins[j].path:lower() == "vitacheat360.skprx" then vitacheat_path = "vitacheat360"
						elseif Online_Plugins[j].path:lower() == "vitacheat.skprx" then vitacheat_path = "vitacheat365" end

						if vitacheat_path != nil then
							local res = http.download(string.format("https://raw.githubusercontent.com/%s/%s/master/%s/resources/plugins/%s/vitacheat.suprx", APP_REPO, APP_PROJECT, APP_FOLDER, vitacheat_path), tmpdir.."vitacheat.suprx")
							if res.headers and res.headers.status_code == 200 and files.exists(tmpdir.."vitacheat.suprx") then
								files.move(tmpdir.."vitacheat.suprx",path_plugins..vitacheat_path)
								if back2 then back2:blit(0,0) end
									message_wait(LANGUAGE["UPDATE_PLUGIN"].."\n\n"..vitacheat_path)
								os.delay(100)
							end

							local res = http.download(string.format("https://raw.githubusercontent.com/%s/%s/master/%s/resources/plugins/vitacheat.zip", APP_REPO, APP_PROJECT, APP_FOLDER), tmpdir.."vitacheat.zip")
							if res.headers and res.headers.status_code == 200 and files.exists(tmpdir.."vitacheat.zip") then
								files.move(tmpdir.."vitacheat.zip",path_plugins)
								if back2 then back2:blit(0,0) end
									message_wait(LANGUAGE["UPDATE_PLUGIN"].."\n\n".."vitacheat.zip")
								os.delay(100)
							end
						end

						if download_plugin_assets(Online_Plugins[j], tmpdir) then
							cont_global:set(tonumber(cont_global:get())-1)
							if back2 then back2:blit(0,0) end
							message_wait(LANGUAGE["UPDATE_PLUGIN"].."\n\n"..Online_Plugins[j].name)
							os.delay(1000)
							table.insert(tmp_plugins,Online_Plugins[j])
							__flag = true
						end


					end
				end
			end

		end
	else
		os.message(LANGUAGE["LANG_ONLINE_FAILDB"])
		return

	end--Online_Plugins>0
	onNetGetFile = onNetGetFileOld

	local onNetGetFileOld = onNetGetFile
	onNetGetFile = nil

	--Plugins Nuevos
	for i=1,#Online_Plugins do
		local _find = false
		for j=1,#plugins do
			if string.upper(Online_Plugins[i].KEY) == string.upper(plugins[j].KEY) then
				_find = true
				break
			end
		end
		if not _find then

			draw.fillrect(0,0,960,55,color.black:a(100))
			draw.offsetgradrect(0,0,960,55,color.black:a(85),color.black:a(135),0x0,0x0,20)
			screen.print(480,20,LANGUAGE["MENU_TITLE_PLUGINS_ONLINE"],1.0,color.white,color.blue,__ACENTER)

			--os.message("Try New Plugin\n"..Online_Plugins[i].path)
			local vitacheat_path = nil
			if Online_Plugins[i].path:lower() == "vitacheat360.skprx" then vitacheat_path = "vitacheat360"
			elseif Online_Plugins[i].path:lower() == "vitacheat.skprx" then vitacheat_path = "vitacheat365" end

			if vitacheat_path != nil then
				local res = http.download(string.format("https://raw.githubusercontent.com/%s/%s/master/%s/resources/plugins/%s/vitacheat.suprx", APP_REPO, APP_PROJECT, APP_FOLDER, vitacheat_path), tmpdir.."vitacheat.suprx")
				if res.headers and res.headers.status_code == 200 and files.exists(tmpdir.."vitacheat.suprx") then
					files.move(tmpdir.."vitacheat.suprx",path_plugins..vitacheat_path)
					if back2 then back2:blit(0,0) end
						message_wait(LANGUAGE["UPDATE_PLUGIN"].."\n\n"..vitacheat_path)
					os.delay(100)
				end

				local res = http.download(string.format("https://raw.githubusercontent.com/%s/%s/master/%s/resources/plugins/vitacheat.zip", APP_REPO, APP_PROJECT, APP_FOLDER), tmpdir.."vitacheat.zip")
				if res.headers and res.headers.status_code == 200 and files.exists(tmpdir.."vitacheat.zip") then
					files.move(tmpdir.."vitacheat.zip",path_plugins)
					if back2 then back2:blit(0,0) end
						message_wait(LANGUAGE["UPDATE_PLUGIN"].."\n\n".."vitacheat.zip")
					os.delay(100)
				end
			end

			if download_plugin_assets(Online_Plugins[i], tmpdir) then
				cont_global:set(tonumber(cont_global:get())-1)
				if back2 then back2:blit(0,0) end
				message_wait(LANGUAGE["UPDATE_PLUGIN"].."\n\n"..Online_Plugins[i].name)
				os.delay(1500)
				table.insert(tmp_plugins,Online_Plugins[i])
				tmp_plugins[#tmp_plugins].new = true
				__flag = true
			end
		end

	end
	onNetGetFile = onNetGetFileOld
--Clean
	files.delete("ux0:data/AUTOPLUGIN2/plugins/")
	files.delete("ux0:data/AUTOPLUGIN2/lang/")

	__file = ""
	if __flag then
		
		local onNetGetFileOld = onNetGetFile
		onNetGetFile = nil

		draw.fillrect(0,0,960,55,color.black:a(100))
		draw.offsetgradrect(0,0,960,55,color.black:a(85),color.black:a(135),0x0,0x0,20)
		screen.print(480,20,LANGUAGE["MENU_TITLE_PLUGINS_ONLINE"],1.0,color.white,color.blue,__ACENTER)

		--Descargamos autoplugin.lua para cambios y actualizaciones
		local res = http.download(string.format("https://raw.githubusercontent.com/%s/%s/master/%s/scripts/psvita/autoplugin.lua", APP_REPO, APP_PROJECT, APP_FOLDER), tmpdir.."autoplugin.lua")
		if res.headers and res.headers.status_code == 200 and files.exists(tmpdir.."autoplugin.lua") then
			files.move(tmpdir.."autoplugin.lua","scripts/psvita/")
			dofile("scripts/psvita/autoplugin.lua")--Official
		else
			files.delete(tmpdir.."autoplugin.lua")
		end

		--Update Langs
		update_lang(nil)
		files.delete("ux0:data/AUTOPLUGIN2/lang/")

		onNetGetFile = onNetGetFileOld

		local onNetGetFileOld = onNetGetFile
		onNetGetFile = nil

		local res = http.download(string.format("https://raw.githubusercontent.com/%s/%s/master/%s/plugins/plugins.lua", APP_REPO, APP_PROJECT, APP_FOLDER), tmpdir.."plugins.lua")
		onNetGetFile = onNetGetFileOld

		if res.headers and res.headers.status_code == 200 and files.exists(tmpdir.."plugins.lua") then
			files.move(tmpdir.."plugins.lua","plugins/")
			dofile("plugins/plugins.lua")--Official
			if #plugins > 0 then table.sort(plugins, function (a,b) return string.lower(a.name)<string.lower(b.name) end) end

			local tb_cop = {}
			update_translations(plugins, tb_cop)

			for k = #tb_cop,1,-1 do
				if tb_cop[k].path == "adrenaline_kernel.skprx" then	table.remove(tb_cop,k) end
				--No section
				if tb_cop[k].REMOVE then
					--if tb_cop[k].path != "storagemgr.skprx" then files.copy(path_plugins..tb_cop[k].path, path_tai) end
				end
			end

			--Update plugin???
			for i=1,#tb_cop do
				for j=1,#tmp_plugins do
					--os.message("plugins: "..plugins[i].path.."\nupdates: "..tmp_plugins[j].path)
					if string.upper(tb_cop[i].path) == string.upper(tmp_plugins[j].path) then

						local idx = tai.find(tb_cop[i].section,tb_cop[i].path)
						if idx != nil then

							if os.dialog(tb_cop[i].path.."    "..LANGUAGE["UPDATE_QUESTION"], LANGUAGE["MENU_PSVITA_INSTALL_PLUGINS"], __DIALOG_MODE_OK_CANCEL) == true then
								--plugins_installation(tb_cop[i])

								local onExtractFilesOld = onExtractFiles
								onExtractFiles = nil

								--Copy Especial Config for the plugin
								if tb_cop[i].config then
									if not tb_cop[i].configpath then
										--os.message(path_plugins..tb_cop[i].config)
										if not files.exists(path_tai..tb_cop[i].config) then files.copy(path_plugins..tb_cop[i].config, path_tai) end
									else
										if files.ext(tb_cop[i].config):upper() == "ZIP" then
											files.extract(path_plugins..tb_cop[i].config,tb_cop[i].configpath)
										else
											--os.message(tb_cop[i].configpath..tb_cop[i].config)
											if not files.exists(tb_cop[i].configpath..tb_cop[i].config) then
												files.copy(path_plugins..tb_cop[i].config, tb_cop[i].configpath)
											end
										end
									end
								end
								onExtractFiles = onExtractFilesOld

								--Copy plugin to tai folder
								files.copy(path_plugins..tb_cop[i].path, path_tai)

								--Copy Extra Plugin files
								if tb_cop[i].path2 then files.copy(path_plugins..tb_cop[i].path2, path_tai) end
								if tb_cop[i].path3 then files.copy(path_plugins..tb_cop[i].path3, path_tai) end
								if tb_cop[i].qm or tb_cop[i].qm2 then
									local qm_path = files.exists("ux0:QuickMenuReborn/") and "ux0:QuickMenuReborn/" or "ur0:QuickMenuReborn/"
									if files.exists(qm_path) then
										if tb_cop[i].qm then files.copy(path_plugins..tb_cop[i].qm, qm_path) end
										if tb_cop[i].qm2 then files.copy(path_plugins..tb_cop[i].qm2, qm_path) end
									end
								end

								if tb_cop[i].path == "sysident.suprx" then files.copy(path_plugins.."sysident.skprx", path_tai)
								elseif tb_cop[i].path == "vitacheat.skprx" then files.copy("resources/plugins/vitacheat365/vitacheat.suprx","ux0:vitacheat/")
								elseif tb_cop[i].path == "vitacheat360.skprx" then files.copy("resources/plugins/vitacheat360/vitacheat.suprx","ux0:vitacheat/")
								elseif tb_cop[i].path == "reVita.skprx" then files.copy(path_plugins.."reVitaMotion.suprx", path_tai)
								end

								change,ReloadConfig = true,true
							end
						end
						
						
					end
				end
			end

		else
			os.message(LANGUAGE["LANG_ONLINE_FAILDB"].."\n\n"..LANGUAGE["UPDATE_WIFI_IS_ON"])
			return
		end
	end

	buttons.homepopup(1)

	local maxim,y1 = 10,85
	local scroll = newScroll(tmp_plugins,maxim)
	table.sort(tmp_plugins ,function (a,b) return string.lower(a.name)<string.lower(b.name) end)

	while true do
		buttons.read()
		if change or ReloadConfig then buttons.homepopup(0) else buttons.homepopup(1) end

		if back then back:blit(0,0) end
		if snow then stars.render() end
		wave:blit(0.7,50)

		draw.fillrect(0,0,960,55,color.shine:a(15))
		--draw.offsetgradrect(0,0,960,55,color.black:a(85),color.black:a(135),0x0,0x0,20)
        screen.print(480,20,LANGUAGE["MENU_TITLE_PLUGINS_ONLINE"],1.0,color.white,color.blue,__ACENTER)

		if scroll.maxim > 0 then

			local y = y1
			for i=scroll.ini,scroll.lim do

				if i == scroll.sel then draw.offsetgradrect(17,y-12,938,40,color.shine:a(75),color.shine:a(135),0x0,0x0,21) end

				if tmp_plugins[i].v then
					screen.print(30,y, tmp_plugins[i].name.." "..tmp_plugins[i].v, 1.0, color.white,0x0)
				else
					screen.print(30,y, tmp_plugins[i].name, 1.0, color.white,0x0)
				end
				if tmp_plugins[i].new then
					screen.print(945,y,LANGUAGE["LANG_FILE_NEW"],1.0,color.green,0x0,__ARIGHT)
				else
					screen.print(945,y,LANGUAGE["LANG_FILE_UPDATE"],1.0,color.green,0x0,__ARIGHT)
				end

				y+= 40

			end--for

			--Bar Scroll
			local ybar, h = y1-8, (maxim*40)-3
			if scroll.maxim >= maxim then -- Draw Scroll Bar
				draw.fillrect(3, ybar-3, 8, h, color.shine)
				local pos_height = math.max(h/scroll.maxim, maxim)
				draw.fillrect(3, ybar-2 + ((h-pos_height)/(scroll.maxim-1))*(scroll.sel-1), 8, pos_height, color.new(0,255,0))
			end

		else
			screen.print(480,230, LANGUAGE["PLUGINS_NO_ONLINE"], 1, color.white, color.red, __ACENTER)
		end

		if buttonskey then buttonskey:blitsprite(10,523,scancel) end
		screen.print(45,525,LANGUAGE["STRING_BACK"],1,color.white,color.black, __ALEFT)

		if buttonskey3 then buttonskey3:blitsprite(920,518,1) end
		screen.print(915,522,LANGUAGE["STRING_CLOSE"],1,color.white,color.blue, __ARIGHT)

		screen.flip()

		--Exit
		if buttons.start then
			exit_bye_bye()
		end

		vol_mp3()

		--Ctrls
		if scroll.maxim > 0 then

			if buttons.up or buttons.analogly < -60 then scroll:up() end
			if buttons.down or buttons.analogly > 60 then scroll:down()	end

		end

		if buttons.cancel then break end
	
	end--while

end


-- Ensure binary/config assets exist before a catalogue item is installed from
-- the Vita Plugin Hub. New Brewology records can use direct URLs or ZIP bundles.
function ensure_plugin_assets(obj)
	if not obj then return false end
	local fields = {"path", "path2", "path3", "qm", "qm2", "config", "dl"}
	local needs_download = obj.force_download == true
	for i=1,#fields do
		local filename = obj[fields[i]]
		if filename and not files.exists(path_plugins..filename) then needs_download = true end
	end
	if not needs_download then return true end

	local tmpdir = "ux0:data/AUTOPLUGIN2/plugin_download/"
	files.mkdir(tmpdir)
	local ok = download_plugin_assets(obj,tmpdir)
	if ok then
		for i=1,#fields do
			local filename = obj[fields[i]]
			if filename and not files.exists(path_plugins..filename) then
				ok = false
				break
			end
		end
	end
	files.delete(tmpdir)
	return ok
end
