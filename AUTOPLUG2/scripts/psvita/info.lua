--[[
	AutoPlugin2 - plugin details and guide reader.
	Original project license and credits retained in the repository.
]]

-- Row of button hints: { {sprite, text}, ... }  (sprites: 0 O, 1 X, 2 triangle, 3 square)
function draw_keys(keys, x, y, size)
	size = size or 0.9
	for i=1, #keys do
		if buttonskey then buttonskey:blitsprite(x, y, keys[i][1]) end
		screen.print(x+26, y+2, keys[i][2], size, ui.text, color.black, __ALEFT)
		x += 26 + screen.textwidth(keys[i][2], size) + 26
	end
	return x
end

function state_text(state)
	if state == "on" then return T("HUB_STATE_ON"), ui.green
	elseif state == "idle" then return T("HUB_LINE_OFF"), ui.yellow
	elseif state == "part" then return T("HUB_STATE_PART"), ui.orange end
	return T("HUB_STATE_OFF"), ui.dim
end

-- Guides are bundled under guides/ and may be overridden by user-authored
-- Markdown files in ux0:data/AUTOPLUGRT/guides/.
files.mkdir("ux0:data/AUTOPLUGRT/guides/")
files.mkdir("ux0:data/AUTOPLUGRT/guides/images/")

function plugin_guide_path(obj)
    if not obj then return nil end
    local guide_name = obj.guide
    if not guide_name or guide_name == "" then
        local plugin_name = files.nopath(obj.path or obj.name or "plugin"):lower()
        plugin_name = plugin_name:gsub("%.[%w]+$","")
        guide_name = plugin_name..".md"
    end
    local filename = files.nopath(guide_name)
    local user_path = "ux0:data/AUTOPLUGRT/guides/"..filename
    if files.exists(user_path) then return user_path end
    -- the guide in the language of the app, or the English one
    local bundled = { "guides/"..__LANG.."/"..filename, "guides/ENGLISH_US/"..filename }
    for i=1, #bundled do if files.exists(bundled[i]) then return bundled[i] end end
    return nil
end

function plugin_has_guide(obj)
    return plugin_guide_path(obj) != nil
end

-- Sizes of the text in the details and in the guides
local function doc_size(kind) return kind == "heading" and 1.05 or kind == "code" and 0.85 or kind == "table" and 0.9 or 1.0 end
local function doc_step(kind) return math.floor((kind == "heading" and 34 or kind == "code" and 23 or kind == "table" and 23 or 26)*ui.size/100) end

