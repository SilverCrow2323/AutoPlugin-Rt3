--[[
	AutoPlugin2 - online catalogue: reading and comparing (also used by the counter thread).
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

CATALOG_FORMAT = 3
local TMP = "ux0:data/AUTOPLUGRT/catalog/"

-- files.read belongs to tai.lua, which the counter thread does not load
local function read_all(path)
	local fp = io.open(path, "r")
	if not fp then return nil end
	local text = fp:read("*a")
	fp:close()
	return text
end

-- Downloads a catalogue ("plugins.lua" or "psp.lua"). Returns its text with
-- Online_Plugins loaded, or nil and "net" / "app"
function catalog_download(name)
	Online_Plugins, Online_Format = nil, nil
	files.mkdir(TMP)
	files.delete(TMP.."plugins.lua")
	local res = http.download(string.format("https://raw.githubusercontent.com/%s/%s/master/plugins/%s", APP_REPO, APP_PROJECT, name), TMP.."plugins.lua")
	local text = nil
	if res and res.headers and res.headers.status_code == 200 and files.exists(TMP.."plugins.lua") then text = read_all(TMP.."plugins.lua") end
	-- whole file or nothing: the last line says which app can read it
	local format = text and text:match("^Online_Plugins = {.*}%s+Online_Format = (%d+)%s*$")
	if not format then files.delete(TMP) return nil, "net" end
	if tonumber(format) != CATALOG_FORMAT then files.delete(TMP) return nil, "app" end
	dofile(TMP.."plugins.lua")
	files.delete(TMP)
	if type(Online_Plugins) != "table" or #Online_Plugins == 0 then return nil, "net" end
	return text
end

-- Records that are new or newer online: { {obj, new} }
function catalog_changes(current, online)
	local known, list = {}, {}
	for i=1, #current do known[current[i].KEY:upper()] = tonumber(current[i].version) or 0 end
	for i=1, #online do
		local have = known[online[i].KEY:upper()]
		if not have then list[#list+1] = { obj = online[i], new = true }
		elseif have < (tonumber(online[i].version) or 0) then list[#list+1] = { obj = online[i], new = false } end
	end
	return list
end

function plugins_sort()
	table.sort(plugins, function (a,b) return string.lower(a.name)<string.lower(b.name) end)
end
