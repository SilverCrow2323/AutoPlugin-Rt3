--[[
	AutoPlugin Rt - one look for everything that can be updated: this app, the lists of plugins, the plugins and the
	apps that are installed. From the home page (Square) and from the quick panel.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

-- { self, mine, apps, failed }: the new version of this app, installed plugins
-- with something newer, installed apps, and how many places did not answer
function updates_look()
	local out = { mine = {}, apps = {}, failed = 0 }
	local function step(n, what) ui.back() ui.wait(T("RT_UP_LOOK"),what,n/4) end
	step(0,"AutoPlugin Rt:3")
	if release_ask(APP_REPO.."/"..APP_PROJECT,"releases?per_page=8","self.json") then out.self = self_newest(release_read(UPDATES.."self.json"))
	else out.failed += 1 end
	step(1,T("RT_H_PLUGINS"))
	-- what is new in the lists is there from now on: the newsletter says it
	if not lists_refresh() then out.failed += 1 end
	for i=1, #plugins do
		if plugin_stale(plugins[i]) then out.mine[#out.mine+1] = plugins[i] end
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
		if #found.mine > 0 then
			add{ head = T("RT_H_PLUGINS"), icon = ICON.vita }
			for i=1, #found.mine do
				local obj = found.mine[i]
				add{ text = plugin_title(obj), sub = plugin_brief(obj.desc), desc = T("RT_UA_PLUGIN"), value = obj.v, icon = ICON.box, funct = function ()
					local now = obj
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
