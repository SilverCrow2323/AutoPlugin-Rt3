--[[ 
	Autoinstall plugin

	Licensed by Creative Commons Attribution-ShareAlike 4.0
	http://creativecommons.org/licenses/by-sa/4.0/
	
	Dev: TheHeroeGAC
	Designed By Gdljjrod & DevDavisNunez.
	Collaborators: BaltazaR4 & Wzjk.
]]


-- Clean GitHub Markdown before displaying README in ONElua os.dialog.
-- Display-only transformation: obj.readme retains the original text.
local function clean_markdown(text)
    if type(text) ~= "string" then return "" end
    text = text:gsub("\r\n", "\n"):gsub("\r", "\n")
    local lines = {}
    local in_fence = false
    for line in (text .. "\n"):gmatch("(.-)\n") do
        if line:match("^%s*```") or line:match("^%s*~~~") then
            in_fence = not in_fence
        elseif not in_fence then
            line = line:gsub("!%[([^%]]*)%]%([^)]*%)", "[%1]")
            line = line:gsub("%[([^%]]+)%]%([^)]*%)", "%1")
            line = line:gsub("^%s*#+%s*", "")
            line = line:gsub("^%s*>%s?", "")
            line = line:gsub("^%s*[%*%-%+]%s+", "- ")
            line = line:gsub("%*%*(.-)%*%*", "%1")
            line = line:gsub("__(.-)__", "%1")
            line = line:gsub("%*(.-)%*", "%1")
            line = line:gsub("`([^`]+)`", "%1")
            line = line:gsub("<[^>]+>", "")
            lines[#lines + 1] = line
        end
    end
    return table.concat(lines, "\n")
end

-- Companion metadata: only entries with a real VPK/download step are
-- treated as optional companion applications.
function plugin_companion_details(obj)
	if not obj then return nil end
	if obj.companion_name then
		return { name = obj.companion_name, description = obj.companion_desc or "Applicazione complementare opzionale associata al plugin." }
	end

	local path = string.lower(obj.path or "")
	local known = {
		["vitastick.skprx"] = { name = "VitaStick VPK", description = "Applicazione di configurazione distribuita insieme al driver VitaStick." },
		["modalvol.suprx"] = { name = "VolumeControl", description = "Pannello aggiuntivo per configurare il controllo del volume." },
		["monaural.skprx"] = { name = "MonauralConfig", description = "Applicazione di configurazione per il plugin Monaural." },
		["pspemu-colour-crunch.skprx"] = { name = "LCD Colour Crunch Config", description = "Utility aggiuntiva per configurare il profilo colore del plugin." },
		["vitabright.skprx"] = { name = "VitaBright LUT Editor", description = "Editor esterno per creare e gestire le LUT usate da VitaBright." },
		["vitagrafix.suprx"] = { name = "VitaGrafix Configurator", description = "Applicazione per gestire le impostazioni e i profili di VitaGrafix." },
		["sharpscale.skprx"] = { name = "SharpScale Configurator", description = "Applicazione VPK opzionale per configurare i parametri di SharpScale." },
		["bettertrackplug.skprx"] = { name = "BetterTrackPlug VPK", description = "Pacchetto VPK aggiuntivo associato a BetterTrackPlug." },
		["vitapad.skprx"] = { name = "VitaPad companion app", description = "Applicazione VPK opzionale distribuita insieme al driver VitaPad." },
		["hidkeyboard.skprx"] = { name = "VitaKeyboard companion app", description = "Applicazione VPK opzionale distribuita insieme al driver VitaKeyboard." }
	}
	if known[path] then return known[path] end

	if obj.name_vpk then
		local name = tostring(obj.name_vpk):gsub("%.vpk$","")
		return { name = name, description = "Applicazione VPK opzionale distribuita insieme al plugin. Puoi installarla separatamente scegliendo l'opzione dedicata." }
	end
	if obj.vpk then
		local name = tostring(obj.vpk):match("([^/]+)$") or "VPK complementare"
		name = name:gsub("%.vpk$","")
		return { name = name, description = "Pacchetto VPK opzionale associato al plugin, normalmente usato per configurarlo o gestirne le funzioni." }
	end
	return nil
end

local function plugin_guide_file(obj)
	local key = string.lower(tostring(obj.path or obj.id or "plugin"))
	key = key:gsub("%.[^%.]+$",""):gsub("[^%w_%-]","_")
	return "resources/plugin_guides/"..key..".lua"
end

function plugin_load_guide(obj)
	local path = plugin_guide_file(obj)
	if not files.exists(path) then return nil end
	local loader,err = loadfile(path)
	if not loader then return nil end
	local ok,guide = pcall(loader)
	if ok and type(guide) == "table" then
		guide.__file = path
		return guide
	end
	return nil
end

function plugin_guide_available(obj)
	return plugin_load_guide(obj) != nil
end

local function plugin_wrap_lines(text_value, max_width, scale)
	local result = {}
	local source_text = tostring(text_value or ""):gsub("\r\n","\n"):gsub("\r","\n")
	for paragraph in (source_text.."\n"):gmatch("(.-)\n") do
		if paragraph == "" then
			result[#result+1] = ""
		else
			local line = ""
			for word in paragraph:gmatch("%S+") do
				local candidate = line == "" and word or (line.." "..word)
				if line != "" and screen.textwidth(candidate,scale) > max_width then
					result[#result+1] = line
					line = word
				else
					line = candidate
				end
			end
			if line != "" then result[#result+1] = line end
		end
	end
	return result
end

function plugin_show_guide(obj)
	local guide = plugin_load_guide(obj)
	if not guide then return end

	local items = {}
	local function add_text(text_value,kind)
		local lines = plugin_wrap_lines(text_value,820,0.78)
		for i=1,#lines do
			items[#items+1] = { kind = kind or "text", text = lines[i], height = 21 }
		end
	end
	if guide.subtitle then add_text(guide.subtitle,"subtitle") end
	for i=1,#(guide.sections or {}) do
		local section = guide.sections[i]
		if section.heading then items[#items+1] = { kind = "heading", text = section.heading, height = 28 } end
		if section.text then add_text(section.text,"text") end
		if section.table then
			items[#items+1] = { kind = "table_header", columns = section.table.columns or {}, height = 28 }
			for r=1,#(section.table.rows or {}) do
				items[#items+1] = { kind = "table_row", columns = section.table.rows[r], height = 26 }
			end
		end
		if section.chart then
			items[#items+1] = { kind = "chart", chart = section.chart, height = 170 }
		end
		if section.image then
			local image_path = section.image
			if image_path:sub(1,10) != "resources/" then image_path = "resources/plugin_guides/"..image_path end
			local guide_img = nil
			if files.exists(image_path) then guide_img = image.load(image_path) end
			if guide_img then
				guide_img:resize(360,190)
				items[#items+1] = { kind = "image", img = guide_img, caption = section.caption or "", height = 220 }
			elseif section.caption then
				add_text(section.caption,"text")
			end
		end
	end
	if #items == 0 then add_text("Questa guida non contiene ancora sezioni.","text") end

	local panel_x,panel_y,panel_w,panel_h = 28,48,904,448
	local viewport_y = panel_y+62
	local viewport_h = panel_h-94
	local scroll_y = 0
	local total_h = 0
	for i=1,#items do total_h += items[i].height end
	local max_scroll = math.max(0,total_h-viewport_h)

	for step=1,12 do
		buttons.read()
		if back2 then back2:blit(0,0) end
		if snow then stars.render() end
		wave:blit(0.7,50)
		local w = math.floor(panel_w*step/12)
		local h = math.floor(panel_h*step/12)
		draw.fillrect(480-w/2,272-h/2,w,h,color.black:a(225))
		draw.rect(480-w/2,272-h/2,w,h,color.white)
		screen.flip()
		os.delay(10)
	end

	buttons.interval(10,6)
	while true do
		buttons.read()
		if back2 then back2:blit(0,0) end
		if snow then stars.render() end
		wave:blit(0.7,50)
		draw.fillrect(panel_x,panel_y,panel_w,panel_h,color.black:a(225))
		draw.rect(panel_x,panel_y,panel_w,panel_h,color.white)
		draw.fillrect(panel_x,panel_y,panel_w,48,color.shine:a(100))
		screen.print(panel_x+18,panel_y+14,"[Guide] "..(guide.title or obj.name or plugin_title or "Plugin"),1.0,color.white,color.blue,__ALEFT)
		screen.print(panel_x+panel_w-18,panel_y+16,(buttons.assign() == 0 and "X" or "O").."  CHIUDI",0.7,color.white,color.blue,__ARIGHT)
		draw.rect(panel_x+10,viewport_y-7,panel_w-20,viewport_h+14,color.gray)
		local y = viewport_y-scroll_y
		for i=1,#items do
			local item = items[i]
			if y+item.height >= viewport_y and y <= viewport_y+viewport_h then
				if item.kind == "heading" then
					screen.print(panel_x+22,y+4,item.text,0.88,color.yellow,0x0,__ALEFT,850)
					draw.fillrect(panel_x+20,y+25,panel_w-40,1,color.gray:a(100))
				elseif item.kind == "subtitle" then
					screen.print(panel_x+22,y+4,item.text,0.82,color.green,0x0,__ALEFT,850)
				elseif item.kind == "table_header" or item.kind == "table_row" then
					local cols = item.columns or {}
					local n = math.max(1,#cols)
					local cell_w = (panel_w-48)/n
					if item.kind == "table_header" then draw.fillrect(panel_x+16,y,panel_w-32,item.height,color.shine:a(90))
					else draw.fillrect(panel_x+16,y,panel_w-32,item.height,color.black:a(120)) end
					for c=1,#cols do
						screen.print(panel_x+24+(c-1)*cell_w,y+5,tostring(cols[c]),0.68,item.kind == "table_header" and color.yellow or color.white,0x0,__ALEFT,cell_w-12)
					end
				elseif item.kind == "chart" then
					local chart = item.chart or {}
					local values = chart.values or {}
					if chart.title then screen.print(panel_x+22,y+3,chart.title,0.76,color.yellow,0x0,__ALEFT,850) end
					local max_value = 1
					for j=1,#values do
						local v = tonumber(values[j].value) or 0
						if v > max_value then max_value = v end
					end
					local base_y = y+137
					local chart_x = panel_x+28
					local chart_w = panel_w-64
					draw.fillrect(chart_x,base_y,chart_w,2,color.gray:a(180))
					local slot_w = chart_w/math.max(1,#values)
					for j=1,#values do
						local bar_h = math.floor((tonumber(values[j].value) or 0)/max_value*92)
						local bar_x = chart_x+(j-1)*slot_w+8
						local bar_width = math.max(8,slot_w-16)
						draw.fillrect(bar_x,base_y-bar_h,bar_width,bar_h,color.new(65,145,215))
						screen.print(bar_x+bar_width/2,base_y-bar_h-17,tostring(values[j].value or ""),0.56,color.white,0x0,__ACENTER)
						screen.print(bar_x+bar_width/2,base_y+5,tostring(values[j].label or ""),0.54,color.gray,0x0,__ACENTER,slot_w-4)
					end
				elseif item.kind == "image" then
					item.img:blit(panel_x+22,y)
					if item.caption != "" then screen.print(panel_x+410,y+8,item.caption,0.7,color.white,0x0,__ALEFT,440) end
				else
					screen.print(panel_x+22,y+3,item.text or "",0.78,color.white,0x0,__ALEFT,850)
				end
			end
			y += item.height
		end
		draw.fillrect(panel_x+10,panel_y+panel_h-25,panel_w-20,1,color.gray:a(100))
		screen.print(panel_x+20,panel_y+panel_h-18,"STICK / SU / GIÙ: SCORRI",0.62,color.gray,0x0,__ALEFT)
		screen.print(panel_x+panel_w-20,panel_y+panel_h-18,math.floor(scroll_y).."/"..math.floor(max_scroll),0.62,color.gray,0x0,__ARIGHT)
		screen.flip()

		if buttons.cancel then return end
		if buttons.up or buttons.analogly < -60 then scroll_y = math.max(0,scroll_y-28) end
		if buttons.down or buttons.analogly > 60 then scroll_y = math.min(max_scroll,scroll_y+28) end
		if buttons.analogly < -60 then scroll_y = math.max(0,scroll_y-16)
		elseif buttons.analogly > 60 then scroll_y = math.min(max_scroll,scroll_y+16) end
		vol_mp3()
	end
end

local function plugin_install_status(obj)
	local total,installed = 0,0
	local function check(section,path)
		if not path then return end
		total += 1
		section = section or "ALL"
		local idx = tai.find(section,path)
		if idx != nil and tai.gameid[section] and tai.gameid[section].prx[idx]
			and files.exists(tai.gameid[section].prx[idx].path) then
			installed += 1
		end
	end
	check(obj.section,obj.path)
	check(obj.section2,obj.path2)
	if obj.path3 then check(obj.section3,obj.path3) end
	return installed,total
end

function plugin_execute_install(obj)
	if not obj then return false end
	local confirm_button = buttons.assign() == 0 and "O" or "X"
	local cancel_button = buttons.assign() == 0 and "X" or "O"
	local companion = plugin_companion_details(obj)
	local include_companion = false
	if companion then
		local w,h = 650,286
		local x,y = 155,129
		for step=1,12 do
			buttons.read()
			if back2 then back2:blit(0,0) end
			if snow then stars.render() end
			wave:blit(0.7,50)
			local ww,hh = math.floor(w*step/12),math.floor(h*step/12)
			draw.fillrect(480-ww/2,272-hh/2,ww,hh,color.black:a(225))
			draw.rect(480-ww/2,272-hh/2,ww,hh,color.white)
			screen.flip()
			os.delay(10)
		end
		buttons.interval(10,6)
		while true do
			buttons.read()
			if back2 then back2:blit(0,0) end
			if snow then stars.render() end
			wave:blit(0.7,50)
			draw.fillrect(x,y,w,h,color.black:a(225))
			draw.rect(x,y,w,h,color.white)
			draw.fillrect(x,y,w,45,color.shine:a(100))
			screen.print(480,y+13,"APP COMPLEMENTARE DISPONIBILE",0.95,color.white,color.blue,__ACENTER)
			screen.print(x+28,y+75,companion.name,0.92,color.yellow,0x0,__ALEFT,595)
			local desc_lines = plugin_wrap_lines(companion.description,580,0.75)
			for i=1,math.min(#desc_lines,3) do screen.print(x+28,y+108+(i-1)*20,desc_lines[i],0.75,color.white,0x0,__ALEFT,595) end
			draw.fillrect(x+20,y+190,w-40,1,color.gray:a(100))
			screen.print(x+28,y+207,confirm_button.."  INSTALLA PLUGIN + APP",0.78,color.white,0x0,__ALEFT)
			screen.print(x+28,y+232,"△  SOLO PLUGIN",0.78,color.white,0x0,__ALEFT)
			screen.print(x+w-28,y+232,cancel_button.."  ANNULLA",0.78,color.gray,0x0,__ARIGHT)
			screen.flip()
			if buttons.accept then include_companion = true break end
			if buttons.triangle then include_companion = false break end
			if buttons.cancel then return false end
			vol_mp3()
		end
	end

	obj.__install_companion = include_companion
	plugins_installation(obj)
	obj.__install_companion = nil
	return true
end

function plugin_info(obj)
	local old_callback = onNetGetFile
	onNetGetFile = nil

	local screenshot = nil
	if obj.id then
		local local_path = screenshots..obj.id
		screenshot = image.load(local_path)
		if not screenshot then
			local url = string.format("https://raw.githubusercontent.com/%s/%s/master/screenshots/%s",APP_REPO,APP_PROJECT,obj.id)
			local res = http.download(url,local_path)
			if res and res.headers and res.headers.status_code == 200 and files.exists(local_path) then
				screenshot = image.load(local_path)
			else
				files.delete(local_path)
			end
		end
		if screenshot then
			screenshot:resize(320,180)
			screenshot:setfilter(__IMG_FILTER_LINEAR,__IMG_FILTER_LINEAR)
		end
	end

	if obj.link and not obj.status then
		obj.readme = http.get(obj.link)
		if not obj.readme then
			local res = http.download(obj.link,"ux0:data/AUTOPLUGIN2/tmp.txt")
			if res and res.headers and res.headers.status_code == 200 and files.exists("ux0:data/AUTOPLUGIN2/tmp.txt") then
				obj.readme = files.read("ux0:data/AUTOPLUGIN2/tmp.txt")
			end
			files.delete("ux0:data/AUTOPLUGIN2/tmp.txt")
		end
		obj.status = obj.readme != nil
	end
	onNetGetFile = old_callback

	local companion = plugin_companion_details(obj)
	local guide = plugin_load_guide(obj)
	local author = obj.author
	if not author then local _,parsed = (obj.name or ""):match("^(.-)%s+by%s+(.+)$"); author = parsed or "autore non indicato" end
	local title = (obj.name or obj.path or "Plugin"):match("^(.-)%s+by%s+.+$") or (obj.name or obj.path or "Plugin")
	local category = obj.category or "SYSTEM"
	local destination = tostring(obj.section or "ALL")..":"..tostring(obj.path or "")
	if obj.path2 then destination = destination.."   +   "..tostring(obj.section2 or "ALL")..":"..obj.path2 end
	if obj.path3 then destination = destination.."   +   "..tostring(obj.section3 or "ALL")..":"..obj.path3 end

	local description_lines = plugin_wrap_lines(obj.desc or "Descrizione non disponibile.",880,0.78)
	local readme_lines = {}
	if obj.readme then
		local cleaned = clean_markdown(obj.readme)
		readme_lines = plugin_wrap_lines(cleaned,880,0.68)
	end
	local content_lines = {}
	content_lines[#content_lines+1] = { text = "DESCRIZIONE", kind = "heading" }
	for i=1,#description_lines do content_lines[#content_lines+1] = { text = description_lines[i], kind = "text" } end
	if #readme_lines > 0 then
		content_lines[#content_lines+1] = { text = "README", kind = "heading" }
		for i=1,#readme_lines do content_lines[#content_lines+1] = { text = readme_lines[i], kind = "readme" } end
	elseif obj.link then
		content_lines[#content_lines+1] = { text = "README: collegamento presente, contenuto non disponibile offline.", kind = "readme" }
	else
		content_lines[#content_lines+1] = { text = "README: non presente nel catalogo.", kind = "readme" }
	end
	if companion then
		content_lines[#content_lines+1] = { text = "APP COMPLEMENTARE", kind = "heading" }
		for _,line in ipairs(plugin_wrap_lines(companion.name.." — "..companion.description,880,0.72)) do
			content_lines[#content_lines+1] = { text = line, kind = "text" }
		end
	end

	local content_scroll = 0
	local view_x,view_y,view_w,view_h = 20,273,920,196
	local max_content_scroll = math.max(0,#content_lines-10)

	buttons.interval(10,6)
	while true do
		buttons.read()
		if change or ReloadConfig then buttons.homepopup(0) else buttons.homepopup(1) end
		if back2 then back2:blit(0,0) end
		if snow then stars.render() end
		wave:blit(0.7,50)
		draw.fillrect(0,0,960,55,color.shine:a(18))
		screen.print(18,16,title,1.05,color.white,color.blue,__ALEFT)
		if obj.v then screen.print(940,17,obj.v,0.82,color.gray,0x0,__ARIGHT) end

		draw.fillrect(18,62,555,196,color.black:a(90))
		draw.rect(18,62,555,196,color.gray)
		screen.print(34,75,"AUTORE",0.62,color.gray,0x0)
		screen.print(34,93,author,0.78,color.white,0x0,__ALEFT,510)
		screen.print(34,122,"CATEGORIA",0.62,color.gray,0x0)
		screen.print(34,140,category,0.78,color.white,0x0,__ALEFT,510)
		screen.print(34,169,"DESTINAZIONE TAIHEN",0.62,color.gray,0x0)
		screen.print(34,188,destination,0.68,color.yellow,0x0,__ALEFT,520)
		local installed,total = plugin_install_status(obj)
		local status_text = installed == total and total > 0 and "INSTALLATO" or (installed > 0 and "INSTALLAZIONE PARZIALE" or "NON INSTALLATO")
		local status_color = installed == total and total > 0 and color.new(65,190,115) or (installed > 0 and color.new(230,165,65) or color.gray)
		screen.print(34,221,"STATO: "..status_text,0.68,status_color,0x0)
		if companion then screen.print(300,221,"APP: "..companion.name,0.66,color.yellow,0x0,__ALEFT,260) end

		draw.fillrect(590,62,352,196,color.black:a(90))
		draw.rect(590,62,352,196,screenshot and color.green or color.gray)
		if screenshot then
			screenshot:blit(606,70)
		else
			screen.print(766,145,"SCREENSHOT NON DISPONIBILE",0.68,color.gray,0x0,__ACENTER)
		end

		draw.fillrect(view_x,view_y,view_w,view_h,color.black:a(150))
		draw.rect(view_x,view_y,view_w,view_h,color.gray)
		local y = view_y+9
		for i=content_scroll+1,math.min(#content_lines,content_scroll+10) do
			local line = content_lines[i]
			if line.kind == "heading" then
				screen.print(view_x+14,y,line.text,0.75,color.yellow,0x0,__ALEFT,890)
			elseif line.kind == "readme" then
				screen.print(view_x+14,y,line.text,0.66,color.gray,0x0,__ALEFT,890)
			else
				screen.print(view_x+14,y,line.text,0.75,color.white,0x0,__ALEFT,890)
			end
			y += 18
		end
		if #content_lines > 10 then
			draw.fillrect(920,view_y+8,5,view_h-16,color.shine:a(65))
			local thumb_h = math.max(22,(view_h-16)*10/#content_lines)
			local thumb_y = view_y+8+((view_h-16-thumb_h)*content_scroll/max_content_scroll)
			draw.fillrect(920,thumb_y,5,thumb_h,color.new(0,220,110))
		end

		draw.fillrect(0,478,960,66,color.black:a(160))
		screen.print(16,487,(buttons.assign() == 0 and "O" or "X").."  INSTALLA / REINSTALLA",0.7,color.white,color.blue,__ALEFT)
		local installed_here = installed > 0
		if installed_here then screen.print(352,487,"□  DISINSTALLA",0.7,color.white,color.blue,__ALEFT) end
		if guide then screen.print(700,487,"△  [Guide]",0.7,color.yellow,color.blue,__ALEFT) end
		screen.print(944,487,(buttons.assign() == 0 and "X" or "O").."  INDIETRO",0.7,color.white,color.blue,__ARIGHT)
		screen.print(480,522,"STICK / SU / GIÙ: SCORRI I DETTAGLI E IL README",0.63,color.gray,0x0,__ACENTER)
		screen.flip()

		if buttons.cancel then
			os.delay(100)
			return
		end
		if buttons.up or buttons.analogly < -60 then content_scroll = math.max(0,content_scroll-1) end
		if buttons.down or buttons.analogly > 60 then content_scroll = math.min(max_content_scroll,content_scroll+1) end
		if buttons.analogly < -60 then content_scroll = math.max(0,content_scroll-1)
		elseif buttons.analogly > 60 then content_scroll = math.min(max_content_scroll,content_scroll+1) end

		if buttons.accept then
			plugin_execute_install(obj)
			installed,total = plugin_install_status(obj)
		end
		if buttons.square then
			local count = plugin_install_status(obj)
			if count > 0 then
				if os.dialog("Disinstallare "..title.."? I file e i dati utente resteranno sul dispositivo.", "Vita Plugin Hub", __DIALOG_MODE_OK_CANCEL) == true then
					if plugin_uninstall_record and plugin_uninstall_record(obj) then
						os.message("Plugin rimosso dalla configurazione taiHEN.")
					else
						os.message("Nessuna voce taiHEN trovata per questo plugin.")
					end
				end
			else
				os.message("Questo plugin non risulta installato.")
			end
		end
		if buttons.triangle and guide then plugin_show_guide(obj) end
		vol_mp3()
	end
end

function print_crc(_y,_crc1,_crc2,_name)
	_y+=30
	screen.print(15, _y, LANGUAGE["MENU_INFO_CRC"],1,color.white,color.blue,__ALEFT)
	_y+=20
	if _crc1 == _crc2 then
	screen.print(15, _y, _name,1,color.green,0x0,__ALEFT)
	else
		screen.print(15, _y, _name,1,color.yellow,0x0,__ALEFT)
	end
end