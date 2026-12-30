--[[
	AutoPlugin Rt - SD2Vita: what this console has, which driver looks after it, and the settings of that driver.
	StorageMgr by CelesteBlue and Yoti, YAMT by SKGleba, Accessory Mount Plugin by RT-Online.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

local CONFIG = "ur0:tai/storage_config.txt"
local YAMT, YAMT_CFG = "ur0:tai/yamt.skprx", "ur0:tai/yamt.cfg"
local MOUNTS = { "none", "ux0", "uma0", "xmc0", "imc0", "grw0" }

------------------------------------------------------------------ what is here
-- storage_config.txt -> { GCD = "ux0", MCD = "uma0" }
function sd_config_read(text)
	local map = {}
	for dev, mount in (text or files.read(CONFIG) or ""):gmatch("(%u%u%u)%s*=%s*(%w+)") do map[dev] = mount end
	return map
end

-- The short settings of YAMT Lite: { on, ux0, uma0 }, 0 as the console does, 1 SD2Vita, 2 memory card, 3 internal. nil for the full version
function yamt_read()
	local raw = files.exists(YAMT_CFG) and files.read(YAMT_CFG,"rb") or nil
	if raw and #raw == 4 and raw:sub(1,1) == "4" then
		return { on = raw:sub(2,2) != "0", ux0 = tonumber(raw:sub(3,3)) or 0, uma0 = tonumber(raw:sub(4,4)) or 0 }
	end
	-- what the driver does by itself when nothing was ever saved
	if not raw and not tai.find("KERNEL","yamt_helper.skprx") then return { on = true, ux0 = 1, uma0 = 2 } end
	return nil
end
local function yamt_write(y)
	files.write(YAMT_CFG,"4"..(y.on and "1" or "0")..y.ux0..y.uma0,"wb")
	change = true
end

-- "on", "idle" (there but turned off) or "off"
function yamt_state()
	if not files.exists(YAMT) then return "off" end
	local boot = files.read(BOOT_CONFIG) or ""
	for line in (boot.."\n"):gmatch("(.-)\r?\n") do
		if line:match("^%s*%-%s*load%s+%S*yamt%.skprx") then
			local y = yamt_read()
			return (y and not y.on) and "idle" or "on"
		end
	end
	return "idle"
end

local function record(path)
	for i=1, #plugins do if plugins[i].path == path then return plugins[i] end end
end

-- A game card that is really in the slot: then the adapter is not
function sd_gamecard() return files.exists("gro0:") and os.devinfo("gro0:") != nil end

-- Everything that can be known without touching anything
function sd_look()
	local s = { mem = {}, map = nil, by = nil }
	s.model, s.fw = hw.model(), __VERSION
	s.enso = files.exists(BOOT_CONFIG)
	s.card = sd_gamecard()
	local mgr = record("storagemgr.skprx")
	s.storagemgr = mgr and plugin_look(mgr) or "off"
	s.yamt = yamt_state()
	s.psvsd = #tai.findALL("psvsd_settings.suprx") > 0 and "on" or "off"
	s.usbmc = (tai.find("KERNEL","usbmc.skprx") or tai.find("KERNEL","usbmcm.skprx")) and "on" or "off"
	s.gamesd = tai.find("KERNEL","gamesd.skprx") and "on" or "off"
	local from = {}	-- where each memory really is
	if s.storagemgr == "on" then
		for dev, mount in pairs(sd_config_read()) do from[mount] = dev end
		s.by = "StorageMgr"
	elseif s.yamt == "on" then
		local y, dev = yamt_read(), { "GCD", "MCD", "INT" }
		if y then from.ux0, from.uma0 = dev[y.ux0], dev[y.uma0] end
		s.by = "YAMT"
	elseif s.gamesd == "on" then from.ux0 = "GCD" s.by = "gamesd" end
	local list = { "ux0", "uma0", "imc0", "xmc0", "grw0", "ur0" }
	for i=1, #list do
		local d = files.exists(list[i]..":") and os.devinfo(list[i]..":")
		if d and (tonumber(d.max) or 0) > 0 then
			local max, free = tonumber(d.max), tonumber(d.free) or 0
			s.mem[#s.mem+1] = { name = list[i], max = max, free = free, dev = from[list[i]] or (list[i] == "ur0" and "SYS") or nil }
		end
	end
	s.clash = (s.storagemgr == "on" and 1 or 0) + (s.yamt == "on" and 1 or 0) + (s.gamesd == "on" and 1 or 0) > 1
	return s
end

-- The one to choose when there is none, for this console
function sd_best(s) return "storagemgr" end

local function dev_name(dev)
	if dev == "SYS" then return T("RT_SD_SYSTEM") end
	return dev and T("SD2VITA_"..dev.."_FRIENDLY") or T("RT_SD_AS_BORN")
end

------------------------------------------------------------------ StorageMgr
-- nil when it can be saved, or why not
function sd_config_wrong(map)
	local used = {}
	for _, mount in pairs(map) do
		if mount != "none" then
			if used[mount] then return T("RT_SD_TWICE",mount..":") end
			used[mount] = true
		end
	end
	if not used.ux0 then return T("RT_SD_NO_UX0") end
	return nil
end

local DEVICES = { "GCD", "MCD", "INT", "UMA" }
function sd_config_text(map)
	local text = ""
	for i=1, #DEVICES do
		local m = map[DEVICES[i]]
		if m and m != "none" then text = text..DEVICES[i].."="..m.."\n" end
	end
	return text
end

function sd_config_save(map)
	local before, text = files.read(CONFIG), sd_config_text(map)
	if before == text then return true end
	if before then files.write(CONFIG..".bak",before) end
	files.write(CONFIG,text)
	if files.read(CONFIG) != text then os.message(T("RT_WRITE_FAILED",CONFIG)) return false end
	change = true
	return true
end

-- Ready-made choices; the first is the usual one
local READY = {
	{ name = "RT_SD_P1", map = { GCD = "ux0", MCD = "uma0" } },
	{ name = "RT_SD_P2", map = { MCD = "ux0", GCD = "uma0" } },
	{ name = "RT_SD_P3", map = { GCD = "ux0", INT = "imc0", MCD = "uma0" } },
	{ name = "RT_SD_P4", map = { UMA = "ux0", MCD = "uma0" } },
}

function sd_config_editor()
	if not files.exists(CONFIG) then files.copy(plug("storage_config.txt"),"ur0:tai/") end
	local map, sel, ready = sd_config_read(), 1, 0
	local start = sd_config_text(map)
	buttons.interval(10,6)
	while true do
		ui.read()
		ui.header("StorageMgr", "storage_config.txt")
		screen.print(24,58,T("RT_SD_ED_DESC"),0.85,ui.dim,0x0,__ALEFT,900)
		for i=1, #DEVICES+1 do
			local y = 88 + (i-1)*46
			draw.fillrect(20,y,560,42,ui.panel)
			ui.row(20,y,560,42,i == sel)
			if i <= #DEVICES then
				local d = DEVICES[i]
				local m = map[d] or "none"
				screen.print(34,y+4,d,1.0,ui.cyan,0x0,__ALEFT)
				screen.print(34,y+23,T("SD2VITA_"..d.."_FRIENDLY"),0.7,ui.dim,0x0,__ALEFT,300)
				screen.print(566,y+4,m == "none" and T("MOUNT_NONE_FRIENDLY") or m..":",1.0,m == "none" and ui.dim or ui.text,0x0,__ARIGHT)
				if m != "none" then screen.print(566,y+23,T("MOUNT_"..m:upper().."_FRIENDLY"),0.7,ui.dim,0x0,__ARIGHT,220) end
			else
				screen.print(34,y+12,T("RT_SD_READY"),0.95,ui.amber,0x0,__ALEFT)
				screen.print(566,y+12,ready > 0 and T(READY[ready].name) or "<  >",0.8,ui.text,0x0,__ARIGHT,330)
			end
		end
		-- the file as it will be
		local text, wrong = sd_config_text(map), sd_config_wrong(map)
		draw.fillrect(596,88,344,226,ui.panel)
		ui.frame(596,88,344,226,wrong and ui.red or ui.line)
		screen.print(610,98,"ur0:tai/storage_config.txt",0.75,ui.dim,0x0,__ALEFT,316)
		local y = 126
		for line in text:gmatch("[^\n]+") do screen.print(610,y,line,1.0,ui.green,0x0,__ALEFT) y += 28 end
		if wrong then ui.wrap(24,336,wrong,0.95,ui.red,__ALEFT,910,3)
		else
			local what = map.GCD == "ux0" and "RT_SD_X1" or map.GCD and map.GCD != "none" and "RT_SD_X2" or "RT_SD_X3"
			local ty = 336 + ui.wrap(24,336,T(what),0.95,ui.text,__ALEFT,910,3) + 8
			if map.GCD == "ux0" then ui.wrap(24,ty,T("RT_SD_COPY"),0.85,ui.amber,__ALEFT,910,3) end
		end
		ui.footer({ {scancel,T("STRING_BACK")}, {saccept,T("RT_SD_CHANGE")}, {__SQUARE,T("RT_SD_SAVE")} }, T("RT_SD_BAK"))
		screen.flip()

		if ui.up() and sel > 1 then sel -= 1 end
		if ui.down() and sel <= #DEVICES then sel += 1 end
		local step = (buttons.right or buttons.accept) and 1 or buttons.left and -1 or 0
		if step != 0 then
			if sel <= #DEVICES then
				local at = 1
				for i=1, #MOUNTS do if MOUNTS[i] == (map[DEVICES[sel]] or "none") then at = i end end
				map[DEVICES[sel]] = MOUNTS[(at-1+step) % #MOUNTS + 1]
				ready = 0
			else
				ready = (math.max(ready,step > 0 and 0 or 1)-1+step) % #READY + 1
				map = {}
				for d, m in pairs(READY[ready].map) do map[d] = m end
			end
		end
		if buttons.start then
			local old = files.exists(CONFIG..".bak") and files.read(CONFIG..".bak")
			if old then map = sd_config_read(old) else os.message(T("RT_SD_NO_BAK")) end
		end
		if buttons.released.square then
			if wrong then os.message(wrong)
			elseif sd_config_save(map) then ui.say(T("SD2VITA_UPDATED_CONFIG")) return true end
		end
		if ui.cancel() then
			if text == start or os.message(T("RT_G_LEAVE"),1) == 1 then return false end
		end
		vol_mp3()
	end
end

local function storagemgr_install(s)
	if s.card then os.message(T("RT_SD_CARD_IN")) return end
	if os.message(T("RT_SD_ASK_MGR"),1) != 1 then return end
	if s.yamt == "on" and os.message(T("RT_SD_SWAP","YAMT","StorageMgr"),1) != 1 then return end
	-- without the driver nothing is written
	if not asset("plugins/storagemgr.skprx") then os.message(T("HUB_DOWNLOAD_FAILED","StorageMgr","storagemgr.skprx")) return end
	if not put_file(path_plugins.."storagemgr.skprx","ur0:tai/") then os.message(T("HUB_COPY_FAILED","StorageMgr","storagemgr.skprx")) return end
	if not files.exists(CONFIG) then files.copy(plug("storage_config.txt"),"ur0:tai/") end
	remove_line("gamesd.skprx")
	remove_line("usbmc.skprx")
	remove_line("usbmcm.skprx")
	if s.yamt == "on" then yamt_turn(false) end
	local mgr = record("storagemgr.skprx")
	if mgr then plugin_erase(mgr) end
	tai.put("KERNEL","ur0:tai/storagemgr.skprx",driver_position())
	change = true
	tai.sync()
	sd_config_editor()
	os.message(T("RT_SD_REBOOT"))
end

------------------------------------------------------------------ YAMT
-- The driver stays: only its switch changes, or its line in boot_config.txt for the full version
function yamt_turn(on)
	local y = yamt_read()
	if y then
		y.on = on
		yamt_write(y)
		if not on then return true end
	end
	return boot_set(YAMT, on)
end

function yamt_editor()
	local y = yamt_read()
	if not y then os.message(T("RT_SD_YAMT_FULL")) return end
	local names = { [0] = T("RT_SD_AS_BORN"), T("SD2VITA_GCD_FRIENDLY"), T("SD2VITA_MCD_FRIENDLY"), T("SD2VITA_INT_FRIENDLY") }
	ui.menu("YAMT", function ()
		local function one(key) return { text = key..":", value = names[y[key]], desc = T("RT_SD_YAMT_DESC"), funct = function ()
			y[key] = (y[key]+1) % 4
			-- one device cannot be in two places
			local other = key == "ux0" and "uma0" or "ux0"
			if y[key] != 0 and y[key] == y[other] then y[other] = 0 end
			yamt_write(y)
		end } end
		local on = yamt_state() == "on"
		return {
			{ text = T("RT_YM_ON"), desc = T("RT_YM_ON_D"), on = on, funct = function ()
				if on and os.message(T("RT_YM_OFF_ASK"),1) != 1 then return end
				yamt_turn(not on)
				y = yamt_read() or y
			end },
			one("ux0"), one("uma0"),
			{ text = T("RT_YM_SWAP"), desc = T("RT_SD_YAMT_DESC"), funct = function () if ui.sure(T("RT_YM_SWAP")) then y.ux0, y.uma0 = y.uma0, y.ux0 yamt_write(y) end end },
			{ text = T("RT_YM_BORN"), desc = T("RT_YM_BORN_D"), funct = function () if ui.sure(T("RT_YM_BORN"),T("RT_YM_BORN_D")) then y.ux0, y.uma0 = 1, 2 yamt_write(y) end end },
		}
	end)
end

local function app_of(id)
	for i=1, #apps do if apps[i].id == id then return apps[i] end end
end

local function yamt_install(s)
	if s.fw != "3.60" and s.fw != "3.65" then os.message(T("HUB_ONLY_FW","3.60 / 3.65",s.fw)) return end
	if not s.enso then os.message(T("RT_SD_NEEDS_ENSO")) return end
	if s.card then os.message(T("RT_SD_CARD_IN")) return end
	if os.message(T("RT_SD_ASK_YAMT"),1) != 1 then return end
	if s.storagemgr == "on" and os.message(T("RT_SD_SWAP","StorageMgr","YAMT"),1) != 1 then return end
	local a = app_of("SKGYAMT01")
	if not game.exists(a.id) then app_get(a) end
	if not game.exists(a.id) then return end
	-- two drivers together can leave the console without ux0
	remove_line("storagemgr.skprx")
	remove_line("gamesd.skprx")
	tai.sync()
	os.message(T("RT_SD_YAMT_GO"))
	game.launch(a.id)
end

------------------------------------------------------------------ the page
local function remove(title, work)
	if os.message(T("RT_SD_ASK_AWAY",title),1) != 1 then return end
	work()
	change = true
	os.message(T("RT_SD_REBOOT"))
end

local function choose(id, s)
	if id == "storagemgr" then
		if s.storagemgr == "off" then return storagemgr_install(s) end
		local n = popup_menu("StorageMgr",{ T("RT_SD_SET"), T(s.storagemgr == "idle" and "HUB_TURN_ON" or "HUB_TURN_OFF"), T("HUB_UNINSTALL") })
		if n == 1 then sd_config_editor()
		elseif n == 2 then plugin_switch(record("storagemgr.skprx"))
		elseif n == 3 then remove("StorageMgr", function () plugin_erase(record("storagemgr.skprx")) end) end
	elseif id == "yamt" then
		if not files.exists(YAMT) then return yamt_install(s) end
		local n = popup_menu("YAMT",{ T("RT_SD_SET"), T(s.yamt == "idle" and "HUB_TURN_ON" or "HUB_TURN_OFF"), T("RT_SD_YAMT_APP") })
		if n == 1 then yamt_editor()
		elseif n == 2 then
			if s.yamt == "idle" and s.storagemgr == "on" then os.message(T("RT_SD_ONE_ONLY","StorageMgr")) return end
			if s.yamt == "idle" or os.message(T("RT_SD_ASK_AWAY","YAMT"),1) == 1 then yamt_turn(s.yamt == "idle") change = true end
		elseif n == 3 then
			local a = app_of("SKGYAMT01")
			if not game.exists(a.id) then app_get(a) end
			if game.exists(a.id) then
				if change or ReloadConfig then tai.sync() end
				game.launch(a.id)
			end
		end
	elseif id == "psvsd" then
		local a = app_of("RTPSV0002")
		if not game.exists(a.id) then
			if os.message(T(a.warn),1) != 1 then return end
			app_get(a)
		end
		if game.exists(a.id) and os.message(T("RT_LAUNCH",a.name),1) == 1 then
			if change or ReloadConfig then tai.sync() end
			game.launch(a.id)
		end
	elseif id == "gamesd" then remove("gamesd", function () remove_line("gamesd.skprx") end)
	elseif id != "what" then plugin_info(record(id)) end
end

-- Of the plugins that cannot stay together one is chosen, or none
local SPEED = { "vitamemio_kernel.skprx", "storageturbo_kernel.skprx" }
local function pick_driver(id, s)
	if id == "yamt" and not files.exists(YAMT) then return yamt_install(s) end
	if id == "storagemgr" and s.storagemgr == "off" then return storagemgr_install(s) end
	local name = { storagemgr = "StorageMgr", yamt = "YAMT" }
	local other = s.storagemgr == "on" and "storagemgr" or s.yamt == "on" and "yamt" or s.gamesd == "on" and "gamesd" or nil
	if id == "none" then
		if not other or os.message(T("RT_SD_ASK_AWAY",name[other] or other),1) != 1 then return end
	elseif other and os.message(T("RT_SD_SWAP",name[other] or other,name[id]),1) != 1 then return end
	if s.gamesd == "on" then remove_line("gamesd.skprx") end
	if s.storagemgr == "on" and id != "storagemgr" then plugin_switch(record("storagemgr.skprx")) end
	if s.yamt == "on" and id != "yamt" then yamt_turn(false) end
	if id == "storagemgr" and s.storagemgr == "idle" then plugin_switch(record("storagemgr.skprx")) end
	if id == "yamt" and s.yamt == "idle" then yamt_turn(true) end
	change = true
	tai.sync()
	os.message(T("RT_SD_REBOOT"))
end
local function pick_speed(id)
	for i=1, #SPEED do
		local r = record(SPEED[i])
		if r and SPEED[i] != id and plugin_look(r) != "off" and plugin_look(r) != "idle" then plugin_switch(r) end
	end
	local r = id != "none" and record(id)
	if r then
		local look = plugin_look(r)
		if look == "idle" then plugin_switch(r) elseif look != "on" then plugins_installation(r) end
	end
	change = true
	tai.sync()
end

function sd2vita()
	ui.back()
	message_wait()
	local s, sel = sd_look(), nil
	local function build()
		local list = {
			{ id = "what", name = T("RT_SD_WHAT"), desc = T("RT_SD_WHAT_DESC").."\n\n"..T("RT_SD_PREPARE") },
			{ head = T("RT_SD_G_DRIVER"), rows = 3 },
			{ id = "storagemgr", of = "driver", name = "StorageMgr", state = s.storagemgr, desc = T("RT_SD_MGR_DESC") },
			{ id = "yamt", of = "driver", name = "YAMT", state = s.yamt, desc = T("RT_SD_YAMT_IS"), note = (not s.enso or (s.fw != "3.60" and s.fw != "3.65")) and T("RT_SD_NOT_HERE") or nil },
		}
		if s.gamesd == "on" then list[2].rows = 4 list[#list+1] = { id = "gamesd", of = "driver", name = "gamesd", state = "on", desc = T("RT_SD_GAMESD_IS") } end
		list[#list+1] = { id = "none", of = "driver", name = T("RT_SD_NOBODY"), chosen = s.storagemgr != "on" and s.yamt != "on" and s.gamesd != "on", desc = T("RT_SD_NOBODY_D") }
		list[#list+1] = { head = T("RT_SD_G_SPEED"), rows = 3 }
		local names, any = { "vita-memio", "Turbo Storage" }, false
		for i=1, #SPEED do
			local r = record(SPEED[i])
			local look = r and plugin_look(r) or "off"
			if look == "on" then any = true end
			if r then list[#list+1] = { id = SPEED[i], of = "speed", name = names[i], state = look, desc = r.desc.."\n"..T(i == 1 and "RT_G_MEMIO" or "RT_G_TURBOST") } end
		end
		list[#list+1] = { id = "none", of = "speed", name = T("RT_SD_NOBODY"), chosen = not any, desc = T("RT_SD_NOSPEED_D") }
		list[#list+1] = { head = T("RT_SD_G_MORE"), rows = 2 }
		list[#list+1] = { id = "psvsd", name = "Accessory Mount Plugin", state = s.psvsd, desc = T("RT_SD_PSVSD_IS") }
		local r = record("usbmc.skprx")
		if r then list[#list+1] = { id = "usbmc.skprx", name = "usbmc", state = plugin_look(r), desc = r.desc } end
		return list
	end
	local list = build()
	local none = s.by == nil
	-- on the one that is there, or on the one to choose
	for i=1, #list do if list[i].of == "driver" and (list[i].state == "on" or (none and list[i].id == sd_best(s))) then sel = sel or i end end
	sel = sel or 1
	buttons.interval(10,6)
	while true do
		ui.read()
		ui.header("SD2Vita", s.by or T("RT_SD_NONE"))
		-- this console
		draw.fillrect(20,56,440,440,ui.panel)
		ui.frame(20,56,440,440,ui.line)
		screen.print(34,66,s.model.."   "..s.fw.."   "..(s.enso and "Enso" or T("RT_SD_NO_ENSO")),0.9,ui.cyan,0x0,__ALEFT,412)
		screen.print(34,92,T("RT_SD_SLOT")..": "..(s.card and T("RT_SD_SLOT_GAME") or T("RT_SD_SLOT_FREE")),0.8,s.card and ui.amber or ui.dim,0x0,__ALEFT,412)
		local y = 122
		for i=1, math.min(#s.mem,5) do
			local m = s.mem[i]
			local used = 1-m.free/m.max
			screen.print(34,y,m.name..":",1.05,ui.text,0x0,__ALEFT)
			screen.print(110,y+3,dev_name(m.dev),0.8,m.dev == "GCD" and ui.green or ui.dim,0x0,__ALEFT,336)
			draw.fillrect(34,y+27,412,10,ui.sel)
			draw.fillrect(34,y+27,412*used,10,used > 0.92 and ui.red or m.dev == "GCD" and ui.green or ui.cyan)
			screen.print(446,y+41,T("RT_SD_FREE",am_text(m.free),am_text(m.max)),0.75,ui.dim,0x0,__ARIGHT,412)
			y += 70
		end
		if s.clash then ui.wrap(34,470,T("RT_SD_CLASH"),0.8,ui.red,__ALEFT,412,1) end
		-- what can look after it: a box for those that take each other's place, with a round mark for the chosen one
		local ry = 56
		for i=1, #list do
			local it = list[i]
			if it.head then
				ry += 4
				draw.fillrect(474,ry,466,24+it.rows*27,ui.panel)
				ui.frame(474,ry,466,24+it.rows*27,ui.line)
				screen.print(486,ry+5,it.head,ui.fit(0.75),ui.cyan,0x0,__ALEFT,440)
				ry += 23
			else
				ui.row(476,ry,462,26,i == sel)
				local on = it.state == "on" or it.chosen
				if it.of then
					ui.radio(494,ry+13,on)
				elseif it.state then ui.led(494,ry+13,it.state) end
				screen.print(512,ry+4,it.name,ui.fit(0.9),on and ui.green or ui.text,0x0,__ALEFT,240)
				if it.state and it.state != "off" then local tag, tint = state_text(it.state) ui.chip(934,ry+5,tag,0.65,tint,170)
				elseif none and it.of == "driver" and it.id == sd_best(s) then screen.print(930,ry+5,T("RT_G_BEST"),0.75,ui.magenta,0x0,__ARIGHT,170)
				elseif it.note then screen.print(930,ry+5,it.note,0.75,ui.dim,0x0,__ARIGHT,170) end
				ry += 27
			end
		end
		local top = ry+6
		draw.fillrect(474,top,466,496-top,ui.panel)
		ui.frame(474,top,466,496-top,ui.line)
		local it = list[sel]
		local size = 0.85
		while size > 0.5 and #ui.lines(it.desc or "",size,440)*math.floor(21*size*ui.size/100+0.5) > 482-top do size -= 0.05 end
		ui.wrap(488,top+8,it.desc or "",size,ui.text,__ALEFT,440)
		local keys = { {scancel,T("STRING_BACK")} }
		local chosen = it.state == "on" or it.chosen
		if it.of then
			if not chosen then keys[2] = {saccept,T("RT_SD_PICK")} end
			if it.state and it.state != "off" then keys[#keys+1] = {__TRIANGLE,T("RT_SD_SET")} end
		elseif it.id != "what" then keys[2] = {saccept,it.state == "off" and T("HUB_INSTALL") or T("HUB_ACTIONS")} end
		if s.storagemgr != "off" then keys[#keys+1] = {__SQUARE,"storage_config.txt"} end
		ui.footer(keys)
		screen.flip()

		if ui.up() then repeat sel = sel > 1 and sel-1 or #list until not list[sel].head end
		if ui.down() then repeat sel = sel < #list and sel+1 or 1 until not list[sel].head end
		if ui.cancel() then return end
		local did = false
		if buttons.accept and it.of then
			if chosen then
				if it.id != "none" then choose(it.id, s) did = true end
			elseif it.of == "driver" then pick_driver(it.id, s) did = true
			else pick_speed(it.id) did = true end
		elseif buttons.accept and it.id != "what" then choose(it.id, s) did = true
		elseif buttons.released.triangle and it.of and it.state and it.state != "off" then choose(it.id, s) did = true
		elseif buttons.released.square and s.storagemgr != "off" then sd_config_editor() did = true end
		if did then
			s = sd_look()
			list = build()
			none = s.by == nil
			sel = math.min(sel,#list)
		end
		vol_mp3()
	end
end
