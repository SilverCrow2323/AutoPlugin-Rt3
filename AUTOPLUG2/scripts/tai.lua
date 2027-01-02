--[[
	taiHEN config.txt library for AutoPlugin2 (v2, written from scratch).

	Licensed by Creative Commons Attribution-ShareAlike 4.0
	http://creativecommons.org/licenses/by-sa/4.0/

	One rule: the user's file is never reorganised. Blank lines, comments, disabled
	plugins ("#ur0:..."), empty sections and "*!TITLEID" stop markers stay where they
	are; only the lines a call asks for are added, replaced or removed.

	tai.raw          lines of the file
	tai.gameid[ID]   { section=ID, line={header lines}, prx={ {path, line, is_sys} } }
]]

function files.write(path, data, mode)
	local fp = io.open(path, mode or "w+")
	if fp == nil then return false end
	local ok = pcall(function()
		assert(fp:write(data))
		assert(fp:flush())
		assert(fp:close())
	end)
	if not ok then pcall(function() fp:close() end); return false end
	return true
end

function files.read(path, mode)
	local fp = io.open(path, mode or "r")
	if not fp then return nil end
	local data = fp:read("*a")
	fp:close()
	return data
end

__TAI_PATH_UR0 = "ur0:tai/config.txt"
__TAI_PATH_UX0 = "ux0:tai/config.txt"
__TAI_PATH_UMA0 = "uma0:tai/config.txt"
__TAI_PATH_IMC0 = "imc0:tai/config.txt"

tai = { raw = {}, gameid = {}, path = __TAI_PATH_UR0 }
tai.mix_path = { __TAI_PATH_UX0, __TAI_PATH_UMA0, __TAI_PATH_IMC0 }

-- First run only: what taiHEN itself ships.
local DEFAULT_CONFIG = {
	"# For users plugins, you must refresh taiHEN from HENkaku Settings for",
	"# changes to take place.",
	"# For kernel plugins, you must reboot for changes to take place.",
	"*KERNEL",
	"# henkaku.skprx is hard-coded to load and is not listed here",
	"*main",
	"# main is a special titleid for SceShell",
	"ur0:tai/henkaku.suprx",
	"*NPXS10015",
	"# this is for modifying the version string",
	"ur0:tai/henkaku.suprx",
	"*NPXS10016",
	"# this is for modifying the version string in settings widget",
	"ur0:tai/henkaku.suprx",
}

-- Never removed, even when they hold no plugins.
local CORE_SECTIONS = { KERNEL = true, main = true, ALL = true, NPXS10015 = true, NPXS10016 = true }

local function trim(s)
	return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function basename(path)
	return (path:match("([^/:]+)$") or path):lower()
end

local function is_file(path)
	return files.exists(path) and not files.info(path).directory
end

-- What a line means to taiHEN: "section",id / "plugin",path / nil for anything else.
local function classify(line)
	local s = trim(line)
	local first = s:sub(1,1)
	if first == "*" then
		local id = trim((s:sub(2):gsub("#.*$", "")))
		local low = id:lower()
		if low == "kernel" then id = "KERNEL"
		elseif low == "main" then id = "main"
		elseif low == "all" then id = "ALL" end
		return "section", id
	end
	if first == "" or first == "#" then return nil end
	s = trim((s:gsub("#.*$", "")))
	if s:find(":", 1, true) then return "plugin", s end
	return nil
end

tai.classify = classify

-- The format of config.txt as the author of the taiHEN parser describes it. A line of 256 bytes or more, comments
-- too, makes taiHEN stop there: nothing below it is loaded. An empty section name, a path above the first section and
-- letters that are not UTF-8 are not allowed either.
local function utf8(s)
	local i = 1
	while i <= #s do
		local c = s:byte(i)
		local n = c < 128 and 0 or c >= 192 and c < 224 and 1 or c >= 224 and c < 240 and 2 or c >= 240 and c < 248 and 3 or nil
		if not n or i + n > #s then return false end
		for k=1, n do
			local d = s:byte(i+k)
			if d < 128 or d > 191 then return false end
		end
		i = i + n + 1
	end
	return true
