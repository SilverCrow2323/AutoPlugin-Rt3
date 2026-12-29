--[[
	AutoPlugin Rt - the last page before a restart: what to hold if the Vita does not start again, with the buttons drawn.
	The app is closed when these words are needed, so everything is on one screen, to be read or photographed.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

local FACE = { cross = 1, circle = 0, triangle = 2, square = 3 }

-- One key of the console, as it is on it. Gives back how wide it is
local function cap(x, y, name, dry)
	local face = FACE[name]
	local text = name == "power" and T("RT_RS_POWER") or name:upper()
	local w = face and 44 or math.max(44,screen.textwidth(text,0.95)+24)
	if dry then return w end
	draw.fillrect(x,y+3,w,32,color.new(0,0,0,120))
	draw.fillrect(x,y,w,32,color.new(28,36,54))
	draw.fillrect(x,y,w,14,color.new(44,54,78))
	draw.rect(x,y,w,32,ui.cyan)
	if face and buttonskey then buttonskey:blitsprite(x+12,y+6,face) else screen.print(x+w/2,y+8,text,0.95,ui.text,0x0,__ACENTER) end
	return w
end
-- combos: { "l" } or { "square", "r+square" }, one or the other. They end at x
local function caps(x, y, combos)
	local parts = {}
	for i=1, #combos do
		if i > 1 then parts[#parts+1] = { word = T("RT_RS_OR") } end
		local first = true
		for k in combos[i]:gmatch("[^+]+") do
			if not first then parts[#parts+1] = { word = "+" } end
			parts[#parts+1] = { key = k }
			first = false
		end
	end
	local wide = 0
	for i=1, #parts do
		local p = parts[i]
		p.w = p.key and cap(0,0,p.key,true) or screen.textwidth(p.word,0.85)+16
		wide += p.w
	end
	x -= wide
	for i=1, #parts do
		local p = parts[i]
		if p.key then cap(x,y,p.key) else screen.print(x+p.w/2,y+9,p.word,0.85,ui.dim,0x0,__ACENTER) end
		x += p.w
	end
	return wide
end

-- What can be done from a Vita that does not start, the lightest thing first
function restart_ways()
	local out = { { icon = ICON.start, title = T("RT_RS_STUCK"), text = T("RT_RS_STUCK_D"), keys = { "l" }, tint = ui.amber } }
	local z = zeppelin_settings and plugin_file_active and plugin_file_active("taizeppelin.skprx") and zeppelin_settings()
	local keys = {}
	if z then
		if z.graphic != "off" then keys[#keys+1] = z.graphic end
		if z.text != "off" then keys[#keys+1] = z.text end
	end
	out[2] = { icon = ICON.recovery, title = T("RT_RS_ZEP"), text = T(#keys > 0 and "RT_RS_ZEP_D" or "RT_RS_ZEP_NO"), keys = keys, tint = #keys > 0 and ui.cyan or ui.dim }
	-- PlayStation TV has other buttons for it
	if device_real() != "PlayStation TV" then out[3] = { icon = ICON.wrench, title = T("RT_RS_SAFE"), text = T("RT_RS_SAFE_D"), keys = { "r+ps+power" }, tint = ui.magenta } end
	return out
end

-- True to restart, false to close the app and leave it for later
function restart_page()
	local ways, n = restart_ways(), #session_changes()
	local kept = files.exists(tai.path..".bak")
	local before, X, Y, W, H = ui.still, 30, 14, 900, 516
	ui.still = true
	sfx.play("done")
	local function paint()
		ui.back()
		input.cover()
		ui.window(X,Y,W,H)
		draw.fillrect(X,Y,W,64,ui.sel)
		draw.fillrect(X,Y+64,W,2,ui.cyan)
		if ui.small then ui.small:blitsprite(X+18,Y+18,ICON.refresh) end
		screen.print(X+60,Y+9,T("RT_RS_TITLE"),ui.fit_width(T("RT_RS_TITLE"),1.25,W-80),ui.text,0x0,__ALEFT,W-80)
		local line = (n > 0 and T("RT_RS_LINE",n).."  " or "")..(kept and T("RT_RS_SAVED") or "")
		screen.print(X+60,Y+40,line,ui.fit_width(line,0.8,W-80),ui.dim,0x0,__ALEFT,W-80)
		local h = 122
		for i=1, #ways do
			local w, y = ways[i], Y+76+(i-1)*(h+6)
			draw.fillrect(X+14,y,W-28,h,ui.panel)
			ui.frame(X+14,y,W-28,h,ui.line)
			draw.fillrect(X+14,y,4,h,w.tint)
			if ui.small then ui.small:blitsprite(X+30,y+10,w.icon) end
			local wide = #w.keys > 0 and caps(X+W-30,y+8,w.keys) or 0
			screen.print(X+68,y+15,w.title,ui.fit_width(w.title,ui.fit(1.0),W-120-wide),w.tint,0x0,__ALEFT,W-120-wide)
			-- the text gets smaller until the whole of it is in the box
			local size = ui.fit(0.95)
			while size > 0.6 and #ui.lines(w.text,size,W-68)*math.floor(21*size*ui.size/100+0.5) > h-52 do size -= 0.05 end
			ui.wrap(X+34,y+48,w.text,size,ui.text,__ALEFT,W-68)
		end
		ui.buttons(Y+H-46,36,{ {saccept,T("RT_RS_NOW")}, {scancel,T("RT_RS_LATER")} })
	end
	ui.unroll(X,Y,W,H,ui.back)
	-- who holds the button that closed the app has not answered yet
	buttons.interval(600,6)
	local answer
	while answer == nil do
		buttons.read()
		paint()
		screen.flip()
		if buttons.accept then answer = true elseif buttons.cancel then answer = false end
	end
	ui.unroll(X,Y,W,H,ui.back,true)
	ui.still = before
	return answer
end
