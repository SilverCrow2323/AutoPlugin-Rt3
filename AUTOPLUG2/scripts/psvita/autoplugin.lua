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

function plugins_installation(obj, install_companion)
	install_companion = install_companion != false

	if obj.qm_required then
		local required_qm_path = files.exists("ux0:QuickMenuReborn/") and "ux0:QuickMenuReborn/" or "ur0:QuickMenuReborn/"
		if not files.exists(required_qm_path) or not (tai.find("main","QuickMenuReborn.suprx") or tai.find("ALL","QuickMenuReborn.suprx")) then
			os.message(LANGUAGE["INSTALLP_WARNING_QMR_REQUIRED"])
			return false
		end
	end

	if obj.path:find(string.lower("udcd_uvc"),1,true) and hw.model() == "PlayStation TV" then os.message(LANGUAGE["INSTALLP_WARNING_UDCD"]); return false
	elseif obj.path == "custom_warning.suprx" and ( __VERSION == "3.67" or __VERSION == "3.68" or __VERSION == "3.73") then os.message(LANGUAGE["INSTALLP_CWARNING_360_365"]); return false
	elseif obj.path == "reVita.skprx" and ( __VERSION == "3.67" or __VERSION == "3.68" or __VERSION == "3.73") then os.message(LANGUAGE["INSTALLP_CWARNING_360_365"]); return false
	elseif obj.path == "pspemu-colour-crunch.skprx" and hw.model() != "Vita Slim" then os.message(LANGUAGE["INSTALLP_LCDCOLOURSPACECHANGE"]); return false
	elseif obj.path == "PSVshellPlus_Kernel.skprx" and ( __VERSION != "3.60" and __VERSION != "3.65") then os.message(LANGUAGE["INSTALLP_CWARNING_360_365"]); return false
	elseif obj.path == "AutoBoot.suprx" and tai.find("main","ux0:data/VITADB/vdb_daemon.suprx") then os.message(LANGUAGE["INSTALLP_WARNING_AUTOBOOT"]); return false
	elseif obj.path == "quickmenuminus.suprx" and (tai.find("main","quickmenuplus.suprx") or tai.find("main","QuickMenuReborn.suprx")) then os.message(LANGUAGE["INSTALLP_WARNING_QUICKMENUMINUS_CONFLICT"]); return false
	elseif obj.path == "VitaBilinear.suprx" and (tai.find("ALL","VitaNearestNeighbour.suprx") or tai.find("main","VitaNearestNeighbour.suprx")) then os.message(LANGUAGE["INSTALLP_WARNING_VITA_FILTER_CONFLICT"]); return false
	elseif obj.path == "VitaNearestNeighbour.suprx" and (tai.find("ALL","VitaBilinear.suprx") or tai.find("main","VitaBilinear.suprx")) then os.message(LANGUAGE["INSTALLP_WARNING_VITA_FILTER_CONFLICT"]); return false
	elseif obj.path == "mac_address_spoofer.skprx" and tai.find("KERNEL","randomize_mac.skprx") then os.message(LANGUAGE["INSTALLP_WARNING_MAC_SPOOFER_CONFLICT"]); return false
		elseif obj.path == "vitacompanion.suprx" and (tai.find("main","ftpeverywhere.suprx") or tai.find("ALL","ftpeverywhere.suprx")) then os.message("VitaCompanion e FTP Everywhere usano entrambi la porta FTP 1337. Rimuovi prima FTP Everywhere, oppure continua a usare FTP Everywhere senza VitaCompanion FTP."); return false
		elseif (obj.path == "bluetoothturbo_aac.skprx" or obj.path == "bluetoothturbo_aptx.skprx" or obj.path == "bluetoothturbo_ldac.skprx") and not tai.find("KERNEL","bluetoothturbo_kernel.skprx") then os.message("Installa prima Bluetooth Turbo (modulo kernel, modulo main e pagina Impostazioni), poi aggiungi il codec opzionale."); return false
		elseif obj.path == "vitaflux.skprx" and (tai.find("KERNEL","vitabright.skprx") or tai.find("main","VitaDisplayCalibration.suprx") or tai.find("ALL","VitaDisplayCalibration.suprx")) then os.message("VitaFlux modifica la matrice colore del display. Disattiva prima VitaBright o altri plugin di calibrazione/filtri colore."); return false
		elseif obj.path == "ftpeverywhere.suprx" and (tai.find("main","vitacompanion.suprx") or tai.find("ALL","vitacompanion.suprx")) then os.message("FTP Everywhere e VitaCompanion usano entrambi la porta FTP 1337. Disinstalla prima VitaCompanion."); return false
	elseif obj.path == "randomize_mac.skprx" and tai.find("KERNEL","mac_address_spoofer.skprx") then os.message(LANGUAGE["INSTALLP_WARNING_MAC_SPOOFER_CONFLICT"]); return false
	elseif obj.path == "vmass.skprx" and (tai.find("KERNEL","yamt_helper.skprx") or tai.find("KERNEL","yamt.skprx") or tai.find("KERNEL","storagemgr.skprx") or tai.find("KERNEL","vitastorage.skprx") or tai.find("KERNEL","gamesd.skprx") or tai.find("KERNEL","vitamemio_kernel.skprx") or tai.find("KERNEL","storageturbo_kernel.skprx")) then os.message(LANGUAGE["INSTALLP_WARNING_VMASSS_CONFLICT"]); return false
	elseif obj.path == "gamesd.skprx" and (tai.find("KERNEL","yamt_helper.skprx") or tai.find("KERNEL","yamt.skprx") or tai.find("KERNEL","storagemgr.skprx") or tai.find("KERNEL","vitamemio_kernel.skprx") or tai.find("KERNEL","storageturbo_kernel.skprx")) then os.message(LANGUAGE["INSTALLP_WARNING_GAMECARDMICROSD_CONFLICT"]); return false
	elseif obj.path == "vitastorage.skprx" and (tai.find("KERNEL","yamt_helper.skprx") or tai.find("KERNEL","yamt.skprx") or tai.find("KERNEL","storagemgr.skprx") or tai.find("KERNEL","gamesd.skprx") or tai.find("KERNEL","vitamemio_kernel.skprx") or tai.find("KERNEL","storageturbo_kernel.skprx")) then os.message(LANGUAGE["INSTALLP_WARNING_STORAGE_DRIVER_CONFLICT"]); return false
	elseif obj.path == "DynClockVita.suprx" and (tai.find("KERNEL","cpu_tweaks.skprx") or tai.find("main","uclockvita.suprx") or tai.find("main","vsh.suprx") or tai.find("ALL","vsh.suprx") or tai.find("main","psvshellplus.suprx")) then os.message(LANGUAGE["INSTALLP_WARNING_DYNCLOCK_CONFLICT"]); return false
	elseif obj.path == "uclockvita.suprx" and (tai.find("KERNEL","cpu_tweaks.skprx") or tai.find("main","DynClockVita.suprx") or tai.find("main","vsh.suprx") or tai.find("ALL","vsh.suprx") or tai.find("main","psvshellplus.suprx")) then os.message(LANGUAGE["INSTALLP_WARNING_UCLOCK_CONFLICT"]); return false
	elseif obj.path == "vitamemio_kernel.skprx" and (tai.find("KERNEL","storageturbo_kernel.skprx") or tai.find("main","storageturbo.suprx")) then os.message(LANGUAGE["INSTALLP_WARNING_VITAMEMIO_TURBOSTORAGE"]); return false
	elseif obj.path == "storageturbo_kernel.skprx" and tai.find("KERNEL","vitamemio_kernel.skprx") then os.message(LANGUAGE["INSTALLP_WARNING_TURBOSTORAGE_MEMIO"]); return false
	elseif obj.path == "vitc.skprx" and (tai.find("KERNEL","vitastream.skprx") or tai.find("KERNEL","vitacam.skprx") or tai.find("KERNEL","udcd_uvc.skprx") or tai.find("KERNEL","udcd_uvc_oled_off.skprx") or tai.find("KERNEL","udcd_uvc_lcd_off.skprx")) then os.message(LANGUAGE["INSTALLP_WARNING_VITC_CONFLICT"]); return false
	elseif obj.path == "ds3ext.skprx" and not tai.find("KERNEL","ds3.skprx") then os.message(LANGUAGE["INSTALLP_WARNING_DS3EXT_DEP"]); return false
	elseif obj.path == "vitaflux.skprx" and not (files.exists("ux0:QuickMenuReborn/") or files.exists("ur0:QuickMenuReborn/")) then os.message(LANGUAGE["INSTALLP_WARNING_VITAFLUX_QMR"]); return false
	elseif obj.path == "vitaflux.skprx" and tai.find("KERNEL","vitabright.skprx") then os.message(LANGUAGE["INSTALLP_WARNING_VITAFLUX_COLOR"]); return false
	elseif obj.path == "vitastream.skprx" and (tai.find("KERNEL","vitacam.skprx") or tai.find("KERNEL","vitc.skprx") or tai.find("KERNEL","udcd_uvc.skprx") or tai.find("KERNEL","udcd_uvc_oled_off.skprx") or tai.find("KERNEL","udcd_uvc_lcd_off.skprx")) then os.message(LANGUAGE["INSTALLP_WARNING_VITASTREAM_CONFLICT"]); return false
	elseif obj.path == "vitacam.skprx" and (tai.find("KERNEL","vitastream.skprx") or tai.find("KERNEL","vitc.skprx") or tai.find("KERNEL","udcd_uvc.skprx") or tai.find("KERNEL","udcd_uvc_oled_off.skprx") or tai.find("KERNEL","udcd_uvc_lcd_off.skprx")) then os.message(LANGUAGE["INSTALLP_WARNING_VITACAM_CONFLICT"]); return false
	elseif obj.hw and hw.model() != obj.hw then os.message(LANGUAGE["INSTALLP_WARNING_VITATV"]); return false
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
			local qm_path = quickmenu_reborn_data_path()
			files.mkdir(qm_path)
			files.copy(path_plugins.."qmr_plugin.rco", qm_path)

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
		if obj.down and install_companion then
			download_install(obj.down,obj.name_vpk)
		end

		if obj.vpk and install_companion then
			__file = files.nopath(obj.vpk)
			os.message(__file.." "..LANGUAGE["INSTALLP_QUESTION_VPK"],0)
			local path2vpk = "ux0:data/AUTOPLUGIN2/vpks/"..__file
			--os.message(obj.vpk)--autoplugin2/raw/master/vpks/...vpk
			local res = http.download(obj.vpk, path2vpk)
			if res and res.headers and res.headers.status_code == 200 and files.exists(path2vpk) then
				game.install("ux0:data/AUTOPLUGIN2/vpks/"..__file,false)
			else
				os.message(LANGUAGE["INSTALLP_NO_VPK"])
			end
		end


		if obj.path == "alienhook.suprx" then
			if game.exists("PCSE00445") then obj.section = "PCSE00445"
			elseif game.exists("PCSB00561") then obj.section = "PCSB00561"
			end
		elseif obj.path == "vitastick.skprx" and install_companion then
			__file = "vitastick.vpk"
			game.install("resources/plugins/vitastick.vpk",false)
		elseif obj.path == "ModalVol.suprx" and install_companion then
			__file = "VolumeControl.vpk"
			game.install("resources/plugins/VolumeControl.vpk",false)
		elseif obj.path == "monaural.skprx" and install_companion then
			__file = "MonauralConfig.vpk"
			game.install("resources/plugins/MonauralConfig.vpk",false)
		elseif obj.path == "pspemu-colour-crunch.skprx" and install_companion then
			__file = "lcd-colour-crunch.vpk"
			game.install("resources/plugins/lcd-colour-crunch.vpk",false)
		elseif obj.path == "vitabright.skprx" and install_companion then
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

		elseif obj.path == "VitaGrafix.suprx" and install_companion then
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
		local plugin_config_path = obj.configpath
		if obj.path == "QuickMenuReborn.suprx" and obj.config then
			plugin_config_path = quickmenu_reborn_data_path()
			files.mkdir(plugin_config_path)
		end
		if obj.config and not plugin_config_path then files.copy(path_plugins..obj.config, path_tai) end
		if obj.config and plugin_config_path then
			if files.ext(obj.config):upper() == "ZIP" then
				files.extract(path_plugins..obj.config,plugin_config_path)
			else
				files.copy(path_plugins..obj.config, plugin_config_path)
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
			local qm_path = quickmenu_reborn_data_path()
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
		return true

	end

