--[[

    Licensed by Creative Commons Attribution-ShareAlike 4.0
   http://creativecommons.org/licenses/by-sa/4.0/
   
   Designed By RG & Gdljjrod.
   
]]

-- Counts what is new or newer in the online catalogue
dofile("git/shared.lua")
dofile("scripts/psvita/catalog.lua")

PLUGINS_PORT = channel.new("PLUGINS_PORT")
cont_global = PLUGINS_PORT:pop()
cont_plugins = 0

if wlan.isconnected() then
	LANGUAGE = {}
	if catalog_download("plugins.lua") then
		dofile("plugins/plugins.lua")
		cont_plugins = #catalog_changes(plugins, Online_Plugins)
	end
	if catalog_download("psp.lua") then
		dofile("plugins/psp.lua")
		cont_plugins += #catalog_changes(psp_catalog, Online_Plugins)
	end
end
cont_global:set(cont_plugins)
cont_global:lost()
