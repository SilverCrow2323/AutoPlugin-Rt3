--[[
	AutoPlugin Rt - puts a new version, already unpacked and checked, in place of this one.
	It works from a copy in the data folder and needs nothing else of the app: if the console goes off
	half way, script.lua starts it again and it goes on from where it was.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

local DATA = "ux0:data/AUTOPLUGRT/updates/"
local NEW = DATA.."new/"

local function read_all(path)
	local fp = io.open(path, "r")
	if not fp then return nil end
	local text = fp:read("*a")
	fp:close()
	return text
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

-- nil when there is nothing to do, true when all is in place, false when something could not be written
function update_apply()
	if not files.exists(DATA.."ready.txt") then return nil end
	local id, app = os.titleid(), nil
	for _, mem in ipairs({ "ux0:", "ur0:", "uma0:", "imc0:", "xmc0:" }) do
		if not app and files.exists(mem.."app/"..id.."/script.lua") then app = mem.."app/"..id.."/" end
	end
	local text = read_all(NEW.."git/files.txt") or read_all(DATA.."files.txt")
	if not app or not text then return false end
	buttons.homepopup(0)

	-- the page that starts everything goes last, the program itself only when it is another one
	local list, last = {}, {}
	for size, name in text:gmatch("(%d+) ([^\r\n]+)") do
		local f = { name = name, size = tonumber(size) }
		if name == "script.lua" or name == "eboot.bin" or name == "git/files.txt" then last[#last+1] = f else list[#list+1] = f end
	end
	for i=1, #last do list[#list+1] = last[i] end
	local bad, before = 0, -1
	for i=1, #list do
		local f = list[i]
		local now = math.floor(i*50/#list)
		if now != before then before = now show(i,#list) end
		if files.exists(NEW..f.name) then
			local dir = f.name:match("^(.*/)") or ""
			if f.name == "eboot.bin" and size_of(app..f.name) == f.size then files.delete(NEW..f.name)
			else
				files.mkdir(app..dir)
				files.delete(app..f.name)
				files.move(NEW..f.name, app..dir)
			end
		end
		if size_of(app..f.name) != f.size then bad += 1 end
	end
	buttons.homepopup(1)
	if bad > 0 then return false end

	-- plugin files downloaded one by one by the standard edition: the ones that changed are asked for again
	FILES = nil
	dofile(app.."plugins/files.lua")
	for rel, size in pairs(FILES or {}) do
		local n = size_of(app.."resources/"..rel)
		if n >= 0 and n != size then files.delete(app.."resources/"..rel) end
	end
	files.delete(DATA.."ready.txt")
	files.delete(NEW)
	return true
end
