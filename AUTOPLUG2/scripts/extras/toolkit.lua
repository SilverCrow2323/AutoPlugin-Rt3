--[[
	AutoPlugin Rt - to measure and to understand: how fast and how sound the memories are, and what the plugins write.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

------------------------------------------------------------------ memories: written, read back and compared
local MEMORIES = { "ux0:", "uma0:", "imc0:", "xmc0:", "grw0:", "ur0:" }
local BLOCK, BLOCKS = 256*1024, 96	-- 24 MB
local results = {}

-- { write, read } in MB a second and how many blocks came back different; nil when it could not be written
function memory_test(mem, show)
	local dir = mem.."data/AUTOPLUGRT/"
	files.mkdir(mem.."data/") files.mkdir(dir)
	local path = dir.."speed.tmp"
	-- every block is another one: a card that answers with the wrong place is found out too
	local seed = {}
	for i=1, 256 do seed[i] = string.char((i*73+41) % 256) end
	local base = table.concat(seed):rep(BLOCK/256-1)
	local function block(n) local head = "AutoPlugin Rt "..n return head..string.rep(" ",256-#head)..base end
	local fp = io.open(path,"wb")
	if not fp then return nil end
	local spent, ok = 0, true
	for i=1, BLOCKS do
		local b = block(i)
		local at = os.clock()
		if not fp:write(b) then ok = false break end
		spent += os.clock()-at
		if i % 8 == 0 then show(i/BLOCKS/2) end
	end
	local at = os.clock()
	fp:close()
	spent += os.clock()-at
	local out = ok and { write = BLOCK*BLOCKS/1048576/math.max(spent,0.001), bad = 0 } or nil
	fp = out and io.open(path,"rb")
	if fp then
		spent = 0
		for i=1, BLOCKS do
			at = os.clock()
			local b = fp:read(BLOCK)
			spent += os.clock()-at
			if b != block(i) then out.bad += 1 end
			if i % 8 == 0 then show(0.5+i/BLOCKS/2) end
		end
		fp:close()
		out.read = BLOCK*BLOCKS/1048576/math.max(spent,0.001)
	end
	files.delete(path)
	return out and out.read and out or nil
end

function speed_menu()
	ui.menu(T("RT_TK_SPEED"), function ()
		local out = {}
		for i=1, #MEMORIES do
			local mem = MEMORIES[i]
			local d = files.exists(mem) and os.devinfo(mem)
			local free = d and tonumber(d.free) or 0
			if d and (tonumber(d.max) or 0) > 0 then
				local r = results[mem]
				out[#out+1] = { text = mem, tint = r and r.bad > 0 and ui.red or nil, desc = r and r.bad > 0 and T("RT_TK_BAD",r.bad) or r and T("RT_TK_GOOD") or T("RT_TK_SPEED_D"),
					value = r and string.format("%.1f / %.1f MB/s",r.write,r.read) or T("RT_TK_TRY"), funct = function ()
					if free < 64*1024*1024 then os.message(T("RT_AM_NO_SPACE",mem)) return end
					ui.back()
					ui.wait(T("RT_TK_SPEED"),mem,0)
					local done, r2 = pcall(memory_test,mem,function (part) power.tick(0) ui.back() ui.wait(T("RT_TK_SPEED"),mem,part) end)
					files.delete(mem.."data/AUTOPLUGRT/speed.tmp")
					results[mem] = done and r2 or nil
					if not results[mem] then os.message(T("RT_WRITE_FAILED",mem)) end
				end }
			end
		end
		return out
	end)
end

------------------------------------------------------------------ what the plugins and the apps have written
local function logs_found()
	local out, places = {}, { "ur0:data/", "ux0:data/" }
	local function take(path)
		local size = files.exists(path) and file_size(path) or 0
		if size > 0 and #out < 60 then out[#out+1] = { path = path, size = size } end
	end
	for p=1, #places do
		local dirs = files.exists(places[p]) and files.listdirs(places[p]) or {}
		for i=1, #dirs do take(places[p]..dirs[i].name.."/log.txt") end
	end
	places[3] = "ur0:tai/"
	for p=1, #places do
		local list = files.exists(places[p]) and files.listfiles(places[p]) or {}
		for i=1, #list do if list[i].name:lower():match("%.log$") or list[i].name:lower():match("^log.*%.txt$") then take(places[p]..list[i].name) end end
	end
	table.sort(out, function (a,b) return a.path:lower() < b.path:lower() end)
	return out
end
function logs_menu()
	ui.menu(T("RT_TK_LOGS"), function ()
		local list, out = logs_found(), {}
		for i=1, #list do
			local l = list[i]
			out[i] = { text = l.path:match("([^/]+)/log%.txt$") or files.nopath(l.path), value = am_text(l.size), desc = l.path, funct = function ()
				local fp = io.open(l.path,"rb")
				local text = fp and fp:read("*a") or ""
				if fp then fp:close() end
				view_text(files.nopath(l.path),(text:sub(-24576):gsub("[%z\1-\8\11-\31]","")))
			end }
		end
		if #out == 0 then out[1] = { text = T("RT_TK_NOLOGS"), tint = ui.dim } end
		return out
	end)
end
