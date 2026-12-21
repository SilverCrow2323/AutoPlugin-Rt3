dofile("git/shared.lua")

UPDATE_PORT = channel.new("UPDATE_PORT")
yes_update = UPDATE_PORT:pop()
-- The upstream ONElua updater publishes a different app binary. Keep it disabled
-- for this fork to prevent an update prompt from replacing Rt-AutoPlugin2.
if APP_REPO == "ONElua" and APP_PROJECT == "AutoPlugin2" then
	__VERSION = 0
	local info = http.get("http://devdavisnunez.x10.mx/wikihb/api/v1/auto_update.php?id=152&v="..APP_VERSION)
	if info then
		info /= "|"
		local version = info[1]
		if version and tonumber(version) then
			version = tonumber(version)
			if version > APP_VERSION then
				__VERSION = 1
				UPDATE_PORT:push({version, tostring(info[2] or "")})
			end
			if version == APP_VERSION then
				__VERSION = 2
			elseif version >= 33554432 then
				__VERSION = 3
			end
		end
	end
else
	-- Value 3 keeps the in-app plugin-catalog update entry available.
	__VERSION = 3
end
yes_update:set(__VERSION)
yes_update:lost()