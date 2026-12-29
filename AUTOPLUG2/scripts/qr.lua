--[[
	AutoPlugin Rt - QR codes for the links. Bytes, correction level L, versions 1 to 15: up to 520 letters.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

-- of each version: the correction bytes of a block, then its blocks as { how many, data bytes of each }
local SIZES = {
	{ 7, { 1, 19 } }, { 10, { 1, 34 } }, { 15, { 1, 55 } }, { 20, { 1, 80 } }, { 26, { 1, 108 } }, { 18, { 2, 68 } }, { 20, { 2, 78 } }, { 24, { 2, 97 } }, { 30, { 2, 116 } },
	{ 18, { 2, 68 }, { 2, 69 } }, { 20, { 4, 81 } }, { 24, { 2, 92 }, { 2, 93 } }, { 26, { 4, 107 } }, { 30, { 3, 115 }, { 1, 116 } }, { 22, { 5, 87 }, { 1, 88 } },
}
-- from version 7 on, where the lines of small squares cross
local CROSS = { [7] = { 6, 22, 38 }, [8] = { 6, 24, 42 }, [9] = { 6, 26, 46 }, [10] = { 6, 28, 50 }, [11] = { 6, 30, 54 }, [12] = { 6, 32, 58 }, [13] = { 6, 34, 62 }, [14] = { 6, 26, 46, 66 }, [15] = { 6, 26, 48, 70 } }
local function room_of(ver)
	local n = 0
	for i=2, #SIZES[ver] do n = n + SIZES[ver][i][1]*SIZES[ver][i][2] end
	return n
end
-- level L with each of the eight masks
local FORMAT = { "111011111000100", "111001011110011", "111110110101010", "111100010011101", "110011000101111", "110001100011000", "110110001000001", "110100101110110" }

local floor = math.floor
local function xor(a, b)
	local r, p = 0, 1
	while a > 0 or b > 0 do
		if a % 2 != b % 2 then r = r + p end
		a, b, p = floor(a/2), floor(b/2), p*2
	end
	return r
end

local EXP, LOG = {}, {}
local function tables()
	local x = 1
	for i=0, 254 do
		EXP[i], LOG[x] = x, i
		x = x*2
		if x > 255 then x = xor(x,285) end
	end
	for i=255, 510 do EXP[i] = EXP[i-255] end
end

local function correction(data, n)
	if not EXP[0] then tables() end
	local gen = { 1 }
	for i=0, n-1 do
		local new = {}
		for j=1, #gen+1 do
			local a, b = gen[j] or 0, gen[j-1] or 0
			new[j] = xor(a, b > 0 and EXP[LOG[b]+i] or 0)
		end
		gen = new
	end
	local rem = {}
	for i=1, n do rem[i] = 0 end
	for i=1, #data do
		local f = xor(data[i], rem[1])
		table.remove(rem,1)
		rem[n] = 0
		if f > 0 then for j=1, n do if gen[j+1] > 0 then rem[j] = xor(rem[j], EXP[LOG[gen[j+1]]+LOG[f]]) end end end
	end
	return rem
end

local function masked(m, r, c)
	if m == 0 then return (r+c) % 2 == 0
	elseif m == 1 then return r % 2 == 0
	elseif m == 2 then return c % 3 == 0
	elseif m == 3 then return (r+c) % 3 == 0
	elseif m == 4 then return (floor(r/2)+floor(c/3)) % 2 == 0
	elseif m == 5 then return r*c % 2 + r*c % 3 == 0
	elseif m == 6 then return (r*c % 2 + r*c % 3) % 2 == 0 end
	return ((r+c) % 2 + r*c % 3) % 2 == 0
end

-- How hard a pattern is to read: long runs, squares of one colour, too much black
local function penalty(g, n)
	local p, dark = 0, 0
	for turn=1, 2 do
		for a=0, n-1 do
			local run, last = 0, nil
			for b=0, n-1 do
				local v = turn == 1 and g[a][b] or turn == 2 and g[b][a]
				if turn == 1 and v then dark = dark + 1 end
				if v == last then
					run = run + 1
					if run == 5 then p = p + 3 elseif run > 5 then p = p + 1 end
				else run, last = 1, v end
			end
		end
	end
	for r=0, n-2 do for c=0, n-2 do
		local v = g[r][c]
		if v == g[r][c+1] and v == g[r+1][c] and v == g[r+1][c+1] then p = p + 3 end
	end end
	return p + floor(math.abs(dark*20/(n*n)-10))*10
end

-- text -> { size, rows = { [0..size-1] = { [0..size-1] = true for black } } }, or nil when it is too long
function qr_make(text)
	local ver = nil
	for v=1, #SIZES do if not ver and #text+(v > 9 and 3 or 2) <= room_of(v) then ver = v end end
	if not ver then return nil end
	local room, n = room_of(ver), 17+4*ver

	-- the text as bytes: 0100, its length, the letters, then filling. Everything is half a byte off
	local half = { 4 }
	if ver > 9 then half[2], half[3] = floor(#text/4096), floor(#text/256) % 16 end
	half[#half+1] = floor(#text/16) % 16
	half[#half+1] = #text % 16
	for i=1, #text do
		local b = text:byte(i)
		half[#half+1] = floor(b/16)
		half[#half+1] = b % 16
	end
	half[#half+1] = 0
	local flat, fill = {}, 236
	for i=1, #half, 2 do flat[#flat+1] = half[i]*16 + (half[i+1] or 0) end
	while #flat < room do flat[#flat+1] = fill fill = fill == 236 and 17 or 236 end
	-- in blocks, each with its correction; then one byte from each block in turn
	local blocks, checks, at, longest = {}, {}, 0, 0
	for g=2, #SIZES[ver] do
		for _=1, SIZES[ver][g][1] do
			local block, size = {}, SIZES[ver][g][2]
			for i=1, size do block[i] = flat[at+i] end
			at = at + size
			longest = math.max(longest,size)
			blocks[#blocks+1] = block
			checks[#checks+1] = correction(block, SIZES[ver][1])
		end
	end
	local data = {}
	for i=1, longest do for b=1, #blocks do if blocks[b][i] then data[#data+1] = blocks[b][i] end end end
	for i=1, SIZES[ver][1] do for b=1, #checks do data[#data+1] = checks[b][i] end end

	-- what is the same in every code
	local base, fixed = {}, {}
	for r=0, n-1 do base[r], fixed[r] = {}, {} for c=0, n-1 do base[r][c] = false end end
	local function set(r, c, v) if r >= 0 and c >= 0 and r < n and c < n then base[r][c] = v fixed[r][c] = true end end
	local corners = { { 0, 0 }, { 0, n-7 }, { n-7, 0 } }
	for i=1, 3 do
		for r=-1, 7 do for c=-1, 7 do
			local d = math.max(math.abs(r-3),math.abs(c-3))
			set(corners[i][1]+r, corners[i][2]+c, d != 2 and d != 4)
		end end
	end
	for i=8, n-9 do set(6,i,i % 2 == 0) set(i,6,i % 2 == 0) end
	if ver > 1 then
		local cross = CROSS[ver] or { 6, n-7 }
		for i=1, #cross do for k=1, #cross do
			-- not over the three large squares
			if not (i == 1 and k == 1 or i == 1 and k == #cross or i == #cross and k == 1) then
				for r=-2, 2 do for c=-2, 2 do set(cross[i]+r, cross[k]+c, math.max(math.abs(r),math.abs(c)) != 1) end end
			end
		end end
	end
	if ver > 6 then
		-- its version, twice: six bits and the twelve that correct them
		local rest = ver*4096
		for i=17, 12, -1 do if floor(rest/2^i) % 2 == 1 then rest = xor(rest,7973*2^(i-12)) end end
		local bits = ver*4096+rest
		for i=0, 17 do
			local on = floor(bits/2^i) % 2 == 1
			set(floor(i/3), n-11+i % 3, on)
			set(n-11+i % 3, floor(i/3), on)
		end
	end
	set(n-8,8,true)
	local spots = {}	-- the fifteen bits of the format, twice
	for i=0, 14 do
		local r1 = i < 6 and { 8, i } or i == 6 and { 8, 7 } or i == 7 and { 8, 8 } or i == 8 and { 7, 8 } or { 14-i, 8 }
		local r2 = i < 7 and { n-1-i, 8 } or { 8, n-15+i }
		spots[i+1] = { r1, r2 }
		set(r1[1],r1[2],false)
		set(r2[1],r2[2],false)
	end
	set(n-8,8,true)

	-- the data, in columns of two that go up and down
	local place, up, bit = {}, true, 0
	local c = n-1
	while c > 0 do
		if c == 6 then c = 5 end
		for i=0, n-1 do
			local r = up and n-1-i or i
			for k=0, 1 do
				if not fixed[r][c-k] then
					local byte = data[floor(bit/8)+1] or 0
					place[#place+1] = { r, c-k, floor(byte/2^(7-bit % 8)) % 2 == 1 }
					bit = bit + 1
				end
			end
		end
		up = not up
		c = c-2
	end

	local best, least = nil, nil
	-- a large one with few masks: trying them all takes seconds
	for m=0, ver > 6 and 1 or 7 do
		local g = {}
		for r=0, n-1 do g[r] = {} for k=0, n-1 do g[r][k] = base[r][k] end end
		for i=1, #place do
			local q = place[i]
			g[q[1]][q[2]] = q[3] != masked(m,q[1],q[2])
		end
		for i=1, 15 do
			local v = FORMAT[m+1]:sub(i,i) == "1"
			for k=1, 2 do g[spots[i][k][1]][spots[i][k][2]] = v end
		end
		local p = penalty(g,n)
		if not least or p < least then best, least = g, p end
	end

	-- drawn as strips: { x, y, length }
	local strips = {}
	for r=0, n-1 do
		local from = nil
		for k=0, n do
			local on = k < n and best[r][k]
			if on and not from then from = k elseif not on and from then strips[#strips+1] = { from, r, k-from } from = nil end
		end
	end
	return { size = n, rows = best, strips = strips }
end

-- Inside a square of this side, with the white border that phones need. Returns the side really used
function qr_draw(code, x, y, side)
	local s = floor(side/(code.size+8))
	local whole = s*(code.size+8)
	draw.fillrect(x,y,whole,whole,color.white)
	for i=1, #code.strips do
		local p = code.strips[i]
		draw.fillrect(x+(p[1]+4)*s, y+(p[2]+4)*s, p[3]*s, s, color.black)
	end
	return whole
end
