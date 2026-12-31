--[[
	AutoPlugin2 - plugin details, with the guide in them.
	Original project license and credits retained in the repository.
]]

-- Row of button hints: { {sprite, text}, ... }  (sprites: 0 O, 1 X, 2 triangle, 3 square)
function draw_keys(keys, x, y, size)
	size = size or 0.9
	-- smaller when the row would go out of its window
	local _, edge = ui.edges(x, y)
	local over = true
	while over and size > 0.5 do
		local wide = -26
		for i=1, #keys do wide += 52 + screen.textwidth(keys[i][2], size) end
		over = x+wide > edge
		if over then size -= 0.05 end
	end
	for i=1, #keys do
		if buttonskey then buttonskey:blitsprite(x, y, keys[i][1]) end
		screen.print(x+26, y+2, keys[i][2], size, ui.text, color.black, __ALEFT)
		input.spot(x-8, y-10, 42+screen.textwidth(keys[i][2], size), 38, input.action(keys[i][1]))
		x += 26 + screen.textwidth(keys[i][2], size) + 26
	end
	return x
end

function state_text(state)
	if state == "on" then return T("HUB_STATE_ON"), ui.green
	elseif state == "idle" then return T("HUB_LINE_OFF"), ui.red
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

-- Sizes of the text in the details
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

-- A README written for a web page, made ready for the lines below: HTML, badges, references and signs the
-- font does not have go away. What is inside a code block stays as it is. nil when it is a web page.
local ENTITY = { amp = "&", lt = "<", gt = ">", quot = '"', apos = "'", nbsp = " ", copy = "(c)", reg = "(R)", trade = "TM", mdash = "-", ndash = "-", hellip = "...", middot = "-", bull = "-", rarr = "->", larr = "<-", times = "x" }
local function plain_part(t)
    t = t:gsub("<!%-%-.-%-%->","")
    t = t:gsub("<(https?://[^>%s]+)>","%1")
    t = t:gsub("<[bB][rR]%s*/?>","\n"):gsub("<[hH]%d[^>]*>%s*","\n\n# "):gsub("<[lL][iI][^>]*>%s*","\n- ")
    t = t:gsub("</[hH]%d>","\n\n"):gsub("</[pP]>","\n\n"):gsub("</[dD][iI][vV]>","\n"):gsub("</[tT][rR]>","\n"):gsub("</[tT][dDhH]>","  ")
    t = t:gsub("</?%a[^>]*>","")
    t = t:gsub("%[!%[[^%]]*%]%([^%)]*%)%]%([^%)]*%)",""):gsub("%[!%[[^%]]*%]%[[^%]]*%]%]%([^%)]*%)",""):gsub("%[!%[[^%]]*%]%[[^%]]*%]%]%[[^%]]*%]","")
    t = t:gsub("!%[[^%]]*%]%(https?://[^%)]*%)",""):gsub("!%[[^%]]*%]%[[^%]]*%]","")
    t = t:gsub("%[([^%]]+)%]%[[^%]]*%]","%1")
    t = ("\n"..t):gsub("\n%s*%[[^%]\n]+%]:%s*%S[^\n]*",""):sub(1)
    t = t:gsub("&(%a+);",function (n) return ENTITY[n:lower()] or "" end)
    t = t:gsub("&#(%d+);",function (n) n = tonumber(n) return n and n >= 32 and n < 127 and string.char(n) or "" end)
    t = t:gsub("\226\156[\133\147\148]\239?\184?\143?","OK"):gsub("\226\157\140",T("NO")):gsub("\226\156[\149-\152]",T("NO"))
    t = t:gsub("[\240-\247][\128-\191]+",""):gsub("\239\184\143",""):gsub("\226\128\141",""):gsub("\226[\152-\159\172\173][\128-\191]","")
    return t
end
function markdown_plain(text)
    if type(text) != "string" then return nil end
    text = text:gsub("^\239\187\191",""):gsub("\r\n","\n"):gsub("\r","\n")
    local head = text:sub(1,600):lower()
    if head:find("<!doctype",1,true) or head:find("<html",1,true) or text:sub(1,1) == "{" then return nil end
    local fence = string.char(96)..string.char(96)..string.char(96)
    local out, at = "", 1
    while true do
        local a = text:find(fence,at,true)
        local b = a and text:find(fence,a+3,true)
        if not b then out = out..plain_part(text:sub(at)) break end
        out = out..plain_part(text:sub(at,a-1))..text:sub(a,b+2)
        at = b+3
    end
    -- lines with nothing left but marks, and too many empty ones
    out = out:gsub("\n[ \t|%-:#>·•]+\n","\n\n"):gsub("\n[ \t]+\n","\n\n"):gsub("\n\n\n+","\n\n"):gsub("^%s+","")
    return out
end

