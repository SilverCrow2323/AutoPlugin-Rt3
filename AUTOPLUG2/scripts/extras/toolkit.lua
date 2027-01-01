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


------------------------------------------------------------------ save data: snapshots that never replace the live save
local SAVE_ROOT = "ux0:data/AUTOPLUGRT/saves/"
local SAVE_SOURCE = "ux0:user/00/savedata/"

local function save_dirs(path)
	local a = files.exists(path) and files.listdirs(path) or {}
	table.sort(a,function(x,y) return x.name:lower() < y.name:lower() end)
	return a
end
local function save_files(path)
	local a = files.exists(path) and files.listfiles(path) or {}
	table.sort(a,function(x,y) return x.name:lower() < y.name:lower() end)
	return a
end
local function save_equal_file(a,b)
	if file_size(a) != file_size(b) then return false end
	local x,y = io.open(a,"rb"),io.open(b,"rb")
	if not x or not y then if x then x:close() end if y then y:close() end return false end
	local same = true
	while true do
		local p,q = x:read(65536),y:read(65536)
		if p != q then same = false break end
		if not p then break end
	end
	x:close(); y:close()
	return same
end
local function save_tree_equal(a,b)
	if not files.exists(a) or not files.exists(b) then return false end
	local ad,bd,af,bf = save_dirs(a),save_dirs(b),save_files(a),save_files(b)
	if #ad != #bd or #af != #bf then return false end
	for i=1,#ad do
		if ad[i].name != bd[i].name or not save_tree_equal(a..ad[i].name.."/",b..bd[i].name.."/") then return false end
	end
	for i=1,#af do
		if af[i].name != bf[i].name or not save_equal_file(a..af[i].name,b..bf[i].name) then return false end
	end
	return true
end
local function save_copy_tree(src,dst)
	if not files.exists(dst) then files.mkdir(dst) end
	for _,d in ipairs(save_dirs(src)) do
		if not save_copy_tree(src..d.name.."/",dst..d.name.."/") then return false end
	end
	for _,f in ipairs(save_files(src)) do files.copy(src..f.name,dst) end
	return true
end
local function save_stamp()
	local ok,s = pcall(os.date,"%Y%m%d-%H%M%S")
	if ok and type(s) == "string" and s:match("^%d%d%d%d%d%d%d%d%-%d%d%d%d%d%d$") then return s end
	return string.format("snapshot-%010d",math.floor(os.clock()*1000))
