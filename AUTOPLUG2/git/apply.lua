--[[
	AutoPlugin Rt - puts a new version, already unpacked and checked, in place of this one, and puts the old one back.
	It works from a copy in the data folder and needs nothing else of the app: if the console goes off
	half way, script.lua starts it again and it goes on from where it was.
	Licensed by Creative Commons Attribution-ShareAlike 4.0

	updates/new/        the new files          updates/old/       the ones they took the place of
	updates/ready.txt   there is one to put in place
	updates/undo.txt    "M name" changed, "N name" was not there before
	updates/trial.txt   the new version has not reached its home page yet: how many times it started
]]

local DATA = "ux0:data/AUTOPLUGRT/updates/"
local NEW, OLD = DATA.."new/", DATA.."old/"

local function read_all(path)
	local fp = io.open(path, "r")
	if not fp then return nil end
	local text = fp:read("*a")
	fp:close()
	return text
end
local function write_all(path, text)
	local fp = io.open(path, "w")
	if not fp then return false end
	fp:write(text)
	fp:close()
	return true
end
local function size_of(path)
	local fp = io.open(path, "rb")
	if not fp then return -1 end
	local n = fp:seek("end")
	fp:close()
	return n or -1
end
local function show(done, total)
	if ui and ui.wait then
		ui.back()
		ui.wait(UPDATE_TEXT or "AutoPlugin Rt", nil, done/total)
	else
		draw.fillrect(0,0,960,544,color.new(6,10,20))
		screen.print(480,230,"AutoPlugin Rt",1.2,color.white,0x0,__ACENTER)
		draw.fillrect(240,280,480,8,color.new(40,50,70))
		draw.fillrect(240,280,480*done/total,8,color.new(0,255,204))
		screen.flip()
	end
end
local function app_folder()
	-- an emulator can answer nothing
	local id = os.titleid()
	if not id or id == "" then id = "RTAP00001" end
	for _, mem in ipairs({ "ux0:", "ur0:", "uma0:", "imc0:", "xmc0:" }) do
		if files.exists(mem.."app/"..id.."/eboot.bin") then return mem.."app/"..id.."/" end
	end
	return nil