local function add_wrapped(rows, value, kind, size, max_width)
    value = tostring(value or ""):gsub("\r\n","\n"):gsub("\r","\n")
    if value == "" then
        rows[#rows+1] = {kind=kind or "text",text="",height=16}
        return
    end
    -- measured at the size it is drawn with
    size = doc_size(kind)
    local lines = ui.lines(value, size, max_width or 850)
    for i=1, #lines do
        rows[#rows+1] = {kind=kind or "text",text=lines[i],height=lines[i] == "" and 16 or doc_step(kind)}
    end
end

local function markdown_rows(markdown, base_dir)
    local rows = {}
    if type(markdown) != "string" or markdown == "" then return rows end
    local in_code = false
    local chart_data = nil
    local fence = string.char(96)..string.char(96)..string.char(96)
    for raw_line in (markdown:gsub("\r\n","\n"):gsub("\r","\n").."\n"):gmatch("(.-)\n") do
        local line = raw_line
        if chart_data then
            if line:match("^%s*:::%s*$") then
                rows[#rows+1] = {kind="chart",chart=chart_data,height=158}
                chart_data = nil
            else
                local label,value = line:match("^%s*([^|]+)|%s*([%d%.]+)%s*$")
                if label and value then
                    chart_data.values[#chart_data.values+1] = {label=label:gsub("^%s+",""):gsub("%s+$",""),value=tonumber(value) or 0}
                end
            end
        elseif line:match("^%s*:::bar%-chart%s*(.-)%s*$") then
            chart_data = {title=line:match("^%s*:::bar%-chart%s*(.-)%s*$"),values={}}
        elseif line:match("^%s*"..fence) or line:match("^%s*~~~") then
            in_code = not in_code
        elseif in_code then
            add_wrapped(rows,"    "..line,"code",0.62,850)
        elseif line:match("^%s*|") and line:match("|%s*$") then
            if not line:match("^%s*|[%s|:%-]+|%s*$") then
                local cells = {}
                for cell in line:gmatch("|([^|]+)") do
                    cell = cell:gsub("^%s+",""):gsub("%s+$","")
                    cells[#cells+1] = cell
                end
                if #cells > 0 then
                    -- every cell on as many lines as it needs
                    local most, width = 1, math.floor(874/#cells)-16
                    for c=1, #cells do
                        cells[c] = ui.lines(cells[c],doc_size("table"),width)
                        most = math.max(most,#cells[c])
                    end
                    rows[#rows+1] = {kind="table",cells=cells,height=most*doc_step("table")+10}
                end
            end
        else
            local alt, source = line:match("!%[(.-)%]%((.-)%)")
            if source then
                local image_path = source
                if not source:match("^https?://") then
                    local screenshot_name = source:match("^%.%./screenshots/(.+)$")
                    if screenshot_name then
                        image_path = screenshots..screenshot_name
                        if not files.exists(image_path) then image_path = "screenshots/"..screenshot_name end
                    elseif source:sub(1,12) == "screenshots/" then
                        local screenshot_file = source:sub(13)
                        image_path = screenshots..screenshot_file
                        if not files.exists(image_path) then image_path = source end
                    elseif source:sub(1,3) == "../" then
                        image_path = source:sub(4)
                    else
                        image_path = (base_dir or "guides/")..source
                    end
                    local guide_image = nil
                    if image_path:sub(1,11) == "screenshots/" then
                        guide_image = image.load(screenshots..image_path:sub(12)) or image.load(image_path)
                    else
                        guide_image = image.load(image_path)
                    end
                    if guide_image then
                        guide_image:resize(700,394)
                        rows[#rows+1] = {kind="image",image=guide_image,alt=alt,height=408}
                    else
                        add_wrapped(rows,"["..(alt or source).."]","muted",0.62,850)
                    end
                else
                    add_wrapped(rows,"["..(alt or source).."]","muted",0.62,850)
                end
            else
                line = line:gsub("%[([^%]]+)%]%(([^%)]+)%)","%1")
                line = line:gsub("^%s*#+%s*","")
                line = line:gsub("^%s*>%s?","")
                line = line:gsub("^%s*[%*%-%+]%s+","• ")
                line = line:gsub("%*%*(.-)%*%*","%1")
                line = line:gsub("__(.-)__","%1")
                line = line:gsub("%*(.-)%*","%1")
                line = line:gsub(string.char(96).."([^"..string.char(96).."]+)"..string.char(96),"%1")
                line = line:gsub("<[^>]+>","")
                if raw_line:match("^%s*#+%s*") then
                    add_wrapped(rows,string.upper(line),"heading",0.82,850)
                elseif line:match("^%s*[-=][-=]+%s*$") then
                    rows[#rows+1] = {kind="divider",height=12}
                else
                    add_wrapped(rows,line,"text",0.70,850)
                end
            end
        end
    end
    return rows
end

local function document_height(rows)
    local total = 0
    for i=1,#rows do total += rows[i].height or 20 end
    return total
end

local function draw_document_frame(title, rows, scroll_y, footer, modal)
    local x,y,w,h = 0,0,960,544
    if modal then x,y,w,h = 24,20,912,504 end
    if back2 then back2:blit(0,0) end
    if snow then stars.render() end
    wave:blit(0.7,50)

    draw.fillrect(x,y,w,h,color.black:a(modal and 230 or 205))
    draw.rect(x,y,w,h,ui.text)

    local body_x = x+18
    local body_y = y+55
    local body_w = w-36
    local body_h = h-105
    draw.fillrect(body_x,body_y,body_w,body_h,color.black:a(115))
    draw.rect(body_x,body_y,body_w,body_h,color.shine:a(65))

    local current_y = body_y+12-scroll_y
    for i=1,#rows do
        local row = rows[i]
        local row_h = row.height or 20
        if current_y+row_h >= body_y and current_y <= body_y+body_h then
            if row.kind == "heading" then
                draw.fillrect(body_x+7,current_y-2,body_w-14,row_h-6,color.shine:a(45))
                screen.print(body_x+16,current_y+2,row.text,doc_size("heading"),ui.text,0x0,__ALEFT,body_w-32)
            elseif row.kind == "table" then
                local table_x = body_x+7
                local table_w = body_w-14
                local column_count = #row.cells
                local column_w = table_w/math.max(1,column_count)
                draw.fillrect(table_x,current_y-2,table_w,row_h-2,color.new(35,55,75):a(170))
                for cell_index=1,column_count do
                    local cell_x = table_x+(cell_index-1)*column_w
                    if cell_index > 1 then draw.fillrect(cell_x,current_y,1,row_h-4,color.shine:a(70)) end
                    for k=1, #row.cells[cell_index] do screen.print(cell_x+8,current_y+2+(k-1)*doc_step("table"),row.cells[cell_index][k],doc_size("table"),ui.text,0x0,__ALEFT) end
                end
            elseif row.kind == "chart" then
                local chart = row.chart or {}
                local values = chart.values or {}
                if chart.title and chart.title != "" then
                    screen.print(body_x+15,current_y+2,chart.title,0.90,ui.cyan,0x0,__ALEFT,body_w-30)
                end
                local max_value = 1
                for j=1,#values do
                    local value = tonumber(values[j].value) or 0
                    if value > max_value then max_value = value end
                end
                local chart_x = body_x+24
                local chart_w = body_w-48
                local base_y = current_y+126
                draw.fillrect(chart_x,base_y,chart_w,2,ui.dim)
                local slot_w = chart_w/math.max(1,#values)
                for j=1,#values do
                    local bar_h = math.floor((tonumber(values[j].value) or 0)/max_value*78)
                    local bar_w = math.max(12,slot_w*0.58)
                    local bar_x = chart_x+(j-1)*slot_w+(slot_w-bar_w)/2
                    draw.fillrect(bar_x,base_y-bar_h,bar_w,bar_h,color.new(65,145,215))
                    screen.print(bar_x+bar_w/2,base_y-bar_h-15,tostring(values[j].value),0.75,ui.text,0x0,__ACENTER)
                    screen.print(bar_x+bar_w/2,base_y+5,tostring(values[j].label),0.75,ui.dim,0x0,__ACENTER,slot_w-3)
                end
            elseif row.kind == "image" and row.image then
                draw.fillrect(body_x+8,current_y-2,body_w-16,row_h-3,color.black:a(130))
                row.image:blit(body_x+body_w/2-350,current_y)
            elseif row.kind == "divider" then
                draw.fillrect(body_x+12,current_y+4,body_w-24,1,ui.dim)
            else
                local text_color = ui.text
                if row.kind == "code" then text_color = color.new(170,205,225)
                elseif row.kind == "muted" then text_color = ui.dim end
                screen.print(body_x+15,current_y+1,row.text or "",doc_size(row.kind),text_color,0x0,__ALEFT,body_w-30)
            end
        end
        current_y += row_h
    end

    -- drawn after the rows, so that a row half way out does not cover the title or the buttons
    draw.fillrect(x+1,y+1,w-2,body_y-y-1,color.new(6,10,20))
    draw.fillrect(x+1,body_y+body_h,w-2,y+h-body_y-body_h-1,color.new(6,10,20))
    draw.fillrect(x,y,w,43,ui.sel)
    draw.fillrect(x,y+42,w,2,ui.cyan)
    screen.print(x+w/2,y+11,title,1.05,ui.text,0x0,__ACENTER,w-40)

    local total = document_height(rows)
    local max_scroll = math.max(0,total-body_h+18)
    if max_scroll > 0 then
        local track_y = body_y+5
        local track_h = body_h-10
        local thumb_h = math.max(26,track_h*body_h/(total+18))
        local thumb_y = track_y+(track_h-thumb_h)*(scroll_y/max_scroll)
        draw.fillrect(x+w-9,track_y,4,track_h,color.shine:a(65))
        draw.fillrect(x+w-9,thumb_y,4,thumb_h,color.new(0,220,110))
    end

    draw_keys(footer,x+18,y+h-31)
    screen.flip()
    return max_scroll
end

local function update_document_scroll(scroll_y, max_scroll)
    if buttons.up then scroll_y -= 32 end
    if buttons.down then scroll_y += 32 end
    if buttons.analogly < -60 then scroll_y -= math.max(9,math.floor(math.abs(buttons.analogly)/3)) end
    if buttons.analogly > 60 then scroll_y += math.max(9,math.floor(math.abs(buttons.analogly)/3)) end
    if scroll_y < 0 then scroll_y = 0 end
    if scroll_y > max_scroll then scroll_y = max_scroll end
    return scroll_y
end

local function open_guide_overlay(obj)
    local guide_path = plugin_guide_path(obj)
    if not guide_path then return end
    local guide_text = files.read(guide_path)
    if not guide_text then return end
    local base_dir = guide_path:match("^(.*)/[^/]+$")
    if not base_dir then base_dir = "guides" end
    local rows = markdown_rows(guide_text,base_dir.."/")
    if #rows == 0 then add_wrapped(rows,T("HUB_NO_README"),"text",0.7,850) end

    for step=1,9 do
        buttons.read()
        if back2 then back2:blit(0,0) end
        if snow then stars.render() end
        wave:blit(0.7,50)
        local ww = 912*step/9
        local hh = 504*step/9
        draw.fillrect(480-ww/2,272-hh/2,ww,hh,color.black:a(225))
        draw.rect(480-ww/2,272-hh/2,ww,hh,ui.text)
        screen.flip()
        os.delay(12)
    end

    local scroll_y = 0
    buttons.interval(10,6)
    while true do
        buttons.read()
        local max_scroll = draw_document_frame(T("HUB_GUIDE").." - "..plugin_title(obj),rows,scroll_y,{ {scancel,T("STRING_BACK")} },true)
        scroll_y = update_document_scroll(scroll_y,max_scroll)
        if buttons.cancel then os.delay(100) return end
        vol_mp3()
    end
end

function plugin_open_guide(obj)
    return open_guide_overlay(obj)
end

-- Small list over the current screen. Returns the index chosen, or nil.
function popup_menu(title, items)
	-- as wide as the longest text needs, and a list that scrolls when it is taller than the screen
	local most = math.min(#items,9)
	local w = math.max(420, screen.textwidth(title,1.0)+60)
	for i=1, #items do w = math.max(w, screen.textwidth(items[i],1.0)+80) end
	w = math.min(w,900)
	local heads = ui.lines(title,1.0,w-40)
	local step = math.floor(21*ui.size/100+0.5)
	local top = 20 + math.min(#heads,3)*step + 12
	local h = top + most*40 + 14
	local x, y = 480-w/2, 272-h/2
	local sel, first = 1, 1
	buttons.interval(10,6)
	while true do
		buttons.read()
		if back2 then back2:blit(0,0) end
		if snow then stars.render() end
		wave:blit(0.7,50)
		draw.fillrect(x, y, w, h, color.black:a(215))
		draw.rect(x, y, w, h, ui.text)
		ui.wrap(480, y+18, title, 1.0, ui.text, __ACENTER, w-40, 3)
		if sel < first then first = sel elseif sel > first+most-1 then first = sel-most+1 end
		for i=first, first+most-1 do
			local ry = y + top + (i-first)*40
			if i == sel then draw.fillrect(x+8, ry, w-(#items > most and 24 or 16), 36, color.shine:a(90)) end
			local size = ui.fit_width(items[i],1.0,w-60)
			screen.print(480, ry+18-math.floor(step*size/2), items[i], size, ui.text, 0x0, __ACENTER, w-60)
		end
		if #items > most then
			local bar = most*40
			draw.fillrect(x+w-10, y+top, 4, bar, color.shine:a(60))
			draw.fillrect(x+w-10, y+top+bar*(first-1)/#items, 4, bar*most/#items, ui.cyan)
		end
		screen.flip()
		if buttons.up or buttons.analogly < -60 then sel = sel - 1 if sel < 1 then sel = #items end end
		if buttons.down or buttons.analogly > 60 then sel = sel + 1 if sel > #items then sel = 1 end end
		if buttons.accept then return sel end
		if buttons.cancel then return nil end
		vol_mp3()
	end
end

local function make_plugin_rows(obj, screenshot)
	local rows = {}
	add_wrapped(rows, obj.desc or "", "text", 0.8, 850)
	add_wrapped(rows, "", "text")
	if screenshot then rows[#rows+1] = {kind="image",image=screenshot,height=408} end

	add_wrapped(rows, T("HUB_INFO"), "heading", 0.85, 850)
	add_wrapped(rows, T("HUB_STATE")..": "..state_text(plugin_look(obj)), "text", 0.8, 850)
	if plugin_author(obj) != "" then add_wrapped(rows, T("HUB_AUTHOR")..": "..plugin_author(obj), "text", 0.8, 850) end
	local lines = plugin_lines(obj)
	for i=1, #lines do
		local where = {}
		for s=1, #lines[i].sections do
			local section = lines[i].sections[s]
			if obj.games and section == "?" then section = table.concat(obj.games, ", ") elseif section == "?" then section = T("HUB_PICK_GAME") elseif section == "?*" then section = T("HUB_PICK_ANY") else section = "*"..section end
			where[#where+1] = section
		end
		add_wrapped(rows, lines[i].file.."  -  "..table.concat(where, ", "), "text", 0.8, 850)
	end
	local games = plugin_games(obj)
	if #games > 0 then add_wrapped(rows, T("HUB_ACTIVE_IN")..": "..table.concat(games, ", "), "text", 0.8, 850) end
	if obj.needs then add_wrapped(rows, T("HUB_NEEDS")..": "..table.concat(obj.needs, ", "), "text", 0.8, 850) end
	if obj.clash then add_wrapped(rows, T("HUB_NOT_WITH")..": "..table.concat(obj.clash, ", "), "text", 0.8, 850) end
	local app = plugin_companion(obj)
	if app then add_wrapped(rows, T("HUB_APP")..": "..app.name, "text", 0.8, 850) end

	add_wrapped(rows, "", "text")
	add_wrapped(rows, "README", "heading", 0.85, 850)
	if obj.readme then
		local readme = markdown_rows(obj.readme, "")
		for i=1, #readme do rows[#rows+1] = readme[i] end
	else
		add_wrapped(rows, T("HUB_NO_README"), "muted", 0.8, 850)
	end
	return rows
end

-- What X does on a plugin, in the list and in the details. True when something changed.
function plugin_action(obj)
	local look = plugin_look(obj)
	if look == "off" then return plugins_installation(obj) end

	local items, what = {}, {}
	local function add(text, id) items[#items+1] = text what[#what+1] = id end
	if plugin_can_switch(obj) then add(T(look == "idle" and "HUB_TURN_ON" or "HUB_TURN_OFF"), "switch") end
	local games = plugin_games(obj)
	if #games > 0 then add(T("HUB_OTHER_GAME"), "game") end
	add(T("HUB_REINSTALL"), "again")
	add(T("HUB_UNINSTALL"), "remove")
	if plugin_has_guide(obj) then add(T("HUB_GUIDE"), "guide") end
	local n = popup_menu(plugin_title(obj).."  -  "..state_text(look), items)
	if not n then return false end

	if what[n] == "switch" then return plugin_switch(obj) end
	if what[n] == "guide" then plugin_open_guide(obj) return false end
	if what[n] == "game" then return plugins_installation(obj) end
	if what[n] == "again" then
		local idle = plugin_idle_lines(obj)
		return plugins_installation(obj, { section = games[1] or (idle[1] and plugin_pick(obj) and idle[1].section) or nil })
	end
	local removed, reason = plugin_erase(obj)
	if reason then os.message(reason)
	elseif removed then
		if back2 then back2:blit(0,0) end
		ui.note(plugin_title(obj).."\n\n"..T("STRING_UNINSTALLED"))
		os.delay(900)
	end
	return removed
end

local function load_details(obj)
	local onNetGetFileOld = onNetGetFile
	onNetGetFile = nil
	local screenshot = nil
	if obj.id then
		screenshot = image.load(screenshots..obj.id)
		if not screenshot and wlan.isconnected() then
			if http_file(string.format("https://raw.githubusercontent.com/%s/%s/master/screenshots/%s",APP_REPO,APP_PROJECT,obj.id), screenshots..obj.id) then
				screenshot = image.load(screenshots..obj.id)
			end
		end
		if screenshot then
			screenshot:resize(700,394)
			screenshot:setfilter(__IMG_FILTER_LINEAR,__IMG_FILTER_LINEAR)
		end
	end
	if obj.link and not obj.readme and wlan.isconnected() then
		local tmp = "ux0:data/AUTOPLUGRT/tmp.txt"
		if http_file(obj.link, tmp) then obj.readme = files.read(tmp) end
		files.delete(tmp)
	end
	onNetGetFile = onNetGetFileOld
	return screenshot
end

function plugin_info(obj)
	if not obj then return end
	local screenshot = load_details(obj)
	local rows = make_plugin_rows(obj, screenshot)
	local guide = plugin_has_guide(obj)
	local scroll_y = 0
	buttons.interval(10,6)
	while true do
		buttons.read()
		local keys = { {scancel, T("STRING_BACK")}, {saccept, plugin_look(obj) == "off" and T("HUB_INSTALL") or T("HUB_ACTIONS")} }
		if guide then keys[3] = {__TRIANGLE, T("HUB_GUIDE")} end
		local max_scroll = draw_document_frame(plugin_title(obj).."   "..(obj.v or ""), rows, scroll_y, keys, false)
		scroll_y = update_document_scroll(scroll_y, max_scroll)
		if buttons.cancel then os.delay(100) return end
		if buttons.accept and plugin_action(obj) then rows = make_plugin_rows(obj, screenshot) end
		if buttons.released.triangle and guide then plugin_open_guide(obj) end
		vol_mp3()
	end
end