-- Of a README only what serves to use the plugin: buttons, settings, how to use it. Not how it is built,
-- who is thanked or what changed. Without such a part, its first lines.
local USE = { "usage", "how to use", "how it works", "control", "button", "combo", "shortcut", "keys", "hotkey", "config", "setting", "option", "feature", "menu", "use ", "using", "note", "compatib", "limit", "faq", "trouble", "known issue" }
local NOT = { "build", "compil", "credit", "licen", "thank", "changelog", "change log", "todo", "to do", "contribut", "source", "develop", "depend", "donat", "support me", "requirement", "download", "install" }
function readme_useful(text)
    if type(text) != "string" then return nil end
    local function has_word(title, list) title = title:lower().." " for i=1, #list do if title:find(list[i],1,true) then return true end end return false end
    local first, out, now, level, keep, drop, fence = {}, {}, "", 0, false, false, false
    for line in (text.."\n"):gmatch("(.-)\n") do
        if line:match("^%s*"..string.char(96,96,96)) then fence = not fence end
        local marks, title = line:match("^%s*(#+)%s*(.-)%s*#*%s*$")
        if marks and not fence then
            -- a part inside one that is kept, or left out, follows it
            if level == 0 or #marks <= level or not keep and not drop then
                drop = has_word(title,NOT)
                keep = not drop and has_word(title,USE)
                level = #marks
            elseif keep and has_word(title,NOT) then keep = false drop = true level = #marks end
            now = "in"
            if keep then out[#out+1] = line end
        elseif now == "" or #out == 0 and not keep and #first < 12 and not (now == "in" and level > 1) then
            if #first < 12 then first[#first+1] = line end
        elseif keep then out[#out+1] = line end
    end
    if #out < 2 then out = first end
    while #out > 90 do table.remove(out) end
    local result = table.concat(out,"\n"):gsub("^%s+",""):gsub("%s+$","")
    return result != "" and result or nil
end

-- A box with a coloured edge, a chain of steps, a row of icons
local TONES = { info = {0,190,230}, ok = {60,210,110}, warn = {255,180,50}, stop = {255,90,90} }
local function add_block(rows, b)
    if b.kind == "box" then
        local lines = {}
        for i=1, #b.lines do
            local part = ui.lines((b.lines[i]:gsub("^%s*[%*%-]%s+","• ")),doc_size("text"),820)
            for k=1, #part do lines[#lines+1] = part[k] end
        end
        local head = b.title != "" and ui.lines(b.title,doc_size("heading"),820) or {}
        rows[#rows+1] = { kind = "box", tone = TONES[b.tone] or TONES.info, head = head, lines = lines, height = #head*doc_step("heading")+#lines*doc_step("text")+26 }
    elseif b.kind == "flow" then
        for i=1, #b.lines do
            local cells = {}
            for cell in (b.lines[i].."->"):gmatch("(.-)%s*%->%s*") do if cell:match("%S") then cells[#cells+1] = cell:gsub("^%s+","") end end
            if #cells > 0 then
                local width, most = math.floor((874-(#cells-1)*34)/#cells), 1
                for c=1, #cells do cells[c] = ui.lines(cells[c],doc_size("table"),width-20) most = math.max(most,#cells[c]) end
                rows[#rows+1] = { kind = "flow", cells = cells, width = width, height = most*doc_step("table")+34 }
            end
        end
    elseif b.kind == "icons" then
        local items = {}
        for i=1, #b.lines do
            local path, name = b.lines[i]:match("^%s*([^|]+)|%s*(.-)%s*$")
            if path then items[#items+1] = { path = path:gsub("%s+$",""), name = name } end
        end
        for at=1, #items, 6 do
            local row, most = {}, 1
            for i=at, math.min(#items,at+5) do
                local lines = ui.lines(items[i].name,0.8,136)
                most = math.max(most,math.min(#lines,3))
                row[#row+1] = { path = items[i].path, lines = lines }
            end
            rows[#rows+1] = { kind = "icons", items = row, height = 96+most*20+12 }
        end
    end
end

local function markdown_rows(markdown, base_dir)
    local rows = {}
    if type(markdown) != "string" or markdown == "" then return rows end
    local in_code = false
    local chart_data = nil
    local fence = string.char(96)..string.char(96)..string.char(96)
    local in_table, table_n = false, 0
    local block = nil	-- :::box, :::flow and :::icons, up to the line with only :::
    for raw_line in (markdown:gsub("\r\n","\n"):gsub("\r","\n").."\n"):gmatch("(.-)\n") do
        local line = raw_line
        if not line:match("^%s*|") then in_table, table_n = false, 0 end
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
        elseif block then
            if line:match("^%s*:::%s*$") then add_block(rows,block) block = nil
            else block.lines[#block.lines+1] = (line:gsub("%*%*(.-)%*%*","%1")) end
        elseif line:match("^%s*:::box") or line:match("^%s*:::flow") or line:match("^%s*:::icons") then
            local kind, rest = line:match("^%s*:::(%a+)%s*(.-)%s*$")
            local tone, title = nil, rest
            if kind == "box" then tone, title = rest:match("^(%a+)%s*(.*)$") end
            block = { kind = kind, tone = tone or "info", title = title or "", lines = {} }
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
                    table_n = in_table and table_n+1 or 1
                    in_table = true
                    rows[#rows+1] = {kind="table",cells=cells,n=table_n,height=most*doc_step("table")+10}
                end
            end
        else
            local alt, source = line:match("!%[(.-)%]%((.-)%)")
            if source then
                local image_path = source
                if base_dir != "" and not source:match("^https?://") then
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
                        if base_dir != "" then add_wrapped(rows,"["..(alt or source).."]","muted",0.62,850) end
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

-- The rows inside a box, moved up by scroll_y. What sticks out is covered by who calls
local function draw_rows(rows, scroll_y, body_x, body_y, body_w, body_h)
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
                local head = row.n == 1
                draw.fillrect(table_x,current_y-2,table_w,row_h-2,head and color.new(10,92,98):a(230) or (row.n or 0)%2 == 0 and color.new(16,34,52):a(200) or color.new(26,48,70):a(200))
                if not head then draw.fillrect(table_x,current_y-2,4,row_h-2,ui.cyan) end
                for cell_index=1,column_count do
                    local cell_x = table_x+(cell_index-1)*column_w
                    if cell_index > 1 then draw.fillrect(cell_x,current_y,1,row_h-4,color.shine:a(70)) end
                    for k=1, #row.cells[cell_index] do screen.print(cell_x+8,current_y+2+(k-1)*doc_step("table"),row.cells[cell_index][k],doc_size("table"),head and color.white or cell_index == 1 and column_count > 1 and ui.cyan or ui.text,0x0,__ALEFT) end
                end
            elseif row.kind == "pair" then
                -- a coloured edge, the name in a darker cell
                draw.fillrect(body_x+7,current_y-2,body_w-14,row_h-2,color.new(16,34,52):a(200))
                draw.fillrect(body_x+7,current_y-2,206,row_h-2,color.new(10,64,74):a(200))
                draw.fillrect(body_x+7,current_y-2,4,row_h-2,row.tint or ui.cyan)
                for k=1, #row.cells[1] do screen.print(body_x+20,current_y+2+(k-1)*doc_step("table"),row.cells[1][k],doc_size("table"),ui.cyan,0x0,__ALEFT) end
                for k=1, #row.cells[2] do screen.print(body_x+224,current_y+2+(k-1)*doc_step("table"),row.cells[2][k],doc_size("table"),row.tint or ui.text,0x0,__ALEFT) end
            elseif row.kind == "box" then
                local t = row.tone
                draw.fillrect(body_x+7,current_y,body_w-22,row_h-10,color.new(math.floor(t[1]*0.16),math.floor(t[2]*0.16),math.floor(t[3]*0.16),235))
                draw.rect(body_x+7,current_y,body_w-22,row_h-10,color.new(t[1],t[2],t[3],120))
                draw.fillrect(body_x+7,current_y,5,row_h-10,color.new(t[1],t[2],t[3]))
                local ty = current_y+9
                for k=1, #row.head do screen.print(body_x+26,ty,row.head[k],doc_size("heading"),color.new(t[1],t[2],t[3]),0x0,__ALEFT) ty = ty+doc_step("heading") end
                for k=1, #row.lines do screen.print(body_x+26,ty,row.lines[k],doc_size("text"),ui.text,0x0,__ALEFT) ty = ty+doc_step("text") end
            elseif row.kind == "flow" then
                local n, fx = #row.cells, body_x+12
                for c=1, n do
                    draw.fillrect(fx,current_y,row.width,row_h-14,color.new(10,64,74):a(220))
                    draw.rect(fx,current_y,row.width,row_h-14,ui.cyan)
                    local ty = current_y+(row_h-14-#row.cells[c]*doc_step("table"))/2+2
                    for k=1, #row.cells[c] do screen.print(fx+row.width/2,ty+(k-1)*doc_step("table"),row.cells[c][k],doc_size("table"),ui.text,0x0,__ACENTER) end
                    fx += row.width
                    if c < n then
                        local my = math.floor(current_y+(row_h-14)/2)
                        draw.fillrect(fx+5,my-1,16,3,ui.magenta)
                        for k=0, 6 do draw.fillrect(fx+21+k,my-6+k,1,13-2*k,ui.magenta) end
                    end
                    fx += 34
                end
            elseif row.kind == "icons" then
                local n = #row.items
                local slot = math.min(150,math.floor((body_w-30)/n))
                local ix = body_x+(body_w-slot*n)/2
                for k=1, n do
                    local it = row.items[k]
                    local icon = ui.picture(it.path,80,80) or ui.picture("imgs/nocover.png",80,80)
                    draw.fillrect(ix+slot/2-44,current_y,88,88,color.black:a(130))
                    if icon then icon:blit(ix+slot/2-40,current_y+4) end
                    for l=1, math.min(#it.lines,3) do screen.print(ix+slot/2,current_y+94+(l-1)*20,it.lines[l],0.8,ui.text,0x0,__ACENTER) end
                    ix += slot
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
                elseif row.kind == "green" then text_color = ui.green
                elseif row.kind == "muted" then text_color = ui.dim end
                screen.print(body_x+15,current_y+1,row.text or "",doc_size(row.kind),text_color,0x0,__ALEFT,body_w-30)
            end
        end
        current_y += row_h
    end
end

-- Bar at the right of the box. Returns how much there is to scroll
local function draw_rows_bar(rows, scroll_y, x, w, body_y, body_h)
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
    return max_scroll
end

local function update_document_scroll(scroll_y, max_scroll)
    -- with a stick the page glides, with the arrows and the finger it goes by steps
    if buttons.up and input.stick == 0 then scroll_y -= 32 end
    if buttons.down and input.stick == 0 then scroll_y += 32 end
    scroll_y += math.floor(input.stick)
    if scroll_y < 0 then scroll_y = 0 end
    if scroll_y > max_scroll then scroll_y = max_scroll end
    return scroll_y
end

-- The options of a page, over it: what each one is set to is on its right and left and right change it.
-- rows(): { text, desc, value, step(way) } or { text, desc, on, funct } or { text, desc, value, funct, leave = true }, that closes it
function options_window(title, rows, behind)
	local list, sel = rows(), 1
	local W, STEP, HEAD = 760, 42, 50
	local before = ui.still
	local x, w = 480-W/2, W
	local function size() STEP = math.min(42,math.floor(400/#list)) local h = HEAD+#list*STEP+70 return math.max(6,272-h/2), h end
	local y, h = size()
	ui.still = true
	local function under()
		behind()
		draw.fillrect(0,0,960,544,color.new(0,0,0,130))
	end
	ui.unroll(x,y,w,h,under)
	buttons.interval(10,6)
	local light = nil
	local function paint()
		under()
		input.cover()
		y, h = size()
		ui.window(x,y,w,h)
		draw.fillrect(x,y,w,38,ui.sel)
		draw.fillrect(x,y,5,38,ui.magenta)
		if ui.small then ui.small:blitsprite(x+14,y+5,ICON.options) end
		screen.print(x+52,y+10,title,1.0,ui.cyan,0x0,__ALEFT,w-70)
		-- the light runs to the chosen row
		local to = y+HEAD+(sel-1)*STEP
		light = ui.anim and light and light+(to-light)*0.4 or to
		if math.abs(to-light) < 1 then light = to end
		draw.fillrect(x+10,math.floor(light),w-20,STEP-4,ui.sel)
		draw.fillrect(x+10,math.floor(light),3,STEP-4,ui.cyan)
		for i=1, #list do
			local it, ry, on = list[i], y+HEAD+(i-1)*STEP, i == sel
			input.row(x+10,ry,w-20,STEP-4,on)
			if ui.small and it.icon then ui.small:blitsprite(x+20,ry+math.floor((STEP-32)/2),it.icon,on and 255 or 180) end
			local room = it.on != nil and 80 or it.step and 330 or it.value and 260 or 0
			local name = it.text..(it.step and ":" or "")
			screen.print(x+58,ry+math.floor((STEP-4)/2)-8,name,ui.fit_width(name,ui.fit(1.0),w-90-room),on and ui.text or ui.dim,0x0,__ALEFT,w-90-room)
			if it.on != nil then ui.switch(x+w-24,ry+math.floor((STEP-4)/2),it.on)
			elseif it.step then
				if on then
					screen.print(x+w-330,ry+math.floor((STEP-4)/2)-8,"<",0.95,ui.magenta,0x0,__ALEFT)
					screen.print(x+w-24,ry+math.floor((STEP-4)/2)-8,">",0.95,ui.magenta,0x0,__ARIGHT)
				end
				screen.print(x+w-177,ry+math.floor((STEP-4)/2)-8,it.value,ui.fit_width(it.value,0.95,270),ui.cyan,0x0,__ACENTER,276)
			elseif it.value then screen.print(x+w-24,ry+math.floor((STEP-4)/2)-8,it.value,0.9,ui.cyan,0x0,__ARIGHT,240) end
		end
		local now = list[sel]
		draw.fillrect(x+16,y+h-62,w-32,1,ui.line)
		if now.desc then
			local line = tostring(now.desc)
			screen.print(480,y+h-56,line,ui.fit_width(line,0.75,w-40),ui.dim,0x0,__ACENTER,w-36)
		end
		ui.buttons(y+h-36,30,{ {saccept,T(now.names and "RT_CHOOSE" or (now.step or now.on != nil) and "RT_CHANGE" or "RT_OPEN")}, {scancel,"OK"} })
	end
	while true do
		ui.press()
		paint()
		screen.flip()
		if ui.up() then sel = (sel-2) % #list + 1 end
		if ui.down() then sel = sel % #list + 1 end
		local way = buttons.released.left and -1 or buttons.released.right and 1 or 0
		now = list[sel]
		local gone = false
		if way != 0 and now.step then now.step(way) list = rows()
		elseif way != 0 and now.on != nil and now.on != (way == 1) then now.funct() list = rows()
		elseif buttons.accept then
			if now.step then ui.pick(now,paint) elseif now.leave then gone = true else now.funct() end
			list = rows()
		end
		if ui.cancel() or gone then
			ui.unroll(x,y,w,h,under,true)
			ui.still = before
			buttons.interval(10,6)
			if gone then now.funct() end
			return
		end
		vol_mp3()
	end
end

-- Small list over the current screen. behind: draws what is under it. Returns the index chosen, or nil.
-- opts: at = the one in use, which has a mark and is chosen from the start; tints = { colour, colour } for each
function popup_menu(title, items, behind, opts)
	opts = opts or {}
	local mark = (opts.at or opts.tints) and 44 or 0
	-- as wide as the longest text needs, and a list that scrolls when it is taller than the screen
	local most = math.min(#items,9)
	local w = math.max(420, screen.textwidth(title,1.0)+60)
	for i=1, #items do w = math.max(w, screen.textwidth(items[i],1.0)+80+mark*2) end
	w = math.min(w,900)
	local heads = ui.lines(title,1.0,w-40)
	local step = math.floor(21*ui.size/100+0.5)
	local top = 20 + math.min(#heads,3)*step + 12
	local h = top + most*40 + 14
	local x, y = 480-w/2, 272-h/2
	local sel, first = opts.at or 1, 1
	local light = nil
	local before = ui.still
	local function under()
		if not behind then ui.back() return end
		behind()
		draw.fillrect(0,0,960,544,color.new(0,0,0,110))
	end
	local function leave(n)
		ui.unroll(x, y, w, h, under, true)
		ui.still = before
		return n
	end
	-- with a page behind there is enough to draw
	if behind then ui.still = true end
	ui.unroll(x, y, w, h, under)
	buttons.interval(10,6)
	while true do
		ui.press()
		under()
		input.cover()
		ui.window(x, y, w, h)
		ui.wrap(480, y+18, title, 1.0, ui.text, __ACENTER, w-40, 3)
		if sel < first then first = sel elseif sel > first+most-1 then first = sel-most+1 end
		for i=first, first+most-1 do
			local ry = y + top + (i-first)*40
			input.row(x+8, ry, w-16, 38, i == sel)
			if i == sel then
				-- the light runs to the chosen row
				light = ui.anim and light and light+(ry-light)*0.4 or ry
				if math.abs(ry-light) < 1 then light = ry end
				draw.fillrect(x+8, math.floor(light), w-(#items > most and 24 or 16), 36, ui.sel)
				draw.fillrect(x+8, math.floor(light), 3, 36, ui.cyan)
			end
			if opts.at then ui.radio(x+32,ry+18,i == opts.at) end
			local two = opts.tints and opts.tints[i]
			if two then
				draw.fillrect(x+w-54,ry+9,16,18,two[1])
				draw.fillrect(x+w-38,ry+9,16,18,two[2])
			end
			local size = ui.fit_width(items[i],1.0,w-60-mark*2)
			screen.print(480, ry+18-math.floor(step*size/2), items[i], size, i == opts.at and ui.cyan or ui.text, 0x0, __ACENTER, w-60-mark*2)
		end
		if #items > most then
			local bar = most*40
			draw.fillrect(x+w-10, y+top, 4, bar, color.shine:a(60))
			draw.fillrect(x+w-10, y+top+bar*(first-1)/#items, 4, bar*most/#items, ui.cyan)
		end
		screen.flip()
		if ui.up() then sel = sel - 1 if sel < 1 then sel = #items end end
		if ui.down() then sel = sel + 1 if sel > #items then sel = 1 end end
		if buttons.accept then return leave(sel) end
		if ui.cancel() then return leave(nil) end
		vol_mp3()
	end
end

local function make_plugin_rows(obj, screenshot)
	local rows = {}
	add_wrapped(rows, obj.desc or "", "green", 0.8, 850)
	add_wrapped(rows, "", "text")
	for i=1, #(screenshot or {}) do rows[#rows+1] = {kind="image",image=screenshot[i],height=408} end

	add_wrapped(rows, T("HUB_INFO"), "heading", 0.85, 850)
	-- a sheet, two columns: what and its value
	local function pair(what, value, tint)
		local left, right = ui.lines(what,doc_size("table"),190), ui.lines(value,doc_size("table"),650)
		rows[#rows+1] = { kind = "pair", cells = { left, right }, tint = tint, height = math.max(#left,#right)*doc_step("table")+10 }
	end
	pair(T("HUB_STATE"), (state_text(plugin_look(obj))), select(2,state_text(plugin_look(obj))))
	if obj.v and obj.v != "" then pair(T("RT_I_VERSION"), obj.v) end
	local day, said = plugin_day(obj)
	if day != "" then pair(T(said), day) end
	if obj.old then pair("", T("RT_OLD"), ui.amber) end
	local lines = plugin_lines(obj)
	for i=1, #lines do
		local where = {}
		for s=1, #lines[i].sections do
			local section = lines[i].sections[s]
			if obj.games and section == "?" then section = table.concat(obj.games, ", ") elseif section == "?" then section = T("HUB_PICK_GAME") elseif section == "?*" then section = T("HUB_PICK_ANY") else section = "*"..section end
			where[#where+1] = section
		end
		pair(lines[i].file, table.concat(where, ", "))
	end
	local games = plugin_games(obj)
	if #games > 0 then pair(T("HUB_ACTIVE_IN"), table.concat(games, ", ")) end
	pair(T("RT_I_FW"), obj.fw and table.concat(obj.fw, ", ") or T("RT_I_ANY"))
	local kernel = false
	for i=1, #lines do for k=1, #lines[i].sections do local w = lines[i].sections[k]:upper() if w == "KERNEL" or w == "MAIN" then kernel = true end end end
	pair(T("RT_I_RESTART"), T(kernel and "RT_I_RESTART_YES" or "RT_I_RESTART_NO"))
	local pre, names = plugin_pre(obj), {}
	for i=1, #pre do names[i] = pre[i].file end
	if #names > 0 then pair(T("RT_PRE"), table.concat(names, ", "), ui.amber) end
	-- always there: that none is known is worth reading too
	local fights = plugin_fights(obj)
	pair(T("HUB_NOT_WITH"), #fights > 0 and table.concat(fights, ", ") or T("RT_CF_UNKNOWN"), #fights > 0 and ui.red or nil)
	local soft, why = plugin_maybes(obj.path)
	if #soft > 0 then pair(T("RT_CM"), table.concat(soft, ", ")..". "..T(why), ui.amber) end
	local mine = note_of(obj)
	if mine then pair(T("RT_NOTE"), mine, ui.green) end
	add_wrapped(rows, "", "text")
	add_wrapped(rows, T("RT_I_USE"), "heading", 0.85, 850)
	if obj.readme then
		local readme = markdown_rows(obj.readme, "")
		for i=1, #readme do rows[#rows+1] = readme[i] end
	else
		add_wrapped(rows, T("HUB_NO_README"), "muted", 0.8, 850)
	end
	return rows
end

-- What X does on a plugin, in the list and in the details. True when something changed.
function plugin_action(obj, behind)
	local look = plugin_look(obj)
	if look == "off" then return plugins_installation(obj) end

	local items, what = {}, {}
	local function add(text, id) items[#items+1] = text what[#what+1] = id end
	if plugin_setup(obj) then add(T("RT_SETUP"), "setup") end
	if plugin_can_switch(obj) then add(T(look == "idle" and "HUB_TURN_ON" or "HUB_TURN_OFF"), "switch") end
	local games = plugin_games(obj)
	if #games > 0 then add(T("HUB_OTHER_GAME"), "game") end
	add(T("HUB_REINSTALL"), "again")
	add(T("HUB_UNINSTALL"), "remove")
	add(T("RT_NOTE"), "note")
	local n = popup_menu(plugin_title(obj).."  -  "..state_text(look), items, behind)
	if not n then return false end

	if what[n] == "setup" then plugin_setup(obj)() return false end
	if what[n] == "switch" then return plugin_switch(obj) end
	if what[n] == "note" then return note_edit(obj) end
	if what[n] == "game" then return plugins_installation(obj) end
	if what[n] == "again" then
		local idle = plugin_idle_lines(obj)
		return plugins_installation(obj, { section = games[1] or (idle[1] and plugin_pick(obj) and idle[1].section) or nil })
	end
	if not ui.sure(T("HUB_UNINSTALL"),plugin_title(obj)) or not pre_leave(obj) then return false end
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
	-- the picture of the catalogue and the ones of the plugin itself, one under the other
	local names, shots = {}, {}
	if obj.id then names[1] = obj.id end
	for i=1, #(obj.shots or {}) do names[#names+1] = obj.shots[i] end
	for i=1, #names do
		local shot = image.load(screenshots..names[i])
		if not shot and wlan.isconnected() then
			if http_file(string.format("https://raw.githubusercontent.com/%s/%s/master/screenshots/%s",APP_REPO,APP_PROJECT,names[i]), screenshots..names[i]) then
				shot = image.load(screenshots..names[i])
			end
		end
		if shot then
			shot:resize(700,394)
			shot:setfilter(__IMG_FILTER_LINEAR,__IMG_FILTER_LINEAR)
			shots[#shots+1] = shot
		end
	end
	-- its README; the project page of GitHub is not one. Ours have their guide, in the language of the app
	-- our own guide comes first
	if not obj.readme and plugin_guide_path(obj) then
		obj.readme = files.read(plugin_guide_path(obj))
		if obj.readme then obj.readme = obj.readme:gsub("^#[^\n]*\n+","") end
	end
	if obj.link and not obj.readme and wlan.isconnected() then
		local tmp, url = "ux0:data/AUTOPLUGRT/tmp.txt", obj.link
		local who, what = url:match("^https://github%.com/([^/]+)/([^/]+)/?$")
		if who then url = "https://raw.githubusercontent.com/"..who.."/"..what.."/HEAD/README.md" end
		if http_file(url, tmp) then obj.readme = readme_useful(markdown_plain((files.read(tmp) or ""):sub(1,30000))) end
		files.delete(tmp)
	end
	onNetGetFile = onNetGetFileOld
	return shots
end

-- Where the source is: https://github.com/<who>/<what>, or nil
function plugin_repo(obj)
	if obj.repo then return "https://github.com/"..obj.repo end
	local from = { obj.link or "", obj.path_url or "", obj.archive_url or "", obj.vpk or "", obj.down or "", obj.url or "" }
	for i=1, #from do
		local who, what = from[i]:match("^https://raw%.githubusercontent%.com/([^/]+)/([^/]+)/")
		if not who then who, what = from[i]:match("^https://github%.com/([^/]+)/([^/]+)/") end
		if who and who != APP_REPO then return "https://github.com/"..who.."/"..what end
		who, what = from[i]:match("^https://silica%.codes/([^/]+)/([^/]+)/")
		if who then return "https://silica.codes/"..who.."/"..what end
	end
	return nil
end

local codes = {}
function qr_of(url)
	if url and codes[url] == nil then codes[url] = qr_make(url) or false end
	return url and codes[url] or nil
end

-- The parts of a plugin with their check box: its files, the plugins it needs, its app
local function make_boxes(obj)
	local list, lines = {}, plugin_lines(obj)
	local new = plugin_look(obj) == "off"
	for i=1, #lines do
		local on = #plugin_places(obj, lines[i].file) > 0
		list[#list+1] = { file = lines[i].file, text = lines[i].file, on = on, want = on or new, main = i == 1 }
	end
	if #list == 0 and obj.config then list[1] = { file = obj.config, text = obj.config, on = not new, want = true, main = true } end
	-- what it needs and is not a plugin: files and apps, only shown
	if obj.parts == "bootmenu" then
		local parts = bootmenu_parts()
		for i=1, #parts do list[#list+1] = { text = parts[i].text, on = parts[i].ok, want = true, fixed = true, icon = parts[i].icon } end
	end
	local app = plugin_companion(obj)
	if app then
		local on = app.id != nil and game.exists(app.id)
		list[#list+1] = { text = app.name, app = app, on = on, want = on or new, icon = app.id and "imgs/apps/"..app.id..".png" }
	end
	return list
end

local function boxes_changed(boxes)
	for i=1, #boxes do if not boxes[i].fixed and boxes[i].on != boxes[i].want then return true end end
	return false
end

-- Makes the console as the boxes say. True when something changed
local function apply_boxes(obj, boxes)
	local app, skip, add, drop, main = nil, {}, false, {}, boxes[1]
	for i=1, #boxes do
		local b = boxes[i]
		if b.app then app = b
		elseif not b.fixed then
			if not b.want then skip[b.file:lower()] = true end
			if b.want and not b.on then add = true elseif b.on and not b.want then drop[#drop+1] = b.file end
		end
	end
	local done = false
	if main and not main.want then
		-- without its main file there is no plugin
		if (main.on or plugin_look(obj) != "off") and ui.sure(T("HUB_UNINSTALL"),plugin_title(obj)) and pre_leave(obj) then done = plugin_erase(obj) end
	elseif add then
		done = plugins_installation(obj, { section = plugin_games(obj)[1], app = app != nil and app.want and not app.on, skip = skip })
		if not done then return false end
		if app then app.on = app.want or app.on end
	end
	if main and main.want then for i=1, #drop do if plugin_drop_file(obj, drop[i]) then done = true end end end
	if app and app.want and not app.on then plugin_install_app(obj) done = true
	elseif app and app.on and not app.want and app.app.id and os.message(T("RT_DT_APP_AWAY",app.app.name),1) == 1 then game.delete(app.app.id) done = true end
	return done
end

local WIN = { x = 16, y = 10, w = 928, h = 524, tx = 128, ty = 24, ts = 1.5 }
local HEAD, FOOT = 176, 38	-- the top of the window, with name, parts and code; the buttons

-- "Prerequisites:" and what they are, each with its square: full and green when it is there, amber when it will be
-- downloaded with the rest. Gives back how high it is; dry: only that
function pre_paint(list, x, y, w, dry)
	if #list == 0 then return 0 end
	local size = ui.fit(0.85)
	local label = T("RT_PRE")..":"
	local step = math.floor(24*size*ui.size/100)+4
	local at, line = x+screen.textwidth(label,size)+14, 0
	if not dry then screen.print(x,y,label,size,ui.amber) end
	for i=1, #list do
		local wide = 22+screen.textwidth(list[i].file,size)+16
		if at+wide > x+w and at > x then at, line = x, line+1 end
		if not dry then
			local tint, ty = list[i].have and ui.green or ui.amber, y+line*step
			draw.rect(at,ty+3,14,14,tint)
			draw.fillrect(at+3,ty+6,8,8,tint)
			screen.print(at+22,ty,list[i].file,size,list[i].have and ui.green or ui.text)
		end
		at += wide
	end
	return (line+1)*step
end

-- from: what it opens from, see ui.zoom
function plugin_info(obj, from)
	if not obj then return end
	local before = ui.still
	ui.still = true
	from = from or { x = 330, y = 230, w = 300, h = 60, paint = ui.back }
	local title, url = plugin_title(obj), plugin_repo(obj)
	ui.zoom(from, title, false, WIN)
	local code = qr_of(url)
	local boxes, look, rows = make_boxes(obj), plugin_look(obj), {}
	local pre = plugin_pre(obj)
	local HEAD = HEAD + (#pre > 0 and pre_paint(pre,0,0,WIN.w-(code and 176 or 0)-30,true)+4 or 0)
	local sel, scroll_y, max_scroll = 1, 0, 0
	add_wrapped(rows, obj.desc or "", "green", 0.8, 850)
	add_wrapped(rows, "", "text")
	add_wrapped(rows, T("STRING_PLEASE_WAIT"), "muted", 0.8, 850)

	local function paint()
		local x, y, w = WIN.x, WIN.y, WIN.w
		ui.back()
		draw.fillrect(x,y,w,WIN.h,color.new(6,10,20,225))
		ui.box(x,y,w,WIN.h)
		draw_rows(rows, scroll_y, x+12, y+HEAD, w-24, WIN.h-HEAD-FOOT)
		-- over the rows that are half way out
		draw.fillrect(x,y,w,HEAD,color.new(8,14,28))
		draw.fillrect(x,y+WIN.h-FOOT,w,FOOT,color.new(8,14,28))
		draw.fillrect(0,0,960,y,color.new(4,8,16))	-- pictures half way out go past the window too
		draw.fillrect(0,y+WIN.h,960,544-y-WIN.h,color.new(4,8,16))
		draw.fillrect(x,y+HEAD-3,w,2,ui.line)
		ui.frame(x,y,w,WIN.h,ui.cyan)
		if ui.puzzle then ui.puzzle:blit(x+10,y+4) end
		local side = 0
		if code then
			side = 164
			local used = qr_draw(code, x+w-side-6, y+6, side)
			side = used + 12
		end
		local room = w-116-side-16
		local tr = obj.lab and room-ui.DEV-10 or room
		ui.titled(x+112,y+14,title,ui.fit_width(title,1.5,tr),ui.text,room,obj.lab)
		local line = (obj.v and obj.v != "" and obj.v.."   " or "")..(plugin_day(obj) != "" and plugin_day(obj).."   " or "")..plugin_author(obj)
		screen.print(x+112,y+50,line,0.95,ui.cyan,0x0,__ALEFT,room-190)
		local state, tint = state_text(look)
		ui.chip(x+112+room,y+50,state,0.85,tint,180)
		if url then screen.print(x+112,y+74,(url:gsub("^https://","")),0.8,ui.dim,0x0,__ALEFT,room) end
		-- the parts, two in a row; when they are more than six the ones around the chosen one
		local first = math.max(0,math.floor((sel-1)/2)-1)
		first = math.min(first, math.max(0,math.ceil(#boxes/2)-2))
		local bw = math.floor((w-side-24)/2)
		for i=first*2+1, math.min(#boxes,first*2+4) do
			local b = boxes[i]
			local bx, by = x+12+((i-1)%2)*bw, y+100+(math.floor((i-1)/2)-first)*36
			if i == sel then ui.row(bx,by,bw-6,33,true) end
			local on = b.want and (b.fixed and ui.dim or ui.cyan) or ui.dim
			draw.rect(bx+10,by+8,17,17,on)
			if b.want then draw.fillrect(bx+13,by+11,11,11,on) end
			local tx = bx+38
			local icon = b.icon and ui.picture(b.icon,30,30)
			if icon then icon:blit(tx,by+2) tx += 38 end
			local note = b.app and "VPK" or b.fixed and T("RT_DT_NEEDED") or look != "off" and b.on != b.want and "*" or ""
			local nw = note != "" and screen.textwidth(note,0.75)+10 or 0
			screen.print(tx,by+8,b.text,0.9,b.on and ui.green or ui.text,0x0,__ALEFT,bx+bw-20-nw-tx)
			if note != "" then screen.print(bx+bw-14,by+10,note,0.75,ui.dim,0x0,__ARIGHT) end
		end
		pre_paint(pre,x+22,y+174,w-side-30)
		max_scroll = draw_rows_bar(rows, scroll_y, x, w, y+HEAD, WIN.h-HEAD-FOOT)
		local todo = boxes_changed(boxes)
		local keys = { {scancel, T("STRING_BACK")} }
		if boxes[sel] and not boxes[sel].fixed then keys[#keys+1] = {saccept, T("RT_G_SELECT")} end
		keys[#keys+1] = {__SQUARE, look == "off" and T("HUB_INSTALL") or todo and T("RT_G_APPLY") or T("HUB_ACTIONS")}
		keys[#keys+1] = {__TRIANGLE, T("RT_NOTE")}
		draw_keys(keys, x+14, y+WIN.h-30)
	end
	paint()
	screen.flip()
	local screenshot = load_details(obj)
	rows = make_plugin_rows(obj, screenshot)

	buttons.interval(10,6)
	while true do
		ui.press()
		paint()
		screen.flip()
		if buttons.left and sel > 1 then sel -= 1 elseif buttons.right and sel < #boxes then sel += 1 end
		scroll_y = update_document_scroll(scroll_y, max_scroll)
		if ui.cancel() then
			ui.zoom(from, title, true, WIN)
			ui.still = before
			return
		end
		local b, changed = boxes[sel], false
		if buttons.accept and b and not b.fixed then b.want = not b.want end
		if buttons.released.square then
			if look == "off" or boxes_changed(boxes) then
				changed = apply_boxes(obj, boxes)
				-- what it cannot do without comes right after it
				if changed and look == "off" and plugin_setup(obj) and plugin_look(obj) != "off" and os.message(T("RT_SETUP_NOW",title),1) == 1 then plugin_setup(obj)() end
			else changed = plugin_action(obj, paint) end
		end
		if buttons.released.triangle and note_edit(obj) then rows = make_plugin_rows(obj, screenshot) end
		if changed then boxes, look, rows, pre = make_boxes(obj), plugin_look(obj), make_plugin_rows(obj, screenshot), plugin_pre(obj) end
		vol_mp3()
	end
end

-- The same pages for the news
doc_page = { rows = markdown_rows, paint = draw_rows, bar = draw_rows_bar, scroll = update_document_scroll }