end

function autoplugin()

	local tb_cop_all = {}
	update_translations(plugins, tb_cop_all)

	for k = #tb_cop_all,1,-1 do
		if tb_cop_all[k].path == "adrenaline_kernel.skprx" and not files.exists("ux0:app/PSPEMUCFW") then
			table.remove(tb_cop_all,k)
		elseif tb_cop_all[k].REMOVE then
			table.remove(tb_cop_all,k)
		end
	end

	local categories = {"ALL", "FEATURED", "OVERLAY", "SD2VITA", "HENKAKU", "BOOT", "CFW_MUST_HAVE", "DISPLAY", "PERFORMANCE", "CONTROLLERS", "NETWORK", "GAMES", "ADRENALINE", "SYSTEM"}
	local category_index = 1
	local search_query = ""
	local batch_selected = {}
	local batch_count = 0

	local category_labels = {
		ALL = "TUTTI", FEATURED = "SELEZIONE", OVERLAY = "OVERLAY MENU",
		SD2VITA = "STORAGE / SD2VITA", HENKAKU = "HENKAKU / ENSO",
		BOOT = "BOOT", CFW_MUST_HAVE = "CFW ESSENZIALI",
		DISPLAY = "DISPLAY", PERFORMANCE = "PERFORMANCE", CONTROLLERS = "CONTROLLER",
		NETWORK = "RETE / USB", GAMES = "GIOCHI", ADRENALINE = "PSP / ADRENALINE",
		SYSTEM = "SISTEMA"
	}
	local palette = {
		ALL = color.new(50,175,205), FEATURED = color.new(225,175,55),
		OVERLAY = color.new(160,105,230), SD2VITA = color.new(60,140,225),
		HENKAKU = color.new(60,185,135), BOOT = color.new(235,125,55),
		CFW_MUST_HAVE = color.new(215,75,90), DISPLAY = color.new(80,175,195),
		PERFORMANCE = color.new(225,100,75), CONTROLLERS = color.new(80,175,145),
		NETWORK = color.new(65,145,205), GAMES = color.new(205,95,160),
		ADRENALINE = color.new(130,105,210), SYSTEM = color.new(135,145,155)
	}
	local featured_paths = {
		["0syscall6.skprx"] = true, ["nonpdrm.skprx"] = true, ["repatch.skprx"] = true,
		["yamt.suprx"] = true, ["quickmenuplus.suprx"] = true, ["quickmenureborn.suprx"] = true,
		["nopowerlimits.skprx"] = true, ["vitabright.skprx"] = true, ["cpu_tweaks.skprx"] = true
	}
	local core_paths = {
		["0syscall6.skprx"] = true, ["nonpdrm.skprx"] = true, ["nonpdrm_un.skprx"] = true,
		["repatch.skprx"] = true, ["repatch_ex.skprx"] = true, ["ref00d.skprx"] = true
	}

	local function add_unique(list,value)
		for i=1,#list do if list[i] == value then return end end
		list[#list+1] = value
	end

	local function plugin_categories(obj)
		local s = string.lower((obj.name or "").." "..(obj.path or "").." "..(obj.path2 or "").." "..(obj.path3 or "").." "..(obj.qm or "").." "..(obj.qm2 or ""))
		local list = {}
		local function has(words)
			for i=1,#words do if s:find(words[i],1,true) then return true end end
			return false
		end
		local path = string.lower(obj.path or "")
		if featured_paths[path] then add_unique(list,"FEATURED") end
		if has({"coldboot","autoboot","auto boot","bootsound","boot_sound","boot sound","boot_splash","boot splash","bootlogo","boot logo","bootsequence","boot sequence","bootmenu"}) then
			add_unique(list,"BOOT")
		end
		if has({"quickmenu","quick menu","quicklauncher","quick_menu","vitaqm","vitashade","vitaflux","revita","psvshell","vitacheat","vitagrafix","vitamemio","memio_hud","vsh menu","vshmenu","quick settings","psp2xmb","startscreenmusic","start screen music"}) then
			add_unique(list,"OVERLAY")
		end
		if has({"yamt","storagemgr","gamesd","usbmc","memio","storageturbo","storage turbo","vmass","sd2vita","vitastorage"}) then add_unique(list,"SD2VITA") end
		if has({"henkaku","enso","ensō","taihen","0syscall6","itls","nonpdrm","ref00d","repatch"}) then add_unique(list,"HENKAKU") end
		if core_paths[path] then add_unique(list,"CFW_MUST_HAVE") end
		if has({"vitacheat","vitagrafix","gr544p","project diva","ratchet","title id","game patch","unitytweaks","unity tweaks"}) then add_unique(list,"GAMES") end
		if has({"adrenaline","pspemu"}) then add_unique(list,"ADRENALINE") end
		if has({"bluetooth","ds3vita","ds4vita","ds34vita","repad","dualshock","dualsense","viimote","vitastick","controller"}) then add_unique(list,"CONTROLLERS") end
		if has({"udcd","vitastream","vitacam","vita cam","vitadock","usb","ftp","wifi","wi-fi","network","mqtt","connect everywhere","connecteverywhere","vitacompanion"}) then add_unique(list,"NETWORK") end
		if has({"vitabright","vitasaver","staybright","noled","screen","display","colour","color","brightness","bilinear","nearest"}) then add_unique(list,"DISPLAY") end
		if has({"cpu","clock","power","lolita","psvshell","vitacontrol","affinity","tweaks","performance"}) then add_unique(list,"PERFORMANCE") end
		if #list == 0 then add_unique(list,"SYSTEM") end
		return list
	end

	local function plugin_author(obj)
		if obj.author and obj.author != "" then return obj.author end
		local _,author = (obj.name or ""):match("^(.-)%s+by%s+(.+)$")
		return author or "autore non indicato"
	end

	local function plugin_title(obj)
		local title = (obj.name or obj.path or "Plugin"):match("^(.-)%s+by%s+.+$")
		return title or (obj.name or obj.path or "Plugin")
	end

	local function plugin_primary_category(obj)
		for i=1,#(obj.categories or {}) do
			if obj.categories[i] != "FEATURED" then return obj.categories[i] end
		end
		return (obj.categories and obj.categories[1]) or "SYSTEM"
	end

	local function component_installed(section,path,copy_only)
		if not path then return false end
		if copy_only then return files.exists(path_tai..path) end
		section = section or "ALL"
		local idx = tai.find(section,path)
		if idx != nil and tai.gameid[section] and tai.gameid[section].prx[idx] then
			return files.exists(tai.gameid[section].prx[idx].path)
		end
		return false
	end

	local function plugin_installed_state(obj)
		local checks = {}
		local function check(section,path,copy_only)
			if path then checks[#checks+1] = component_installed(section,path,copy_only) end
		end
		local qmr_addon = obj.path == "QuickMenuReborn.suprx" and obj.config != nil
		if not qmr_addon then check(obj.section,obj.path) end
		if obj.path2_copy_only then check(nil,obj.path2,true) else check(obj.section2,obj.path2) end
		if obj.path3 then check(obj.section3,obj.path3) end
		if obj.qm then checks[#checks+1] = files.exists(quickmenu_reborn_data_path()..obj.qm) end
		if obj.path == "cpu_tweaks.skprx" and obj.config then checks[#checks+1] = files.exists(path_tai..obj.config) end
		if obj.path == "psp2xmb.suprx" and obj.config and obj.configpath then checks[#checks+1] = files.exists("ur0:data/psp2xmb/psp2xmb.rco") end
		if qmr_addon and obj.configpath and obj.config then checks[#checks+1] = files.exists(quickmenu_reborn_data_path()..obj.config) end
		if #checks == 0 then return "NON VERIFICATO",color.gray end
		local present = 0
		for i=1,#checks do if checks[i] then present += 1 end end
		if present == #checks then return "INSTALLATO",color.new(65,190,115) end
		if present > 0 then return "PARZIALE",color.new(230,165,65) end
		return "NON INSTALLATO",color.new(190,190,190)
	end

	local function category_color(category)
		return palette[category] or palette.SYSTEM
	end

	local function category_index_of(category)
		for i=1,#categories do if categories[i] == category then return i end end
		return #categories
	end

	local function component_label(path,fallback)
		if not path then return fallback or "" end
		if path == "VitaShadeAudio.suprx" then return "AUDIO" end
		if path == "vitamemio_hud.skprx" then return "HUD" end
		if path == "vitamemio.suprx" then return "SETTINGS" end
		local name = files.nopath(path):gsub("%.[%w]+$",""):gsub("_"," ")
		return string.upper(name)
	end

	local function draw_puzzle_icon(obj,x,y,category)
		local tint = category_color(category)
		local bg = color.new(12,19,30)
		local variant = (category_index_of(category)-1)%4
		draw.fillrect(x+3,y+3,24,24,tint)
		if variant == 0 then
			draw.fillrect(x+11,y-2,9,6,tint)
			draw.fillrect(x+11,y+3,9,2,bg)
			draw.fillrect(x+25,y+11,5,8,tint)
		elseif variant == 1 then
			draw.fillrect(x+25,y+10,6,9,tint)
			draw.fillrect(x+25,y+11,2,7,bg)
			draw.fillrect(x+9,y+25,9,5,tint)
		elseif variant == 2 then
			draw.fillrect(x+10,y+25,9,6,tint)
			draw.fillrect(x+11,y+25,7,2,bg)
			draw.fillrect(x-1,y+10,6,9,tint)
		else
			draw.fillrect(x-1,y+10,6,9,tint)
			draw.fillrect(x+3,y+11,2,7,bg)
			draw.fillrect(x+10,y-1,9,6,tint)
		end
		draw.rect(x+3,y+3,24,24,tint)
		if obj.store_icon then
			obj.store_icon:resize(18,18)
			obj.store_icon:blit(x+6,y+6)
		else
			local title = plugin_title(obj)
			local first,second = title:match("^(%S+)%s+(%S+)")
			local glyph = string.upper(first and (first:sub(1,1)..second:sub(1,1)) or title:sub(1,2))
			screen.print(x+15,y+9,glyph,0.67,color.white,0x0,__ACENTER)
		end
	end

	for i=1,#tb_cop_all do
		local obj = tb_cop_all[i]
		obj.categories = plugin_categories(obj)
		obj.category = plugin_primary_category(obj)
		if obj.id then
			local icon_path = "imgs/plugins/"..obj.id
			if not files.exists(icon_path) then icon_path = "imgs/"..obj.id end
			if not files.exists(icon_path) then icon_path = "screenshots/"..obj.id end
			if not files.exists(icon_path) then icon_path = "../screenshots/"..obj.id end
			if not files.exists(icon_path) then icon_path = "ux0:data/AUTOPLUGIN2/screenshots/"..obj.id end
			if files.exists(icon_path) then obj.store_icon = image.load(icon_path) end
		end
	end

	local function rebuild_list()
		local filtered = {}
		local q = string.lower(search_query or "")
		local selected_category = categories[category_index]
		for i=1,#tb_cop_all do
			local obj = tb_cop_all[i]
			local category_match = selected_category == "ALL"
			if not category_match then
				for c=1,#(obj.categories or {}) do
					if obj.categories[c] == selected_category then category_match = true break end
				end
			end
			local searchable = string.lower((obj.name or "").." "..(obj.path or "").." "..(obj.path2 or "").." "..(obj.path3 or "").." "..(obj.desc or "").." "..(obj.v or "").." "..(obj.section or "").." "..plugin_author(obj))
			local search_match = q == "" or searchable:find(q,1,true)
			if category_match and search_match then filtered[#filtered+1] = obj end
		end
		return filtered
	end

	local list = rebuild_list()
	local limit = 4
	local scr = newScroll(list,limit)
	local row_y = 87
	local row_height = 78

	local function selection_key(obj)
		return tostring(obj.path or "").."|"..tostring(obj.section or "").."|"..
			tostring(obj.path2 or "").."|"..tostring(obj.section2 or "").."|"..
			tostring(obj.path3 or "").."|"..tostring(obj.section3 or "").."|"..tostring(obj.qm or "").."|"..tostring(obj.qm2 or "").."|"..
			tostring(obj.configpath or "").."|"..tostring(obj.config or "").."|"..tostring(obj.name or "")
	end

	local function count_selected()
		local n = 0
		for _ in pairs(batch_selected) do n += 1 end
		batch_count = n
	end

	local function draw_component_status(x,y,label,installed,partial)
		local tint = installed and color.new(70,190,125) or (partial and color.new(230,165,65) or color.new(115,125,140))
		draw.rect(x,y+1,12,12,tint)
		if installed then draw.fillrect(x+3,y+4,6,6,tint)
		elseif partial then draw.fillrect(x+3,y+4,3,6,tint) end
		local status_text = installed and "INSTALLATO" or (partial and "PARZIALE" or "NON INSTALLATO")
		screen.print(x+18,y,label.." · "..status_text,0.70,tint,0x0,__ALEFT,190)
	end

	local function draw_action_overlay()
		local accept_button = buttons.assign() == 0 and "O" or "X"
		local cancel_button = buttons.assign() == 0 and "X" or "O"
		local w,h = 610,258
		local x,y = 175,143
		while true do
			buttons.read()
			if back2 then back2:blit(0,0) end
			if snow then stars.render() end
			wave:blit(0.7,50)
			draw.fillrect(x,y,w,h,color.black:a(225))
			draw.rect(x,y,w,h,color.white)
			draw.fillrect(x,y,w,44,color.shine:a(100))
			screen.print(480,y+12,"AZIONI MULTIPLE",1.08,color.white,color.blue,__ACENTER)
			screen.print(480,y+69,"PLUGIN SELEZIONATI: "..batch_count,0.93,color.yellow,0x0,__ACENTER)
			screen.print(480,y+117,accept_button.."  INSTALLA / REINSTALLA TUTTI",0.86,color.white,0x0,__ACENTER)
			screen.print(480,y+158,"□  DISINSTALLA TUTTI",0.86,color.white,0x0,__ACENTER)
			screen.print(480,y+207,cancel_button.."  ANNULLA",0.82,color.gray,0x0,__ACENTER)
			screen.flip()
			if buttons.accept then return "install" end
			if buttons.square then return "uninstall" end
			if buttons.cancel then return nil end
			vol_mp3()
		end
	end

	local function selected_batch()
		local batch = {}
		for i=1,#tb_cop_all do
			if batch_selected[selection_key(tb_cop_all[i])] then batch[#batch+1] = tb_cop_all[i] end
		end
		return batch
	end

	local function execute_batch(action)
		local batch = selected_batch()
		if #batch == 0 then return end
		if action == "install" then
			if os.dialog("Installare o reinstallare "..#batch.." plugin selezionati?","Vita Plugin Hub",__DIALOG_MODE_OK_CANCEL) != true then return end
			for i=1,#batch do
				if back2 then back2:blit(0,0) end
				draw.fillrect(0,470,960,48,color.black:a(160))
				screen.print(480,480,"INSTALLAZIONE "..i.." / "..#batch,0.92,color.white,color.blue,__ACENTER)
				screen.flip()
				if plugin_execute_install then
					if not plugin_execute_install(batch[i]) then
						os.message("Operazione interrotta: i plugin successivi non verranno installati.")
						break
					end
				else
					plugin_info(batch[i])
				end
			end
		elseif action == "uninstall" then
			if os.dialog("Rimuovere dalla configurazione taiHEN "..#batch.." plugin selezionati? I file e i dati utente non verranno cancellati.","Vita Plugin Hub",__DIALOG_MODE_OK_CANCEL) != true then return end
			local removed = 0
			local pending = {}
			local last_reason = nil
			for i=1,#batch do pending[i] = true end
			for pass=1,2 do
				for i=1,#batch do
					if pending[i] and plugin_uninstall_record then
						local ok,reason = plugin_uninstall_record(batch[i])
						if ok then pending[i] = false; removed += 1
						elseif reason then last_reason = reason end
					end
				end
			end
			local unresolved = 0
			for i=1,#batch do if pending[i] then unresolved += 1 end end
			local result_text = "Voci taiHEN rimosse: "..removed.." / "..#batch
			if unresolved > 0 then result_text = result_text.."\nNon rimosse: "..unresolved end
			if last_reason then result_text = result_text.."\n"..last_reason end
			os.message(result_text)
		end
		batch_selected = {}
		count_selected()
		list = rebuild_list()
		scr = newScroll(list,limit)
	end

	local function reset_scroll()
		list = rebuild_list()
		scr = newScroll(list,limit)
		scr.ini,scr.sel = 1,1
	end

	local function change_category(delta)
		category_index += delta
		if category_index < 1 then category_index = #categories end
		if category_index > #categories then category_index = 1 end
		reset_scroll()
	end

	buttons.interval(10,6)
	local start_was_down = false

	while true do
		buttons.read()
		if change or ReloadConfig then buttons.homepopup(0) else buttons.homepopup(1) end
		if back2 then back2:blit(0,0) end
		if snow then stars.render() end
		wave:blit(0.7,50)

		draw.fillrect(0,0,960,34,color.shine:a(22))
		screen.print(14,6,"VITA PLUGIN HUB",1.20,color.white,color.blue,__ALEFT)
		screen.print(945,7,#list.." PLUGIN  ·  SELEZIONATI "..batch_count,0.78,color.white,color.blue,__ARIGHT)
		if search_query != "" then screen.print(14,22,"RICERCA: "..search_query,0.67,color.yellow,0x0,__ALEFT,700) end

		for i=1,#categories do
			local tab_row = i <= 7 and 0 or 1
			local tab_col = (i-1)%7
			local tx = 8 + tab_col*136
			local ty = 35 + tab_row*23
			local tw,th = 132,20
			local key = categories[i]
			local tint = category_color(key)
			if i == category_index then
				draw.fillrect(tx,ty,tw,th,tint:a(205))
				draw.rect(tx,ty,tw,th,color.white)
			else
				draw.fillrect(tx,ty,tw,th,tint:a(72))
				draw.rect(tx,ty,tw,th,tint:a(125))
			end
			screen.print(tx+tw/2,ty+3,category_labels[key] or key,0.76,color.white,0x0,__ACENTER,tw-8)
		end

		for i=scr.ini,scr.lim do
			local obj = list[i]
			if obj then
				local y = row_y + (i-scr.ini)*row_height
				local status = plugin_installed_state(obj)
				local author = plugin_author(obj)
				local primary_category = plugin_primary_category(obj)
				local category_text = category_labels[primary_category] or primary_category
				local selected = batch_selected[selection_key(obj)] == true
				local companion = plugin_companion_details and plugin_companion_details(obj) or nil

				if i == scr.sel then
					draw.offsetgradrect(8,y-2,944,73,color.shine:a(82),color.shine:a(38),0x0,color.shine:a(12),16)
					draw.rect(8,y-2,944,73,color.shine:a(145))
				else
					draw.fillrect(8,y-2,944,73,color.black:a(95))
					draw.rect(8,y-2,944,73,color.shine:a(48))
				end
				if selected then draw.rect(8,y-2,944,73,color.new(65,200,135)) end

				screen.print(17,y+10,string.format("%03d",i),0.73,color.gray,0x0,__ALEFT)
				draw_puzzle_icon(obj,57,y+19,primary_category)
				screen.print(103,y+3,plugin_title(obj),1.18,color.white,color.blue,__ALEFT,540)
				screen.print(655,y+8,obj.v or "VERSIONE N/D",0.74,color.gray,0x0,__ALEFT,86)
				draw_component_status(750,y+7,"PLUGIN",status == "INSTALLATO",status == "PARZIALE")

				draw.fillrect(104,y+34,8,8,category_color(primary_category))
				screen.print(119,y+30,category_text.."  ·  "..author,0.80,color.new(190,198,210),0x0,__ALEFT,600)
				if obj.path2 then
					local second_ok = component_installed(obj.section2,obj.path2,obj.path2_copy_only)
					draw_component_status(735,y+32,component_label(obj.path2,"COMPONENTE 2"),second_ok,false)
				elseif obj.path == "cpu_tweaks.skprx" and obj.config then
					draw_component_status(735,y+32,"INI / CONFIG",files.exists(path_tai..obj.config),false)
				elseif obj.path == "psp2xmb.suprx" and obj.config and obj.configpath then
					draw_component_status(735,y+32,"XMB DATA",files.exists("ur0:data/psp2xmb/psp2xmb.rco"),false)
				elseif companion then
					draw.rect(735,y+33,12,12,color.new(220,175,75))
					screen.print(753,y+31,"APP · "..(companion.name or "COMPLEMENTARE"),0.64,color.new(220,175,75),0x0,__ALEFT,190)
				elseif plugin_has_guide and plugin_has_guide(obj) then
					screen.print(920,y+32,"GUIDA △",0.68,color.new(120,190,235),0x0,__ARIGHT)
				end

				draw.fillrect(104,y+56,8,7,category_color(primary_category))
				draw.rect(104,y+56,8,7,color.new(225,230,238))
				screen.print(104,y+52,obj.desc or "Nessuna descrizione disponibile.",0.82,color.new(205,211,220),0x0,__ALEFT,((obj.path3 or obj.qm) and 600 or 820))
				if obj.path3 then
					local third_ok = component_installed(obj.section3,obj.path3,false)
					draw_component_status(735,y+53,component_label(obj.path3,"COMPONENTE 3"),third_ok,false)
				elseif obj.qm then
					draw_component_status(735,y+53,"QUICKMENU",files.exists(quickmenu_reborn_data_path()..obj.qm),false)
				end
			end
		end

		local ybar,hbar = row_y-1,(limit*row_height)-8
		if scr.maxim >= limit then
			draw.fillrect(950,ybar,4,hbar,color.shine:a(75))
			local pos_height = math.max(hbar/scr.maxim,limit)
			draw.fillrect(950,ybar+((hbar-pos_height)/(scr.maxim-1))*(scr.sel-1),4,pos_height,color.new(0,220,110))
		end

		draw.fillrect(0,407,960,137,color.black:a(172))
		if list[scr.sel] then
			local target = list[scr.sel]
			local path_text = tostring(target.section or "ALL")..":"..tostring(target.path or "")
			if target.path2 then path_text = path_text.."  +  "..tostring(target.section2 or (target.path2_copy_only and "COPIA" or "ALL"))..":"..target.path2 end
			if target.path3 then path_text = path_text.."  +  "..tostring(target.section3 or "ALL")..":"..target.path3 end
			screen.print(14,416,path_text,0.67,color.gray,0x0,__ALEFT,920)
		end
		screen.print(14,439,"□: SELEZIONA  ·  START: AZIONI MULTIPLE  ·  "..(buttons.assign() == 0 and "O" or "X")..": SCHEDA",0.80,color.white,color.blue,__ALEFT)
		screen.print(14,463,"L / R: CATEGORIE  ·  SELECT: CERCA  ·  △: GUIDA  ·  "..(buttons.assign() == 0 and "X" or "O")..": INDIETRO",0.76,color.new(185,192,205),0x0,__ALEFT)
		screen.print(14,493,"START apre INSTALLA / REINSTALLA oppure DISINSTALLA per tutti i selezionati.",0.76,color.new(145,160,180),0x0,__ALEFT)
		screen.flip()

		if buttons.cancel then os.delay(100); return end
		vol_mp3()

		if buttons.released.select then
			local query = osk.init(LANGUAGE["SEARCH_PLUGIN_OSK_TITLE"] or "Search plugins",search_query)
			if query != nil then search_query = query end
			reset_scroll()
		end
		if buttons.released.l then change_category(-1) end
		if buttons.released.r then change_category(1) end

		if buttons.released.square and scr.maxim > 0 and list[scr.sel] then
			local key = selection_key(list[scr.sel])
			if batch_selected[key] then batch_selected[key] = nil else batch_selected[key] = true end
			count_selected()
		end

		local start_pressed = (buttons.start and not start_was_down) or buttons.released.start
		start_was_down = buttons.start == true
		if start_pressed then
			if batch_count > 0 then
				local action = draw_action_overlay()
				if action then execute_batch(action) end
			else
				os.message("Nessun plugin selezionato.\n\nUsa □ sulla scheda di un plugin, poi premi START per aprire le azioni multiple.")
			end
		end

		if buttons.released.triangle and scr.maxim > 0 and list[scr.sel] and plugin_has_guide and plugin_has_guide(list[scr.sel]) then
			plugin_open_guide(list[scr.sel])
		end
		if buttons.up or buttons.analogly < -60 then if scr:up() then end end
		if buttons.down or buttons.analogly > 60 then if scr:down() then end end
		if buttons.accept and scr.maxim > 0 and list[scr.sel] then
			if back2 then back2:blit(0,0) end
			message_wait()
			os.delay(120)
			plugin_info(list[scr.sel])
		end
	end
end
