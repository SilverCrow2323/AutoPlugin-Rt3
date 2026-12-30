--[[
	AutoPlugin Rt - the settings files of plugins and apps: every option is a field to fill in, or a line to write.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
	Any text file with "name = value" lines. The file as it was stays beside it, as .bak
]]

local MOST = 32768

local function take_in(path)
	local fp = io.open(path,"rb")
	if not fp then return nil end
	local text = fp:read("*a") or ""
	fp:close()
	return text
end
-- Written aside, read again and only then put in place
local function put_out(path, text)
	local before = take_in(path) or ""
	if before == text then return true end
	files.write(path..".bak",before,"wb")
	files.write(path,text,"wb")
	if take_in(path) != text then
		files.write(path,before,"wb")
		os.message(T("RT_WRITE_FAILED",path))
		return false
	end
	change = true
	return true
end
local function is_text(t) return #t <= MOST and not t:find("[%z\1-\8\11\12\14-\31]") end

-- "  name = value  # note" -> what comes before the value, the name, the value, what comes after
function field_split(line)
	local head, name, rest = line:match("^(%s*([%w_][%w_%.%-%[%]]*)%s*=%s*)(.*)$")
	if not head then return nil end
	local value, tail = rest:match("^(.-)(%s*[#;].*)$")
	-- a sign inside the value (left=0,n;right=0,n) is not a note
	if not value or not tail:match("^%s+[#;]") and value != "" then value, tail = rest:match("^(.-)(%s*)$") end
	return head, name, value, tail
end
local WORDS = { on = "off", off = "on", yes = "no", no = "yes", ["true"] = "false", ["false"] = "true" }

