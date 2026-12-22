--[[
	AutoPlugin Rt - Quick Menu: which one is active, its buttons and VitaShade's settings.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

local SHADE = "ur0:data/VitaShade.cfg"

local function by_key(key)
	for i=1, #plugins do if plugins[i].KEY == key then return plugins[i] end end
	return nil
end

-- VitaShade.cfg: { ip, clock, apps = { {name,target} }, rest = other lines }
function shade_read()
	local cfg = { ip = "1", clock = "12", apps = {}, rest = {} }
	if files.exists(SHADE) then
		for line in io.lines(SHADE) do
			line = line:gsub("\r","")
			local name, target = line:match("^app=([^,]+),(.+)$")
			if name then cfg.apps[#cfg.apps+1] = { name = name, target = target }
			elseif line:match("^ip=") then cfg.ip = line:match("^ip=(%d+)") or "1"
			elseif line:match("^clock=") then cfg.clock = line:match("^clock=(%d+)") or "12"
			elseif line != "" then cfg.rest[#cfg.rest+1] = line end
		end
	end
	return cfg
end

function shade_write(cfg)
	local out = {}
	for i=1, #cfg.rest do out[#out+1] = cfg.rest[i] end
	out[#out+1] = "ip="..cfg.ip
	out[#out+1] = "clock="..cfg.clock
	for i=1, #cfg.apps do out[#out+1] = "app="..cfg.apps[i].name..","..cfg.apps[i].target end
	local text = table.concat(out,"\n").."\n"
	files.write(SHADE,text)
	if files.read(SHADE) != text then os.message(T("RT_WRITE_FAILED",SHADE)) return false end
	change = true
	return true
end

local function shade_menu()
	ui.menu("VitaShade", function ()
		local cfg = shade_read()
		local items = {
			{ text = T("RT_SHADE_IP"), value = cfg.ip == "1" and T("YES") or T("NO"), desc = SHADE, funct = function () cfg.ip = cfg.ip == "1" and "0" or "1" shade_write(cfg) end },
			{ text = T("RT_SHADE_CLOCK"), value = cfg.clock.."h", desc = SHADE, funct = function () cfg.clock = cfg.clock == "24" and "12" or "24" shade_write(cfg) end },
		}
		if #cfg.apps < 15 then
			items[#items+1] = { text = T("RT_SHADE_ADD"), value = #cfg.apps.." / 15", desc = T("RT_SHADE_ADD_DESC"),
				funct = function ()
					local id = search_gameid(false,"VitaShade")
					if not id then return end
					local d = game.details(id)
					local name = osk.init(T("RT_SHADE_NAME"),((d and d.title) or id):gsub("[,\r\n]"," "):sub(1,20),20)
					if name and name != "" then
						cfg.apps[#cfg.apps+1] = { name = name:gsub(",",""), target = id }
						shade_write(cfg)
					end
				end }
		end
		for i=1, #cfg.apps do
			items[#items+1] = { text = "   "..cfg.apps[i].name, value = cfg.apps[i].target, desc = T("RT_SHADE_APP_DESC"),
				funct = function ()
					local n = popup_menu(cfg.apps[i].name, { T("RT_LINE_UP"), T("RT_LINE_DOWN"), T("RT_LINE_DELETE") })
					local a = cfg.apps
					if n == 1 and i > 1 then a[i], a[i-1] = a[i-1], a[i] elseif n == 2 and i < #a then a[i], a[i+1] = a[i+1], a[i] elseif n == 3 then table.remove(a,i) else return end
					shade_write(cfg)
				end }
		end
		return items
	end)
end

---------------------------------------------------------------- QuickLauncher
-- One line of title IDs with ";" between them and nothing else, not even a new line at the end
QUICKLAUNCHER = "ux0:data/quicklauncher.txt"
local LAUNCHER_MOST = 24

function quicklauncher_read()
	local list, seen = {}, {}
	for id in (files.exists(QUICKLAUNCHER) and files.read(QUICKLAUNCHER) or ""):gmatch("[^;%s]+") do
		id = id:gsub("[^%w]",""):upper()
		if #id == 9 and not seen[id] then
			seen[id] = true
			list[#list+1] = id
		end
	end
	return list
end

function quicklauncher_write(list)
	local text = table.concat(list,";")
	files.write(QUICKLAUNCHER,text)
	if (files.read(QUICKLAUNCHER) or "") != text then os.message(T("RT_WRITE_FAILED",QUICKLAUNCHER)) return false end
	change = true
	return true
end

-- The plugin shows only what has an icon in one of these two places
local function launcher_icon(id)
	return files.exists(id:sub(1,4) == "NPXS" and "vs0:app/"..id.."/sce_sys/icon0.png" or "ur0:appmeta/"..id.."/icon0.png")
end

local function launcher_apps()
	local out, seen = {}, {}
	local lists = { game.list(__GAME_LIST_ALL) or {}, game.list(__GAME_LIST_SYS) or {} }
	for l=1, #lists do
		for i=1, #lists[l] do
			local a = lists[l][i]
			if a.id and #a.id == 9 and not seen[a.id] and launcher_icon(a.id) then
				seen[a.id] = true
				out[#out+1] = { id = a.id, title = (a.title or a.id):gsub("[\r\n]+"," ") }
			end
		end
	end
	table.sort(out, function (a,b) return a.title:lower()..a.id < b.title:lower()..b.id end)
	return out
end

function quicklauncher_menu()
	local plugin = by_key("INSTALLP_DESC_QUICKLAUNCHER")
	if plugin and plugin_state(plugin) == "off" then
		if os.message(T("RT_QL_INSTALL"),1) != 1 or not plugins_installation(plugin) then return end
	end
	local apps = launcher_apps()
	local names = {}
	for i=1, #apps do names[apps[i].id] = apps[i].title end
	ui.menu("QuickLauncher", function ()
		local list = quicklauncher_read()
		local items = {}
		if #list < LAUNCHER_MOST then
			items[1] = { text = T("RT_QL_ADD"), value = #list.." / "..LAUNCHER_MOST, desc = T("RT_QL_DESC"), funct = function ()
				local options, used = {}, {}
				for i=1, #list do used[list[i]] = true end
				for i=1, #apps do if not used[apps[i].id] then options[#options+1] = { text = apps[i].title, value = apps[i].id, id = apps[i].id } end end
				local pick = ui.choose(T("RT_QL_ADD"),options)
				if pick then
					list[#list+1] = pick.id
					quicklauncher_write(list)
				end
			end }
		end
		for i=1, #list do
			items[#items+1] = { text = i..".  "..(names[list[i]] or list[i]), value = names[list[i]] and list[i] or T("RT_QL_GONE"), tint = not names[list[i]] and ui.amber or nil, desc = T("RT_QL_APP"), funct = function ()
				local n = popup_menu(names[list[i]] or list[i], { T("RT_LINE_UP"), T("RT_LINE_DOWN"), T("RT_LINE_DELETE") })
				if n == 1 and i > 1 then list[i], list[i-1] = list[i-1], list[i]
				elseif n == 2 and i < #list then list[i], list[i+1] = list[i+1], list[i]
				elseif n == 3 then table.remove(list,i) else return end
				quicklauncher_write(list)
			end }
		end
		return items
	end)
end

local function qmr_menu()
	ui.menu("QuickMenuReborn", function ()
		local items = {}
		for i=1, #plugins do
			local p = plugins[i]
			if p.path == "QuickMenuReborn.suprx" and p.config or p.qm_required then
				local on = plugin_state(p) != "off"
				items[#items+1] = { text = plugin_title(p), desc = p.desc, value = on and T("HUB_STATE_ON_SHORT") or T("HUB_LINE_OFF"),
					funct = function ()
						if not on then plugins_installation(p) return end
						local ok, why = plugin_uninstall_record(p)
						if why then os.message(why) end
					end }
			end
		end
		return items
	end)
end

function quickmenu_editor()
	ui.menu(T("RT_QUICKMENU"), function ()
		local items = {}
		local kinds = { "INSTALLP_DESC_QUICKMENU", "INSTALLP_DESC_QUICKMENUREBORN", "INSTALLP_DESC_QUICKMENUMINUS", "INSTALLP_DESC_VITASHADE" }
		for i=1, #kinds do
			local p = by_key(kinds[i])
			if p then
				local on = plugin_state(p) != "off"
				items[#items+1] = { head = i == 2 and "QuickMenuReborn" or plugin_title(p), icon = i == 4 and ICON.options or ICON.quickmenu }
				items[#items+1] = { text = T("HUB_STATE"), desc = p.desc, value = on and T("HUB_STATE_ON_SHORT") or T("HUB_LINE_OFF"), funct = function () plugin_action(p) end }
				if on and i == 1 then items[#items+1] = { text = T("RT_QM_OPTIONS"), desc = T("MENU_EXTRAS_QUICKMENU_PLUS"), funct = config_quickmenu } end
				if i == 2 then
					items[#items+1] = { text = T("RT_QM_BUTTONS"), desc = T("RT_QM_BUTTONS_DESC"), funct = qmr_menu }
					items[#items+1] = { text = "QuickLauncher", desc = T("RT_QL_DESC"), value = plugin_state(by_key("INSTALLP_DESC_QUICKLAUNCHER")) != "off" and #quicklauncher_read() or T("HUB_LINE_OFF"), funct = quicklauncher_menu }
				end
				if on and i == 4 then items[#items+1] = { text = T("RT_QM_OPTIONS"), desc = T("RT_SHADE_DESC"), funct = shade_menu } end
			end
		end
		return items
	end)
end
