--[[ 
	Autoinstall plugin

	Licensed by Creative Commons Attribution-ShareAlike 4.0
	http://creativecommons.org/licenses/by-sa/4.0/
	
	Dev: TheHeroeGAC
	Designed By Gdljjrod & DevDavisNunez.
	Collaborators: BaltazaR4 & Wzjk.
]]

function custom_warning()

	local text = osk.init(LANGUAGE["INSTALLP_OSK_TITLE"], LANGUAGE["INSTALLP_OSK_TEXT"])
	if not text then return end

	local fp = io.open(path_tai.."custom_warning.txt", "wb")
	if fp then
		fp:write(string.char(0xFF)..string.char(0xFE))
		fp:write(os.toucs2(text))
		fp:close()
		files.delete("ux0:tai/custom_warning.txt")
		files.delete("uma0:tai/custom_warning.txt")
		if os.message(LANGUAGE["RESTART_QUESTION"],1) == 1 then
			change = true
			exit_bye_bye()
		end
	end
end

function custom_trimpose()

	local text = osk.init(LANGUAGE["TRANSIMPOSE_OSK_TITLE"], 125, 3, __OSK_TYPE_NUMBER, __OSK_MODE_TEXT)
	if not text then return end

	local fp = io.open("ur0:data/trimpose.txt", "wb")
	if fp then
		fp:write(tonumber(text))
		fp:close()

		if back then back:blit(0,0) end
			ui.note(LANGUAGE["TRANSIMPOSE_LEVEL"])
		os.delay(1500)

		if os.message(LANGUAGE["RESTART_QUESTION"],1) == 1 then
			change = true
			exit_bye_bye()
		end

	end
end

dofile("scripts/psvita/bootanim.lua")
dofile("scripts/psvita/quickedit.lua")
dofile("plugins/waves.lua")
dofile("scripts/psvita/livearea.lua")
dofile("scripts/psvita/tweaks.lua")
