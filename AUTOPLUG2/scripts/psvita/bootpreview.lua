--[[
	AutoPlugin Rt - the start of the Vita, seen in the app: animation, sound and warning.
	Licensed by Creative Commons Attribution-ShareAlike 4.0

	A .rcf (vita-bootanim by SKGleba) is a header of 21 bytes and then the frames, each with its size and a gzip of
	RGBA pixels. Lua is too slow to open a gzip: the same data goes in a .zip, which the Vita opens by itself.
]]

local TMP = "ux0:data/AUTOPLUGRT/anim/"
local MOST = 24*1024*1024	-- memory for the frames
local HZ = 60

local function u16(s, i) local a, b = s:byte(i,i+1) return a and b and a + b*256 or 0 end
local function u32(s, i) return u16(s,i) + u16(s,i+2)*65536 end
local function le(n, bytes)
	local out = {}
	for i=1, bytes do out[i] = string.char(n % 256) n = math.floor(n/256) end
	return table.concat(out)
end

-- { frames = { {at, size}, ... }, w, h, loop } or nil
function rcf_read(data)
	if not data or #data < 25 or data:sub(1,4) != "FCRV" or data:byte(5) != 1 then return nil end
	local out = { frames = {}, loop = data:byte(13) != 0, h = u16(data,18), w = u16(data,20) }
	local count, at = u32(data,14), 22
	if out.w < 16 or out.h < 16 or out.w > 960 or out.h > 544 then return nil end
	if data:byte(12) != 0 then at += 4 + u32(data,at) end	-- the picture that stays at the end
	for i=1, count do
		local size = u32(data,at)
		if size < 26 or at+3+size > #data then break end
		out.frames[i] = { at = at+4, size = size }
		at += 4 + size
	end
	return #out.frames > 0 and out or nil
end

