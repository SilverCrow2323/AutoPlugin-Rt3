--[[
	AutoPlugin Rt - what is in the config files, for the panel of the home page.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

function config_stats()
	local s = { active = 0, off = 0, kernel = 0, main = 0, settings = 0, all = 0, games = 0, boot = 0 }
	local section = nil
	for i=1, #tai.raw do
		local line = tai.raw[i]
		local kind, value = tai.classify(line)
		if kind == "section" then section = value
		elseif kind == "plugin" then
			s.active += 1
			if section == "KERNEL" then s.kernel += 1
			elseif section == "main" then s.main += 1
			elseif section == "ALL" then s.all += 1
			elseif section and section:sub(1,4) == "NPXS" then s.settings += 1
			else s.games += 1 end
		elseif line:lower():match("^%s*#[#%s]*%w+0:%S+%.s[ku]prx%s*$") then s.off += 1 end
	end
	local boot = boot_read() or {}
	for i=1, #boot do
		local path, on = boot_plugin(boot[i])
		if path and on then s.boot += 1 end
	end
	s.total = s.active + s.off
	s.errors, s.conflicts = #config_check(), #config_conflicts()
	local mem = am_memories()
	s.free = {}
	for i=1, #mem do s.free[i] = mem[i].name.." "..am_text(mem[i].free) end
	return s
end

-- tall: one figure under the other, for the looks with the menu on the left
function status_panel(s, x, y, w, h, tall)
	draw.fillrect(x,y,w,h,ui.panel)
	ui.frame(x,y,w,h,ui.line)
	draw.fillrect(x,y,w,26,ui.sel)
	screen.print(x+12,y+5,T("RT_ST_TITLE"),ui.fit(0.8),ui.cyan,0x0,__ALEFT,w/2)
	local bad = s.errors + s.conflicts
	screen.print(x+w-12,y+5,bad == 0 and T("RT_CK_OK") or T("RT_PLUGINS").."  >",ui.fit(0.8),bad == 0 and ui.cyan or ui.red,0x0,__ARIGHT,w/2-20)

	local big = {
		{ s.total, "RT_ST_TOTAL", ui.text }, { s.active, "RT_ST_ACTIVE", ui.cyan }, { s.off, "RT_ST_OFF", ui.dim },
		{ s.errors, "RT_ST_ERRORS", s.errors > 0 and ui.red or ui.text }, { s.conflicts, "RT_CF", s.conflicts > 0 and ui.amber or ui.text },
	}
	local small = { { "KERNEL", s.kernel }, { "main", s.main }, { T("RT_ST_SETTINGS"), s.settings }, { "ALL", s.all }, { T("RT_AM_GAMES"), s.games }, { "boot_config", s.boot } }
	-- how much of what is written really loads
	local function bar(by)
		local bw = w-24
		draw.fillrect(x+12,by,bw,6,ui.line)
		if s.total > 0 then
			local on = math.floor(bw*s.active/s.total)
			draw.fillrect(x+12,by,on,6,ui.cyan)
			local er = math.min(on, math.ceil(bw*s.errors/s.total))
			if er > 0 then draw.fillrect(x+12+on-er,by,er,6,ui.red) end
		end
	end
	if tall then
		local ty = y+38
		for i=1, #big do
			screen.print(x+16,ty+2,T(big[i][2]),ui.fit(0.9),ui.text,0x0,__ALEFT,w-110)
			screen.print(x+w-16,ty-2,tostring(big[i][1]),ui.fit(1.15),big[i][3],0x0,__ARIGHT)
			ty += 29
		end
		bar(ty+2)
		ty += 20
		for i=1, #small do
			screen.print(x+16,ty,small[i][1],ui.fit(0.75),ui.dim,0x0,__ALEFT,w-110)
			screen.print(x+w-16,ty,tostring(small[i][2]),ui.fit(0.8),ui.text,0x0,__ARIGHT)
			ty += 20
		end
		for i=1, math.min(#s.free,3) do
			if ty > y+h-20 then break end
			screen.print(x+16,ty+4,T("RT_AM_FREE",s.free[i]),ui.fit(0.75),ui.cyan,0x0,__ALEFT,w-32)
			ty += 20
		end
	else
		local cw = w/#big
		for i=1, #big do
			local cx = x+cw*(i-0.5)
			screen.print(cx,y+31,tostring(big[i][1]),ui.fit(1.35),big[i][3],0x0,__ACENTER)
			screen.print(cx,y+57,T(big[i][2]),ui.fit(0.8),ui.dim,0x0,__ACENTER,cw-10)
			if i > 1 then draw.fillrect(x+cw*(i-1),y+36,1,36,ui.line) end
		end
		bar(y+78)
		local text = ""
		for i=1, #small do text = text..(i > 1 and "   " or "")..small[i][1].." "..small[i][2] end
		screen.print(x+12,y+89,text,ui.fit(0.72),ui.text,0x0,__ALEFT,w*0.62)
		screen.print(x+w-12,y+89,T("RT_AM_FREE",table.concat(s.free,"   ",1,math.min(#s.free,2))),ui.fit(0.72),ui.cyan,0x0,__ARIGHT,w*0.36)
	end
end
