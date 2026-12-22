--[[
	AutoPlugin Rt - credits: everybody whose work is in here, each with a card, a link and its QR code.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

dofile("plugins/credits.lua")

local function plain(name) return (name:lower():gsub("[^%w]","")) end

-- The page of a person when the link is theirs, otherwise the project
local function page_of(name, url)
	if not url then return nil end
	local host, who = url:match("^(https://[^/]+/)([^/]+)")
	if who and plain(who):find(plain(name),1,true) then return host..who end
	return url
end

-- Authors of plugins and apps: { name, works = { ... }, link }
function credits_authors()
	local out, by = {}, {}
	local function add(names, work, url)
		names = names:gsub("%b()",""):gsub("%b[]","")
		for name in (names:gsub("%s+&%s+","/"):gsub(",","/").."/"):gmatch("%s*(.-)%s*/") do
			if name != "" then
				name = CREDITS_SAME[name:lower()] or name
				local a = by[name:lower()]
				if not a then a = { name = name, works = {} } by[name:lower()] = a out[#out+1] = a end
				a.works[#a.works+1] = work
				local link = page_of(name, url)
				-- a page of theirs is better than one of a project
				if link and (not a.link or (#link < #a.link and link:match("^https://[^/]+/[^/]+$"))) then a.link = link end
			end
		end
	end
	local lists = { plugins, psp_catalog or {} }
	for l=1, #lists do
		for i=1, #lists[l] do
			local who = plugin_author(lists[l][i])
			if who != "" then add(who, plugin_title(lists[l][i]), plugin_repo(lists[l][i])) end
		end
	end
	for i=1, #apps do add(apps[i].author, apps[i].name, "https://github.com/"..apps[i].repo) end
	table.sort(out, function (a,b) return a.name:lower() < b.name:lower() end)
	return out
end

local CARD = { x = 130, y = 62, w = 700, h = 420, tx = 246, ty = 88, ts = 1.5 }

-- p: { name, role, link, works }
function credits_card(p, from)
	local before = ui.still
	ui.still = true
	from = from or { x = 330, y = 250, w = 300, h = 40, paint = ui.back }
	ui.zoom(from, p.name, false, CARD)
	local code = qr_of(p.link)
	local x, y, w, h = CARD.x, CARD.y, CARD.w, CARD.h
	local text = p.works and #p.works > 0 and table.concat(p.works,", ") or p.text or T("RT_CR_THANKS")
	buttons.interval(10,6)
	while true do
		ui.read()
		from.paint()
		draw.fillrect(0,0,960,544,color.new(0,0,0,120))
		draw.fillrect(x,y,w,h,color.new(8,14,28,250))
		ui.frame(x,y,w,h,ui.cyan)
		if ui.puzzle then ui.puzzle:blit(x+12,y+10) end
		screen.print(x+116,y+26,p.name,ui.fit_width(p.name,1.5,w-136),ui.text,0x0,__ALEFT,w-136)
		screen.print(x+116,y+66,p.role or "",0.95,ui.cyan,0x0,__ALEFT,w-136)
		draw.fillrect(x+16,y+108,w-32,1,ui.line)
		local side = 0
		if code then side = qr_draw(code,x+w-226,y+122,210) + 20 end
		ui.wrap(x+20,y+124,text,0.9,ui.green,__ALEFT,w-40-side,math.floor(210/(19*ui.size/100)))
		if p.link then ui.wrap(x+20,y+h-78,p.link,0.85,ui.dim,__ALEFT,w-40-side,2) end
		draw_keys({ {scancel,T("STRING_BACK")} },x+16,y+h-32)
		screen.flip()
		if buttons.cancel or buttons.accept then
			ui.zoom(from, p.name, true, CARD)
			ui.still = before
			return
		end
		vol_mp3()
	end
end

function credits_menu()
	ui.back()
	message_wait()
	local authors = credits_authors()
	local items = { { text = "AutoPlugin Rt:3rd", value = APP_RELEASE, desc = T("RT_CR_APP"), person = { name = "AutoPlugin Rt:3rd", role = APP_RELEASE, text = T("RT_CR_ABOUT"), link = "https://github.com/"..APP_REPO.."/"..APP_PROJECT } } }
	local function role(r) return r:sub(1,3) == "RT_" and T(r) or r end
	for g=1, #CREDITS do
		items[#items+1] = { head = CREDITS[g].head:sub(1,3) == "RT_" and T(CREDITS[g].head) or CREDITS[g].head }
		for i=1, #CREDITS[g].people do
			local p = CREDITS[g].people[i]
			items[#items+1] = { text = p.name, value = role(p.role), desc = p.link, person = { name = p.name, role = role(p.role), link = p.link } }
		end
	end
	items[#items+1] = { head = T("RT_CR_AUTHORS") }
	for i=1, #authors do
		local a = authors[i]
		items[#items+1] = { text = a.name, value = #a.works == 1 and a.works[1] or tostring(#a.works), desc = table.concat(a.works,", "), person = { name = a.name, role = T("RT_CR_WORKS",#a.works), works = a.works, link = a.link } }
	end
	for i=1, #items do if items[i].person then items[i].funct = function (it, from) credits_card(it.person, from) end end end
	ui.menu(T("RT_CR"), items)
end