-- The gzip that starts at a place, as a .zip with one file
function gzip_to_zip(data, at, size, name)
	if data:sub(at,at+2) != "\31\139\8" then return nil end
	local flags, from = data:byte(at+3), at+10
	if flags % 8 >= 4 then from += 2 + u16(data,from) end
	for _, bit in ipairs({ 8, 16 }) do	-- name, comment
		if flags % (bit*2) >= bit then
			local stop = data:find("\0",from,true)
			if not stop then return nil end
			from = stop + 1
		end
	end
	if flags % 4 >= 2 then from += 2 end
	local last = at + size - 8
	if from >= last then return nil end
	local body, crc, full = data:sub(from,last-1), data:sub(last,last+3), data:sub(last+4,last+7)
	local about = le(0,2)..le(8,2)..le(0,2)..le(0x21,2)..crc..le(#body,4)..full..le(#name,2)..le(0,2)
	local first = "PK\3\4"..le(20,2)..about..name
	local index = "PK\1\2"..le(20,2)..le(20,2)..about..le(0,2)..le(0,2)..le(0,2)..le(0,4)..le(0,4)..name
	return first..body..index.."PK\5\6"..le(0,4)..le(1,2)..le(1,2)..le(#index,4)..le(#first+#body,4)..le(0,2), u32(full,1)
end

-- As many frames as the memory allows, spread over the whole animation
local function anim_load(path)
	if path:sub(1,10) == "resources/" then asset(path:sub(11)) end
	local fp = io.open(path,"rb")
	local data = fp and fp:read("*a") or nil
	if fp then fp:close() end
	local anim = rcf_read(data)
	if not anim then return nil end
	local bytes = anim.w*anim.h*4
	local every = math.max(1,math.ceil(#anim.frames*bytes/MOST))
	local list = {}
	files.mkdir(TMP)
	buttons.homepopup(0)
	for i=1, #anim.frames, every do
		ui.tick(i,#anim.frames,T("RT_PLAY_LOADING"))
		local f = anim.frames[i]
		local zip, full = gzip_to_zip(data,f.at,f.size,"f.raw")
		if not zip or full != bytes then break end
		files.delete(TMP.."f.raw")
		local to = io.open(TMP.."f.zip","wb")
		if not to then break end
		to:write(zip)
		to:close()
		files.extract(TMP.."f.zip",TMP)
		local from = io.open(TMP.."f.raw","rb")
		local pixels = from and from:read("*a") or nil
		if from then from:close() end
		if not pixels or #pixels != bytes then break end
		local ok, img = pcall(function ()
			local new = image.new(anim.w,anim.h,0x0)
			image.data(new,pixels)
			-- of these two widths the screen shows only a part
			local shown = anim.w == 512 and 480 or anim.w == 768 and 720 or anim.w
			new:resize(960*anim.w/shown,544)
			new:setfilter(__IMG_FILTER_LINEAR,__IMG_FILTER_LINEAR)
			return new
		end)
		if not ok or not img then break end
		list[#list+1] = img
		zip, pixels = nil, nil
		collectgarbage()
	end
	files.delete(TMP)
	buttons.homepopup(1)
	if #list == 0 then return nil end
	-- the Vita draws them one after the other without a clock: about thirty in a second
	return { list = list, hold = 2*every, loop = anim.loop }
end

local function keys_of_preview(text)
	draw.fillrect(0,508,960,36,color.new(0,0,0,150))
	ui.keys({ {scancel,T("STRING_BACK")} })
	if text then screen.print(945,517,text,0.8,ui.dim,0x0,__ARIGHT,640) end
end

-- Draws the animation until it ends (or until O when it goes round). False when O was pressed
local function anim_run(anim, forever, text)
	local at, hold = 1, 0
	while true do
		buttons.read()
		draw.fillrect(0,0,960,544,color.new(0,0,0,255))
		anim.list[at]:blit(0,0)
		keys_of_preview(text)
		screen.flip()
		if buttons.cancel then return false end
		hold += 1
		if hold >= anim.hold then
			hold = 0
			at += 1
			if at > #anim.list then
				if not forever then return true end
				at = 1
			end
		end
	end
end

function anim_preview(path)
	local anim = anim_load(path)
	if not anim then os.message(T("RT_PLAY_FAILED",files.nopath(path))) return false end
	anim_run(anim,true,files.nopath(path))
	anim = nil
	collectgarbage()
	return true
end

---------------------------------------------------------------- sound

local playing, playing_path = nil, nil
function sound_stop()
	if playing then pcall(function () playing:stop() end) end
	playing, playing_path = nil, nil
	collectgarbage()
end
function sound_playing() return playing_path end
-- Channels 1 to 3 are the music of the user and the sounds of the buttons
function sound_play(path)
	sound_stop()
	if path:sub(1,10) == "resources/" then asset(path:sub(11)) end
	local ok, s = pcall(sound.load,path)
	if not files.exists(path) or not ok or not s then return false end
	if not pcall(function () s:play(4) end) then return false end
	playing, playing_path = s, path
	return true
end
-- Seconds of a .wav, from its header
function wav_seconds(path)
	local fp = io.open(path,"rb")
	local head = fp and fp:read(64) or nil
	if fp then fp:close() end
	if not head or #head < 44 or head:sub(1,4) != "RIFF" then return 0 end
	local rate = u32(head,29)
	return rate > 0 and file_size(path)/rate or 0
end

---------------------------------------------------------------- the text of Custom Warning (UTF-16 in the file)

function warning_text()
	local data = nil
	for _, dir in ipairs({ path_tai, "ux0:tai/", "uma0:tai/" }) do
		local fp = io.open(dir.."custom_warning.txt","rb")
		if fp then data = fp:read("*a") fp:close() break end
	end
	if not data or #data < 4 then return nil end
	local out, i = {}, data:sub(1,2) == "\255\254" and 3 or 1
	while i < #data do
		local c = u16(data,i)
		i += 2
		if c == 0 then break end
		if c >= 0xD800 and c < 0xDC00 and i < #data then
			c = 0x10000 + (c-0xD800)*1024 + u16(data,i)-0xDC00
			i += 2
		end
		if c < 0x80 then out[#out+1] = string.char(c)
		elseif c < 0x800 then out[#out+1] = string.char(192+math.floor(c/64),128+c%64)
		elseif c < 0x10000 then out[#out+1] = string.char(224+math.floor(c/4096),128+math.floor(c/64)%64,128+c%64)
		else out[#out+1] = string.char(240+math.floor(c/262144),128+math.floor(c/4096)%64,128+math.floor(c/64)%64,128+c%64) end
	end
	local text = table.concat(out):gsub("\r\n?","\n")
	return text != "" and text or nil
end

-- A black box as large as its text. y, most: where it starts and how high it can be
local function warning_box(text, y, most, tint)
	local size, lines, step = 1.1, nil, nil
	repeat
		lines = ui.lines(text,size,840)
		step = math.floor(21*size*ui.size/100+0.5)
		if #lines*step+40 > most then size -= 0.1 end
	until #lines*step+40 <= most or size < 0.55
	local wide = 200
	for i=1, #lines do wide = math.max(wide,screen.textwidth(lines[i],size)+60) end
	local h = math.min(#lines*step+40,most)
	draw.fillrect(480-wide/2,y,wide,h,color.new(0,0,0,255))
	draw.rect(480-wide/2,y,wide,h,ui.line)
	ui.wrap(480,y+20,text,size,tint,__ACENTER,840,math.floor((most-40)/step))
	return wide, h
end

local function warning_write(old)
	local text = osk.init(T("INSTALLP_OSK_TITLE"), old or T("INSTALLP_OSK_TEXT"))
	if not text or text == "" then return end
	local fp = io.open(path_tai.."custom_warning.txt", "wb")
	if not fp then os.message(T("RT_AM_FAILED")) return end
	fp:write(string.char(0xFF)..string.char(0xFE))
	fp:write(os.toucs2(text))
	fp:close()
	files.delete("ux0:tai/custom_warning.txt")
	files.delete("uma0:tai/custom_warning.txt")
	change = true
	ui.say(T("RT_SAVED"))
end

function custom_warning()
	local text = warning_text()
	buttons.interval(10,6)
	while true do
		ui.read()
		ui.header("Custom Warning")
		ui.row(20,66,920,38,true)
		screen.print(40,76,T("RT_CW_WRITE"),1.0,ui.text,0x0,__ALEFT,850)
		screen.print(40,122,T("RT_CW_SEEN"),0.9,ui.dim,0x0,__ALEFT,880)
		warning_box(text or T("RT_CW_NONE"),152,340,text and color.white or ui.dim)
		ui.footer({ {scancel,T("STRING_BACK")}, {saccept,T("RT_CW_EDIT")} })
		screen.flip()
		if buttons.cancel then return end
		if buttons.accept then
			warning_write(text)
			text = warning_text()
		end
		vol_mp3()
	end
end

---------------------------------------------------------------- the whole start

-- anim, wav: what is in use, or nil. The animation ends when the system comes up; then the warning, and the sound
function boot_preview(anim, wav)
	local film = anim and anim_load(anim) or nil
	if anim and not film then os.message(T("RT_PLAY_FAILED",files.nopath(anim))) end
	local function still(text, seconds, note, tint)
		for i=1, seconds*HZ do
			buttons.read()
			draw.fillrect(0,0,960,544,color.new(0,0,0,255))
			local lines = ui.lines(text,1.2,840)
			local step = math.floor(21*1.2*ui.size/100+0.5)
			ui.wrap(480,math.max(20,254-#lines*step/2),text,1.2,tint,__ACENTER,840,math.floor(480/step))
			keys_of_preview(note)
			screen.flip()
			if buttons.cancel then return false end
		end
		return true
	end
	local on
	if film then on = anim_run(film,false,"1/2  "..T("RT_ANIM"))
	else on = still(T("RT_PLAY_LOGO"),2,"1/2  "..T("RT_ANIM"),ui.dim) end
	film = nil
	collectgarbage()
	if not on then return end
	local mine = tai.find("main","custom_warning.suprx") and warning_text() or nil
	local note = "2/2  Warning + "..(wav and T("RT_SOUND") or T("RT_PLAY_SILENT"))
	if wav and not sound_play(wav) then note = T("RT_PLAY_FAILED",files.nopath(wav)) end
	still(mine or T("RT_PLAY_SONY"),math.min(math.max(4,math.ceil(wav and wav_seconds(wav) or 0)),15),note,mine and color.white or ui.dim)
	sound_stop()
end
