--[[
	AutoPlugin Rt - "What do you want to do?": one chooses an aim, not a plugin. The app says what it takes, what is
	already there and what has to make room, then does all of it in one go. Before starting, a point is kept in the time
	machine: one press undoes the whole.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

dofile("plugins/goals.lua")

local function hex(h, a)
	return color.new(tonumber(h:sub(1,2),16),tonumber(h:sub(3,4),16),tonumber(h:sub(5,6),16),a or 255)
end
-- not the versions of it that are still being tried
local function plugin_named(file) for i=1, #plugins do if plugins[i].path == file and not plugins[i].REMOVE and not plugins[i].lab and not plugins[i].old then return plugins[i] end end end
local function app_named(id) for i=1, #apps do if apps[i].id == id then return apps[i] end end end
local function first_line(text) return (tostring(text or ""):gsub("%s*\n%s*"," ")) end

-- What it takes, as it is now: { kind, title, why, done, clash = names of what has to make room, wrong = why it cannot be }
function goal_steps(g)
	local out = {}
	for i=1, #g.steps do
		local s = g.steps[i]
		local st = { on = s.on, one = s.one, clash = {} }
		if s.p then
			local obj = plugin_named(s.p)
			if obj then
				st.kind, st.obj, st.title, st.why = "plugin", obj, plugin_title(obj), first_line(obj.desc)
				st.done = plugin_state(obj) == "on"
				if not st.done then
					st.wrong = plugin_blocked(obj)
					local c = plugin_clashes(obj)
					-- and the ones that the installation takes out without asking
					for _, key in ipairs({ "tai_del1", "tai_del2" }) do if obj[key] and #tai.findALL(obj[key]) > 0 then c[#c+1] = obj[key] end end
					local seen = {}
					for k=1, #c do
						local name = plugin_of(c[k])
						if not seen[name] then seen[name] = true st.clash[#st.clash+1] = name end
					end
				end
			end
		elseif s.app then
			local a = app_named(s.app)
			if a then st.kind, st.app, st.title, st.why, st.done = "app", a, a.name, first_line(T(a.desc)), game.exists(a.id) end
		elseif _G[s.page] then
			st.kind, st.page, st.title, st.why = "page", _G[s.page], T(s.text), first_line(s.desc and T(s.desc) or ui.note_of(T(s.text)) or T(s.text.."_D"))
		end
		if st.kind then out[#out+1] = st end
	end
	return out
end
-- How far it is: what is chosen from the start, there or not
function goal_progress(g)
	local done, all, steps = 0, 0, goal_steps(g)
	local ones = {}
	for i=1, #steps do
		local st = steps[i]
		if st.kind != "page" then
			if st.one then
				if ones[st.one] == nil then ones[st.one] = false end
				if st.done then ones[st.one] = true end
			elseif st.on then
				all += 1
				if st.done then done += 1 end
			end
		end
	end
	for _, there in pairs(ones) do
		all += 1
		if there then done += 1 end
	end
	return done, all
end
-- What is marked when the page opens: what is missing, but not what would throw out something that one has chosen before
function goal_marks(steps)
	local out, there = {}, {}
	for i=1, #steps do if steps[i].one and steps[i].done then there[steps[i].one] = true end end
	for i=1, #steps do
		local st = steps[i]
		out[i] = st.on and st.kind != "page" and not st.done and not st.wrong and #st.clash == 0 and not there[st.one or ""] or false
	end
	return out
end

-- Does it. Gives back what went well, what did not, and the point to go back to
function goal_run(g, steps, marks)
	local todo, good, bad = {}, {}, {}
	for i=1, #steps do if marks[i] and not steps[i].done then todo[#todo+1] = steps[i] end end
	local point = history_point()
	history_tag = "G_"..g.id
	for i=1, #todo do
		local st, ok = todo[i], false
		power.tick(0)
		rt_trail("Goal "..g.id..": "..st.title)
		if st.obj then
			ui.step(i-1,#todo,st.title)
			ok = plugins_installation(st.obj,{ quiet = true, agreed = true, app = false }) == true
		else
			ui.step()	-- the installer of the system has a window of its own
			app_get(st.app)
			ok = game.exists(st.app.id)
		end
		local list = ok and good or bad
		list[#list+1] = st.title
	end
	ui.step()
	if change then tai.sync() end
	history_tag = nil
	return good, bad, point
end

local function names(list, most)
	local out = {}
	for i=1, math.min(#list,most or 8) do out[i] = list[i] end
	if #list > #out then out[#out+1] = "+"..(#list-#out) end
	return table.concat(out,", ")
end

local function goal_do(g, steps, marks)
	local add, off, seen, soft = {}, {}, {}, {}
	for i=1, #steps do
		local st = steps[i]
		if marks[i] and not st.done then
			add[#add+1] = st.title
			for k=1, #st.clash do if not seen[st.clash[k]] then seen[st.clash[k]] = true off[#off+1] = st.clash[k] end end
			local s = st.obj and plugin_maybes(st.obj.path,true) or {}
			if #s > 0 then soft[#soft+1] = st.title.." / "..table.concat(s,", ") end
		end
	end
	if #add == 0 then ui.say(T("RT_GL_NONE")) return end
	local parts = { T("RT_GL_ADD").."\n"..names(add) }
	if #off > 0 then parts[#parts+1] = T("RT_GL_OFF").."\n"..names(off) parts.amber = #parts end
	if #soft > 0 then parts[#parts+1] = T("RT_CM").."\n"..names(soft,3) end
	parts[#parts+1] = T("RT_GL_POINT")
	if text_window(T("RT_GL_"..g.id),parts,{ {saccept,T("RT_GL_GO"),"accept"}, {scancel,T("STRING_BACK"),"cancel"} }) != "accept" then return end
	if not wlan.isconnected() and os.message(T("UPDATE_WIFI_IS_ON").."\n\n"..T("RT_GL_OFFLINE"),1) != 1 then return end
	local good, bad, point = goal_run(g,steps,marks)
	buttons.interval(10,6)
	parts = {}
	if #good > 0 then parts[1] = T("RT_GL_DONE",#good).."\n"..names(good) end
	if #bad > 0 then parts[#parts+1] = T("HUB_BATCH_SKIPPED").."\n"..names(bad) parts.amber = #parts end
	if change then parts[#parts+1] = T("RT_GL_RESTART") end
	local undo = point and history_text(point) != table.concat(tai.raw,"\n").."\n"
	local keys = { {saccept,"OK","accept"} }
	if undo then keys[2] = {__SQUARE,T("RT_GL_UNDO"),"square"} end
	if text_window(T("RT_GL_"..g.id),parts,keys) == "square" and undo then history_back(point) end
end

local function icon_of(g, side) return ui.picture("imgs/goals/"..g.id:lower()..".png",side,side) end
local function bar(x, y, w, h, part, tint)
	draw.fillrect(x,y,w,h,ui.sel)
	if part > 0 then draw.fillrect(x,y,math.max(4,math.floor(w*part)),h,tint) end
end

------------------------------------------------------------------ one aim
function goal_page(g, from)
	local title, tint = T("RT_GL_"..g.id), hex(g.hex)
	if from and from.paint then ui.zoom(from,title) end
	local steps, marks = goal_steps(g), nil
	marks = goal_marks(steps)
	local LIMIT, HIGH, X, W = 6, 62, 330, 612
	local list = {}
	for i=1, #steps do list[i] = steps[i] end
	local scroll, go, was = newScroll(list,LIMIT), true, nil	-- go: on the large button
	local function count() local n = 0 for i=1, #steps do if marks[i] and not steps[i].done then n += 1 end end return n end
	local function look()
		steps = goal_steps(g)
		for i=1, #steps do if steps[i].done then marks[i] = false end end
	end
	local done, all = goal_progress(g)
	local function paint()
		ui.header(title,done.." / "..all,ICON.rocket)
		-- the aim
		draw.fillrect(18,60,296,436,ui.panel)
		draw.fillrect(18,60,296,150,hex(g.hex,26))
		ui.frame(18,60,296,436,ui.line)
		draw.fillrect(18,60,4,436,tint)
		local icon = icon_of(g,128)
		if icon then icon:blit(102,71) end
		local text, size = T("RT_GL_"..g.id.."_D"), ui.fit(0.92)
		while size > 0.6 and #ui.lines(text,size,264)*math.floor(21*size*ui.size/100+0.5) > 170 do size -= 0.05 end
		ui.wrap(36,222,text,size,ui.text,__ALEFT,264)
		bar(36,404,262,8,all > 0 and done/all or 0,done == all and ui.green or tint)
		local n = count()
		local word = n > 0 and T("RT_GL_GO_N",n) or done == all and T("RT_GL_ALL") or T("RT_GL_CHOOSE")
		draw.fillrect(30,424,274,58,go and hex(g.hex,70) or color.new(6,12,24,200))
		draw.rect(30,424,274,58,go and tint or ui.line)
		if go then draw.fillrect(30,479,274,3,tint) end
		if ui.small then ui.small:blitsprite(42,439,n > 0 and ICON.rocket or ICON.check) end
		screen.print(180,443,word,ui.fit_width(word,ui.fit(1.05),206),n > 0 and ui.text or ui.dim,0x0,__ACENTER,212)
		input.spot(30,424,274,58,function () if go then input.press("accept") else go = true end end)
		-- what it takes
		for i=scroll.ini, scroll.lim do
			local st = steps[i]
			if st then
				local y, on = 60+(i-scroll.ini)*(HIGH+11), not go and i == scroll.sel
				draw.fillrect(X,y,W,HIGH,ui.panel)
				ui.row(X,y,W,HIGH,on)
				draw.rect(X,y,W,HIGH,on and ui.cyan or ui.line)
				draw.fillrect(X,y,3,HIGH,st.done and ui.green or marks[i] and tint or ui.line)
				local mid = y+math.floor(HIGH/2)
				if st.kind == "page" then if ui.small then ui.small:blitsprite(X+14,mid-14,ICON.path) end
				elseif st.one then ui.radio(X+28,mid,st.done or marks[i])
				else ui.check(X+28,mid,st.done or marks[i]) end
				local word2 = st.done and T("RT_GL_THERE") or T(st.kind == "plugin" and "RT_GL_K_PLUGIN" or st.kind == "app" and "RT_GL_K_APP" or "RT_GL_K_PAGE")
				local cw = ui.chip(X+W-10,y+10,word2,0.7,st.done and ui.green or st.kind == "page" and ui.magenta or ui.dim,150)
				screen.print(X+56,y+8,st.title,ui.fit_width(st.title,ui.fit(1.0),W-90-cw),on and ui.cyan or ui.text,0x0,__ALEFT,W-84-cw)
				local under, c = st.why, ui.dim
				if st.wrong then under, c = first_line(st.wrong), ui.red
				elseif #st.clash > 0 then under, c = T("RT_GL_INSTEAD",table.concat(st.clash,", ")), ui.amber end
				screen.print(X+56,y+36,under,ui.fit(0.75),c,0x0,__ALEFT,W-74)
			end
		end
		ui.scrollbar(60,LIMIT*(HIGH+11)-11,scroll,LIMIT)
		local st = not go and steps[scroll.sel]
		local keys = { {scancel,T("STRING_BACK")}, {saccept,go and T("RT_GL_GO") or st.kind == "page" and T("RT_OPEN") or T("RT_CHOOSE")} }
		if st and st.kind != "page" then keys[3] = {__TRIANGLE,T("HUB_DETAILS")} end
		ui.footer(keys)
	end
	buttons.interval(10,6)
	while true do
		ui.read()
		paint()
		screen.flip()
		if go then
			if buttons.right or ui.down() or ui.up() then go = false end
		elseif buttons.left then go = true
		elseif ui.up() then scroll:up()
		elseif ui.down() then scroll:down() end
		if ui.cancel() then break end
		if buttons.accept then
			local i = scroll.sel
			local st = steps[i]
			if go then goal_do(g,steps,marks)
			elseif st.kind == "page" then ui.open({ x = X, y = 60+(i-scroll.ini)*(HIGH+11), w = W, h = HIGH, paint = paint },function () st.page() end)
			elseif st.done then ui.say(st.title.."\n\n"..T("RT_GL_THERE"))
			elseif st.wrong then os.message(st.title.."\n\n"..st.wrong)
			else
				marks[i] = not marks[i]
				if marks[i] and st.one then for k=1, #steps do if k != i and steps[k].one == st.one then marks[k] = false end end end
			end
			if go or st.kind == "page" then look() done, all = goal_progress(g) if go then marks = goal_marks(steps) end end
			buttons.interval(10,6)
		elseif buttons.released.triangle and not go then
			local st = steps[scroll.sel]
			local box = { x = X, y = 60+(scroll.sel-scroll.ini)*(HIGH+11), w = W, h = HIGH, paint = paint }
			if st.obj then plugin_info(st.obj,box) elseif st.app then app_card(st.app,box) end
			look()
			done, all = goal_progress(g)
			buttons.interval(10,6)
		end
		vol_mp3()
	end
	if from and from.paint then ui.zoom(from,title,true) end
end

------------------------------------------------------------------ all of them
function goals_page(_, from)
	local title = T("RT_GL")
	if from and from.paint then ui.zoom(from,title) end
	local sel, tick, state = 1, 0, {}
	local function look() for i=1, #GOALS do local d, a = goal_progress(GOALS[i]) state[i] = { d, a } end end
	look()
	local CW, CH = 298, 138
	local function place(i) return 22+((i-1)%3)*(CW+11), 60+math.floor((i-1)/3)*(CH+10) end
	local function paint()
		ui.header(title)
		for i=1, #GOALS do
			local g, on = GOALS[i], i == sel
			local x, y = place(i)
			local tint = hex(g.hex)
			draw.fillrect(x,y,CW,CH,color.new(6,12,24,190))
			-- a light of its colour, that breathes on the chosen one
			draw.fillrect(x,y,CW,CH,hex(g.hex,on and 34+math.floor(14*math.sin(tick*0.08)) or 14))
			draw.rect(x,y,CW,CH,on and tint or ui.line)
			if on then draw.rect(x+1,y+1,CW-2,CH-2,tint) draw.fillrect(x,y+CH-4,CW,4,tint) end
			local icon = icon_of(g,80)
			if icon then icon:blit(x+10,y+14) end
			local name = T("RT_GL_"..g.id)
			local size = ui.fit(1.05)
			while size > 0.65 and #ui.lines(name,size,CW-106) > 3 do size -= 0.05 end
			ui.wrap(x+100,y+18,name,size,on and color.white or ui.text,__ALEFT,CW-106,3)
			local d, a = state[i][1], state[i][2]
			bar(x+12,y+110,CW-84,8,a > 0 and d/a or 0,d == a and ui.green or tint)
			screen.print(x+CW-12,y+104,d == a and "OK" or d.." / "..a,ui.fit(0.85),d == a and ui.green or ui.dim,0x0,__ARIGHT)
			input.spot(x,y,CW,CH,function () if on then input.press("accept") else sel = i end end)
		end
		ui.footer({ {scancel,T("STRING_BACK")}, {saccept,T("RT_OPEN")}, {__SQUARE,T("RT_TM")} })
	end
	buttons.interval(10,6)
	while true do
		tick += 1
		ui.read()
		paint()
		screen.flip()
		if buttons.left and sel > 1 then sel -= 1 elseif buttons.right and sel < #GOALS then sel += 1
		elseif ui.up() and sel > 3 then sel -= 3 elseif ui.down() and sel <= #GOALS-3 then sel += 3 end
		if ui.cancel() then break end
		if buttons.accept or buttons.released.square then
			local x, y = place(sel)
			local box = { x = x, y = y, w = CW, h = CH, paint = paint }
			if buttons.accept then goal_page(GOALS[sel],box) else history_page(nil,box) end
			look()
			buttons.interval(10,6)
		end
		vol_mp3()
	end
	if from and from.paint then ui.zoom(from,title,true) end
end
