--[[
	AutoPlugin Rt - one search for the whole app: aims, plugins, apps, games, pages, settings and guides, by name and by
	what they do. START on the home page, or from the quick panel.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

local FILE, KEEP = "ux0:data/AUTOPLUGRT/searches.txt", 6

-- Small letters, and without accents: "velocita" finds "velocità"
local PLAIN = {}
for letters, plain in pairs({ ["à á â ã ä å ą À Á Â Ã Ä Å Ą"] = "a", ["è é ê ë ę È É Ê Ë Ę"] = "e", ["ì í î ï Ì Í Î Ï"] = "i", ["ò ó ô õ ö Ò Ó Ô Õ Ö"] = "o", ["ù ú û ü Ù Ú Û Ü"] = "u",
	["ç ć Ç Ć"] = "c", ["ñ ń Ñ Ń"] = "n", ["ł Ł"] = "l", ["ś Ś"] = "s", ["ź ż Ź Ż"] = "z", ["ß"] = "ss" }) do
	for l in letters:gmatch("%S+") do PLAIN[l] = plain end
end
function plain_text(text)
	return (tostring(text or ""):lower():gsub("[\195-\197][\128-\191]",PLAIN)
		-- Cyrillic: the capitals are 32 places before
		:gsub("\208([\144-\159])",function (c) return "\208"..string.char(c:byte()+32) end)
		:gsub("\208([\160-\175])",function (c) return "\209"..string.char(c:byte()-32) end):gsub("\208\129","\208\181"):gsub("\209\145","\208\181"))
end

-- The pages: key of the name, the function, and other words by which one would look for it
local PAGES = {
	{ "RT_GL", "goals_page", "goal help wizard" }, { "RT_TM", "history_page", "undo backup restore history" }, { "RT_VIEW", "autoplugin" }, { "UNINSTALLP_TITLE", "pluginsmanager", "remove" }, { "RT_APPS_PLUGINS", "installers_page" },
	{ "RT_H_CHECK", "check_menu", "error" }, { "RT_CF", "conflicts_menu", "crash freeze" }, { "RT_PF", "profiles_menu", "backup" }, { "RT_H_CONFIG", "config_menu", "config.txt boot_config.txt" }, { "RT_PS", "zeppelin_menu", "tai zeppelin recovery" },
	{ "RT_APPS", "downloads", "vpk homebrew store" }, { "RT_AM", "app_manager", "bubble bolle vpk delete" }, { "RT_GAMES", "games_menu" }, { "RT_TK_SAVES", "saves_menu", "save backup" },
	{ "PSP", "psp_home", "adrenaline ps1 psx ark" }, { "RT_PSP", "psp_menu", "adrenaline" }, { "RT_ADR", "adrenaline_page" }, { "AdrBubbleBooter", "booter_page", "bubble psp ps1" },
	{ "SD2Vita", "sd2vita", "microsd memory card yamt storagemgr" }, { "RT_CARE_STATE", "state_page", "battery cycles" }, { "RT_CARE_JUNK", "junk_page", "space free" }, { "RT_CLEAN", "cleaner", "space free" }, { "RT_CARE_GUARDS", "guards_page" },
	{ "RT_S_SCREEN", "screen_menu", "sharpscale cpu overclock brightness" }, { "RT_S_START", "startup_menu", "boot logo splash" }, { "RT_QUICKMENU", "quickmenu_editor" }, { "QuickLauncher", "quicklauncher_menu" }, { "RT_TF", "textconfig_menu", "ini txt" }, { "VPN", "vpn_menu", "wireguard" },
	{ "RT_TK_SPEED", "speed_menu", "benchmark sd card" }, { "RT_ZK_REPORT", "zeppelin_report" }, { "RT_TK_LOGS", "logs_menu", "log" }, { "RT_KNOW", "know_menu" }, { "RT_NEWS", "news_page" }, { "RT_H_UPDATES", "updates_page", "update" }, { "RT_NOTES", "notes_menu" }, { "RT_RP", "report_menu", "bug crash" }, { "RT_CR", "credits_menu" }, { "RT_KEYS", "keys_menu", "buttons" },
}
local SETTINGS = { "MENU_SETTINGS_CHANGE_LANGUAGE", "RT_SET_SIZE", "MENU_SETTINGS_CHANGE_FONT", "RT_SET_THEME", "RT_SET_HOME", "RT_HOMEFX", "RT_SET_WAVE", "RT_SFX", "RT_SET_ANIM", "RT_SET_INTRO", "RT_TOUCH", "RT_STICK_L", "RT_STICK_R", "RT_DV_FILTER", "RT_DV_MODEL" }

-- Everything that can be found, in the order of its kinds
local KINDS = { { "RT_GL", "rocket" }, { "RT_W_PLUGINS", "vita" }, { "RT_W_APPS", "tiles" }, { "RT_GAMES", "games" }, { "RT_FN_PAGES", "path" }, { "RT_FN_PSP", "psp" }, { "RT_KNOW", "guide" } }
function finder_index()
	local out = {}
	local function add(kind, title, note, open, words, it)
		local e = it or {}
		e.kind, e.title, e.note, e.open = kind, title, (tostring(note or ""):gsub("%s*\n%s*"," ")), open
		e.t, e.w = plain_text(title), plain_text(e.note.." "..(words or ""))
		out[#out+1] = e
	end
	for i=1, #GOALS do
		local g = GOALS[i]
		add(1,T("RT_GL_"..g.id),T("RT_GL_"..g.id.."_D"),function (from) goal_page(g,from) end,nil,{ pic = "imgs/goals/"..g.id:lower()..".png" })
	end
	for i=1, #plugins do
		local obj = plugins[i]
		if not obj.REMOVE and not lab_hides(obj) then add(2,plugin_title(obj),obj.desc,function (from) plugin_info(obj,from) end,plugin_author(obj).." "..(obj.path or "").." "..(obj.game or "").." "..table.concat(obj.games or {}," "),{ obj = obj, dev = obj.lab }) end
	end
	for i=1, #apps do
		local a = apps[i]
		if not device_hides(a) and not (a.lab and not lab_on()) then add(3,a.name,T(a.desc),function (from) app_card(a,from) end,(a.author or "").." "..a.id,{ app = a, pic = "imgs/apps/"..a.id..".png" }) end
	end
	local list = game.list(__GAME_LIST_APP) or {}
	for i=1, #list do
		local id = list[i].id
		if id and id != os.titleid() then
			local title = (list[i].title or id):gsub("[\r\n]+"," ")
			add(4,title,id,function (from) game_page_of({ id = id, title = title }) end,nil,{ cover = id })
		end
	end
	local function page(name) return function (from) ui.open(from,function () _G[name]() end) end end
	for i=1, #PAGES do
		local p = PAGES[i]
		local text = rawget(LANGUAGE,p[1]) and T(p[1]) or p[1]
		if _G[p[2]] then add(5,text,ui.note_of(text) or rawget(LANGUAGE,p[1].."_D") or rawget(LANGUAGE,p[1].."_DESC") or "",page(p[2]),p[3],{ icon = ui.icon_of(text) }) end
	end
	for i=1, #SETTINGS do
		local text = T(SETTINGS[i])
		add(5,text,T("RT_H_SETTINGS"),function (from) ui.open(from,function () menu_settings(text) end) end,
			(rawget(LANGUAGE,SETTINGS[i].."_DESC") or ""),{ icon = ui.icon_of(text) or ICON.options })
	end
	for i=1, #psp_catalog do local p = psp_catalog[i] add(6,p.name,p.desc,function (from) ui.open(from,function () psp_menu(p.name) end) end,p.file) end
	local shelf = know_list()
	for i=1, #shelf do
		local head = know_head(shelf[i])
		add(7,head.title,head.line,function (from) news_open(i,from,shelf) end,head.text,{ pic = shelf[i].icon })
	end
	return out
end

-- All the words have to be there. First what is called like that, then what does that
function finder_search(index, query)
	local words, found = {}, {}
	for w in plain_text(query):gmatch("%S+") do words[#words+1] = w end
	if #words == 0 then return found end
	for i=1, #index do
		local e, points = index[i], 0
		for k=1, #words do
			local at = e.t:find(words[k],1,true)
			local here = at == 1 and 100 or at and (e.t:sub(at-1,at-1):find("%w") and 40 or 70) or e.w:find(words[k],1,true) and 10 or 0
			if here == 0 then points = 0 break end
			points += here
		end
		if points > 0 and e.t == table.concat(words," ") then points += 100*#words end	-- called exactly like that
		if points > 0 then found[#found+1] = { e = e, points = points/#words, at = i } end
	end
	table.sort(found, function (a, b)
		if a.points != b.points then return a.points > b.points end
		if a.e.kind != b.e.kind then return a.e.kind < b.e.kind end
		return a.at < b.at
	end)
	return found
end
-- The best ones first, then by kind, each with its title
function finder_rows(found)
	local out, used = {}, {}
	for i=1, math.min(#found,3) do
		if found[i].points >= 70 then
			if #out == 0 then out[1] = { head = T("RT_FN_BEST"), icon = ICON.essential } end
			out[#out+1], used[found[i]] = found[i].e, true
		end
	end
	for k=1, #KINDS do
		local first = true
		for i=1, #found do
			local f = found[i]
			if f.e.kind == k and not used[f] then
				if first then out[#out+1] = { head = T(KINDS[k][1]), icon = ICON[KINDS[k][2]] } first = false end
				out[#out+1] = f.e
			end
		end
	end
	return out
end

local function recent()
	local out = {}
	if files.exists(FILE) then for line in ((files.read(FILE) or "").."\n"):gmatch("([^\r\n]+)\n") do if #out < KEEP then out[#out+1] = line end end end
	return out
end
local function remember(text)
	local out, now = { text }, recent()
	for i=1, #now do if plain_text(now[i]) != plain_text(text) and #out < KEEP then out[#out+1] = now[i] end end
	files.write(FILE,table.concat(out,"\n").."\n")
end

function finder_page(query, from)
	if type(query) != "string" then query = "" end	-- a row of a menu gives itself
	local title = T("RT_FN")
	ui.back()
	message_wait()
	local index = finder_index()
	local LIMIT, HIGH = 8, 47
	local rows, scroll, count = {}, nil, 0
	local ask
	local function build()
		if query != "" then
			local found = finder_search(index,query)
			rows, count = finder_rows(found), #found
		else
			rows, count = {}, 0
			local old = recent()
			if #old > 0 then rows[1] = { head = T("RT_FN_OLD"), icon = ICON.log } end
			for i=1, #old do rows[#rows+1] = { title = old[i], word = true, icon = ICON.search } end
			rows[#rows+1] = { head = T("RT_FN_TRY"), icon = ICON.essential }
			for w in T("RT_FN_WORDS"):gmatch("[^,]+") do rows[#rows+1] = { title = w:gsub("^%s+",""), word = true, icon = ICON.search } end
		end
		scroll = newScroll(rows,LIMIT)
	end
	local function take(text)
		text = (text or ""):gsub("[\r\n]+"," "):gsub("^%s+",""):gsub("%s+$","")
		if text == "" then return end
		query = text
		build()
		if count > 0 then remember(query) end
	end
	ask = function ()
		local text = osk.init(title,query,40)
		buttons.interval(10,6)
		if text then take(text) end
	end
	local tick = 0
	local function paint()
		ui.header(title,query != "" and tostring(count) or nil)
		-- the line where one writes
		draw.fillrect(20,54,920,40,color.new(6,12,24,220))
		draw.rect(20,54,920,40,ui.cyan)
		if ui.small then ui.small:blitsprite(30,60,ICON.search) end
		screen.print(70,63,query != "" and query or T("RT_FN_HINT"),ui.fit(1.05),query != "" and ui.text or ui.dim,0x0,__ALEFT,830)
		if query != "" and tick % 60 < 34 then draw.fillrect(math.min(74+screen.textwidth(query,ui.fit(1.05)),904),62,2,24,ui.cyan) end
		input.spot(20,54,920,40,"square")
		draw.fillrect(20,102,920,LIMIT*HIGH+4,ui.panel)
		for i=scroll.ini, scroll.lim do
			local it, y = rows[i], 104+(i-scroll.ini)*HIGH
			if it and it.head then ui.section(20,y+6,920,HIGH-10,it)
			elseif it then
				local on = i == scroll.sel
				ui.row(20,y,920,HIGH-4,on)
				local pic = it.pic and ui.picture(it.pic,34,34) or it.cover and game_cover(it.cover,34)
				if pic then pic:blit(36,y+5)
				elseif it.obj then ui.led(53,y+21,plugin_look(it.obj))
				elseif ui.small then ui.small:blitsprite(39,y+8,it.icon or ICON[KINDS[it.kind][2]]) end
				local state, tint
				if it.obj and plugin_look(it.obj) != "off" then state, tint = state_text(plugin_look(it.obj)) elseif it.app and game.exists(it.app.id) then state, tint = T("RT_GL_THERE"), ui.green end
				local cw = state and ui.chip(930,y+11,state,0.7,tint,170)+10 or 0
				if it.word then screen.print(84,y+11,it.title,ui.fit(1.0),on and ui.cyan or ui.text,0x0,__ALEFT,840)
				else
					ui.titled(84,y+2,it.title,ui.fit(1.0),on and ui.cyan or ui.text,840-cw,it.dev)
					screen.print(84,y+25,it.note,ui.fit(0.7),ui.dim,0x0,__ALEFT,840-cw)
				end
			end
		end
		ui.scrollbar(104,LIMIT*HIGH,scroll,LIMIT)
		if #rows == 0 then
			screen.print(480,250,T("RT_FN_NONE",query),ui.fit(1.0),ui.text,0x0,__ACENTER,880)
			screen.print(480,284,T("RT_FN_NONE_D"),ui.fit(0.85),ui.dim,0x0,__ACENTER,880)
		end
		ui.footer({ {scancel,T("STRING_BACK")}, {saccept,T("RT_OPEN")}, {__SQUARE,T("RT_FN_WRITE")} })
	end
	if query != "" then take(query) else build() end
	if from and from.paint then ui.zoom(from,title) end
	if query == "" then
		paint()
		screen.flip()
		ask()
	end
	buttons.interval(10,6)
	while true do
		tick += 1
		ui.read()
		paint()
		screen.flip()
		if #rows > 0 then
			if ui.up() then scroll:up() end
			if ui.down() then scroll:down() end
			if buttons.released.l then for _=1, LIMIT-1 do scroll:up() end elseif buttons.released.r then for _=1, LIMIT-1 do scroll:down() end end
		end
		if ui.cancel() then break end
		if buttons.released.square then ask()
		elseif buttons.accept and rows[scroll.sel] and not rows[scroll.sel].head then
			local it = rows[scroll.sel]
			if it.word then take(it.title)
			else
				it.open({ x = 20, y = 104+(scroll.sel-scroll.ini)*HIGH, w = 920, h = HIGH-4, paint = paint })
				buttons.interval(10,6)
			end
		end
		vol_mp3()
	end
	if from and from.paint then ui.zoom(from,title,true) end
end
