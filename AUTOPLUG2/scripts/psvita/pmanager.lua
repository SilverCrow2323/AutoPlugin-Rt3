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

-- The name of a plugin as the rest of the app writes it: the one of the catalogue without its author, or the file
function plugin_name_of(path)
	local known = catalogue_name(files.nopath(path):lower())
	return known and plugin_title(known) or files.nopath(path), known
end
-- What other apps put in config.txt by themselves, and what every console has
local OTHERS = { ["henkaku.suprx"] = "RT_PD_HENKAKU", ["taihen.skprx"] = "RT_PD_TAIHEN", ["vitassh_boot.suprx"] = "RT_PD_SSH_BOOT", ["vitassh.suprx"] = "RT_PD_SSH", ["vitassh_khelper.skprx"] = "RT_PD_SSH_K",
	["vitassh_ctl.suprx"] = "RT_PD_SSH_CTL", ["umabridge.skprx"] = "RT_PD_UMAO", ["tailnet_shell.suprx"] = "RT_PD_TAILNET", ["tailnet_capture.skprx"] = "RT_PD_TAILNET", ["vixen-helper.skprx"] = "RT_APP_X_VIXENHELPER",
	["vitausbstream.skprx"] = "RT_APP_USBSTREAM", ["homebrewupdate.suprx"] = "RT_APP_X_VITATWEAKBOX", ["homebrewpatch.suprx"] = "RT_APP_X_VITATWEAKBOX", ["rtlivearea.suprx"] = "RT_PD_RTLA" }
-- The same for every one of them: funct(file, name, key)
function plugin_others(funct)
	for file, key in pairs(OTHERS) do funct(file, file, key) end
	for i=1, #apps do for _, file in ipairs(apps[i].plugs or {}) do funct(file:lower(), apps[i].name, apps[i].desc) end end
end
-- The words of the catalogue without its marks, on one line
function plugin_brief(text)
	text = tostring(text or ""):gsub("[\r\n]+"," "):gsub("%s+"," "):gsub("^%s+",""):gsub("%s+$","")
	return text != "" and text or nil
end
-- What a line of config.txt is for: from the catalogue, from the app that put it there, or from the folder it is in
function plugin_about(path, known)
	local file = files.nopath(path):lower()
	known = known or catalogue_name(file)
	if OTHERS[file] then return T(OTHERS[file]) end
	if known and plugin_brief(known.desc) then return plugin_brief(known.desc) end
	for i=1, #apps do
		local own = apps[i].plugs or {}
		for j=1, #own do if own[j]:lower() == file then return apps[i].name..": "..plugin_brief(T(apps[i].desc)) end end
	end
	local id = path:match("[Aa][Pp][Pp]/(%u%u%u%u%w%w%w%w%w)/")
	if id then return T("RT_PD_APP",game_title_of(id) or id) end
	return T("RT_PD_NONE")
end
-- The title of a game or an app, read once
local titles = nil
function game_title_of(id)
	if not titles then
		titles = {}
		local all = game.list(__GAME_LIST_APP) or {}
		for i=1, #all do if all[i].id then titles[all[i].id:upper()] = all[i].title end end
	end
	return titles[id:upper()]
end
-- What a section of config.txt is for, beside its name
function section_name(id)
	local up = id:upper()
	if up == "KERNEL" then return "*KERNEL" elseif up == "MAIN" then return "*main  -  LiveArea" elseif up == "ALL" then return "*ALL" end
	if up == "NPXS10015" then return "*NPXS10015  -  "..T("RT_SEC_SETTINGS") end
	local name = game_title_of(id)
	return "*"..id..(name and "  -  "..name or "")
end

-- Changes the order of the plugins of a section: names is the new order of its items. The lines of the plugins change place
-- among themselves, notes and empty lines stay where they are
function config_reorder(items, order)
	local rows, text = {}, {}
	for i=1, #items do rows[i], text[i] = items[i].line, tai.raw[items[i].line] end
	for i=1, #order do tai.raw[rows[i]] = text[order[i]] end
	tai.parse()