end
-- "size crc name" -> { { name, size, line } }
local function listing(text)
	local list, by = {}, {}
	for size, crc, name in (text or ""):gmatch("(%d+) (%x+) ([^\r\n]+)") do
		local f = { name = name, size = tonumber(size), crc = crc }
		list[#list+1] = f
		by[name] = f
	end
	return list, by
end
local function folder(name) return name:match("^(.*/)") or "" end
local function last_ones(name) return name == "script.lua" or name == "eboot.bin" or name == "git/files.txt" end

-- What has to change for the app to be as in the list: { { name, size, crc, here } }, here = -1 when it is not there.
-- also: how many files the list has. nothing is written
function update_need(text)
	local app = app_folder()
	if not app then return nil end
	local all, need = listing(text), {}
	local _, had = listing(read_all(app.."git/files.txt"))
	for i=1, #all do
		local f, was = all[i], had[all[i].name]
		local here = size_of(app..f.name)
		if not (was and was.size == f.size and was.crc == f.crc and here == f.size) then need[#need+1] = { name = f.name, size = f.size, crc = f.crc, here = here } end
	end
	return need, #all, app
end

-- nil when there is nothing to do, true when all is in place, false when something could not be written
function update_apply()
	if not files.exists(DATA.."ready.txt") then return nil end
	local app, text = app_folder(), read_all(DATA.."files.txt")
	if not app or not text then return false end
	buttons.homepopup(0)
	local all = listing(text)

	-- what changes, written down before touching anything. After a stop the list is already there
	if not files.exists(DATA.."undo.txt") then
		local need, plan = update_need(text), ""
		files.delete(OLD)
		for i=1, #need do plan = plan..(need[i].here >= 0 and "M " or "N ")..need[i].name.."\n" end
		plan = plan..(files.exists(app.."git/files.txt") and "M" or "N").." git/files.txt\n"
		if not write_all(DATA.."undo.tmp",plan) or read_all(DATA.."undo.tmp") != plan then buttons.homepopup(1) return false end
		files.rename(DATA.."undo.tmp","undo.txt")
	end

	-- the page that starts everything goes last
	local todo, last = {}, {}
	for kind, name in read_all(DATA.."undo.txt"):gmatch("([MN]) ([^\r\n]+)") do
		local t = last_ones(name) and last or todo
		t[#t+1] = { kind = kind, name = name }
	end
	for i=1, #last do todo[#todo+1] = last[i] end
	local before = -1
	for i=1, #todo do
		local t = todo[i]
		local now = math.floor(i*50/#todo)
		if now != before then before = now show(i,#todo) end
		if files.exists(NEW..t.name) then
			local dir = folder(t.name)
			-- the old one is kept, once
			if t.kind == "M" and not files.exists(OLD..t.name) and files.exists(app..t.name) then
				files.mkdir(OLD..dir)
				files.move(app..t.name, OLD..dir)
			end
			files.mkdir(app..dir)
			files.delete(app..t.name)
			files.move(NEW..t.name, app..dir)
		end
	end
	buttons.homepopup(1)
	for i=1, #all do if size_of(app..all[i].name) != all[i].size then return false end end

	-- plugin files downloaded one by one by the standard edition: the ones that changed are asked for again
	FILES = nil
	dofile(app.."plugins/files.lua")
	for rel, size in pairs(FILES or {}) do
		local n = size_of(app.."resources/"..rel)
		if n >= 0 and n != size then files.delete(app.."resources/"..rel) end
	end
	write_all(DATA.."trial.txt","0")
	files.delete(DATA.."ready.txt")
	files.delete(NEW)
	return true
end

function update_can_undo() return files.exists(DATA.."undo.txt") and files.exists(OLD.."git/shared.lua") end

-- The version that was there before. true when it is back
function update_undo()
	local app, plan = app_folder(), read_all(DATA.."undo.txt")
	if not app or not plan then return false end
	buttons.homepopup(0)
	files.delete(DATA.."ready.txt")
	-- from here a stop goes on with the way back
	write_all(DATA.."undoing.txt","1")
	local todo, last = {}, {}
	for kind, name in plan:gmatch("([MN]) ([^\r\n]+)") do
		local t = last_ones(name) and last or todo
		t[#t+1] = { kind = kind, name = name }
	end
	for i=1, #last do todo[#todo+1] = last[i] end
	local before = -1
	for i=1, #todo do
		local t = todo[i]
		local now = math.floor(i*50/#todo)
		if now != before then before = now show(i,#todo) end
		if t.kind == "N" then files.delete(app..t.name)
		elseif files.exists(OLD..t.name) then
			files.delete(app..t.name)
			files.move(OLD..t.name, app..folder(t.name))
		end
	end
	buttons.homepopup(1)
	files.delete(NEW)
	files.delete(OLD)
	files.delete(DATA.."trial.txt")
	files.delete(DATA.."undo.txt")
	files.delete(DATA.."undoing.txt")
	return true
end

-- At start, before anything else. True when the app has to start again
function update_resume()
	if files.exists(DATA.."undoing.txt") then return update_undo() end
	if files.exists(DATA.."ready.txt") then
		if update_apply() then return true end
		return update_undo()
	end
	local tries = files.exists(DATA.."trial.txt") and tonumber(read_all(DATA.."trial.txt") or "") or nil
	if tries then
		-- twice without getting to the home page: this version does not work here
		if tries >= 2 then
			local tag = read_all(DATA.."tag.txt")
			if tag then write_all(DATA.."bad.txt",tag) end
			return update_undo()
		end
		write_all(DATA.."trial.txt",tostring(tries+1))
	end
	return false
end

-- The home page is there: this version works
function update_works() if files.exists(DATA.."trial.txt") then files.delete(DATA.."trial.txt") end end
