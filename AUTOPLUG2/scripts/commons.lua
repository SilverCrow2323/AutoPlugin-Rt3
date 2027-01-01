--[[ 
	Autoinstall plugin

	Licensed by Creative Commons Attribution-ShareAlike 4.0
	http://creativecommons.org/licenses/by-sa/4.0/
	
	Dev: TheHeroeGAC
	Designed By Gdljjrod & DevDavisNunez.
	Collaborators: BaltazaR4 & Wzjk.
]]

SYMBOL_SQUARE	= string.char(0xe2)..string.char(0x96)..string.char(0xa1)
SYMBOL_TRIANGLE	= string.char(0xe2)..string.char(0x96)..string.char(0xb3)
SYMBOL_CROSS	= string.char(0xe2)..string.char(0x95)..string.char(0xb3)
SYMBOL_CIRCLE	= string.char(0xe2)..string.char(0x97)..string.char(0x8b)

change,ReloadConfig = false,false

-- The PS button waits only while config.txt is not the one found at the start: the app has to be left with
-- its own key then, which writes the file and restarts. Any other change leaves the button alone.
CONFIG_START = nil
local ps_wait, ps_locked = 0, nil
function config_touched()
	if not (change or ReloadConfig) or not CONFIG_START or not tai or type(tai.raw) != "table" then return false end
	return table.concat(tai.raw,"\n") != CONFIG_START
end
function ps_button()
	ps_wait = ps_wait - 1
	if ps_wait > 0 then return end
	ps_wait = 15
	local lock = config_touched()
	if lock != ps_locked or not lock then buttons.homepopup(lock and 0 or 1) end
	ps_locked = lock
end

--snd:vol
vol = 0
if snd then vol = snd:vol() end
function vol_mp3()

	-- the music, with the right stick to the sides: up and down it runs along the lists
	if snd then
		if (buttons.analogrx or 0) > 60 then vol+=1 elseif (buttons.analogrx or 0) < -60 then vol-=1 end
		if vol < 0 then vol = 0 end
		if vol > 100 then vol = 100 end
		snd:vol(vol)

		--if buttons.analogrx < -60 or buttons.analogrx > 60 then snd:pause() end
	end

end

function exit_bye_bye()
--[[
--	tai.sync("ux0:config_test.txt") --Write Test---------------------------------------
	--os.message("bye")
	error("usb error")
	os.exit()
]]
	-- opening and closing the app never writes config.txt
	if change or ReloadConfig then
		tai.sync()
		-- the last look before the restart: plugins that fight each other, and lines that would stop the start
		if conflicts_exit then
			rt_trail("Exit: conflicts")
			local ok, why = pcall(conflicts_exit)
			if not ok then rt_log("ERROR conflicts_exit "..tostring(why)) end
			change = true
			tai.sync()
		end
	end
	rt_trail("Exit")
	if net_close then net_close() end
	rt_trail_end()

	if change then ReloadConfig = false end

	if ReloadConfig then
		if os.taicfgreload() != 1 then change = true else os.message(LANGUAGE["STRINGS_CONFIG_SUCCESS"]) end
	end

	if change then
		-- until the console restarts: UMA0! Toolset says it before it starts a game
		if restart_pending and #session_changes() > 0 then restart_pending() end
		os.delay(250)
		-- how to get out of a start that does not end, said while it can still be read
		local ok, now = true, true
		if restart_page then ok, now = pcall(restart_page) end
		if not restart_page or not ok then
			rt_log("ERROR restart_page "..tostring(now))
			os.dialog(T("RT_WARN_3"), LANGUAGE["STRING_PSVITA_RESTART"])
			now = true
		end
		buttons.homepopup(1)
		if now then
			-- the console closes the apps by itself while it goes down: one that leaves in the middle of it may be why
			-- some only turned off. So this one asks and then stays here, doing nothing
			if ui and ui.wait then for i=1, 2 do ui.back() ui.wait(T("RT_RS_GOING"),T("RT_RS_GOING_D")) screen.flip() end end
			os.delay(400)
			power.restart()
			os.delay(15000)
			os.message(T("RT_RS_HAND"))
		end
	end

	os.delay(250)
	buttons.homepopup(1)
	os.exit()
end

__file = ""
-- ONElua calls these while it downloads, installs and unpacks. The box is ui.wait
function onNetGetFile(size,written,speed)
	ui.back()
	local many = (size or 0) > 0
	ui.wait(tostring(__file or ""), tostring(files.sizeformat(written or 0))..(many and " / "..tostring(files.sizeformat(size)) or ""), many and written/size or nil)
	-- the downloads that start by themselves can be put off
	if __later then
		buttons.read()
		if buttons.cancel then __later = "stop" return 0 end
	end
	return 1
end

