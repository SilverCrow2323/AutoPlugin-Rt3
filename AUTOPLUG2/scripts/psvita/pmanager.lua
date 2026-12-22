--[[ 
	Autoinstall plugin

	Licensed by Creative Commons Attribution-ShareAlike 4.0
	http://creativecommons.org/licenses/by-sa/4.0/
	
	Dev: TheHeroeGAC
	Designed By Gdljjrod & DevDavisNunez.
	Collaborators: BaltazaR4 & Wzjk.
]]

-- config.txt as it is: every section, every line, also of plugins the catalogue
-- does not know. Lines switched off with # can be switched on again.

local SYSTEM = { ["henkaku.suprx"] = true, ["taihen.skprx"] = true }

local function catalogue_name(file)
	for i=1, #plugins do
		local p = plugins[i]
		if (p.path or ""):lower() == file or (p.path2 or ""):lower() == file or (p.path3 or ""):lower() == file then return p end
	end
	return nil
end

-- { {id = "KERNEL", items = { {line, path, on, known, exists, system} } } }
function config_sections()
	local list, by_id, current = {}, {}, nil
	local function open(id)
		if not by_id[id] then
			by_id[id] = { id = id, items = {} }
			list[#list+1] = by_id[id]
		end
		return by_id[id]
	end
	for i=1, #tai.raw do
		local text = tai.raw[i]:gsub("^%s+",""):gsub("%s+$","")
		if text:sub(1,1) == "*" then
			current = open(text:sub(2))
		elseif current then
			local off = text:match("^#+%s*(%S+%.s[ku]prx)$") or text:match("^#+%s*(%S+%.S[KU]PRX)$")
			local path = off or (text != "" and text:sub(1,1) != "#" and text) or nil
			if path and path:find(":",1,true) then
				local file = files.nopath(path):lower()
				local known = catalogue_name(file)
				current.items[#current.items+1] = { line = i, path = path, on = off == nil, known = known, exists = files.exists(path), system = SYSTEM[file] == true }
			end
		end
	end
	for i=#list, 1, -1 do
		if #list[i].items == 0 then table.remove(list, i) end
	end
	return list
end

local function touched(id)
	if id:upper() == "KERNEL" or id:upper() == "MAIN" then change = true else ReloadConfig = true end
end

function config_toggle(id, item)
	if item.system then return false end
	if item.on then tai.raw[item.line] = "#"..item.path else tai.raw[item.line] = item.path end
	tai.parse()
	touched(id)
	return true
end

function config_remove(id, item)
	if item.system then return false end
	table.remove(tai.raw, item.line)
	tai.parse()
	touched(id)
	return true
end

function pluginsmanager()

	local sections, over, maxv = config_sections(), 1, 9
	if #sections == 0 then os.message(LANGUAGE["UNINSTALLP_NO_PLUGINS"]) return end
	local scroll = newScroll(sections[over].items, maxv)

	local function reload()
		local sel, ini, lim, id = scroll.sel, scroll.ini, scroll.lim, sections[over].id
		sections = config_sections()
		if #sections == 0 then return false end
		if over > #sections then over = #sections end
		local items = sections[over].items
		scroll = newScroll(items, maxv)
		if sections[over].id == id and lim <= #items then scroll.sel, scroll.ini, scroll.lim = sel, ini, lim end
		return true
	end

	buttons.interval(10,6)
	while true do
		buttons.read()
		if change or ReloadConfig then buttons.homepopup(0) else buttons.homepopup(1) end

		local items = sections[over].items
		local item = items[scroll.sel]

		if back2 then back2:blit(0,0) end
		if snow then stars.render() end
		wave:blit(0.7,50)

		ui.bar(44)
		screen.print(400,13,LANGUAGE["UNINSTALLP_TITLE"],1.0,ui.text,0x0,__ACENTER)
		screen.print(742,13,over.." / "..#sections,0.9,ui.cyan,0x0,__ARIGHT)
		if buttonskey2 then buttonskey2:blitsprite(10,53,2) buttonskey2:blitsprite(930,53,3) end
		screen.print(480,55,"*"..sections[over].id.."  ("..#items..")",1.0,ui.cyan,0x0,__ACENTER)

		local y = 88
		for i=scroll.ini, scroll.lim do
			local it = items[i]
			if it then
				if i == scroll.sel then ui.row(5,y-7,938,36,true) end
				local tint = ui.text
				if it.system then tint = ui.amber elseif not it.on then tint = ui.dim elseif not it.exists then tint = ui.amber end
				if it.on then draw.fillrect(20,y+5,10,10,it.exists and ui.cyan or ui.amber) else draw.rect(20,y+5,10,10,ui.dim) end
				screen.print(42,y,it.path,1.0,tint,0x0,__ALEFT,740)
				if not it.on then screen.print(930,y+2,T("HUB_LINE_OFF"),0.8,ui.dim,0x0,__ARIGHT) end
			end
			y += 38
		end
		if #items > maxv then
			local h = maxv*38
			draw.fillrect(950,81,6,h,color.shine)
			local size = math.max(h*maxv/#items,16)
			draw.fillrect(950,81+(h-size)*(scroll.sel-1)/(#items-1),6,size,ui.cyan)
		end

		if item then
			local text = item.known and (item.known.name or "") or ""
			if item.system then text = LANGUAGE["UNINSTALLP_SYSTEM_PLUGIN"]
			elseif not item.exists then text = LANGUAGE["MISSING_PLUGIN"] end
			screen.print(480,448,text,1.0,ui.cyan,0x0,__ACENTER,920)
		end

		local keys = { {scancel, T("STRING_BACK")} }
		if item and not item.system then
			keys[2] = {saccept, item.on and T("HUB_TURN_OFF") or T("HUB_TURN_ON")}
			keys[3] = {__SQUARE, T("HUB_UNINSTALL")}
		end
		draw_keys(keys,10,516)
		if buttonskey3 then buttonskey3:blitsprite(915,513,1) end
		screen.print(910,518,LANGUAGE["STRING_CLOSE"],0.9,ui.text,0x0,__ARIGHT)
		screen.flip()

		if buttons.up or buttons.analogly < -60 then scroll:up() end
		if buttons.down or buttons.analogly > 60 then scroll:down() end
		if buttons.released.l or buttons.released.left then
			over = over - 1 if over < 1 then over = #sections end
			scroll = newScroll(sections[over].items, maxv)
		elseif buttons.released.r or buttons.released.right then
			over = over + 1 if over > #sections then over = 1 end
			scroll = newScroll(sections[over].items, maxv)
		elseif buttons.accept and item then
			if config_toggle(sections[over].id, item) and not reload() then return end
		elseif buttons.released.square and item and not item.system then
			if os.dialog(item.path, LANGUAGE["UNINSTALLP_QUESTION"], __DIALOG_MODE_OK_CANCEL) == true then
				-- a known plugin goes with its other parts, an unknown line goes alone
				if not (item.on and item.known and plugin_uninstall_record(item.known)) then config_remove(sections[over].id, item) end
				if not reload() then return end
			end
		end
		if buttons.cancel then break end
		if buttons.start then exit_bye_bye() end
		vol_mp3()
	end
end
