--[[
	AutoPlugin Rt - boot animation (vita-bootanim by SKGleba) and boot sound.
	Plugins and presets from SPDW BootAnim 1.7.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

local ANIM, SOUND = "ur0:tai/boot.rcf", "ur0:data/vbam/boot.wav"
local KERNEL, SETTINGS, PLAYER = "ur0:tai/vbanim.skprx", "ur0:tai/vbanim.suprx", "ur0:tai/vbsound.suprx"
local FOLDERS = {
	rcf = { "resources/bootanim/", "ux0:app/SPDW00001/presets/", "ux0:data/vbam/anims/" },
	wav = { "resources/bootanim/", "ux0:app/SPDW00001/presets/", "ux0:data/vbam/sounds/" },
}

-- Copy under another name, in pieces: animations can be several MB
local function copy_as(src, dest)
	if src:sub(1,10) == "resources/" then asset(src:sub(11)) end
	local from = io.open(src,"rb")
	if not from then return false end
	local to = io.open(dest,"wb")
	if not to then from:close() return false end
	local ok = true
	while true do
		local part = from:read(65536)
		if not part then break end
		if not to:write(part) then ok = false break end
	end
	from:close()
	to:close()
	return ok and file_size(dest) == file_size(src)
end

local function choose(ext, title)
	local names, paths, sizes = {}, {}, {}
	for f=1, #FOLDERS[ext] do
		local list = files.exists(FOLDERS[ext][f]) and files.list(FOLDERS[ext][f]) or {}
		for i=1, #list do
			local name = list[i].name or ""
			if not list[i].directory and files.ext(name):lower() == ext then
				paths[#paths+1] = FOLDERS[ext][f]..name
				names[#paths] = name:gsub("%.%w+$",""):gsub("_"," ")
			end
		end
	end
	-- presets of the app that are still in the repository
	for rel, size in pairs(FILES) do
		if rel:sub(1,9) == "bootanim/" and files.ext(rel):lower() == ext and not files.exists("resources/"..rel) then
			paths[#paths+1] = "resources/"..rel
			names[#paths] = files.nopath(rel):gsub("%.%w+$",""):gsub("_"," ")
			sizes[#paths] = size
		end
	end
	if #paths == 0 then os.message(T("RT_ANIM_NONE")) return nil end
	local picked = nil
	local items = {}
	for i=1, #paths do items[i] = { text = names[i], desc = paths[i], value = files.sizeformat(sizes[i] or file_size(paths[i])), index = i } end
	-- a list of its own, because the choice closes it
	local scroll = newScroll(items,9)
	buttons.interval(10,6)
	while true do
		ui.read()
		ui.header(title)
		local y = 66
		for i=scroll.ini, scroll.lim do
			if items[i] then
				ui.row(20,y,920,38,i == scroll.sel)
				screen.print(40,y+10,items[i].text,1.0,ui.text,0x0,__ALEFT,640)
				screen.print(925,y+11,items[i].value,0.85,ui.dim,0x0,__ARIGHT)
			end
			y += 42
		end
		ui.scrollbar(66,9*42,scroll,9)
		ui.desc(466,items[scroll.sel].desc)
		local heard = ext == "wav" and sound_playing() == paths[scroll.sel]
		ui.footer({ {scancel,T("STRING_BACK")}, {saccept,T("RT_USE")}, {__SQUARE,T(heard and "RT_PLAY_STOP" or "RT_PLAY")} })
		screen.flip()
		if ui.up() then scroll:up() end
		if ui.down() then scroll:down() end
		if buttons.cancel then sound_stop() return nil end
		if buttons.accept then sound_stop() return paths[scroll.sel] end
		if buttons.released.square then
			if ext == "rcf" then anim_preview(paths[scroll.sel]) buttons.interval(10,6)
			elseif heard then sound_stop()
			elseif not sound_play(paths[scroll.sel]) then os.message(T("RT_PLAY_FAILED",files.nopath(paths[scroll.sel]))) end
		end
		vol_mp3()
	end
end

local function boot_state(path)
	local lines = boot_read() or {}
	for i=1, #lines do
		local p, on = boot_plugin(lines[i])
		if p and p:lower() == path:lower() then return on end
	end
	return false
end

local function anim_on() return boot_state(KERNEL) and files.exists(KERNEL) end
local function sound_on() return tai.find("main","vbsound.suprx") != nil and files.exists(SOUND) end

local function failed(file) os.message(T("HUB_COPY_FAILED",T("RT_ANIM"),file)) return false end

function anim_enable(src)
	if not files.exists(BOOT_CONFIG) then os.message(T("RT_BOOT_NONE")) return false end
	-- two plugins drawing on the same screen while the Vita starts
	if tai.find("KERNEL","custom_boot_splash.skprx") then
		if os.message(T("HUB_CLASH",T("RT_ANIM"),"custom_boot_splash.skprx"),1) != 1 then return false end
	end
	if src then
		if files.exists(ANIM) then copy_as(ANIM,ANIM..".bak") end
		if not copy_as(src,ANIM) then
			if files.exists(ANIM..".bak") then copy_as(ANIM..".bak",ANIM) end
			return failed(files.nopath(src))
		end
	elseif not files.exists(ANIM) then os.message(T("RT_ANIM_CHOOSE_FIRST")) return false end
	if not put_file(plug("vbanim.skprx"),path_tai) then return failed("vbanim.skprx") end
	if not put_file(plug("vbanim.suprx"),path_tai) then return failed("vbanim.suprx") end
	if not anim_on() and not boot_set(KERNEL,true) then return false end
	remove_line("custom_boot_splash.skprx")
	plugin_put_line("NPXS10015",SETTINGS)
	change = true
	return true
end

function anim_disable()
	if boot_state(KERNEL) and not boot_set(KERNEL,nil) then return false end
	remove_line("vbanim.suprx")
	change = true
	return true
end

function sound_enable(src)
	files.mkdir("ur0:data/vbam/")
	if src then
		if src:sub(1,10) == "resources/" then asset(src:sub(11)) end
		if not files.exists(src) then return failed(files.nopath(src)) end
		if file_size(src) > 1048576 then os.message(T("RT_SOUND_BIG")) return false end
		if not copy_as(src,SOUND) then return failed(files.nopath(src)) end
	elseif not files.exists(SOUND) then os.message(T("RT_ANIM_CHOOSE_FIRST")) return false end
	if not put_file(plug("vbsound.suprx"),path_tai) then return failed("vbsound.suprx") end
	remove_line("bootsound.suprx")
	plugin_put_line("main",PLAYER)
	change = true
	return true
end

function sound_disable()
	remove_line("vbsound.suprx")
	change = true
	return true
end

function bootanim_menu()
	ui.menu(T("RT_ANIM_TITLE"), function ()
		local a, s = anim_on(), sound_on()
		return {
			{ text = T("RT_PLAY_ALL"), desc = T("RT_PLAY_ALL_DESC"), funct = function () boot_preview(a and ANIM or nil, s and SOUND or nil) end },
			{ head = T("RT_ANIM"), icon = ICON.start },
			{ text = T("HUB_STATE"), value = a and T("HUB_STATE_ON_SHORT") or T("HUB_LINE_OFF"), desc = T("RT_ANIM_DESC"),
				funct = function () if a then anim_disable() else anim_enable() end end },
			{ text = T("RT_ANIM_CHOOSE"), desc = T("RT_ANIM_CHOOSE_DESC"),
				funct = function ()
					local src = choose("rcf",T("RT_ANIM_CHOOSE"))
					if src and anim_enable(src) then ui.say(T("RT_ANIM_DONE"),1400) end
				end },
			{ head = T("RT_SOUND"), icon = ICON.sound },
			{ text = T("HUB_STATE"), value = s and T("HUB_STATE_ON_SHORT") or T("HUB_LINE_OFF"), desc = T("RT_SOUND_DESC"),
				funct = function () if s then sound_disable() else sound_enable() end end },
			{ text = T("RT_SOUND_CHOOSE"), desc = T("RT_SOUND_CHOOSE_DESC"),
				funct = function ()
					local src = choose("wav",T("RT_SOUND_CHOOSE"))
					if src and sound_enable(src) then ui.say(T("RT_ANIM_DONE"),1400) end
				end },
			{ head = T("HUB_CAT_SCREEN"), icon = ICON.screen },
			{ text = T("CUSTOMBOOTSPLASH_TITLE"), desc = T("MENU_EXTRAS_CONVERT_BOOTSPLASH"), funct = customimgsplash },
		}
	end)
end
