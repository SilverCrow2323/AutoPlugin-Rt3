--[[
	AutoPlugin Rt - UMA0! Toolset: everything UMAO! does, without its app. What is on uma0:, its bubbles, its plugin.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
	The work on the files is done by resources/umao.suprx, made from the same sources as UMAO! (umao/engine, GPL-3.0).
	It is asked through files: ask.txt, answer.txt, now.txt while it works, stop.txt.
]]
local HOME, DATA = "ux0:data/AUTOPLUGRT/uma0/", "ux0:data/umadiver/"
local SETTINGS, PENDING = DATA.."settings.txt", "ux0:data/AUTOPLUGRT/pending.txt"
local PLUGIN, PLACE = "umabridge.skprx", "ur0:tai/umabridge.skprx"
local DIR = 0	-- kind: a folder of uma0:app. The others are discs and EBOOT.PBP
local LINK, REAL = 1, 2	-- bubble: starts from uma0, or is a whole copy on ux0
local TYPE = { [0] = "PS Vita", "Homebrew", "PSP", "PS1" }
local WHY = { [-100] = "RT_U0_E_SPACE", [-99] = "RT_U0_E_EXISTS", [-98] = "RT_U0_E_READ", [-97] = "RT_U0_E_WRITE", [-96] = "RT_U0_E_STOP", [-95] = "RT_U0_E_LAUNCHER",
	[-94] = "RT_U0_E_MODULE", [-93] = "RT_U0_E_NOID", [-92] = "RT_U0_E_SYSTEM", [-91] = "RT_U0_E_GAME" }
local S, items, running, number = {}, {}, false, 0

local function text_of(path) return files.exists(path) and files.read(path) or "" end
function restart_pending() files.mkdir("ux0:data/AUTOPLUGRT/") files.write(PENDING,tostring(os.time())) end

------------------------------------------------------------------ the engine
local function engine_start()
	if running then return true end
	files.mkdir("ux0:data/AUTOPLUGRT/") files.mkdir(HOME)
	for _, name in ipairs({ "ask.txt", "answer.txt", "now.txt", "stop.txt", "engine.txt" }) do files.delete(HOME..name) end
	number = os.time()
	local path = "ux0:app/"..os.titleid().."/resources/umao.suprx"
	if not files.exists(path) then path = "app0:resources/umao.suprx" end
	local ok, res = pcall(os.requireu,path)
	for _=1, 200 do
		if files.exists(HOME.."engine.txt") then running = true break end
		if not ok then break end
		os.delay(20)
	end
	if not running then rt_log("UMA0 engine: "..tostring(ok).." "..tostring(res)) end
	return running
end

-- Asks and waits. Gives back the number that says how it went, what was written with it, and its last lines. nil when nobody answers
local function ask(what, a, b, title, stop)
	number += 1
	files.delete(HOME.."now.txt")
	files.write(HOME.."ask.txt","ask "..number.."\n"..what.."\n"..(a and a.."\n" or "")..(b and b.."\n" or "").."END\n")
	local begun, moved, last, asked = os.clock(), os.clock(), "", false
	while true do
		os.delay(20)
		local t = text_of(HOME.."answer.txt")
		if t:match("^(%d+)\n") == tostring(number) and t:sub(-4) == "END\n" then
			local got, log = {}, t:match("\nlog\n(.*)\nEND\n$") or ""
			for k, v in ((t:match("^(.-)\nlog\n") or t).."\n"):gmatch("([%w_]+) ([^\n]+)\n") do got[k] = v end
			if title then buttons.read() buttons.interval(10,6) end
			return tonumber(t:match("^%d+\n(%-?%d+)\n")), got, log
		end
		local now = title and text_of(HOME.."now.txt") or ""
		if now != last then last, moved = now, os.clock() end
		if os.clock()-moved > (title and 180 or 30) then rt_log("UMA0 engine: no answer to "..what) return nil, {}, "" end
		if title and os.clock()-begun > 0.15 then
			power.tick(0)
			buttons.read()
			if stop and buttons.cancel and not asked then asked = true files.write(HOME.."stop.txt","stop "..number.."\n") end
			local done, all, file = now:match("^%d+\n(%d+)\n(%d+)\n([^\n]*)\nEND\n")
			ui.back()
			if stop then ui.footer({ {scancel,T("RT_U0_STOP")} }) end
			ui.wait(title,file or "",done and tonumber(all) > 0 and tonumber(done)/tonumber(all) or nil)
		end
	end