__icon = nil
function onAppInstall(step, size_argv, written, file, totalsize, totalwritten)
	if step == 2 then return 10 end -- Warning Vpk confirmation!
	ui.back()
	if __icon then __icon:blit(480,60) end
	if step == 1 then ui.wait(LANGUAGE["UPDATER_SEARCH_UNSAFE_VPK"], tostring(__file or ""))
	elseif step == 3 then ui.wait(LANGUAGE["UPDATER_UNPACK_VPK"], tostring(file or ""), (totalsize or 0) > 0 and totalwritten/totalsize or nil)
	elseif step == 4 then ui.wait(LANGUAGE["UPDATER_INSTALLING"], tostring(__file or "")) end
end

function onExtractFiles(size,written,file,totalsize,totalwritten)
	ui.back()
	local part = (totalsize or 0) > 0 and (totalwritten or 0)/totalsize or (size or 0) > 0 and (written or 0)/size or nil
	ui.wait(LANGUAGE["STRING_PLEASE_WAIT"], tostring(file or ""), part)
	buttons.read()
	return 1
end

function write_config()
	ini.write(__PATH_INI,"UPDATE","update",__UPDATE)
	ini.write(__PATH_INI,"LANGUAGE","lang",__LANG)
	ini.write(__PATH_INI,"FONT","font",__FONT)
	ini.write(__PATH_INI,"TAI","auto",__AUTO)
end

function draw.offsetgradrect(x,y,sx,sy,c1,c2,c3,c4,offset)
	local sizey = sy/2
		draw.gradrect(x,y,sx,sizey + offset,c1,c2,c3,c4)
			draw.gradrect(x,y + sizey - offset,sx,sizey + offset,c3,c4,c1,c2)
end

-- Over what is on the screen. The percentage shows when ui.step says how much there is to do
function message_wait(message,noflip) ui.wait(message or LANGUAGE["STRING_PLEASE_WAIT"], nil, nil, noflip) end

--Variables Universales
path_plugins = "resources/plugins/"
path_tai = "ur0:tai/"
__VERSION = tostring(os.swversion())

--Buttons Assign
__TRIANGLE,__SQUARE = 2,3
saccept,scancel = 1,0
if buttons.assign()==0 then
	saccept,scancel = 0,1
end

PMounts = {}
function check_mounts ()
	local partitions = { "ux0:", "ur0:", "uma0:", "imc0:", "xmc0:" }

	for i=1,#partitions do
		if files.exists(partitions[i]) then
			local device_info = os.devinfo(partitions[i])
			if device_info then
				files.mkdir(partitions[i].."pspemu/seplugins/")
				table.insert(PMounts,partitions[i])
			end
		end
	end
end
check_mounts ()

-- What this console is. Settings can say another model: the list, the installs and the pictures follow it.
-- The firmware is always the real one: a kernel plugin made for another can stop the start
DEVICES = { "Vita Fat", "Vita Slim", "PlayStation TV" }
DEVICE_NAMES = { ["Vita Fat"] = "PS Vita 1000 (OLED)", ["Vita Slim"] = "PS Vita 2000 (LCD)", ["PlayStation TV"] = "PlayStation TV" }
device_real = device_real or hw.model
local device_said = ini.read(__PATH_INI,"DEVICE","model","")
function hw.model() return device_said != "" and device_said or device_real() end
function device_choice() return device_said end
function device_set(model)
	device_said = model or ""
	ini.write(__PATH_INI,"DEVICE","model",device_said)
	if ui and ui.device_forget then ui.device_forget() end
	if groups_build then groups_build() end
end
local device_filter = ini.read(__PATH_INI,"DEVICE","filter","1") == "1"
function device_filtered() return device_filter end
function device_filter_set(on)
	device_filter = on
	ini.write(__PATH_INI,"DEVICE","filter",on and "1" or "0")
	groups_build()
end
-- Made for another model or firmware than this one. The limits are in the lists: hw and fw stop the install,
-- made only says for which console it was thought
function device_wrong(obj)
	local model = hw.model()
	if obj.hw and obj.hw != model or obj.made and obj.made != model then return true end
	if obj.path then
		if model == "PlayStation TV" and obj.path:lower():find("udcd_uvc",1,true) then return true end
		if obj.path == "pspemu-colour-crunch.skprx" and model != "Vita Slim" then return true end
	end
	for i=1, #(obj.fw or {}) do if obj.fw[i] == __VERSION then return false end end
	return obj.fw != nil
end
-- What is installed always shows, also when it is not for this console: there it can be taken away
function device_hides(obj)
	if not device_filter or obj.isgroup or not device_wrong(obj) then return false end
	if obj.path then return plugin_look == nil or plugin_look(obj) == "off" end
	return not game.exists(obj.id)
end
function device_hidden()
	local n = 0
	for i=1, #plugins do if not plugins[i].REMOVE and device_hides(plugins[i]) then n += 1 end end
	for i=1, #apps do if device_hides(apps[i]) then n += 1 end end
	return n
end
