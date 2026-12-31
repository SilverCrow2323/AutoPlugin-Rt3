--[[
	AutoPlugin Rt - what is still on the workbench, for who has it open.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
	list.txt, one record a thing. Only read, never run:
	@id|code|version|date|picture|KEY of the plugin it takes the place of|title
	=text		=it text		+file|bytes|crc32|folder it goes to		#SECTION|line of config.txt
	!file.vpk|bytes|crc32|TITLEID		*file.zip|bytes|crc32|folder it is opened in
	!TITLEID|file.vpk, one of the files above that is an app: versions before 3.1.3 only download it
	?text		?it text, what to look at in this version		%card.md		%it card.md, its whole page
	The folder ur0:QuickMenuReborn/ stands for the one that QuickMenuReborn really uses on this console
	A file is in the repository, or tag:file for one of its releases (the only way over 100 MB)
	What the daily search finds of others is not in here: it goes into the lists of the app, with the DEV mark
	$RRGGBB, its colour on the first page
	~text		~it text, a thing whose way of installing is still to be agreed: it is shown and nothing can be put in
]]
LAB_REPO = "SilverCrow2323/spdw-lab"
local DIR = "ux0:data/AUTOPLUGRT/lab/"
local INI = "ux0:data/AUTOPLUGRT/config.ini"
local QUICK = "ur0:QuickMenuReborn/"
local PLACES = { "ur0:tai/", "ur0:data/", "ux0:data/", QUICK }
local LISTS = { "list.txt" }
-- In the lists of the app since then, with the DEV mark: here only what is newer than this.
-- RtLiveArea has been withdrawn, until there is one that works
local MOVED = { rtexplorer = 4, ["settings-deploy"] = 7, rtlivearea = 7, ["codi-on-vita"] = 17,
	["found-emheal-vitacompanion-nosleep-off"] = 1, ["found-nas-t-vitadbg"] = 1, ["found-nexarea-official-areaplay"] = 1 }
local function url_of(name)
	if name:sub(1,8) == "https://" then return name end
	local tag, file = name:match("^([^:]+):([^:]+)$")
	if tag then return "https://github.com/"..LAB_REPO.."/releases/download/"..tag.."/"..file end
	return "https://raw.githubusercontent.com/"..LAB_REPO.."/main/"..name
end
local function bare(name) return files.nopath((name:gsub("^.*:",""))) end
local function get(key, default) return ini.read(INI,"LAB",key,default or "") end
local function put(key, value) ini.write(INI,"LAB",key,tostring(value)) end
local function whole(path)
	local fp = files.exists(path) and io.open(path,"rb")
	if not fp then return "" end
	local t = fp:read("*a")
	fp:close()
	return t or ""
end
function lab_open() return get("open") == "1" end

-- The only addresses outside of our repository
local function good_url(name)
	if not name:find(":/",1,true) then return true end
	return name:match("^https://github%.com/[%w%-_%.]+/[%w%-_%.]+/releases/download/[%w%-_%.]+/[%w%-_%.]+$") != nil
		or name:match("^https://raw%.githubusercontent%.com/[%w%-_%./]+%.md$") != nil
end

