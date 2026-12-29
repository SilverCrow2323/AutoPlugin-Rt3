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

------------------------------------------------------------------ an issue on GitHub
-- A public app cannot have a key of the repository inside: anybody could take it. So the page of a new issue is
-- written here, whole, and the phone opens it from the code: who sends it uses their own account
local KINDS = { "CRASH", "INSTALL", "SCREEN", "IDEA" }
local LABEL = { CRASH = "Crash", INSTALL = "Install", SCREEN = "Screen", IDEA = "Idea" }
local function encode(text) return (text:gsub("[^%w%-%._~]", function (c) return c == " " and "+" or string.format("%%%02X",c:byte()) end)) end
-- Cut without leaving half a letter
local function first(text, n)
	if #text <= n then return text end
	text = text:sub(1,n)
	while #text > 0 and text:byte(#text) >= 128 and text:byte(#text) < 192 do text = text:sub(1,-2) end
	if #text > 0 and text:byte(#text) >= 192 then text = text:sub(1,-2) end
	return text.."..."
end
-- The address of the issue, that fits in a code. Neither the notes nor anything about the account is in it
function report_link(kind, words)
	local base = "https://github.com/"..APP_REPO.."/"..APP_PROJECT.."/issues/new"
	local err = nil
	for line in (read_all(LOG) or ""):gmatch("ERROR [^\n]*\n([^\n]*)") do err = line end
	local on = 0
	for i=1, #plugins do if plugin_look(plugins[i]) == "on" then on += 1 end end
	local about = APP_RELEASE.."  "..tostring(device_real()).."  "..tostring(__VERSION)..(files.exists("ur0:tai/boot_config.txt") and "  Enso" or "").."  "..__LANG.."\n"
	about = about.."plugins "..on..", conflicts "..#config_conflicts()..", errors "..#config_check()
	if kind == "CRASH" and err then about = about.."\n"..first(err,90) end
	-- letters that are not Latin take nine places each: the text gets shorter until it fits
	for room=260, 20, -20 do
		local link = base.."?title="..encode(LABEL[kind]..": "..first(words:gsub("%s+"," "),math.min(room,40))).."&body="..encode(first(words,room).."\n\n"..about)
		if #link <= 440 then return link end
	end
	return base
end
function report_issue(_, from)
	local names = {}
	for i=1, #KINDS do names[i] = T("RT_RP_K_"..KINDS[i]) end
	local n = popup_menu(T("RT_RP_NEW"),names)
	if not n then return end
	local words = osk.init(names[n],"",300)
	if not words or words:gsub("%s","") == "" then return end
	ui.back()
	message_wait()
	local code = qr_of(report_link(KINDS[n],words))
	if not code then os.message(T("RT_RP_HOW")) return end
	from = from or { x = 330, y = 250, w = 300, h = 40, paint = ui.back }
	local X, Y, W, H = 60, 36, 840, 460
	local win = { x = X, y = Y, w = W, h = H }
	local before = ui.still
	ui.still = true
	ui.zoom(from,T("RT_RP_NEW"),false,win)
	buttons.interval(10,6)
	while true do
		ui.read()
		ui.back()
		ui.window(X,Y,W,H)
		draw.fillrect(X,Y,W,42,ui.sel)
		screen.print(X+20,Y+12,T("RT_RP_NEW"),1.05,ui.cyan,0x0,__ALEFT,W-40)
		local side = qr_draw(code,X+W-376,Y+56,356)
		local w = W-side-60
		local ty = Y+58
		ty += ui.wrap(X+20,ty,T("RT_RP_SCAN"),ui.fit(0.9),ui.text,__ALEFT,w,8)+14
		screen.print(X+20,ty,names[n],ui.fit(0.9),ui.magenta,0x0,__ALEFT,w)
		ty += 26
		ui.wrap(X+20,ty,words,ui.fit(0.8),ui.green,__ALEFT,w,4)
		ui.wrap(X+20,Y+H-112,T("RT_RP_WHAT"),ui.fit(0.72),ui.dim,__ALEFT,w,4)
		draw_keys({ {scancel,T("STRING_BACK")} },X+16,Y+H-32)
		screen.flip()
		if ui.cancel() then break end
		vol_mp3()
	end
	ui.zoom(from,T("RT_RP_NEW"),true,win)
	ui.still = before
end

function report_menu()
	ui.back()
	message_wait()
	local text = report_text()
	files.write(REPORT,text)
	if read_all(REPORT) != text then os.message(T("RT_WRITE_FAILED",REPORT)) return end
	ui.menu(T("RT_RP"), {
		{ text = T("RT_RP_NEW"), desc = T("RT_RP_NEW_DESC"), funct = report_issue },
		{ text = T("RT_RP_READ"), value = "report.txt", desc = REPORT, funct = function () view_text(T("RT_RP"),text) end },
		{ text = T("RT_RP_SEND"), desc = T("RT_RP_SEND_DESC"), funct = function (_, from)
			credits_card({ name = T("RT_RP_SEND"), role = REPORT, text = T("RT_RP_HOW"), link = "https://github.com/"..APP_REPO.."/"..APP_PROJECT.."/issues/new" }, from)
		end },
		{ text = T("RT_RP_DIARY"), desc = T("RT_RP_DIARY_DESC"), funct = function () view_text(T("RT_RP_DIARY"),read_all(LOG) or "-") end },
	})
end
