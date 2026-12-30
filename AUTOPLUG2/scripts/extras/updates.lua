--[[
	AutoPlugin Rt - one look for everything that can be updated: this app, the lists of plugins, the plugins and the
	apps that are installed. From the home page (Square) and from the quick panel.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

-- { self, new, mine, apps, failed }: the new version of this app, plugins that the lists did not have, installed ones
-- with something newer, installed apps, and how many places did not answer
function updates_look()
	local out = { new = {}, mine = {}, apps = {}, failed = 0 }
	local function step(n, what) ui.back() ui.wait(T("RT_UP_LOOK"),what,n/4) end
	step(0,"AutoPlugin Rt:3")
	if release_ask(APP_REPO.."/"..APP_PROJECT,"releases?per_page=8","self.json") then out.self = self_newest(release_read(UPDATES.."self.json"))
	else out.failed += 1 end
	local before = onNetGetFile
	onNetGetFile = nil
	local lists = { { "plugins.lua", plugins }, { "psp.lua", psp_catalog } }
	for l=1, 2 do
		step(l,T(l == 1 and "RT_H_PLUGINS" or "RT_PSP"))
		if catalog_download(lists[l][1]) then
			local all = catalog_changes(lists[l][2],Online_Plugins)
			for i=1, #all do
				local obj = all[i].obj
				if all[i].new then out.new[#out.new+1] = obj
				elseif l == 1 and not obj.REMOVE and plugin_look(obj) != "off" then out.mine[#out.mine+1] = obj end
			end
			out.lists = (out.lists or 0) + #all
		else out.failed += 1 end
	end
	onNetGetFile = before
	-- those of the list that is here already
	for i=1, #plugins do
		local stale = plugin_stale(plugins[i])
		local there = false
		for j=1, #out.mine do if out.mine[j].KEY == plugins[i].KEY then there = true end end
		if stale and not there then out.mine[#out.mine+1] = plugins[i] out.here = (out.here or 0) + 1 end
	end
	step(3,T("RT_H_APPS"))
	out.apps, out.unknown = apps_newer(true)
	return out
end

function updates_page()
	if not wlan.isconnected() then os.message(T("UPDATE_WIFI_IS_ON")) return end
	local found = updates_look()
	ui.menu(T("RT_UA"), function ()
		local out = {}
		local function add(it) out[#out+1] = it end
		if found.self then
			add{ head = "AutoPlugin Rt:3", icon = ICON.news }
			add{ text = "AutoPlugin Rt:3 "..found.self.tag, desc = T("RT_UA_SELF"), value = APP_RELEASE, icon = ICON.install, funct = function () self_update(found.self) end }
		end
		if (found.lists or 0) > 0 or #found.mine > 0 then
			add{ head = T("RT_H_PLUGINS"), icon = ICON.vita }
			if (found.lists or 0) > 0 then add{ text = T("RT_UA_LIST",#found.new), desc = T("RT_UA_LIST_D"), icon = ICON.refresh, funct = function () psvita_plugins_online() found = updates_look() end } end
			for i=1, #found.mine do
				local obj = found.mine[i]
				add{ text = plugin_title(obj), sub = plugin_brief(obj.desc), desc = T("RT_UA_PLUGIN"), value = obj.v, icon = ICON.box, funct = function ()
					-- one that is newer only in the list online comes with the list
					local now
					for p=1, #plugins do if plugins[p].KEY == obj.KEY and plugins[p].version == obj.version then now = plugins[p] end end
					if not now then psvita_plugins_online() found = updates_look() return end
					if not ui.sure(LANGUAGE["UPDATE_PLUGIN"].." "..plugin_title(now)) then return end
					asset_forget(now)
					if plugin_renew(now) then
						change = true
						tai.sync()
						table.remove(found.mine,i)
						ui.say(plugin_title(now).."  "..(now.v or ""))
					else os.message(T("HUB_BATCH_SKIPPED").."\n"..plugin_title(now)) end
				end }
			end
		end
		if #found.apps > 0 then
			add{ head = T("RT_H_APPS"), icon = ICON.tiles }
			if #found.apps > 1 then add{ text = T("RT_UA_ALL",#found.apps), icon = ICON.install, tint = ui.cyan, funct = function () if ui.sure(T("RT_UA_ALL",#found.apps)) then apps_update(found.apps) found.apps = apps_newer(false) end end } end
			for i=1, #found.apps do
				local it = found.apps[i]
				add{ text = it.app.name, desc = T(it.app.desc), value = tostring(app_followed(it.app)).."  >  "..it.new.tag, icon = ICON.tiles, funct = function () if ui.sure(it.app.name.." "..it.new.tag) then apps_update({ it }) found.apps = apps_newer(false) end end }
			end
		end
		if #out == 0 then add{ text = T(found.failed == 0 and "RT_UP_NONE" or "RT_UP_NET"), icon = found.failed == 0 and ICON.check or ICON.warning, tint = found.failed == 0 and ui.green or ui.amber }
		elseif found.failed > 0 then add{ text = T("RT_UA_FAILED",found.failed), icon = ICON.warning, tint = ui.amber } end
		return out
	end)
end