end
local function save_backup_one(id)
	if not id or not id:match("^[%w_%-]+$") then return false,"invalid title ID" end
	local src = SAVE_SOURCE..id.."/"
	if not files.exists(src) then return false,"no save data" end
	local root = SAVE_ROOT..id.."/"
	files.mkdir(SAVE_ROOT); files.mkdir(root)
	local dirs = save_dirs(root)
	-- Compare only the newest snapshot. A save that returns to an older state
	-- still deserves a new dated snapshot after a newer, different save.
	if #dirs > 0 then
		local latest = root..dirs[#dirs].name.."/"..id.."/"
		if files.exists(latest) and save_tree_equal(src,latest) then return true,"unchanged" end
	end
	local info = files.exists("ux0:") and os.devinfo("ux0:")
	local need = tonumber(files.size(src)) or 0
	if info and tonumber(info.free) and tonumber(info.free) < need + 16*1024*1024 then return false,"not enough space" end
	local stamp, dest, stage = save_stamp(), nil, nil
	local pending = SAVE_ROOT..".pending/"..id.."/"
	files.mkdir(SAVE_ROOT..".pending/"); files.mkdir(pending)
	for i=0,999 do
		local suffix = i == 0 and "" or string.format("-%02d",i)
		local candidate = root..stamp..suffix
		local temporary = pending..stamp..suffix
		if not files.exists(candidate) and not files.exists(temporary) then dest,stage = candidate,temporary break end
	end
	if not dest then return false,"cannot allocate snapshot name" end
	local target = stage.."/"..id.."/"
	files.mkdir(stage)
	if not save_copy_tree(src,target) or not save_tree_equal(src,target) then
		return false,"copy verification failed; live save was not touched"
	end
	-- files.move moves a folder into its destination directory; the matching
	-- timestamp name makes this a same-device publish after full verification.
	files.move(stage,root)
	if files.exists(stage) or not files.exists(dest.."/"..id.."/") or not save_tree_equal(src,dest.."/"..id.."/") then
		return false,"verified snapshot could not be published; live save was not touched"
	end
	return true,"created"
end

-- Snapshot a set of related Adrenaline save folders (PSP can use more than one
-- SAVEDATA folder per title). The source memories are encoded in folder names.
local function save_backup_group(key,sources)
	if not key or not key:match("^[%w_%-]+$") or #sources == 0 then return false,"no save data" end
	local root = SAVE_ROOT..key.."/"
	files.mkdir(SAVE_ROOT); files.mkdir(root)
	local dirs = save_dirs(root)
	if #dirs > 0 then
		local latest = root..dirs[#dirs].name.."/"..key.."/"
		local old = save_dirs(latest)
		local same = #old == #sources
		if same then
			for i=1,#sources do
				local found = false
				for j=1,#old do
					if old[j].name == sources[i].name and save_tree_equal(sources[i].path,latest..old[j].name.."/") then found = true break end
				end
				if not found then same = false break end
			end
		end
		if same then return true,"unchanged" end
	end
	local need = 0
	for _,s in ipairs(sources) do need = need + (tonumber(files.size(s.path)) or 0) end
	local info = files.exists("ux0:") and os.devinfo("ux0:")
	if info and tonumber(info.free) and tonumber(info.free) < need + 16*1024*1024 then return false,"not enough space" end
	local stamp, dest, stage = save_stamp(), nil, nil
	local pending = SAVE_ROOT..".pending/"..key.."/"
	files.mkdir(SAVE_ROOT..".pending/"); files.mkdir(pending)
	for i=0,999 do
		local suffix = i == 0 and "" or string.format("-%02d",i)
		local candidate, temporary = root..stamp..suffix,pending..stamp..suffix
		if not files.exists(candidate) and not files.exists(temporary) then dest,stage = candidate,temporary break end
	end
	if not dest then return false,"cannot allocate snapshot name" end
	local target = stage.."/"..key.."/"
	files.mkdir(stage)
	for _,s in ipairs(sources) do
		local to = target..s.name.."/"
		if not save_copy_tree(s.path,to) or not save_tree_equal(s.path,to) then
			return false,"copy verification failed; live save was not touched"
		end
	end
	files.move(stage,root)
	if files.exists(stage) then return false,"snapshot publish failed; live save was not touched" end
	for _,s in ipairs(sources) do
		if not save_tree_equal(s.path,dest.."/"..key.."/"..s.name.."/") then
			return false,"published snapshot verification failed; live save was not touched"
		end
	end
	return true,"created"
end

local function adrenaline_save_sources()
	local sources = {}
	-- Adrenaline can be configured to use any of these partitions. Snapshot
	-- every SAVEDATA folder once an UMAO PSP/PS1 bubble has been registered:
	-- PSP games may use custom folder names, and PS1 uses DISC_ID folders.
	for _,mem in ipairs({"ux0:","uma0:","ur0:","imc0:","xmc0:"}) do
		-- Usually Adrenaline stores its virtual Memory Stick under pspemu/.
		-- Its "memory stick = <partition>:" setting can also use the partition root.
		for _,sub in ipairs({"pspemu/PSP/SAVEDATA/","PSP/SAVEDATA/"}) do
			local base = mem..sub
			if files.exists(base) then
				local label = sub:sub(1,6) == "pspemu" and "pspemu_" or "root_"
				for _,d in ipairs(save_dirs(base)) do
					sources[#sources+1] = {name=mem:sub(1,-2).."_"..label..d.name,path=base..d.name.."/"}
				end
			end
		end
	end
	return sources
end

-- Only UMAO!-marked bubbles are automatic targets. The backup is taken the next
-- time AutoPlugin Rt:3 opens, after the player has returned from the game.
function saves_auto_backup()
	local made,failed,seen = 0,0,{}
	-- A power loss can leave an unpublished staging tree. It is never a valid
	-- snapshot, so reclaim only this private temporary directory on next start.
	if files.exists(SAVE_ROOT..".pending/") then files.delete(SAVE_ROOT..".pending/") end
	local tracked, emulated = {}, { psp = {}, ps1 = {} }
	-- Vita IDs are kept in the original flat registry for backwards compatibility.
	for _,f in ipairs(save_files("ux0:data/AUTOPLUGRT/umao-saves/")) do
		local id = f.name:match("^([%w_%-]+)%.txt$")
		if id then tracked[id:upper()] = true end
	end
	-- PSP and PS1 bubbles have separate registries because their save folders
	-- live under Adrenaline's PSP/SAVEDATA tree, not Vita's user/00/savedata.
	for _,kind in ipairs({"psp","ps1"}) do
		local folder = "ux0:data/AUTOPLUGRT/umao-saves/"..kind.."/"
		for _,f in ipairs(save_files(folder)) do
			local id = f.name:match("^([%w_%-]+)%.txt$")
			if id then emulated[kind][id:upper()] = true end
		end
	end
	-- Backward compatibility for link bubbles created before the registry existed.
	local apps = files.exists("ux0:app/") and files.listdirs("ux0:app/") or {}
	for _,app in ipairs(apps) do
		local id = app.name:upper()
		if files.exists("ux0:app/"..id.."/umadiver.txt") then tracked[id] = true end
	end
	for id in pairs(tracked) do
		local save_id = id
		local title_path = "ux0:app/"..id
		if not files.exists(title_path.."/sce_sys/param.sfo") then title_path = "uma0:app/"..id end
		if files.exists(title_path.."/sce_sys/param.sfo") then
			-- game.info expects the title directory, not the param.sfo file path.
			local ok,info = pcall(game.info,title_path)
			if ok and type(info) == "table" and info.INSTALL_DIR_SAVEDATA and info.INSTALL_DIR_SAVEDATA != "" then
				save_id = tostring(info.INSTALL_DIR_SAVEDATA):upper()
			end
		end
		if not seen[save_id] and files.exists(SAVE_SOURCE..save_id.."/") then
			seen[save_id] = true
			local good,why = save_backup_one(save_id)
			if not good then failed = failed + 1 elseif why == "created" then made = made + 1 end
		end
	end
	if next(emulated.psp) or next(emulated.ps1) then
		local sources = adrenaline_save_sources()
		if #sources > 0 then
			local good,why = save_backup_group("ADRENALINE",sources)
			if not good then failed = failed + 1 elseif why == "created" then made = made + 1 end
		end
	end
	if failed > 0 then
		local p = SAVE_ROOT.."backup.log"
		files.mkdir(SAVE_ROOT)
		local fp = io.open(p,"ab")
		if fp then fp:write(save_stamp().." automatic save backup: "..failed.." failed\n"); fp:close() end
	end
	return made,failed
end
