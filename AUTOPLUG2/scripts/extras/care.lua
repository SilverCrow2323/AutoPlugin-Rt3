--[[
	AutoPlugin Rt - Care of the console: battery and memories, what crashes leave behind, files that keep a plugin off.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

local MEMORIES = { "ux0:", "uma0:", "imc0:", "xmc0:", "grw0:", "ur0:" }

------------------------------------------------------------------ battery and memories
-- The engine may lack one of these: asked one by one, and only what answers is shown
local function ask(name)
	if type(batt) != "table" or type(batt[name]) != "function" then return nil end
	local ok, v = pcall(batt[name])
	if ok then return v end
	return nil
end
function care_battery()
	local out = { percent = tonumber(ask("lifepercent")), minutes = tonumber(ask("lifetime")), temp = tonumber(ask("temp")), volt = tonumber(ask("volt")) }
	local c = ask("charging")
	out.charging = c == true or c == 1
	-- volts or millivolts, degrees or hundredths: one way for all
	if out.volt and out.volt > 100 then out.volt = out.volt/1000 end
	if out.temp and out.temp > 200 then out.temp = out.temp/100 end
	-- what to say: hot, low at rest, or nothing wrong
	if out.temp and out.temp >= 45 then out.say = "RT_CARE_HOT"
	elseif out.volt and out.percent and not out.charging and out.percent >= 50 and out.volt < 3.6 then out.say = "RT_CARE_WORN"
	elseif out.percent and out.percent <= 15 and not out.charging then out.say = "RT_CARE_LOW"
	else out.say = "RT_CARE_FINE" end
	return out
end
local function state_page()
	ui.menu(T("RT_CARE_STATE"), function ()
		local b, items = care_battery(), { { head = T("RT_CARE_BATTERY"), icon = ICON.speed } }
		local function add(text, value, desc, tint) items[#items+1] = { text = text, value = value, desc = desc, tint = tint, funct = function () if desc then os.message(desc) end end } end
		if b.percent then add(T("RT_CARE_CHARGE"), b.percent.."%"..(b.charging and "  +" or ""), T(b.say), b.say != "RT_CARE_FINE" and ui.amber or nil) end
		if b.minutes and b.minutes > 0 then add(T("RT_CARE_LEFT"), string.format("%d h %02d",math.floor(b.minutes/60),b.minutes%60)) end
		if b.temp then add(T("RT_CARE_TEMP"), string.format("%.1f C",b.temp), T("RT_CARE_TEMP_DESC"), b.temp >= 45 and ui.red or nil) end
		if b.volt then add(T("RT_CARE_VOLT"), string.format("%.2f V",b.volt), T("RT_CARE_VOLT_DESC")) end
		add(T("RT_CARE_CALIBRATE"), nil, T("RT_CARE_CALIBRATE_DESC"))
		items[#items+1] = { head = T("RT_CARE_MEMORIES"), icon = ICON.vita }
		local room = files_room()
		add(T("RT_FD"), room == 16 and T("RT_FD_OK") or tostring(room), T(room < 8 and "RT_FD_FULL" or "RT_FD_DESC"), room < 8 and ui.red or nil)
		for i=1, #MEMORIES do
			local d = os.devinfo(MEMORIES[i])
			local max, free = d and tonumber(d.max), d and tonumber(d.free)
			if max and free and max > 0 then
				local part = math.floor((max-free)*100/max)
				add(MEMORIES[i], T("RT_CARE_FREE",am_text(free),am_text(max)), T(part >= 95 and "RT_CARE_FULL" or "RT_CARE_USED",part), part >= 95 and ui.red or part >= 85 and ui.amber or nil)
			end
		end
		return items
	end)
end

------------------------------------------------------------------ what crashes and tries leave behind
local ARCHIVES = { vpk = true, zip = true, pkg = true, rar = true, ["7z"] = true, iso = true, cso = true }
local function list_of(dir) return files.exists(dir) and files.list(dir) or {} end
local function is_dir(e) return e.directory == true or e.directory == 1 end
local function path_of(dir, e) return e.path or dir..e.name end
-- { path, size, why }: crash dumps, logs, empty folders of data/, archives that are there twice
function care_junk()
	local out, seen = {}, {}
	for m=1, #MEMORIES do
		local mem = MEMORIES[m]
		local data = mem.."data/"
		local l = list_of(data)
		for i=1, #l do
			local p, n = path_of(data,l[i]), l[i].name:lower()
			if is_dir(l[i]) then
				if #list_of(p.."/") == 0 then out[#out+1] = { path = p, size = 0, why = "RT_CARE_J_EMPTY", dir = true } end
			elseif n:match("%.psp2dmp$") or n:match("%.psp2dmp%.tmp$") or n:match("^psp2core") then out[#out+1] = { path = p, size = file_size(p), why = "RT_CARE_J_DUMP" }
			elseif n:match("%.log$") or n:match("%.log%.old$") or n:match("%.crash%.txt$") then out[#out+1] = { path = p, size = file_size(p), why = "RT_CARE_J_LOG" } end
		end
		-- the same archive twice: same size first, then the same contents
		local dirs = { mem, mem.."vpk/", mem.."download/", mem.."downloads/", mem.."data/", mem.."data/pkgj/" }
		for d=1, #dirs do
			local f = list_of(dirs[d])
			for i=1, #f do
				local ext = f[i].name:lower():match("%.(%w+)$")
				if not is_dir(f[i]) and ext and ARCHIVES[ext] then
					local p = path_of(dirs[d],f[i])
					local size = file_size(p)
					local same = seen[size]
					if size > 0 and same and same != p and files.crc32 then
						local ok1, c1 = pcall(files.crc32,same)
						local ok2, c2 = pcall(files.crc32,p)
						if ok1 and ok2 and c1 and c1 == c2 then out[#out+1] = { path = p, size = size, why = "RT_CARE_J_TWICE", other = same } end
					else seen[size] = p end
				end
			end
		end
	end
	return out
end
local function junk_page()
	ui.back() ui.wait(T("STRING_PLEASE_WAIT"))
	local list, total = care_junk(), 0
	for i=1, #list do total = total + list[i].size end
	if #list == 0 then os.message(T("RT_CL_NOTHING")) return end
	ui.menu(T("RT_CARE_JUNK"), function ()
		local items = {}
		if #list > 0 then
			items[1] = { text = T("RT_CARE_ALL"), value = am_text(total), desc = T("RT_CARE_ALL_DESC"), tint = ui.cyan, funct = function ()
				if os.message(T("RT_CARE_ASK",#list,am_text(total)),1) != 1 then return end
				for i=#list, 1, -1 do files.delete(list[i].path) if not files.exists(list[i].path) then total = total - list[i].size table.remove(list,i) end end
				os.message(#list == 0 and T("RT_AM_DONE") or T("RT_AM_FAILED"))
			end }
		end
		for i=1, #list do
			local x = list[i]
			items[#items+1] = { text = x.path, value = T(x.why), desc = x.other and T("RT_CARE_SAME",x.other) or x.size > 0 and am_text(x.size) or nil, funct = function ()
				if os.message(T("RT_AM_DELETE_ASK",x.path,am_text(x.size)),1) != 1 then return end
				files.delete(x.path)
				if files.exists(x.path) then os.message(T("RT_AM_FAILED")) else total = total - x.size table.remove(list,i) end
			end }
		end
		return items
	end)
end

------------------------------------------------------------------ files that keep a plugin off, or stop the start
-- Some plugins leave a file while they start and take it away when all went well. When the start fails, the file
-- stays. The Vita is on now, so every one of them is a leftover: taking it away gives the plugin another try.
-- again: the plugin does not start, or stops the Vita, while the file is there
CARE_GUARDS = {
	{ name = "VitaShade", path = "ur0:data/VitaShade.pending", say = "RT_CARE_G_SHADE" },
	{ name = "PSP2XMB", path = "ux0:data/psp2xmb.boot", say = "RT_CARE_G_OFF" },
	{ name = "PSP2XMB, Wave", path = "ux0:data/psp2xmb/wave.try", say = "RT_CARE_G_OFF" },
	{ name = "RtLiveArea", path = "ur0:data/rtlivearea/disabled", say = "RT_CARE_G_OFF" },
	{ name = "RtLiveArea, Vita Discover", path = "ur0:data/rtlivearea/trying-news", say = "RT_CARE_G_OFF" },
}
function care_guards()
	local out = {}
	for i=1, #CARE_GUARDS do if files.exists(CARE_GUARDS[i].path) then out[#out+1] = CARE_GUARDS[i] end end
	return out
end
local function guards_page()
	ui.menu(T("RT_CARE_GUARDS"), function ()
		local items = { { text = T("RT_CARE_G_WHAT"), desc = T("RT_CARE_GUARDS_DESC"), funct = function () os.message(T("RT_CARE_G_TEXT")) end } }
		local list = care_guards()
		for i=1, #list do
			local g = list[i]
			items[#items+1] = { text = g.name, value = files.nopath(g.path), desc = T(g.say), tint = ui.amber, funct = function ()
				if os.message(T(g.say).."\n\n"..T("RT_CARE_G_ASK",g.path),1) != 1 then return end
				files.delete(g.path)
				os.message(files.exists(g.path) and T("RT_AM_FAILED") or T("RT_AM_DONE"))
			end }
		end
		if #list == 0 then items[2] = { text = T("RT_CARE_G_NONE"), tint = ui.cyan } end
		return items
	end)
end

-- VitaShade stops the Vita at the logo while its file is there: taken away as soon as the app opens
function care_start()
	local g = CARE_GUARDS[1]
	if files.exists(g.path) then
		files.delete(g.path)
		if not files.exists(g.path) then rt_log("removed "..g.path) end
	end
end

function care_menu()
	ui.menu(T("RT_CARE"), function ()
		local n = #care_guards()
		return {
			{ text = T("RT_CARE_STATE"), desc = T("RT_CARE_STATE_DESC"), funct = state_page },
			{ text = T("RT_CARE_JUNK"), desc = T("RT_CARE_JUNK_DESC"), funct = junk_page },
			{ text = T("RT_CLEAN"), desc = T("RT_CLEAN_DESC"), funct = cleaner },
			{ text = T("RT_CARE_GUARDS"), desc = T("RT_CARE_GUARDS_DESC"), value = n > 0 and tostring(n) or nil, tint = n > 0 and ui.amber or nil, funct = guards_page },
		}
	end)
end
