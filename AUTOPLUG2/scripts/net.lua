--[[
	AutoPlugin Rt - the network, one download at a time.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
	The app and the thread that works behind it both download, and the network library of the engine cannot stand two
	downloads together: the console stops. So there is never a second one. The app comes first: it raises its hand, the
	thread leaves what it is downloading and takes it up again later. If the way does not clear, the download fails and
	says so: it never starts anyway.
	mine and other: counters that both see. 0 nobody, 1 busy or waiting, 2 (only the app's) closing
]]

local STILL = 25	-- seconds without one more byte: the download is given up

function net_guard(mine, other, behind)
	local real = http.download
	if not real or not mine or not other then return end
	local function busy() return tonumber(other:get()) or 0 end

	-- The engine calls onNetGetFile without a pause while it downloads, also when there is none, and then every call
	-- leaves an error behind: there is always one, that waits a little and stops a download that stands still
	local function run(stop, ...)
		local before, last, since = onNetGetFile, -1, os.time()
		local draw = before
		onNetGetFile = function (size, written, speed)
			if stop and stop() then return 0 end
			if written ~= last then last, since = written, os.time()
			elseif os.time()-since > STILL then return 0 end
			if draw then
				local ok, go = pcall(draw, size, written, speed)
				if ok then return tonumber(go) or 1 end
				draw = nil	-- a picture that fails does not stop the download
			end
			os.delay(20)
			return 1
		end
		local out = { pcall(real, ...) }
		onNetGetFile = before
		return out
	end

	if behind then
		http.download = function (...)
			for _=1, 30 do
				local left, clear = false, false
				repeat
					while busy() > 0 do
						if busy() > 1 then return nil end
						os.delay(50)
					end
					-- first the hand, then a look: whoever does it the other way round can start together with the other
					mine:set(1)
					clear = busy() == 0
					if not clear then mine:set(0) end
				until clear
				local out = run(function () left = busy() > 0 return left end, ...)
				mine:set(0)
				if not left then
					if not out[1] then error(out[2],0) end
					return out[2]
				end
				os.delay(1000)	-- the app often wants more than one
			end
			return nil
		end
		return
	end

	local patience = 45
	http.download = function (...)
		mine:set(1)
		local from, shown = os.time(), 0
		while busy() > 0 do
			shown = shown + 1
			local no = false
			-- the box only when it is not a matter of a moment
			if shown > 8 and ui and ui.wait then
				if ui.back then ui.back() end
				ui.wait(LANGUAGE and LANGUAGE["STRING_PLEASE_WAIT"] or "...")
				buttons.read()
				no = buttons.cancel
			end
			if os.time()-from > patience or no then
				if rt_log and os.time()-from > patience then rt_log("Network: the download behind did not make way") end
				patience = 10
				mine:set(0)
				return nil
			end
			os.delay(50)
		end
		local out = run(nil, ...)
		if (tonumber(mine:get()) or 0) == 1 then mine:set(0) end
		if not out[1] then error(out[2],0) end
		return out[2]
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
