--[[
	AutoPlugin Rt - Vita JP Overlay by Dartv: its key and its options, written in its config.ini.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
	The key is made on a phone (docs/jp, reached with a QR code), which shows it as another code: the camera reads that.
	It goes in config.ini and nowhere else: not in the reports, not on the screen.
]]
local DIR, INI = "ux0:data/VitaJPOverlay/", "ux0:data/VitaJPOverlay/config.ini"
local PAGE = "https://silvercrow2323.github.io/AutoPlugin-Rt3/jp/"
local SITES = { jiten = "jiten.moe", jpdb = "jpdb.io" }

local function text() return files.exists(INI) and files.read(INI) or "" end
function jp_get(key)
	for line in text():gmatch("[^\r\n]+") do
		local k, v = line:match("^%s*([%w_]+)%s*=%s*(.-)%s*$")
		if k == key then return v end
	end
	return ""
end
-- Changes one line and leaves the rest as it is, comments too
function jp_set(key, value)
	local old, out, done = text(), {}, false
	local eol = old:find("\r\n",1,true) and "\r\n" or "\n"
	for line in (old:gsub("\r\n","\n").."\n"):gmatch("(.-)\n") do
		if not done and line:match("^%s*([%w_]+)%s*=") == key then line, done = key.." = "..value, true end
		out[#out+1] = line
	end
	while out[#out] == "" do out[#out] = nil end
	if not done then out[#out+1] = key.." = "..value end
	files.mkdir(DIR)
	files.write(INI,table.concat(out,eol)..eol)
	return jp_get(key) == value
end

-- Whose key it is: "jiten", "jpdb", or nil when it does not look like one
function jp_kind(key)
	if key:match("^ak_[%w_%-]+$") and #key >= 11 then return "jiten" end
	if #key == 32 and key:match("^%x+$") then return "jpdb" end
end
local function current() return jp_get("dictionary") == "jpdb" and "jpdb" or "jiten" end
-- Enough to know which one it is, not to use it
local function shown(key) return key == "" and T("RT_JP_NONE") or key:sub(1,3).."..."..key:sub(-3) end

-- True when it has been written
function jp_take(key)
	key = key:gsub("%s","")
	if key == "" then return false end
	if key:find("://",1,true) then os.message(T("RT_JP_PAGE")) return false end
	local kind = jp_kind(key)
	if not kind then os.message(T("RT_JP_BAD")) return false end
	if not (jp_set(kind.."_api_key",key) and jp_set("dictionary",kind)) then os.message(T("RT_JP_FAILED")) return false end
	os.message(T("RT_JP_DONE",SITES[kind]))
	return true
end

local function scan()
	os.message(T("RT_JP_SCAN_HOW"))
	-- the camera of ONElua: Cross takes the picture and reads it, and it stays open until it can; Circle leaves.
	-- The colour is what is left when nothing was read
	local ok, res = pcall(function () return cam.scanqr(T("RT_JP_SCAN"),color.white) end)
	buttons.read()
	buttons.interval(10,6)
	if not ok then os.message(T("RT_JP_NOCAM")) return end
	if type(res) == "string" and res != T("RT_JP_SCAN") then jp_take(res) end
end

local CHOICES = {
	{ key = "toggle_button", text = "RT_JP_OPEN", first = "l+r", list = { "l+r", "select", "start", "select+l", "select+r", "rear_double_tap" } },
	{ key = "subtitle_button", text = "RT_JP_SUBS", first = "select+r", list = { "select+r", "select+l", "select", "start", "l+r", "rear_double_tap" } },
	{ key = "ocr_mode", text = "RT_JP_WHEN", first = "auto", list = { "auto", "on_press" } },
}
local function named(v)
	if v == "auto" then return T("RT_JP_AUTO") elseif v == "on_press" then return T("RT_JP_PRESS") elseif v == "rear_double_tap" then return T("RT_JP_REAR") end
	return (v:upper():gsub("%+"," + "))
end
local function value_of(c) local v = jp_get(c.key) return v != "" and v or c.first end
local function turn(c)
	local now, at = value_of(c), 1
	for i=1, #c.list do if c.list[i] == now then at = i end end
	local other = c.key == "toggle_button" and value_of(CHOICES[2]) or c.key == "subtitle_button" and value_of(CHOICES[1])
	for _=1, 2 do
		at = at % #c.list + 1
		-- the two cannot be the same
		if c.list[at] != other then break end
	end
	if not jp_set(c.key,c.list[at]) then os.message(T("RT_JP_FAILED")) end
end

function jp_menu()
	local obj = nil
	for i=1, #plugins do if plugins[i].setup == "jp" then obj = plugins[i] end end
	ui.menu("Vita JP Overlay", function ()
		local dict = current()
		local key = jp_get(dict.."_api_key")
		local items = {}
		if obj and plugin_state(obj) == "off" then items[1] = { text = T("RT_JP_FIRST"), value = T("HUB_STATE_OFF"), tint = ui.amber, desc = obj.desc, funct = function () plugin_info(obj) end } end
		items[#items+1] = { head = T("RT_JP_KEY"), icon = ICON.file }
		items[#items+1] = { text = T("RT_JP_MAKE"), value = "QR", desc = T("RT_JP_MAKE_D"), funct = function (_, from)
			credits_card({ name = T("RT_JP_MAKE"), role = "jiten.moe  -  jpdb.io", text = T("RT_JP_MAKE_T"), link = PAGE }, from)
		end }
		items[#items+1] = { text = T("RT_JP_SCAN"), value = shown(key), tint = key == "" and ui.amber or ui.green, desc = T("RT_JP_SCAN_D"), funct = scan }
		items[#items+1] = { text = T("RT_JP_TYPE"), desc = T("RT_JP_TYPE_D"), funct = function ()
			local typed = osk.init(T("RT_JP_KEY"),"",200)
			if typed then jp_take(typed) end
		end }
		if key != "" then items[#items+1] = { text = T("RT_JP_FORGET"), desc = T("RT_JP_FORGET_D"), funct = function () if ui.sure(T("RT_JP_FORGET"),SITES[dict]) then jp_set(dict.."_api_key","") end end } end
		items[#items+1] = { head = T("RT_S_OPTIONS"), icon = ICON.options }
		items[#items+1] = { text = T("RT_JP_DICT"), value = SITES[dict], desc = T("RT_JP_DICT_D"), funct = function () jp_set("dictionary",dict == "jiten" and "jpdb" or "jiten") end }
		for i=1, #CHOICES do
			local c = CHOICES[i]
			items[#items+1] = { text = T(c.text), value = named(value_of(c)), desc = T(c.text.."_D"), funct = function () turn(c) end }
		end
		return items
	end)
end

-- Plugins with a page to set them up: setup = "jp" in the list
local PAGES = { jp = jp_menu, uma0 = function () uma0_menu() end }
function plugin_setup(obj) return obj.setup and PAGES[obj.setup] or nil end
