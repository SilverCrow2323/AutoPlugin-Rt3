--[[
	AutoPlugin Rt - what BootMenu (CreepNT) needs besides itself.
	It reads ux0:linux/payload.bin; that one, started from here, takes the kernel and the device tree from Sony's
	memory card. All of them come inside the LinuxOnVita app (devwithzachary).
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

local APP = "LNXONVITA"
local BMP_SIZE = 1566774	-- 960x544 at 24 bits: BootMenu ignores any other

-- Where Sony's card is mounted now, or nil when it cannot be seen
local function sony_card()
	local s = sd_look()
	if not s.by then return "ux0:" end
	for i=1, #s.mem do if s.mem[i].dev == "MCD" then return s.mem[i].name..":" end end
	return nil
end

local function tree()
	local model = tostring(hw.model()):lower()
	if model:find("tv",1,true) then return "pstv.dtb" elseif model:find("slim",1,true) then return "vita2000.dtb" end
	return "vita1000.dtb"
end

-- { text, ok, from, to, name, icon }
function bootmenu_parts()
	local card = sony_card()
	local there = card or "uma0:"
	local list = {
		{ text = "LinuxOnVita", ok = game.exists(APP), icon = "imgs/apps/"..APP..".png" },
		{ from = "payload.bin", to = "ux0:linux/", name = "payload.bin" },
		{ from = "zImage", to = there.."linux/", name = "zImage", sony = true },
		{ from = tree(), to = there.."linux/", name = "vita.dtb", sony = true },
		{ from = tree(), to = there.."linux/", name = tree(), sony = true },
	}
	for i=2, #list do
		local p = list[i]
		p.text = p.to..p.name
		p.ok = file_size(p.to..p.name) > 0 and (card != nil or not p.sony)
	end
	list[#list+1] = { text = "ur0:tai/BootMenu.bmp", ok = file_size("ur0:tai/BootMenu.bmp") == BMP_SIZE, look = true }
	return list, card
end

local function missing(list)
	local out = {}
	-- the picture comes with the plugin, and the app is only where the files are taken from
	for i=2, #list do if not list[i].ok and not list[i].look then out[#out+1] = list[i].text end end
	return out
end

-- Before the plugin goes in config.txt. False when it would only stop on an error at every start
function bootmenu_prepare()
	if not files.exists(BOOT_CONFIG) then os.message(T("RT_BM_ENSO")) return false end
	local list, card = bootmenu_parts()
	if not card then os.message(T("RT_BM_NO_CARD")) return false end
	if os.message(T("RT_BM_WARN"),1) != 1 then return false end
	local need = missing(list)
	if #need == 0 then return true end
	if os.message(T("RT_BM_ASK",table.concat(need,"\n")),1) != 1 then return false end
	if not game.exists(APP) then
		for i=1, #apps do if apps[i].id == APP then app_get(apps[i]) end end
		if not game.exists(APP) then return false end
	end
	local data = nil
	for _, mem in ipairs({ "ux0:", "ur0:", "uma0:", "imc0:", "xmc0:" }) do
		if not data and files.exists(mem.."app/"..APP.."/data/payload.bin") then data = mem.."app/"..APP.."/data/" end
	end
	for i=2, #list do
		local p = list[i]
		if data and p.from and not p.ok then
			ui.back()
			ui.wait(p.text,nil,i/#list)
			local size = file_size(data..p.from)
			files.mkdir(p.to)
			-- under its own name first: vita.dtb is one of the trees with another name
			if size > 0 and (p.from == p.name or not files.exists(p.to..p.from)) then files.copy(data..p.from, p.to) end
			if p.from != p.name and file_size(p.to..p.from) == size and size > 0 then files.rename(p.to..p.from, p.name) end
			if file_size(p.to..p.name) != size then files.delete(p.to..p.name) end
		end
	end
	need = missing(bootmenu_parts())
	if #need > 0 then os.message(T("RT_BM_FAILED",table.concat(need,"\n"))) return false end
	return true
end
