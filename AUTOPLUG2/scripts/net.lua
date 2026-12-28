--[[
	AutoPlugin Rt - the network, one download at a time.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
	The app and the thread that works behind it both download. Two downloads together, or closing the app in the middle
	of one, could leave the console still: whoever comes second waits, and the thread stops when the app is closing.
	mine and other: counters that both see. 0 nobody, 1 busy, 2 (only the app's) closing
]]

function net_guard(mine, other, behind)
	local real = http.download
	if not real or not mine or not other then return end
	http.download = function (...)
		-- the app does not wait for ever: a download that hangs behind must not stop it
		local left = behind and 1200 or 160
		while (tonumber(other:get()) or 0) > 0 and left > 0 do
			if behind and (tonumber(other:get()) or 0) > 1 then return nil end
			os.delay(50)
			left -= 1
		end
		if behind and left == 0 then return nil end
		mine:set(1)
		local out = { pcall(real, ...) }
		if (tonumber(mine:get()) or 0) == 1 then mine:set(0) end
		if not out[1] then error(out[2],0) end
		return (table.unpack or unpack)(out,2)
	end
end

-- Before the app closes: no new downloads behind it, and up to four seconds for the one that is going on
function net_close()
	if not NET_FRONT then return end
	NET_FRONT:set(2)
	for _=1, 80 do
		if (tonumber(NET_BACK:get()) or 0) == 0 then return end
		os.delay(50)
	end
end
