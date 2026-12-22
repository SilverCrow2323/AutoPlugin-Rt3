--[[
	AutoPlugin Rt - RtLiveArea: pictures of the views, names of the pages, one's own sources for Vita Discover.
	All the options are in Sony's Settings > Theme & Background > Home Screen, added there by the plugin itself
	(source in /rtlivearea). Both write the same file, which the plugin reads again every second.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

local DIR = "ur0:data/rtlivearea/"
local FILE, OFF = DIR.."config.txt", DIR.."disabled"
LIVEAREA_VIEWS = { "vita", "labels", "tidy", "list2", "list1", "hero", "honey", "ring", "cross", "flow", "wheel", "dock", "clock", "stairs", "edges", "wave", "strip", "cards", "tiles", "shelves", "browser" }

-- One value of the file; the last line wins, as in the plugin
function livearea_get(key)
	local value = nil
	for line in ((files.exists(FILE) and files.read(FILE) or "").."\n"):gmatch("(.-)\n") do
		local k, v = line:match("^%s*(%w+)%s*=%s*(.-)%s*$")
		if k == key then value = v end
	end
	return value
end

-- Changes one line and leaves the others as they are. An empty value takes the line away
function livearea_set(key, value)
	files.mkdir(DIR)
	local out = {}
	for line in ((files.exists(FILE) and files.read(FILE) or ""):gsub("\r","").."\n"):gmatch("(.-)\n") do
		if line != "" and line:match("^%s*(%w+)%s*=") != key then out[#out+1] = line end
	end
	if value != "" then out[#out+1] = key.."="..value end
	local text = table.concat(out,"\n").."\n"
	files.write(FILE,text)
	if files.read(FILE) != text then os.message(T("RT_WRITE_FAILED",FILE)) return false end
	return true
end

function livearea_view()
	local v = livearea_get("view")
	for i=1, #LIVEAREA_VIEWS do if LIVEAREA_VIEWS[i] == v then return v end end
	return "labels"
end

local function name(id) return T("RT_LA_"..id:upper()) end

-- The list of the views, with a picture of the one under the cursor
local function views_menu()
	local limit = 9
	local now, scroll = livearea_view(), newScroll(LIVEAREA_VIEWS,limit)
	while LIVEAREA_VIEWS[scroll.sel] != now and scroll:down() do end
	buttons.interval(10,6)
	while true do
		ui.read()
		ui.header(T("RT_LA_VIEW"))
		for i=scroll.ini, scroll.lim do
			local id, y = LIVEAREA_VIEWS[i], 62 + (i-scroll.ini)*44
			ui.row(20,y,410,40,i == scroll.sel)
			if id == now then ui.led(38,y+20,"on") end
			screen.print(56,y+11,name(id),1.0,id == now and ui.cyan or ui.text,0x0,__ALEFT,360)
		end
		local all = limit*44
		draw.fillrect(434,62,4,all,ui.line)
		draw.fillrect(434,62+all*(scroll.ini-1)/#LIVEAREA_VIEWS,4,all*limit/#LIVEAREA_VIEWS,ui.cyan)
		local img = ui.picture("imgs/livearea/"..LIVEAREA_VIEWS[scroll.sel]..".png",480,272)
		draw.fillrect(454,114,484,276,ui.line)
		if img then img:blit(456,116) end
		ui.desc(470,T("RT_LA_VIEW_DESC"))
		ui.footer({ {scancel,T("STRING_BACK")}, {saccept,T("RT_LA_USE")} }, T("STRING_CLOSE"))
		screen.flip()

		if ui.up() then scroll:up() end
		if ui.down() then scroll:down() end
		if buttons.cancel then return end
		if buttons.start then exit_bye_bye() end
		if buttons.accept and livearea_set("view",LIVEAREA_VIEWS[scroll.sel]) then now = LIVEAREA_VIEWS[scroll.sel] end
		vol_mp3()
	end
end

-- 24 bytes at most, without cutting a letter in half
local function short(text)
	local out = ""
	for c in text:gsub("[\r\n=]"," "):gmatch("[%z\1-\127\194-\244][\128-\191]*") do
		if #out + #c > 24 then break end
		out = out..c
	end
	return (out:gsub("^%s+",""):gsub("%s+$",""))
end

local function titles_menu()
	ui.menu(T("RT_LA_TITLES"), function ()
		local items = {}
		for i=1, 10 do
			local now = livearea_get("title"..i) or ""
			items[i] = { text = T("RT_LA_PAGE",i), value = now != "" and now or "-", desc = T("RT_LA_TITLES_DESC"),
				funct = function ()
					local text = osk.init(T("RT_LA_PAGE",i),now,24)
					if text != nil then livearea_set("title"..i,short(text)) end
				end }
		end
		return items
	end)
end

-- Vita Discover: feeds of one's own, "Name|address" a line, six at most
local FEEDS = DIR.."feeds.txt"
function feeds_read()
	local out = {}
	for line in ((files.exists(FEEDS) and files.read(FEEDS) or ""):gsub("\r","").."\n"):gmatch("(.-)\n") do
		local n, url = line:match("^([^#|][^|]*)|(https?://%S+)%s*$")
		if n then out[#out+1] = { name = n, url = url } end
	end
	return out
end
function feeds_write(list)
	files.mkdir(DIR)
	local text = ""
	for i=1, #list do text = text..list[i].name.."|"..list[i].url.."\n" end
	files.write(FEEDS,text)
	if (files.read(FEEDS) or "") != text then os.message(T("RT_WRITE_FAILED",FEEDS)) return false end
	return true
end
-- "site.it/feed" as somebody types it; nil if it can't be an address
function feed_url(text)
	text = (text or ""):gsub("%s","")
	if text != "" and not text:find("://",1,true) then text = "https://"..text end
	return text:match("^https?://[%w%-%.]+%.%w+[%w%p]*$") and not text:find("|",1,true) and #text < 160 and text or nil
end
local function feeds_menu()
	ui.menu("Vita Discover", function ()
		local list, items = feeds_read(), {}
		if #list < 6 then
			items[1] = { text = T("RT_LA_FEED_ADD"), value = #list.." / 6", desc = T("RT_LA_FEED_DESC"), funct = function ()
				local typed = osk.init(T("RT_LA_FEED_URL"),"https://",159)
				if not typed or typed == "" or typed == "https://" then return end
				local url = feed_url(typed)
				if not url then os.message(T("RT_LA_FEED_BAD",typed)) return end
				local n = osk.init(T("RT_LA_FEED_NAME"),url:match("://w*%.?([%w%-%.]+)") or "",23)
				n = short((n or ""):gsub("[|#]"," "))
				if n == "" then return end
				list[#list+1] = { name = n, url = url }
				feeds_write(list)
			end }
		end
		for i=1, #list do
			items[#items+1] = { text = list[i].name, value = T("RT_LINE_DELETE"), desc = list[i].url, funct = function ()
				if os.message(list[i].name.."\n\n"..T("RT_LINE_DELETE").."?",1) == 1 then table.remove(list,i) feeds_write(list) end
			end }
		end
		return items
	end)
end

function livearea_menu()
	ui.menu(T("RT_LA_NAME"), function ()
		local items = {
			{ text = T("RT_LA_VIEW"), value = name(livearea_view()), desc = T("RT_LA_VIEW_DESC"), funct = views_menu },
			{ text = T("RT_LA_TITLES"), desc = T("RT_LA_TITLES_DESC"), funct = titles_menu },
			{ text = "Vita Discover", desc = T("RT_LA_FEED_DESC"), value = #feeds_read().." / 6", funct = feeds_menu },
			{ text = T("RT_LA_SONY"), desc = T("RT_LA_SONY_DESC"), funct = function () os.message(T("RT_LA_SONY_DESC")) end },
		}
		-- The plugin turns itself off after two starts that did not finish
		if files.exists(OFF) then
			table.insert(items,1,{ text = T("RT_LA_STOPPED"), value = T("RT_LA_AGAIN"), tint = ui.red, desc = T("RT_LA_STOPPED_DESC"),
				funct = function () files.delete(OFF) change = true end })
		end
		return items
	end)
end
