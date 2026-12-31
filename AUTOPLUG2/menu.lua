--[[ 
	Autoinstall plugin

	Licensed by Creative Commons Attribution-ShareAlike 4.0
	http://creativecommons.org/licenses/by-sa/4.0/
	
	Dev: TheHeroeGAC
	Designed By Gdljjrod & DevDavisNunez.
	Collaborators: BaltazaR4 & Wzjk.
]]

function menu_gral()

	-- the six places are in scripts/extras/quick.lua, the ways to show them in scripts/homes.lua
	local sel, asked, ticks = 1, false, 0
	local stats = config_stats()
	local fights = stats.errors + stats.conflicts
	local state = {}
	local function look()
		stats = config_stats()
		fights = stats.errors + stats.conflicts
		state.stats, state.fights, state.battery, state.changes, state.disks = stats, fights, care_battery(), #session_changes(), {}
		local mem = am_memories()
		for i=1, #mem do
			local d = os.devinfo(mem[i].name)
			local max = d and tonumber(d.max) or 0
			if max > 0 then state.disks[#state.disks+1] = { name = mem[i].name, free = am_text(mem[i].free), part = (max-mem[i].free)/max } end
		end
	end
	look()
	-- Runs a page. The quick panel of any page leaves it with JUMP, and the place it asks for opens in its stead
	local function run(page, quiet)
		while page do
			local ok, err = xpcall(page, function (e)
				if type(e) != "string" then return e end
				local _, trace = pcall(debug.traceback,e,2)
				return tostring(trace or e)
			end)
			page = nil
			if not ok then
				if err != JUMP then error(err,0) end
				ui.still, ui.main, ui.unsaved, __file = nil, false, nil, ""
				ui.open_forget()
				ui.step()
				buttons.interval(10,6)
				sel = JUMP.go
				page = function () ui.open({ x = 330, y = 230, w = 300, h = 60, paint = ui.back },PLACES[sel].funct) end
			end
		end
		if not quiet then look() end
	end
	home_ready = true

	buttons.interval(10,6)
	-- The back button asks to close only on a home that has been there for a while: whoever presses it more than
	-- once to leave a page has not asked to leave the app
	local calm, refreshed = 45, false
	-- Everything of the page but its buttons: also what is behind a page that opens or closes
	local nw, styled, start_up = 300, 0, true	-- start_up: START has been let go
	home_enter()
	local function scene()
		ui.home_header()

		local news = tonumber(cont_global:get())
		state.news = news
		home_fx(sel)
		home_now().paint(sel, state, function (i, x, y, w, h)
			input.spot(x,y,w,h,function () if i == sel then input.press("accept") else sel = i end end)
		end)
		home_fx(sel,true)

		-- the news, on triangle
		local unread = news_unread()
		nw = screen.textwidth("Rt:Newsletter",ui.fit(0.9))+54+(unread > 0 and 34 or 0)
		draw.fillrect(940-nw,466,nw,34,ui.panel)
		draw.rect(940-nw,466,nw,34,unread > 0 and ui.magenta or ui.line)
		if buttonskey then buttonskey:blitsprite(952-nw,473,__TRIANGLE) end
		screen.print(980-nw,474,"Rt:Newsletter",ui.fit(0.9),ui.text,0x0,__ALEFT)
		input.spot(940-nw,462,nw,42,"triangle")
		if unread > 0 then
			draw.fillrect(904,471,30,24,ui.magenta)
			screen.print(919,475,tostring(unread),ui.fit(0.8),color.black,0x0,__ACENTER)
		end
		local rest = 890-nw
		if lab_open() then
			local n = lab_fresh()
			local lw = 58+(n > 0 and 30 or 0)
			draw.fillrect(928-nw-lw,466,lw,34,ui.panel)
			draw.rect(928-nw-lw,466,lw,34,ui.amber)
			screen.print(942-nw-lw,474,"R",ui.fit(0.9),ui.amber,0x0,__ALEFT)
			screen.print(964-nw-lw,474,n > 0 and "+"..n or "Rt",ui.fit(0.8),n > 0 and ui.magenta or ui.dim,0x0,__ALEFT)
			rest = rest-lw-12
		end
		-- the tiles say what they hold: here only what needs a look
		if fights > 0 then screen.print(24,474,T("RT_CK_FOUND",fights),ui.fit(0.9),ui.red,0x0,__ALEFT,rest)
		elseif news > 0 then screen.print(24,474,T("MENU_PSVITA_CHECK_ONLINE_PLUGINS").."  +"..news,ui.fit(0.9),ui.magenta,0x0,__ALEFT,rest) end
	end
	while true do
		power.tick(0)
		-- the quick panel answers here too, and here it has nothing to leave
		local before = sel
		run(ui.read,true)
		if sel != before then look() calm = 45 end
		if calm > 0 then calm -= 1 end

		local home, news = home_now(), tonumber(cont_global:get())
		home_tick()
		scene()
		-- L: how the page looks. For a moment after a change, the name of the new one
		if styled > 0 then styled -= 1 end
		ui.footer({ {saccept,T("RT_OPEN")}, {scancel,T("STRING_CLOSE")}, {__SQUARE,T("RT_H_UPDATES")} },T("RT_FN"),{ "l", styled > 0 and home_name(home_now().id) or T("RT_HOME_STYLE"), styled > 0 and ui.cyan or nil })
		lab_paint()
		screen.flip()

		ticks = (ticks + 1) % 30
		if ticks == 0 and not lab_typing() then
			if update_works then update_works() end
			update_poll()
			if not refreshed then refreshed = true plugins_refresh() end
			run(feed_poll,true)
			run(news_poll,true)
			lab_poll()
		end

		local sung = lab_keys()
		if sung then start_up = false elseif not buttons.start and not (buttons.held and buttons.held.start) then start_up = true end
		if news > 0 and not asked and __UPDATE == 1 and not lab_typing() then
			asked = true
			run(psvita_plugins_online)
			calm = 45
		end

		sel = home.move(sel)
		if buttons.accept then
			local x, y, w, h = home.rect(sel)
			run(function () ui.open({ x = x, y = y, w = w, h = h, paint = scene },PLACES[sel].funct) end)
			calm = 45
		end
		if buttons.released.triangle then
			run(function () news_page({ x = 940-nw, y = 466, w = nw, h = 34, paint = scene }) end)
			calm = 45
		elseif ui.cancel() and calm == 0 then
			if os.message(T("STRING_CLOSE").."?",1) == 1 then exit_bye_bye() end
			calm = 45
		end
		if buttons.released.square and not lab_typing() then
			run(updates_page)
			calm = 45
		end
		if buttons.start and start_up and not sung then
			start_up = false
			run(function () finder_page("",{ x = 330, y = 230, w = 300, h = 60, paint = scene }) end)
			calm = 45
		end
		if buttons.released.l then
			home_next()
			styled, calm = 90, 45
		end
		if buttons.released.r and lab_open() then
			run(function () lab_page({ x = 640, y = 466, w = 300, h = 34, paint = scene }) end)
			calm = 45
		end
		vol_mp3()
	end
end

menu_gral()
