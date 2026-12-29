--[[
	AutoPlugin Rt - Settings Deploy: the apps and the plugins ticked in its two pages of Sony's Settings. The plugin only
	writes their names, one for each line ("app VITASHELL", "plugin INSTALLP_DESC_KUBRIDGE"), and opens this app: here is
	what can download them, check them and write config.txt.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

local WANT = "ur0:data/settingsdeploy/want.txt"

function deploy_start()
	local fp = io.open(WANT,"r")
	if not fp then return end
	local text = fp:read("*a") or ""
	fp:close()
	files.delete(WANT)	-- asked for once
	local list, names, asked, online = {}, {}, 0, false
	for kind, id in text:gmatch("(%a+) ([%w_]+)") do
		local from, found = kind == "app" and apps or kind == "plugin" and plugins or {}, nil
		for i=1, #from do if not found and (kind == "app" and from[i].id or from[i].KEY) == id then found = from[i] end end
		if found then
			asked = asked + 1
			local there
			if kind == "app" then there = game.exists(id) else there = plugin_file_active(found.path) end
			if not there then
				list[#list+1] = { kind = kind, obj = found }
				online = online or kind == "app"	-- the plugins may be here already
				names[#names+1] = kind == "app" and found.name or plugin_title(found)
			end
		end
	end
	if asked == 0 then return end
	if #list == 0 then os.message("Settings Deploy\n\n"..T("RT_SD_THERE")) return end
	if online and not wlan.isconnected() then os.message("Settings Deploy\n\n"..T("RT_LA_NO_NET")) return end
	if os.message(T("RT_SD_ASK",table.concat(names,"\n")),1) != 1 then return end
	local done = 0
	for i=1, #list do
		local a = list[i]
		if a.kind == "app" then
			app_get(a.obj)
			if game.exists(a.obj.id) then done = done + 1 end
		elseif plugins_installation(a.obj, { quiet = true, app = false }) then done = done + 1 end
	end
	if change then tai.sync() end
	os.message("Settings Deploy\n\n"..T("RT_SD_DONE",done,#list))
end
