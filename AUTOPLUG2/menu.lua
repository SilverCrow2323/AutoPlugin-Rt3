--[[ 
	Autoinstall plugin

	Licensed by Creative Commons Attribution-ShareAlike 4.0
	http://creativecommons.org/licenses/by-sa/4.0/
	
	Dev: TheHeroeGAC
	Designed By Gdljjrod & DevDavisNunez.
	Collaborators: BaltazaR4 & Wzjk.
]]

function menu_gral()

	-- icon: position in imgs/tiles.png
	local tiles = {
		{ text = "RT_H_PLUGINS",	desc = "RT_H_PLUGINS_D",	icon = 0, funct = plugins_menu },
		{ text = "RT_H_APPS",		desc = "RT_H_APPS_D",		icon = 8, funct = apps_menu },
		{ text = "RT_H_GAMES",		desc = "RT_GAMES_DESC",		icon = 1, funct = games_menu },
		{ text = "PSP",				desc = "RT_H_PSP_D",		icon = 2, funct = psp_home },
		{ text = "RT_H_CONSOLE",	desc = "RT_H_CONSOLE_D",	icon = 6, funct = console_menu },
		{ text = "RT_H_SETTINGS",	desc = "RT_H_SETTINGS_D",	icon = 7, funct = menu_settings },
	}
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

		ui.home_header()

		local news = tonumber(cont_global:get())
		for i=1, #tiles do
			local x, y, w = 20+(i-1)%3*310, i > 3 and 214 or 80, 300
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
		if ticks == 0 and not lab_typing() then
			if update_works then update_works() end
			update_poll()
			if not refreshed then refreshed = true plugins_refresh() end
			news_poll()
			lab_poll()
		end

		lab_keys()
		if news > 0 and not asked and __UPDATE == 1 and not lab_typing() then
			asked = true
			psvita_plugins_online()
			calm = 45
		end

		if buttons.left then sel = sel > 1 and sel-1 or #tiles end
		if buttons.right then sel = sel < #tiles and sel+1 or 1 end
		if ui.up() or ui.down() then sel = (sel+2) % 6 + 1 end
		if buttons.accept then 
			tiles[sel].funct({ x = 20+(sel-1)%3*310, y = sel > 3 and 214 or 80, w = 300, h = 126, paint = ui.back })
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
		-- Start does nothing here: it closes the app from the other pages, and here the back button does
		vol_mp3()
	end
end

menu_gral()
