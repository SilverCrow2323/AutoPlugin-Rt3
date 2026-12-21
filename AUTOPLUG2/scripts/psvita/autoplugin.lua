--[[ 
	Autoinstall plugin

	Licensed by Creative Commons Attribution-ShareAlike 4.0
	http://creativecommons.org/licenses/by-sa/4.0/
	
	Dev: TheHeroeGAC
	Designed By Gdljjrod & DevDavisNunez.
	Collaborators: BaltazaR4 & Wzjk.
]]

day = tonumber(os.date("%d"))
month = tonumber(os.date("%m"))
snow = false
if (month == 12 and (day >= 20 and day <= 25)) then snow = true end

screenshots = "ux0:data/AUTOPLUGIN2/screenshots/"
files.mkdir(screenshots)

function plugins_installation(obj)

	if obj.qm_required then
		local required_qm_path = files.exists("ux0:QuickMenuReborn/") and "ux0:QuickMenuReborn/" or "ur0:QuickMenuReborn/"
		if not files.exists(required_qm_path) or not (tai.find("main","QuickMenuReborn.suprx") or tai.find("ALL","QuickMenuReborn.suprx")) then
			os.message(LANGUAGE["INSTALLP_WARNING_QMR_REQUIRED"])
			return
		end
	end

	if obj.path:find(string.lower("udcd_uvc"),1,true) and hw.model() == "PlayStation TV" then os.message(LANGUAGE["INSTALLP_WARNING_UDCD"])
	elseif obj.path == "custom_warning.suprx" and ( __VERSION == "3.67" or __VERSION == "3.68" or __VERSION == "3.73") then os.message(LANGUAGE["INSTALLP_CWARNING_360_365"])
	elseif obj.path == "reVita.skprx" and ( __VERSION == "3.67" or __VERSION == "3.68" or __VERSION == "3.73") then os.message(LANGUAGE["INSTALLP_CWARNING_360_365"])
	elseif obj.path == "pspemu-colour-crunch.skprx" and hw.model() != "Vita Slim" then os.message(LANGUAGE["INSTALLP_LCDCOLOURSPACECHANGE"])
	elseif obj.path == "PSVshellPlus_Kernel.skprx" and ( __VERSION != "3.60" and __VERSION != "3.65") then os.message(LANGUAGE["INSTALLP_CWARNING_360_365"])
	elseif obj.path == "AutoBoot.suprx" and tai.find("main","ux0:data/VITADB/vdb_daemon.suprx") then os.message(LANGUAGE["INSTALLP_WARNING_AUTOBOOT"])
	elseif obj.path == "quickmenuminus.suprx" and (tai.find("main","quickmenuplus.suprx") or tai.find("main","QuickMenuReborn.suprx")) then os.message(LANGUAGE["INSTALLP_WARNING_QUICKMENUMINUS_CONFLICT"])
	elseif obj.path == "VitaBilinear.suprx" and (tai.find("ALL","VitaNearestNeighbour.suprx") or tai.find("main","VitaNearestNeighbour.suprx")) then os.message(LANGUAGE["INSTALLP_WARNING_VITA_FILTER_CONFLICT"])
	elseif obj.path == "VitaNearestNeighbour.suprx" and (tai.find("ALL","VitaBilinear.suprx") or tai.find("main","VitaBilinear.suprx")) then os.message(LANGUAGE["INSTALLP_WARNING_VITA_FILTER_CONFLICT"])
	elseif obj.path == "mac_address_spoofer.skprx" and tai.find("KERNEL","randomize_mac.skprx") then os.message(LANGUAGE["INSTALLP_WARNING_MAC_SPOOFER_CONFLICT"])
	elseif obj.path == "randomize_mac.skprx" and tai.find("KERNEL","mac_address_spoofer.skprx") then os.message(LANGUAGE["INSTALLP_WARNING_MAC_SPOOFER_CONFLICT"])
	elseif obj.path == "vmass.skprx" and (tai.find("KERNEL","yamt_helper.skprx") or tai.find("KERNEL","yamt.skprx") or tai.find("KERNEL","storagemgr.skprx") or tai.find("KERNEL","vitastorage.skprx") or tai.find("KERNEL","gamesd.skprx") or tai.find("KERNEL","vitamemio_kernel.skprx") or tai.find("KERNEL","storageturbo_kernel.skprx")) then os.message(LANGUAGE["INSTALLP_WARNING_VMASSS_CONFLICT"])
	elseif obj.path == "gamesd.skprx" and (tai.find("KERNEL","yamt_helper.skprx") or tai.find("KERNEL","yamt.skprx") or tai.find("KERNEL","storagemgr.skprx") or tai.find("KERNEL","vitamemio_kernel.skprx") or tai.find("KERNEL","storageturbo_kernel.skprx")) then os.message(LANGUAGE["INSTALLP_WARNING_GAMECARDMICROSD_CONFLICT"])
	elseif obj.path == "vitastorage.skprx" and (tai.find("KERNEL","yamt_helper.skprx") or tai.find("KERNEL","yamt.skprx") or tai.find("KERNEL","storagemgr.skprx") or tai.find("KERNEL","gamesd.skprx") or tai.find("KERNEL","vitamemio_kernel.skprx") or tai.find("KERNEL","storageturbo_kernel.skprx")) then os.message(LANGUAGE["INSTALLP_WARNING_STORAGE_DRIVER_CONFLICT"])
	elseif obj.path == "DynClockVita.suprx" and (tai.find("KERNEL","cpu_tweaks.skprx") or tai.find("main","uclockvita.suprx") or tai.find("main","vsh.suprx") or tai.find("ALL","vsh.suprx") or tai.find("main","psvshellplus.suprx")) then os.message(LANGUAGE["INSTALLP_WARNING_DYNCLOCK_CONFLICT"])
	elseif obj.path == "uclockvita.suprx" and (tai.find("KERNEL","cpu_tweaks.skprx") or tai.find("main","DynClockVita.suprx") or tai.find("main","vsh.suprx") or tai.find("ALL","vsh.suprx") or tai.find("main","psvshellplus.suprx")) then os.message(LANGUAGE["INSTALLP_WARNING_UCLOCK_CONFLICT"])
	elseif obj.path == "vitamemio_kernel.skprx" and (tai.find("KERNEL","storageturbo_kernel.skprx") or tai.find("main","storageturbo.suprx")) then os.message(LANGUAGE["INSTALLP_WARNING_VITAMEMIO_TURBOSTORAGE"])
	elseif obj.path == "storageturbo_kernel.skprx" and tai.find("KERNEL","vitamemio_kernel.skprx") then os.message(LANGUAGE["INSTALLP_WARNING_TURBOSTORAGE_MEMIO"])
	elseif obj.path == "vitc.skprx" and (tai.find("KERNEL","vitastream.skprx") or tai.find("KERNEL","vitacam.skprx") or tai.find("KERNEL","udcd_uvc.skprx") or tai.find("KERNEL","udcd_uvc_oled_off.skprx") or tai.find("KERNEL","udcd_uvc_lcd_off.skprx")) then os.message(LANGUAGE["INSTALLP_WARNING_VITC_CONFLICT"])
	elseif obj.path == "ds3ext.skprx" and not tai.find("KERNEL","ds3.skprx") then os.message(LANGUAGE["INSTALLP_WARNING_DS3EXT_DEP"])
	elseif obj.path == "vitaflux.skprx" and not (files.exists("ux0:QuickMenuReborn/") or files.exists("ur0:QuickMenuReborn/")) then os.message(LANGUAGE["INSTALLP_WARNING_VITAFLUX_QMR"])
	elseif obj.path == "vitaflux.skprx" and tai.find("KERNEL","vitabright.skprx") then os.message(LANGUAGE["INSTALLP_WARNING_VITAFLUX_COLOR"])
	elseif obj.path == "vitastream.skprx" and (tai.find("KERNEL","vitacam.skprx") or tai.find("KERNEL","vitc.skprx") or tai.find("KERNEL","udcd_uvc.skprx") or tai.find("KERNEL","udcd_uvc_oled_off.skprx") or tai.find("KERNEL","udcd_uvc_lcd_off.skprx")) then os.message(LANGUAGE["INSTALLP_WARNING_VITASTREAM_CONFLICT"])
	elseif obj.path == "vitacam.skprx" and (tai.find("KERNEL","vitastream.skprx") or tai.find("KERNEL","vitc.skprx") or tai.find("KERNEL","udcd_uvc.skprx") or tai.find("KERNEL","udcd_uvc_oled_off.skprx") or tai.find("KERNEL","udcd_uvc_lcd_off.skprx")) then os.message(LANGUAGE["INSTALLP_WARNING_VITACAM_CONFLICT"])
	elseif obj.hw and hw.model() != obj.hw then os.message(LANGUAGE["INSTALLP_WARNING_VITATV"])
	else

		if obj.path == "bluetoothturbo_kernel.skprx" and tai.find("NPXS10015","yamt.suprx") then
			os.message(LANGUAGE["INSTALLP_WARNING_BLUETOOTHTURBO_YAMT"])
		end

		--Aqui checaremos posibles conflictos de plugins
		if obj.path == "sharpscale.skprx" and not tai.check("!AKRK00005") then
			tai.putBeforeSection("ALL","*!AKRK00005","")

		elseif obj.path == "vsh.suprx" and not tai.check("!PSPEMUCFW") then
			tai.putBeforeSection("ALL","*!PSPEMUCFW","")

		elseif obj.path == "hide-autoplugin.suprx" then
			if not tai.check("!1MENUVITA") and game.exists("1MENUVITA") then
				tai.putBeforeSection("ALL","*!1MENUVITA","")
			end
			if not tai.check("!1VITASHELL") and game.exists("VITASHELL") then
				tai.putBeforeSection("ALL","*!VITASHELL","")
			end
		--Ds4Touch
		elseif obj.path == "ds4touch.skprx" then
			tai.del("ALL",  "ds4touch.suprx")

		-- Sysident
		elseif obj.path == "sysident.suprx" then
			tai.put("KERNEL", path_tai.."sysident.skprx")
			files.copy(path_plugins.."sysident.skprx", path_tai)
			change = true

		-- QuickMenuPlus
		elseif obj.path == "quickmenuplus.suprx" then
			tai.del("main", "quick_power.suprx")
			tai.del("main", "quick_volume.suprx")
			tai.del("KERNEL", "rapidmenu.skprx")

		-- psp2wpp (wave)
		elseif obj.path == "psp2wpp.suprx" then
			if not files.exists("ux0:data/waveparam.bin") then
				files.copy(path_plugins.."waveparam.bin",obj.configpath)
			end

		-- QuickMenuReborn
		elseif obj.path == "QuickMenuReborn.suprx" then
			files.delete("ux0:QuickMenuReborn/")
			files.copy(path_plugins.."qmr_plugin.rco", "ur0:QuickMenuReborn/")

		--Checking plugin Batt (only 1 of them)
		elseif obj.path == "shellbat.suprx" then
			tai.del("main", "shellsecbat.suprx")
		elseif obj.path == "shellsecbat.suprx" then
			tai.del("main", "shellbat.suprx")

		elseif obj.path == "EmergencyMount.skprx" then
			if not files.exists("ur0:tai/EmergencyMount.bmp") then
				http.download(string.format("https://raw.githubusercontent.com/%s/%s/master/%s/resources/plugins/%s", APP_REPO, APP_PROJECT, APP_FOLDER, "EmergencyMount.bmp"), "ur0:tai/EmergencyMount.bmp")
			end
			
		elseif obj.path == "HonRipper.suprx" then
			files.mkdir("ux0:HonRipper")

		-- Repatch
		elseif obj.path:find(string.lower("repatch"),1,true) then
			tai.del("KERNEL", "repatch.skprx")
			tai.del("KERNEL", "repatch_4.skprx")
			tai.del("KERNEL", "repatch_ex.skprx")
		-- Nonpdrm
		elseif obj.path:find(string.lower("nonpdrm"),1,true) then
			tai.del("KERNEL", "nonpdrm.skprx")
			tai.del("KERNEL", "nonpdrm_un.skprx")
		--Refood or syscall
		elseif obj.path == "reF00D.skprx" then
			tai.del("KERNEL", "0syscall6.skprx")
		elseif obj.path == "0syscall6.skprx" then
			tai.del("KERNEL", "reF00D.skprx")
		--NopspemuDrm
		elseif obj.path == "NoPspEmuDrm_kern.skprx" then
			tai.del("KERNEL","NoPspEmuDrm_kern_mod.skprx")
			tai.del("ALL","NoPspEmuDrm_user_mod.suprx")
		elseif obj.path == "NoPspEmuDrm_kern_mod.skprx" then
			tai.del("KERNEL","NoPspEmuDrm_kern.skprx")
			tai.del("ALL","NoPspEmuDrm_user.suprx")
		--restorepsmdev (replaces MakePsmGreatAgain)
		elseif obj.path == "restorepsmdev.suprx" then
			tai.del("PCSI00007","MakePsmGreatAgain.suprx")
			tai.del("PCSI00009","MakePsmGreatAgain.suprx")
		--Psvshell
		elseif obj.path == "PSVshell.skprx" then
			tai.del("KERNEL", "PSVshell_mod.skprx")
		elseif obj.path == "PSVshell_mod.skprx" then
			tai.del("KERNEL", "PSVshell.skprx")

		--Vitacheat
		elseif obj.path:find(string.lower("vitacheat"),1,true) then
			tai.del("KERNEL", "vitacheat360.skprx")
			tai.del("KERNEL", "vitacheat.skprx")

		--udcd
		elseif obj.path:find(string.lower("udcd_uvc"),1,true) or obj.path:find(string.lower("vitapad.skprx"),1,true) then
			--os.message("delete udcds")
			tai.del("KERNEL", "udcd_uvc.skprx")
			tai.del("KERNEL", "udcd_uvc_oled_off.skprx")
			tai.del("KERNEL", "udcd_uvc_lcd_off.skprx")
		end

		--Aqui vamos a hacer que los vpks se descarguen y se instalen
		if obj.down then
			download_install(obj.down,obj.name_vpk)
		end

		if obj.vpk then
			__file = files.nopath(obj.vpk)
			os.message(__file.." "..LANGUAGE["INSTALLP_QUESTION_VPK"],0)
			local path2vpk = "ux0:data/AUTOPLUGIN2/vpks/"..__file
			--os.message(obj.vpk)--autoplugin2/raw/master/vpks/...vpk
			local res = http.download(obj.vpk, path2vpk)
			if res.headers and res.headers.status_code == 200 and files.exists(path2vpk) then
				game.install("ux0:data/AUTOPLUGIN2/vpks/"..__file,false)
			else
				os.message(LANGUAGE["INSTALLP_NO_VPK"])
			end
		end


		if obj.path == "alienhook.suprx" then
			if game.exists("PCSE00445") then obj.section = "PCSE00445"
			elseif game.exists("PCSB00561") then obj.section = "PCSB00561"
			end
		elseif obj.path == "vitastick.skprx" then
			__file = "vitastick.vpk"
			game.install("resources/plugins/vitastick.vpk",false)
		elseif obj.path == "ModalVol.suprx" then
			__file = "VolumeControl.vpk"
			game.install("resources/plugins/VolumeControl.vpk",false)
		elseif obj.path == "monaural.skprx" then
			__file = "MonauralConfig.vpk"
			game.install("resources/plugins/MonauralConfig.vpk",false)
		elseif obj.path == "pspemu-colour-crunch.skprx" then
			__file = "lcd-colour-crunch.vpk"
			game.install("resources/plugins/lcd-colour-crunch.vpk",false)
		elseif obj.path == "vitabright.skprx" then
			files.delete("tmp")
			if back2 then back2:blit(0,0) end
				message_wait()
			os.delay(250)

			local onNetGetFileOld = onNetGetFile
			onNetGetFile = nil
			http.download("https://github.com/devnoname120/vitabright-lut-editor","tmp")
			onNetGetFile = onNetGetFileOld
			if files.exists("tmp") then
				local objh = html.parsefile("tmp")
				if objh then

					local links = objh:findall(html.TAG_A)
					if links then
						--os.message("Links "..#links)
						for i=1,#links do
							if links[i].href then
								if links[i].href:find("releases/tag/",1,true) then
									--os.message(links[i].href)
									__file = "Vitabrightluteditor "..files.nopath(links[i].href)
									http.download("https://github.com/devnoname120/vitabright-lut-editor/releases/download/"..files.nopath(links[i].href).."/vitabright-lut-editor-1.1.vpk","ux0:data/AUTOPLUGIN2/vpks/vitabrightluteditor.vpk")
									if files.exists("ux0:data/AUTOPLUGIN2/vitabrightluteditor.vpk") then
										game.install("ux0:data/AUTOPLUGIN2/vpks/vitabrightluteditor.vpk",false)
										break
									end
								end
							end
						end
					else
						os.message(LANGUAGE["LANG_ONLINE_FAIL_CONEXION"])
					end
				else
					os.message(LANGUAGE["UPDATE_WIFI_IS_ON"])
				end
			else
				os.message(LANGUAGE["UPDATE_WIFI_IS_ON"])
			end

		elseif obj.path == "VitaGrafix.suprx" then
			if back2 then back2:blit(0,0) end
				message_wait()
			os.delay(250)

			files.copy(path_plugins.."vitagrafix/patch/", "ux0:data/VitaGrafix/")

			local onNetGetFileOld = onNetGetFile
			onNetGetFile = nil
				http.download("https://raw.githubusercontent.com/Electry/VitaGrafixPatchlist/master/patchlist.txt", "ux0:data/VitaGrafix/patchlist.txt")
			onNetGetFile = onNetGetFileOld
			
			download_install("https://github.com/Kirezar/VitaGrafixConfigurator/releases/latest/","VitaGrafixConfigurator.vpk")

		end

		--Clean
		files.delete("tmp")
		files.delete("ux0:data/AUTOPLUGIN2/vpks/")
		__file = ""

		--Delete plugins Specials
		if obj.tai_del1 and obj.section_del1 then
			--os.message("section1: "..obj.section_del1.."\n".."plugin1: "..obj.tai_del1)
			tai.del(obj.section_del1, obj.tai_del1)
			if obj.section_del1:upper() == "MAIN" or obj.section_del1:upper() == "KERNEL" then change = true end
		end
		if obj.tai_del2 and obj.section_del2 then
			--os.message("section2: "..obj.section_del2.."\n".."plugin2: "..obj.tai_del2)
			tai.del(obj.section_del2, obj.tai_del2)
			if obj.section_del2:upper() == "MAIN" or obj.section_del2:upper() == "KERNEL" then change = true end
		end

		--path_plugins = "resources/plugins/"
        --path_tai = "ur0:tai/"

		--Copy Especial Config for the plugin
		if obj.config and not obj.configpath then files.copy(path_plugins..obj.config, path_tai) end
		if obj.config and obj.configpath then
			if files.ext(obj.config):upper() == "ZIP" then
				files.extract(path_plugins..obj.config,obj.configpath)
			else
				files.copy(path_plugins..obj.config, obj.configpath)
			end
		end
		if obj.config2 and obj.configpath2 then files.copy(path_plugins..obj.config2, obj.configpath2) end

		--Insert plugin to Config
		local pathline_in_config = path_tai..obj.path

		if obj.path == "adrenaline_kernel.skprx" then pathline_in_config = "ux0:app/PSPEMUCFW/sce_module/adrenaline_kernel.skprx" end

		--Aqui colocamos el plugin seleccionado al config tai
		local plugin_name = obj.name
		local plugin_path = obj.path

		if obj.path:find("udcd_uvc_",1,true) then
			if hw.model() == "Vita Fat" then
				--os.message("Fat")
				tai.put(obj.section,  path_tai.."udcd_uvc_oled_off.skprx")
				plugin_name = "udcd_uvc_oled"
				plugin_path = "udcd_uvc_oled_off.skprx"
			else
				--os.message("Slim")
				tai.put(obj.section,  path_tai.."udcd_uvc_lcd_off.skprx")
				plugin_name = "udcd_uvc_lcd"
				plugin_path = "udcd_uvc_lcd_off.skprx"
			end
		else
			tai.put(obj.section,  pathline_in_config)
		end

		--Copy plugin to tai folder
		files.copy(path_plugins..plugin_path, path_tai)

		--Copy Extra Plugin (section2 & Path2)
		if obj.path2 then files.copy(path_plugins..obj.path2, path_tai) end
		if obj.section2 then tai.put(obj.section2, path_tai..obj.path2)	end
		--path3 also loaded in a third section (section3), e.g. a plugin's Settings page in NPXS10015
		if obj.path3 then files.copy(path_plugins..obj.path3, path_tai) end
		if obj.section3 then
			if obj.path3 then
				tai.put(obj.section3, path_tai..obj.path3)
			elseif obj.path2 then
				-- section3 reuses path2 (e.g. turbo storage)
				tai.put(obj.section3, path_tai..obj.path2)
			end
		end
		if obj.qm or obj.qm2 then
			local qm_path = files.exists("ux0:QuickMenuReborn/") and "ux0:QuickMenuReborn/" or "ur0:QuickMenuReborn/"
			if files.exists(qm_path) then
				if obj.qm then files.copy(path_plugins..obj.qm, qm_path) end
				if obj.qm2 then files.copy(path_plugins..obj.qm2, qm_path) end
			end
		end

		--Extra
		if obj.path == "vsh.suprx" then files.delete("ur0:/data:/vsh/")

		elseif obj.path == "custom_boot_splash.skprx" and not files.exists("ur0:tai/boot_splash.bin") then--Custom Boot Splash
			local henkaku = image.load("imgs/boot_splash.png")
			if henkaku then img2splashbin(henkaku,false) end

		elseif obj.path == "vitacheat.skprx" then		--Vitacheat 3.65

			files.extract("resources/plugins/vitacheat.zip","ux0:")
			files.delete("ux0:vitacheat/font/font.dat")--delete old font
			files.extract("ux0:data/AUTOPLUGIN2/font365.zip","ux0:vitacheat/font/")--reinstall font
			files.copy("resources/plugins/vitacheat365/vitacheat.suprx","ux0:vitacheat/")

		elseif obj.path == "vitacheat360.skprx" then	--Vitacheat 3.60

			files.delete("ux0:vitacheat/font/font.dat")
			files.extract("resources/plugins/vitacheat.zip","ux0:")
			files.copy("resources/plugins/vitacheat360/vitacheat.suprx","ux0:vitacheat/")

		elseif obj.path == "AutoBoot.suprx" and not files.exists("ux0:data/AutoBoot/boot.cfg") then--AutoBoot
			files.extract("resources/plugins/AutoBoot.zip","ux0:")
		elseif obj.path == "ps4linkcontrols.suprx" and not files.exists("ux0:ps4linkcontrols.txt") then--ps4linkcontrols
			files.extract("resources/plugins/ps4linkcontrols.zip","ux0:")
			-- reVita.skprx
		elseif obj.path == "reVita.skprx" then
			if os.message(LANGUAGE["INSTALLP_DESC_REVITA_GYRO"].."\n",1) == 1 then
				files.copy(path_plugins.."reVitaMotion.suprx", path_tai)
				tai.put("main",  path_tai.."reVitaMotion.suprx")
				change = true
			end
		elseif string.find(obj.name, "QuickLauncher", 1, true) then
			if not files.exists("ux0:data/quicklauncher.txt") then
				files.copy(path_plugins.."quicklauncher.txt", "ux0:data/")
			end
		elseif string.find(obj.name, "DolceWiFi", 1, true) then
			if not files.exists("ur0:data/wifi.png") then
				files.copy(path_plugins.."wifi.png", "ur0:/data/")
			end
			--fruitpeel.suprx
		elseif obj.path == "fruitpeel.suprx" then
			if not files.exists("ur0:/data/fruitpeel.png") then
				files.copy("imgs/fruitpeel.png","ur0:/data/")
			end
		end

		if obj.section2 and obj.section2:upper() == "KERNEL" then change = true	end
		if obj.section:upper() == "MAIN" or obj.section:upper() == "KERNEL" then change = true else	ReloadConfig = true	end

		if back2 then back2:blit(0,0) end
			message_wait(plugin_name.."\n\n"..LANGUAGE["STRING_INSTALLED"])
		os.delay(2000)

	end

end

function autoplugin()

	local tb_cop_all = {}
	update_translations(plugins, tb_cop_all)

	for k = #tb_cop_all,1,-1 do
		if tb_cop_all[k].path == "adrenaline_kernel.skprx" and not files.exists("ux0:app/PSPEMUCFW") then
			table.remove(tb_cop_all,k)
		end
		if tb_cop_all[k].REMOVE then
			table.remove(tb_cop_all,k)
		end
	end

	-- Store taxonomy, featured selection and destination-aware icons.
	-- Categories are intentionally independent: a plugin may appear in several views.
	local __CATEGORIES = {"ALL", "FEATURED", "QUICKMENU", "SD2VITA", "HENKAKU", "BOOT", "CFW_MUST_HAVE", "DISPLAY", "PERFORMANCE", "CONTROLLERS", "NETWORK", "GAMES", "ADRENALINE", "SYSTEM"}
	local __CATEGORY_INDEX = 1
	local __SEARCH_QUERY = ""
	local __SHOWING_FILTERED = false
	local __BATCH_SELECTED = {}
	local __BATCH_COUNT = 0
	local function __PLUGIN_KEY(obj) return tostring(obj.path or obj.name or "").."|"..tostring(obj.section or "") end
	local function __COUNT_BATCH()
		local n = 0
		for _ in pairs(__BATCH_SELECTED) do n += 1 end
		__BATCH_COUNT = n
		return n
	end
	local __CATEGORY_LABELS = {
		ALL = "TUTTI I PLUGIN", FEATURED = "SELEZIONE", QUICKMENU = "QUICK MENU",
		SD2VITA = "SD2VITA / STORAGE", HENKAKU = "HENKAKU / ENSO",
		BOOT = "BOOT SEQUENCE", CFW_MUST_HAVE = "CFW MUST-HAVES",
		DISPLAY = "DISPLAY", PERFORMANCE = "PERFORMANCE", CONTROLLERS = "CONTROLLER",
		NETWORK = "RETE / USB", GAMES = "GIOCHI / TITLE ID",
		ADRENALINE = "ADRENALINE / PSP", SYSTEM = "SISTEMA"
	}
	local __FEATURED_PATHS = {
		["0syscall6.skprx"] = true, ["nonpdrm.skprx"] = true,
		["repatch.skprx"] = true, ["yamt.skprx"] = true,
		["quickmenuplus.suprx"] = true, ["quickmenureborn.suprx"] = true,
		["nopowerlimits.skprx"] = true, ["vitabright.skprx"] = true
	}
	-- A curated compatibility shortlist, not a claim that every Vita needs every item.
	local __CFW_CORE_PATHS = {
		["0syscall6.skprx"] = true, ["nonpdrm.skprx"] = true,
		["nonpdrm_un.skprx"] = true, ["repatch.skprx"] = true,
		["repatch_ex.skprx"] = true, ["ref00d.skprx"] = true
	}
	local function __PLUGIN_CATEGORIES(obj)
		local s = string.lower((obj.name or "").." "..(obj.path or "").." "..(obj.path2 or "").." "..(obj.path3 or "").." "..(obj.qm or "").." "..(obj.qm2 or ""))
		local categories = {}
		local function add(category)
			for i=1,#categories do if categories[i] == category then return end end
			categories[#categories+1] = category
		end
		local function has(words)
			for i=1,#words do if s:find(words[i],1,true) then return true end end
			return false
		end
		local primary = string.lower(obj.path or "")
		if __FEATURED_PATHS[primary] or __FEATURED_PATHS[string.lower(obj.path or "")] then add("FEATURED") end
		if has({"quickmenu","quick menu","quicklauncher","quick_menu","vitaflux","vitashade","vitaqmbluetooth"}) then add("QUICKMENU") end
		if has({"yamt","storagemgr","gamesd","usbmc","memio","storageturbo","storage turbo","vmass","sd2vita","vitastorage"}) then add("SD2VITA") end
		if has({"henkaku","enso","ensō","taihen","0syscall6","itls","nonpdrm","ref00d","repatch"}) then add("HENKAKU") end
		if __CFW_CORE_PATHS[primary] then add("CFW_MUST_HAVE") end
		if has({"coldboot","autoboot","bootsound","boot_splash","boot splash","bootlogo","boot logo","bootsequence","boot sequence","bootmenu"}) then add("BOOT") end
		if has({"henkaku","enso","ensō","taihen"}) then add("HENKAKU") end
		if has({"vitacheat","vitagrafix","gr544p","project diva","ratchet","title id","game patch","unitytweaks","unity tweaks"}) then add("GAMES") end
		if has({"adrenaline","pspemu","psp2xmb","psp2 xmb"}) then add("ADRENALINE") end
		if has({"bluetooth","ds3vita","ds4vita","ds34vita","repad","dualshock","dualsense","viimote","vitastick","controller"}) then add("CONTROLLERS") end
		if has({"udcd","vitastream","vitacam","vita cam","vitadock","usb","ftp","wifi","wi-fi","network","mqtt","connect everywhere","connecteverywhere","vitacompanion"}) then add("NETWORK") end
		if has({"vitabright","vitasaver","staybright","noled","screen","display","colour","color","brightness","bilinear","nearest"}) then add("DISPLAY") end
		if has({"cpu","clock","power","lolita","psvshell","vitacontrol","affinity","tweaks","performance"}) then add("PERFORMANCE") end
		if #categories == 0 then add("SYSTEM") end
		return categories
	end

	local function __DESTINATION_LABEL(obj)
		local sections = {}
		local function add(section)
			if not section then return end
			local label = string.upper(section)
			for i=1,#sections do if sections[i] == label then return end end
			sections[#sections+1] = label
		end
		add(obj.section)
		add(obj.section2)
		add(obj.section3)
		if obj.path2 or obj.path3 or obj.qm or obj.qm2 then return "MULTI" end
		if #sections == 0 then return "UR0:TAI" end
		if #sections > 1 then return "MULTI" end
		return sections[1]
	end

	local function __ICON_COLOR(obj)
		local destination = __DESTINATION_LABEL(obj)
		if destination == "MULTI" then return color.new(220,135,45) end
		if destination == "KERNEL" then return color.new(45,115,205) end
		if destination == "MAIN" then return color.new(40,155,105) end
		if destination == "ALL" then return color.new(115,125,140) end
		if destination == "NPXS10015" or destination == "NPXS10036" then return color.new(150,85,195) end
		if destination == "QUICKMENU" then return color.new(35,155,165) end
		return color.new(125,130,140)
	end

	local function __DRAW_PLUGIN_ICON(obj,x,y)
		local tint = __ICON_COLOR(obj)
		draw.fillrect(x-3,y-2,3,23,tint)
		if obj.store_icon then
			obj.store_icon:blit(x,y-2)
			return
		end
		local glyph_name = (obj.name or obj.path or "Plugin"):gsub("%s+by%s+.*$", "")
		local first, second = glyph_name:match("^(%S+)%s+(%S+)")
		local glyph = string.upper(first and (first:sub(1,1)..second:sub(1,1)) or glyph_name:sub(1,2))
		draw.fillrect(x,y-2,23,23,tint)
		screen.print(x+11,y+3,glyph,0.55,color.white,0x0,__ACENTER)
	end

	for i=1,#tb_cop_all do
		tb_cop_all[i].categories = __PLUGIN_CATEGORIES(tb_cop_all[i])
		tb_cop_all[i].category = tb_cop_all[i].categories[1]
		local icon_id = tb_cop_all[i].id
		if icon_id then
			local icon_path = "imgs/plugins/"..icon_id
			if not files.exists(icon_path) then icon_path = "imgs/"..icon_id end
			if files.exists(icon_path) then tb_cop_all[i].store_icon = image.load(icon_path) end
		end
	end

	local __REBUILD_LIST = function()
		local filtered = {}
		local q = string.lower(__SEARCH_QUERY or "")
		local selected_category = __CATEGORIES[__CATEGORY_INDEX]
		for k=1,#tb_cop_all do
			local obj = tb_cop_all[k]
			local category_match = selected_category == "ALL"
			if not category_match then
				for c=1,#(obj.categories or {}) do if obj.categories[c] == selected_category then category_match = true break end end
			end
			local searchable = string.lower((obj.name or "").." "..(obj.path or "").." "..(obj.path2 or "").." "..(obj.path3 or "").." "..(obj.desc or "").." "..(obj.v or "").." "..(obj.section or ""))
			local search_match = q == "" or searchable:find(q,1,true)
			if category_match and search_match then filtered[#filtered+1] = obj end
		end
		__SHOWING_FILTERED = q ~= "" or selected_category ~= "ALL"
		return filtered
	end

	local tb_cop = __REBUILD_LIST()
	local limit = 9
	local scr = newScroll(tb_cop,limit)
	local xscr1 = 10
	scr.ini,scr.sel = 1,1
	if #tb_cop < limit then scr.lim = #tb_cop end

	while true do
		buttons.read()
		if change or ReloadConfig then buttons.homepopup(0) else buttons.homepopup(1) end

		if back2 then back2:blit(0,0) end
		if snow then stars.render() end
		wave:blit(0.7,50)

		local category_label = LANGUAGE["PLUGIN_CATEGORY_"..__CATEGORIES[__CATEGORY_INDEX]] or __CATEGORY_LABELS[__CATEGORIES[__CATEGORY_INDEX]] or __CATEGORIES[__CATEGORY_INDEX]
		screen.print(10,15,LANGUAGE["LIST_PLUGINS"].." "..#tb_cop.."  |  "..category_label,1,color.white)
		if __CATEGORIES[__CATEGORY_INDEX] == "CFW_MUST_HAVE" then screen.print(10,32,"PROFILO SUGGERITO: NON TUTTI I COMPONENTI SONO OBBLIGATORI",0.6,color.yellow) end
		if __SEARCH_QUERY ~= "" then screen.print(10,38,"["..__SEARCH_QUERY.."]",0.75,color.yellow) end

		--Partition
		draw.fillrect(860,0,100,47, color.green:a(90))
		screen.print(930, 14, "ur0:", 1, color.white, color.blue, __ARIGHT)

		-- Plugin table header
		screen.print(42,43,"PLUGIN",0.65,color.gray)
		screen.print(825,43,"INSTALL TARGET",0.65,color.gray,0x0,__ARIGHT)
		screen.print(945,43,"STATUS",0.65,color.gray,0x0,__ARIGHT)
		--List of Plugins
		local y = 68
		for i=scr.ini,scr.lim do

			if i == scr.sel then draw.offsetgradrect(3,y-9,944,33,color.shine:a(75),color.shine:a(135),0x0,0x0,21) end

			__DRAW_PLUGIN_ICON(tb_cop[i],10,y)
			tb_cop[i].len = screen.print(42,y, tb_cop[i].name, 1.0,color.white,color.blue:a(175),__ALEFT,650)
			if __BATCH_SELECTED[__PLUGIN_KEY(tb_cop[i])] then
				draw.fillrect(690,y-1,18,18,color.new(35,175,105))
				screen.print(699,y,"+",0.7,color.white,0x0,__ACENTER)
			end
			local destination = __DESTINATION_LABEL(tb_cop[i])
			local destination_color = __ICON_COLOR(tb_cop[i])
			screen.print(825,y,destination,0.65,destination_color,0x0,__ARIGHT)

			idx = tai.find(tb_cop[i].section,tb_cop[i].path)

			if idx != nil then

				tb_cop[i].path_prx = tai.gameid[ tb_cop[i].section ].prx[idx].path

				if tb_cop[i].path == "QuickMenuReborn.suprx" and tb_cop[i].configpath then
					if files.exists(tai.gameid[ tb_cop[i].section ].prx[idx].path) and files.exists(tb_cop[i].configpath..tb_cop[i].config) then
						if dotg then dotg:blit(924,y-1) else draw.fillrect(924,y-2,21,21,color.green:a(205)) end
					elseif files.exists(tb_cop[i].path_prx) and not files.exists(tb_cop[i].configpath..tb_cop[i].config) then
						if tb_cop[i].v then
							screen.print(50 + tb_cop[i].len,y, tb_cop[i].v, 1.0,color.white,color.blue:a(175),__ALEFT)
						end
					else
						if doty then doty:blit(924,y-1) else draw.fillrect(924,y-2,21,21,color.yellow:a(205)) end
					end

				else
					if files.exists(tb_cop[i].path_prx) then
						if dotg then dotg:blit(924,y-1) else draw.fillrect(924,y-2,21,21,color.green:a(205)) end
					else
						if doty then doty:blit(924,y-1) else draw.fillrect(924,y-2,21,21,color.yellow:a(205)) end
					end
				end

			else

				if tb_cop[i].v then
					screen.print(50 + tb_cop[i].len,y, tb_cop[i].v, 1.0,color.white,color.blue:a(175),__ALEFT)
				end

			end

			if tb_cop[i].path2 == "kuio.skprx" or tb_cop[i].path2 == "ioplus.skprx" then
				screen.print(895,y, " ("..tb_cop[i].path2.." )", 1.0,color.yellow,color.blue,__ARIGHT)
			end

			y+=34
		end

		---- Draw Scroll Bar
		local ybar,hbar = 66, (limit*34)
		draw.fillrect(950,ybar-2,8,hbar,color.shine)
		if scr.maxim > 1 then
			local pos_height = math.max(hbar/scr.maxim, limit)
			draw.fillrect(950, ybar-2 + ((hbar-pos_height)/(scr.maxim-1))*(scr.sel-1), 8, pos_height, color.new(0,255,0))
		end

		if scr.maxim > 0 and tb_cop[scr.sel] then

			if tb_cop[scr.sel].desc then
				if screen.textwidth(tb_cop[scr.sel].desc) > 925 then
					xscr1 = screen.print(xscr1, 405, tb_cop[scr.sel].desc,1,color.green, 0x0,__SLEFT,935)
				else
					screen.print(480, 405, tb_cop[scr.sel].desc,1,color.green, 0x0,__ACENTER)
				end
			end

			if tb_cop[scr.sel].section then
				screen.print(950, 435, "*"..tb_cop[scr.sel].section,1,color.yellow, 0x0,__ARIGHT)
			end
			if tb_cop[scr.sel].path then
				screen.print(950, 457, path_tai..tb_cop[scr.sel].path,1,color.yellow, 0x0,__ARIGHT)
			end
			if tb_cop[scr.sel].section2 then
				local sections2 = "*" .. tb_cop[scr.sel].section2
				if tb_cop[scr.sel].section3 then sections2 = sections2 .. " + *" .. tb_cop[scr.sel].section3 end
				screen.print(950, 482, sections2,1,color.yellow, 0x0,__ARIGHT)
			end
			if tb_cop[scr.sel].path3 then
				screen.print(950, 502, path_tai..(tb_cop[scr.sel].path2 or "").." + "..path_tai..tb_cop[scr.sel].path3,1,color.yellow, 0x0,__ARIGHT)
			elseif tb_cop[scr.sel].path2 then
				screen.print(950, 502, path_tai..tb_cop[scr.sel].path2,1,color.yellow, 0x0,__ARIGHT)
			end
		end

		-- Store controls: L search, R clear, left/right change category.
		screen.print(480, 460, LANGUAGE["SEARCH_PLUGIN_LABEL"], 1.0, color.white, color.blue, __ACENTER)
		screen.print(480, 484, "LEFT/RIGHT: category  |  L: search  |  SELECT: mark  |  START: install marked", 0.75, color.yellow, color.blue, __ACENTER)
		screen.print(480, 503, "SELEZIONATI: "..__BATCH_COUNT.."  |  R: reset filters", 0.7, color.white, color.blue, __ACENTER)

		if buttonskey then buttonskey:blitsprite(10,495,scancel) end
		screen.print(45,498,LANGUAGE["STRING_BACK"],1,color.white,color.black, __ALEFT)

		if buttonskey3 then buttonskey3:blitsprite(10,520,1) end
		screen.print(45,525,LANGUAGE["STRING_CLOSE"],1,color.white,color.blue, __ALEFT)

		screen.flip()

		--------------------------	Controls	--------------------------

		if buttons.cancel then
			os.delay(100)
			return
		end

		-- START installs the marked set; with no marked plugins it keeps the original exit behavior.
		if buttons.start and __BATCH_COUNT == 0 then
			exit_bye_bye()
		end

		vol_mp3()

		-- Search: L opens OSK
		if buttons.released.l then
			local query = osk.init(LANGUAGE["SEARCH_PLUGIN_OSK_TITLE"], __SEARCH_QUERY)
			if query then
				__SEARCH_QUERY = query
				tb_cop = __REBUILD_LIST()
				scr = newScroll(tb_cop, limit)
				scr.ini, scr.sel = 1, 1
				if #tb_cop < limit then scr.lim = #tb_cop end
				xscr1 = 10
			end
		end

		-- Mark/unmark the highlighted plugin for a batch installation.
		if buttons.released.select and scr.maxim > 0 and tb_cop[scr.sel] then
			local key = __PLUGIN_KEY(tb_cop[scr.sel])
			if __BATCH_SELECTED[key] then __BATCH_SELECTED[key] = nil else __BATCH_SELECTED[key] = true end
			__COUNT_BATCH()
		end

		-- Clear search: R
		if buttons.released.r and (__SEARCH_QUERY ~= "" or __CATEGORY_INDEX ~= 1) then
			__SEARCH_QUERY = ""
			__CATEGORY_INDEX = 1
			tb_cop = __REBUILD_LIST()
			scr = newScroll(tb_cop, limit)
			scr.ini, scr.sel = 1, 1
			if #tb_cop < limit then scr.lim = #tb_cop end
			xscr1 = 10
		end

		if buttons.released.start and __BATCH_COUNT > 0 then
			local batch = {}
			for i=1,#tb_cop_all do
				local obj = tb_cop_all[i]
				if __BATCH_SELECTED[__PLUGIN_KEY(obj)] then batch[#batch+1] = obj end
			end
			local proceed = os.message("Installare "..#batch.." plugin selezionati, uno alla volta?",1)
			if proceed == 1 then
				for i=1,#batch do
					local obj = batch[i]
					if obj.qm_required then
						local required_qm_path = files.exists("ux0:QuickMenuReborn/") and "ux0:QuickMenuReborn/" or "ur0:QuickMenuReborn/"
						if not files.exists(required_qm_path) then
							os.message((obj.name or obj.path).."\n"..(LANGUAGE["INSTALLP_WARNING_QMR_REQUIRED"] or "QuickMenuReborn richiesto."))
						else
							plugin_info(obj)
						end
					else
						plugin_info(obj)
					end
				end
				__BATCH_SELECTED = {}
				__COUNT_BATCH()
			end
		end

		if scr.maxim > 0 then

			if buttons.left or buttons.right then xscr1 = 10 end
			if buttons.released.left then
				__CATEGORY_INDEX -= 1
				if __CATEGORY_INDEX < 1 then __CATEGORY_INDEX = #__CATEGORIES end
				tb_cop = __REBUILD_LIST()
				scr = newScroll(tb_cop,limit)
				scr.ini,scr.sel = 1,1
				if #tb_cop < limit then scr.lim = #tb_cop end
				xscr1 = 10
			elseif buttons.released.right then
				__CATEGORY_INDEX += 1
				if __CATEGORY_INDEX > #__CATEGORIES then __CATEGORY_INDEX = 1 end
				tb_cop = __REBUILD_LIST()
				scr = newScroll(tb_cop,limit)
				scr.ini,scr.sel = 1,1
				if #tb_cop < limit then scr.lim = #tb_cop end
				xscr1 = 10
			end

			if buttons.up or buttons.analogly < -60 then
				if scr:up() then xscr1 = 10	end
			end
			if buttons.down or buttons.analogly > 60 then
				if scr:down() then xscr1 = 10 end
			end

			--Install selected plugins
			if buttons.accept then
				local selected_plugin = tb_cop[scr.sel]
				if selected_plugin.qm_required then
					local required_qm_path = files.exists("ux0:QuickMenuReborn/") and "ux0:QuickMenuReborn/" or "ur0:QuickMenuReborn/"
					if not files.exists(required_qm_path) then
						os.message(LANGUAGE["INSTALLP_WARNING_QMR_REQUIRED"])
					else
						if back2 then back2:blit(0,0) end
						message_wait()
						os.delay(300)
						plugin_info(selected_plugin)
					end
				else
					if back2 then back2:blit(0,0) end
					message_wait()
					os.delay(300)
					plugin_info(selected_plugin)
				end
			end

		end
	end

end
