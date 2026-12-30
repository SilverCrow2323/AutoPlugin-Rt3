--[[
	Autoinstall plugin - AutoPlugin Rt: the language of the app.

	Licensed by Creative Commons Attribution-ShareAlike 4.0
	http://creativecommons.org/licenses/by-sa/4.0/

	Dev: TheHeroeGAC
	Designed By Gdljjrod & DevDavisNunez.
	Collaborators: BaltazaR4 & Wzjk.
]]

-- Their flags and names are in imgs/langs: scripts/langs.py
LANGS = { "ENGLISH_US", "ITALIAN", "SPANISH", "FRENCH", "GERMAN", "PORTUGUESE_BR", "POLISH", "RUSSIAN", "JAPANESE", "KOREAN", "CHINESE_S" }

-- The name of a language in the one in use
function lang_name(id)
	local name = LANGUAGE["RT_LN_"..id]
	return name and name:sub(1,6) != "RT_LN_" and name or id
end

-- Its letters have to be on the console before it starts with them
local function letters(id)
	if id != "CHINESE_S" or files.exists("ux0:data/AUTOPLUGRT/font/font.pgf") then return true end
	ui.back()
	message_wait(LANGUAGE["CHINESE_FONT_DOWNLOAD"])
	__file = "font.pgf"
	http.download(string.format("https://raw.githubusercontent.com/%s/%s/master/font/font.pgf", APP_REPO, APP_PROJECT), "ux0:data/AUTOPLUGRT/font/font.pgf")
	__file = ""
	return files.exists("ux0:data/AUTOPLUGRT/font/font.pgf")
end

local function lang_take(id)
	-- one that cannot be read must not be there at the next start
	local paths = { "lang/"..id..".lua", "ux0:data/AUTOPLUGRT/lang/"..id..".lua" }
	for i=1, 2 do
		if files.exists(paths[i]) then
			local code, why = load_code(paths[i])
			if not code then os.message(LANGUAGE["ERROR_LOADING_FILE"].."\n\n"..paths[i].."\n\n"..tostring(why)) return end
		end
	end
	if not letters(id) then os.message(T("UPDATE_WIFI_IS_ON")) return end
	__LANG = id
	write_config()
	-- what was changed in config.txt is written before leaving
	if change or ReloadConfig then tai.sync() end
	ui.back()
	message_wait(LANGUAGE["LANGUAGE_RELOAD"])
	os.delay(600)
	self_restart()
end

function change_lang()
	local sel, pics = 1, {}
	for i=1, #LANGS do
		pics[i] = image.load("imgs/langs/"..LANGS[i]..".png")
		if LANGS[i] == __LANG then sel = i end
	end
	ui.menu(LANGUAGE["MENU_TITLE_LANGUAGE"], function ()
		local out = {}
		for i=1, #LANGS do
			local id = LANGS[i]
			local now = id == __LANG
			if files.exists("lang/"..id..".lua") then
				out[#out+1] = { text = lang_name(id), icon = ICON.language, mark = "radio", picked = now, key = T("RT_CHOOSE"), desc = now and T("RT_LANG_NOW") or T("RT_LANG_TO",lang_name(id)),
					paint = pics[i] and function (x, y) pics[i]:blit(x,y) end or nil, funct = function () if not now then lang_take(id) end end }
			end
		end
		return out
	end,{ sel = sel })
end
