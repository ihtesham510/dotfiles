local cache = os.getenv("XDG_CACHE_HOME") or (os.getenv("HOME") .. "/.cache")
local path = cache .. "/hypr/scheme.lua"

local function load_scheme()
	local chunk = loadfile(path) -- nil if missing or has a syntax error
	if chunk then
		local ok, result = pcall(chunk) -- catches runtime errors inside the file
		if ok and type(result) == "table" then
			return result
		end
	end
	return require("scheme.default")
end

local scheme = load_scheme()

return scheme
