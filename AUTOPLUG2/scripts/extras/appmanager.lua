--[[
	AutoPlugin Rt - games and apps on the memory card: sizes, saves, updates and mods on/off,
	VPK, copy, move, uninstall. And what removed titles have left behind.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

dofile("plugins/datafolders.lua")

local DATA = "ux0:data/AUTOPLUGRT/"
local SAVES = "ux0:user/00/savedata/"
local MEMORIES = { "ux0:", "ur0:", "uma0:", "imc0:", "xmc0:" }
-- folders that hold one subfolder for each title; "official" ones belong to the system
local ADDONS = {
	{ dir = "patch", text = "RT_AM_UPDATE", official = true },
	{ dir = "addcont", text = "RT_AM_DLC", official = true },
	{ dir = "rePatch", text = "RT_AM_REPATCH" },
	{ dir = "reAddcont", text = "RT_AM_READDCONT" },
}

------------------------------------------------------------------ helpers
local sizes = {}
function am_size(path)
	if sizes[path] == nil then sizes[path] = files.exists(path) and tonumber((files.size(path))) or 0 end
	return sizes[path]
end
local function am_forget(path) sizes[path] = nil end
local function am_forget_tree(path)
	for cached in pairs(sizes) do
		if cached == path or cached:sub(1,#path+1) == path.."/" then sizes[cached] = nil end
	end
end

function am_text(bytes) return tostring(files.sizeformat(bytes or 0)) end

local function free_space(mem)
	local info = files.exists(mem) and os.devinfo(mem)
	return info and tonumber(info.free) or nil
end

-- Shown at every frame, asked to the console every two seconds
local memories, asked_at = nil, 0
function am_memories(now)
	if memories and not now and os.clock()-asked_at < 2 and os.clock() >= asked_at then return memories end
	local list = {}
	for i=1, #MEMORIES do
		local free = free_space(MEMORIES[i])
		if free then list[#list+1] = { name = MEMORIES[i], free = free } end
	end
	memories, asked_at = list, os.clock()
	return list
end

local function has_text(list, value)
	for i=1, #list do if list[i] == value then return true end end
	return false
end

-- The progress screens exist only while something runs: ONElua calls them by name
local function busy(title, work)
	local function show(file, part)
		power.tick(0)
		ui.header(title)
		screen.print(480,440,T("RT_AM_DONT_TURN_OFF"),0.9,ui.amber,0x0,__ACENTER,900)
		ui.wait(title,tostring(file or ""),part)
	end
	local oldcopy, olddel, oldzip = onCopyFiles, onDeleteFiles, onCompressZip
	onCopyFiles = function (size, written, file) show(file, (size or 0) > 0 and written/size or nil) end
	onDeleteFiles = function (file) show(file) end
	onCompressZip = function (size, written, file) show(file, (size or 0) > 0 and written/size or nil) return 1 end
	buttons.homepopup(0)
	show("")
	local result = work()
	buttons.homepopup(1)
	onCopyFiles, onDeleteFiles, onCompressZip = oldcopy, olddel, oldzip
	buttons.read()
	return result
end

local function remove_path(path)
	return busy(T("RT_AM_REMOVING"), function ()
		files.delete(path)
		am_forget(path)
		return not files.exists(path)
	end)
end

-- A size-only check can accept a damaged copy. Compare every path and every byte
-- before reporting success; this is used by memory copies and save/VPK data recovery.
local function same_file_bytes(src,dst)
	if am_size(src) != am_size(dst) then return false end
	local a,b = io.open(src,"rb"),io.open(dst,"rb")
	if not a or not b then if a then a:close() end if b then b:close() end return false end
	local same = true
	while true do
		local x,y = a:read(65536),b:read(65536)
		if x != y then same = false break end
		if not x then break end
	end
	a:close(); b:close()
	return same
end
local function same_tree(src,dst)
	src = src:gsub("/+$",""); dst = dst:gsub("/+$","")
	if not files.exists(src) or not files.exists(dst) then return false end
	local src_dir,dst_dir = files.exists(src.."/"),files.exists(dst.."/")
	if src_dir != dst_dir then return false end
	-- A loose PSP image is a file, not a directory; verify it as a file.
	if not src_dir then return same_file_bytes(src,dst) end
	local sd,dd = files.listdirs(src) or {},files.listdirs(dst) or {}
	local sf,df = files.listfiles(src) or {},files.listfiles(dst) or {}
	if #sd != #dd or #sf != #df then return false end
	local by_dir,by_file = {},{}
	for i=1,#dd do by_dir[dd[i].name] = true end
	for i=1,#df do by_file[df[i].name] = true end
	for i=1,#sd do
		local name = sd[i].name
		if not by_dir[name] or not same_tree(src.."/"..name,dst.."/"..name) then return false end
	end
	for i=1,#sf do if not by_file[sf[i].name] or not same_file_bytes(src.."/"..sf[i].name,dst.."/"..sf[i].name) then return false end end
	return true
end
-- Copy a complete tree explicitly. Vita's files.copy return value is not
-- consistent across file types, so the final byte-for-byte tree check is authoritative.
local function copy_tree(src,dst)
	src = src:gsub("/+$",""); dst = dst:gsub("/+$","")
	if not files.exists(src) then return false end
	if not files.exists(dst) then files.mkdir(dst) end
	if files.exists(src.."/") then
		for _,d in ipairs(files.listdirs(src) or {}) do
			if not copy_tree(src.."/"..d.name,dst.."/"..d.name) then return false end
		end
		for _,f in ipairs(files.listfiles(src) or {}) do files.copy(src.."/"..f.name,dst) end
	else
		local parent = dst:match("^(.*)/[^/]+$")
		if parent then files.mkdir(parent) end
		files.copy(src,dst)
	end
	return same_tree(src,dst)
end
local function copy_checked(src, dir)
	src = src:gsub("/+$","")
	files.mkdir(dir)
	local dst = dir..files.nopath(src)
	am_forget_tree(dst)
	local ok = copy_tree(src,dst) and same_tree(src,dst)
	if not ok and files.exists(dst) then files.delete(dst) end
	am_forget_tree(dst)
	return ok
end

function ui.choose(title, options)
	local picked = nil
	local list = {}
	for i=1, #options do list[i] = { text = options[i].text, desc = options[i].desc, value = options[i].value } end
	local scroll = newScroll(list,9)
	buttons.interval(10,6)
	while true do
		ui.read()
		ui.header(title)
		local y = 66
		for i=scroll.ini, scroll.lim do
			if list[i] then
				ui.row(20,y,920,38,i == scroll.sel)
				screen.print(40,y+10,list[i].text,1.0,ui.text,0x0,__ALEFT,560)
				if list[i].value then screen.print(925,y+11,list[i].value,0.9,ui.cyan,0x0,__ARIGHT) end
			end
			y += 42
		end
		ui.scrollbar(66,9*42,scroll,9)
		if list[scroll.sel] then ui.desc(466,list[scroll.sel].desc) end
		ui.footer({ {scancel,T("STRING_BACK")}, {saccept,T("RT_USE")} })
		screen.flip()
		if ui.up() then scroll:up() end
		if ui.down() then scroll:down() end
		if ui.cancel() then return nil end
		if buttons.accept and options[scroll.sel] then return options[scroll.sel] end
		vol_mp3()
	end
end

------------------------------------------------------------------ what is installed
local function is_game(id) return id:match("^PC%u%u%d%d%d%d%d$") != nil end

function am_list()
	local out, list = {}, game.list(__GAME_LIST_ALL) or {}
	for i=1, #list do
		local a = list[i]
		ui.tick(i,#list)
		if a.id and a.id:sub(1,4) != "NPXS" then
			local sdk = tonumber(a.sdk) or 0
			local kind = "app"
			if is_game(a.id) then kind = "game"
			elseif a.type == "EG" or a.type == "ME" or a.type == "mb" or a.type == "mba" or (sdk > 0 and sdk <= 661) then kind = "psp" end
			local path = a.path or ("ux0:app/"..a.id)
			out[#out+1] = { id = a.id, title = (a.title or a.id):gsub("[\r\n]+"," "), version = a.version, kind = kind,
				path = path, mem = (path:match("^(%w+:)") or "ux0:"):lower(), self = a.id == os.titleid() }
		end
	end
	return out
end

-- What is on the memories without a bubble: the home screen knows only the titles of the one mounted as ux0, while on uma0
-- and on the others there may be whole games. loose = true; file = it is one file (ISO, CSO) and not a folder
local function info_of(path)
	local ok, t = pcall(game.info,path)
	return ok and type(t) == "table" and t or {}
end
function am_loose(installed)
	local out, have = {}, {}
	for i=1, #installed do have[installed[i].path:lower():gsub("/+$","")] = true end
	for m=1, #MEMORIES do
		local mem = MEMORIES[m]
		local dirs = files.exists(mem.."app") and files.listdirs(mem.."app") or {}
		for i=1, #dirs do
			local id, path = dirs[i].name:upper(), mem.."app/"..dirs[i].name
			if id:match("^%u%u%u%u%w%w%w%w%w$") and id:sub(1,4) != "NPXS" and not have[path:lower()] and files.exists(path.."/sce_sys/param.sfo") then
				local sfo = info_of(path.."/sce_sys/param.sfo")
				out[#out+1] = { id = id, title = tostring(sfo.TITLE or id):gsub("[\r\n]+"," "), version = sfo.APP_VER or sfo.VERSION, kind = is_game(id) and "game" or "app",
					path = path, mem = mem, loose = true, self = id == os.titleid(), icon = path.."/sce_sys/icon0.png" }
			end
		end
		local isos = files.exists(mem.."pspemu/ISO") and files.listfiles(mem.."pspemu/ISO") or {}
		for i=1, #isos do
			local name = isos[i].name
			local ext = name:lower():match("%.(%w+)$")
			if ext == "iso" or ext == "cso" or ext == "zso" or ext == "jso" or ext == "dax" then
				out[#out+1] = { id = ext:upper(), title = name:sub(1,-#ext-2), kind = "psp", path = mem.."pspemu/ISO/"..name, mem = mem, loose = true, file = true }
			end
		end
		local ebs = files.exists(mem.."pspemu/PSP/GAME") and files.listdirs(mem.."pspemu/PSP/GAME") or {}
		for i=1, #ebs do
			local path = mem.."pspemu/PSP/GAME/"..ebs[i].name
			if not have[path:lower()] and files.exists(path.."/EBOOT.PBP") then
				out[#out+1] = { id = ebs[i].name, title = tostring(info_of(path.."/EBOOT.PBP").TITLE or ebs[i].name):gsub("[\r\n]+"," "), kind = "psp", path = path, mem = mem, loose = true }
			end
		end
	end
	return out
end
local function cover_of(a, size) return a.icon and ui.picture(a.icon,size,size) or game_cover(a.id,size) end

local function save_of(a)
	local sfo = a.kind == "game" and game.info and game.info(a.path.."/sce_sys/param.sfo")
	return SAVES..((sfo and sfo.INSTALL_DIR_SAVEDATA) or a.id)
end

-- Updates, DLC and mods of a title, with the ones that are switched off
function am_addons(id)
	local out = {}
	for i=1, #MEMORIES do
		for j=1, #ADDONS do
			local on, off = MEMORIES[i]..ADDONS[j].dir.."/"..id, MEMORIES[i]..ADDONS[j].dir.."_off/"..id
			if files.exists(on) then out[#out+1] = { path = on, active = true, kind = ADDONS[j], mem = MEMORIES[i], id = id } end
			if files.exists(off) then out[#out+1] = { path = off, active = false, kind = ADDONS[j], mem = MEMORIES[i], id = id } end
		end
	end
	return out
end

function am_toggle(x)
	local from = x.mem..x.kind.dir..(x.active and "/" or "_off/")
	local to = x.mem..x.kind.dir..(x.active and "_off/" or "/")
	if files.exists(to..x.id) then os.message(T("RT_AM_BOTH",to..x.id)) return false end
	files.mkdir(to)
	return busy(x.active and T("HUB_TURN_OFF") or T("HUB_TURN_ON"), function ()
		files.move(from..x.id, to)
		am_forget(from..x.id) am_forget(to..x.id)
		return files.exists(to..x.id) and not files.exists(from..x.id)
	end)
end

------------------------------------------------------------------ data folders
local function plain(text) return (tostring(text):lower():gsub("[^%w]","")) end

local links = nil
local function read_links()
	links = {}
	for folder, id in (files.read(DATA.."links.txt") or ""):gmatch("([^\r\n=]+)=(%w+)") do links[folder:lower()] = id end
end
local function write_links()
	local text = ""
	for folder, id in pairs(links) do text = text..folder.."="..id.."\n" end
	files.write(DATA.."links.txt",text)
end

-- Folders that the catalogue itself creates
local function catalogue_folder(name)
	for i=1, #plugins do
		for _, x in ipairs(plugins[i].extra or {}) do
			local folder = type(x) == "table" and tostring(x.to or ""):match(":data/([^/]+)/")
			if folder and folder:lower() == name then return plugins[i].path end
		end
	end
end

-- owner = { app = item } or { plugin = file, active = bool } or { gone = title ID } or nil when nobody is known
function am_owner(folder, installed)
	if not links then read_links() end
	local key = folder:lower()
	local known = links[key] and { app = links[key] } or DATAFOLDERS[key]
	if known and known.keep then return { keep = true } end
	if known and known.app then
		for i=1, #installed do if installed[i].id == known.app then return { app = installed[i] } end end
		return { gone = known.app }
	end
	local file = known and known.plugin or catalogue_folder(key)
	if file then return { plugin = file, active = #tai.findALL(file) > 0 } end
	local name = plain(folder)
	if name == "" then return nil end
	for i=1, #installed do
		local a = installed[i]
		if name == plain(a.id) or name == plain(a.title) then return { app = a } end
	end
	for i=1, #installed do
		local title = plain(installed[i].title)
		if (#name >= 5 and title:find(name,1,true)) or (#title >= 5 and name:find(title,1,true)) then return { app = installed[i] } end
	end
	return nil
end

function am_datafolders(installed)
	local out = {}
	for i=1, #MEMORIES do
		local base = MEMORIES[i].."data/"
		local dirs = files.exists(base) and files.listdirs(base) or {}
		for j=1, #dirs do
			local owner = am_owner(dirs[j].name, installed)
			if not (owner and owner.keep) then out[#out+1] = { name = dirs[j].name, path = base..dirs[j].name, owner = owner } end
		end
	end
	return out
end

-- What is left of titles that are not installed any more
function am_leftovers(installed)
	local have, out = {}, {}
	for i=1, #installed do
		have[installed[i].id:upper()] = true
		if installed[i].kind == "game" then have[files.nopath(save_of(installed[i])):upper()] = true end
	end
	-- a game of another memory needs its update and its saves too
	local loose = am_loose(installed)
	for i=1, #loose do
		have[loose[i].id:upper()] = true
		if loose[i].kind == "game" then have[files.nopath(save_of(loose[i])):upper()] = true end
	end
	local function look(base, text, save)
		local dirs = files.exists(base) and files.listdirs(base) or {}
		for i=1, #dirs do
			local id = dirs[i].name:upper()
			if id:match("^%u%u%u%u%d%d%d%d%d$") and id:sub(1,4) != "NPXS" and not have[id] then
				out[#out+1] = { name = id, path = base..dirs[i].name, text = text, save = save }
			end
		end
	end
	for i=1, #MEMORIES do
		for j=1, #ADDONS do
			look(MEMORIES[i]..ADDONS[j].dir.."/",T(ADDONS[j].text))
			look(MEMORIES[i]..ADDONS[j].dir.."_off/",T(ADDONS[j].text))
		end
	end
	look(SAVES,T("RT_AM_SAVE"),true)
	return out
end

------------------------------------------------------------------ actions
-- Adrenaline and others load a plugin from their own folder
local function plugin_inside(a)
	local all, mark = (files.read(tai.path) or ""):lower(), "app/"..a.id:lower().."/"
	for line in all:gmatch("[^\r\n]+") do
		if not line:match("^%s*#") and line:find(mark,1,true) then return true end
	end
	return false
end

function am_backup_save(a)
	local src = save_of(a)
	local dir = DATA.."saves/"..a.id.."/"..os.date("%Y%m%d-%H%M%S").."/"
	local ok = busy(T("RT_AM_SAVE_BACKUP"), function ()
		files.mkdir(DATA.."saves/") files.mkdir(DATA.."saves/"..a.id.."/")
		return copy_checked(src, dir)
	end)
	if not ok then files.delete(dir) end
	return ok, dir
end

local function save_backups(a)
	local out, dirs = {}, {}
	local base = DATA.."saves/"..a.id.."/"
	if files.exists(base) then dirs = files.listdirs(base) or {} end
	for i=1, #dirs do out[#out+1] = { name = dirs[i].name, path = base..dirs[i].name.."/" } end
	table.sort(out, function (x,y) return x.name > y.name end)
	return out
end

local function restore_save(a)
	local options, list = {}, save_backups(a)
	for i=1, #list do
		local d = list[i].name
		options[i] = { text = d:gsub("^(%d%d%d%d)(%d%d)(%d%d)%-(%d%d)(%d%d)(%d%d)$","%1-%2-%3  %4:%5"), value = am_text(am_size(list[i].path)), path = list[i].path }
	end
	local pick = ui.choose(T("RT_AM_SAVE_RESTORE"), options)
	if not pick or os.message(T("RT_AM_SAVE_RESTORE_ASK",a.title),1) != 1 then return end
	local dst = save_of(a)
	-- the current save is kept too, and only then replaced
	if files.exists(dst) and not am_backup_save(a) then os.message(T("RT_AM_FAILED")) return end
	local ok = busy(T("RT_AM_SAVE_RESTORE"), function ()
		if files.exists(dst) then files.delete(dst) end
		am_forget(dst)
		return copy_checked(pick.path..files.nopath(dst), SAVES)
	end)
	os.message(ok and T("RT_AM_DONE") or T("RT_AM_FAILED"))
end

function am_can_vpk(a) return a.kind == "app" and not a.self and not files.exists(a.path.."/sce_pfs") and files.exists(a.path.."/eboot.bin") end
-- A whole game: its folder as it is, still locked as it came. The licence is not put in: it stays on this console
function am_can_vpk_game(a) return a.kind != "psp" and not a.self and not am_can_vpk(a) and files.exists(a.path.."/eboot.bin") and files.exists(a.path.."/sce_sys/param.sfo") end

-- Data folders inside a VPK: they come out in the folder of the app, with a list of where they go. See vpk_data
local LIST = "autoplugin_data.txt"
local FOUR = 4*1024*1024*1024-1	-- a zip does not hold more
-- data: folders to put in too, by their paths
function am_make_vpk(a, mem, data)
	local whole = am_can_vpk_game(a)
	data = data or {}
	local dir = mem.."data/AUTOPLUGRT/vpk/"
	local name = a.id.."_"..tostring(a.version or "1.00"):gsub("[^%w%.]","")
	local need, where = am_size(a.path), ""
	for i=1, #data do
		local n = files.nopath(data[i])
		if files.exists(a.path.."/"..n) then return false, T("RT_AM_BOTH",n) end
		need += am_size(data[i])
		where = where..n.."="..data[i]:sub(1,-#n-1).."\n"
	end
	if #data > 0 then name = name.."_data" end
	if need > FOUR then return false, T("RT_AM_VPK_4GB",am_text(need)) end
	if (free_space(mem) or 0) < need + 16*1024*1024 then return false, T("RT_AM_NO_SPACE",mem) end
	files.mkdir(mem.."data/") files.mkdir(mem.."data/AUTOPLUGRT/") files.mkdir(dir)
	local zip, vpk = dir..name..".zip", dir..name..".vpk"
	local ok = busy(T("RT_AM_VPK"), function ()
		files.delete(zip) files.delete(vpk)
		local parts, list = {}, files.list(a.path) or {}
		-- sce_sys goes in without "package": its files belong to this install and stop the next one at 99%
		local stage = DATA.."vpk_tmp/"
		files.delete(stage)
		files.mkdir(stage)
		if not whole then
			files.copy(a.path.."/sce_sys", stage)
			files.delete(stage.."sce_sys/package")
			if not files.exists(stage.."sce_sys/param.sfo") then files.delete(stage) return false end
		end
		for i=1, #list do
			if whole or list[i].name:lower() != "sce_sys" then parts[#parts+1] = list[i].path or (a.path.."/"..list[i].name) end
		end
		if not whole then parts[#parts+1] = stage.."sce_sys" end
		if #data > 0 then
			for i=1, #data do parts[#parts+1] = data[i] end
			files.write(stage..LIST,where)
			parts[#parts+1] = stage..LIST
		end
		files.makezip(zip, parts)
		files.delete(stage)
		-- a VPK is good only with these two files in the right place
		local inside, eboot, sfo = files.scan(zip) or {}, false, false
		for i=1, #inside do
			local n = tostring(inside[i].name):lower()
			if n == "eboot.bin" then eboot = true elseif n == "sce_sys/param.sfo" then sfo = true
			elseif not whole and n:find("sce_sys/package/",1,true) then files.delete(zip) return false end
		end
		if not (eboot and sfo) then files.delete(zip) return false end
		files.rename(zip, name..".vpk")
		return files.exists(vpk)
	end)
	return ok, ok and vpk or T("RT_AM_FAILED")
end

-- An app installed from such a VPK: its folders go where they were. One that is there already is never touched
function vpk_data(a)
	local out = {}
	for n, to in (files.exists(a.path.."/"..LIST) and files.read(a.path.."/"..LIST) or ""):gmatch("([^\r\n=]+)=(%w+:data/)") do
		if not n:find("/",1,true) and n != ".." and files.exists(a.path.."/"..n) then out[#out+1] = { from = a.path.."/"..n, to = files.exists(to:match("^%w+:")) and to or "ux0:data/", name = n } end
	end
	return out
end
function vpk_data_put(a)
	local list, done, stay = vpk_data(a), 0, {}
	busy(T("RT_AM_DATA_PUT"), function ()
		for i=1, #list do
			local x = list[i]
			if files.exists(x.to..x.name) then stay[#stay+1] = x.to..x.name
			else
				local size = am_size(x.from)
				files.mkdir(x.to)
				files.move(x.from,x.to)
				if not files.exists(x.to..x.name) then files.copy(x.from,x.to) end	-- another memory
				am_forget(x.to..x.name)
				if am_size(x.to..x.name) == size then
					done += 1
					files.delete(x.from)
				else stay[#stay+1] = x.to..x.name end
				am_forget(x.from)
			end
		end
	end)
	if #stay == 0 then files.delete(a.path.."/"..LIST) end
	am_forget(a.path)
	return done, stay
end

local function pick_memory(a, title, but, more)
	local options, list = {}, am_memories(true)
	for i=1, #list do
		if list[i].name != but then options[#options+1] = { text = list[i].name, value = T("RT_AM_FREE",am_text(list[i].free)), mem = list[i].name, free = list[i].free } end
	end
	if #options == 0 then os.message(T("RT_AM_ONE_MEMORY")) return nil end
	local pick = ui.choose(title, options)
	if pick and pick.free < am_size(a.path) + (more or 0) + 16*1024*1024 then os.message(T("RT_AM_NO_SPACE",pick.mem)) return nil end
	return pick and pick.mem
end

local function move_const(from, to)
	return _G["__GAME_MOVE_"..from:gsub(":",""):upper().."2"..to:gsub(":",""):upper()]
end

-- An UMAO! link bubble is a small ux0 stub that must stay on ux0.
-- Moving or copying that stub would not move the real title on uma0.
local function umao_link(a)
	return a and a.id and files.exists("ux0:app/"..a.id.."/umadiver.txt")
end

function am_copy(a,to,quiet)
	if not a or not to or not to:match("^[%w]+:$") or a.mem == to or umao_link(a) then return false end
	if a.self or a.kind == "psp" then return false end
	local target = to.."app/"..a.id
	if files.exists(target) then
		if not quiet then os.message(T("RT_AM_BOTH",target)) end
		return false
	end
	if (free_space(to) or 0) < am_size(a.path) + 16*1024*1024 then
		if not quiet then os.message(T("RT_AM_NO_SPACE",to)) end
		return false
	end
	local ok = busy(T("RT_AM_COPY"),function () return copy_checked(a.path,to.."app/") end)
	am_forget(target)
	if not ok or not files.exists(target) or not same_tree(a.path,target) then
		if not quiet then os.message(T("RT_AM_FAILED")) end
		return false
	end
	return true,target
end

function am_move(a, to, quiet)
	if umao_link(a) then if not quiet then os.message(T("RT_AM_MOVE_NO",a.mem,to)) end return false end
	local how = move_const(a.mem, to)
	if how == nil then if not quiet then os.message(T("RT_AM_MOVE_NO",a.mem,to)) end return false end
	local total = am_size(a.path)
	local result = busy(T("RT_AM_MOVE"), function () return game.move(a.id, how, total) end)
	if result == 1 then
		local target = to.."app/"..a.id
		if not files.exists(target) or files.exists(a.path) then
			if not quiet then os.message(T("RT_AM_FAILED")) end
			return false
		end
		am_forget(a.path); am_forget(target)
		a.path, a.mem = target, to
		return true
	end
	if not quiet then os.message(result == -4 and T("RT_AM_NO_SPACE",to) or T("RT_AM_FAILED")) end
	return false
end

-- Several titles to one memory, one after the other. What cannot move stays, and is said at the end
function am_move_many(list, to)
	local go, need, stay = {}, 0, {}
	for i=1, #list do
		local a = list[i]
		if a.mem != to then
			if a.self or a.loose or a.kind == "psp" or umao_link(a) or plugin_inside(a) or move_const(a.mem,to) == nil then stay[#stay+1] = a.title
			else go[#go+1] = a need += am_size(a.path) end
		end
	end
	if #go == 0 then os.message(T("RT_AM_FAILED")..(#stay > 0 and "\n\n"..table.concat(stay,"\n") or "")) return 0 end
	if need+16*1024*1024 > (free_space(to) or 0) then os.message(T("RT_AM_NO_SPACE",to).."\n\n"..am_text(need)) return 0 end
	if os.message(T("RT_AM_MOVE_MANY",#go,am_text(need),to)..(#stay > 0 and "\n\n"..T("RT_AM_STAY").."\n"..table.concat(stay,"\n") or ""),1) != 1 then return 0 end
	local done = 0
	for i=1, #go do
		ui.step(i-1,#go,go[i].title)
		if am_move(go[i],to,true) then done += 1 else stay[#stay+1] = go[i].title end
	end
	ui.step()
	os.message(T("RT_SD_DONE",done,#go)..(done < #go and "\n\n"..T("RT_AM_STAY").."\n"..table.concat(stay,"\n") or ""))
	return done
end

function am_uninstall(a, installed)
	if plugin_inside(a) and os.message(T("RT_AM_PLUGIN_INSIDE",a.title),1) != 1 then return false end
	if os.message(T("RT_AM_UNINSTALL_ASK",a.title,a.id,am_text(am_size(a.path))),1) != 1 then return false end
	local save = save_of(a)
	if files.exists(save) and os.message(T("RT_AM_SAVE_FIRST"),1) == 1 then
		if not am_backup_save(a) then os.message(T("RT_AM_FAILED")) return false end
	end
	-- found before removing it: afterwards nobody claims these folders
	local rest, size = {}, 0
	local mods = am_addons(a.id)
	for i=1, #mods do rest[#rest+1] = mods[i].path end
	local data = am_datafolders(installed)
	for i=1, #data do
		if data[i].owner and data[i].owner.app and data[i].owner.app.id == a.id then rest[#rest+1] = data[i].path end
	end
	busy(T("HUB_UNINSTALL"), function () game.delete(a.id) end)
	if game.exists(a.id) then os.message(T("RT_AM_FAILED")) return false end
	am_forget(a.path)
	local text = ""
	for i=#rest, 1, -1 do
		if files.exists(rest[i]) then size += am_size(rest[i]) text = rest[i].."\n"..text else table.remove(rest,i) end
	end
	if #rest > 0 and os.message(T("RT_AM_REST_ASK",am_text(size),text),1) == 1 then
		for i=1, #rest do remove_path(rest[i]) end
	end
	return true
end

------------------------------------------------------------------ page of one title
local function am_open(a)
	if os.message(T("RT_LAUNCH",a.title),1) == 1 then
		if change or ReloadConfig then tai.sync() end
		game.launch(a.id)
	end
end

local function title_page(a, installed)
	local gone, asked = false, false
	local function rows()
		if gone then return {} end
		local list = {}
		local function add(text, desc, value, funct, tint) list[#list+1] = { text = text, desc = desc, value = value, funct = funct, tint = tint } end
		if a.loose then add(T(a.kind == "psp" and "RT_AM_IN_ADR" or "RT_AM_LOOSE"), T(a.kind == "psp" and "RT_AM_LOOSE_PSP" or "RT_AM_LOOSE_D",a.mem), nil, function () os.message(T(a.kind == "psp" and "RT_AM_LOOSE_PSP" or "RT_AM_LOOSE_D",a.mem)) end, ui.amber)
		elseif not a.self then add(T("RT_OPEN"), nil, nil, function () am_open(a) end) end
		if a.kind == "game" then add(T("RT_AM_PLUGINS"), T("RT_GAMES_DESC"), T("RT_N_ACTIVE",game_active(a.id)), function () game_page_of(a) end) end
		-- updates, DLC, mods
		local mods = a.kind != "psp" and am_addons(a.id) or {}
		for i=1, #mods do
			local x = mods[i]
			add(T(x.kind.text).."  ("..x.mem..")", T(x.active and "RT_AM_TURN_OFF_DESC" or "RT_AM_TURN_ON_DESC"),
				am_text(am_size(x.path)).."   "..(x.active and T("HUB_STATE_ON_SHORT") or T("HUB_LINE_OFF")), function ()
				if x.kind.official and x.active and not asked then
					if os.message(T("RT_AM_OFFICIAL"),1) != 1 then return end
					asked = true
				end
				if not am_toggle(x) then os.message(T("RT_AM_FAILED")) end
			end, x.active and ui.cyan or ui.dim)
		end
		-- save
		local save = a.loose and a.kind == "psp" and "" or save_of(a)
		if save != "" and files.exists(save) then
			add(T("RT_AM_SAVE_BACKUP"), T("RT_AM_SAVE_DESC"), am_text(am_size(save)), function ()
				local ok, dir = am_backup_save(a)
				os.message(ok and T("RT_AM_SAVED_IN",dir) or T("RT_AM_FAILED"))
			end)
		end
		local kept = save_backups(a)
		if #kept > 0 then add(T("RT_AM_SAVE_RESTORE"), T("RT_AM_SAVE_DESC"), tostring(#kept), function () restore_save(a) end) end
		if save != "" and files.exists(save) then
			add(T("RT_AM_SAVE_DELETE"), save, nil, function ()
				if os.message(T("RT_AM_DELETE_ASK",save,am_text(am_size(save))),1) == 1 and not remove_path(save) then os.message(T("RT_AM_FAILED")) end
			end, ui.amber)
		end
		-- data folders
		local data = am_datafolders(installed)
		for i=1, #data do
			local d = data[i]
			if d.owner and d.owner.app and d.owner.app.id == a.id then
				add(T("RT_AM_DATA"), d.path, am_text(am_size(d.path)), function ()
					if os.message(T("RT_AM_DELETE_ASK",d.path,am_text(am_size(d.path))),1) == 1 and not remove_path(d.path) then os.message(T("RT_AM_FAILED")) end
				end)
			end
		end
		local own = {}
		for i=1, #data do if data[i].owner and data[i].owner.app and data[i].owner.app.id == a.id then own[#own+1] = data[i].path end end
		-- a big one takes long: said before, with its weight
		local function vpk(folders)
			local more = 0
			for i=1, #(folders or {}) do more += am_size(folders[i]) end
			local mem = pick_memory(a, T("RT_AM_VPK"), nil, more)
			if not mem then return end
			local total = am_size(a.path)+more
			if (total > 300*1024*1024 or am_can_vpk_game(a)) and not ui.sure(T("RT_AM_VPK").."  "..am_text(total),T("RT_AM_VPK_LONG",am_text(total))..(am_can_vpk_game(a) and "\n\n"..T("RT_AM_VPK_GAME_NOTE") or "")) then return end
			local ok, text = am_make_vpk(a, mem, folders)
			os.message(ok and T("RT_AM_SAVED_IN",text)..(folders and "\n\n"..T("RT_AM_VPK_AFTER") or "") or text)
		end
		if am_can_vpk(a) then
			add(T("RT_AM_VPK"), T("RT_AM_VPK_DESC"), nil, function () vpk() end)
			if #own > 0 then add(T("RT_AM_VPK_DATA"), table.concat(own,"  "), nil, function () vpk(own) end) end
		elseif am_can_vpk_game(a) then add(T("RT_AM_VPK_GAME"), T("RT_AM_VPK_GAME_D"), nil, function () vpk() end) end
		if #vpk_data(a) > 0 then
			add(T("RT_AM_DATA_PUT"), T("RT_AM_DATA_PUT_D"), nil, function ()
				local _, stay = vpk_data_put(a)
				os.message(#stay == 0 and T("RT_AM_DONE") or T("RT_AM_BOTH",table.concat(stay,"\n")))
			end, ui.cyan)
		end
		if a.loose and a.kind == "psp" then
			add(T("RT_AM_COPY"), T("RT_AM_COPY_PSP"), nil, function ()
				local mem = pick_memory(a, T("RT_AM_COPY"), a.mem)
				if not mem then return end
				local dir = mem..a.path:sub(#a.mem+1,-#files.nopath(a.path)-1)
				if files.exists(dir..files.nopath(a.path)) then os.message(T("RT_AM_BOTH",dir..files.nopath(a.path))) return end
				local ok = busy(T("RT_AM_COPY"), function ()
					local at = mem
					for part in dir:sub(#mem+1):gmatch("[^/]+") do at = at..part.."/" files.mkdir(at) end
					return copy_checked(a.path, dir)
				end)
				os.message(ok and T("RT_AM_SAVED_IN",dir) or T("RT_AM_FAILED"))
			end)
		end
		if not a.self and a.kind != "psp" and not umao_link(a) then
			add(T("RT_AM_COPY"), T("RT_AM_COPY_DESC"), nil, function ()
				local mem = pick_memory(a, T("RT_AM_COPY"), a.mem)
				if not mem then return end
				local target = mem.."app/"..files.nopath(a.path)
				if files.exists(target) then os.message(T("RT_AM_BOTH",target)) return end
				local ok = am_copy(a,mem,true)
				os.message(ok and T("RT_AM_SAVED_IN",target) or T("RT_AM_FAILED"))
			end)
			if not a.loose then add(T("RT_AM_MOVE"), T("RT_AM_MOVE_DESC"), a.mem, function ()
				if plugin_inside(a) then os.message(T("RT_AM_PLUGIN_STAYS",a.title)) return end
				local mem = pick_memory(a, T("RT_AM_MOVE"), a.mem)
				if mem and os.message(T("RT_AM_MOVE_ASK",a.title,mem),1) == 1 and am_move(a, mem) then os.message(T("RT_AM_DONE")) end
			end) end
		end
		if a.loose and not a.self then
			add(T("RT_DELETE"), a.path, nil, function ()
				if os.message(T("RT_AM_DELETE_ASK",a.path,am_text(am_size(a.path))),1) == 1 then
					gone = remove_path(a.path)
					if not gone then os.message(T("RT_AM_FAILED")) end
				end
			end, ui.red)
		elseif not a.self then add(T("HUB_UNINSTALL"), T("RT_AM_UNINSTALL_DESC"), nil, function () gone = am_uninstall(a, installed) end, ui.red) end
		return list
	end

	local list, limit = rows(), 7
	local scroll = newScroll(list,limit)
	buttons.interval(10,6)
	while true do
		ui.read()
		ui.header(a.title, a.id)
		draw.fillrect(20,60,920,104,ui.panel)
		local cover = cover_of(a,88)
		if cover then cover:blit(28,68) end
		screen.print(136,72,a.title,1.1,ui.text,0x0,__ALEFT,780)
		screen.print(136,102,a.id.."   v"..tostring(a.version or "?"),0.9,ui.dim,0x0,__ALEFT)
		screen.print(136,130,a.path.."   "..am_text(am_size(a.path)),0.9,ui.cyan,0x0,__ALEFT,780)
		local y = 178
		for i=scroll.ini, scroll.lim do
			local r = list[i]
			if r then
				ui.row(20,y,920,36,i == scroll.sel)
				screen.print(40,y+9,r.text,1.0,r.tint or ui.text,0x0,__ALEFT,560)
				if r.value then screen.print(925,y+10,r.value,0.85,r.tint or ui.cyan,0x0,__ARIGHT,320) end
			end
			y += 38
		end
		ui.scrollbar(178,limit*38,scroll,limit)
		if list[scroll.sel] then ui.desc(468,list[scroll.sel].desc) end
		ui.footer({ {scancel,T("STRING_BACK")}, {saccept,T("RT_G_SELECT")} })
		screen.flip()

		if ui.up() then scroll:up() end
		if ui.down() then scroll:down() end
		if ui.cancel() then return gone end
		if buttons.accept and list[scroll.sel] then
			list[scroll.sel].funct()
			if gone then return true end
			local old = scroll
			list = rows()
			scroll = newScroll(list,limit)
			if old.lim <= #list then scroll.sel, scroll.ini, scroll.lim = old.sel, old.ini, old.lim end
		end
		vol_mp3()
	end
end

------------------------------------------------------------------ list of titles
-- L and R: games, apps, PSP. Left and right: all the memories, or one. Square marks, START has the rest
function app_manager()
	ui.back()
	message_wait()
	local all, data = {}, {}
	local kinds = { "game", "app", "psp" }
	local names = { T("RT_AM_GAMES"), T("RT_AM_APPS"), "PSP / PSM" }
	local tab, by_size, query = 1, false, ""
	local list, scroll, limit = {}, nil, 5
	local idle, marked, nmarked = 0, {}, 0
	local mems, at, count = { "" }, 1, {}	-- "": every memory

	local function total(a) return am_size(a.path) + (a.data and am_size(a.data) or 0) end
	local function load()
		all = am_list()
		local loose = am_loose(all)
		for i=1, #loose do all[#all+1] = loose[i] end
		data = am_datafolders(all)
		for i=1, #data do
			local owner = data[i].owner and data[i].owner.app
			if owner and not owner.data then owner.data = data[i].path end
		end
		-- the memories that are there, also the empty ones: a title can go there
		local now, there = mems[at], am_memories(true)
		mems, at = { "" }, 1
		for i=1, #there do if there[i].name != "ur0:" then mems[#mems+1] = there[i].name end end
		for i=1, #all do if all[i].mem == "ur0:" and mems[#mems] != "ur0:" then mems[#mems+1] = "ur0:" end end
		for i=1, #mems do if mems[i] == now then at = i end end
		marked, nmarked = {}, 0
	end
	local function build(keep)
		local old = keep and scroll or nil
		list, count = {}, {}
		for i=1, #all do
			local a = all[i]
			if a.kind == kinds[tab] and (query == "" or (a.title.." "..a.id):lower():find(query:lower(),1,true)) then
				count[a.mem], count[""] = (count[a.mem] or 0)+1, (count[""] or 0)+1
				if mems[at] == "" or a.mem == mems[at] then list[#list+1] = a end
			end
		end
		if by_size then for i=1, #list do ui.tick(i,#list,T("RT_AM_MEASURING")) list[i].total = total(list[i]) end end
		table.sort(list, function (a,b)
			if by_size and a.total != b.total then return a.total > b.total end
			if a.title:lower() != b.title:lower() then return a.title:lower() < b.title:lower() end
			return a.id < b.id
		end)
		scroll = newScroll(list,limit)
		if old and old.lim <= #list then scroll.sel, scroll.ini, scroll.lim = old.sel, old.ini, old.lim end
	end
	-- the marked ones, or the one that is chosen
	local function picked()
		local out = {}
		for i=1, #all do if marked[all[i].path] then out[#out+1] = all[i] end end
		if #out == 0 and list[scroll.sel] then out[1] = list[scroll.sel] end
		return out
	end
	local function move()
		local what, options, there = picked(), {}, am_memories(true)
		if #what == 0 then return end
		for i=1, #there do
			local some = false
			for k=1, #what do some = some or what[k].mem != there[i].name end
			if some then options[#options+1] = { text = there[i].name, value = T("RT_AM_FREE",am_text(there[i].free)), mem = there[i].name } end
		end
		if #options == 0 then os.message(T("RT_AM_ONE_MEMORY")) return end
		local pick = ui.choose(#what == 1 and what[1].title or T("HUB_MARKED",#what), options)
		if pick and am_move_many(what,pick.mem) > 0 then ui.back() message_wait() load() build(true) end
	end
	local function options()
		local n = nmarked > 0 and T("HUB_MARKED",nmarked) or list[scroll.sel] and list[scroll.sel].title or ""
		local items = { T("HUB_SEARCH"), T(by_size and "RT_AM_BY_NAME" or "RT_AM_BY_SIZE"), T("RT_AM_MOVE").."  -  "..n, T("RT_AM_MARK_ALL"), T("HUB_UNMARK") }
		local k = popup_menu(T("RT_OPTIONS"), items)
		if k == 1 then
			local text = osk.init(T("HUB_SEARCH"),query)
			if text != nil then query = text build() end
		elseif k == 2 then
			by_size = not by_size
			if by_size then ui.back() message_wait(T("RT_AM_MEASURING")) end
			build()
		elseif k == 3 then move()
		elseif k == 4 then
			marked, nmarked = {}, 0
			for i=1, #list do if not list[i].self then marked[list[i].path] = true nmarked += 1 end end
		elseif k == 5 then marked, nmarked = {}, 0 end
	end
	load()
	build()
	buttons.interval(10,6)
	while true do
		ui.read()
		local mem, free = am_memories(), ""
		for i=1, math.min(#mem,3) do free = free..mem[i].name.." "..am_text(mem[i].free).."   " end
		ui.header(T("RT_AM"), T("RT_AM_FREE",free))
		ui.tabs(58,names,tab)
		-- the memories: how many titles each one has
		local w = math.floor((920-(#mems-1)*8)/#mems)
		for i=1, #mems do
			local x, on = 20+(i-1)*(w+8), i == at
			draw.fillrect(x,88,w,30,on and ui.sel or ui.panel)
			draw.rect(x,88,w,30,on and ui.cyan or ui.line)
			screen.print(x+w/2,94,(mems[i] == "" and T("HUB_CAT_ALL") or mems[i]).."   "..(count[mems[i]] or 0),ui.fit(0.85),on and ui.cyan or ui.dim,0x0,__ACENTER,w-10)
			input.spot(x,84,w,38,function () at = i build() idle = 0 end)
		end
		local y, pending = 126, nil
		for i=scroll.ini, scroll.lim do
			local a = list[i]
			if a then
				draw.fillrect(20,y,920,60,ui.panel)
				ui.row(20,y,920,60,i == scroll.sel)
				if marked[a.path] then draw.fillrect(20,y,8,60,ui.magenta) end
				local cover = cover_of(a,52)
				if cover then cover:blit(36,y+4) end
				screen.print(100,y+9,a.title,1.0,ui.text,0x0,__ALEFT,560)
				screen.print(100,y+34,a.id..(a.version and "   v"..tostring(a.version) or "")..(a.loose and a.kind != "psp" and "   "..T("RT_AM_LOOSE") or ""),0.8,a.loose and a.kind != "psp" and ui.amber or ui.dim,0x0,__ALEFT,500)
				ui.chip(740,y+18,a.mem,0.75,a.mem == "ux0:" and ui.cyan or ui.magenta,90)
				-- sizes are measured one at a time while no button is pressed
				local known = sizes[a.path] != nil and (not a.data or sizes[a.data] != nil)
				if known then
					screen.print(925,y+9,am_text(am_size(a.path)),0.95,ui.cyan,0x0,__ARIGHT)
					if a.data then screen.print(925,y+34,T("RT_AM_DATA_SIZE",am_text(am_size(a.data))),0.8,ui.magenta,0x0,__ARIGHT) end
				else
					screen.print(925,y+9,"...",0.95,ui.dim,0x0,__ARIGHT)
					pending = pending or a
				end
			end
			y += 64
		end
		-- what is on the page, all together: only what has been measured
		local sum, whole, picks = 0, true, 0
		for i=1, #list do
			if sizes[list[i].path] != nil then sum += sizes[list[i].path] else whole = false pending = pending or list[i] end
			if marked[list[i].path] then picks += sizes[list[i].path] or 0 end
		end
		draw.fillrect(20,450,920,50,ui.panel)
		draw.fillrect(20,450,3,50,ui.cyan)
		screen.print(36,465,T("RT_AM_SUM",#list,am_text(sum))..(whole and "" or " ..."),0.9,ui.text,0x0,__ALEFT,560)
		if nmarked > 0 then screen.print(925,465,T("HUB_MARKED",nmarked).."   "..am_text(picks),0.9,ui.magenta,0x0,__ARIGHT,420) end
		ui.scrollbar(126,limit*64,scroll,limit)
		if #list == 0 then screen.print(480,260,T("RT_AM_NOTHING"),1.0,ui.text,0x0,__ACENTER) end
		ui.footer({ {scancel,T("STRING_BACK")}, {saccept,T("RT_OPEN")}, {__SQUARE,T("HUB_MARK")} }, true)
		screen.flip()

		if ui.up() or ui.down() then idle = 0 else idle += 1 end
		if pending and idle > 20 then total(pending) end

		if ui.up() then scroll:up() end
		if ui.down() then scroll:down() end
		if buttons.released.l then tab = (tab-2) % #kinds + 1 build() idle = 0
		elseif buttons.released.r then tab = tab % #kinds + 1 build() idle = 0 end
		if buttons.released.left then at = (at-2) % #mems + 1 build() idle = 0
		elseif buttons.released.right then at = at % #mems + 1 build() idle = 0 end
		if buttons.released.square and list[scroll.sel] and not list[scroll.sel].self then
			local path = list[scroll.sel].path
			marked[path] = not marked[path] and true or nil
			nmarked = nmarked + (marked[path] and 1 or -1)
			scroll:down()
		end
		if buttons.start then options() idle = 0 end
		if ui.cancel() then
			if query != "" then query = "" build() elseif nmarked > 0 then marked, nmarked = {}, 0 else return end
		end
		if buttons.accept and list[scroll.sel] then
			title_page(list[scroll.sel], all)
			load()
			build(true)
			idle = 0
		end
		vol_mp3()
	end
end

------------------------------------------------------------------ the saves of every game, on one page
local function day_of(name) return (name:gsub("^(%d%d%d%d)(%d%d)(%d%d)%-(%d%d)(%d%d)(%d%d)$","%1-%2-%3  %4:%5")) end
local function save_page(a)
	ui.menu(a.title, function ()
		local save, kept, out = save_of(a), save_backups(a), {}
		if files.exists(save) then
			out[1] = { text = T("RT_AM_SAVE_BACKUP"), desc = T("RT_AM_SAVE_DESC"), value = am_text(am_size(save)), funct = function ()
				local ok, dir = am_backup_save(a)
				os.message(ok and T("RT_AM_SAVED_IN",dir) or T("RT_AM_FAILED"))
			end }
		end
		if #kept > 0 and not a.gone then out[#out+1] = { text = T("RT_AM_SAVE_RESTORE"), desc = T("RT_AM_SAVE_DESC"), value = tostring(#kept), funct = function () restore_save(a) end } end
		if #kept > 0 then out[#out+1] = { head = T("RT_TK_COPIES"), icon = ICON.files } end
		for i=1, #kept do
			local k = kept[i]
			out[#out+1] = { text = day_of(k.name), value = am_text(am_size(k.path)), key = T("RT_DELETE"), desc = k.path, funct = function ()
				if os.message(T("RT_AM_DELETE_ASK",k.path,am_text(am_size(k.path))),1) == 1 and not remove_path(k.path) then os.message(T("RT_AM_FAILED")) end
			end }
		end
		return out
	end)
end

function saves_menu()
	ui.back()
	message_wait()
	local all, list, have = am_list(), {}, {}
	for i=1, #all do
		local a = all[i]
		have[a.id] = true
		if a.kind == "game" and (files.exists(save_of(a)) or #save_backups(a) > 0) then list[#list+1] = a end
	end
	table.sort(list, function (a,b) return a.title:lower()..a.id < b.title:lower()..b.id end)
	-- copies of games that are not here any more
	local old, gone = files.exists(DATA.."saves/") and files.listdirs(DATA.."saves/") or {}, {}
	for i=1, #old do if old[i].name != ".pending" and not have[old[i].name] then gone[#gone+1] = { id = old[i].name, title = old[i].name, gone = true, path = "", kind = "game" } end end
	local function row(a)
		local kept = save_backups(a)
		return { text = a.title, value = #kept > 0 and day_of(kept[1].name):sub(1,10) or T("RT_TK_NEVER"), tint = #kept == 0 and ui.amber or nil, desc = T("RT_TK_SAVES_ROW",#kept), funct = function () save_page(a) end }
	end
	ui.menu(T("RT_TK_SAVES"), function ()
		local out = {}
		if #list > 0 then
			out[1] = { head = T("RT_S_HERE"), icon = ICON.controls }
			out[2] = { text = T("RT_TK_ALL"), desc = T("RT_TK_ALL_D"), value = tostring(#list), tint = ui.cyan, funct = function ()
				local need = 0
				for i=1, #list do need += am_size(save_of(list[i])) end
				if (free_space("ux0:") or 0) < need+16*1024*1024 then os.message(T("RT_AM_NO_SPACE","ux0:")) return end
				if os.message(T("RT_TK_ALL_ASK",#list,am_text(need)),1) != 1 then return end
				local done, bad = 0, ""
				for i=1, #list do
					if files.exists(save_of(list[i])) then
						if am_backup_save(list[i]) then done += 1 else bad = bad.."\n"..list[i].title end
					end
				end
				os.message(T("RT_SD_DONE",done,#list)..(bad != "" and "\n\n"..T("RT_AM_FAILED")..bad or ""))
			end }
			for i=1, #list do out[#out+1] = row(list[i]) end
		end
		if #gone > 0 then
			out[#out+1] = { head = T("RT_TK_GONE"), icon = ICON.recovery }
			for i=1, #gone do if files.exists(DATA.."saves/"..gone[i].id) then out[#out+1] = row(gone[i]) end end
		end
		if #out == 0 then out[1] = { text = T("RT_AM_NOTHING"), tint = ui.dim } end
		return out
	end)
end

------------------------------------------------------------------ cleaning
function cleaner()
	ui.back()
	message_wait()
	local names, tab = { T("RT_CL_LEFT"), T("RT_CL_DATA") }, 1
	local installed, list, scroll, marked = {}, {}, nil, {}
	local limit, idle = 8, 0
	local function build(keep)
		local old = keep and scroll or nil
		installed, marked = am_list(), {}
		if tab == 1 then list = am_leftovers(installed) else list = am_datafolders(installed) end
		local function rank(x)
			local o = x.owner
			if not o then return 2 end
			if o.gone or (o.plugin and not o.active) then return 1 end
			return 3
		end
		for i=1, #list do list[i].rank = tab == 1 and (list[i].save and 2 or 1) or rank(list[i]) end
		table.sort(list, function (a,b)
			if a.rank != b.rank then return a.rank < b.rank end
			if a.name:lower() != b.name:lower() then return a.name:lower() < b.name:lower() end
			return a.path < b.path
		end)
		scroll = newScroll(list,limit)
		if old and old.lim <= #list then scroll.sel, scroll.ini, scroll.lim = old.sel, old.ini, old.lim end
	end
	local function describe(x)
		if tab == 1 then return x.text, x.save and ui.amber or ui.magenta end
		local o = x.owner
		if not o then return T("RT_CL_UNKNOWN"), ui.amber end
		if o.gone then return T("RT_CL_GONE",o.gone), ui.magenta end
		if o.plugin then return T(o.active and "RT_CL_PLUGIN" or "RT_CL_PLUGIN_OFF",o.plugin), o.active and ui.cyan or ui.magenta end
		return o.app.title, ui.cyan
	end
	build()
	buttons.interval(10,6)
	while true do
		ui.read()
		local count, bytes = 0, 0
		for path in pairs(marked) do count += 1 bytes += am_size(path) end
		ui.header(T("RT_CLEAN"), count > 0 and T("RT_CL_MARKED",count,am_text(bytes)) or tostring(#list))
		ui.tabs(58,names,tab)
		local y, pending = 92, nil
		for i=scroll.ini, scroll.lim do
			local x = list[i]
			if x then
				ui.row(20,y,920,44,i == scroll.sel)
				if marked[x.path] then draw.fillrect(38,y+16,12,12,ui.magenta) else draw.rect(38,y+16,12,12,ui.dim) end
				screen.print(64,y+4,x.name,1.0,ui.text,0x0,__ALEFT,420)
				screen.print(64,y+25,x.path,0.8,ui.dim,0x0,__ALEFT,420)
				local text, tint = describe(x)
				screen.print(800,y+13,text,0.85,tint,0x0,__ARIGHT,300)
				if sizes[x.path] != nil then screen.print(925,y+13,am_text(am_size(x.path)),0.85,ui.text,0x0,__ARIGHT)
				else screen.print(925,y+13,"...",0.85,ui.dim,0x0,__ARIGHT) pending = pending or x end
			end
			y += 46
		end
		ui.scrollbar(92,limit*46,scroll,limit)
		local x = list[scroll.sel]
		if not x then screen.print(480,250,T("RT_CL_NOTHING"),1.0,ui.text,0x0,__ACENTER) end
		if tab == 1 then ui.desc(468,T(x and x.save and "RT_CL_SAVE_DESC" or "RT_CL_LEFT_DESC"),x and x.save and ui.amber or nil) else ui.desc(468,T("RT_CL_DATA_DESC")) end
		ui.footer({ {scancel,T("STRING_BACK")}, {saccept,T("RT_DELETE")}, {__SQUARE,T("HUB_MARK")} }, tab == 2 and T("RT_CL_LINK") or nil)
		screen.flip()

		if ui.up() or ui.down() then idle = 0 else idle += 1 end
		if pending and idle > 15 then am_size(pending.path) end
		if ui.up() then scroll:up() end
		if ui.down() then scroll:down() end
		if buttons.released.l or buttons.released.r or buttons.released.left or buttons.released.right then tab = 3-tab build() idle = 0 end
		if ui.cancel() then return end
		if x and buttons.released.square then marked[x.path] = not marked[x.path] and true or nil scroll:down() end
		if x and tab == 2 and buttons.start then
			local options = { { text = T("RT_CL_NOBODY"), id = "" } }
			local sorted = {}
			for i=1, #installed do sorted[i] = installed[i] end
			table.sort(sorted, function (a,b) return a.title:lower()..a.id < b.title:lower()..b.id end)
			for i=1, #sorted do options[#options+1] = { text = sorted[i].title, value = sorted[i].id, id = sorted[i].id } end
			local pick = ui.choose(x.name, options)
			if pick then
				links[x.name:lower()] = pick.id != "" and pick.id or nil
				write_links()
				build(true)
			end
		end
		if x and buttons.accept then
			local paths, used = {}, false
			for i=1, #list do
				if marked[list[i].path] or (count == 0 and i == scroll.sel) then
					paths[#paths+1] = list[i].path
					if tab == 2 and list[i].rank == 3 then used = true end
				end
			end
			local size, text = 0, ""
			for i=1, #paths do
				size += am_size(paths[i])
				if i <= 6 then text = text..paths[i].."\n" elseif i == 7 then text = text.."...\n" end
			end
			if (not used or os.message(T("RT_CL_USED"),1) == 1) and os.message(T("RT_AM_DELETE_ASK",text,am_text(size)),1) == 1 then
				local failed = 0
				for i=1, #paths do if not remove_path(paths[i]) then failed += 1 end end
				os.message(failed == 0 and T("RT_CL_FREED",am_text(size)) or T("RT_AM_FAILED"))
				build(true)
			end
		end
		vol_mp3()
	end
end
