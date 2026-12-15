--- @since 26.8.15
--- @sync entry
-- remember-pane.yazi: toggle-pane that remembers which panes you hid, across sessions.

local PANES = { "parent", "current", "preview" }
local INDEX = { parent = 1, current = 2, preview = 3 }

local function default_path()
	local appdata = os.getenv("APPDATA")
	if ya.target_family() == "windows" and appdata then
		return appdata .. "\\yazi\\state\\remember-pane"
	end
	local state = os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")
	return state .. "/yazi/remember-pane"
end

-- st.base:  the ratio from yazi.toml, snapshotted before anything is hidden
-- st.min:   set of hidden panes, e.g. { parent = true }
-- st.max:   name of the maximised pane, or nil
local function ensure(st)
	if st.base then return end
	local r = rt.mgr.ratio
	st.base = { r[1], r[2], r[3] }
	st.min, st.max = st.min or {}, st.max
	st.path = st.path or default_path()
end

local function apply(st)
	local r = { st.base[1], st.base[2], st.base[3] }
	for name in pairs(st.min) do r[INDEX[name]] = 0 end
	if st.max then r[INDEX[st.max]] = 9999 end
	rt.mgr.ratio = r
	st.applied = r
end

-- If the ratio changed since we last set it (mouse drag-resize, another plugin),
-- adopt the new widths of the visible panes so a toggle doesn't snap them back.
local function adopt(st)
	local r, a = rt.mgr.ratio, st.applied
	if not a or (r[1] == a[1] and r[2] == a[2] and r[3] == a[3]) then return end
	for i = 1, 3 do
		if r[i] ~= 0 and r[i] ~= 9999 then st.base[i] = r[i] end
	end
end

local function load(st)
	local f = io.open(st.path, "r")
	if not f then return end
	for line in f:lines() do
		local key, value = line:match("^(%w+)=(.*)$")
		if key == "min" then
			for name in value:gmatch("%w+") do
				if INDEX[name] then st.min[name] = true end
			end
		elseif key == "max" and st.persist_max and INDEX[value] then
			st.max = value
		end
	end
	f:close()
end

local function save(st)
	local hidden = {}
	for _, name in ipairs(PANES) do
		if st.min[name] then hidden[#hidden + 1] = name end
	end
	local max = st.persist_max and st.max or ""
	if #hidden == 0 and max == "" then
		os.remove(st.path)
		return
	end

	local f = io.open(st.path, "w")
	if not f then
		local dir = st.path:match("^(.*)[/\\]")
		if ya.target_family() == "windows" then
			os.execute('mkdir "' .. dir .. '" 2>nul')
		else
			os.execute("mkdir -p '" .. dir:gsub("'", "'\\''") .. "'")
		end
		f = io.open(st.path, "w")
	end
	if not f then
		return ya.notify { title = "remember-pane", content = "Can't write " .. st.path, level = "warn", timeout = 5 }
	end
	f:write("min=" .. table.concat(hidden, ",") .. "\nmax=" .. max .. "\n")
	f:close()
end

local function setup(st, opts)
	opts = opts or {}
	st.path = opts.path
	st.persist_max = opts.persist_max == true
	ensure(st)
	load(st)
	apply(st)
end

local function entry(st, job)
	job = type(job) == "string" and { args = { job } } or job
	ensure(st)
	adopt(st)
	local act, to = string.match(job.args[1] or "", "^(%a+)-(%a+)$")

	if act == "min" and INDEX[to] then
		st.min[to] = not st.min[to] or nil
	elseif act == "max" and INDEX[to] then
		st.max = st.max ~= to and to or nil
	elseif job.args[1] == "reset" then
		st.min, st.max = {}, nil
	else
		return ya.notify { title = "remember-pane", content = "Unknown action: " .. tostring(job.args[1]), level = "error", timeout = 5 }
	end

	apply(st)
	save(st)
	ya.emit("app:resize", {})
end

return { setup = setup, entry = entry }
