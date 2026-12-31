--[[
	AutoPlugin Rt - apps and installers (VPK).
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

dofile("plugins/apps.lua")

local function app_status(a)
	if not game.exists(a.id) then return nil end
	local d = game.details(a.id)
	return d and d.version or "?"
end

-- Installers that put an add-on in QuickMenuReborn
local APP_ADDON = { FTPV00001 = "INSTALLP_DESC_FTPFORVITA", CFNE00001 = "INSTALLP_DESC_CAFFEINE" }

function app_addon(a)
	for i=1, #plugins do if APP_ADDON[a.id] and plugins[i].KEY == APP_ADDON[a.id] then return plugins[i] end end
end
-- Active plugins that do not get along with what this one puts in, whichever of the two says so.
-- Gives back their names, then the files and the add-ons they are. See installer_fights for the ones that are not here
function installer_clashes(a)
	local names, lines, adds, own = {}, {}, {}, {}
	for i=1, #(a.plugs or {}) do own[a.plugs[i]:lower()] = true end
	local function add(file)
		file = file:lower()
		if own[file] or not plugin_file_active(file) then return end
		own[file] = true
		lines[#lines+1] = file
		names[#names+1] = file
	end
	for i=1, #(a.clash or {}) do add(a.clash[i]) end
	for i=1, #apps do
		local b = apps[i]
		if b != a and b.id != a.id then
			if a.one and b.one == a.one then for j=1, #(b.plugs or {}) do add(b.plugs[j]) end end
			for j=1, #(b.clash or {}) do
				if own[b.clash[j]:lower()] then for n=1, #(b.plugs or {}) do add(b.plugs[n]) end end
			end
		end
	end
	for i=1, #plugins do
		local p = plugins[i]
		local mine = false
		for j=1, #(a.plugs or {}) do if p.path and p.path:lower() == a.plugs[j]:lower() then mine = true end end
		if mine or p == app_addon(a) then
			local more, rivals = plugin_clashes(p), plugin_rivals(p)
			for j=1, #more do add(more[j]) end
			for j=1, #rivals do adds[#adds+1] = rivals[j] names[#names+1] = plugin_title(rivals[j]) end
		end
	end
	return names, lines, adds
end

-- Everything it is known to fight with, here or not: for its card
function installer_fights(a)
	local names, seen = {}, {}
	local function add(name) if name and not seen[name] then seen[name] = true names[#names+1] = name end end
	local own = {}
	for i=1, #(a.plugs or {}) do own[a.plugs[i]:lower()] = true end
	for i=1, #(a.clash or {}) do add(plugin_of(a.clash[i])) end
	for i=1, #apps do
		local b = apps[i]
		if b != a and b.id != a.id then
			if a.one and a.one == b.one then add(b.name) end
			for j=1, #(b.clash or {}) do if own[b.clash[j]:lower()] then add(b.name) end end
		end
	end
	for i=1, #plugins do
		for j=1, #(plugins[i].clash or {}) do if own[plugins[i].clash[j]:lower()] then add(plugin_title(plugins[i])) end end
		if plugins[i].path and own[plugins[i].path:lower()] then
			local more = plugin_fights(plugins[i])
			for j=1, #more do add(more[j]) end
		end
	end
	return names
end

function installer_maybes(a)
	local out, seen, own = {}, {}, { "app:"..a.id }
	for i=1, #(a.plugs or {}) do own[#own+1] = a.plugs[i] end
	for i=1, #own do
		local more = plugin_maybes(own[i])
		for j=1, #more do if not seen[more[j]] then seen[more[j]] = true out[#out+1] = more[j] end end
	end
	return out
end

-- The installer does not know what is already there: ask before two plugins fight
local function app_clash(a)
	local names, lines, adds = installer_clashes(a)
	if #names == 0 then return true end
	-- those that change the system files are taken away by their own installer, not by a line of config.txt
	if a.hand then return os.message(T("RT_IN_HAND",a.name,table.concat(names,"\n")),1) == 1 end
	if os.message(T("HUB_CLASH",a.name,table.concat(names,"\n")),1) != 1 then return false end
	for i=1, #adds do plugin_uninstall_record(adds[i]) end
	for i=1, #lines do plugin_drop(lines[i]) end
	tai.sync()
	change = true
	return true
end

function app_get(a)
	local pre = a.cat == "PREVIEW" and preview_read(a)
	if a.cat == "PREVIEW" and not pre then os.message(a.out and T("HUB_DOWNLOAD_FAILED",a.name,"GitHub") or T("RT_PRE_SOON",a.name)) return end
	if a.fw and device_wrong(a) then os.message(a.name.."\n\n"..T("HUB_ONLY_FW",table.concat(a.fw," / "),__VERSION)) return end
	if not app_clash(a) then return end
	local dir = "ux0:data/AUTOPLUGRT/vpks/"
	files.mkdir(dir)
	__file = a.name
	local vpk = dir..a.id..".vpk"
	-- the newest release first, then the one this list was tested with
	local new = pre or app_can_follow(a) and app_newest(a, true)
	local tag = new and new.tag
	local ok = new and http_file(new.file.url, vpk)
	if not ok and not pre then tag = a.url:match("/releases/download/([^/]+)/") end
	if not ok and not pre then ok = a.latest and http_file("https://github.com/"..a.repo.."/releases/latest/download/"..a.latest, vpk) end
	if not ok and not pre then ok = http_file(a.url, vpk) end
	if ok and not vpk_whole(vpk) then ok = false files.delete(vpk) end
	if not ok then os.message(T("HUB_DOWNLOAD_FAILED",a.name,pre and pre.file.name or files.nopath(a.url)))
	else
		__icon = image.load("imgs/apps/"..a.id..".png")
		if __icon then __icon:center() end
		game.install(vpk,false)
		__icon = nil
		if game.exists(a.id) then
			-- from now on it is kept up to date
			if tag then app_follow(a, tag) end
			-- a file of its own for each firmware, that goes in its folder
			if a.part then
				local tmp = "ux0:data/AUTOPLUGRT/"..a.part.name
				local from = a.part.url:gsub("%%f",__VERSION)
				files.mkdir(a.part.to)
				if http_file(from,tmp) then
					files.delete(a.part.to..a.part.name)
					files.move(tmp,a.part.to)
				end
				files.delete(tmp)
				if not files.exists(a.part.to..a.part.name) then os.message(T("HUB_DOWNLOAD_FAILED",a.name,a.part.name))
				-- the plugin that the app commands, when its author does not put it in
				elseif a.part.section and not plugin_file_active(a.part.name) then
					tai.put(a.part.section,a.part.to..a.part.name)
					tai.sync()
					change = true
				end
			end
			ui.say(a.name.."\n\n"..T("STRING_INSTALLED"))
			if a.needs then	-- an app without what it works on is of no use
				local fine, missing = pre_install(a)
				if not fine then os.message(T("HUB_DOWNLOAD_FAILED",a.name,missing)) end
				if change then tai.sync() end
			end
			if a.id == "PSPEMUCFW" and not pbp_there() and os.message(T("RT_PBP_ASK"),1) == 1 then download_pbp() end
		else os.message(T("RT_APP_FAILED",a.name)) end
	end
	files.delete(vpk)
	__file = ""
end

-- The PSP firmware that Adrenaline needs. Its own installer asks Sony for it; this is for when that fails
local PBP_URL = "http://de01.psp.update.playstation.org/update/psp/image/eu/2014_1212_6be8878f475ac5b1a499b95ab2f7d301/EBOOT.PBP"
local PBP_DIR = "ux0:app/PSPEMUCFW/"
function pbp_there()
	return files.exists(PBP_DIR.."661.PBP") or files.exists("ux0:data/PSPEMUCFW/661.PBP") or files.exists(PBP_DIR.."flash0") or files.exists("ux0:data/PSPEMUCFW/flash0")
end
function download_pbp()
	if not files.exists(PBP_DIR) then os.message(T("RT_PBP_NO_ADR")) return false end
	if pbp_there() and os.message(T("RT_PBP_THERE"),1) != 1 then return false end
	local tmp = "ux0:data/AUTOPLUGRT/661.PBP"
	__file = "661.PBP"
	local ok = http_file(PBP_URL, tmp)
	__file = ""
	-- a whole one starts like this and is over 20 MB; a web page of a provider doesn't
	local fp = ok and io.open(tmp,"rb")
	local head = fp and fp:read(4)
	if fp then fp:close() end
	if head != "\0PBP" or files.size(tmp) < 20*1024*1024 then
		files.delete(tmp)
		os.message(T("RT_PBP_FAILED"))
		return false
	end
	files.delete(PBP_DIR.."661.PBP")
	files.move(tmp,PBP_DIR)
	if not files.exists(PBP_DIR.."661.PBP") then os.message(T("RT_WRITE_FAILED",PBP_DIR.."661.PBP")) return false end
	os.message(T("RT_PBP_DONE"))
	return true
end

-- start: number of the tab to open on
function downloads(start)
	local tabs = { "ALL", "PLUGIN", "TOOL", "DEV", "STORE", "PREVIEW" }
	local names = { T("HUB_CAT_ALL"), T("RT_APPS_PLUGINS"), T("RT_APPS_TOOLS"), T("RT_APPS_DEV"), T("RT_APPS_STORE"), T("RT_APPS_PREVIEW") }
	if not lab_on() then tabs[#tabs], names[#names] = nil, nil end
	-- the previews, from what the thread left; asked now when it has left nothing
	local previews = {}
	local function look(ask)
		for i=1, #apps do
			local a = apps[i]
			if a.cat == "PREVIEW" then
				if ask and not files.exists(UPDATES..preview_name(a)) and wlan.isconnected() then
					local before = onNetGetFile
					onNetGetFile = nil
					preview_ask(a)
					onNetGetFile = before
				end
				previews[a.id] = preview_read(a)
			end
		end
	end
	look(lab_on())
	local tab, list, sel, top, status = tabs[start or 1] and start or 1, {}, 1, 0, {}
	local wide = 0	-- 1: the first of the list has a row of its own
	local function row_of(i) return i <= wide and 0 or wide + math.floor((i-1-wide)/3) end
	local function col_of(i) return i <= wide and 0 or (i-1-wide)%3 end
	local function build()
		list, sel, top = {}, 1, 0
		for i=1, #apps do
			local hidden = apps[i].lab and not lab_on() and not status[apps[i].id] or device_hides(apps[i])
			if (tab == 1 or apps[i].cat == tabs[tab]) and not hidden and not apps[i].top then list[#list+1] = apps[i] end
		end
		-- the one to show goes above all the others, as wide as the page
		wide = 0
		for i=1, #apps do
			if apps[i].top and wide == 0 and (tab == 1 or apps[i].cat == tabs[tab]) then wide = 1 table.insert(list,1,apps[i]) end
		end
	end
	local function refresh() for i=1, #apps do status[apps[i].id] = app_status(apps[i]) or false end end
	refresh()
	build()
	buttons.interval(10,6)
	local function paint()
		ui.header(T("RT_APPS"), sel.." / "..#list)
		ui.tabs(58,names,tab)
		-- three columns, three rows on screen
		local row = row_of(sel)
		if row < top then top = row elseif row > top+2 then top = row-2 end
		if wide == 1 and top == 0 then
			local a, on, pre = list[1], sel == 1, previews[list[1].id]
			draw.fillrect(20,92,920,108,on and ui.sel or ui.panel)
			draw.fillrect(20,92,6,108,ui.magenta)
			draw.rect(20,92,920,108,on and ui.cyan or ui.magenta)
			if on then draw.rect(21,93,918,106,ui.cyan) end
			input.spot(20,92,920,108,function () if sel == 1 then input.press("accept") else sel = 1 end end)
			local icon = ui.picture("imgs/apps/"..a.id..".png",80,80) or ui.picture("imgs/nocover.png",80,80)
			if icon then icon:blit(40,106) end
			ui.titled(136,104,a.name,1.35,ui.text,480,a.lab)
			screen.print(136,136,a.author,0.8,ui.cyan,0x0,__ALEFT,480)
			ui.wrap(136,158,T(a.desc),0.8,ui.dim,__ALEFT,560,2)
			ui.chip(928,104,T("RT_TOP"),0.75,ui.magenta,220)
			if status[a.id] and pre and app_followed(a) != pre.tag then ui.chip(928,166,T("RT_PRE_NEW",pre.tag),0.8,ui.magenta,220)
			elseif status[a.id] then ui.chip(928,166,T("RT_INSTALLED_V",status[a.id]),0.8,ui.green,220)
			else ui.chip(928,166,pre and pre.tag or a.out or "COMING SOON",0.8,(pre or a.out) and ui.green or ui.amber,220) end
		end
		for i=wide+1, #list do
		  if row_of(i) >= top and row_of(i) <= top+2 then
			local a = list[i]
			local x, y = 20 + col_of(i)*310, 92 + (row_of(i)-top)*116
			draw.fillrect(x,y,300,108,ui.panel)
			if i == sel then
				draw.fillrect(x,y,300,108,ui.sel)
				draw.rect(x,y,300,108,ui.cyan)
			else draw.rect(x,y,300,108,ui.line) end
			input.spot(x,y,300,108,function () if i == sel then input.press("accept") else sel = i end end)
			local icon = ui.picture("imgs/apps/"..a.id..".png",80,80) or ui.picture("imgs/nocover.png",80,80)
			if icon then icon:blit(x+12,y+14) end
			screen.print(x+104,y+18,a.name,0.95,ui.text,0x0,__ALEFT,186)
			screen.print(x+104,y+44,a.author,0.8,ui.dim,0x0,__ALEFT,186)
			local pre = previews[a.id]
			if a.lab then ui.dev(x+240,y+82) end
			if a.cat == "PREVIEW" and not status[a.id] then screen.print(x+104,y+74,pre and pre.tag or a.out or "COMING SOON",0.8,(pre or a.out) and ui.green or ui.amber,0x0,__ALEFT,130)
			elseif pre and status[a.id] and app_followed(a) != pre.tag then screen.print(x+104,y+74,T("RT_PRE_NEW",pre.tag),0.8,ui.green,0x0,__ALEFT,130)
			elseif status[a.id] then ui.chip(x+292,y+74,T("RT_INSTALLED_V",status[a.id]),0.75,ui.green,190)
			else ui.chip(x+292,y+74,T("HUB_STATE_OFF"),0.75,ui.dim,190) end
		  end
		end
		local a = list[sel]
		if a then ui.desc(462,T(a.desc)) end
		local keys = { {scancel,T("STRING_BACK")}, {saccept,T("RT_IN_CARD")} }
		if a and status[a.id] then keys[3] = {__SQUARE,T("RT_OPEN")} end
		ui.footer(keys)
	end
	while true do
		ui.read()
		paint()
		local a = list[sel]
		screen.flip()

		if buttons.left and sel > 1 then sel -= 1 end
		if buttons.right and sel < #list then sel += 1 end
		if ui.up() then
			if sel > wide+3 then sel -= 3 elseif sel > wide and wide == 1 then sel = 1 end
		end
		if ui.down() then
			if sel <= wide then sel = math.min(wide+1,#list)
			elseif sel+3 <= #list then sel += 3 elseif row_of(sel) < row_of(#list) then sel = #list end
		end
		if buttons.released.l then tab = (tab-2) % #tabs + 1 build() elseif buttons.released.r then tab = tab % #tabs + 1 build() end
		if ui.cancel() then return end
		if a and buttons.accept then
			local x, y, w = 20, 92, 920
			if sel > wide then x, y, w = 20+col_of(sel)*310, 92+(row_of(sel)-top)*116, 300 end
			local touched, last = app_card(a,{ x = x, y = y, w = w, h = 108, paint = function () ui.back() paint() end },list,sel)
			sel = last or sel
			if touched then refresh() end
		end
		if a and status[a.id] and buttons.released.square then app_launch(a) end
		vol_mp3()
	end
end
