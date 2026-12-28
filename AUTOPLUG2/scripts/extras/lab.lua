--[[
	AutoPlugin Rt - what is still on the workbench, for who has it open.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
	list.txt, one record a thing. Only read, never run:
	@id|code|version|date|picture|KEY of the plugin it takes the place of|title
	=text		=it text		+file|bytes|crc32|folder it goes to		#SECTION|line of config.txt
]]
LAB_REPO = "SilverCrow2323/spdw-lab"
local DIR = "ux0:data/AUTOPLUGRT/lab/"
local INI = "ux0:data/AUTOPLUGRT/config.ini"
local PLACES = { "ur0:tai/", "ur0:data/", "ux0:data/" }
local function url_of(name) return "https://raw.githubusercontent.com/"..LAB_REPO.."/main/"..name end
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

function lab_read(text)
	local list, it = {}, nil
	for line in ((text or "").."\n"):gmatch("(.-)\r?\n") do
		local sign, rest = line:sub(1,1), line:sub(2)
		if sign == "@" then
			local id, code, v, date, pic, key, title = rest:match("^([%w%-]+)|(%d+)|([^|]*)|([%d%-]*)|([%w%-_%./]*)|([%w_]*)|(.+)$")
			it = id and { id = id, code = tonumber(code), v = v, date = date, picture = pic, key = key, title = title, text = {}, own = {}, files = {}, lines = {} } or nil
			if it then list[#list+1] = it end
		elseif it and sign == "=" then
			local own = rest:match("^it (.*)$")
			if own then it.own[#it.own+1] = own else it.text[#it.text+1] = rest end
		elseif it and sign == "+" then
			local name, size, crc, to = rest:match("^([%w%-_%./]+)|(%d+)|(%x+)|(.+)$")
			local good = false
			for i=1, #PLACES do if to and to:sub(1,#PLACES[i]) == PLACES[i] then good = true end end
			if good and not rest:find("..",1,true) and to:sub(-1) == "/" then it.files[#it.files+1] = { name = name, size = tonumber(size), crc = crc:upper(), to = to }
			else it.bad = true end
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
	files.delete(DIR.."new")
	local res = http.download(url_of("list.txt"),DIR.."new")
	local text = res and res.headers and res.headers.status_code == 200 and whole(DIR.."new") or ""
	files.delete(DIR.."new")
	if #lab_read(text) == 0 or text == whole(DIR.."list.txt") then return false end
	local fp = io.open(DIR.."list.txt","wb")
	if not fp then return false end
	fp:write(text)
	fp:close()
	return true
end
if not ui then return end	-- the thread needs no more than this

local function L(it, en) return __LANG == "ITALIAN" and it or en end
local GOLD, FIRE = color.new(255,214,64), color.new(255,120,16)
local list = nil
function lab_list()
	if not list then list = lab_read(whole(DIR.."list.txt")) end
	return list
end
-- 0 when it is not on the console, or something else has been put over it
function lab_has(it)
	if it.has then return it.has end
	local code, first = tonumber(get("has_"..it.id,"0")) or 0, get("file_"..it.id)
	local path, size = first:match("^(.*)|(%d+)$")
	it.has = code > 0 and path and files.exists(path) and file_size(path) == tonumber(size) and code or 0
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
local function sing() -- also when the sounds are off
	pcall(function ()
		voice = voice or sound.load("resources/sfx/up.wav")
		voice:vol(85)
		voice:play(3)
	end)
end
-- From the home page, once a frame. True when this frame's button was the last of the row
function lab_keys()
	for name, n in pairs(STEPS) do
		if buttons[name] then
			last[#last+1] = n
			if #last > 9 then table.remove(last,1) end
			if #last == 9 and sum() == LAB_SUM then
				last = {}
				put("open","1")
				since = 0
				list, fresh = nil, nil
				sing()
				return true
			end
			return false
		end
	end
	return false
end
LAB_SUM = 441649

-- The panel at the top right: in from the side, a while there, out again
local LONG = 210
function lab_paint()
	if not since then return end
	since += 1
	if since > LONG then since = nil return end
	local w, h, y = 430, 92, 62
	local go = math.min(since/12,1,(LONG-since)/12)
	local x = math.floor(960-(w+16)*go)
	local beat = 0.5+0.5*math.sin(since*0.45)
	ui.box(x,y,w,h)
	for i=1, 4 do	-- an aura that breathes
		local r = i*4+math.floor(beat*6)
		draw.rect(x-r,y-r,w+r*2,h+r*2,color.new(255,190-i*28,24,150-i*30))
	end
	draw.gradrect(x,y,w,h,color.new(70,24,0),color.new(20,8,0),color.new(110,46,0),color.new(24,8,0))
	draw.fillrect(x,y,6,h,GOLD)
	draw.rect(x,y,w,h,beat > 0.5 and GOLD or FIRE)
	-- sparks along the edge, always the same ones for the same frame
	for i=1, 7 do
		local sx = x+(since*(5+i)+i*61) % w
		local top = i % 2 == 0
		draw.line(sx,top and y or y+h,sx+7,top and y-9 or y+h+9,GOLD)
		draw.line(sx+7,top and y-9 or y+h+9,sx+3,top and y-15 or y+h+15,GOLD)
	end
	local title = L("PIENO POTENZIALE SBLOCCATO!!","FULL POTENTIAL UNLEASHED!!")
	screen.print(x+26,y+18,title,ui.fit_width(title,1.3,w-44),FIRE,0x0,__ALEFT,w-36)	-- its glow
	screen.print(x+24,y+16,title,ui.fit_width(title,1.3,w-44),GOLD,0x0,__ALEFT,w-36)
	local under = L("Livello fuori scala!  Premi R","Off the scale!  Press R")
	screen.print(x+24,y+56,under,ui.fit_width(under,0.9,w-40),ui.text,0x0,__ALEFT,w-36)
end

---------------------------------------------------------------- installing
local function said(it, text) os.message(it.title.."  "..it.v.."\n\n"..text) end
-- All the files first, each one checked, and only then the console is touched
function lab_install(it)
	if it.bad then said(it,L("Questa scheda ha bisogno di una versione più nuova dell'app.","This one needs a newer version of the app.")) return false end
	if not wlan.isconnected() then os.message(T("UPDATE_WIFI_IS_ON")) return false end
	local tmp = DIR.."tmp/"
	files.delete(tmp)
	files.mkdir(tmp)
	local bad = nil
	for i=1, #it.files do
		local f = it.files[i]
		local name = files.nopath(f.name)
		ui.back()
		ui.wait(it.title,name,(i-1)/#it.files)
		local ok = http_file(url_of(f.name),tmp..name) and file_size(tmp..name) == f.size
		local able, crc = pcall(files.crc32,tmp..name)
		if ok and able and crc and type(crc) == "number" and string.format("%08X",crc % 4294967296) != f.crc then ok = false end
		if not ok then bad = name break end
	end
	for i=1, #it.files do
		if bad then break end
		local name = files.nopath(it.files[i].name)
		if not put_file(tmp..name,it.files[i].to) then bad = name end
	end
	files.delete(tmp)
	if bad then said(it,L("Non riuscito: ","It did not work: ")..bad) return false end
	for i=1, #it.lines do plugin_put_line(it.lines[i].section,it.lines[i].path) end
	if #it.lines > 0 then tai.sync() change = true end
	local first = it.files[1]
	if first then put("file_"..it.id,first.to..files.nopath(first.name).."|"..first.size) end
	put("has_"..it.id,it.code)
	it.has = nil
	put("seen_"..it.id,it.code)
	fresh = nil
	for i=1, #plugins do if plugins[i].KEY == it.key then plugin_mark(plugins[i]) end end	-- an update of the app leaves it there, until the plugin itself is newer
	return true
end
local function usual(it)
	for i=1, #plugins do if it.key != "" and plugins[i].KEY == it.key then return plugins[i] end end
end
function lab_remove(it)
	local obj, keep = usual(it), {}
	local need = obj and needed_files(obj) or {}
	for i=1, #need do keep[need[i]:lower()] = true end
	for i=1, #it.files do
		local name = files.nopath(it.files[i].name)
		if not keep[name:lower()] then
			remove_line(name)
			files.delete(it.files[i].to..name)
		end
	end
	put("has_"..it.id,"0")
	it.has = nil
	fresh = nil
	change = true
	if not obj then tai.sync() return true end
	drop_plugin_assets(obj)
	return plugins_installation(obj,{ quiet = true, app = false })
end

local function page(it, from)
	ui.menu(it.title.."  "..it.v,function ()
		local has, rows = lab_has(it), {}
		if has < it.code then
			rows[#rows+1] = { text = has > 0 and L("Aggiorna","Update") or L("Installa","Install"), tint = ui.cyan, icon = ICON.install, desc = L("È una prova: può non funzionare. Dopo, da qui si torna alla versione normale.","It is a test: it may not work. Afterwards you can go back from here."), funct = function ()
				if os.message(it.title.."  "..it.v.."\n\n"..L("È una versione di prova. Installarla?","This is a test version. Install it?"),1) == 1 and lab_install(it) then said(it,L("Installato. Riavvia la Vita quando esci dall'app.","Installed. Restart the Vita when you leave the app.")) end
			end }
		else rows[#rows+1] = { text = L("Installato","Installed"), icon = ICON.install, tint = ui.green, desc = it.v } end
		if has > 0 then
			rows[#rows+1] = { text = usual(it) and L("Torna alla versione normale","Back to the normal version") or L("Togli","Remove"), icon = ICON.install, desc = usual(it) and plugin_title(usual(it)).."  "..(usual(it).v or "") or nil, funct = function ()
				if os.message(it.title.."?",1) != 1 then return end
				said(it,lab_remove(it) and L("Fatto. Riavvia la Vita.","Done. Restart the Vita.") or L("Non riuscito.","It did not work."))
			end }
		end
		local text = __LANG == "ITALIAN" and #it.own > 0 and it.own or it.text
		for i=1, #text do rows[#rows+1] = { text = text[i], icon = ICON.log, tint = ui.dim, desc = nil } end
		return rows
	end)
end

local function picture(it)
	if it.picture == "" then return nil end
	return ui.picture(DIR..it.code.."_"..it.id..".png",180,102) or ui.picture("imgs/nocover.png",102,102)
end
local function pictures()
	for i=1, #lab_list() do
		local it = list[i]
		local path = DIR..it.code.."_"..it.id..".png"
		if it.picture != "" and wlan.isconnected() and not files.exists(path) then
			http_file(url_of(it.picture),path)
			ui.picture_forget(path,180)
		end
	end
end
function lab_page(from)
	local name = L("Laboratorio","The Lab")
	if from and from.paint then ui.zoom(from,name) end
	ui.back()
	message_wait()
	local before = onNetGetFile
	onNetGetFile = nil
	if lab_fetch() then list, fresh = nil, nil end
	pictures()
	onNetGetFile = before
	if #lab_list() == 0 then os.message(L("Per ora qui non c'è niente.","Nothing here yet.")) return end
	local limit, scroll = 3, newScroll(lab_list(),3)
	buttons.interval(10,6)
	local function paint()
		ui.header(name,scroll.sel.." / "..#list)
		for i=scroll.ini, scroll.lim do
			local it = list[i]
			if it then
				local y, on = 58+(i-scroll.ini)*146, i == scroll.sel
				draw.fillrect(20,y,908,138,on and ui.sel or ui.panel)
				ui.frame(20,y,908,138,on and GOLD or ui.line)
				local pic = picture(it)
				if pic then pic:blit(34,y+18) end
				local has = lab_has(it)
				local state = due(it) and T("RT_TO_UPDATE") or has > 0 and L("Installato","Installed") or (tonumber(get("seen_"..it.id,"0")) or 0) < it.code and T("RT_NEWS_NEW") or ""
				local sw = state != "" and screen.textwidth(state,0.75)+20 or 0
				if sw > 0 then
					draw.fillrect(916-sw,y+12,sw,22,due(it) and GOLD or has > 0 and ui.green or ui.magenta)
					screen.print(916-sw/2,y+15,state,0.75,color.black,0x0,__ACENTER)
				end
				screen.print(232,y+12,it.title,ui.fit_width(it.title,1.15,660-sw),on and GOLD or ui.text,0x0,__ALEFT,660-sw)
				screen.print(232,y+42,it.v.."   "..it.date,ui.fit(0.8),ui.cyan,0x0,__ALEFT,660)
				local text = __LANG == "ITALIAN" and #it.own > 0 and it.own or it.text
				ui.wrap(232,y+70,text[1] or "",ui.fit(0.85),ui.text,__ALEFT,670,2)
			end
		end
		ui.scrollbar(58,limit*146,scroll,limit)
		ui.footer({ {scancel,T("STRING_BACK")}, {saccept,T("RT_OPEN")} },T("STRING_CLOSE"))
	end
	while true do
		ui.read()
		paint()
		screen.flip()
		if ui.up() then scroll:up() end
		if ui.down() then scroll:down() end
		if ui.cancel() then break end
		if buttons.start then exit_bye_bye() end
		if buttons.accept and list[scroll.sel] then
			page(list[scroll.sel])
			buttons.interval(10,6)
		end
		vol_mp3()
	end
	for i=1, #list do put("seen_"..list[i].id,list[i].code) end
	fresh = nil
end

-- The thread has another list: those already on the console are offered, as for any plugin
function lab_poll()
	if not lab_open() or not files.exists(UPDATES.."lab.txt") then return end
	files.delete(UPDATES.."lab.txt")
	list, fresh = nil, nil
	for i=1, #lab_list() do
		local it = list[i]
		if due(it) and os.message(T("HUB_UPDATE_INSTALLED",1).."\n\n"..it.title.."  "..it.v,1) == 1 and lab_install(it) then
			said(it,L("Installato. Riavvia la Vita quando esci dall'app.","Installed. Restart the Vita when you leave the app."))
		end
	end
end

-- The rows for Settings & About, none while it is closed
function lab_rows(rows)
	if not lab_open() then return end
	rows[#rows+1] = { head = L("Pieno potenziale","Full Potential"), icon = ICON.options }
	rows[#rows+1] = { text = L("Potenziale sbloccato","Potential unleashed"), desc = L("Spento, questa sezione sparisce.","Off, this section goes away."), on = true, funct = function () put("open","0") end }
	rows[#rows+1] = { text = L("Cerca le prove all'avvio","Look for tests at start"), desc = L("Avvisa quando c'è una prova nuova di quelle installate.","Says when one of those installed has a newer test."), on = get("look","1") == "1", funct = function () put("look",get("look","1") == "1" and "0" or "1") end }
	rows[#rows+1] = { text = L("Laboratorio","The Lab"), desc = L("Anteprime e materiale extra. Anche con R nella pagina principale.","Previews and extra material. Also with R on the home page."), value = tostring(#lab_list()), funct = function (_, from) lab_page(from) end }
end
