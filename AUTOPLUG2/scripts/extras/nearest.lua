-- Lets the user choose a title. Returns its ID ("ALL" only with allow_all), or nil
function search_gameid(allow_all, title, descript)

	title = title or LANGUAGE["MENU_PSVITA_INSTALL_NEAREST"]
	local list_tmp = game.list(__GAME_LIST_APP) or {}
	table.sort(list_tmp, function (a,b) return string.lower(a.title or "")<string.lower(b.title or "") end)
	if allow_all then table.insert(list_tmp, 1, { title = T("HUB_ALL_GAMES"), id = "ALL" }) end
	if #list_tmp == 0 then os.message(T("HUB_NO_GAMES")) return nil end

	local limit = 9
	local scroll = newScroll(list_tmp,limit)
	local xscroll,xscroll3 = 13,10

	buttons.interval(10,6)
	while true do
		buttons.read()
		if change or ReloadConfig then buttons.homepopup(0) else buttons.homepopup(1) end

		if back then back:blit(0,0) end
		if snow then stars.render() end
		wave:blit(0.7,50)

		ui.bar(55)
		--draw.offsetgradrect(0,0,960,55,color.black:a(85),color.black:a(135),0x0,0x0,20)
		screen.print(480,20,title.." - "..T("HUB_PICK_TITLE"),1.0,ui.text,0x0,__ACENTER)

		local y = 65
		for i=scroll.ini, scroll.lim do
			if i == scroll.sel then ui.row(5,y-12,943,40,true) end
			
			if screen.textwidth((list_tmp[i].title or list_tmp[i].id)) > 925 then
				xscroll = screen.print(xscroll, y, (list_tmp[i].title or list_tmp[i].id),1,ui.text,0x0,__SLEFT,935)
			else
				screen.print(13, y, (list_tmp[i].title or list_tmp[i].id),1,ui.text,0x0,__ALEFT)
			end
			
			screen.print(938,y,list_tmp[i].id,1.0,ui.text,0x0,__ARIGHT)
			y += 45
		end

		---- Draw Scroll Bar
		local ybar,hbar = 55, (limit*45)
		draw.fillrect(950,ybar-2,8,hbar,color.shine)
		if scroll.maxim > limit then
			local pos_height = math.max(hbar/scroll.maxim, limit)
			--Bar Scroll
			draw.fillrect(950, ybar-2 + ((hbar-pos_height)/(scroll.maxim-1))*(scroll.sel-1), 8, pos_height, ui.cyan)
		end

		if descript then
			if screen.textwidth(descript) > 925 then
				xscroll3 = screen.print(xscroll3, 490, descript,1,ui.cyan,0x0,__SLEFT,935)
			else
				screen.print(480, 490, descript,1,ui.cyan,0x0,__ACENTER)
			end
		end

		if buttonskey then buttonskey:blitsprite(10,523,scancel) end
		screen.print(45,525,LANGUAGE["STRING_BACK"],1,ui.text,0x0, __ALEFT)

		if buttonskey3 then buttonskey3:blitsprite(920,518,1) end
		screen.print(915,522,LANGUAGE["STRING_CLOSE"],1,ui.text,0x0, __ARIGHT)

		screen.flip()

		--------------------------	Controls	--------------------------

		if buttons.released.cancel then break end

		--Exit
		if buttons.start then
			exit_bye_bye()
		end

		vol_mp3()

		if scroll.maxim > 0 then
			if buttons.left or buttons.right then xscroll = 10 end

			if buttons.up or buttons.analogly < -60 then
				if scroll:up() then xscroll = 10 end
			end
			if buttons.down or buttons.analogly > 60 then
				if scroll:down() then xscroll = 10 end
			end

			if buttons.accept then
				return list_tmp[scroll.sel].id
			end
		end

	end

end
