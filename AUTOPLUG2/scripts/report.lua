--[[
	AutoPlugin Rt - what happened: a short diary, errors that do not close the app, and one file to attach to a report.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

local DIR = "ux0:data/AUTOPLUGRT/"
local LOG, REPORT = DIR.."log.txt", DIR.."report.txt"

local function read_all(path)
	local fp = io.open(path, "r")
	if not fp then return nil end
	local text = fp:read("*a")
	fp:close()
	return text
end

-- One line in the diary. It keeps the last 32 KB, and never gets in the way
function rt_log(text)
	pcall(function ()
		local old = read_all(LOG) or ""
		if #old > 32768 then old = old:sub(-24576):gsub("^[^\n]*\n","") end
		local fp = io.open(LOG, "w")
		if not fp then return end
		fp:write(old..os.date("%Y-%m-%d %H:%M").."  "..tostring(text):gsub("\r","").."\n")
		fp:close()
	end)
end

-- Where the app is, in a file that goes away when it closes well. If it is still there at the next start the app was
-- stopped from outside or stood still, and the diary says in which page
local WHERE, last_page = DIR.."where.txt", nil
function rt_trail(name)
	name = tostring(name)
	if name == last_page then return end
	last_page = name
	pcall(function ()
		local fp = io.open(WHERE, "w")
		if fp then fp:write(os.date("%H:%M:%S").."  "..name) fp:close() end
	end)
end
function rt_trail_start()
	local text = read_all(WHERE)
	if text and text != "" then rt_log("The last time it was not closed with its own key. It was at: "..text) end
	rt_trail("start")
end
function rt_trail_end() pcall(files.delete, WHERE) end

-- Closing or restarting is not an error, however the engine does it
local leaving = false
for _, f in ipairs({ { os, "exit" }, { os, "restart" }, { power, "restart" } }) do
	local real = f[1][f[2]]
	if real then f[1][f[2]] = function (...) leaving = true return real(...) end end
end

-- Runs the app. An error is written down, told, and work() starts again
function report_guard(work)
	local falls = 0
	while true do
		local ok, err = xpcall(work, function (e)
			if leaving then return e end
			local _, trace = pcall(debug.traceback, tostring(e), 2)
			return tostring(trace or e)
		end)
		if ok then return end
		if leaving then error(err,0) end
		falls += 1
		rt_log("ERROR "..APP_RELEASE.."\n"..err)
		-- callbacks and stopped animations of the page that failed
		ui.still, __later, __file = nil, nil, ""
		buttons.homepopup(1)
		local first = err:match("^[^\n]*") or err
		os.message(T("RT_RP_FELL").."\n\n"..first:sub(1,220))
		if falls >= 3 then exit_bye_bye() return end
	end
end

local function section(title, text) return "\n===== "..title.." =====\n"..(text and text != "" and text or "-").."\n" end

-- Everything that is asked for when something does not work. No account, no save, no serial number
function report_text()
	local out = "AutoPlugin Rt:3 "..APP_RELEASE.."   "..os.date("%Y-%m-%d %H:%M").."\n"
	out = out..tostring(hw.model()).."   "..tostring(__VERSION).."   "..(files.exists("ur0:tai/boot_config.txt") and "Enso" or "no Enso").."   "..__LANG.."\n"
	local room = files_room()
	out = out.."files that can be opened: "..(room == 16 and "16 or more" or tostring(room)).."\n"
	local ok, s = pcall(sd_look)
	if ok and s then
		out = out.."storage driver: "..(s.by or "-").."\n"
		for i=1, #s.mem do out = out..s.mem[i].name..": "..am_text(s.mem[i].free).." / "..am_text(s.mem[i].max)..(s.mem[i].dev and "  "..s.mem[i].dev or "").."\n" end
	end
	local list = ""
	for i=1, #plugins do
		local look = plugin_look(plugins[i])
		if look != "off" then list = list..look.."  "..plugin_title(plugins[i]).."  "..(plugins[i].v or "").."\n" end
	end
	out = out..section("PLUGINS (on / idle / part)",list)
	local fights = ""
	ok = pcall(function ()
		local c = config_stats()
		fights = "errors "..tostring(c.errors)..", conflicts "..tostring(c.conflicts)
	end)
	out = out..section("CHECK",fights)
	local paths = { tai.path or "ur0:tai/config.txt", "ur0:tai/boot_config.txt", "ur0:tai/storage_config.txt", "ur0:data/rtlivearea/config.txt", "ur0:data/rtlivearea/log.txt", "ur0:data/settingsdeploy/log.txt", "ur0:data/rtexplorer/log.txt", LOG }
	for i=1, #paths do
		local text = files.exists(paths[i]) and read_all(paths[i])
		if text then out = out..section(paths[i],text:gsub("\r",""):sub(-24576)) end
	end
	return out
end

function report_menu()
	ui.back()
	message_wait()
	local text = report_text()
	files.write(REPORT,text)
	if read_all(REPORT) != text then os.message(T("RT_WRITE_FAILED",REPORT)) return end
	ui.menu(T("RT_RP"), {
		{ text = T("RT_RP_READ"), value = "report.txt", desc = REPORT, funct = function () view_text(T("RT_RP"),text) end },
		{ text = T("RT_RP_SEND"), desc = T("RT_RP_SEND_DESC"), funct = function (_, from)
			credits_card({ name = T("RT_RP_SEND"), role = REPORT, text = T("RT_RP_HOW"), link = "https://github.com/"..APP_REPO.."/"..APP_PROJECT.."/issues/new" }, from)
		end },
		{ text = T("RT_RP_DIARY"), desc = T("RT_RP_DIARY_DESC"), funct = function () view_text(T("RT_RP_DIARY"),read_all(LOG) or "-") end },
	})
end
