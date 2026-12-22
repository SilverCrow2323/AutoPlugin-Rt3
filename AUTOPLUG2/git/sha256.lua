--[[
	AutoPlugin Rt - SHA-256 of a text, with the bit library of the engine when it is there.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

local floor = math.floor
local K = {}
local START = {}
do	-- the constants: first 32 bits of the roots of the first primes
	local n, p = 0, 2
	while n < 64 do
		local prime = true
		for d=2, floor(math.sqrt(p)) do if p % d == 0 then prime = false break end end
		if prime then
			n = n + 1
			-- by hand, digit after digit: a double alone is not precise enough for the cube root
			local function root(e)
				local r = floor(p^(1/e))
				while (r+1)^e <= p do r = r + 1 end
				local f, step = 0, 0.5
				for _=1, 32 do
					local t = r + f + step
					if (e == 2 and t*t or t*t*t) <= p then f = f + step end
					step = step/2
				end
				return floor(f*4294967296)
			end
			K[n] = root(3)
			if n <= 8 then START[n] = root(2) end
		end
		p = p + 1
	end
end

-- Without the library: numbers from 0 to 2^32-1, four bits at a time
local slow = {}
do
	local XOR, AND = {}, {}
	for a=0, 15 do for b=0, 15 do
		local x, y, p, i, j = 0, 0, 1, a, b
		for _=1, 4 do
			if i % 2 != j % 2 then x = x + p end
			if i % 2 == 1 and j % 2 == 1 then y = y + p end
			i, j, p = floor(i/2), floor(j/2), p*2
		end
		XOR[a*16+b], AND[a*16+b] = x, y
	end end
	local function with(t, a, b)
		local r, p = 0, 1
		for _=1, 8 do
			r = r + t[(a % 16)*16 + b % 16]*p
			a, b, p = floor(a/16), floor(b/16), p*16
		end
		return r
	end
	function slow.bxor(a, b, c)
		local r = with(XOR,a % 4294967296,b % 4294967296)
		return c and with(XOR,r,c % 4294967296) or r
	end
	function slow.band(a, b) return with(AND,a % 4294967296,b % 4294967296) end
	function slow.rshift(a, n) return floor((a % 4294967296)/2^n) end
	function slow.ror(a, n) a = a % 4294967296 return floor(a/2^n) + (a % 2^n)*2^(32-n) end
end

local function digest(text, B)
	local xor, band, shr, ror = B.bxor, B.band, B.rshift, B.ror
	local h, size = {}, #text
	for i=1, 8 do h[i] = START[i] end
	text = text.."\128"..string.rep("\0",(55-size) % 64).."\0\0\0"..string.char(floor(size/536870912) % 256, floor(size/2097152) % 256, floor(size/8192) % 256, floor(size/32) % 256, (size*8) % 256)
	local w = {}
	for at=1, #text, 64 do
		for i=1, 16 do
			local a, b, c, d = text:byte(at+i*4-4, at+i*4-1)
			w[i] = ((a*256+b)*256+c)*256+d
		end
		for i=17, 64 do
			local a, b = w[i-15], w[i-2]
			w[i] = (w[i-16] + xor(ror(a,7),ror(a,18),shr(a,3)) % 4294967296 + w[i-7] + xor(ror(b,17),ror(b,19),shr(b,10)) % 4294967296) % 4294967296
		end
		local a, b, c, d, e, f, g, j = h[1], h[2], h[3], h[4], h[5], h[6], h[7], h[8]
		for i=1, 64 do
			local t = j + xor(ror(e,6),ror(e,11),ror(e,25)) % 4294967296 + xor(g,band(e,xor(f,g))) % 4294967296 + K[i] + w[i]
			local u = xor(ror(a,2),ror(a,13),ror(a,22)) % 4294967296 + xor(band(a,b),band(c,xor(a,b))) % 4294967296
			j, g, f, e, d, c, b, a = g, f, e, (d+t) % 4294967296, c, b, a, (t+u) % 4294967296
		end
		h[1], h[2], h[3], h[4] = (h[1]+a) % 4294967296, (h[2]+b) % 4294967296, (h[3]+c) % 4294967296, (h[4]+d) % 4294967296
		h[5], h[6], h[7], h[8] = (h[5]+e) % 4294967296, (h[6]+f) % 4294967296, (h[7]+g) % 4294967296, (h[8]+j) % 4294967296
	end
	local out = ""
	for i=1, 8 do out = out..string.format("%04x%04x", floor(h[i]/65536), h[i] % 65536) end
	return out
end

local chosen = nil
function sha256(text)
	if not chosen then
		-- a library that answers in another way is not trusted
		local ok, r = pcall(function () return digest("abc", { bxor = bit.bxor, band = bit.band, rshift = bit.rshift, ror = bit.ror }) end)
		chosen = ok and r == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad" and { bxor = bit.bxor, band = bit.band, rshift = bit.rshift, ror = bit.ror } or slow
	end
	return digest(text, chosen)
end
function sha256_slow(text) return digest(text, slow) end