function lab_read(text)
	local list, it = {}, nil
	for line in ((text or "").."\n"):gmatch("(.-)\r?\n") do
		local sign, rest = line:sub(1,1), line:sub(2)
		if sign == "@" then
			local id, code, v, date, pic, key, title = rest:match("^([%w%-]+)|(%d+)|([^|]*)|([%d%-]*)|([%w%-_%./]*)|([%w_]*)|(.+)$")
			it = id and { id = id, code = tonumber(code), v = v, date = date, picture = pic, key = key, title = title, text = {}, own = {}, files = {}, lines = {}, look = {}, look_own = {} } or nil
			if it then list[#list+1] = it end
		elseif it and sign == "=" then
			local own = rest:match("^it (.*)$")
			if own then it.own[#it.own+1] = own else it.text[#it.text+1] = rest end
		elseif it and sign == "?" then
			local own = rest:match("^it (.*)$")
			if own then it.look_own[#it.look_own+1] = own else it.look[#it.look+1] = rest end
		elseif it and sign == "$" then it.tint = rest:match("^%x%x%x%x%x%x$")
		elseif it and sign == "~" then
			local own = rest:match("^it (.*)$")
			if own then it.waits_own = own else it.waits = rest end
		elseif it and sign == "%" then
			local own = rest:match("^it (.*)$")
			local name = own or rest
			if name:match("^[%w%-_%./:]+%.md$") and good_url(name) and not name:find("..",1,true) then if own then it.card_own = name else it.card = name end end
		elseif it and (sign == "+" or sign == "*") then
			local name, size, crc, to = rest:match("^([%w%-_%./:]+)|(%d+)|(%x+)|(.+)$")
			local good = false
			for i=1, #PLACES do if to and to:sub(1,#PLACES[i]) == PLACES[i] then good = true end end
			if good and good_url(name) and not rest:find("..",1,true) and to:sub(-1) == "/" then it.files[#it.files+1] = { name = name, size = tonumber(size), crc = crc:upper(), to = to, quick = to == QUICK or nil, zip = sign == "*" or nil }
			else it.bad = true end
		elseif it and sign == "!" then
			local name, size, crc, id = rest:match("^([%w%-_%./:]+%.vpk)|(%d+)|(%x+)|(%u%u%u%u%w%w%w%w%w)$")
			local app, of = rest:match("^(%u%u%u%u%w%w%w%w%w)|([%w%-_%.]+%.vpk)$")
			local done = false
			for i=1, #it.files do if app and bare(it.files[i].name) == of then it.files[i].id = app done = true end end
			if id and good_url(name) and not name:find("..",1,true) then it.files[#it.files+1] = { name = name, size = tonumber(size), crc = crc:upper(), id = id } elseif not done then it.bad = true end
		elseif it and sign == "#" then
			local section, path = rest:match("^([%w!]+)|(ur0:tai/[%w%-_%.]+)$")
			if path then it.lines[#it.lines+1] = { section = section, path = path } else it.bad = true end
		end
	end
	return list
end

-- Behind the app too: the list, when somebody has it open. True when it is another one
function lab_fetch()
	if not wlan.isconnected() then return false end
	files.mkdir(DIR)
	local new = false
	for i=1, #LISTS do
		files.delete(DIR.."new")
		local res = http.download(url_of(LISTS[i]),DIR.."new")
		local text = res and res.headers and res.headers.status_code == 200 and whole(DIR.."new") or ""
		files.delete(DIR.."new")
		if #lab_read(text) > 0 and text != whole(DIR..LISTS[i]) then
			local fp = io.open(DIR..LISTS[i],"wb")
			if fp then
				fp:write(text)
				fp:close()
				new = true
			end
		end
	end
	return new
end
if not ui then return end	-- the thread needs no more than this
dofile("addons/powerfx.lua")

local function L(it, en) return __LANG == "ITALIAN" and it or en end
local GOLD, FIRE = color.new(255,214,64), color.new(255,120,16)
-- What QuickMenuReborn loads by itself has no line in config.txt: it only has to be in the folder it reads
local function quick_place(it)
	local some = false
	for i=1, #it.files do if it.files[i].quick then it.files[i].to = quickmenu_reborn_data_path() some = true end end
	return some
end
local list = nil
function lab_list()
	if not list then
		list = {}
		for n=1, #LISTS do
			local more = lab_read(whole(DIR..LISTS[n]))
			for i=1, #more do
				more[i].found = n == 2
				quick_place(more[i])
				if more[i].code > (MOVED[more[i].id] or 0) then list[#list+1] = more[i] end
			end
		end
	end
	return list
end
-- What the console cannot tell by itself (an app, an opened archive) is written down with its crc
local function key_of(it, f) return "crc_"..(f.id or it.id.."_"..bare(f.name):gsub("[^%w]","_")) end
local function in_place(it, f)
	if f.id then return game.exists(f.id) and get(key_of(it,f)) == f.crc end
	if f.zip then return files.exists(f.to) and get(key_of(it,f)) == f.crc end
	local path = f.to..bare(f.name)
	return files.exists(path) and file_size(path) == f.size
end
-- 0 when it is not on the console, or something else has been put over it
function lab_has(it)
	if it.has then return it.has end
	local code, first = tonumber(get("has_"..it.id,"0")) or 0, get("file_"..it.id)
	local path, size = first:match("^(.*)|(%d+)$")
	local there = first == "zip"
	if first:sub(1,4) == "app:" then there = game.exists(first:sub(5))
	elseif path then there = files.exists(path) and file_size(path) == tonumber(size) end
	it.has = code > 0 and there and code or 0
	return it.has
end
local function due(it) local has = lab_has(it) return has > 0 and has < it.code end
local fresh = nil
function lab_fresh()
	if not fresh then
		fresh = 0
		for i=1, #lab_list() do if due(list[i]) or (tonumber(get("seen_"..list[i].id,"0")) or 0) < list[i].code then fresh += 1 end end
	end
	return fresh
end

---------------------------------------------------------------- the way in
-- The last nine buttons as one number
local STEPS = { right = 1, left = 2, down = 3, up = 4, start = 5 }
local last, since, voice = {}, nil, nil
local function sum() local n = 7 for i=1, #last do n = (n*31+last[i]) % 1000003 end return n end
local function sing()
	if sfx.level == 0 then return end
	pcall(function ()
		voice = voice or sound.load("resources/sfx/up.wav")
		voice:vol(85)
		voice:play(3)
	end)
end
-- From the home page, once a frame. True when this frame's button was the last of the row
-- A button that stays down is announced again and again by the engine: it counts once, however long it is held
local was, idle = {}, 1000
function lab_keys()
	local held, done = buttons.held or {}, false
	idle += 1
	for name, n in pairs(STEPS) do
		if buttons[name] and not was[name] then
			idle = 0
			last[#last+1] = n
			if #last > 9 then table.remove(last,1) end
			if #last == 9 and sum() == LAB_SUM then
				last = {}
				put("open","1")
				since = 0
				list, fresh = nil, nil
				sing()
				done = true
			end
		end
		was[name] = held[name] and true or false
	end
	return done
end
-- Somebody is pressing: what would stop the page for a moment, or open another one, waits
function lab_typing() return idle < 90 end
LAB_SUM = 441649

-- The panel at the top right: in from the side, a while there, out again
local LONG = 210
local ART = "imgs/lab/"
function lab_paint()
	if not since then return end
	since += 1
	if since > LONG then since = nil return end
	local w, h, y = 446, 96, 60
	local go = math.min(since/12,1,(LONG-since)/12)
	local x = math.floor(960-(w+8)*go)
	local beat = 0.5+0.5*math.sin(since*0.45)
	ui.box(x,y,w,h)
	local plate = ui.picture(ART.."toast.png",w,h)
	if plate then plate:blit(x,y) else draw.fillrect(x,y,w,h,color.new(70,24,0)) end
	-- sparks along the edge, always the same ones for the same frame
	for i=1, 7 do
		local sx = x+20+(since*(5+i)+i*61) % (w-40)
		local top = i % 2 == 0
		draw.line(sx,top and y or y+h,sx+7,top and y-9 or y+h+9,beat > 0.5 and GOLD or FIRE)
		draw.line(sx+7,top and y-9 or y+h+9,sx+3,top and y-15 or y+h+15,GOLD)
	end
	local title = L("PIENO POTENZIALE SBLOCCATO!!","FULL POTENTIAL UNLEASHED!!")
	local size = ui.fit_width(title,1.3,w-76)
	screen.print(x+36,y+21,title,size,FIRE,0x0,__ALEFT,w-70)	-- its glow
	screen.print(x+34,y+19,title,size,GOLD,0x0,__ALEFT,w-70)
	local under = L("Livello fuori scala!  Premi R","Off the scale!  Press R")
	screen.print(x+30,y+58,under,ui.fit_width(under,0.9,w-76),color.white,0x0,__ALEFT,w-70)
end

---------------------------------------------------------------- its own look
-- While these pages are open everything drawn by the others wears it too: rows, windows, waits
local SOUNDS = { move = "nav", ok = "confirm", tap = "nav", back = "close", open = "open" }
local worn, voices = nil, nil
local function bar(title, right)
	draw.gradrect(0,0,960,58,color.new(6,6,30,230),color.new(40,14,50,230),color.new(6,6,30,150),color.new(90,34,20,170))
	draw.fillrect(0,58,960,2,FIRE)
	local logo = ui.picture(ART.."small.png",300,58)
	if logo then logo:blit(6,0) end
	local rw = right and screen.textwidth(right,0.85)+20 or 0
	screen.print(940-rw,20,title,ui.fit_width(title,1.05,600-rw),GOLD,0x0,__ARIGHT,600-rw)
	if right then screen.print(940,22,right,0.85,color.white,0x0,__ARIGHT) end
end
local function wear()
	if worn then return end
	worn = {}
	local new = {
		cyan = GOLD, magenta = FIRE, panel = color.new(10,10,40,225), line = color.new(96,100,220,150), sel = color.new(150,52,20,170),
		dim = color.new(176,178,220), text = color.new(255,250,240),
		back = function ()
			local img = ui.picture(ART.."back.png",960,544)
			if img then img:blit(0,0) end
			powerfx.draw()
		end,
		header = function (title, right) ui.back() bar(title,right) end,
	}
	for k, v in pairs(new) do worn[k] = ui[k] ui[k] = v end
	if sfx.level == 0 then return end
	if not voices then
		voices = {}
		for k, name in pairs(SOUNDS) do -- one's own, when there are
			local mine = DIR.."sfx/"..name..".wav"
			local able, s = pcall(sound.load,files.exists(mine) and mine or "resources/sfx/lab_"..name..".wav")
			if able and s then voices[k] = s end
		end
	end
	sfx.wear(voices)
	sfx.play("open")
end
local function undress()
	if not worn then return end
	for k, v in pairs(worn) do ui[k] = v end
	worn = nil
	powerfx.aura(nil)
	sfx.wear(nil)
end

---------------------------------------------------------------- the ranch: the way from the home page, and back
local STRIDE = 237	-- one picture of the horse, 204 high, eight in two rows
local function horse(x, y, n)
	local sheet = ui.picture(ART.."gallop.png",STRIDE*4,408)
	if sheet and x > -STRIDE and x < 960 then
		n = math.floor(n) % 8
		-- only the part that is on the screen
		local cut = math.max(0,-math.floor(x))
		local w = math.min(STRIDE-cut,960-math.floor(x)-cut)
		if w > 0 then sheet:blit(math.floor(x)+cut,math.floor(y),(n % 4)*STRIDE+cut,math.floor(n/4)*204,w,204) end
	end
end
-- from, to: the part of the screen it takes, from one side to the other. far: how much of the road has gone by
local function ranch(from, to, far)
	from, to = math.max(0,math.floor(from)), math.min(960,math.floor(to))
	if to <= from then return end
	local land = ui.picture(ART.."ranch.png",960,544)
	if land then land:blit(from,0,from,0,to-from,544) else draw.fillrect(from,0,to-from,544,color.new(90,37,82)) end
end
local function fence(from, to, far)
	local rail = ui.picture(ART.."fence.png",160,96)
	if not rail then return end
	for i=0, 7 do
		local x = i*160-math.floor(far) % 160
		local a, b = math.max(x,math.floor(from)), math.min(x+160,math.floor(to))
		if b > a then rail:blit(a,448,a-x,0,b-a,96) end
	end
end
-- What its hooves leave behind
local function dust(x, y, tick)
	for i=1, 9 do
		local age = (tick*0.09+i/9) % 1
		draw.circle(x-age*120+(i*37) % 23,y-age*(18+(i*13) % 22),3+age*11,color.new(214,160,104,math.floor(110*(1-age))),18)
	end
end
-- The horse runs over the page that was there and brings the ranch with it; then it runs away, and the next page is behind it.
-- Any button cuts it short, and with the animations off there is none
local function ride(before, after, short)
	if not ui.anim then return end
	local start, tick = os.clock(), 0
	local IN, OUT = 0.55, short and 0.55 or 1.75
	local ALL = OUT+0.55
	while tick < 220 do
		tick += 1
		local t = math.max(os.clock()-start,tick/60)
		if t >= ALL then break end
		buttons.read()
		if tick > 6 and (buttons.accept or buttons.cancel) then break end
		local x = t < IN and -STRIDE+(360+STRIDE)*t/IN or t < OUT and 360+30*math.sin((t-IN)*4) or 360+(1000-360)*(t-OUT)/(ALL-OUT)
		local edge = x+STRIDE/2
		if t < IN then
			before()
			ranch(0,edge)
			dust(x+60,456,tick)
			horse(x,262,tick/3.2)
			fence(0,edge,t*620)
		else
			local from = t < OUT and 0 or edge*1.25-450
			if t >= OUT then after() end
			ranch(from,960)
			dust(x+60,456,tick)
			horse(x,262,tick/3.2)
			fence(from,960,t*620)
		end
		screen.flip()
	end
	input.clear()
	buttons.interval(10,6)
end
-- Nothing on the workbench: the horse has the ranch for itself
local function empty_page()
	local tick = 0
	buttons.interval(10,6)
	while true do
		tick += 1
		ui.read()
		ranch(0,960)
		local x = (tick*5) % 1700-STRIDE
		dust(x+60,456,tick)
		horse(x,262,tick/3.2)
		fence(0,960,0)
		draw.fillrect(218,58,524,122,color.new(74,42,28))
		draw.fillrect(218,58,524,6,color.new(138,84,50))
		draw.rect(218,58,524,122,color.new(31,16,40))
		for i=0, 1 do draw.fillrect(262+i*430,0,6,58,color.new(31,16,40)) end
		local a = L("Il ranch è vuoto","The ranch is empty")
		local b = L("Le prove sono tutte uscite o riposte. Le nuove arrivano qui.","Every test is out or put away. The new ones come here.")
		screen.print(480,76,a,ui.fit_width(a,ui.fit(1.5),490),GOLD,0x0,__ACENTER)
		ui.wrap(480,122,b,ui.fit(0.85),color.white,__ACENTER,490,2)
		ui.footer({ {scancel,T("STRING_BACK")} })
		screen.flip()
		if ui.cancel() then break end
		vol_mp3()
	end
end

---------------------------------------------------------------- installing
local function said(it, text) os.message(it.title.."  "..it.v.."\n\n"..text) end
-- Every file and every line it is made of, and whether they are where they should be
function lab_parts(it)
	local parts, good = {}, 0
	for i=1, #it.files do
		local f = it.files[i]
		parts[#parts+1] = { name = bare(f.name), at = f.id or f.to, good = in_place(it,f) }
	end
	for i=1, #it.lines do
		local l = it.lines[i]
		parts[#parts+1] = { name = "*"..l.section, at = l.path, good = tai.find(l.section,l.path) != nil }
	end
	for i=1, #parts do if parts[i].good then good += 1 end end
	return parts, good
end
-- All the files first, each one checked, and only then the console is touched
function lab_install(it)
	if it.waits then return false end
	if it.bad then said(it,L("Questa scheda ha bisogno di una versione più nuova dell'app.","This one needs a newer version of the app.")) return false end
	for i=1, #plugins do -- made for the same firmwares as the plugin it takes the place of
		local p = plugins[i]
		if it.key != "" and p.KEY == it.key and p.fw then
			local right = false
			for n=1, #p.fw do right = right or p.fw[n] == __VERSION end
			if not right then said(it,T("HUB_ONLY_FW",table.concat(p.fw," / "),__VERSION)) return false end
		end
	end
	if quick_place(it) and not tai.find("main","ur0:tai/QuickMenuReborn.suprx") then
		said(it,L("Prima installa QuickMenuReborn, dal catalogo dei plugin.","First install QuickMenuReborn, from the list of plugins."))
		return false
	end
	if not wlan.isconnected() then os.message(T("UPDATE_WIFI_IS_ON")) return false end
	-- only what is missing: a big app that has not changed is not downloaded again
	local todo, bytes, bad, plug = {}, 20*1024*1024, nil, #it.lines > 0
	for i=1, #it.files do
		local f = it.files[i]
		if not in_place(it,f) then
			todo[#todo+1] = f
			bytes += f.size*((f.id or f.zip) and 3 or 1)	-- unpacked, and the installer keeps a copy
		end
	end
	local room = os.devinfo("ux0:")
	if room and room.free and room.free < bytes then
		said(it,L("Serve più spazio su ux0: ","More room is needed on ux0: ")..tostring(files.sizeformat(bytes)))
		return false
	end
	local tmp = DIR.."tmp/"
	files.delete(tmp)
	files.mkdir(tmp)
	for i=1, #todo do
		local f = todo[i]
		local name = bare(f.name)
		ui.back()
		ui.wait(it.title,name.."   "..tostring(files.sizeformat(f.size)),(i-1)/#todo)
		__file = name
		local ok = http_file(url_of(f.name),tmp..name) and file_size(tmp..name) == f.size
		local able, crc = pcall(files.crc32,tmp..name)
		if ok and able and crc and type(crc) == "number" and string.format("%08X",crc % 4294967296) != f.crc then ok = false end
		if not ok then bad = name break end
	end
	for i=1, #todo do
		if bad then break end
		local f = todo[i]
		local name = bare(f.name)
		if f.id then
			__file = it.title
			local res = game.install(tmp..name,false)
			-- the old one stays when it fails, so being there is not enough
			if not game.exists(f.id) or res == false or (type(res) == "number" and res < 0) then bad = name
			else
				put(key_of(it,f),f.crc)
				if f.to then files.delete(f.to..name) end	-- left by a version that could only download it
			end
		elseif f.zip then
			files.mkdir(f.to)
			local res = files.extract(tmp..name,f.to)
			if res == false or (type(res) == "number" and res < 0) then bad = name else put(key_of(it,f),f.crc) end
		elseif not put_file(tmp..name,f.to) then bad = name end
		if f.to == "ur0:tai/" or f.quick then plug = true end
		files.delete(tmp..name)
	end
	__file = ""
	files.delete(tmp)
	if bad then said(it,L("Non riuscito: ","It did not work: ")..bad) return false end
	for i=1, #it.lines do plugin_put_line(it.lines[i].section,it.lines[i].path) end
	if #it.lines > 0 then tai.sync() end
	if plug then change = true end	-- an app alone needs no restart
	local parts, good = lab_parts(it)
	if good < #parts then
		for i=1, #parts do if not parts[i].good then bad = (bad and bad..", " or "")..parts[i].name end end
		said(it,L("Mancano dei pezzi: ","Some parts are missing: ")..bad)
		return false
	end
	local first = it.files[1]
	if first then put("file_"..it.id,first.id and "app:"..first.id or first.zip and "zip" or first.to..bare(first.name).."|"..first.size) end
	put("has_"..it.id,it.code)
	it.has = nil
	put("seen_"..it.id,it.code)
	fresh = nil
	for i=1, #plugins do if plugins[i].KEY == it.key then plugin_mark(plugins[i]) end end	-- an update of the app leaves it there, until the plugin itself is newer
	return true
end
local function usual(it)
	for i=1, #plugins do if it.key != "" and plugins[i].KEY == it.key and not plugins[i].gone then return plugins[i] end end
end
function lab_remove(it)
	local obj, keep = usual(it), {}
	local need = obj and needed_files(obj) or {}
	for i=1, #need do keep[need[i]:lower()] = true end
	local plug = #it.lines > 0
	for i=1, #it.files do
		local f = it.files[i]
		local name = bare(f.name)
		if f.id then
			if game.exists(f.id) then game.delete(f.id) end
			put(key_of(it,f),"")
		elseif f.zip then put(key_of(it,f),"")	-- what was in it may hold the user's own by now: it stays
		elseif not keep[name:lower()] then
			if f.to == "ur0:tai/" or f.quick then plug = true end
			if not f.quick then remove_line(name) end
			files.delete(f.to..name)
		end
	end
	put("has_"..it.id,"0")
	it.has = nil
	fresh = nil
	if plug or obj then change = true end
	if not obj then tai.sync() return true end
	drop_plugin_assets(obj)
	return plugins_installation(obj,{ quiet = true, app = false })
end

local function restart(it, text)
	if not change then said(it,text) return end
	if os.message(it.title.."  "..it.v.."\n\n"..text.."\n\n"..L("Riavviare adesso?","Restart now?"),1) == 1 then exit_bye_bye() end
end
local function parts_page(it)
	ui.menu(L("Componenti","Parts"),function ()
		local rows, parts = {}, lab_parts(it)
		for i=1, #parts do
			local p = parts[i]
			rows[i] = { text = p.name, desc = p.at, icon = ICON.files, value = p.good and "OK" or L("Manca","Missing"), chip = p.good and ui.green or ui.red }
		end
		return rows
	end)
end
local function pictures()
	for i=1, #lab_list() do
		local it = list[i]
		local path = DIR..it.code.."_"..it.id..".png"
		if it.picture != "" and wlan.isconnected() and not files.exists(path) then
			http_file(url_of(it.picture),path)
			ui.picture_forget(path,432)
			ui.picture_forget(path,112)
		end
	end
end
---------------------------------------------------------------- what to look at, and the whole card
local function mine(it, own, all) return __LANG == "ITALIAN" and #own > 0 and own or all end
local function looks(it) return mine(it,it.look_own,it.look) end
-- 0 to be tried, 1 it works, 2 it does not. Another version starts again
local function tried(it, n)
	local code, marks = get("try_"..it.id):match("^(%d+):(%d*)$")
	return tonumber(code) == it.code and tonumber(marks:sub(n,n)) or 0
end
local function try(it, n)
	local out = ""
	for i=1, #looks(it) do out = out..(i == n and (tried(it,i)+1) % 3 or tried(it,i)) end
	put("try_"..it.id,it.code..":"..out)
end
local function left_of(it) local n = 0 for i=1, #looks(it) do if tried(it,i) == 0 then n += 1 end end return n end
local function verdict(n)
	if n == 1 then return L("Funziona","It works"), ui.green elseif n == 2 then return L("Non va","It does not"), ui.red end
	return L("Da provare","To be tried"), GOLD
end

-- The whole card: its page in the repository, what to look at and what it is made of
local read_again = {}
local function card_text(it)
	local name = __LANG == "ITALIAN" and it.card_own or it.card
	local text = ""
	if name then
		local path = DIR..it.code.."_"..it.id..(name == it.card_own and "_it" or "")..".md"
		-- Once each time the app is open: a card can change while the version stays
		if not read_again[path] and wlan.isconnected() then
			local before = onNetGetFile
			onNetGetFile = nil
			http_file(url_of(name),path..".new")
			onNetGetFile = before
			if #whole(path..".new") > 0 then
				files.delete(path)
				files.rename(path..".new",files.nopath(path))
				read_again[path] = true
			else files.delete(path..".new") end
		end
		text = markdown_plain(whole(path)) or ""
	end
	if text == "" then text = table.concat(mine(it,it.own,it.text),"\n\n") end
	if it.waits then text = text.."\n\n## "..L("Installazione da confermare","Installing: to be agreed").."\n\n"..mine(it,{ it.waits_own },{ it.waits })[1] end
	local look = looks(it)
	if #look > 0 then text = text.."\n\n## "..L("Novità da verificare","New here, to be looked at").."\n" end
	for i=1, #look do text = text.."\n- "..look[i].."  ("..verdict(tried(it,i))..")" end
	if #it.files+#it.lines > 0 then text = text.."\n\n## "..L("Componenti","Parts").."\n" end
	for i=1, #it.files do
		local f = it.files[i]
		text = text.."\n- "..bare(f.name).."  "..tostring(files.sizeformat(f.size)).."  "..(f.id and "app "..f.id or f.to)
	end
	for i=1, #it.lines do text = text.."\n- config.txt  *"..it.lines[i].section.."  "..it.lines[i].path end
	return text
end
local CARD = { x = 14, y = 100, w = 932, h = 400 }
local function card(it)
	local x, y, w, h = CARD.x, CARD.y, CARD.w, CARD.h
	ui.back()
	ui.wait(L("Scheda","Card"),it.title,0)
	local rows, scroll, most = doc_page.rows(card_text(it),""), 0, 0
	buttons.interval(10,6)
	while true do
		ui.press()
		ui.back()
		draw.fillrect(x,y,w,h,color.new(8,8,30,235))
		ui.box(x,y,w,h)
		doc_page.paint(rows,scroll,x+12,y+4,w-24,h-8)
		most = doc_page.bar(rows,scroll,x,w,y,h)
		draw.fillrect(0,0,960,y,color.new(10,8,34))	-- after the text: what goes out of the window goes under it
		bar(L("Scheda","Card"))
		draw.fillrect(0,y+h,960,506-y-h,color.new(20,10,40))
		screen.print(22,69,it.title,ui.fit_width(it.title,1.05,560),GOLD,0x0,__ALEFT,560)
		screen.print(936,71,it.v.."   "..it.date.."   SPDW Factory",0.8,color.white,0x0,__ARIGHT,340)
		ui.frame(x,y,w,h,FIRE)
		ui.footer({ {scancel,T("STRING_BACK")} })
		screen.flip()
		scroll = doc_page.scroll(scroll,most)
		if ui.cancel() or buttons.released.triangle then break end
		vol_mp3()
	end
	buttons.read()
	buttons.interval(10,6)
end

local function page(it)
	ui.menu(it.title.."  "..it.v,function ()
		local has, rows = lab_has(it), {}
		local parts, good = lab_parts(it)
		local whole_it = has >= it.code and good == #parts
		if whole_it then rows[#rows+1] = { text = L("Installato","Installed"), icon = ICON.install, tint = ui.green, desc = it.v }
		elseif it.waits then
			rows[#rows+1] = { text = L("Installazione da confermare","Installing: to be agreed"), tint = GOLD, icon = ICON.install, desc = mine(it,{ it.waits_own },{ it.waits })[1], funct = function () card(it) end }
		elseif #parts > 0 then
			rows[#rows+1] = { text = has == 0 and L("Scarica e installa","Download and install") or has < it.code and L("Scarica e aggiorna","Download and update") or L("Rimetti i pezzi che mancano","Put back what is missing"), tint = GOLD, icon = ICON.install, desc = L("È una prova: può non funzionare. Dopo, da qui si torna alla versione normale.","It is a test: it may not work. Afterwards you can go back from here."), funct = function ()
				if os.message(it.title.."  "..it.v.."\n\n"..L("È una versione di prova. Installarla?","This is a test version. Install it?"),1) == 1 and lab_install(it) then
					restart(it,L("Installato: ","Installed: ")..#parts.." / "..#parts..L(" componenti al loro posto."," parts in their place."))
				end
			end }
		end
		if #parts > 0 then rows[#rows+1] = { text = L("Componenti","Parts"), icon = ICON.files, value = good.." / "..#parts, chip = good == #parts and ui.green or has > 0 and ui.red or nil, desc = L("App, file e righe di config.txt di cui è fatta","Its apps, files and lines in config.txt"), funct = function () parts_page(it) end } end
		if has > 0 then
			rows[#rows+1] = { text = usual(it) and L("Torna alla versione normale","Back to the normal version") or L("Togli","Remove"), icon = ICON.install, desc = usual(it) and plugin_title(usual(it)).."  "..(usual(it).v or "") or nil, funct = function ()
				if os.message(it.title.."?",1) != 1 then return end
				if lab_remove(it) then restart(it,L("Fatto.","Done.")) else said(it,L("Non riuscito.","It did not work.")) end
			end }
		end
		-- what the plugin has written: the end of it on the screen, for a photo
		for i=1, #it.files do
			local log = "ur0:data/"..(bare(it.files[i].name):match("^([^/]+)%.s[uk]prx$") or "?").."/log.txt"
			local text = files.exists(log) and whole(log)
			if text then rows[#rows+1] = { text = L("Resoconto","Report"), icon = ICON.log, value = bare(log), desc = L("Le ultime righe che ha scritto: basta una foto dello schermo","The last lines it wrote: a photo of the screen is enough"), funct = function ()
				local last = {}
				for l in text:gsub("\r",""):gmatch("[^\n]+") do last[#last+1] = l end
				view_text(it.title.."  "..it.v,table.concat(last,"\n",math.max(1,#last-12)))
			end } end
		end
		local look = looks(it)
		if #look > 0 then rows[#rows+1] = { head = L("Novità da verificare","New here, to be looked at"), icon = ICON.log } end
		for i=1, #look do
			local value, tint = verdict(tried(it,i))
			rows[#rows+1] = { text = look[i], value = value, chip = tint, icon = ICON.log, key = L("Segna","Mark"), funct = function () try(it,i) end }
		end
		return rows
	end,{ triangle = { L("Scheda completa","Whole card"), function () card(it) end } })
end

---------------------------------------------------------------- the first page: choose your fighter
-- The colour of each thing: its own, from the list, or one of these
local AURAS = { "FF6A14", "3CC8FF", "B45CFF", "FF3C78", "3CE696", "FFC828" }
local function aura(it, i) return it and it.tint or AURAS[(i-1) % #AURAS+1] end
local function lighter(hex, part)	-- towards white: 0 as it is, 1 white
	local r, g, b = hex:match("^(%x%x)(%x%x)(%x%x)$")
	local function up(v) v = tonumber(v,16) return math.floor(v+(255-v)*part) end
	return color.new(up(r),up(g),up(b))
end
-- Told by what it is made of
local function kind(it)
	local app, plug = false, #it.lines > 0
	for i=1, #it.files do
		if it.files[i].id then app = true elseif it.files[i].name:match("%.s[uk]prx$") then plug = true end
	end
	return app and plug and "APP + PLUGIN" or app and "APP" or plug and "PLUGIN" or L("ANTEPRIMA","PREVIEW")
end
local function state_of(it)
	if due(it) then return T("RT_TO_UPDATE"), GOLD end
	if lab_has(it) > 0 then return L("Installato","Installed"), ui.green end
	if it.found then return L("Candidato","Candidate"), FIRE end
	if (tonumber(get("seen_"..it.id,"0")) or 0) < it.code then return T("RT_NEWS_NEW"), FIRE end
end
-- A plate that leans, with an edge as thick as asked
local function edge(x, y, w, h, skew, tint, thick)
	for i=0, thick-1 do
		draw.line(x+skew+i,y+i,x+w-i-1,y+i,tint)
		draw.line(x+w-i-1,y+i,x+w-skew-i-1,y+h-i-1,tint)
		draw.line(x+w-skew-i-1,y+h-i-1,x+i,y+h-i-1,tint)
		draw.line(x+i,y+h-i-1,x+skew+i,y+i,tint)
	end
end
-- One piece for each thing to look at: empty, green when it works, red when it does not. grow: how much of it is there, 0 to 1
local function gauge(it, x, y, w, h, tint, grow)
	local n = #looks(it)
	if n == 0 then return end
	local gap = h > 8 and 4 or 2
	local one = (w-(n-1)*gap)/n
	for i=1, n do
		local px, m = x+(i-1)*(one+gap), tried(it,i)
		draw.fillrect(px,y,one,h,color.new(6,6,24,230))
		if m > 0 and i <= math.ceil(n*grow) then
			draw.fillrect(px,y,one,h,m == 1 and ui.green or ui.red)
			draw.fillrect(px,y,one,h/3,color.new(255,255,255,90))
		end
		if h > 8 then draw.rect(px,y,one,h,tint) end
	end
end
local function results(it)
	local yes, no = 0, 0
	for i=1, #looks(it) do
		local m = tried(it,i)
		if m == 1 then yes += 1 elseif m == 2 then no += 1 end
	end
	return yes, no, #looks(it)
end

-- Everything that is still to be looked at, one thing under the other
local function checks_page()
	ui.menu(L("Tutte le prove","Every test"),function ()
		local rows = {}
		for n=1, #lab_list() do
			local it = list[n]
			local look = looks(it)
			if #look > 0 then rows[#rows+1] = { head = it.title.."  "..it.v, icon = ICON.log } end
			for i=1, #look do
				local value, tint = verdict(tried(it,i))
				rows[#rows+1] = { text = look[i], value = value, chip = tint, icon = ICON.log, key = L("Segna","Mark"), funct = function () try(it,i) end }
			end
		end
		return rows
	end)
end

local SLOTS, WIDE = 6, 154
local INFO = { x = 478, y = 100, w = 468, h = 256 }
local PIC = { x = 22, y = 106, w = 432, h = 245 }
local function pages()
	local name = L("Laboratorio","The Lab")
	ui.back()
	message_wait()
	local before = onNetGetFile
	onNetGetFile = nil
	if lab_fetch() then list, fresh = nil, nil end
	pictures()
	onNetGetFile = before
	if #lab_list() == 0 then empty_page() return end
	-- the things, then the one that has the tests of all of them
	local last = #list+1
	local scroll, age, beat = newScroll(last,SLOTS), 0, 0
	buttons.interval(10,6)
	local function wide_text(x, y, text, size, tint, width) screen.print(x,y,text,ui.fit_width(text,size,width),tint,0x0,__ALEFT,width) end

	local function big(it, i, t)
		local hex = aura(it,i)
		local tint, light = lighter(hex,0), lighter(hex,0.45)
		-- its picture comes in from the left, with its shadow behind
		local x = math.floor(PIC.x-(1-t)*90)
		draw.fillrect(x-8,PIC.y+8,PIC.w,PIC.h,tint:a(math.floor(70*t)))
		draw.fillrect(x,PIC.y,PIC.w,PIC.h,color.new(6,6,26))
		local path = DIR..it.code.."_"..it.id..".png"
		local pic = it.picture != "" and ui.picture(path,PIC.w,PIC.h)
		if pic then pic:blit(x,PIC.y,math.floor(255*t))
		else screen.print(x+PIC.w/2,PIC.y+70,it.title:sub(1,1):upper(),4,tint,0x0,__ACENTER) end
		for k=0, 2 do draw.rect(x-k,PIC.y-k,PIC.w+k*2,PIC.h+k*2,k == 1 and light or tint) end
		-- what it is
		local I = INFO
		ui.box(I.x,I.y,I.w,I.h)
		local plate = ui.picture(ART.."info.png",I.w,I.h)
		if plate then plate:blit(I.x,I.y) end
		edge(I.x,I.y,I.w,I.h,24,tint,2)
		local left, room = I.x+36, I.w-76
		wide_text(left,I.y+12,it.title,ui.fit(1.6),light,room)
		draw.fillrect(left,I.y+50,math.max(1,math.floor(room*t)),2,tint)
		local what = kind(it)
		local w = screen.textwidth(what,ui.fit(0.75))+16
		draw.fillrect(left,I.y+60,w,22,tint)
		screen.print(left+w/2,I.y+62,what,ui.fit(0.75),color.black,0x0,__ACENTER)
		wide_text(left+w+12,I.y+62,it.v.."   "..it.date,ui.fit(0.75),color.white,room-w-12)
		ui.wrap(left-4,I.y+92,mine(it,it.own,it.text)[1] or "",ui.fit(0.85),ui.text,__ALEFT,room,4)
		local yes, no, all = results(it)
		if all > 0 then
			local text = yes == all and L("AL MASSIMO!!","AT FULL POWER!!") or L("Provate: ","Tested: ")..(yes+no).." / "..all..(no > 0 and L("    non vanno: ","    not working: ")..no or "")
			local label = L("POTENZA","POWER")
			local s = ui.fit(0.75)
			screen.print(left-14,I.y+196,label,s,light,0x0,__ALEFT)
			screen.print(I.x+I.w-44,I.y+196,text,s,yes == all and GOLD or color.white,0x0,__ARIGHT,room-screen.textwidth(label,s)-20)
			gauge(it,left-16,I.y+220,room-6,16,tint,t)
		end
	end

	-- the same place, for the tests of all of them: a table of who stands where
	local function score(t)
		local I, x, y, w, h = INFO, PIC.x, 100, INFO.x+INFO.w-PIC.x, 256
		ui.box(x,y,w,h)
		draw.fillrect(x,y,w,h,color.new(10,10,44,225))
		draw.rect(x,y,w,h,GOLD)
		draw.rect(x+1,y+1,w-2,h-2,GOLD)
		wide_text(x+20,y+12,L("Tutte le prove","Every test"),ui.fit(1.5),GOLD,500)
		local todo = 0
		for i=1, #list do todo += left_of(list[i]) end
		screen.print(x+w-20,y+18,todo == 0 and L("Provato tutto!!","All tested!!") or L("da provare: ","to be tried: ")..todo,ui.fit(0.9),color.white,0x0,__ARIGHT,360)
		local n, first = math.min(#list,5), 1
		for k=1, n do
			local it, ly = list[first+k-1], y+58+(k-1)*38
			local yes, no, all = results(it)
			local tint = lighter(aura(it,first+k-1),0)
			draw.fillrect(x+20,ly+2,6,22,tint)
			wide_text(x+36,ly+2,it.title,ui.fit(0.9),color.white,220)
			gauge(it,x+270,ly+4,math.max(1,math.floor(480*t)),16,tint,t)
			screen.print(x+w-20,ly+3,(yes+no).." / "..all,ui.fit(0.8),ui.text,0x0,__ARIGHT,130)
		end
	end

	local function tile(i, k)
		local on, it = i == scroll.sel, list[i]
		local hop = on and math.floor(3+3*math.sin(beat/9)) or 0
		local x, y = 20+(k-1)*WIDE, 388-hop
		if i > last then	-- nobody here yet
			local plate = ui.picture(ART.."slot.png",150,104)
			if plate then plate:blit(x,y) end
			edge(x,y,150,104,16,ui.line,1)
			screen.print(x+75,y+30,"?",1.8,color.new(96,100,220,110),0x0,__ACENTER)
			return
		end
		local hex = it and aura(it,i) or "FFD640"
		local tint = lighter(hex,0)
		ui.box(x,y,150,104)
		input.row(x,y,150,104,on)
		local plate = ui.picture(ART..(on and "tile_on.png" or "tile.png"),150,104)
		if plate then plate:blit(x,y) end
		if it then
			local pic = it.picture != "" and ui.picture(DIR..it.code.."_"..it.id..".png",112,63)
			if pic then pic:blit(x+19,y+8,on and 255 or 170) else screen.print(x+75,y+20,it.title:sub(1,1):upper(),1.8,tint,0x0,__ACENTER) end
			screen.print(x+70,y+76,it.title,ui.fit_width(it.title,ui.fit(0.7),122),on and color.white or ui.dim,0x0,__ACENTER,122)
			gauge(it,x+14,y+96,112,4,tint,1)
			local _, mark = state_of(it)
			if mark then draw.fillrect(x+122,y+8,12,12,mark) draw.rect(x+121,y+7,14,14,color.black) end
		else
			local todo = 0
			for n=1, #list do todo += left_of(list[n]) end
			screen.print(x+75,y+16,tostring(todo),ui.fit(1.9),GOLD,0x0,__ACENTER)
			local text = L("Tutte le prove","Every test")
			screen.print(x+70,y+76,text,ui.fit_width(text,ui.fit(0.7),122),on and color.white or ui.dim,0x0,__ACENTER,122)
		end
		edge(x,y,150,104,16,on and lighter(hex,0.45) or tint:a(150),on and 3 or 1)
		if on then	-- the hand of the first player
			for n=0, 8 do draw.line(x+75-n,y-6-n,x+75+n,y-6-n,lighter(hex,0.45)) end
		end
	end

	local function paint()
		local i = scroll.sel
		local it = list[i]
		age += 1
		beat += 1
		if ui.still or not ui.anim then age, beat = 99, 0 end
		local t = math.min(age/9,1)
		t = 1-(1-t)*(1-t)
		powerfx.aura(it and aura(it,i) or nil)
		ui.back()
		local logo = ui.picture(ART.."title.png",470,92)
		if logo then logo:blit(8,2) end
		local state, mark = nil, nil
		if it then state, mark = state_of(it) end
		screen.print(936,24,name,1.1,GOLD,0x0,__ARIGHT,420)
		screen.print(936,54,"SPDW Factory   "..(it and i.." / "..#list or #list),0.8,color.white,0x0,__ARIGHT,420)
		if it then big(it,i,t) else score(t) end
		if state then	-- like a stamp on its picture
			local w = screen.textwidth(state,ui.fit(0.85))+24
			draw.fillrect(PIC.x+PIC.w-w,PIC.y+PIC.h-30,w,26,mark)
			screen.print(PIC.x+PIC.w-w/2,PIC.y+PIC.h-27,state,ui.fit(0.85),color.black,0x0,__ACENTER)
		end
		for k=1, SLOTS do tile(scroll.ini+k-1,k) end
		if scroll.ini > 1 then screen.print(4,424,"<",1.2,GOLD,0x0,__ALEFT) end
		if scroll.lim < last then screen.print(956,424,">",1.2,GOLD,0x0,__ARIGHT) end
		ui.footer(it and { {scancel,T("STRING_BACK")}, {saccept,T("RT_OPEN")}, {__TRIANGLE,L("Scheda completa","Whole card")} } or { {scancel,T("STRING_BACK")}, {saccept,T("RT_OPEN")} })
	end
	while true do
		ui.read()
		paint()
		screen.flip()
		local at = scroll.sel
		if ui.up() or buttons.left or buttons.released.l then scroll:up() end
		if ui.down() or buttons.right or buttons.released.r then scroll:down() end
		if scroll.sel != at then age = 0 end
		if ui.cancel() then break end
		local it = list[scroll.sel]
		if buttons.accept then
			if it then page(it) else checks_page() end
			buttons.interval(10,6)
		elseif buttons.released.triangle and it then card(it)
		end
		vol_mp3()
	end
	for i=1, #list do put("seen_"..list[i].id,list[i].code) end
	fresh = nil
end
function lab_page(from)
	local behind = from and from.paint or ui.back
	if ui.opened then ui.opened(L("Laboratorio","The Lab")) end
	wear()
	ride(behind,function () ui.back() bar(L("Laboratorio","The Lab")) end)
	local able, why = pcall(pages)
	local lab_back = ui.back
	undress()
	if not able then error(why,0) end
	ride(lab_back,behind,true)
	ui.picture_forget(ART.."ranch.png",960)
end

-- The thread has another list: the number beside R says so. Nothing here is ever installed by itself
function lab_poll()
	if not lab_open() or not files.exists(UPDATES.."lab.txt") then return end
	files.delete(UPDATES.."lab.txt")
	list, fresh = nil, nil
end

-- The rows for Settings, none while it is closed
function lab_rows(rows)
	if not lab_open() then return end
	rows[#rows+1] = { head = L("Pieno potenziale","Full Potential"), icon = ICON.options }
	rows[#rows+1] = { text = L("Potenziale sbloccato","Potential unleashed"), desc = L("Spento, questa sezione sparisce.","Off, this section goes away."), on = true, funct = function () put("open","0") end }
	rows[#rows+1] = { text = L("Cerca le prove all'avvio","Look for tests at start"), desc = L("Mostra un numero accanto a R. Scaricare e installare resta a mano.","Shows a number beside R. Downloading and installing stay by hand."), on = get("look","1") == "1", funct = function () put("look",get("look","1") == "1" and "0" or "1") end }
	rows[#rows+1] = { text = L("Laboratorio","The Lab"), desc = L("Anteprime e materiale extra. Anche con R nella pagina principale.","Previews and extra material. Also with R on the home page."), value = tostring(#lab_list()), funct = function (_, from) lab_page(from) end }
end
