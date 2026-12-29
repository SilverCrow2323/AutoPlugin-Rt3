--[[
	AutoPlugin Rt - the three Adrenaline side by side: what each one is, how it differs from the others, its installer.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

-- The points of each one: + has it, - does not, ! to know before. The words are in the language files
local SHEETS = {
	{ repo = "isage/Adrenaline", best = true, points = { "+RT_ADR_8_1", "+RT_ADR_8_2", "+RT_ADR_8_3", "+RT_ADR_8_4", "!RT_ADR_8_5" } },
	{ repo = "TheOfficialFloW/Adrenaline", points = { "+RT_ADR_7_1", "+RT_ADR_7_2", "-RT_ADR_7_3", "-RT_ADR_7_4" } },
	{ repo = "vhenwie/AdrenalineRA", points = { "+RT_ADR_RA_1", "+RT_ADR_RA_2", "!RT_ADR_RA_3", "-RT_ADR_RA_4", "!RT_ADR_RA_5" } },
}
local function versions()
	local out = {}
	for s=1, #SHEETS do for i=1, #apps do if apps[i].repo == SHEETS[s].repo and apps[i].id == "PSPEMUCFW" then out[#out+1] = { a = apps[i], sheet = SHEETS[s] } end end end
	return out
end
-- All three are the same app for the console: which one it is, is known only when this app has installed it
local function which()
	if not game.exists("PSPEMUCFW") then return nil, "off" end
	local list = versions()
	for i=1, #list do if app_followed(list[i].a) then return i, "on" end end
	return nil, "some"
end
function adrenaline_here()
	local n, state = which()
	return n and versions()[n].a.name or T(state == "off" and "HUB_STATE_OFF" or "HUB_STATE_ON")
end

function adrenaline_page(_, from)
	local title = T("RT_ADR")
	if from and from.paint then ui.zoom(from,title) end
	local list, sel = versions(), 1
	local here, state = which()
	if here then sel = here end
	buttons.interval(10,6)
	local function paint()
		ui.header(title, state == "some" and T("RT_ADR_UNKNOWN") or nil)
		for i=1, #list do
			local a, sheet = list[i].a, list[i].sheet
			local x, y, w, h = 20+(i-1)*310, 60, 300, 436
			local on = i == sel
			draw.fillrect(x,y,w,h,ui.panel)
			if on then draw.fillrect(x,y,w,h,ui.sel) end
			ui.frame(x,y,w,h,on and ui.cyan or ui.line)
			if on then draw.fillrect(x,y,w,4,ui.cyan) end
			input.spot(x,y,w,h,function () if i == sel then input.press("accept") else sel = i end end)
			local new = app_newest(a,false)
			ui.titled(x+16,y+16,a.name,ui.fit_width(a.name,1.1,a.lab and 200 or 268),ui.cyan,270,a.lab)
			screen.print(x+16,y+44,((new and new.tag) or a.v).."   "..plugin_day({ date = new and new.date or a.date }),0.8,ui.dim,0x0,__ALEFT,268)
			screen.print(x+16,y+64,a.author,0.8,ui.dim,0x0,__ALEFT,268)
			if here == i then ui.chip(x+w-12,y+88,T("HUB_STATE_ON"),0.7,ui.green,180)
			elseif sheet.best then ui.chip(x+w-12,y+88,T("RT_G_BEST"),0.7,ui.magenta,180) end
			draw.fillrect(x+16,y+116,w-32,1,ui.line)
			-- the same size for the whole sheet: the largest at which it stays in its column
			local size, room, tall = ui.fit(0.82), 300, nil
			repeat
				tall = 0
				for p=1, #sheet.points do tall += #ui.lines(T(sheet.points[p]:sub(2)),size,w-54)*math.floor(21*size*ui.size/100+0.5)+9 end
				if tall > room then size -= 0.04 end
			until tall <= room or size < 0.5
			local ty = y+126
			for p=1, #sheet.points do
				local kind, text = sheet.points[p]:sub(1,1), T(sheet.points[p]:sub(2))
				local tint = kind == "+" and ui.green or kind == "-" and ui.red or ui.amber
				draw.fillrect(x+16,ty+3,4,math.floor(14*ui.size/100),tint)
				screen.print(x+30,ty,kind,size,tint,0x0,__ACENTER)
				ty += ui.wrap(x+42,ty,text,size,ui.text,__ALEFT,w-54)+9
			end
		end
		ui.footer({ {scancel,T("STRING_BACK")}, {saccept,here == sel and T("HUB_REINSTALL") or T("HUB_INSTALL")}, {__TRIANGLE,T("HUB_DETAILS")} })
	end
	while true do
		ui.read()
		paint()
		screen.flip()
		if buttons.left or ui.up() then sel = (sel-2) % #list + 1 elseif buttons.right or ui.down() then sel = sel % #list + 1 end
		if ui.cancel() then
			if from and from.paint then ui.zoom(from,title,true) end
			return
		end
		local a = list[sel].a
		if buttons.accept then
			-- the one that is there makes way: what it leaves is said before
			if (state == "off" or here == sel or os.message(T("RT_ADR_SWAP",a.name),1) == 1) and (not a.warn or os.message(T(a.warn),1) == 1) then app_get(a) end
			here, state = which()
		elseif buttons.released.triangle then
			app_card(a,{ x = 20+(sel-1)*310, y = 60, w = 300, h = 436, paint = paint },{ list[1].a, list[2] and list[2].a, list[3] and list[3].a },sel)
			here, state = which()
		end
		vol_mp3()
	end
end
