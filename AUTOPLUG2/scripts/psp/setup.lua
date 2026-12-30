--[[
	AutoPlugin Rt - the PSP side made ready in one go: the Adrenaline that one wants with what goes with it, the bubble
	booter that fits the Adrenaline that is there, and the files with which Adrenaline 8 starts ARK-5.
	AdrBubbleBooter is by LMAN; the builds for each Adrenaline are those of Adrenaline Bubble Manager (ONElua, shoui520).
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

local ADR, MOD = "ux0:app/PSPEMUCFW/", "ux0:app/PSPEMUCFW/sce_module/"
local KERNEL = MOD.."adrenaline_kernel.skprx"
local DATA = "ux0:data/AUTOPLUGRT/adrenaline/"
local ABM = "https://raw.githubusercontent.com/ONElua/AdrenalineBubbleManager/e8a9b723144dc503f6ca441f1bd81ceb12af78cc/AdrenalineBubbleManager/"
local CORE = { "adrenaline_kernel.skprx", "adrenaline_user.suprx", "adrenaline_vsh.suprx" }
local OWN = { "adrbubblebooter.suprx", "bootconv.suprx" }
-- What each Adrenaline has: as its author gives it, and in the build that starts a bubble directly. Mixed ones do not start
local KINDS = {
	{ id = "v7", from = "sce_module_abm_v7", back = "restore_adrenaline_v7",
		plain = { "20F7C5CD", "5487A9C3", "FA85CD74" }, boot = { "21BD6D72", "2C6FB429", "485293A1" }, own = { "039095FD", "D072FE17" } },
	{ id = "8.0.2", from = "sce_module_abm_8.0.2", back = "restore_adrenaline_8.0.2",
		plain = { "3B998F83", "EDDF100E", "CAE14C01" }, boot = { "373BD9D6", "A046AD91", "2A23114D" }, own = { "02C3104E", "84BF1418" } },
	{ id = "8.1.0", from = "sce_module_abm_8.1.0", back = "restore_adrenaline_8.1.0",
		plain = { "A075DC96", "440F05DF", "0C0F9DD8" }, boot = { "E4ED80A9", "594F61C5", "00E238AB" }, own = { "0FB44ED7", "508A48EA" } },
}
local function crc_of(path)
	if not files.exists(path) then return "" end
	local ok, n = pcall(files.crc32,path)
	return ok and type(n) == "number" and string.format("%08X",n % 4294967296) or ""
end
local function put(from, name, to)
	files.delete(to..name)
	files.copy(from..name,to)
end

-- The kind that is there, and whether its bubble booter is in: "on", "off", or nil when it is not one of those above
function booter_look()
	local have = {}
	for i=1, 3 do have[i] = crc_of(MOD..CORE[i]) end
	for k=1, #KINDS do
		local kind, plain, boot = KINDS[k], 0, 0
		for i=1, 3 do
			if have[i] == kind.plain[i] then plain += 1 elseif have[i] == kind.boot[i] then boot += 1 end
		end
		if plain + boot == 3 then
			local own = crc_of(MOD..OWN[1]) == kind.own[1] and crc_of(MOD..OWN[2]) == kind.own[2]
			return kind, boot == 3 and own and "on" or "off"
		end
	end
	return nil, nil
end

-- Everything is downloaded and checked first; the files that were there are kept, and go back if one does not fit
local function put_set(kind, names, sums, folder)
	local tmp, old = DATA.."new/", DATA.."old/"
	files.delete(tmp)
	files.delete(old)
	files.mkdir(tmp)
	files.mkdir(old)
	for i=1, #names do
		__file = names[i]
		ui.back()
		ui.wait("Adrenaline "..kind.id,names[i],(i-1)/#names)
		if not http_file(ABM..folder..names[i],tmp..names[i]) or crc_of(tmp..names[i]) != sums[i] then
			__file = ""
			files.delete(tmp)
			return false, "net", names[i]
		end
	end
	__file = ""
	for i=1, #names do
		if files.exists(MOD..names[i]) then
			files.copy(MOD..names[i],old)
			if crc_of(old..names[i]) != crc_of(MOD..names[i]) then return false, "write", names[i] end
		end
	end
	local bad
	for i=1, #names do
		put(tmp,names[i],MOD)
		if crc_of(MOD..names[i]) != sums[i] then bad = names[i] break end
	end
	if bad then
		for i=1, #names do if files.exists(old..names[i]) then put(old,names[i],MOD) elseif names[i] != CORE[1] then files.delete(MOD..names[i]) end end
	end
	files.delete(tmp)
	if bad then return false, "write", bad end
	change = true	-- the kernel part is in memory until the restart
	return true
end
local function join(a, b)
	local out = {}
	for i=1, #a do out[#out+1] = a[i] end
	for i=1, #b do out[#out+1] = b[i] end
	return out
end
function booter_put()
	local kind, state = booter_look()
	if not kind then return false, "kind" end
	if state == "on" then return true end
	return put_set(kind,join(CORE,OWN),join(kind.boot,kind.own),"modules/"..kind.from.."/")
end
function booter_take()
	local kind = booter_look()
	if not kind then return false, "kind" end
	local ok, why, name = put_set(kind,CORE,kind.plain,"bubbles/"..kind.back.."/sce_module/")
	if ok then for i=1, #OWN do files.delete(MOD..OWN[i]) end end
	return ok, why, name
end

-- Adrenaline's own line: without it the app has to be opened twice after each start. One of another folder belongs to
-- another version, and the two together do not work
function adr_line()
	local sect, good, other = tai.gameid["KERNEL"], false, false
	for i=1, sect and #sect.prx or 0 do
		local p = sect.prx[i].path:lower():gsub(":/",":")
		if p == KERNEL:lower() then good = true elseif p:match("[^/:]*$") == CORE[1] then other = true end
	end
	return good and not other, other
end
local function line_put()
	while tai.find("KERNEL",CORE[1]) do if not tai.del("KERNEL",CORE[1]) then break end end
	plugin_put_line("KERNEL",KERNEL)
	tai.sync()
	change = true
	return (adr_line())
end

------------------------------------------------------------------ ARK-5
local ARK = "ux0:pspemu/PSP/SAVEDATA/ARK_01234/"
local ARK_URL = "https://github.com/PSP-Arkfive/FasterARK/releases/download/latest/FasterARK_psvita.vpk"
function ark_there() return files.exists(ARK.."FLASH0.ARK") end
-- The files of ARK as its installer would put them, without its bubbles: Adrenaline 8 starts it by itself
function ark_put()
	local tmp = DATA.."ark/"
	files.delete(tmp)
	files.mkdir(tmp)
	__file = "ARK-5"
	local ok = http_file(ARK_URL,tmp.."ark.vpk") and vpk_whole(tmp.."ark.vpk")
	__file = ""
	if not ok then files.delete(tmp) return false, "net", "FasterARK" end
	files.mkdir(tmp.."x/")
	files.extract(tmp.."ark.vpk",tmp.."x/")
	local from = tmp.."x/save/ARK_01234/"
	local list = files.exists(from) and files.listfiles(from) or {}
	if #list < 5 or not files.exists(from.."FLASH0.ARK") or files.size(from.."FLASH0.ARK") < 100000 then files.delete(tmp) return false, "net", "FLASH0.ARK" end
	local keep = "ux0:data/AUTOPLUGRT/ark_before/"
	if ark_there() then
		files.delete(keep)
		files.mkdir(keep)
		local was = files.listfiles(ARK) or {}
		for i=1, #was do files.copy(ARK..was[i].name,keep) end
	end
	files.mkdir(ARK)
	local bad
	for i=1, #list do
		put(from,list[i].name,ARK)
		if files.size(ARK..list[i].name) != files.size(from..list[i].name) then bad = list[i].name break end
	end
	files.delete(tmp)
	if bad then return false, "write", bad end
	return true
end
-- "vPSP Custom Firmware" in the settings of Adrenaline 8: a byte of its file, only when the file is the one we know
local MAGIC = string.char(0x43,0x39,0x48,0x31,0x0B,0x86,0x51,0x84)
local SETTINGS = { "ux0:data/PSPEMUCFW/adrenaline.bin", "ux0:app/PSPEMUCFW/adrenaline.bin" }
local function settings_of(path)
	local fp = files.exists(path) and io.open(path,"rb")
	local t = fp and fp:read("*a")
	if fp then fp:close() end
	return t and #t == 36 and t:sub(1,8) == MAGIC and t or nil
end
function ark_chosen()
	for i=1, 2 do local t = settings_of(SETTINGS[i]) if t then return t:byte(33) == 1 end end
	return nil	-- not known: Adrenaline 8 has never been set up
end
function ark_choose(on)
	local done = false
	for i=1, 2 do
		local t = settings_of(SETTINGS[i])
		if t then
			local new = t:sub(1,32)..string.char(on and 1 or 0)..t:sub(34)
			local fp = io.open(SETTINGS[i],"wb")
			if fp then fp:write(new) fp:close() end
			done = settings_of(SETTINGS[i]) == new or done
		end
	end
	return done
end

------------------------------------------------------------------ the setups
local function app_of(repo) for i=1, #apps do if apps[i].id == "PSPEMUCFW" and apps[i].repo == repo then return apps[i] end end end
local function drm() for i=1, #plugins do if plugins[i].path == "NoPspEmuDrm_kern_mod.skprx" then return plugins[i] end end end
SETUPS = {
	{ id = "V7", repo = "TheOfficialFloW/Adrenaline", kind = "v7" },
	{ id = "V8", repo = "isage/Adrenaline", kind = "8.1.0" },
	{ id = "ARK", repo = "isage/Adrenaline", kind = "8.1.0", ark = true },
}
-- What it takes, in the order in which it is done
function setup_steps(s)
	local a = app_of(s.repo)
	local kind = booter_look()
	local steps = {
		{ id = "APP", name = a.name, done = kind != nil and kind.id == s.kind, run = function ()
			if game.exists("PSPEMUCFW") and os.message(T("RT_ADR_SWAP",a.name),1) != 1 then return false, "stop" end
			-- the version for which the rest has been made, not a newer one that nobody has looked at
			local one = {}
			for k, v in pairs(a) do one[k] = v end
			one.latest, one.warn = nil, nil
			app_get(one)
			local now = booter_look()
			return now != nil and now.id == s.kind, "app", a.name
		end },
		{ id = "PBP", done = pbp_there(), run = function () return pbp_there() or download_pbp(), "said" end },
		{ id = "LINE", done = adr_line(), run = function () return line_put(), "write", "config.txt" end },
	}
	local d = drm()
	if d then steps[#steps+1] = { id = "DRM", done = plugin_state(d) == "on", run = function () return plugins_installation(d,{ quiet = true }) == true, "app", plugin_title(d) end } end
	local _, on = booter_look()
	steps[#steps+1] = { id = "BOOT", done = kind != nil and kind.id == s.kind and on == "on", run = booter_put }
	if s.ark then
		steps[#steps+1] = { id = "ARK", done = ark_there(), run = ark_put }
		steps[#steps+1] = { id = "CFW", done = ark_chosen() == true, run = function () if not ark_choose(true) then return nil end return true end }
	end
	return steps
end
local function why_not(why, name)
	if why == "stop" or why == "said" then return end
	os.message(why == "kind" and T("RT_BB_KIND") or why == "net" and T("HUB_DOWNLOAD_FAILED","Adrenaline",name or "") or why == "write" and T("RT_WRITE_FAILED",name or "") or T("RT_SU_FAILED",name or ""))
end
function setup_page(s)
	local pick = {}
	local first = setup_steps(s)
	for i=1, #first do pick[first[i].id] = not first[i].done end
	ui.menu(T("RT_SU_"..s.id), function ()
		local steps, out, n = setup_steps(s), { { head = T("RT_SU_WHAT"), icon = ICON.list } }, 0
		for i=1, #steps do
			local st = steps[i]
			if st.done then pick[st.id] = false end
			if pick[st.id] then n += 1 end
			out[#out+1] = { text = st.name or T("RT_SU_S_"..st.id), desc = T("RT_SU_S_"..st.id.."_D"), mark = "check", picked = st.done or pick[st.id], sub = st.done and T("RT_SU_DONE") or nil, icon = st.done and ICON.check or ICON.install, tint = st.done and ui.dim or nil,
				key = T("RT_CHOOSE"), funct = function () if not st.done then pick[st.id] = not pick[st.id] end end }
		end
		out[#out+1] = { head = T("RT_SU_GO"), icon = ICON.install }
		out[#out+1] = { text = n > 0 and T("RT_SU_GO_N",n) or T("RT_SU_ALL"), desc = T("RT_SU_GO_D"), icon = n > 0 and ICON.start or ICON.check, tint = n > 0 and ui.cyan or ui.green, funct = function ()
			if n == 0 or not ui.sure(T("RT_SU_"..s.id),T("RT_SU_GO_D")) then return end
			if not wlan.isconnected() then os.message(T("UPDATE_WIFI_IS_ON")) return end
			local later = false
			for i=1, #steps do
				local st = steps[i]
				if pick[st.id] and not st.done then
					rt_trail("PSP setup: "..st.id)
					local ok, why, name = st.run()
					if ok == nil then later = true
					elseif not ok then why_not(why,name) return end
					pick[st.id] = false
				end
			end
			os.message(T("RT_SU_"..s.id).."\n\n"..T("RT_SU_READY")..(s.ark and later and "\n\n"..T("RT_SU_ARK_BY_HAND") or ""))
		end }
		return out
	end)
end
function booter_page()
	ui.menu("AdrBubbleBooter", function ()
		local kind, state = booter_look()
		local _, other = adr_line()
		local out = { { head = kind and "Adrenaline "..kind.id or "Adrenaline", icon = ICON.disc } }
		if not game.exists("PSPEMUCFW") then out[2] = { text = T("RT_PBP_NO_ADR"), tint = ui.dim } return out end
		if not kind then out[2] = { text = T("RT_BB_KIND_T"), desc = T("RT_BB_KIND"), tint = ui.amber, icon = ICON.warning } return out end
		out[2] = { text = state == "on" and T("RT_BB_ON") or T("RT_BB_PUT"), desc = T("RT_BB_D"), value = T(state == "on" and "HUB_STATE_ON" or "HUB_STATE_OFF"), icon = ICON.install, funct = function ()
			if state == "on" then ui.say(T("RT_BB_ON")) return end
			if not ui.sure(T("RT_BB_PUT"),T("RT_BB_SURE",kind.id)) then return end
			local ok, why, name = booter_put()
			if ok then ui.say(T("RT_BB_ON")) else why_not(why,name) end
		end }
		if state == "on" then out[#out+1] = { text = T("RT_BB_TAKE"), desc = T("RT_BB_TAKE_D"), icon = ICON.refresh, funct = function ()
			if not ui.sure(T("RT_BB_TAKE"),T("RT_BB_TAKE_D")) then return end
			local ok, why, name = booter_take()
			if ok then ui.say(T("RT_BB_TAKEN")) else why_not(why,name) end
		end } end
		if other then out[#out+1] = { text = T("RT_BB_LINE"), desc = T("RT_BB_LINE_D"), icon = ICON.warning, tint = ui.amber, funct = function () if ui.sure(T("RT_BB_LINE"),T("RT_BB_LINE_D")) then line_put() end end } end
		return out
	end)
end