end
local function state()
	local r, got = ask("state")
	for k, v in pairs(got) do S[k] = tonumber(v) or v end
	return r
end
local function why(r, got)
	local text = T(WHY[r] or "RT_U0_E_SYSTEM")
	return text..((r == -92 or not WHY[r]) and "\n\n"..tostring(got and got.code or r) or "")
end

------------------------------------------------------------------ the memory that is there
-- kind: sony, sd, usb, int or other; gb: what is written on it
function uma_card()
	local d = files.exists("uma0:") and os.devinfo("uma0:")
	local max = d and tonumber(d.max) or 0
	if max <= 0 then return nil end
	local dev, ux0 = nil, nil
	local mem = sd_look().mem
	for i=1, #mem do if mem[i].name == "uma0" then dev = mem[i].dev elseif mem[i].name == "ux0" then ux0 = mem[i].dev end end
	-- nobody says what it is: the memory card is in and ux0 is another one, or something is plugged in the USB port
	if not dev then
		if files.exists("sdstor0:xmc-lp-ign-userext") and (ux0 == "GCD" or ux0 == "INT") then dev = "MCD"
		elseif files.exists("sdstor0:uma-lp-act-entire") then dev = "UMA" end
	end
	local gb = 1
	while gb*1000000000*1.06 < max do gb = gb*2 end
	return { kind = ({ MCD = "sony", GCD = "sd", UMA = "usb", INT = "int" })[dev] or "other", gb = gb, max = max, free = tonumber(d.free) or 0 }
end
local PICTURE = { sony = "sony", sd = "sd", usb = "usb", int = "other", other = "other" }
-- 92 x 108, with its size on the label
function uma_card_draw(c, x, y)
	local img = ui.picture("imgs/uma0/"..(c and PICTURE[c.kind] or "none")..".png",92,108)
	if img then img:blit(x,y) end
	if not c then return end
	local at = ({ sony = 46, sd = 42, usb = 52, other = 42 })[PICTURE[c.kind]]
	local size = c.gb > 99 and 1.15 or 1.45
	screen.print(x+46,y+at,tostring(c.gb),size*100/ui.size,color.white,0x0,__ACENTER)
	screen.print(x+46,y+at+28,"GB",0.8*100/ui.size,ui.cyan,0x0,__ACENTER)
end

------------------------------------------------------------------ what is on it
local sort, tab, query = 0, 1, ""
local function view_read()
	local by = {}
	for i=1, #items do by[items[i].path] = items[i] end
	for line in text_of(SETTINGS):gmatch("[^\r\n]+") do
		local fav, recent, path = line:match("^item (%d+) (%d+) (.+)$")
		if path and by[path] then by[path].fav, by[path].recent = fav == "1", tonumber(recent) end
		sort = tonumber(line:match("^sort (%d)$")) or sort
	end