end

-- First line that is not allowed: its number and why ("long", "name", "first", "bytes"); nil when the file is fine
function tai.broken(lines)
	local section = false
	for i=1, #lines do
		local s = trim(lines[i])
		if #lines[i] >= 256 then return i, "long" end
		local first = s:sub(1,1)
		if first != "" and first != "#" then
			if first == "*" then
				if trim((s:gsub("^%*%s*!?", ""))) == "" then return i, "name" end
				section = true
			elseif not section then return i, "first" end
			if not utf8(s) then return i, "bytes" end
		end
	end
	return nil
end

function tai.split(text)
	local lines = {}
	for line in (text:gsub("\r\n", "\n"):gsub("\r", "\n").."\n"):gmatch("(.-)\n") do lines[#lines+1] = line end
	return lines
end

-- A line that is not allowed becomes a comment that fits
function tai.mute(line)
	if trim(line):sub(1,1) != "#" then line = "#"..line end
	return line:sub(1,250)
end

local function read_lines(path)
	local data = files.read(path)
	if not data then return nil end
	data = data:gsub("^\239\187\191", ""):gsub("%z", ""):gsub("\r\n", "\n"):gsub("\r", "\n")
	local lines = {}
	for line in (data.."\n"):gmatch("(.-)\n") do lines[#lines+1] = line end
	while #lines > 0 and lines[#lines] == "" do lines[#lines] = nil end
	return lines
end

-- A two-rename replacement cannot be one atomic operation on every Vita filesystem.
-- Keep the old file under a recovery name until the new file is verified, and repair
-- an interrupted swap before tai.load() parses the config on the next app launch.
local function recover_swap(path)
	local swap = path..".swap.bak"
	if not files.exists(swap) then return true end
	local current = files.exists(path) and read_lines(path) or nil
	if current and #current > 0 and not tai.broken(current) then
		files.delete(swap)
		return true
	end
	local saved = read_lines(swap)
	if not saved or #saved == 0 or tai.broken(saved) then return false end
	local name = path:match("([^/]+)$") or path
	if files.exists(path) then
		files.rename(path, name..".broken")
		if files.exists(path) then return false end
	end
	files.rename(swap, name)
	local restored = files.exists(path) and read_lines(path) or nil
	return restored != nil and #restored > 0 and not tai.broken(restored)
end

-- Rebuilds tai.gameid from tai.raw. The only edit it makes is the spelling of the three
-- special section names, which taiHEN compares case-sensitively.
function tai.parse()
	local found, current = {}, nil
	for i=1, #tai.raw do
		local kind, value = classify(tai.raw[i])
		if kind == "section" then
			if CORE_SECTIONS[value] and tai.raw[i]:sub(2, #value+1) != value then tai.raw[i] = "*"..value end
			if not found[value] then found[value] = { section = value, line = {}, prx = {} } end
			current = found[value]
			current.line[#current.line+1] = i
		elseif kind == "plugin" and current then
			local low = value:lower()
			current.prx[#current.prx+1] = {
				path = low,
				line = i,
				is_sys = basename(low):find("^henkaku.*%.suprx$") != nil,
			}
		end
	end
	tai.gameid = found
end

function tai.load(path, mix_path)
	tai.path = path or __TAI_PATH_UR0
	if not recover_swap(tai.path) then
		os.message(LANGUAGE["CONFIG_RECOVERY_FAILED"] or "config.txt recovery failed; use the backup before editing plugins.")
		return false
	end
	local lines = is_file(tai.path) and read_lines(tai.path) or nil
	if lines and #lines > 0 then
		tai.raw = lines
		tai.parse()
	else
		tai.raw = {}
		for i=1, #DEFAULT_CONFIG do tai.raw[i] = DEFAULT_CONFIG[i] end
		tai.parse()
		tai.sync()
	end

	-- A config.txt on another partition would hide the one on ur0: bring its plugins
	-- in, then set the file aside instead of deleting it.
	local others = mix_path or tai.mix_path
	for i=1, #others do
		if is_file(others[i]) then
			local extra = read_lines(others[i]) or {}
			local section = nil
			for n=1, #extra do
				local kind, value = classify(extra[n])
				if kind == "section" then
					section = value
					if value:sub(1,1) == "!" and not tai.gameid[value] then
						tai.raw[#tai.raw+1] = "*"..value
						tai.parse()
					end
				elseif kind == "plugin" and section and section:sub(1,1) != "!" and not tai.find(section, value) then
					tai.put(section, value)
				end
			end
			if files.write(others[i]..".merged.bak", table.concat(extra, "\n").."\n") != false and tai.sync() then
				files.delete(others[i])
			end
		end
	end
end

-- Index of a plugin in a section, by exact file name whatever its folder.
function tai.find(id, path)
	if not path or not tai.gameid[id] then return nil end
	local name, prx = basename(path), tai.gameid[id].prx
	for i=1, #prx do
		if basename(prx[i].path) == name then return i end
	end
	return nil
end

-- Every page asks for hundreds of names: they are put in order once for each version of the list
local names, names_of = {}, nil
function tai.findALL(path)
	if not path then return {} end
	if names_of != tai.gameid then
		names, names_of = {}, tai.gameid
		for id, sect in pairs(tai.gameid) do
			for i=1, #sect.prx do
				local name = basename(sect.prx[i].path)
				local at = names[name]
				if not at then at = {} names[name] = at end
				if not (at[#at] and at[#at].section == id) then at[#at+1] = { section = id, index = i } end
			end
		end
	end
	local ids, at = {}, names[basename(path)]
	for i=1, at and #at or 0 do ids[i] = { section = at[i].section, index = at[i].index } end
	return ids
end

-- Adds a plugin; with pos, that many lines below the section header. If the plugin is
-- already there under another folder, its line is pointed at the new one.
function tai.put(id, path, pos)
	local sect = tai.gameid[id]
	if not sect then
		if #tai.raw > 0 and trim(tai.raw[#tai.raw]) != "" then tai.raw[#tai.raw+1] = "" end
		tai.raw[#tai.raw+1] = "*"..id
		tai.raw[#tai.raw+1] = path
		tai.parse()
		return true
	end

	local idx = tai.find(id, path)
	if idx then
		if sect.prx[idx].path == path:lower() then return false end
		tai.raw[sect.prx[idx].line] = path
		tai.parse()
		return true
	end

	local at = sect.line[1] + (pos or 1)
	if not pos then
		-- After the last plugin of the first block with this name.
		local limit = sect.line[2] or #tai.raw + 1
		for i=1, #sect.prx do
			if sect.prx[i].line < limit then at = sect.prx[i].line + 1 end
		end
	end
	table.insert(tai.raw, at, path)
	tai.parse()
	return true
end

-- Removes a plugin, and its section too when nothing else at all was written in it.
function tai.del(id, path)
	local removed = false
	local idx = tai.find(id, path)
	while idx do
		table.remove(tai.raw, tai.gameid[id].prx[idx].line)
		tai.parse()
		removed = true
		idx = tai.find(id, path)
	end
	if not removed then return false end

	local sect = tai.gameid[id]
	if not CORE_SECTIONS[id] and #sect.prx == 0 then
		for n=#sect.line, 1, -1 do
			local first = sect.line[n]
			local last, empty = first, true
			while last < #tai.raw and classify(tai.raw[last+1]) != "section" do
				last = last + 1
				if trim(tai.raw[last]) != "" then empty = false end
			end
			if empty then
				for _=first, last do table.remove(tai.raw, first) end
			end
		end
		tai.parse()
	end
	return true
end

-- True when a line that is not a comment mentions id (used for "!TITLEID" markers).
function tai.check(id)
	for i=1, #tai.raw do
		if classify(tai.raw[i]) and tai.raw[i]:find(id, 1, true) then return true end
	end
	return false
end

-- Adds a marker such as "*!AKRK00005" right above a section, or at the end without it.
function tai.putBeforeSection(section, id)
	if tai.gameid[id:gsub("^%*", "")] then return false end
	local sect = tai.gameid[section]
	if sect then
		table.insert(tai.raw, sect.line[1], "")
		table.insert(tai.raw, sect.line[1], id)
	else
		tai.raw[#tai.raw+1] = id
		tai.raw[#tai.raw+1] = "*"..section
	end
	tai.parse()
	return true
end

function tai.hasHenkakuVariant()
	for _, id in ipairs({"main", "NPXS10015", "NPXS10016"}) do
		local prx = tai.gameid[id] and tai.gameid[id].prx or {}
		for i=1, #prx do
			if prx[i].is_sys then return true end
		end
	end
	return false
end

-- Writes the file only when something changed. config.txt.original keeps the file as it
-- was before AutoPlugin2 first touched it, config.txt.bak the version before this one.
function tai.sync(path)
	if type(tai.raw) != "table" or #tai.raw == 0 then return false end

	if not tai.hasHenkakuVariant() then
		tai.put("main",      "ur0:tai/henkaku.suprx", 1)
		tai.put("NPXS10015", "ur0:tai/henkaku.suprx", 1)
		tai.put("NPXS10016", "ur0:tai/henkaku.suprx", 1)
		tai.del("KERNEL",    "ur0:tai/henkaku.skprx")
		os.message(LANGUAGE["REPAIR_CONFIG_TXT"])
	end

	local bad = tai.broken(tai.raw)
	if bad then
		while bad do
			tai.raw[bad] = tai.mute(tai.raw[bad])
			bad = tai.broken(tai.raw)
		end
		tai.parse()
	end

	local target = path or tai.path
	if not recover_swap(target) then return false end
	local content = table.concat(tai.raw, "\n").."\n"
	local previous = files.exists(target) and files.read(target) or nil
	if previous == content then return true end
	if files.exists(target) and previous == nil then return false end

	-- Backups must be complete before the live file is touched.
	if previous and previous != "" then
		if not files.exists(target..".original") and not files.write(target..".original", previous) then return false end
		if not files.write(target..".bak", previous) then return false end
	end

	local tmp = target..".tmp"
	if not files.write(tmp, content) or files.read(tmp) != content then return false end
	local name = target:match("([^/]+)$") or target
	local swap = target..".swap.bak"

	-- Keep the previous config under a recovery name until the replacement is read back.
	if files.exists(target) then
		pcall(function() files.rename(target, name..".swap.bak") end)
		if files.exists(target) or files.read(swap) != previous then return false end
	end
	pcall(function() files.rename(tmp, name) end)
	if files.read(target) == content then
		files.delete(swap)
		if history_add and target == tai.path then pcall(history_add, previous, content) end
		return true
	end

	-- A failed second rename leaves the old config recoverable. Preserve a partial
	-- replacement for diagnosis, then put the previous file back if possible.
	if files.exists(target) then pcall(function() files.rename(target, name..".failed") end) end
	if files.exists(swap) then pcall(function() files.rename(swap, name) end) end
	return false
end

-- Swaps config.txt with its last backup; running it twice goes back.
function tai.restore_backup()
	local bak = tai.path..".bak"
	local saved = files.exists(bak) and files.read(bak) or nil
	if not saved or not saved:find("*", 1, true) then return false end
	local current = files.read(tai.path)
	files.write(tai.path, saved)
	if files.read(tai.path) != saved then
		if current then files.write(tai.path, current) end
		return false
	end
	if current then files.write(bak, current) end
	if history_add then pcall(history_add,current,saved) end
	tai.raw = read_lines(tai.path) or {}
	tai.parse()
	return true
end
