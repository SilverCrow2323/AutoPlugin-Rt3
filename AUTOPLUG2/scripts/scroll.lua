--[[
	## Library Scroll ##
	Designed By DevDavis (Davis Nuñez) 2011 - 2018.
	Based on library of Robert Galarga.
	Create a obj scroll, this is very usefull for list show

	Modified by gdljjrod 2019

]]

function newScroll(a,b,c)

	local obj = {ini=1,sel=1,lim=1,maxim=0,minim=0}

	-- rows with "head" are titles of a section: they are shown but never selected
	local function head(i)
		local row = type(obj.rows) == "table" and obj.rows[i] or nil
		return type(row) == "table" and row.head != nil
	end
	local function free(from, to, step)
		for i=from, to, step do if not head(i) then return true end end
		return false
	end

	-- leaves a title, after the position has been set from outside
	function obj:settle()
		if obj.maxim > 0 and head(obj.sel) and not obj:down() then obj:up() end
	end

	function obj:set(tab,mxn,modemintomin) -- Set a obj scroll
		obj.rows = tab
		obj.ini,obj.sel,obj.lim,obj.maxim,obj.minim, obj.mxn = 1,1,1,1,1,mxn
		if(type(tab)=="number")then
			if tab > mxn then obj.lim=mxn else obj.lim=tab end
			obj.maxim = tab
		else
			if #tab > mxn then obj.lim=mxn else obj.lim=#tab end
			obj.maxim = #tab
		end
		if modemintomin then obj.minim = obj.lim end
		obj:settle()
	end

	function obj:max(mx)
		obj.maxim = #mx
	end

	local function one_up()
		if obj.sel>obj.ini then obj.sel=obj.sel-1 return true
		elseif obj.ini-1>=obj.minim then
			obj.ini,obj.sel,obj.lim=obj.ini-1,obj.sel-1,obj.lim-1
			return true
		end
	end

	local function one_down()
		if obj.sel<obj.lim then obj.sel=obj.sel+1 return true
		elseif obj.lim+1<=obj.maxim then
			obj.ini,obj.sel,obj.lim=obj.ini+1,obj.sel+1,obj.lim+1
			return true
		end
	end

	function obj:up()
		if not free(obj.sel-1, 1, -1) then
			-- first row: show the title above it too
			while obj.ini > 1 and obj.sel < obj.lim do obj.ini, obj.lim = obj.ini-1, obj.lim-1 end
			return nil
		end
		repeat one_up() until not head(obj.sel)
		if obj.sel == obj.ini and obj.ini > 1 and head(obj.sel-1) and obj.sel < obj.lim then obj.ini, obj.lim = obj.ini-1, obj.lim-1 end
		return true
	end

	function obj:down()
		if not free(obj.sel+1, obj.maxim, 1) then return nil end
		repeat one_down() until not head(obj.sel)
		return true
	end

	function obj:delete(tab)
		table.remove(tab,obj.sel)

		if obj.ini == 1 then
			if obj.sel == obj.maxim then obj.sel-=1 end
			if #tab > obj.mxn then obj.lim = obj.mxn else obj.lim = #tab end
		else
			if obj.sel == obj.maxim then
				obj.sel,obj.ini,obj.lim = obj.sel-1,obj.ini-1,obj.lim-1
			else
				if (#tab - obj.ini) + 1 < obj.mxn then obj.lim,obj.ini = obj.lim-1,obj.ini-1 end
			end
		end
		obj.maxim = #tab
	end

	if a and b then
		obj:set(a,b,c)
	end

	return obj

end
