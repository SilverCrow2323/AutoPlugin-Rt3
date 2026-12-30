--[[ 
	Autoinstall plugin

	Licensed by Creative Commons Attribution-ShareAlike 4.0
	http://creativecommons.org/licenses/by-sa/4.0/
	
	Dev: TheHeroeGAC
	Designed By Gdljjrod & DevDavisNunez.
	Collaborators: BaltazaR4 & Wzjk.
]]

files.mkdir("ux0:data/AUTOPLUGRT/vpks/")

function get_icon0(obj)

	local vpk = files.scan(obj,1)
	if vpk and #vpk > 0 then
		for i=1,#vpk do
			local name = vpk[i].name:lower()
			if name == "sce_sys/icon0.png" then return game.geticon0(obj, vpk[i].pos) end
		end
    end
	return nil
end
