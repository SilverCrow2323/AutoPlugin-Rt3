--[[
	AutoPlugin Rt - what the buttons, the sticks and the touch screen say, put in one place.
	Licensed by Creative Commons Attribution-ShareAlike 4.0

	Every page reads buttons.accept, buttons.up and so on. Here they are changed after the engine has read them:
	the buttons follow the map of the user, the sticks move like the arrows (left slow, right fast), and a finger
	becomes the button that does the same thing. What is written here is taken away before the next read.
]]

input = { touch = true, left = true, right = true }

------------------------------------------------------------------ the map of the buttons
-- Two families, because their pictures have two sizes. Inside each one the buttons are only exchanged: every
-- function has always a button, and none can be turned off
input.families = {
	{ "accept", "cancel", "triangle", "square" },
	{ "l", "r", "start", "select" },
}
local FACE = { cross = 1, circle = 0, triangle = 2, square = 3 }
input.names = { cross = "X", circle = "O", triangle = SYMBOL_TRIANGLE, square = SYMBOL_SQUARE, l = "L", r = "R", start = "START", select = "SELECT" }
local usual = { accept = "cross", cancel = "circle", triangle = "triangle", square = "square", l = "l", r = "r", start = "start", select = "select" }
if buttons.assign() == 0 then usual.accept, usual.cancel = "circle", "cross" end
local map, plain = {}, true

local function pictures()
	saccept, scancel, __TRIANGLE, __SQUARE = FACE[map.accept], FACE[map.cancel], FACE[map.triangle], FACE[map.square]
	plain = true
	for action, button in pairs(usual) do if map[action] != button then plain = false end end
end
-- A family is good only when it is an exchange: whatever is written in the file, no function is left without a button
function input.load()
	for f=1, #input.families do
		local family, seen, good = input.families[f], {}, true
		for i=1, #family do
			local b = ini.read(__PATH_INI,"KEYS",family[i],usual[family[i]])
			local there = false
			for k=1, #family do there = there or usual[family[k]] == b end
			if not there or seen[b] then good = false end
			seen[b] = true
			map[family[i]] = b
		end
		if not good then for i=1, #family do map[family[i]] = usual[family[i]] end end
	end
	for _, k in ipairs({ "touch", "left", "right" }) do input[k] = ini.read(__PATH_INI,"KEYS",k,"1") == "1" end
	pictures()
end
function input.button(action) return map[action] end
-- One step along the buttons of its family; the function that had it takes the one that is left free
-- The buttons a function can have, and giving it one: the function that had it takes the one that is left
function input.choices(action)
	for f=1, #input.families do
		local family, out, mine = input.families[f], {}, false
		for i=1, #family do
			mine = mine or family[i] == action
			out[i] = usual[family[i]]
		end
		if mine then return out end
	end
	return { map[action] }
end
function input.give(action, button)
	for _=1, 8 do
		if map[action] == button then return end
		input.step(action,1)
	end
