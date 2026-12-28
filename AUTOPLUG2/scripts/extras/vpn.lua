--[[
	AutoPlugin Rt - VPN: chooses the profile that Vita Turbo VPN loads at start, without its own app.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

local STORES = { "ux0:", "uma0:", "imc0:", "ur0:" }
local PROFILES = "data/vita-turbo-vpn/profiles/"
local DATA = "ur0:data/vpnturbo/"
local LAST = DATA.."last_profile"

-- What the plugin needs to connect. Keys are looked for, never kept or shown
function vpn_check(path)
	local text = files.size(path) <= 8192 and files.read(path)
	if type(text) != "string" then return nil, "RT_VPN_BAD_FILE" end
	local part, seen, endpoint, peers = "", {}, nil, 0
	for line in (text:gsub("\r","\n").."\n"):gmatch("(.-)\n") do
		local head = line:match("^%s*%[(%w+)%]")
		if head then part = head:lower() if part == "peer" then peers = peers + 1 end
		else
			local key, value = line:match("^%s*(%w+)%s*=%s*(.-)%s*$")
			if key and value != "" then
				seen[part.."."..key:lower()] = true
				if part == "peer" and key:lower() == "endpoint" then endpoint = value end
			end
		end
	end
	if peers > 1 then return nil, "RT_VPN_BAD_PEER" end
	if not (seen["interface.privatekey"] and seen["interface.address"] and seen["peer.publickey"] and endpoint) then return nil, "RT_VPN_BAD_FILE" end
	if endpoint:sub(1,1) == "[" then return nil, "RT_VPN_BAD_V6" end
	return endpoint
end

function vpn_profiles()
	local out = {}
	local function scan(dir, deep)
		local l = files.exists(dir) and files.list(dir) or {}
		for i=1, #l do
			local name = l[i].name
			if l[i].directory then if deep then scan(dir..name.."/") end
			elseif name:lower():match("%.conf$") and name:sub(1,1) != "." and #(dir..name) < 250 then
				local where, why = vpn_check(dir..name)
				out[#out+1] = { path = dir..name, name = name:sub(1,-6), where = where, why = why }
			end
		end
	end
	for i=1, #STORES do scan(STORES[i]..PROFILES, true) end
	table.sort(out, function (a,b) return a.name:lower() < b.name:lower() end)
	return out
end
function vpn_last() return ((files.read(LAST) or ""):match("^[^\r\n]*") or ""):gsub("%s+$","") end
function vpn_choose(path)
	files.mkdir(DATA)
	files.write(LAST, path.."\n")
	return vpn_last() == path
end

local function record() for i=1, #plugins do if plugins[i].KEY == "INSTALLP_DESC_VPNTURBO" then return plugins[i] end end end

function vpn_menu()
	files.mkdir("ux0:"..PROFILES)
	ui.menu("VPN", function ()
		local obj, last = record(), vpn_last()
		local items = {
			{ text = "Vita Turbo VPN", value = T(plugin_state(obj) == "off" and "HUB_STATE_OFF" or "HUB_STATE_ON"), desc = T("INSTALLP_DESC_VPNTURBO"), funct = function () plugin_info(obj) end },
			{ text = T("RT_VPN_HOW"), desc = T("RT_VPN_HOW_DESC"), funct = function () os.message(T("RT_VPN_HOW_TEXT")) end },
			{ head = T("RT_VPN_PROFILES"), icon = ICON.file },
		}
		local list = vpn_profiles()
		for i=1, #list do
			local p = list[i]
			items[#items+1] = { text = p.name, value = p.path == last and T("RT_VPN_CHOSEN") or p.where and p.where:match("^(.-):?%d*$"), desc = p.why and T(p.why) or p.path, tint = p.why and ui.amber or p.path == last and ui.cyan or nil, funct = function ()
				if p.why then os.message(T(p.why)) return end
				if p.path == last then return end
				if not vpn_choose(p.path) then os.message(T("RT_WRITE_FAILED",LAST)) return end
				os.message(T("RT_VPN_DONE",p.name))
			end }
		end
		-- the page where Proton makes a WireGuard profile, also with its free account
		if #list == 0 then items[#items+1] = { text = T("RT_VPN_NONE"), value = "QR", desc = T("RT_VPN_NONE_DESC"), funct = function (_, from)
			credits_card({ name = T("RT_VPN_GET"), role = "Proton VPN Free  -  WireGuard", text = T("RT_VPN_GET_TEXT"), link = "https://protonvpn.com/support/wireguard-configurations" }, from)
		end } end
		items[#items+1] = { head = T("RT_S_OPTIONS"), icon = ICON.options }
		items[#items+1] = { text = T("RT_VPN_FREE"), desc = T("RT_VPN_FREE_DESC"), funct = function ()
			if os.message(T("RT_VPN_FREE_DESC"),1) != 1 then return end
			files.mkdir(DATA)
			files.write(DATA.."lockdown_off","1")
			os.message(T(files.exists(DATA.."lockdown_off") and "RT_AM_DONE" or "RT_AM_FAILED"))
		end }
		return items
	end)
end
