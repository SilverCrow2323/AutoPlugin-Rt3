--[[
	AutoPlugin Rt - the window of one app: its screenshots, what there is to know, and what can be done with it.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

app_shots = {}
if files.exists("plugins/shots.lua") then dofile("plugins/shots.lua") end

local WIN = { x = 40, y = 26, w = 880, h = 472, tx = 58, ty = 40, ts = 1.2 }
local SX, SY, SW, SH = 56, 74, 512, 290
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

-- What its author wrote, on the whole screen
local function author_page(a)
	ui.back()
	ui.wait(T("STRING_PLEASE_WAIT"),a.name,0)
	local tmp = "ux0:data/AUTOPLUGRT/tmp.txt"
	local ok = wlan.isconnected() and quiet(function () return http_file("https://raw.githubusercontent.com/"..a.repo.."/HEAD/README.md",tmp) end)
	local text = ok and readme_useful(markdown_plain(files.read(tmp) or "")) or ""
	files.delete(tmp)
	if not text or text == "" then os.message(T("HUB_DOWNLOAD_FAILED",a.name,"README.md")) return end
	local rows, scroll, most = doc_page.rows(text,""), 0, 0
	local x, y, w, h = 14, 54, 932, 446
	buttons.interval(10,6)
	while true do
		ui.press()
		ui.back()
		draw.fillrect(x,y,w,h,color.new(6,10,20,225))
		ui.box(x,y,w,h)
		doc_page.paint(rows,scroll,x+12,y+4,w-24,h-8)
		most = doc_page.bar(rows,scroll,x,w,y,h)
		draw.fillrect(0,0,960,y,color.new(4,8,16))	-- lines half way out go past the window too
		draw.fillrect(0,y+h,960,544-y-h,color.new(4,8,16))
		screen.print(22,16,a.name.."   "..a.author,ui.fit_width(a.name.."   "..a.author,1.05,900),ui.cyan,0x0,__ALEFT,900)
		ui.frame(x,y,w,h,ui.cyan)
		ui.footer({ {scancel,T("STRING_BACK")} })
		screen.flip()
		scroll = doc_page.scroll(scroll,most)
		if ui.cancel() then break end
		vol_mp3()
	end
	buttons.read()
	buttons.interval(10,6)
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

-- from: { x, y, w, h, paint } the box it opens from. Gives back true when something was installed or taken away
function app_card(a, from)
	local before, touched = ui.still, false
	ui.still = true
	ui.zoom(from,a.name,false,WIN)
	local shots, n, tried, big = app_shots[a.repo and app_key(a) or ""] or 0, 1, {}, false
	local d, sel
	local function look()
		local there = game.exists(a.id) and installer_there(a) or nil
		local pre = a.cat == "PREVIEW" and preview_read(a) or nil
		local new = pre or a.repo and a.cat != "PREVIEW" and app_newest(a,false) or nil
		local tag = new and new.tag or a.v or a.url and a.url:match("/releases/download/([^/]+)/") or a.out or ""
		if tag == "latest" or tag == "mirror" then tag = "" end
		d = { there = there, v = tag, day = plugin_day({ date = new and new.date or a.date }), size = new and new.file and new.file.size,
			fights = a.cat == "PLUGIN" and installer_clashes(a) or {} }
		local mine = a.repo and app_followed(a)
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
		draw.fillrect(SX,SY,SW,SH,color.new(4,8,16))
		local path = shots > 0 and KEPT..shot_file(a,n)
		local img = path and files.exists(path) and ui.picture(path,SW,SH)
		if img then img:blit(SX,SY)
		else
			local icon = ui.picture("imgs/apps/"..a.id..".png",80,80) or ui.picture("imgs/nocover.png",80,80)
			if icon then icon:blit(SX+SW/2-40,SY+80) end
			screen.print(SX+SW/2,SY+184,T(shots == 0 and "RT_AC_NONE" or tried[n] and "RT_AC_FAILED" or "STRING_PLEASE_WAIT"),0.85,ui.dim,0x0,__ACENTER,SW-20)
		end
		draw.rect(SX,SY,SW,SH,ui.line)
		if shots > 1 then screen.print(SX+SW,SY-26,"L / R   "..n.." / "..shots,0.8,ui.dim,0x0,__ARIGHT) end
		if shots > 1 then
			for i=1, shots do
				local x = SX+SW/2+(i-(shots+1)/2)*18
				draw.circle(x,SY+SH-14,6,color.new(0,0,0,160),20)
				draw.circle(x,SY+SH-14,4,i == n and ui.cyan or ui.dim,20)
			end
		end
		local y = SY+SH+10
		y += ui.wrap(SX,y,T(a.desc),ui.fit(0.85),ui.text,__ALEFT,SW,#d.fights > 0 and 2 or 3)+6
		if #d.fights > 0 then ui.wrap(SX,y,T("RT_IN_FIGHTS",table.concat(d.fights,", ")),ui.fit(0.75),ui.red,__ALEFT,SW,2)
		elseif a.warn then ui.wrap(SX,y,T(a.warn):gsub("\n+"," "),ui.fit(0.75),ui.amber,__ALEFT,SW,2) end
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
			draw.fillrect(RX,cy,4,37,c.able and ui.cyan or ui.line)
			screen.print(RX+18,cy+10,c.text,ui.fit_width(c.text,ui.fit(0.9),RW-34),c.able and ui.text or ui.dim,0x0,__ALEFT,RW-34)
		end
		local keys = { {scancel,T("STRING_BACK")}, {saccept,T("RT_G_SELECT")} }
		if img then keys[3] = {__SQUARE,T("RT_AC_BIG")} end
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
		end

		if shots > 1 then
			if buttons.released.r or buttons.right then n = n % shots + 1 end
			if buttons.released.l or buttons.left then n = (n-2) % shots + 1 end
		end
		if big then
			if ui.cancel() or buttons.released.square then big = false end
		else
			if ui.up() and sel > 1 then sel -= 1 end
			if ui.down() and sel < #d.cmd then sel += 1 end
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
	return touched
end
