--[[
	AutoPlugin Rt - config.ini kept in memory. The engine opens and reads the whole file for each single value,
	and pages ask for some at every frame. What is written goes to the file at once, as before.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]
local PATH = "ux0:data/AUTOPLUGRT/config.ini"
local NONE, NONE_TEXT = {}, "\1"	-- the engine always answers with some text: this one means that there was nothing
local real_read, real_write = ini.read, ini.write
local kept = {}
-- UPDATE/day belongs to the thread, which writes the file on its own
local function ours(path, section, key) return path == PATH and key != nil and not (section == "UPDATE" and key == "day") end

function ini.read(path, section, key, default, ...)
	if not ours(path,section,key) then return real_read(path,section,key,default,...) end
	local id = section.."/"..key
	local v = kept[id]
	if v == nil then
		v = real_read(path,section,key,NONE_TEXT)
		if v == nil or v == NONE_TEXT then v = NONE end
		kept[id] = v
	end
	if v == NONE then return default end
	return v
end
function ini.write(path, section, key, value, ...)
	if ours(path,section,key) then kept[section.."/"..key] = nil end
	return real_write(path,section,key,value,...)
end
function ini.forget() kept = {} end
