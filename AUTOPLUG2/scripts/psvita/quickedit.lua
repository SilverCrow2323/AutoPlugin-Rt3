--[[
	AutoPlugin Rt - Quick Menu: which one is active, its buttons, and the way to the panel of the home screen.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

local function by_key(key)
	for i=1, #plugins do if plugins[i].KEY == key then return plugins[i] end end
	return nil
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

-- For the menus: how many apps are in the file, whoever wrote it
function quicklauncher_value()
	local n = #quicklauncher_read()
	return n == 0 and plugin_state(by_key("INSTALLP_DESC_QUICKLAUNCHER")) == "off" and T("HUB_LINE_OFF") or tostring(n)
end

function quicklauncher_menu()
	local plugin = by_key("INSTALLP_DESC_QUICKLAUNCHER")
	-- a list that is there can be changed anyway: the plugin may have been put in by hand, or be off for now
	if plugin and plugin_state(plugin) == "off" and os.message(T("RT_QL_INSTALL"),1) == 1 then plugins_installation(plugin) end
	if not files.exists(QUICKLAUNCHER) and (not plugin or plugin_state(plugin) == "off") then return end
	local apps = launcher_apps()
	local names = {}
	for i=1, #apps do names[apps[i].id] = apps[i].title end
	ui.menu("QuickLauncher", function ()
		local list = quicklauncher_read()
		local items = {}
		if #list < LAUNCHER_MOST then
			items[1] = { text = T("RT_QL_ADD"), value = #list.." / "..LAUNCHER_MOST, desc = T("RT_QL_DESC").."\n"..QUICKLAUNCHER, funct = function ()
				local options, used = {}, {}
				for i=1, #list do used[list[i]] = true end
				for i=1, #apps do if not used[apps[i].id] then options[#options+1] = { text = apps[i].title, value = apps[i].id, id = apps[i].id } end end
				local pick = ui.choose(T("RT_QL_ADD"),options)
				if pick then
					list[#list+1] = pick.id
					quicklauncher_write(list)
				end
			end }
			items[2] = { text = T("RT_QL_TYPE"), desc = T("RT_QL_TYPE_D"), funct = function ()
				local typed = osk.init(T("RT_QL_TYPE"),"",200)
				if not typed or typed == "" then return end
				-- more than one at once too, with whatever between them
				local used, added = {}, 0
				for i=1, #list do used[list[i]] = true end
				for id in typed:upper():gmatch("%w+") do
					if #id == 9 and not used[id] and #list < LAUNCHER_MOST then
						used[id] = true
						list[#list+1] = id
						added += 1
					end
				end
				if added == 0 then os.message(T("RT_QL_BAD")) else quicklauncher_write(list) end
			end }
		end
		if #list > 1 then
			items[#items+1] = { text = T("RT_QL_SORT"), desc = QUICKLAUNCHER, funct = function ()
				table.sort(list,function (a,b) return (names[a] or a):lower()..a < (names[b] or b):lower()..b end)
				quicklauncher_write(list)
			end }
			items[#items+1] = { text = T("RT_QL_EMPTY"), desc = QUICKLAUNCHER, funct = function ()
				if os.message(T("RT_QL_EMPTY").."?",1) == 1 then quicklauncher_write({}) end
			end }
		end
		if #list > 0 then items[#items+1] = { head = "QuickLauncher", icon = ICON.quickmenu } end
		for i=1, #list do
			items[#items+1] = { text = i..".  "..(names[list[i]] or list[i]), value = names[list[i]] and list[i] or T("RT_QL_GONE"), tint = not names[list[i]] and ui.amber or nil, desc = T("RT_QL_APP"), funct = function ()
				local n = popup_menu(names[list[i]] or list[i], { T("RT_LINE_UP"), T("RT_LINE_DOWN"), T("RT_LINE_DELETE"), T("RT_QL_TOP") })
				if n == 1 and i > 1 then list[i], list[i-1] = list[i-1], list[i]
				elseif n == 2 and i < #list then list[i], list[i+1] = list[i+1], list[i]
				elseif n == 3 then
					if not ui.sure(T("RT_LINE_DELETE"),names[list[i]] or list[i]) then return end
					table.remove(list,i)
				elseif n == 4 then table.insert(list,1,table.remove(list,i)) else return end
				quicklauncher_write(list)
			end }
		end
		return items
	end)
end

-- What each button does, for who does not know the plugin by its name
local BUTTONS = { QUICKLAUNCHER = "LAUNCH", DOLCEWIFI = "WIFI", VITAQMBLUETOOTH = "BT", VITAFLUX = "NIGHT", CAFFEINE = "AWAKE", FTPFORVITA = "FTP", VITACONNECT = "USB" }
local PICTURES = { LAUNCH = "rocket", WIFI = "network", BT = "bluetooth", NIGHT = "sun", AWAKE = "eye", FTP = "cloud", USB = "usb" }
local function qmr_menu()
	-- those that leave the place to one another, as in the folder of the catalogue
	local letter, many = {}, {}
	for g=1, #GROUPS do
		if GROUPS[g].id == "QUICKMENU" then
			for i=1, #GROUPS[g].members do
				local m = GROUPS[g].members[i]
				if m.x then letter[m.obj.KEY] = m.x many[m.x] = (many[m.x] or 0)+1 end
			end
		end
	end
	ui.menu(T("RT_QM_BUTTONS"), function ()
		local one, any = {}, {}
		for i=1, #plugins do
			local p = plugins[i]
			if (p.path == "QuickMenuReborn.suprx" and p.config or p.qm_required) and not p.REMOVE and not lab_hides(p) then
				local on, x = plugin_state(p) != "off", letter[p.KEY]
				if x and many[x] < 2 then x = nil end
				local what = BUTTONS[p.KEY:gsub("^INSTALLP_DESC_","")]
				local name = plugin_title(p):gsub("^%(QuickMenuReborn%)%s*","")
				local out = x and one or any
				out[#out+1] = { text = what and T("RT_QB_"..what) or name, sub = what and name or nil, icon = ICON[PICTURES[what] or "tiles"], desc = p.desc, box = x, mark = x and "radio" or "check", picked = on,
					key = T(on and "HUB_UNINSTALL" or "HUB_INSTALL"), funct = function ()
						if not on then plugins_installation(p) return end
						if not ui.sure(T("HUB_UNINSTALL"),name) then return end
						local ok, why = plugin_uninstall_record(p)
						if why then os.message(why) end
					end }
			end
		end
		local items = {}
		if #one > 0 then items[1] = { head = T("RT_GS_QM_FTP"), icon = ICON.lock, box = one[1].box } end
		for i=1, #one do items[#items+1] = one[i] end
		if #any > 0 then items[#items+1] = { head = T("RT_GS_QM_ADD"), icon = ICON.options } end
		for i=1, #any do items[#items+1] = any[i] end
		return items
	end)
end

function quickmenu_editor()
	ui.menu(T("RT_QUICKMENU"), function ()
		local items = {}
		local kinds = { "INSTALLP_DESC_QUICKMENU", "INSTALLP_DESC_QUICKMENUREBORN", "INSTALLP_DESC_QUICKMENUMINUS" }
		for i=1, #kinds do
			local p = by_key(kinds[i])
			if p then
				local on = plugin_state(p) != "off"
				items[#items+1] = { head = i == 2 and "QuickMenuReborn" or plugin_title(p), icon = ICON.quickmenu }
				items[#items+1] = { text = T("HUB_STATE"), desc = p.desc, value = on and T("HUB_STATE_ON_SHORT") or T("HUB_LINE_OFF"), funct = function () plugin_action(p) end }
				if on and i == 1 then items[#items+1] = { text = T("RT_QM_OPTIONS"), desc = T("MENU_EXTRAS_QUICKMENU_PLUS"), funct = config_quickmenu } end
				if i == 2 then
					items[#items+1] = { text = T("RT_QM_BUTTONS"), desc = T("RT_QM_BUTTONS_DESC"), funct = qmr_menu }
					items[#items+1] = { text = "QuickLauncher", desc = T("RT_QL_DESC").."\n"..QUICKLAUNCHER, value = quicklauncher_value(), funct = quicklauncher_menu }
				end
			end
		end
		return items
	end)
end
