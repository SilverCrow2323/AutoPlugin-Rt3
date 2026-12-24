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
		{ text = "RT_CONFIG",		desc = "RT_CONFIG_DESC",	icon = 4, small = ICON.file, funct = config_menu },
		{ text = "MENU_SETTINGS",	desc = "RT_SETTINGS_DESC",	icon = 7, small = ICON.system, funct = menu_settings },
		{ text = "RT_NEWS",			desc = "RT_NEWS_DESC",		icon = 10, small = ICON.log, funct = news_page },
	}
	local PLUGINS, CONFIG, NEWS = 1, 5, 7
	local sel, asked, ticks = 1, false, 0
	local stats = config_stats()
	local fights = stats.errors + stats.conflicts

	buttons.interval(10,6)
	while true do
		power.tick(0)
		ui.read()

		ui.home_header("v"..APP_RELEASE, hw.model().."   "..__VERSION)

		local news = tonumber(cont_global:get())
		if ui.layout == "list" then
			for i=1, #tiles do
				local y = 80 + (i-1)*54
				ui.row(20,y,590,51,i == sel)
				if ui.small then ui.small:blitsprite(38,y+11,tiles[i].small) end
				screen.print(84,y+4,T(tiles[i].text),ui.fit(1.1),i == sel and ui.cyan or ui.text,0x0,__ALEFT,430)
				screen.print(84,y+30,T(tiles[i].desc),ui.fit(0.75),ui.dim,0x0,__ALEFT,510)
				if i == CONFIG and fights > 0 then screen.print(596,y+10,"! "..fights,0.9,ui.red,0x0,__ARIGHT)
				elseif i == NEWS and news_unread() > 0 then screen.print(596,y+10,"+"..news_unread(),0.9,ui.magenta,0x0,__ARIGHT)
				elseif i == PLUGINS and news > 0 then screen.print(596,y+10,"+"..news,0.9,ui.magenta,0x0,__ARIGHT) end
			end
			status_panel(stats,626,80,314,377,true)
		else
			for i=1, #tiles do
				local x, y = 20 + ((i-1)%3)*310, 80 + math.floor((i-1)/3)*134
				if i == NEWS then x, y = 640, 348 end	-- beside the figures
				draw.fillrect(x,y,300,126,ui.panel)
				if i == sel then
					draw.fillrect(x,y,300,126,ui.sel)
					ui.frame(x,y,300,126,ui.cyan)
					draw.fillrect(x,y+122,300,4,ui.cyan)
				else ui.frame(x,y,300,126,ui.line) end
				if ui.icons then ui.icons:blitsprite(x+12,y+12,tiles[i].icon) end
				screen.print(x+88,y+34,T(tiles[i].text),ui.fit_width(T(tiles[i].text),1.05,200),i == sel and ui.cyan or ui.text,0x0,__ALEFT,200)
				ui.wrap(x+16,y+82,T(tiles[i].desc),ui.fit(0.75),ui.dim,__ALEFT,272,2)
				local n, tint = 0, ui.red
				if i == CONFIG then n = fights elseif i == PLUGINS then n, tint = news, ui.magenta elseif i == NEWS then n, tint = news_unread(), ui.magenta end
				if n > 0 then
					draw.fillrect(x+258,y+8,34,24,tint)
					screen.print(x+275,y+12,tostring(n),0.8,ui.text,0x0,__ACENTER)
				end
			end
			status_panel(stats,20,348,610,126)
		end

-- the tiles say what they hold: here only what needs a look
		if fights > 0 then ui.desc(480,T("RT_CK_FOUND",fights),ui.red)
		elseif news > 0 then ui.desc(480,T("MENU_PSVITA_CHECK_ONLINE_PLUGINS").."  +"..news,ui.magenta) end
		ui.footer({ {saccept,T("RT_OPEN")} }, T("STRING_CLOSE"))
		screen.flip()

		ticks = (ticks + 1) % 30
		if ticks == 0 then
			if update_works then update_works() end
			update_poll()
			news_poll()
		end

		if news > 0 and not asked and __UPDATE == 1 then
			asked = true
			psvita_plugins_online()
		end

		if ui.layout == "list" then
			if ui.up() then sel = sel > 1 and sel-1 or #tiles end
			if ui.down() then sel = sel < #tiles and sel+1 or 1 end
		else
			if buttons.left then sel = sel > 1 and sel-1 or #tiles end
			if buttons.right then sel = sel < #tiles and sel+1 or 1 end
			if ui.up() and sel > 3 then sel = sel == NEWS and 6 or sel-3 end
			if ui.down() then sel = sel < 4 and sel+3 or NEWS end
		end
		if buttons.accept then 
			tiles[sel].funct({ x = 330, y = 230, w = 300, h = 60, paint = ui.back })
			stats = config_stats()
			fights = stats.errors + stats.conflicts
		end
		if buttons.start then exit_bye_bye() end
		vol_mp3()
	end
end

menu_gral()