local function read_lines(path)
	local text = take_in(path) or ""
	local lines = {}
	for line in (text:gsub("\n$","").."\n"):gmatch("(.-)\n") do lines[#lines+1] = line end
	return lines, text:sub(-1) == "\n" or text == ""
end
local function write_lines(path, lines, closed) return put_out(path,table.concat(lines,"\n")..(closed and "\n" or "")) end
local function clean(text) return (text:gsub("[\r\n]"," ")) end

local function lines_page(path)
	ui.menu(files.nopath(path), function ()
		local lines, closed = read_lines(path)
		local out = {}
		for i=1, #lines do
			local line = lines[i]:gsub("\r$","")
			out[i] = { text = line == "" and " " or (line:gsub("\t","  ")), desc = line != "" and line or T("RT_LINE",i), value = tostring(i), tint = line:match("^%s*[#;]") and ui.dim or nil, funct = function ()
				local n = popup_menu(T("RT_LINE",i), { T("RT_LINE_EDIT"), T("RT_LINE_ADD"), T("RT_LINE_UP"), T("RT_LINE_DOWN"), T("RT_LINE_DELETE") })
				local cr = lines[i]:match("\r$") or ""
				if n == 1 or n == 2 then
					local typed = osk.init(T("RT_LINE",n == 1 and i or i+1),n == 1 and line or "",400)
					if not typed then return end
					if n == 1 then lines[i] = clean(typed)..cr else table.insert(lines,i+1,clean(typed)..cr) end
				elseif n == 3 and i > 1 then lines[i], lines[i-1] = lines[i-1], lines[i]
				elseif n == 4 and i < #lines then lines[i], lines[i+1] = lines[i+1], lines[i]
				elseif n == 5 and ui.sure(T("RT_LINE_DELETE"),line) then table.remove(lines,i) else return end
				write_lines(path,lines,closed)
			end }
		end
		return out
	end)
end

function textconfig_edit(path, title)
	local first = take_in(path)
	if not first then return end
	if not is_text(first) then os.message(T("RT_TF_BIN",files.nopath(path))) return end
	ui.menu(title or files.nopath(path), function ()
		local lines, closed = read_lines(path)
		local out, note = {}, ""
		for i=1, #lines do
			local line = lines[i]:gsub("\r$","")
			local cr = lines[i]:match("\r$") or ""
			local head, name, value, tail = field_split(line)
			local section = line:match("^%s*%[([^%]]+)%]%s*$")
			if section then out[#out+1] = { head = section, icon = ICON.options } note = ""
			elseif head then
				local function set(new) lines[i] = head..clean(new)..tail..cr write_lines(path,lines,closed) end
				local after = tail:match("[#;]+%s*(.+)$")
				local it = { text = name, desc = after or note != "" and note or path }
				local other = WORDS[value:lower()]
				if other then
					it.on = other == "off" or other == "no" or other == "false"
					it.funct = function () set(value == value:upper() and other:upper() or other) end
				else
					it.value = value != "" and value or "-"
					it.funct = function ()
						if value == "0" or value == "1" then
							local n = popup_menu(name, { "0", "1", T("RT_TF_WRITE") })
							if n == 1 or n == 2 then set(tostring(n-1)) end
							if n != 3 then return end
						end
						local typed = osk.init(name,value,400)
						if typed then set(typed) end
					end
				end
				out[#out+1] = it
				note = ""
			elseif line:match("^%s*[#;]") then note = (note.." "..line:gsub("^%s*[#;]+%s*","")):gsub("^ ",""):sub(1,240)
			else note = "" end
		end
		local more = {
			{ head = files.nopath(path), icon = ICON.file },
			{ text = T("RT_TF_FIELD"), desc = T("RT_TF_FIELD_D"), funct = function ()
				local name = osk.init(T("RT_TF_NAME"),"",64)
				name = name and name:gsub("[^%w_%.%-]","") or ""
				if name == "" then return end
				local value = osk.init(name,"",400)
				if not value then return end
				-- written like the ones that are there
				local like = " = "
				for i=1, #lines do like = lines[i]:match("^%s*[%w_][%w_%.%-]*(%s*=%s*)") or like end
				if #lines == 1 and lines[1] == "" then lines = {} end
				lines[#lines+1] = name..like..clean(value)..((lines[1] or ""):match("\r$") or "")
				write_lines(path,lines,true)
			end },
			{ text = T("RT_TF_LINES"), desc = T("RT_TF_LINES_D"), value = tostring(#lines), funct = function () lines_page(path) end },
		}
		if files.exists(path..".bak") then
			more[#more+1] = { text = T("RT_TF_BACK"), desc = T("RT_TF_BACK_D"), funct = function ()
				local old = take_in(path..".bak")
				if old and os.message(T("RT_TF_BACK").."?\n\n"..path,1) == 1 and put_out(path,old) then ui.say(T("RT_SAVED")) end
			end }
		end
		for i=1, #more do out[#out+1] = more[i] end
		return out
	end)
end

-- Not the two of taiHEN, which have an editor that knows them, nor what is only there to be read
function textconfig_list()
	local out, seen = {}, {}
	local function look(dir, name)
		local list = files.listfiles(dir) or {}
		for i=1, #list do
			local file = list[i].name or ""
			local low = file:lower()
			local ext = low:match("%.(%w+)$")
			local good = ext == "txt" or ext == "ini" or ext == "cfg" or ext == "conf"
			if low:find("^readme") or low:find("^license") or low:find("^changelog") or low:find("log%.txt$") or dir == "ur0:tai/" and (low == "config.txt" or low == "boot_config.txt" or low:find("^config_")) then good = false end
			if good and not seen[dir..low] and #out < 80 then
				local size = file_size(dir..file) or 0
				if size > 0 and size <= MOST then
					seen[dir..low] = true
					out[#out+1] = { path = dir..file, text = name and name.." / "..file or file, size = size }
				end
			end
		end
	end
	local places = { "ur0:tai/", "ur0:data/", "ux0:data/" }
	for p=1, #places do
		if files.exists(places[p]) then
			look(places[p])
			local dirs = files.listdirs(places[p]) or {}
			for i=1, #dirs do if not dirs[i].name:upper():find("^AUTOPLUG") then look(places[p]..dirs[i].name.."/",dirs[i].name) end end
		end
	end
	table.sort(out, function (a,b) return a.text:lower()..a.path < b.text:lower()..b.path end)
	return out
end
function textconfig_menu()
	local list = textconfig_list()
	ui.menu(T("RT_TF"), function ()
		local out = {}
		for i=1, #list do
			local f = list[i]
			out[i] = { text = f.text, value = f.path:match("^%w+:%w+"), desc = f.path, funct = function () textconfig_edit(f.path,f.text) end }
		end
		if #out == 0 then out[1] = { text = T("RT_TF_NONE"), tint = ui.dim } end
		return out
	end)
end
