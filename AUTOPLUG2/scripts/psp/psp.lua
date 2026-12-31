--[[
	AutoPlugin Rt - PSP plugins for Adrenaline (ux0:pspemu/seplugins).
	Licensed by Creative Commons Attribution-ShareAlike 4.0
	One list for everything: games, right stick, system. vsh.txt, game.txt and
	pops.txt are edited line by line: what the user wrote stays as it is.
]]

dofile("plugins/psp.lua")

local PSP_TXT = { "game", "vsh", "pops" }
local psp_files = "resources/plugins_psp/"

function psp_sort()
	table.sort(psp_catalog, function (a,b) return a.name:lower() < b.name:lower() end)
end
psp_sort()

local function psp_txt(mount, kind) return mount.."pspemu/seplugins/"..kind..".txt" end
local function psp_dir(mount, obj) return mount.."pspemu/"..(obj.dir or "seplugins/") end
local function psp_line(obj, file) return "ms0:/"..(obj.dir or "seplugins/")..file end

-- { {raw, path, on} } : path is nil for comments and blank lines
function psp_read(mount, kind)
	local lines = {}
	if files.exists(psp_txt(mount,kind)) then
		for line in io.lines(psp_txt(mount,kind)) do
			if line:byte(#line) == 13 then line = line:sub(1,#line-1) end
			local path, state = line:match("^%s*(%S.-)%s+([01])%s*$")
			lines[#lines+1] = { raw = line, path = path, on = state == "1" }
		end
	end
	return lines
end

local function psp_write(mount, kind, lines)
	local path, text = psp_txt(mount,kind), {}
	for i=1, #lines do text[i] = lines[i].raw.."\n" end
	text = table.concat(text)
	files.mkdir(mount.."pspemu/seplugins/")
	local before = files.exists(path) and files.read(path) or nil
	if before == text then return true end
	if before then files.write(path..".bak", before) end
	files.write(path, text)
	if files.read(path) == text then return true end
	if before then files.write(path, before) end
	os.message(T("RT_WRITE_FAILED", path))
	return false
end

local function psp_set(mount, kind, path, on)
	local lines, found = psp_read(mount,kind), false
	for i=#lines, 1, -1 do
		if lines[i].path and lines[i].path:lower() == path:lower() then
			if on == nil then table.remove(lines,i)
			else
				lines[i].raw = lines[i].path.." "..(on and "1" or "0")
				found = true
			end
		end
	end
	if on and not found then lines[#lines+1] = { raw = path.." 1" } end
	return psp_write(mount,kind,lines)
end

-- "on", "part" (off, or without its file) or "off"
function psp_state(mount, obj)
	local seen, good = false, false
	for k=1, #PSP_TXT do
		local lines = psp_read(mount, PSP_TXT[k])
		for i=1, #lines do
			if lines[i].path and lines[i].path:lower() == psp_line(obj,obj.file):lower() then
				seen = true
				if lines[i].on and files.exists(psp_dir(mount,obj)..obj.file) then good = true end
			end
		end
	end
	if good then return "on" end
	return seen and "part" or "off"
end

local function psp_find(file)
	for i=1, #psp_catalog do
		if psp_catalog[i].file:lower() == file:lower() then return psp_catalog[i] end
	end
	return nil
end

function psp_drop_assets(obj)
	files.delete(psp_files..obj.file)
	for i=1, #(obj.with or {}) do files.delete(psp_files..obj.with[i]) end
end

local function psp_asset(obj, file, url)
	if file_ok(psp_files..file) then return true end
	if asset("plugins_psp/"..file) then return true end
	if not url and asset_name("plugins_psp/"..file) then return false end
	__file = file
	url = url or string.format("https://raw.githubusercontent.com/%s/%s/master/%s/resources/plugins_psp/%s", APP_REPO, APP_PROJECT, APP_FOLDER, file)
	return http_file(url, psp_files..file)
end

-- The half that runs on the Vita's side, a plugin of the other list (vita = its file)
local function vita_part(obj)
	for i=1, #plugins do if obj.vita and plugins[i].path == obj.vita then return plugins[i] end end
end
-- The numbers that the PSP gives to the languages
local PSP_LANG = { JAPANESE = 0, FRENCH = 2, SPANISH = 3, GERMAN = 4, ITALIAN = 5, DUTCH = 6, PORTUGUESE = 7, PORTUGUESE_BR = 7, RUSSIAN = 8, KOREAN = 9, CHINESE_T = 10, CHINESE_S = 11 }

function psp_install(mount, obj)
	local title = plugin_title(obj)
	local clash = {}
	for i=1, #(obj.clash or {}) do
		local other = psp_find(obj.clash[i])
		if other and psp_state(mount,other) == "on" then clash[#clash+1] = other end
	end
	if #clash > 0 then
		local names = {}
		for i=1, #clash do names[i] = plugin_title(clash[i]) end
		if os.message(T("HUB_CLASH",title,table.concat(names,"\n")),1) != 1 then return false end
	end
	if obj.note then os.message(title.."\n\n"..T(obj.note)) end

	if not psp_asset(obj,obj.file,obj.path_url) then os.message(T("HUB_DOWNLOAD_FAILED",title,obj.file)) return false end
	local dir = psp_dir(mount,obj)
	if not put_file(psp_files..obj.file,dir) then os.message(T("HUB_COPY_FAILED",title,obj.file)) return false end
	for i=1, #(obj.with or {}) do
		local f = obj.with[i]
		if not psp_asset(obj,f) then os.message(T("HUB_DOWNLOAD_FAILED",title,f)) return false end
		-- settings the user already has are kept
		if files.ext(f):lower() == "prx" or not files.exists(dir..f) then
			if not put_file(psp_files..f,dir) then os.message(T("HUB_COPY_FAILED",title,f)) return false end
		end
	end
	-- its settings, when there are none yet: the language of the app
	if obj.lang and not files.exists(dir..obj.lang) then files.write(dir..obj.lang,tostring(PSP_LANG[__LANG] or 1)) end
	local half = vita_part(obj)
	if half and plugin_state(half) != "on" then
		if not plugins_installation(half,{ quiet = true, app = false }) then return false end
		change = true
		tai.sync()
	end
	for i=1, #clash do psp_remove(mount,clash[i]) end
	for k=1, #obj.txt do
		if not psp_set(mount,obj.txt[k],psp_line(obj,obj.file),true) then return false end
		for i=1, #(obj.with or {}) do
			if files.ext(obj.with[i]):lower() == "prx" then psp_set(mount,obj.txt[k],psp_line(obj,obj.with[i]),true) end
		end
	end
	return true
end

function psp_remove(mount, obj)
	local half = vita_part(obj)
	if half and plugin_state(half) != "off" then
		plugin_uninstall_record(half)
		change = true
		tai.sync()
	end
	for k=1, #PSP_TXT do
		if files.exists(psp_txt(mount,PSP_TXT[k])) then
			psp_set(mount,PSP_TXT[k],psp_line(obj,obj.file),nil)
			for i=1, #(obj.with or {}) do
				if files.ext(obj.with[i]):lower() == "prx" then psp_set(mount,PSP_TXT[k],psp_line(obj,obj.with[i]),nil) end
			end
		end
	end
	return true
end

-- Lines of the three files, also of plugins the list does not know
local function psp_lines(mount)
	local out = {}
	for k=1, #PSP_TXT do
		local lines = psp_read(mount,PSP_TXT[k])
		for i=1, #lines do
			if lines[i].path then
				local file = files.nopath(lines[i].path)
				local known = psp_find(file)
				local real = lines[i].path:lower():gsub("^ms0:/", mount.."pspemu/"):gsub("^ef0:/", mount.."pspemu/")
				out[#out+1] = { kind = PSP_TXT[k], path = lines[i].path, on = lines[i].on, exists = files.exists(real), known = known }
			end
		end
	end
	return out
end

-- ask: what to look for, when it comes from the search
function psp_menu(ask)
	local mount = 1
	if #PMounts == 0 then os.message(T("RT_NO_PSPEMU")) return end
	local tabs = { "ALL", "ON", "GAMES", "CONTROLS", "SYSTEM", "LINES" }
	local names = { T("HUB_CAT_ALL"), T("HUB_CAT_ON"), T("HUB_CAT_GAMES"), T("RT_RIGHT_STICK"), T("HUB_CAT_SYSTEM"), T("RT_PSP_FILES") }
	local tab, query, list, scroll, limit = 1, type(ask) == "string" and ask or "", {}, nil, 9
	local states = {}
	local function build(keep)
		local old = keep and scroll or nil
		list = {}
		if tabs[tab] == "LINES" then list = psp_lines(PMounts[mount])
		else
			for i=1, #psp_catalog do
				local p = psp_catalog[i]
				local ok = tab == 1 or p.cat == tabs[tab] or (tabs[tab] == "ON" and states[p.KEY] != "off")
				if ok and query != "" then ok = (p.name.." "..p.file.." "..(p.desc or "")):lower():find(query:lower(),1,true) != nil end
				if ok then list[#list+1] = p end
			end
		end
		scroll = newScroll(list,limit)
		if old and old.lim <= #list then scroll.sel, scroll.ini, scroll.lim = old.sel, old.ini, old.lim end
	end
	local function refresh()
		for i=1, #psp_catalog do states[psp_catalog[i].KEY] = psp_state(PMounts[mount],psp_catalog[i]) end
	end
	refresh()
	build()
	buttons.interval(10,6)
	while true do
		ui.read()
		local lines = tabs[tab] == "LINES"
		ui.header(T("RT_PSP_TITLE"), PMounts[mount].."pspemu   "..(#list > 0 and (scroll.sel.." / "..#list) or "0"))
		ui.tabs(58,names,tab)
		local y = 88
		for i=scroll.ini, scroll.lim do
			local p = list[i]
			if p then
				ui.row(10,y,932,36,i == scroll.sel)
				if lines then
					ui.led(33,y+18,not p.on and "idle" or p.exists and "on" or "part")
					screen.print(50,y+9,p.path,1.0,p.on and ui.text or ui.dim,0x0,__ALEFT,700)
					screen.print(925,y+10,p.kind..".txt",0.8,ui.dim,0x0,__ARIGHT)
				else
					local state = states[p.KEY]
					ui.led(33,y+18,state)
					local text, tint = state_text(state)
					screen.print(50,y+9,plugin_title(p),1.0,ui.text,0x0,__ALEFT,600)
					if state != "off" then ui.chip(932,y+10,text,0.75,tint,180) else screen.print(925,y+10,(p.v or "").."  "..plugin_day(p),0.8,ui.dim,0x0,__ARIGHT) end
				end
			end
			y += 38
		end
		ui.scrollbar(88,limit*38,scroll,limit)
		local p = list[scroll.sel]
		if not p then screen.print(480,230,T("HUB_EMPTY"),1.0,ui.text,0x0,__ACENTER)
		elseif lines then
			ui.desc(444,(p.known and plugin_title(p.known) or T("RT_UNKNOWN_PLUGIN"))..(p.exists and "" or "  -  "..LANGUAGE["MISSING_PLUGIN"]))
		else
			ui.desc(440,note_of(p) or p.desc,note_of(p) and ui.green or nil)
			screen.print(480,466,plugin_author(p)..(p.ids and "   "..p.ids or ""),0.8,ui.dim,0x0,__ACENTER,920)
		end
		screen.print(480,486,T("RT_PSP_RESTART"),0.8,ui.dim,0x0,__ACENTER)
		local keys = { {scancel,T("STRING_BACK")} }
		if p and lines then
			keys[2] = {saccept,p.on and T("HUB_TURN_OFF") or T("HUB_TURN_ON")}
			keys[3] = {__SQUARE,T("HUB_UNINSTALL")}
		elseif p then
			keys[2] = {saccept,states[p.KEY] == "off" and T("HUB_INSTALL") or T("HUB_ACTIONS")}
			if #PMounts > 1 then keys[3] = {__SQUARE,T("RT_STORAGE")} end
		end
		ui.footer(keys, not lines and T("HUB_SEARCH") or nil)
		screen.flip()

		if ui.up() then scroll:up() end
		if ui.down() then scroll:down() end
		if buttons.released.l or buttons.released.left then tab = (tab-2) % #tabs + 1 build()
		elseif buttons.released.r or buttons.released.right then tab = tab % #tabs + 1 build() end
		if buttons.start and not lines then
			local text = osk.init(T("HUB_SEARCH"),query)
			if text != nil then query = text build() end
		end
		if buttons.released.square and not lines and #PMounts > 1 then
			mount = mount % #PMounts + 1
			refresh()
			build()
		end
		if ui.cancel() then
			if query != "" then query = "" build() else return end
		end
		if p and buttons.released.square and lines then
			if os.message(p.path.."\n\n"..LANGUAGE["UNINSTALLP_QUESTION"],1) == 1 then psp_set(PMounts[mount],p.kind,p.path,nil) refresh() build(true) end
		end
		if p and buttons.accept then
			if lines then psp_set(PMounts[mount],p.kind,p.path,not p.on)
			else
				local what = 1
				if states[p.KEY] != "off" then what = popup_menu(plugin_title(p), { T("HUB_REINSTALL"), T("HUB_UNINSTALL"), T("RT_NOTE") }) end
				if what == 1 then
					if psp_install(PMounts[mount],p) then ui.say(plugin_title(p).."\n\n"..T("STRING_INSTALLED")) end
				elseif what == 3 then note_edit(p)
				elseif what == 2 and ui.sure(T("HUB_UNINSTALL"),plugin_title(p)) then
					psp_remove(PMounts[mount],p)
					ui.say(plugin_title(p).."\n\n"..T("STRING_UNINSTALLED"))
				end
			end
			refresh()
			build(true)
		end
		vol_mp3()
	end
end
