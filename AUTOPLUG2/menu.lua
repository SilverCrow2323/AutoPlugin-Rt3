--[[ 
	Autoinstall plugin

	Licensed by Creative Commons Attribution-ShareAlike 4.0
	http://creativecommons.org/licenses/by-sa/4.0/
	
	Dev: TheHeroeGAC
	Designed By Gdljjrod & DevDavisNunez.
	Collaborators: BaltazaR4 & Wzjk.
]]

function menu_gral()

	-- icon: position in imgs/tiles.png; small: the one of the looks with a list
	local tiles = {
		{ text = "RT_PLUGINS",		desc = "RT_PLUGINS_DESC",	icon = 0, small = ICON.games, funct = plugins_menu },
		{ text = "RT_GAMES",		desc = "RT_GAMES_DESC",		icon = 1, small = ICON.controls, funct = games_menu },
		{ text = "RT_PSP",			desc = "RT_PSP_DESC",		icon = 2, small = ICON.disc, funct = psp_menu },
		{ text = "RT_APPGAMES",		desc = "RT_APPGAMES_DESC",	icon = 8, small = ICON.files, funct = apps_menu },
		{ text = "MENU_SETTINGS",	desc = "RT_SETTINGS_DESC",	icon = 7, small = ICON.system, funct = menu_settings },
	}
	-- the first one holds the most: twice as wide
	local places = { {20,80,610}, {640,80,300}, {20,214,300}, {330,214,300}, {640,214,300} }
	local go_up, go_down = { 1, 2, 1, 1, 2 }, { 3, 5, 3, 4, 5 }
	local sel, asked, ticks = 1, false, 0
	local stats = config_stats()
	local fights = stats.errors + stats.conflicts

	buttons.interval(10,6)
	-- The back button asks to close only on a home that has been there for a while: whoever presses it more than
	-- once to leave a page has not asked to leave the app
	local calm, refreshed = 45, false
	while true do
		power.tick(0)
		ui.read()
		if calm > 0 then calm -= 1 end

		ui.home_header("v"..APP_RELEASE, hw.model().."   "..__VERSION)

		local news = tonumber(cont_global:get())
		if ui.layout == "list" then
			for i=1, #tiles do
				local y = 80 + (i-1)*76
				ui.row(20,y,590,66,i == sel)
				if ui.small then ui.small:blitsprite(38,y+19,tiles[i].small) end
				screen.print(84,y+12,T(tiles[i].text),ui.fit(1.1),i == sel and ui.cyan or ui.text,0x0,__ALEFT,430)
				screen.print(84,y+39,T(tiles[i].desc),ui.fit(0.75),ui.dim,0x0,__ALEFT,510)
				if i == 1 and fights > 0 then screen.print(596,y+14,"! "..fights,0.9,ui.red,0x0,__ARIGHT) end
				if i == 1 and news > 0 then screen.print(fights > 0 and 540 or 596,y+14,"+"..news,0.9,ui.magenta,0x0,__ARIGHT) end
			end
			status_panel(stats,626,80,314,377,true)
		else
			for i=1, #tiles do
				local x, y, w = places[i][1], places[i][2], places[i][3]
				draw.fillrect(x,y,w,126,ui.panel)
				if i == sel then
					draw.fillrect(x,y,w,126,ui.sel)
					ui.frame(x,y,w,126,ui.cyan)
					draw.fillrect(x,y+122,w,4,ui.cyan)
				else ui.frame(x,y,w,126,ui.line) end
				if ui.icons then ui.icons:blitsprite(x+12,y+12,tiles[i].icon) end
				screen.print(x+88,y+34,T(tiles[i].text),ui.fit_width(T(tiles[i].text),1.05,w-100),i == sel and ui.cyan or ui.text,0x0,__ALEFT,w-100)
				ui.wrap(x+16,y+82,T(tiles[i].desc),ui.fit(0.75),ui.dim,__ALEFT,w-28,2)
				local bx = x+w-42
				local function badge(n, tint)
					if i > 1 or n == 0 then return end
					draw.fillrect(bx,y+8,34,24,tint)
					screen.print(bx+17,y+12,tostring(n),0.8,ui.text,0x0,__ACENTER)
					bx = bx - 40
				end
				badge(fights,ui.red)
				badge(news,ui.magenta)
			end
			status_panel(stats,20,350,920,110)
		end

		-- the news, on triangle
		local unread = news_unread()
		local nw = screen.textwidth("Rt:Newsletter",ui.fit(0.9))+54+(unread > 0 and 34 or 0)
		draw.fillrect(940-nw,466,nw,34,ui.panel)
		draw.rect(940-nw,466,nw,34,unread > 0 and ui.magenta or ui.line)
		if buttonskey then buttonskey:blitsprite(952-nw,473,__TRIANGLE) end
		screen.print(980-nw,474,"Rt:Newsletter",ui.fit(0.9),ui.text,0x0,__ALEFT)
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
		ui.footer({ {saccept,T("RT_OPEN")}, {scancel,T("STRING_CLOSE")} })
		lab_paint()
		screen.flip()

		ticks = (ticks + 1) % 30
		if ticks == 0 then
			if update_works then update_works() end
			update_poll()
			if not refreshed then refreshed = true plugins_refresh() end
			news_poll()
			lab_poll()
		end

		local opened = lab_keys()
		if news > 0 and not asked and __UPDATE == 1 then
			asked = true
			psvita_plugins_online()
			calm = 45
		end

		if ui.layout == "list" then
			if ui.up() then sel = sel > 1 and sel-1 or #tiles end
			if ui.down() then sel = sel < #tiles and sel+1 or 1 end
		else
			if buttons.left then sel = sel > 1 and sel-1 or #tiles end
			if buttons.right then sel = sel < #tiles and sel+1 or 1 end
			if ui.up() then sel = go_up[sel] end
			if ui.down() then sel = go_down[sel] end
		end
		if buttons.accept then 
			tiles[sel].funct({ x = 330, y = 230, w = 300, h = 60, paint = ui.back })
			stats = config_stats()
			fights = stats.errors + stats.conflicts
			calm = 45
		end
		if buttons.released.triangle then
			news_page({ x = 940-nw, y = 466, w = nw, h = 34, paint = ui.back })
			calm = 45
		elseif ui.cancel() and calm == 0 then
			if os.message(T("STRING_CLOSE").."?",1) == 1 then exit_bye_bye() end
			calm = 45
		end
		if buttons.released.r and lab_open() then
			lab_page({ x = 640, y = 466, w = 300, h = 34, paint = ui.back })
			calm = 45
		end
		if buttons.start and not opened then exit_bye_bye() end
		vol_mp3()
	end
end

menu_gral()
