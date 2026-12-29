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

function download_install(url,name)

	files.delete("tmp")
	local onNetGetFileOld = onNetGetFile
	onNetGetFile = nil
	http.download(url,"tmp")
	onNetGetFile = onNetGetFileOld

	if files.exists("tmp") then
		local objh = html.parsefile("tmp")
		if objh then

			local links = objh:findall(html.TAG_A)
			if links then
				--os.message("Links "..#links)
				for i=1,#links do
					if links[i].href then

						if links[i].href:find("releases/tag/",1,true) then
						--	os.message(links[i].href)
							__file = name.." "..files.nopath(links[i].href)
							--os.message(__file)
							--os.message(files.nofile(url).."download/"..files.nopath(links[i].href).."/"..name)
							local res = http.download(files.nofile(url).."download/"..files.nopath(links[i].href).."/"..name,"ux0:data/AUTOPLUGRT/vpks/"..name)
							if res and res.headers and res.headers.status_code == 200 and files.exists("ux0:data/AUTOPLUGRT/vpks/"..name) then
								__icon = get_icon0("ux0:data/AUTOPLUGRT/vpks/"..name)
								if __icon then __icon:center() end						
								game.install("ux0:data/AUTOPLUGRT/vpks/"..name,false)
								__icon = nil
								break
							end
						end

					end
				end
			else
				os.message(LANGUAGE["LANG_ONLINE_FAIL_CONEXION"])
			end
		else
			os.message(LANGUAGE["UPDATE_WIFI_IS_ON"])
		end
	else
		os.message(LANGUAGE["UPDATE_WIFI_IS_ON"])
	end

	--Clean
	files.delete("ux0:data/AUTOPLUGRT/vpks/")
	files.delete("tmp")
	__file = ""

end
