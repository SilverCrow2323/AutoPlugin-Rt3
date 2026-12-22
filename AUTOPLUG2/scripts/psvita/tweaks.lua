--[[
	AutoPlugin Rt - settings of single plugins, without editing files by hand.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

local function active(section, file) return tai.find(section, file) != nil end

local function next_of(list, value)
	for i=1, #list do if list[i] == value then return list[i % #list + 1] end end
	return list[1]
end

---------------------------------------------------------------- Sharpscale: ur0:data/sharpscale/config.bin
-- int mode, int psone_ar, bool bilinear, bool unlock_fb_size, 2 bytes of padding

local SHARP = "ur0:data/sharpscale/config.bin"

function sharp_read()
	local c = { mode = 1, ar = 1, bilinear = 0, unlock = 0 }
	local fp = files.exists(SHARP) and io.open(SHARP,"rb") or nil
	if fp then
		local d = fp:read(12) or ""
		fp:close()
		if #d == 12 and d:byte(1) < 4 and d:byte(5) < 3 and d:byte(9) < 2 and d:byte(10) < 2 then
			c = { mode = d:byte(1), ar = d:byte(5), bilinear = d:byte(9), unlock = d:byte(10) }
		end
	end
	return c
end

function sharp_write(c)
	files.mkdir("ur0:data/sharpscale/")
	local fp = io.open(SHARP,"wb")
	if not fp then os.message(T("RT_WRITE_FAILED",SHARP)) return false end
	fp:write(string.char(c.mode,0,0,0,c.ar,0,0,0,c.bilinear,c.unlock,0,0))
	fp:close()
	change = true
	return true
end

local function sharp_menu()
	local modes = { T("RT_SS_ORIGINAL"), T("RT_SS_INTEGER"), T("RT_SS_REAL"), T("RT_SS_FITTED") }
	local ratios = { T("RT_SS_PIXEL"), "4:3", "16:9" }
	ui.menu("Sharpscale", function ()
		local c = sharp_read()
		return {
			{ text = T("RT_SS_MODE"), value = modes[c.mode+1], desc = T("RT_SS_MODE_DESC"), funct = function () c.mode = (c.mode+1) % 4 sharp_write(c) end },
			{ text = T("RT_SS_PS1"), value = ratios[c.ar+1], desc = T("RT_SS_PS1_DESC"), funct = function () c.ar = (c.ar+1) % 3 sharp_write(c) end },
			{ text = T("RT_SS_FILTER"), value = c.bilinear == 1 and "Bilinear" or "Point", desc = T("RT_SS_FILTER_DESC"), funct = function () c.bilinear = 1-c.bilinear sharp_write(c) end },
			{ text = T("RT_SS_UNLOCK"), value = c.unlock == 1 and T("YES") or T("NO"), desc = T("RT_SS_UNLOCK_DESC"), funct = function () c.unlock = 1-c.unlock sharp_write(c) end },
		}
	end)
end

---------------------------------------------------------------- LiveArea wave (psp2wpp): ux0:data/waveparam.txt

local WAVE = "ux0:data/waveparam.txt"
local tint = { r = 0, g = 255, b = 204 }

-- Every colour keeps its brightness and takes the hue that was chosen
function wave_tint(text, r, g, b)
	local top = math.max(r,g,b,1)
	local k = { r = r/top, g = g/top, b = b/top }
	local light, out = {}, {}
	for line in (text:gsub("\r","").."\n"):gmatch("(.-)\n") do
		local head, name, ch, value = line:match("^(set_value%s+(%S+)%.([rgb])%s+)([%d%.%-]+)%s*$")
		if head and (name:find("color",1,true) or name:find("selecter",1,true)) then
			if ch == "r" then light = { out = {}, max = 0 } end
			light.max = math.max(light.max or 0, tonumber(value) or 0)
			light.out = light.out or {}
			out[#out+1] = { head = head, ch = ch, light = light }
		else out[#out+1] = line end
	end
	for i=1, #out do
		if type(out[i]) == "table" then out[i] = out[i].head..string.format("%.6f", out[i].light.max * k[out[i].ch]) end
	end
	return (table.concat(out,"\n"):gsub("\n+$","\n"))
end

local function wave_save(text)
	if files.exists(WAVE) and not files.exists(WAVE..".original") then files.write(WAVE..".original",files.read(WAVE)) end
	files.write(WAVE,text)
	if files.read(WAVE) != text then os.message(T("RT_WRITE_FAILED",WAVE)) return false end
	change = true
	ui.say(T("RT_SAVED"))
	return true
end

local function wave_menu()
	ui.menu(T("RT_WAVE"), function ()
		local items = { { text = T("RT_WAVE_CUSTOM"), value = string.format("#%02X%02X%02X",tint.r,tint.g,tint.b), desc = T("RT_WAVE_CUSTOM_DESC"), tint = color.new(tint.r,tint.g,tint.b),
			funct = function ()
				local text = osk.init(T("RT_WAVE_CUSTOM"),string.format("%02X%02X%02X",tint.r,tint.g,tint.b),6)
				local r, g, b = (text or ""):match("^#?(%x%x)(%x%x)(%x%x)$")
				if not r then return end
				tint = { r = tonumber(r,16), g = tonumber(g,16), b = tonumber(b,16) }
				wave_save(wave_tint(files.read("resources/waves/base.txt"),tint.r,tint.g,tint.b))
			end } }
		for i=1, #WAVES do
			items[#items+1] = { text = WAVES[i], desc = T("RT_WAVE_PRESET"), funct = function () wave_save(files.read("resources/waves/"..WAVES[i]:gsub(" ","_"):lower()..".txt")) end }
		end
		return items
	end)
end

---------------------------------------------------------------- "key = value" files

-- fields: { key, list of values, description }
local function values_menu(title, path, fields)
	local function get(text, key)
		return ("\n"..text):match("\n%s*"..key:gsub("%.","%%.").."%s*=%s*([^\r\n#]-)%s*[\r\n#]")
	end
	ui.menu(title, function ()
		local text = (files.exists(path) and files.read(path) or "")
		local items = {}
		for i=1, #fields do
			local key, list = fields[i][1], fields[i][2]
			local now = get(text.."\n",key)
			items[i] = { text = key, value = now or "-", desc = T(fields[i][3]),
				funct = function ()
					local new = next_of(list,now)
					local done, out = false, {}
					for line in (text:gsub("\r",""):gsub("\n+$","").."\n"):gmatch("(.-)\n") do
						if not done and line:match("^%s*"..key:gsub("%.","%%.").."%s*=") then line = key.." = "..new done = true end
						out[#out+1] = line
					end
					if not done then out[#out+1] = key.." = "..new end
					local result = table.concat(out,"\n").."\n"
					files.write(path,result)
					if files.read(path) == result then change = true else os.message(T("RT_WRITE_FAILED",path)) end
				end }
		end
		return items
	end)
end

local function range(a, b, step)
	local t = {}
	for i=a, b, step do t[#t+1] = tostring(i) end
	return t
end

local function bright_menu()
	values_menu("VitaBrightEX","ur0:tai/vitabrightex.cfg", {
		{ "night_mode_enabled", {"0","1"}, "RT_VB_NIGHT" }, { "night_mode_threshold", range(0,16,1), "RT_VB_LEVEL" },
		{ "color_r_bias", range(-32,32,4), "RT_VB_BIAS" }, { "color_g_bias", range(-32,32,4), "RT_VB_BIAS" }, { "color_b_bias", range(-32,32,4), "RT_VB_BIAS" },
		{ "oled_dim_workaround", {"1","0"}, "RT_VB_DIM" },
	})
end

local function cpu_menu()
	values_menu("CPU Tweaks","ur0:tai/cpu_tweaks.ini", {
		{ "enable", {"once","on","off"}, "RT_CPU_ENABLE" }, { "actlr.l2_prefetch_hint", {"on","off","keep"}, "RT_CPU_PREFETCH" },
		{ "pl310.data_prefetch", {"on","off","keep"}, "RT_CPU_PREFETCH" }, { "log", {"on","off"}, "RT_CPU_LOG" },
	})
end

---------------------------------------------------------------- the menus

-- Options of a plugin; when it is not installed the row leads to its install
local function tool(on, key, title, desc, funct)
	return { text = title, desc = desc, value = not on and T("HUB_STATE_OFF") or nil, tint = not on and ui.dim or nil,
		funct = on and funct or function ()
			for i=1, #plugins do if plugins[i].KEY == key then return plugin_action(plugins[i]) end end
		end }
end

function startup_menu()
	ui.menu(T("RT_S_START"), function ()
		return {
			{ head = T("RT_S_BOOT"), icon = ICON.start },
			{ text = T("RT_ANIM_TITLE"), desc = T("RT_ANIM_DESC"), funct = bootanim_menu },
			tool(active("main","custom_warning.suprx"),"INSTALLP_DESC_CUSTOMWARNING","Custom Warning",T("MENU_EXTRAS_CUSTOM_WARNING"),custom_warning),
			tool(active("main","AutoBoot.suprx"),"INSTALLP_DESC_AUTOBOOT",T("MENU_AUTOBOOT_TITLE"),T("MENU_EXTRAS_AUTOBOOT_DESC"),autoboot),
			{ head = "LiveArea", icon = ICON.home },
			tool(active("main","rtlivearea.suprx"),"INSTALLP_DESC_RTLIVEAREA",T("RT_LA_NAME"),T("RT_LA_DESC"),livearea_menu),
			tool(active("main","psp2wpp.suprx"),"INSTALLP_DESC_WAVE",T("RT_WAVE"),T("RT_WAVE_DESC"),wave_menu),
			tool(active("main","TrImpose.suprx"),"INSTALLP_DESC_TRIMPOSE","Transparent Impose",T("MENU_EXTRAS_TRANSP_IMPOSE"),custom_trimpose),
		}
	end)
end

function screen_menu()
	ui.menu(T("RT_S_SCREEN"), function ()
		return {
			{ head = T("HUB_CAT_SCREEN"), icon = ICON.screen },
			tool(active("KERNEL","sharpscale.skprx"),"INSTALLP_DESC_SHARPSCALE","Sharpscale",T("RT_SS_DESC"),sharp_menu),
			tool(files.exists("ur0:tai/vitabrightex.cfg"),"INSTALLP_DESC_VITABRIGHTEX","VitaBrightEX",T("RT_VB_DESC"),bright_menu),
			{ head = T("HUB_CAT_PERF"), icon = ICON.speed },
			tool(active("KERNEL","cpu_tweaks.skprx"),"INSTALLP_DESC_CPUTWEAKS","CPU Tweaks",T("RT_CPU_DESC"),cpu_menu),
		}
	end)
end
