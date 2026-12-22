--[[ 
	Autoinstall plugin

	Licensed by Creative Commons Attribution-ShareAlike 4.0
	http://creativecommons.org/licenses/by-sa/4.0/
	
	Dev: TheHeroeGAC
	Designed By Gdljjrod & DevDavisNunez.
	Collaborators: BaltazaR4 & Wzjk.
]]

dofile("addons/wave.lua")
wave = newWave()
wave:begin(files.exists("imgs/themes/"..ui.theme.."/wave.png") and "imgs/themes/"..ui.theme.."/wave.png" or "imgs/wave.png")
local wave_blit = wave.blit
function wave:blit(...) if not ui.nowave then return wave_blit(self,...) end end

function menu_gral()

	-- icon: position in imgs/tiles.png
	local tiles = {
		{ text = "RT_PLUGINS",		desc = "HUB_MENU_DESC",		icon = 0, funct = function () autoplugin() end },
		{ text = "RT_GAMES",		desc = "RT_GAMES_DESC",		icon = 1, funct = function () games_menu() end },
		{ text = "RT_PSP",			desc = "RT_PSP_DESC",		icon = 2, funct = function () psp_menu() end },
		{ text = "RT_APPS",			desc = "RT_APPS_DESC",		icon = 3, funct = function () downloads() end },
		{ text = "RT_AM",			desc = "RT_AM_DESC",		icon = 8, funct = function () app_manager() end },
		{ text = "RT_CONFIG",		desc = "RT_CONFIG_DESC",	icon = 4, funct = function () config_menu() end },
		{ text = "RT_CUSTOMIZE",	desc = "RT_CUSTOMIZE_DESC",	icon = 5, funct = function () menu_personalize() end },
		{ text = "RT_CLEAN",		desc = "RT_CLEAN_DESC",		icon = 9, funct = function () cleaner() end },
		{ text = "RT_TOOLS",		desc = "RT_TOOLS_DESC",		icon = 6, funct = function () menu_extras() end },
		{ text = "MENU_SETTINGS",	desc = "RT_SETTINGS_DESC",	icon = 7, funct = function () menu_settings() end },
	}
	local sel, asked = 1, false
	local stats = config_stats()
	local fights = stats.errors + stats.conflicts

	buttons.interval(10,6)
	while true do
		power.tick(0)
		ui.read()

		ui.home_header(string.format("v%X.%02X",APP_VERSION_MAJOR,APP_VERSION_MINOR), hw.model().."   "..__VERSION)
		wave:blit(0.7,50)

		local news = tonumber(cont_global:get())
		if ui.layout == "list" then
			for i=1, #tiles do
				local y = 80 + (i-1)*38
				ui.row(20,y,590,35,i == sel)
				screen.print(315,y+8,T(tiles[i].text),1.0,i == sel and ui.cyan or ui.text,0x0,__ACENTER,500)
				if i == 6 and fights > 0 then screen.print(596,y+9,"! "..fights,0.9,ui.red,0x0,__ARIGHT)
				elseif i == 9 and news > 0 then screen.print(596,y+9,"+"..news,0.9,ui.magenta,0x0,__ARIGHT) end
			end
			status_panel(stats,626,80,314,377,true)
		else
			for i=1, #tiles do
				local x, y = 20 + ((i-1)%5)*186, 80 + math.floor((i-1)/5)*134
				draw.fillrect(x,y,176,126,ui.panel)
				if i == sel then
					draw.fillrect(x,y,176,126,ui.sel)
					ui.frame(x,y,176,126,ui.cyan)
					draw.fillrect(x,y+122,176,4,ui.cyan)
				else ui.frame(x,y,176,126,ui.line) end
				if ui.icons then ui.icons:blitsprite(x+56,y+16,tiles[i].icon) end
				screen.print(x+88,y+92,T(tiles[i].text),0.9,i == sel and ui.cyan or ui.text,0x0,__ACENTER,164)
				local n, tint = 0, ui.red
				if i == 6 then n = fights elseif i == 9 then n, tint = news, ui.magenta end
				if n > 0 then
					draw.fillrect(x+134,y+8,34,24,tint)
					screen.print(x+151,y+12,tostring(n),0.8,ui.text,0x0,__ACENTER)
				end
			end
			status_panel(stats,20,350,920,110)
		end

		ui.desc(472,(sel == 6 and fights > 0) and T("RT_CK_FOUND",fights) or T(tiles[sel].desc),(sel == 6 and fights > 0) and ui.red or nil)
		ui.footer({ {saccept,T("RT_OPEN")} }, T("STRING_CLOSE"))
		screen.flip()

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
			if ui.up() and sel > 5 then sel -= 5 end
			if ui.down() and sel < 6 then sel += 5 end
		end
		if buttons.accept then 
			tiles[sel].funct()
			stats = config_stats()
			fights = stats.errors + stats.conflicts
		end
		if buttons.start then exit_bye_bye() end
		vol_mp3()
	end
end

menu_gral()