end
-- The plugin is held: up and down take it along. Gives back by how many places it has moved
function plugin_order(id, item)
	local items, order, at = nil, {}, 1
	for _, s in ipairs(config_sections()) do if s.id == id then items = s.items end end
	if not items or #items < 2 then os.message(T("RT_MV_ONE")) return 0 end
	for i=1, #items do order[i] = i if items[i].line == item.line then at = i end end
	local from, limit, top = at, 12, 1
	local function go(to)
		if to < 1 or to > #order or to == at then return end
		table.insert(order,to,table.remove(order,at))
		at = to
	end
	buttons.interval(10,6)
	while true do
		ui.read()
		if at < top then top = at elseif at > top+limit-1 then top = at-limit+1 end
		ui.header(T("RT_MV"), at.." / "..#order)
		ui.section(20,56,920,34,{ head = section_name(id), icon = ICON.file })
		for i=top, math.min(#order,top+limit-1) do
			local it, y = items[order[i]], 94+(i-top)*31
			ui.row(20,y,920,29,i == at)
			screen.print(54,y+6,tostring(i),0.75,ui.dim,0x0,__ARIGHT)
			screen.print(i == at and 92 or 72,y+5,plugin_name_of(it.path),0.95,not it.on and ui.dim or i == at and ui.cyan or ui.text,0x0,__ALEFT,560)
			if i == at then screen.print(72,y+5,"=",0.95,ui.cyan) end
			screen.print(930,y+7,files.nopath(it.path),0.75,ui.dim,0x0,__ARIGHT,270)
		end
		screen.print(480,484,T("RT_MV_HINT").."   L / R: "..T("RT_MV_ENDS"),0.8,ui.dim,0x0,__ACENTER,920)
		ui.footer({ {scancel,T("STRING_BACK")}, {saccept,T("RT_MV_PUT")} })
		screen.flip()
		if ui.up() then go(at-1) end
		if ui.down() then go(at+1) end
		if buttons.released.l then go(1) elseif buttons.released.r then go(#order) end
		if ui.cancel() then return 0 end
		if buttons.accept then
			if at == from then return 0 end
			config_reorder(items, order)
			touched(id)
			-- an author may want another place for it
			local file = files.nopath(item.path):lower()
			for _, x in ipairs(config_order()) do
				if x.section == id and x.file:lower() == file or x.text:lower():find(file,1,true) then os.message(x.text) break end
			end
			return at-from
		end
		vol_mp3()
	end
end

function pluginsmanager()
	if #config_sections() == 0 then os.message(LANGUAGE["UNINSTALLP_NO_PLUGINS"]) return end
	ui.menu(LANGUAGE["UNINSTALLP_TITLE"], function ()
		local items, sections, signs = {}, config_sections(), conflict_signs()
		for i=1, #sections do
			local id = sections[i].id
			items[#items+1] = { head = section_name(id), icon = ICON.file }
			for j=1, #sections[i].items do
				local item = sections[i].items[j]
				local about = plugin_about(item.path,item.known)
				items[#items+1] = { text = plugin_name_of(item.path), sub = about, sign = item.on != false and signs[files.nopath(item.path):lower()] or nil, desc = about.."\n"..item.path, on = item.on, tint = not item.on and ui.dim or nil,
					say = item.on and not item.exists and LANGUAGE["MISSING_PLUGIN"].."  -  "..item.path or nil,
					funct = function ()
						-- without henkaku no homebrew and no plugin settings: it stays
						if item.system then os.message(T("RT_LOCKED")) return end
						-- one that is turned on again must not find an enemy already there
						if not item.on and item.known and plugin_can_switch(item.known) then plugin_switch(item.known) return end
						config_toggle(id, item)
					end,
					triangle = { T("RT_MV"), function () return plugin_order(id, item) end },
					square = not item.system and { T("HUB_UNINSTALL"), function ()
						if os.dialog(item.path, LANGUAGE["UNINSTALLP_QUESTION"], __DIALOG_MODE_OK_CANCEL) != true then return end
						-- a known plugin goes with its other parts, an unknown line goes alone
						if not (item.on and item.known and plugin_uninstall_record(item.known)) then config_remove(id, item) end
					end } or nil }
			end
		end
		return items
	end)
end
