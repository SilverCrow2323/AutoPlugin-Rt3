--[[
	AutoPlugin Rt - short sounds for the buttons. Off until somebody asks for them.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

sfx = { level = 0 }
local VOLUME = { 25, 50, 85 }
local NAMES = { "move", "ok", "back", "tap", "done" }
local list, calm, other = nil, 0, nil

-- A sound that does not work must never stop a page
local function try(f, ...)
	local ok, r = pcall(f, ...)
	return ok and r or nil
end

function sfx.set(level)
	sfx.level = level >= 0 and level <= #VOLUME and level or 0
	if sfx.level == 0 then return end
	if not list then
		list = {}
		for i=1, #NAMES do list[NAMES[i]] = try(sound.load,"resources/sfx/"..NAMES[i]..".wav") end
	end
	for _, s in pairs(list) do try(s.vol,s,VOLUME[sfx.level]) end
	for _, s in pairs(other or {}) do try(s.vol,s,VOLUME[sfx.level]) end
end

-- A page with sounds of its own: as loud as the usual ones, and silent when they are off. nil: back to the usual ones
function sfx.wear(sounds)
	other = sounds
	if sounds and sfx.level > 0 then for _, s in pairs(sounds) do try(s.vol,s,VOLUME[sfx.level]) end end
end

-- channel 1 is the music of the user
function sfx.play(name)
	local s = sfx.level > 0 and (other and other[name] or not other and list and list[name])
	if not s then return end
	try(s.stop,s)
	try(s.play,s,name == "done" and 3 or 2)
end

local real_read = buttons.read
function buttons.read(...)
	local r = real_read(...)
	if sfx.level > 0 then
		local up = buttons.released
		if calm > 0 then calm -= 1 end
		if buttons.accept then sfx.play("ok")
		elseif buttons.cancel then sfx.play("back")
		elseif up.square or up.triangle or up.select or up.l or up.r then sfx.play("tap")
		elseif calm == 0 and (buttons.up or buttons.down or buttons.left or buttons.right) then
			-- a button held down ticks slowly
			sfx.play("move")
			calm = 8
		end
	end
	return r
end