end
function input.step(action, way)
	for f=1, #input.families do
		local family, mine = input.families[f], false
		for i=1, #family do mine = mine or family[i] == action end
		if mine then
			local at = 1
			for i=1, #family do if usual[family[i]] == map[action] then at = i end end
			local new, old = usual[family[(at-1+way) % #family + 1]], map[action]
			for i=1, #family do if map[family[i]] == new then map[family[i]] = old end end
			map[action] = new
			for i=1, #family do ini.write(__PATH_INI,"KEYS",family[i],map[family[i]]) end
		end
	end
	pictures()
end
function input.usual()
	for action, button in pairs(usual) do
		map[action] = button
		ini.write(__PATH_INI,"KEYS",action,button)
	end
	pictures()
end
-- The function of the button with this picture
function input.action(sprite)
	return sprite == saccept and "accept" or sprite == scancel and "cancel" or sprite == __TRIANGLE and "triangle" or "square"
end
function input.changed() return not plain end
function input.set(what, on)
	input[what] = on
	ini.write(__PATH_INI,"KEYS",what,on and "1" or "0")
end
-- L, R, START and SELECT, with the picture of the button that does it now. x: its left side
function input.pad(x, y, action)
	local b = map[action]
	if b == "l" or b == "r" then
		if buttonskey2 then buttonskey2:blitsprite(x,y,b == "l" and 2 or 3) end
	elseif buttonskey3 then buttonskey3:blitsprite(x,y-3,b == "start" and 1 or 0) end
end

------------------------------------------------------------------ the touch screen
-- What can be touched in the frame that is on the screen: { x, y, w, h, what }. what: the name of a button, or a function
local spots, drawn, rows, rows_drawn = {}, {}, {}, {}
function input.spot(x, y, w, h, what) drawn[#drawn+1] = { x, y, w, h, what } end
-- A row of a list: the pages draw them all, one after the other, and say which one is chosen
function input.row(x, y, w, h, chosen) rows_drawn[#rows_drawn+1] = { x, y, w, h, chosen } end
-- A window over the page: what is under it cannot be touched
function input.cover() drawn, rows_drawn = {}, {} end
function input.frame()
	spots, drawn = drawn, {}
	rows, rows_drawn = rows_drawn, {}
end

local feed = {}		-- the presses that a finger has asked for, one for each read
local start_x, start_y, last_y, moved = nil, 0, 0, false
local STEP = 34		-- dots of the screen for one step of a list
function input.press(name) if #feed < 40 then feed[#feed+1] = name end end

local function tap(x, y)
	for i=#spots, 1, -1 do
		local s = spots[i]
		if x >= s[1] and x <= s[1]+s[3] and y >= s[2] and y <= s[2]+s[4] then
			if type(s[5]) == "function" then s[5]() else input.press(s[5]) end
			return
		end
	end
	local hit, now = nil, nil
	for i=1, #rows do
		local r = rows[i]
		if r[5] then now = i end
		if x >= r[1] and x <= r[1]+r[3] and y >= r[2] and y <= r[2]+r[4] then hit = i end
	end
	if not hit or not now then return end
	-- the one already chosen opens; on another the choice goes there
	if hit == now then input.press("accept") return end
	for _=1, math.abs(hit-now) do input.press(hit > now and "down" or "up") end
end

local function finger()
	if not input.touch or type(touch) != "table" or not touch.read then return end
	touch.read()
	local f = touch.front and touch.front[1]
	if not f then return end
	if f.pressed then start_x, start_y, last_y, moved = f.x, f.y, f.y, false return end
	if not start_x then return end
	local dx, dy = f.x-start_x, f.y-last_y
	if f.released then
		if not moved then
			if math.abs(dx) > 120 and math.abs(f.y-start_y) < 70 then input.press(dx < 0 and "r" or "l")
			elseif math.abs(dx) < 24 and math.abs(f.y-start_y) < 24 then tap(f.x,f.y) end
		end
		start_x = nil
		return
	end
	-- a finger that goes up pulls the list up
	while math.abs(dy) >= STEP do
		moved = true
		input.press(dy < 0 and "down" or "up")
		last_y = last_y + (dy < 0 and -STEP or STEP)
		dy = f.y-last_y
	end
end

------------------------------------------------------------------ the sticks
-- How many reads pass between a step and the next one: the left one goes with calm, the right one runs
local wait = 0
input.stick = 0		-- the same for the pages of text, that move by dots
local function sticks()
	local l = input.left and tonumber(buttons.analogly) or 0
	local r = input.right and tonumber(buttons.analogry) or 0
	if math.abs(l) <= 60 then l = 0 end
	if math.abs(r) <= 60 then r = 0 end
	input.stick = r != 0 and r/3 or l/12
	if l == 0 and r == 0 then wait = 0 return nil end
	if wait > 0 then wait -= 1 return nil end
	wait = r != 0 and 2 or math.abs(l) > 110 and 6 or 11
	return (r != 0 and r or l) < 0 and "up" or "down"
end

------------------------------------------------------------------ the read
local raw_read = buttons.read
local mine, mine_up = {}, {}	-- what was written after the last read
local function say(name, on, up)
	buttons[name] = on
	mine[#mine+1] = name
	if buttons.released then
		buttons.released[name] = up
		mine_up[#mine_up+1] = name
	end
end
function buttons.read(...)
	for i=1, #mine do buttons[mine[i]] = nil end
	if buttons.released then for i=1, #mine_up do buttons.released[mine_up[i]] = nil end end
	mine, mine_up = {}, {}
	local result = raw_read(...)
	if not plain then
		local on, up, out = {}, buttons.released or {}, {}
		for action, button in pairs(map) do out[action] = { buttons[button], up[button] } end
		for action, v in pairs(out) do say(action,v[1] or false,v[2] or false) end
	end
	local way = sticks()
	finger()
	local name = table.remove(feed,1) or way
	if name then say(name,true,name != way or nil) end
	return result
end
-- For who has to know whether a button is still down: the back one or the one that confirms
function input.held()
	local h = buttons.held
	return h and (h[map.cancel] or h[map.accept] or h.circle or h.cross) and true or false
end
function input.clear() feed, start_x = {}, nil end
