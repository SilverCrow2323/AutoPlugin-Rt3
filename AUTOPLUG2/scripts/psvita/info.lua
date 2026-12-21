--[[
    AutoPlugin2 - Vita Plugin Hub
    Extended plugin details, guide reader and companion-app confirmation.
    Original project license and credits retained in the repository.
]]

local function plugin_title(obj)
    local title = (obj.name or obj.path or "Plugin"):match("^(.-)%s+by%s+.+$")
    return title or (obj.name or obj.path or "Plugin")
end

local function plugin_author(obj)
    if obj.author and obj.author != "" then return obj.author end
    local _, author = (obj.name or ""):match("^(.-)%s+by%s+(.+)$")
    return author or "autore non indicato"
end

local function plugin_category_label(obj)
    local category = obj.category or obj.categories and obj.categories[1] or "SYSTEM"
    return LANGUAGE["PLUGIN_CATEGORY_"..category] or category
end

local function accept_button_label()
    return buttons.assign() == 0 and "O" or "X"
end

local function cancel_button_label()
    return buttons.assign() == 0 and "X" or "O"
end

local function plugin_targets(obj)
    local targets = {}
    local function add(section, path)
        if not path then return end
        section = section or "ALL"
        for i=1,#targets do
            if targets[i].section == section and targets[i].path == path then return end
        end
        targets[#targets+1] = {section=section,path=path}
    end
    local qmr_addon = obj.path == "QuickMenuReborn.suprx" and obj.config != nil
    if not qmr_addon then add(obj.section,obj.path) end
    if obj.path2 and not obj.path2_copy_only then add(obj.section2,obj.path2) end
    if obj.path3 then add(obj.section3,obj.path3)
    elseif obj.section3 and obj.path2 then add(obj.section3,obj.path2) end
    return targets
end

local function target_installed(section,path)
    if not section or not path then return false end
    local idx = tai.find(section,path)
    if idx == nil or not tai.gameid[section] or not tai.gameid[section].prx[idx] then return false end
    return files.exists(tai.gameid[section].prx[idx].path)
end

local function plugin_installed(obj)
    local targets = plugin_targets(obj)
    local count = 0
    local installed = 0
    for i=1,#targets do
        count += 1
        if target_installed(targets[i].section,targets[i].path) then installed += 1 end
    end
    if obj.path2_copy_only and obj.path2 then
        count += 1
        if files.exists("ur0:tai/"..obj.path2) then installed += 1 end
    end
    if obj.path == "cpu_tweaks.skprx" and obj.config then
        count += 1
        if files.exists("ur0:tai/"..obj.config) then installed += 1 end
    end
    if obj.qm then
        count += 1
        if files.exists(quickmenu_reborn_data_path()..obj.qm) then installed += 1 end
    end
    if obj.path == "psp2xmb.suprx" and obj.config and obj.configpath then
        count += 1
        if files.exists("ur0:data/psp2xmb/psp2xmb.rco") then installed += 1 end
    end
    if obj.path == "QuickMenuReborn.suprx" and obj.config and obj.configpath then
        count += 1
        if files.exists(quickmenu_reborn_data_path()..obj.config) then installed += 1 end
    end
    if count == 0 then return "NON VERIFICATO", color.gray end
    if installed == count then return "INSTALLATO", color.new(65,190,115) end
    if installed > 0 then return "PARZIALE", color.new(230,165,65) end
    return "NON INSTALLATO", color.new(190,190,190)
end

-- Guides are bundled under guides/ and may be overridden by user-authored
-- Markdown files in ux0:data/AUTOPLUGIN2/guides/.
files.mkdir("ux0:data/AUTOPLUGIN2/guides/")
files.mkdir("ux0:data/AUTOPLUGIN2/guides/images/")

function plugin_guide_path(obj)
    if not obj then return nil end
    local guide_name = obj.guide
    if not guide_name or guide_name == "" then
        local plugin_name = files.nopath(obj.path or obj.name or "plugin"):lower()
        plugin_name = plugin_name:gsub("%.[%w]+$","")
        guide_name = plugin_name..".md"
    end
    local filename = files.nopath(guide_name)
    local user_path = "ux0:data/AUTOPLUGIN2/guides/"..filename
    local bundled_path = "guides/"..filename
    if files.exists(user_path) then return user_path end
    if files.exists(bundled_path) then return bundled_path end
    return nil
end

function plugin_has_guide(obj)
    return plugin_guide_path(obj) != nil
end

-- A companion app is offered only when the catalog contains a real installable
-- VPK/app payload. "dl" resources (RCO/config files) remain plugin dependencies.
function plugin_companion_details(obj)
    if not obj then return nil end
    if obj.companion and obj.companion.name then return obj.companion end

    local special = {
        ["vitabright.skprx"] = {
            name = "VitaBright LUT Editor",
            description = "Applicazione VPK per modificare e generare il profilo LUT usato da VitaBright.",
            kind = "vitabright"
        },
        ["VitaGrafix.suprx"] = {
            name = "VitaGrafix Configurator",
            description = "Applicazione VPK di configurazione; insieme al plugin viene preparata anche la patchlist.",
            kind = "vitagrafix"
        },
        ["vitastick.skprx"] = {
            name = "VitaStick",
            description = "Applicazione VPK complementare al driver VitaStick.",
            kind = "bundled"
        },
        ["ModalVol.suprx"] = {
            name = "Volume Control",
            description = "Applicazione di configurazione complementare a ModalVol.",
            kind = "bundled"
        },
        ["monaural.skprx"] = {
            name = "Monaural Config",
            description = "Applicazione VPK per configurare il comportamento di Monaural.",
            kind = "bundled"
        },
        ["pspemu-colour-crunch.skprx"] = {
            name = "LCD Colour Space Changer",
            description = "Applicazione VPK complementare per configurare lo spazio colore dell'LCD.",
            kind = "bundled"
        },
        ["vitapad.skprx"] = {
            name = "VitaPad",
            description = "Applicazione VPK complementare al driver VitaPad. Viene installata separatamente e non è necessaria per registrare il plugin kernel.",
            kind = "download"
        },
        ["hidkeyboard.skprx"] = {
            name = "VitaKeyboard",
            description = "Applicazione VPK complementare al driver VitaKeyboard, scaricata dalla release indicata nel catalogo.",
            kind = "download"
        },
        ["sharpscale.skprx"] = {
            name = "Sharpscale Configurator",
            description = "Utility VPK per configurare Sharpscale.",
            kind = "remote_vpk"
        },
        ["BetterTrackPlug.skprx"] = {
            name = "BetterTrackPlug",
            description = "Applicazione VPK complementare al plugin BetterTrackPlug.",
            kind = "remote_vpk"
        }
    }
    if special[obj.path] then return special[obj.path] end

    if obj.down then
        return {
            name = obj.name_vpk or "Applicazione complementare",
            description = "Pacchetto VPK scaricato dalla release indicata nel catalogo e installato insieme al plugin.",
            kind = "download",
            source = obj.down,
            filename = obj.name_vpk
        }
    end
    if obj.vpk then
        return {
            name = files.nopath(obj.vpk),
            description = "Utility VPK complementare al plugin (ad esempio per configurarne le funzioni).",
            kind = "remote_vpk",
            source = obj.vpk,
            filename = files.nopath(obj.vpk)
        }
    end
    return nil
end

local function add_wrapped(rows, value, kind, size, max_width)
    value = tostring(value or "")
    if value == "" then
        rows[#rows+1] = {kind=kind or "text",text="",height=18}
        return
    end
    value = value:gsub("\r\n","\n"):gsub("\r","\n")
    for raw_line in (value.."\n"):gmatch("(.-)\n") do
        if raw_line == "" then
            rows[#rows+1] = {kind=kind or "text",text="",height=16}
        else
            local current = ""
            for word in raw_line:gmatch("%S+") do
                local candidate = current == "" and word or current.." "..word
                if current != "" and screen.textwidth(candidate) > (max_width or 880) then
                    rows[#rows+1] = {kind=kind or "text",text=current,height=20}
                    current = word
                else
                    current = candidate
                end
            end
            if current != "" then rows[#rows+1] = {kind=kind or "text",text=current,height=20} end
        end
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
                if #cells > 0 then rows[#rows+1] = {kind="table",cells=cells,height=30} end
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
                        add_wrapped(rows,"[Immagine non disponibile: "..(alt or source).."]","muted",0.62,850)
                    end
                else
                    add_wrapped(rows,"[Immagine online: "..(alt or source).."]","muted",0.62,850)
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
    draw.rect(x,y,w,h,color.white)
    draw.fillrect(x,y,w,43,color.shine:a(90))
    screen.print(x+w/2,y+12,title,0.94,color.white,color.blue,__ACENTER)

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
                draw.fillrect(body_x+7,current_y-2,body_w-14,24,color.shine:a(45))
                screen.print(body_x+16,current_y+2,row.text,0.78,color.white,color.blue,__ALEFT,body_w-32)
            elseif row.kind == "table" then
                local table_x = body_x+7
                local table_w = body_w-14
                local column_count = #row.cells
                local column_w = table_w/math.max(1,column_count)
                draw.fillrect(table_x,current_y-2,table_w,row_h-2,color.new(35,55,75):a(170))
                for cell_index=1,column_count do
                    local cell_x = table_x+(cell_index-1)*column_w
                    if cell_index > 1 then draw.fillrect(cell_x,current_y,1,row_h-4,color.shine:a(70)) end
                    screen.print(cell_x+8,current_y+4,row.cells[cell_index],0.62,color.white,0x0,__ALEFT,column_w-16)
                end
            elseif row.kind == "chart" then
                local chart = row.chart or {}
                local values = chart.values or {}
                if chart.title and chart.title != "" then
                    screen.print(body_x+15,current_y+2,chart.title,0.70,color.yellow,0x0,__ALEFT,body_w-30)
                end
                local max_value = 1
                for j=1,#values do
                    local value = tonumber(values[j].value) or 0
                    if value > max_value then max_value = value end
                end
                local chart_x = body_x+24
                local chart_w = body_w-48
                local base_y = current_y+126
                draw.fillrect(chart_x,base_y,chart_w,2,color.gray)
                local slot_w = chart_w/math.max(1,#values)
                for j=1,#values do
                    local bar_h = math.floor((tonumber(values[j].value) or 0)/max_value*78)
                    local bar_w = math.max(12,slot_w*0.58)
                    local bar_x = chart_x+(j-1)*slot_w+(slot_w-bar_w)/2
                    draw.fillrect(bar_x,base_y-bar_h,bar_w,bar_h,color.new(65,145,215))
                    screen.print(bar_x+bar_w/2,base_y-bar_h-15,tostring(values[j].value),0.56,color.white,0x0,__ACENTER)
                    screen.print(bar_x+bar_w/2,base_y+5,tostring(values[j].label),0.55,color.gray,0x0,__ACENTER,slot_w-3)
                end
            elseif row.kind == "image" and row.image then
                draw.fillrect(body_x+8,current_y-2,body_w-16,row_h-3,color.black:a(130))
                row.image:blit(body_x+body_w/2-350,current_y)
            elseif row.kind == "divider" then
                draw.fillrect(body_x+12,current_y+4,body_w-24,1,color.gray)
            else
                local text_color = color.white
                if row.kind == "code" then text_color = color.new(170,205,225)
                elseif row.kind == "muted" then text_color = color.gray end
                screen.print(body_x+15,current_y+1,row.text or "",row.kind == "code" and 0.62 or 0.70,text_color,0x0,__ALEFT,body_w-30)
            end
        end
        current_y += row_h
    end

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

    draw.fillrect(x,y+h-42,w,42,color.black:a(220))
    screen.print(x+18,y+h-29,footer,0.65,color.white,color.blue,__ALEFT,w-36)
    screen.flip()
    return max_scroll
end

local function update_document_scroll(scroll_y, max_scroll)
    if buttons.up then scroll_y -= 22 end
    if buttons.down then scroll_y += 22 end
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
    if #rows == 0 then add_wrapped(rows,"Questa guida non contiene ancora testo.","text",0.7,850) end

    for step=1,9 do
        buttons.read()
        if back2 then back2:blit(0,0) end
        if snow then stars.render() end
        wave:blit(0.7,50)
        local ww = 912*step/9
        local hh = 504*step/9
        draw.fillrect(480-ww/2,272-hh/2,ww,hh,color.black:a(225))
        draw.rect(480-ww/2,272-hh/2,ww,hh,color.white)
        screen.flip()
        os.delay(12)
    end

    local scroll_y = 0
    buttons.interval(10,6)
    while true do
        buttons.read()
        local max_scroll = draw_document_frame("[Guide] "..plugin_title(obj),rows,scroll_y,"STICK / ↑↓: SCORRI   ·   "..cancel_button_label()..": CHIUDI",true)
        scroll_y = update_document_scroll(scroll_y,max_scroll)
        if buttons.cancel then os.delay(100) return end
        if buttons.start then exit_bye_bye() end
        vol_mp3()
    end
end

function plugin_open_guide(obj)
    return open_guide_overlay(obj)
end

local function companion_overlay(companion)
    local w,h = 650,286
    local x,y = 155,129
    for step=1,10 do
        buttons.read()
        if back2 then back2:blit(0,0) end
        if snow then stars.render() end
        wave:blit(0.7,50)
        local ww,hh = w*step/10,h*step/10
        draw.fillrect(480-ww/2,272-hh/2,ww,hh,color.black:a(230))
        draw.rect(480-ww/2,272-hh/2,ww,hh,color.white)
        screen.flip()
        os.delay(10)
    end
    buttons.interval(10,6)
    while true do
        buttons.read()
        if back2 then back2:blit(0,0) end
        if snow then stars.render() end
        wave:blit(0.7,50)
        draw.fillrect(x,y,w,h,color.black:a(230))
        draw.rect(x,y,w,h,color.white)
        draw.fillrect(x,y,w,45,color.shine:a(100))
        screen.print(480,y+13,"APP COMPLEMENTARE",0.95,color.white,color.blue,__ACENTER)
        screen.print(x+24,y+68,companion.name or "Applicazione complementare",0.92,color.yellow,0x0,__ALEFT,w-48)
        local desc_rows = {}
        add_wrapped(desc_rows,companion.description or "Il pacchetto contiene un'applicazione aggiuntiva.","text",0.72,w-48)
        for i=1,math.min(#desc_rows,3) do
            local line = desc_rows[i].text
            if i == 3 and #desc_rows > 3 then line = line.."..." end
            screen.print(x+24,y+106+(i-1)*21,line,0.72,color.white,0x0,__ALEFT,w-48)
        end
        screen.print(480,y+177,"L'APP È OPZIONALE; I FILE TECNICI NECESSARI RESTANO INCLUSI.",0.60,color.gray,0x0,__ACENTER)
        screen.print(480,y+211,accept_button_label().."  INSTALLA PLUGIN + APP",0.76,color.white,color.blue,__ACENTER)
        screen.print(480,y+242,"△  SOLO PLUGIN      "..cancel_button_label().."  ANNULLA",0.73,color.white,color.blue,__ACENTER)
        screen.flip()
        if buttons.accept then return "both" end
        if buttons.triangle then return "plugin_only" end
        if buttons.cancel then return "cancel" end
        vol_mp3()
    end
end

local function uninstall_overlay(obj)
    local w,h = 650,230
    local x,y = 155,157
    for step=1,8 do
        buttons.read()
        if back2 then back2:blit(0,0) end
        if snow then stars.render() end
        wave:blit(0.7,50)
        local ww,hh = w*step/8,h*step/8
        draw.fillrect(480-ww/2,272-hh/2,ww,hh,color.black:a(230))
        draw.rect(480-ww/2,272-hh/2,ww,hh,color.white)
        screen.flip()
        os.delay(12)
    end
    buttons.interval(10,6)
    while true do
        buttons.read()
        if back2 then back2:blit(0,0) end
        if snow then stars.render() end
        wave:blit(0.7,50)
        draw.fillrect(x,y,w,h,color.black:a(230))
        draw.rect(x,y,w,h,color.white)
        draw.fillrect(x,y,w,42,color.shine:a(95))
        screen.print(480,y+12,"DISINSTALLAZIONE",0.95,color.white,color.blue,__ACENTER)
        screen.print(480,y+73,plugin_title(obj),0.84,color.yellow,0x0,__ACENTER)
        screen.print(480,y+115,"Verranno rimosse le voci taiHEN e gli eventuali asset specifici.",0.72,color.white,0x0,__ACENTER)
        screen.print(480,y+145,"I binari e gli altri dati utente resteranno sul dispositivo.",0.66,color.gray,0x0,__ACENTER)
        screen.print(480,y+190,accept_button_label().."  CONFERMA       "..cancel_button_label().."  ANNULLA",0.76,color.white,color.blue,__ACENTER)
        screen.flip()
        if buttons.accept then return true end
        if buttons.cancel then return false end
        vol_mp3()
    end
end

local function make_plugin_rows(obj, screenshot, companion)
    local rows = {}
    local status = plugin_installed(obj)
    add_wrapped(rows,"SCHEDA DEL PLUGIN","heading",0.82,850)
    add_wrapped(rows,"Categoria: "..plugin_category_label(obj).."    |    Autore: "..plugin_author(obj),"text",0.70,850)
    add_wrapped(rows,"Versione: "..(obj.v or "non indicata").."    |    Stato: "..status,"text",0.70,850)
    local targets = plugin_targets(obj)
    add_wrapped(rows,"DESTINAZIONE E PERCORSI","heading",0.82,850)
    if #targets == 0 then add_wrapped(rows,"Nessuna destinazione dichiarata.","muted",0.66,850) end
    for i=1,#targets do
        local exists = target_installed(targets[i].section,targets[i].path)
        add_wrapped(rows,"["..(exists and "INSTALLATO" or "NON INSTALLATO").."]  *"..targets[i].section.."  →  "..targets[i].path,"text",0.68,850)
    end
    if obj.config then add_wrapped(rows,"File di configurazione: "..obj.config.."  →  "..(obj.path == "QuickMenuReborn.suprx" and quickmenu_reborn_data_path() or (obj.configpath or "directory risorse")),"text",0.66,850) end
    if obj.config2 then add_wrapped(rows,"File aggiuntivo: "..obj.config2.."  →  "..(obj.configpath2 or "directory risorse"),"text",0.66,850) end
    if obj.qm or obj.qm2 or obj.dl then
        add_wrapped(rows,"CONTENUTI E DIPENDENZE","heading",0.82,850)
        if obj.qm then add_wrapped(rows,"QuickMenu asset: "..obj.qm,"text",0.66,850) end
        if obj.qm2 then add_wrapped(rows,"QuickMenu asset: "..obj.qm2,"text",0.66,850) end
        if obj.dl then add_wrapped(rows,"Risorsa richiesta dal plugin: "..obj.dl,"text",0.66,850) end
    end
    add_wrapped(rows,"DESCRIZIONE","heading",0.82,850)
    add_wrapped(rows,obj.desc or "Descrizione non disponibile nel catalogo.","text",0.70,850)
    if screenshot then
        add_wrapped(rows,"SCREENSHOT","heading",0.82,850)
        rows[#rows+1] = {kind="image",image=screenshot,height=408}
    end
    if companion then
        add_wrapped(rows,"APP COMPLEMENTARE","heading",0.82,850)
        add_wrapped(rows,companion.name or "Applicazione complementare","heading",0.74,850)
        add_wrapped(rows,companion.description or "Pacchetto aggiuntivo installabile insieme al plugin.","text",0.70,850)
    end
    add_wrapped(rows,"README","heading",0.82,850)
    if obj.readme then
        local readme = markdown_rows(obj.readme,"")
        for i=1,#readme do rows[#rows+1] = readme[i] end
    else
        add_wrapped(rows,LANGUAGE["PLUGINS_NO_README_ONLINE"] or "README non disponibile offline.","muted",0.68,850)
    end
    return rows
end

local function install_from_detail(obj, install_companion)
    if ensure_plugin_assets and not ensure_plugin_assets(obj) then
        os.message("Non riesco a scaricare tutti i file necessari per "..(obj.name or obj.path or "questo plugin")..".\\nControlla la connessione e riprova.")
        return false
    end
    if obj.path and obj.path:lower() == "vitacheat.skprx" then
        if not files.exists("ux0:data/AUTOPLUGIN2/font365.zip") then
            __file = "Vitacheat (Font)"
            local res = http.download(string.format("https://raw.githubusercontent.com/%s/%s/master/%s/resources/plugins/font365.zip",APP_REPO,APP_PROJECT,APP_FOLDER),"ux0:data/AUTOPLUGIN2/font365.zip")
            if res and res.headers and res.headers.status_code == 200 and files.exists("ux0:data/AUTOPLUGIN2/font365.zip") then
                return plugins_installation(obj,install_companion) == true
            else
                files.delete("ux0:data/AUTOPLUGIN2/font365.zip")
                os.message(LANGUAGE["LANG_ONLINE_FAILDB"].."\n\n"..LANGUAGE["UPDATE_WIFI_IS_ON"])
                return false
            end
        else
            return plugins_installation(obj,install_companion) == true
        end
    else
        return plugins_installation(obj,install_companion) == true
    end
end

function plugin_execute_install(obj)
    if not obj then return false end
    local companion = plugin_companion_details(obj)
    if companion then
        local choice = companion_overlay(companion)
        if choice == "both" then
            return install_from_detail(obj,true)
        elseif choice == "plugin_only" then
            return install_from_detail(obj,false)
        end
        return false
    end
    return install_from_detail(obj,true)
end

function plugin_info(obj)
    if not obj then return end
    local onNetGetFileOld = onNetGetFile
    onNetGetFile = nil

    local screenshot = nil
    if obj.id then
        local screenshot_url = string.format("https://raw.githubusercontent.com/%s/%s/master/screenshots/%s",APP_REPO,APP_PROJECT,obj.id)
        screenshot = image.load(screenshots..obj.id)
        if not screenshot then
            local res = http.download(screenshot_url,screenshots..obj.id)
            if res and res.headers and res.headers.status_code == 200 and files.exists(screenshots..obj.id) then
                screenshot = image.load(screenshots..obj.id)
            else
                files.delete(screenshots..obj.id)
            end
        end
        if screenshot then
            screenshot:resize(700,394)
            screenshot:setfilter(__IMG_FILTER_LINEAR,__IMG_FILTER_LINEAR)
            local card_icon = image.load(screenshots..obj.id)
            if card_icon then
                card_icon:resize(29,29)
                obj.store_icon = card_icon
            end
        end
    end

    if obj.link and not obj.readme then
        obj.readme = http.get(obj.link)
        if not obj.readme then
            local res = http.download(obj.link,"ux0:data/AUTOPLUGIN2/tmp.txt")
            if res and res.headers and res.headers.status_code == 200 and files.exists("ux0:data/AUTOPLUGIN2/tmp.txt") then
                obj.readme = files.read("ux0:data/AUTOPLUGIN2/tmp.txt")
            end
            files.delete("ux0:data/AUTOPLUGIN2/tmp.txt")
        end
    end
    onNetGetFile = onNetGetFileOld

    local companion = plugin_companion_details(obj)
    local rows = make_plugin_rows(obj,screenshot,companion)
    local footer = "STICK / ↑↓: SCORRI   ·   "..accept_button_label()..": INSTALLA / REINSTALLA   ·   □: DISINSTALLA   ·   "..cancel_button_label()..": INDIETRO"
    if plugin_has_guide(obj) then footer = footer.."   ·   △: GUIDA" end

    local scroll_y = 0
    buttons.interval(10,6)
    while true do
        buttons.read()
        local title = plugin_title(obj).."   "..(obj.v or "")
        local max_scroll = draw_document_frame(title,rows,scroll_y,footer,false)
        scroll_y = update_document_scroll(scroll_y,max_scroll)

        if buttons.cancel then
            os.delay(100)
            return
        end
        if buttons.start then exit_bye_bye() end

        if buttons.accept then
            if plugin_execute_install(obj) then
                return
            end
        end

        if buttons.released.square then
            local status = plugin_installed(obj)
            if status == "NON INSTALLATO" then
                os.message("Questo plugin non risulta installato.")
            elseif uninstall_overlay(obj) then
                local removed, reason = false, nil
                if plugin_uninstall_record then removed, reason = plugin_uninstall_record(obj) end
                if removed then
                    os.message(plugin_title(obj).."\n\n"..(LANGUAGE["STRING_UNINSTALLED"] or "disinstallato"))
                    return
                elseif reason then
                    os.message(reason)
                else
                    os.message("Nessuna voce taiHEN corrispondente trovata.")
                end
            end
        end

        if buttons.released.triangle and plugin_has_guide(obj) then
            open_guide_overlay(obj)
        end
        vol_mp3()
    end
end

function print_crc(_y,_crc1,_crc2,_name)
    _y += 30
    screen.print(15,_y,LANGUAGE["MENU_INFO_CRC"],1,color.white,color.blue,__ALEFT)
    _y += 20
    if _crc1 == _crc2 then
        screen.print(15,_y,_name,1,color.green,0x0,__ALEFT)
    else
        screen.print(15,_y,_name,1,color.yellow,0x0,__ALEFT)
    end
end
