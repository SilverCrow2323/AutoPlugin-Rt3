--[[
	AutoPlugin Rt - personal notes on the plugins. They are only on this console: one file each, in NOTES, and no
	other part of the app reads them. The report for a problem (scripts/report.lua) does not have them.
	Licensed by Creative Commons Attribution-ShareAlike 4.0
]]

local NOTES = "ux0:data/AUTOPLUGRT/notes/"
local kept = {}
local function path_of(key) return NOTES..key:gsub("[^%w_%-]","_")..".txt" end

-- The note of a plugin, or nil
function note_of(obj)
	local key = obj and obj.KEY
	if not key then return nil end
	if kept[key] == nil then
		local text = files.exists(path_of(key)) and files.read(path_of(key)) or ""
		kept[key] = text != "" and text or false
	end
	return kept[key] or nil
end
function note_set(obj, text)
	local path = path_of(obj.KEY)
	text = (text or ""):gsub("^%s+",""):gsub("%s+$","")
	files.mkdir(NOTES)
	if text == "" then files.delete(path) else files.write(path,text) end
	kept[obj.KEY] = nil
	if text != "" and note_of(obj) != text then os.message(T("RT_WRITE_FAILED",path)) return false end
	return true
end
-- Written with the keyboard of the console. True when it has changed
function note_edit(obj)
	local old = note_of(obj)
	if old then
		local n = popup_menu(T("RT_NOTE").."  -  "..plugin_title(obj), { T("RT_NOTE_EDIT"), T("RT_NOTE_DELETE") })
		if n == 2 then return ui.sure(T("RT_NOTE_DELETE"),old) and note_set(obj,"") or false end
		if n != 1 then return false end
	end
	local text = osk.init(plugin_title(obj),old or "",500)
	if text == nil or text == old then return false end
	return note_set(obj,text)
end

-- { { obj, text } }, by name
function notes_list()
	local out, lists = {}, { plugins, psp_catalog or {} }
	for l=1, 2 do for i=1, #lists[l] do
		local text = note_of(lists[l][i])
		if text then out[#out+1] = { obj = lists[l][i], text = text, psp = l == 2 } end
	end end
	table.sort(out, function (a, b) return plugin_title(a.obj):lower() < plugin_title(b.obj):lower() end)
	return out
end
function notes_menu()
	ui.menu(T("RT_NOTES"), function ()
		local list, out = notes_list(), {}
		for i=1, #list do
			local n = list[i]
			out[i] = { text = plugin_title(n.obj), desc = n.text, icon = ICON.note, value = T("HUB_CAT_"..(n.obj.cat or "")) != "HUB_CAT_"..(n.obj.cat or "") and T("HUB_CAT_"..n.obj.cat) or "PSP", key = T("RT_NOTE_EDIT"),
				funct = function () note_edit(n.obj) end, square = { T("RT_NOTE_DELETE"), function () if os.message(plugin_title(n.obj).."\n\n"..T("RT_NOTE_DELETE").."?",1) == 1 then note_set(n.obj,"") end end } }
		end
		if #out == 0 then out[1] = { text = T("RT_NOTES_NONE"), desc = T("RT_NOTES_HOW"), icon = ICON.guide, tint = ui.dim } end
		return out
	end)
end
