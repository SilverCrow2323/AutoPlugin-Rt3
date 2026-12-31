--[[
	AutoPlugin Rt - the window of one app: its screenshots, what there is to know, and what can be done with it.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

app_shots = {}
if files.exists("plugins/shots.lua") then dofile("plugins/shots.lua") end

local WIN = { x = 40, y = 26, w = 880, h = 472, tx = 58, ty = 40, ts = 1.2 }
local SX, SY, SW, SH = 56, 74, 512, 252
local PW = 448	-- the picture, in the middle of its box
local RX, RW = 584, 320
local KEPT = "ux0:data/AUTOPLUGRT/shots/"

local function quiet(f)
	local before = onNetGetFile
	onNetGetFile = nil
	local ok = f()
	onNetGetFile = before
	return ok
end
-- Its newest release, asked to GitHub when nobody has yet: version, day and size that are true today
local asked = {}
function app_fresh(a)
	local key = a.repo and app_key(a)
	if not key or asked[key] or a.cat == "PREVIEW" or not a.url:find("/releases/",1,true) or not wlan.isconnected() then return end
	asked[key] = true
	quiet(function () return app_newest(a,true) end)
end

local function shot_file(a, n) return app_key(a).."_"..n..".jpg" end
local function shot_get(a, n)
	files.mkdir(KEPT)
	local url = string.format("https://raw.githubusercontent.com/%s/%s/master/plugins/shots/%s",APP_REPO,APP_PROJECT,shot_file(a,n))
	return quiet(function () return http_file(url,KEPT..shot_file(a,n)) end)
end

-- The page of its author, for a phone. Up to 3.1.6 its README was downloaded and laid out here: on the console it could
-- stop the app, and a page made for a browser is read better in one
local function author_page(a)
	credits_card({ name = a.name, role = a.author, text = T("RT_H_PAGE_T"), link = "https://github.com/"..a.repo }, { x = RX, y = 446, w = RW, h = 37, paint = ui.back })
end

-- An app away. What a plugin installer has put in has its own questions, in installers.lua
function app_drop(a)
	if a.cat == "PLUGIN" then return installer_drop(a) end
	if os.message(T("RT_IN_DROP",a.name),1) != 1 then return false end
	game.delete(a.id)
	if game.exists(a.id) then os.message(T("RT_APP_FAILED",a.name)) return false end
	if a.repo then app_follow(a,"") end
	return true
end
function app_launch(a)
	-- leaving the app without this would lose the changes to config.txt
	if os.message(T("RT_LAUNCH",a.name),1) != 1 then return end
	if change or ReloadConfig then tai.sync() end
	game.launch(a.id)
end

local KIND = { PLUGIN = "RT_APPS_PLUGINS", TOOL = "RT_APPS_TOOLS", DEV = "RT_APPS_DEV", STORE = "RT_APPS_STORE", PREVIEW = "RT_APPS_PREVIEW" }

-- More about an app than the line of the list: what its author writes in the README, the useful part of it, as plain text.
-- Asked once and kept; up to 3.1.6 the whole page was laid out here and could stop the app, so it is short and has no pictures
local ABOUT, READ, about = "ux0:data/AUTOPLUGRT/about/", 2600, {}
local asked_about = {}	-- one that has none is not asked for again until the app is opened again
local function about_file(a) return ABOUT..app_key(a)..".txt" end
local function about_of(a)
	if not a.repo then return nil end
	if about[a] == nil then
		local text = files.exists(about_file(a)) and files.read(about_file(a)) or ""
		about[a] = text != "" and text or false
	end
	return about[a] or nil
end
local function about_get(a)
	files.mkdir(ABOUT)
	local tmp, text = ABOUT.."part", nil
	for _, name in ipairs({ "README.md", "readme.md" }) do
		if not text and quiet(function () return http_file("https://raw.githubusercontent.com/"..a.repo.."/HEAD/"..name,tmp) end) then text = files.read(tmp) end
		files.delete(tmp)
	end
	if not text then return end
	text = (readme_useful(markdown_plain(text:sub(1,30000))) or "")
	text = text:gsub("!%b[]%b()",""):gsub("|[^\n]*",""):gsub("[#*`]+",""):gsub("\n%s*\n%s*\n+","\n\n"):gsub("^%s+","")
	if #text > READ then text = text:sub(1,READ):gsub("[^\n%.]*$","") end
	if text:gsub("%s","") != "" then files.write(about_file(a),text) about[a] = nil end
end

-- from: { x, y, w, h, paint } the box it opens from. list, at: the apps around it, for L and R. Gives back true when
-- something was installed or taken away, and the place of the last one that was seen
function app_card(a, from, list, at)
	local before, touched = ui.still, false
	ui.still = true
	ui.zoom(from,a.name,false,WIN)
	local shots, n, tried, big = app_shots[a.repo and app_key(a) or ""] or 0, 1, {}, false
	local d, sel
	local scroll, tall = 0, 0
	local TY = SY+SH+8	-- the text goes from under the picture to the buttons
	local TH = WIN.y+WIN.h-TY-6
	local function look()
		local there = game.exists(a.id) and installer_there(a) or nil
		local pre = a.cat == "PREVIEW" and preview_read(a) or nil
		local new = pre or a.repo and a.cat != "PREVIEW" and app_newest(a,false) or nil
		local tag = new and new.tag or a.v or a.url and a.url:match("/releases/download/([^/]+)/") or a.out or ""
		if tag == "latest" or tag == "mirror" then tag = "" end
		d = { there = there, v = tag, day = plugin_day({ date = new and new.date or a.date }), size = new and new.file and new.file.size,
			fights = a.cat == "PLUGIN" and installer_clashes(a) or {}, known = a.cat != "PREVIEW" and table.concat(installer_fights(a),", ") or "", soft = table.concat(installer_maybes(a),", ") }
		local mine = a.repo and app_followed(a)
		d.pre = plugin_pre(a)
		d.due = there and mine and tag != "" and mine != tag
		d.cmd = {
			{ id = "launch", text = T("RT_OPEN"), able = there != nil },
			{ id = "get", text = d.due and T("RT_UPDATE_APP") or T(there and "HUB_REINSTALL" or "HUB_INSTALL"), able = true },
			{ id = "drop", text = T("HUB_UNINSTALL"), able = there != nil },
			{ id = "page", text = T("RT_AC_PAGE"), able = a.repo != nil and a.cat != "PREVIEW" },
		}
	end
	look()
	sel = d.there and 1 or 2

	local function paint()
		from.paint()
		draw.fillrect(0,0,960,506,color.new(0,0,0,110))
		draw.fillrect(WIN.x,WIN.y,WIN.w,WIN.h,color.new(6,10,20,225))
		ui.window(WIN.x,WIN.y,WIN.w,WIN.h)
		ui.titled(WIN.tx,WIN.ty,a.name,ui.fit_width(a.name,ui.fit(1.2),390),ui.cyan,390,a.lab)
		-- the picture, or its icon where there is none
		-- what it is, what it fights with, then what its author writes. The sticks move it
		local ty, size = TY-math.floor(scroll), ui.fit(0.82)
		local step = math.floor(21*size*ui.size/100+0.5)
		local function lines(text, tint)
			local l = ui.lines(text,size,SW-14)
			for i=1, #l do
				if ty > TY-step and ty < TY+TH then screen.print(SX,ty,l[i],size,tint) end
				ty += step
			end
			ty += 6
		end
		lines(T(a.desc),ui.text)
		if #d.pre > 0 then
			local high = pre_paint(d.pre,SX,ty,SW-14,true)
			if ty > TY-high and ty < TY+TH then pre_paint(d.pre,SX,ty,SW-14) end
			ty += high+6
		end
		if #d.fights > 0 then lines(T("RT_IN_FIGHTS",table.concat(d.fights,", ")),ui.red) end
		lines(T("HUB_NOT_WITH")..": "..(d.known != "" and d.known or T("RT_CF_UNKNOWN")),d.known != "" and ui.red or ui.dim)
		if d.soft != "" then lines(T("RT_CM")..": "..d.soft,ui.amber) end
		if a.warn then lines(T(a.warn):gsub("\n+"," "),ui.amber) end
		if about_of(a) then lines(about_of(a),ui.dim) end
		tall = ty+scroll-TY
		if tall > TH then
			local h = math.max(20,math.floor(TH*TH/tall))
			draw.fillrect(SX+SW-4,TY,3,TH,ui.line)
			draw.fillrect(SX+SW-4,TY+math.floor((TH-h)*scroll/math.max(1,tall-TH)),3,h,ui.cyan)
		end
		draw.fillrect(WIN.x+3,WIN.y+44,SX+SW-WIN.x+4,TY-WIN.y-44,color.new(8,13,24))
		draw.fillrect(WIN.x+3,TY+TH,SX+SW-WIN.x+4,WIN.y+WIN.h-TY-TH-3,color.new(8,13,24))
		draw.fillrect(SX,SY,SW,SH,color.new(4,8,16))
		local path = shots > 0 and KEPT..shot_file(a,n)
		local img = path and files.exists(path) and ui.picture(path,PW,SH)
		if img then img:blit(SX+math.floor((SW-PW)/2),SY)
		else
			local icon = ui.picture("imgs/apps/"..a.id..".png",80,80) or ui.picture("imgs/nocover.png",80,80)
			if icon then icon:blit(SX+SW/2-40,SY+60) end
			screen.print(SX+SW/2,SY+164,T(shots == 0 and "RT_AC_NONE" or tried[n] and "RT_AC_FAILED" or "STRING_PLEASE_WAIT"),0.85,ui.dim,0x0,__ACENTER,SW-20)
		end
		draw.rect(SX,SY,SW,SH,ui.line)
		if shots > 1 then screen.print(SX+SW,SY-26,"<  "..n.." / "..shots.."  >",0.8,ui.dim,0x0,__ARIGHT) end
		if shots > 1 then
			for i=1, shots do
				local x = SX+SW/2+(i-(shots+1)/2)*18
				draw.circle(x,SY+SH-14,6,color.new(0,0,0,160),20)
				draw.circle(x,SY+SH-14,4,i == n and ui.cyan or ui.dim,20)
			end
		end
		local y
		-- what there is to know
		local icon = ui.picture("imgs/apps/"..a.id..".png",64,64) or ui.picture("imgs/nocover.png",64,64)
		if icon then icon:blit(RX,SY) end
		screen.print(RX+76,SY+2,a.author,ui.fit_width(a.author,ui.fit(0.95),RW-76),ui.text,0x0,__ALEFT,RW-76)
		screen.print(RX+76,SY+24,T(KIND[a.cat] or "RT_APPS"),ui.fit(0.75),ui.dim,0x0,__ALEFT,RW-76)
		local state = d.there and T("RT_INSTALLED_V",d.there) or T("HUB_STATE_OFF")
		screen.print(RX+76,SY+44,state,ui.fit(0.8),d.there and ui.green or ui.dim,0x0,__ALEFT,RW-76)
		local rows = { { (T("RT_VERSION"):gsub("^%l",string.upper)), d.v }, { T("RT_I_DATE"), d.day }, { T("RT_AC_SIZE"), d.size and tostring(files.sizeformat(d.size)) or "" }, { "Title ID", a.id }, { "GitHub", a.repo or "" } }
		y = SY+78
		for i=1, #rows do
			if rows[i][2] != "" then
				screen.print(RX,y,rows[i][1],ui.fit(0.75),ui.dim,0x0,__ALEFT,96)
				screen.print(RX+RW,y,rows[i][2],ui.fit_width(rows[i][2],ui.fit(0.8),RW-104),ui.text,0x0,__ARIGHT,RW-104)
				draw.fillrect(RX,y+22,RW,1,ui.line)
				y += 27
			end
		end
		for i=1, #d.cmd do
			local c, cy = d.cmd[i], 320+(i-1)*42
			draw.fillrect(RX,cy,RW,37,i == sel and ui.sel or color.new(6,12,24,160))
			draw.rect(RX,cy,RW,37,i == sel and ui.cyan or ui.line)
			input.spot(RX,cy,RW,37,function () if i == sel then input.press("accept") else sel = i end end)
			draw.fillrect(RX,cy,4,37,c.able and ui.cyan or ui.line)
			screen.print(RX+18,cy+10,c.text,ui.fit_width(c.text,ui.fit(0.9),RW-34),c.able and ui.text or ui.dim,0x0,__ALEFT,RW-34)
		end
		local keys = { {scancel,T("STRING_BACK")}, {saccept,T("RT_G_SELECT")} }
		if img then keys[3] = {__SQUARE,T("RT_AC_BIG")} end
		if list and #list > 1 then screen.print(WIN.x+WIN.w-14,WIN.y+14,"L / R   "..at.." / "..#list,0.8,ui.dim,0x0,__ARIGHT) end
		draw.fillrect(0,506,960,38,color.new(4,8,16))	-- the bar of the page behind
		ui.footer(keys)
		return img and path
	end

	buttons.interval(10,6)
	while true do
		ui.press()
		local path = nil
		if big then
			path = KEPT..shot_file(a,n)
			draw.fillrect(0,0,960,544,color.black)
			local img = files.exists(path) and ui.picture(path,960,544)
			if img then img:blit(0,0) else big = false end
		else path = paint() end
		screen.flip()
		-- one thing from the network at a time, with the window already there
		if shots > 0 and not tried[n] and not files.exists(KEPT..shot_file(a,n)) then
			tried[n] = true
			if wlan.isconnected() then shot_get(a,n) end
		elseif a.repo and not asked[app_key(a)] then
			app_fresh(a)
			asked[app_key(a)] = true
			look()
		elseif a.repo and not asked_about[a] and not about_of(a) then
			asked_about[a] = true
			if wlan.isconnected() then about_get(a) end
		end

		if shots > 1 then
			if buttons.right then n = n % shots + 1 end
			if buttons.left then n = (n-2) % shots + 1 end
		end
		scroll = math.max(0,math.min(scroll+input.stick,tall-TH))
		-- the app before and the one after
		local way = buttons.released.r and 1 or buttons.released.l and -1 or 0
		if way != 0 and list and #list > 1 then
			at = (at-1+way) % #list + 1
			a = list[at]
			shots, n, big, scroll = app_shots[a.repo and app_key(a) or ""] or 0, 1, false, 0
			tried = {}
			look()
			sel = d.there and 1 or 2
			buttons.interval(10,6)
		end
		if big then
			if ui.cancel() or buttons.released.square then big = false end
		else
			-- up and down of the arrows choose; those of the sticks have moved the text
			if ui.up() and input.stick == 0 and sel > 1 then sel -= 1 end
			if ui.down() and input.stick == 0 and sel < #d.cmd then sel += 1 end
			if path and buttons.released.square then big = true end
			if ui.cancel() then break end
			local c = d.cmd[sel]
			if buttons.accept and c.able then
				if c.id == "launch" then app_launch(a)
				elseif c.id == "page" then author_page(a)
				elseif c.id == "drop" then touched = app_drop(a) or touched
				else
					local soon = a.cat == "PREVIEW" and not preview_read(a) and not a.out
					if soon or not a.warn or os.message(T(a.warn),1) == 1 then app_get(a) touched = true end
				end
				look()
				if not d.cmd[sel].able then sel = 2 end
				buttons.interval(10,6)
			end
		end
		vol_mp3()
	end
	ui.zoom(from,a.name,true,WIN)
	ui.still = before
	buttons.interval(10,6)
	return touched, at
end