end
-- The same file UMAO! uses, so that favourites are one list: what this page does not know stays as it is
local function view_keep()
	local out, done = { "sort "..sort }, {}
	for i=1, #items do
		local it = items[i]
		done[it.path] = true
		if it.fav or it.recent > 0 then out[#out+1] = "item "..(it.fav and 1 or 0).." "..it.recent.." "..it.path end
	end
	for line in text_of(SETTINGS):gmatch("[^\r\n]+") do
		local path = line:match("^item %d+ %d+ (.+)$")
		if not line:match("^sort ") and not (path and done[path]) then table.insert(out,path and #out+1 or 2,line) end
	end
	files.mkdir(DATA)
	files.write(SETTINGS,table.concat(out,"\n").."\n")
end
local function scan()
	local r = ask("scan",nil,nil,T("RT_U0_READING"))
	local list = text_of(HOME.."list.txt")
	if not r or r < 0 or list:sub(-4) != "END\n" then os.message(T("RT_U0_NOENGINE")) return false end
	items = {}
	for line in list:gmatch("[^\n]+") do
		local t, k, b, bid, id, ver, size, path, title = line:match("^(%d)\t(%d)\t(%d)\t(.-)\t(.-)\t(.-)\t(%-?%d+)\t(.-)\t(.*)$")
		if t then
			items[#items+1] = { type = tonumber(t), kind = tonumber(k), bubble = tonumber(b), bubble_id = bid, id = id, ver = ver, size = tonumber(size), path = path,
				title = title != "" and title or id, fav = false, recent = 0 }
		end
	end
	view_read()
	return true
end
local function refresh(it, got)
	if not got then local _, g = ask("refresh",it.path) got = g end
	it.bubble, it.bubble_id = tonumber(got.bubble) or it.bubble, got.bubble_id != "-" and got.bubble_id or ""
	it.look = nil
end
local function size_of(it)
	if it.size < 0 then it.size = am_size(it.path) end
	return it.size
end
-- Icons come one at a time, while no key is pressed: those of an encrypted game have to be opened by the system
local function cover(it, now)
	if it.cover == nil then
		local sum = 7
		for i=1, #it.path do sum = (sum*31+it.path:byte(i)) % 2147483647 end
		local own = it.kind == DIR and "ur0:appmeta/"..it.id.."/icon0.png" or nil
		local kept = HOME.."icons/"..sum..".png"
		if own and files.exists(own) then it.cover = own
		elseif files.exists(kept) then it.cover = kept
		elseif now then
			files.mkdir(HOME.."icons/")
			it.cover = ask("picture",it.path,kept) == 0 and kept or false
			return nil, true
		end
	end
	local wide = it.type >= 2
	return it.cover and ui.picture(it.cover,52,wide and it.type == 2 and 30 or 52)
end

------------------------------------------------------------------ before a game starts
-- Changes that count only from the next restart. The plugin of this page is turned on without one
local function changed_now()
	local list = session_changes()
	for i=1, #list do if files.nopath(list[i].path):lower() != PLUGIN or S.bridge != 1 then return true end end
	return #list == 0 and change == true
end
function uma_unsaved()
	if changed_now() then return true end
	local when = tonumber(text_of(PENDING):match("%d+"))
	return when != nil and S.up != nil and when > os.time()-S.up
end
local function restart_first(behind)
	if not uma_unsaved() then return true end
	local n = popup_menu(T("RT_U0_RESTART"),{ T("RT_RS_NOW"), T("RT_U0_ANYWAY") },behind)
	if n == 1 then change = true exit_bye_bye() end
	return n == 2
end
local function record() for i=1, #plugins do if plugins[i].path == PLUGIN then return plugins[i] end end end

-- In config.txt for good, and on at once: no restart
local function plugin_ready()
	state()
	if S.bridge == 1 then return true end
	if S.old == 1 then os.message(T("RT_U0_OLD")) return false end
	local obj = record()
	local look, was = obj and plugin_look(obj) or "off", change
	if look == "idle" then plugin_switch(obj) elseif look != "on" and (not obj or not plugins_installation(obj,{ quiet = true, app = false, setup = true })) then return false end
	if not files.exists(PLACE) then os.message(T("RT_WRITE_FAILED",PLACE)) return false end
	local r = ask("on",PLACE,nil,T("RT_U0_TURNING"))
	state()
	if S.bridge != 1 then os.message(T("RT_U0_NOT_ON",string.format("%08X",(r or -1) % 4294967296))) return false end
	-- written now, and no restart to ask for when the app closes: it is on already
	if change then tai.sync() change = was end
	if look != "on" then ui.say(T("RT_U0_IS_ON"),1200) end
	return true
end

local function make(it, full)
	if it.bubble != 0 then os.message(T(it.bubble == REAL and "RT_U0_REAL" or "RT_U0_LINK")) return false end
	if it.kind == DIR then
		local _, got = ask("size",it.path,full and "1" or "0",T("RT_U0_MEASURE"))
		if os.message(it.title.."\n\n"..T(full and "RT_U0_ASK_COPY" or "RT_U0_ASK_BUBBLE",am_text(tonumber(got.size)),am_text(tonumber(got.free))),1) != 1 then return false end
	else
		if S.psp != 0 then
			if os.message(T(WHY[S.psp] or "RT_U0_E_LAUNCHER").."\n\n"..T("RT_U0_TO_PSP"),1) == 1 then psp_home() state() end
			return false
		end
		if os.message(it.title.."\n\n"..T("RT_U0_ASK_PSP"),1) != 1 then return false end
	end
	buttons.homepopup(0)
	local r, got = ask("bubble",it.path,full and "1" or "0",T(full and "RT_U0_COPYING" or "RT_U0_MAKING"),it.kind == DIR)
	buttons.homepopup(1)
	refresh(it,r and got)
	-- the folders it was prepared in are empty, or hold an attempt that did not work
	if it.bubble != 0 or r == -96 then files.delete(DATA.."work") end
	if r != 0 then os.message(r and why(r,got) or T("RT_U0_NOENGINE")) return false end
	if got.note == "1" then os.message(T("RT_U0_NO_PATCH")) end
	return true
end

local function launch(id)
	if changed_now() then restart_pending() end
	if change or ReloadConfig then tai.sync() end
	game.launch(id)
end
local function start(it, behind)
	refresh(it)
	if it.kind != DIR then
		if S.psp != 0 then
			if os.message(T(WHY[S.psp] or "RT_U0_E_LAUNCHER").."\n\n"..T("RT_U0_TO_PSP"),1) == 1 then psp_home() state() end
			return
		end
	else
		if it.bubble == 0 and not make(it) then return end
		if it.bubble == REAL and ask("unmarked",it.path) == 1 and os.message(it.title.."\n\n"..T("RT_U0_ASK_MARK"),1) == 1 then
			local r, got = ask("mark",it.path)
			refresh(it,got)
			if r != 0 then os.message(T("RT_U0_E_WRITE")) return end
		end
		if it.bubble == LINK and not plugin_ready() then return end
	end
	if not restart_first(behind) then return end
	local most = 0
	for i=1, #items do most = math.max(most,items[i].recent) end
	it.recent = most+1
	view_keep()
	if it.kind != DIR then
		local r, got = ask("launch",it.path)
		if r != 0 then os.message(r and why(r,got) or T("RT_U0_NOENGINE")) return end
		launch(S.launcher)
	else
		if it.bubble == LINK then ask("started",it.id) end
		launch(it.id)
	end
end

------------------------------------------------------------------ is it all there
local VERDICT = { [0] = "RT_U0_V_GOOD", "RT_U0_V_GAME", "RT_U0_V_BUBBLE", "RT_U0_V_LICENCE", "RT_U0_V_UNKNOWN", "RT_U0_V_REFUSED" }
local function verdict(v) return T(VERDICT[v] or "RT_U0_V_UNKNOWN"), v == 0 and ui.green or v == 1 and ui.red or v == 5 and ui.cyan or ui.amber end
local function yes_no(v) v = tonumber(v) or -1 return v > 0 and T("YES") or v == 0 and T("NO") or "-" end
local function where(bits) bits = tonumber(bits) or 0 return bits == 3 and "ux0  uma0" or bits == 2 and "uma0" or bits == 1 and "ux0" or T("NO") end
local function check_text(it, v, c)
	return verdict(v).."\n\n"..it.id.."   eboot "..string.format("%08X",(tonumber(c.raw) or 0) % 4294967296).."  "..string.format("%08X",(tonumber(c.head) or 0) % 4294967296)
		.."   mount "..string.format("%08X",(tonumber(c.mount) or 0) % 4294967296).."   sce_pfs "..yes_no(c.pfs)
		.."\n"..T("RT_U0_SAME")..": eboot "..yes_no(c.same_eboot)..", sce_pfs "..yes_no(c.same_pfs)..", param "..yes_no(c.same_sfo)
		.."\n"..T("RT_U0_LICENCE")..": ux0 "..yes_no(c.licence)..", uma0 "..yes_no(c.work)..", "..yes_no(c.same_licence)
		.."\npatch "..where(c.patch).."   rePatch "..where(c.repatch)
end
local function write_again(it)
	if os.message(it.title.."\n\n"..T("RT_U0_AGAIN_D"),1) != 1 then return end
	local r, got = ask("again",it.path,nil,T("RT_U0_MAKING"),true)
	refresh(it,r and got)
	os.message(r == 0 and T("RT_U0_AGAIN_OK") or r and why(r,got) or T("RT_U0_NOENGINE"))
end
local function check(it)
	local v, c = ask("check",it.path,nil,T("RT_U0_CHECKING"))
	if not v then os.message(T("RT_U0_NOENGINE")) return end
	os.message(check_text(it,v,c))
	if v == 2 and it.bubble == LINK then write_again(it) end
end

local WHAT = { "RT_U0_W_FINE", "RT_U0_W_FINE", "RT_U0_W_BUSY", "RT_U0_W_GONE", "RT_U0_W_UX0", "RT_U0_W_UNSEEN", "RT_U0_W_DEAD" }
local function diagnosis()
	state()
	local w, got, log = ask("what")
	local id, last = got.id or "-", ""
	local list = files.exists("ux0:data") and files.listfiles("ux0:data") or {}
	for i=1, #list do if list[i].name:match("^psp2core%-") and list[i].name > last then last = list[i].name end end
	os.message("UMA0! Toolset   "..T("RT_U0_PLUGIN")..": "..T(S.bridge == 1 and "HUB_STATE_ON_SHORT" or "HUB_LINE_OFF").."   "..T(S.way == 2 and "RT_U0_WAY_B" or "RT_U0_WAY_A")
		.."\n"..(id != "-" and id..": " or "")..T(WHAT[w] or "RT_U0_W_NONE")..(last != "" and "\n"..last or "").."\n\n"..(log != "" and log or "log-2.txt: "..T("NO")))
	for i=1, #items do if items[i].kind == DIR and items[i].id == id then check(items[i]) return end end
end
-- The last game did not get its files: said once, the next time this page opens
local function after_a_game()
	local w, got = ask("what")
	if not w or w < 3 or ask("told","1") == 1 then return end
	if os.message((got.id or "").."\n\n"..T(WHAT[w]).."\n\n"..T("RT_U0_SEE"),1) == 1 then diagnosis() end
end

------------------------------------------------------------------ pages
local function bubble_text(it)
	if it.bubble == LINK then return T("RT_U0_LINK"), ui.green elseif it.bubble == REAL then return T("RT_U0_REAL"), ui.cyan end
	return T("RT_U0_NONE"), ui.dim
end
local function game_card(it, behind)
	ui.menu(it.title, function ()
		local out = { { head = T("HUB_ACTIONS"), icon = ICON.start } }
		local function add(t) out[#out+1] = t end
		add{ text = T("RT_U0_START"), icon = ICON.start, desc = T("RT_U0_START_D"), funct = function () start(it) end }
		if it.bubble == 0 then
			add{ text = T("RT_U0_MAKE"), icon = ICON.plus, desc = T("RT_U0_MAKE_D"), funct = function () if make(it) then os.message(T("RT_U0_MADE")) if it.kind == DIR then plugin_ready() end end end }
			if it.kind == DIR then add{ text = T("RT_U0_COPY"), icon = ICON.move, desc = T("RT_U0_COPY_D"), funct = function () if make(it,true) then os.message(T("RT_U0_COPIED")) end end } end
		end
		add{ text = T("RT_U0_FAV"), icon = ICON.essential, on = it.fav, desc = T("RT_U0_FAV_D"), funct = function () it.fav = not it.fav view_keep() end }
		if it.type == 0 then add{ text = T("RT_H_PLUGINS"), icon = ICON.vita, desc = T("RT_GAMES_DESC"), funct = function () game_page_of(it) end } end
		if it.kind == DIR then
			if not it.look then local v, c = ask("look",it.path,nil,T("RT_U0_CHECKING")) it.look = { v = v, c = c } end
			local v, c = it.look.v, it.look.c
			local said, tint = verdict(v)
			add{ head = T("RT_U0_CHECK"), icon = ICON.check }
			add{ text = T("RT_U0_CHECK_ALL"), icon = ICON.eye, desc = said, tint = tint, funct = function () check(it) end }
			if it.bubble == LINK then add{ text = T("RT_U0_AGAIN"), icon = ICON.refresh, desc = T("RT_U0_AGAIN_D"), funct = function () write_again(it) end } end
			add{ text = T("RT_U0_LOCKED"), value = yes_no(c.pfs), desc = T(S.way == 2 and "RT_U0_WAY_B_D" or "RT_U0_WAY_A_D") }
			if c.pfs == "1" or c.work == "1" or c.licence == "1" then add{ text = T("RT_U0_LICENCE"), value = c.licence == "1" and "ux0" or c.work == "1" and "uma0" or T("RT_JP_NONE") } end
			add{ text = "Patch", value = where(c.patch) }
			if (tonumber(c.repatch) or 0) > 0 then add{ text = "rePatch", value = where(c.repatch) } end
		else
			add{ head = T("RT_U0_CHECK"), icon = ICON.check }
			add{ text = "Adrenaline", icon = ICON.psp, value = T(S.psp == 0 and "RT_U0_READY" or "RT_JP_NONE"), tint = S.psp != 0 and ui.amber or nil, desc = S.psp != 0 and T(WHY[S.psp] or "RT_U0_E_LAUNCHER") or nil,
				funct = S.psp != 0 and function () psp_home() state() end or nil }
		end
		add{ head = T("HUB_DETAILS"), icon = ICON.file }
		add{ text = T("RT_U0_TYPE"), value = TYPE[it.type]..(it.id != "" and "   "..it.id or "") }
		local said, tint = bubble_text(it)
		add{ text = T("RT_U0_BUBBLE"), value = said..(it.bubble != 0 and it.kind != DIR and "   "..it.bubble_id or "") }
		if it.ver != "" then add{ text = T("RT_U0_VERSION"), value = it.ver } end
		add{ text = T("RT_U0_SIZE"), value = am_text(size_of(it)) }
		add{ text = T("RT_U0_PATH"), value = it.path, desc = it.path }
		return out
	end)
end

function uma_about() os.message(T("RT_U0_ABOUT"),nil,"UMA0! Toolset") end
local SORT = { [0] = "RT_U0_BY_NAME", "RT_U0_BY_RECENT", "RT_U0_BY_TYPE", "RT_U0_BY_SIZE" }
local function options(again)
	ui.menu("UMA0! Toolset", function ()
		local on, obj = S.bridge == 1, record()
		local sure = obj and plugin_look(obj) == "on"
		local names = {}
		for i=0, 3 do names[i+1] = T(SORT[i]) end
		return {
			{ head = T("RT_U0_ON_UMA0"), icon = ICON.vita },
			{ text = T("RT_U0_PLUGIN"), icon = ICON.start, value = T(on and sure and "HUB_STATE_ON_SHORT" or on and "RT_U0_TILL" or "HUB_LINE_OFF"), chip = on and sure and ui.green or ui.amber, desc = T("RT_U0_PLUGIN_D"), key = on and sure and T("HUB_DETAILS") or T("HUB_INSTALL"),
				funct = function () if on and sure then plugin_info(obj) elseif on then plugins_installation(obj,{ quiet = true, app = false, setup = true }) else plugin_ready() end state() end },
			{ text = T("RT_U0_LOCKED_G"), icon = ICON.lock, value = T(S.way == 2 and "RT_U0_WAY_B" or "RT_U0_WAY_A"), desc = T(S.way == 2 and "RT_U0_WAY_B_D" or "RT_U0_WAY_A_D"), key = T("RT_CHANGE"),
				funct = function () ask("way",S.way == 2 and "1" or "2") state() end },
			{ text = "SD2Vita", icon = ICON.memory, desc = T("RT_SD_MENU_DESC"), funct = sd2vita },
			{ head = T("RT_U0_LIST"), icon = ICON.list },
			{ text = T("HUB_SEARCH"), icon = ICON.search, value = query, desc = T("RT_U0_SEARCH_D"), funct = function () local t = osk.init(T("HUB_SEARCH"),query) if t != nil then query = t again() end end },
			{ text = T("RT_U0_SORT"), icon = ICON.sort, value = T(SORT[sort]), names = names, at = sort+1, desc = T("RT_U0_SORT_D"),
				step = function (by) sort = (sort+by) % 4 view_keep() again() end, pick = function (n) sort = n-1 view_keep() again() end },
			{ text = T("RT_U0_READ"), icon = ICON.refresh, desc = T("RT_U0_READ_D"), funct = function () if scan() then again() end end },
			{ head = T("RT_U0_HELP"), icon = ICON.guide },
			{ text = T("RT_U0_WHAT"), icon = ICON.guide, desc = T("RT_U0_LINE"), funct = uma_about },
			{ text = T("RT_U0_DIAG"), icon = ICON.log, desc = T("RT_U0_DIAG_D"), funct = diagnosis },
		}
	end)
end

-- The top of the page: which memory it is, and what this is for
local function top(c)
	draw.fillrect(20,54,920,126,ui.panel)
	ui.frame(20,54,920,126,ui.line)
	draw.fillrect(20,54,3,126,ui.cyan)
	uma_card_draw(c,34,63)
	local title = c and T("RT_U0_IS_"..c.kind:upper(),c.gb) or T("RT_U0_MISSING")
	screen.print(142,62,"uma0:   "..title,ui.fit_width("uma0:   "..title,ui.fit(1.05),560),c and ui.cyan or ui.amber,0x0,__ALEFT,560)
	if c then
		ui.chip(928,62,T(S.bridge == 1 and "RT_U0_P_ON" or "RT_U0_P_OFF"),0.8,S.bridge == 1 and ui.green or ui.amber,210)
		local part = math.min(math.max(1-c.free/c.max,0),1)
		draw.fillrect(142,160,420,10,ui.sel)
		draw.fillrect(142,160,math.floor(420*part),10,part > 0.95 and ui.red or ui.cyan)
		screen.print(576,154,T("RT_U0_FREE",am_text(c.free),am_text(c.max)),ui.fit(0.8),ui.dim,0x0,__ALEFT,350)
	end
	local text, size = T(c and "RT_U0_LINE" or "RT_U0_NO_UMA0"), ui.fit(0.85)
	local most = c and 64 or 84
	while size > 0.55 and #ui.lines(text,size,780)*math.floor(21*size*ui.size/100+0.5) > most do size -= 0.05 end
	ui.wrap(142,90,text,size,ui.text,__ALEFT,784)
end

function uma0_menu()
	ui.back()
	message_wait()
	local c = uma_card()
	if c then
		if not engine_start() then os.message(T("RT_U0_NOENGINE")) return end
		state()
		if not scan() then return end
		after_a_game()
	end
	local names, limit = {}, 4
	local list, scroll = {}, nil
	local function build(keep)
		local old = keep and scroll and list[scroll.sel]
		for t=1, 6 do
			local n = 0
			for i=1, #items do if t == 1 or t == 6 and items[i].fav or items[i].type == t-2 then n += 1 end end
			names[t] = (t == 1 and T("HUB_CAT_ALL") or t == 6 and T("RT_U0_FAVS") or TYPE[t-2]).."  "..n
		end
		list = {}
		for i=1, #items do
			local it = items[i]
			if (tab == 1 or tab == 6 and it.fav or it.type == tab-2) and (query == "" or (it.title.." "..it.id):lower():find(query:lower(),1,true)) then list[#list+1] = it end
		end
		if sort == 3 then for i=1, #list do if list[i].size < 0 then ui.tick(i,#list) size_of(list[i]) end end end
		table.sort(list, function (a, b)
			if sort == 1 and a.recent != b.recent then return a.recent > b.recent end
			if sort == 2 and a.type != b.type then return a.type < b.type end
			if sort == 3 and a.size != b.size then return a.size > b.size end
			local x, y = a.title:lower(), b.title:lower()
			if x != y then return x < y end
			return a.path < b.path
		end)
		scroll = newScroll(list,limit)
		for i=1, #list do if old and list[i] == old then for _=2, i do scroll:down() end end end
	end
	build()
	local still = 0
	local function paint()
		ui.header("UMA0! Toolset", #list > 0 and (scroll.sel.." / "..#list) or "0")
		top(c)
		if not c then return end
		ui.tabs(196,names,tab)
		local y = 226
		for i=scroll.ini, scroll.lim do
			local it = list[i]
			if it then
				draw.fillrect(20,y,920,60,ui.panel)
				ui.row(20,y,920,60,i == scroll.sel)
				local pic = cover(it) or ui.picture("imgs/nocover.png",52,52)
				if pic then pic:blit(32,y+(it.cover and it.type == 2 and 15 or 4)) end
				if it.fav then draw.fillrect(32,y+4,10,10,ui.magenta) end
				screen.print(100,y+7,it.title,1.0,ui.text,0x0,__ALEFT,600)
				local said, tint = bubble_text(it)
				ui.led(108,y+43,it.bubble == 0 and "off" or "on")
				screen.print(124,y+35,said,0.8,tint,0x0,__ALEFT,480)
				screen.print(925,y+8,TYPE[it.type],0.85,it.type == 0 and ui.cyan or it.type == 1 and ui.green or it.type == 2 and ui.magenta or ui.amber,0x0,__ARIGHT)
				screen.print(925,y+35,it.id..(it.ver != "" and "   "..it.ver or ""),0.8,ui.dim,0x0,__ARIGHT,300)
			end
			y += 64
		end
		ui.scrollbar(226,limit*64,scroll,limit)
		if #list == 0 then ui.wrap(480,300,T(#items == 0 and "RT_U0_EMPTY" or "RT_U0_NOTHING"),1.0,ui.text,__ACENTER,800) end
	end
	local function behind() paint() ui.footer({}) end
	buttons.interval(10,6)
	while true do
		ui.read()
		paint()
		if not c then ui.footer({ {scancel,T("STRING_BACK")}, {saccept,"SD2Vita"} })
		elseif #list == 0 then ui.footer({ {scancel,T("STRING_BACK")} },T("RT_U0_MENU"))
		else ui.footer({ {scancel,T("STRING_BACK")}, {saccept,T("RT_U0_START")}, {__TRIANGLE,T("HUB_ACTIONS")}, {__SQUARE,T("RT_U0_FAV")} },T("RT_U0_MENU")) end
		screen.flip()
		if ui.cancel() then
			if query != "" then query = "" build() else return end
		end
		if not c then
			if buttons.accept then sd2vita() return uma0_menu() end
		else
			local it = list[scroll.sel]
			local before = scroll.sel
			if ui.up() then scroll:up() end
			if ui.down() then scroll:down() end
			if buttons.released.l or buttons.released.left then tab = (tab-2) % 6 + 1 build() still = 0 end
			if buttons.released.r or buttons.released.right then tab = tab % 6 + 1 build() still = 0 end
			still = before == scroll.sel and still+1 or 0
			if still > 6 then
				for i=scroll.ini, scroll.lim do if list[i] and list[i].cover == nil then local _, asked = cover(list[i],true) if asked then break end end end
			end
			if it and buttons.accept then start(it,behind) state() build(true)
			elseif it and buttons.released.triangle then game_card(it) build(true)
			elseif it and buttons.released.square then it.fav = not it.fav view_keep() build(true)
			elseif buttons.start then options(function () build() end) build(true) c = uma_card() or c end
		end
		vol_mp3()
	end
end
