--[[
	AutoPlugin2 - the order of the catalogue. What comes from the net is in scripts/feed.lua.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]
function plugins_sort()
	table.sort(plugins, function (a,b) return string.lower(a.name)<string.lower(b.name) end)
end
