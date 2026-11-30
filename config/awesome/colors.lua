-- Live iris palette loader with fallback and wallpaper helper.
local M = {}

local fallback = {
	bg = "#040404",
	surface = "#1a1919",
	fg = "#a9faf9",
	dim = "#554f4f",
	accent = "#5af5f4",
	red = "#b66a54",
	green = "#54b6a0",
	yellow = "#c0f910",
}

local home = os.getenv("HOME") or ""
local cache_dir = home .. "/.cache/iris"

local ok, palette = pcall(dofile, cache_dir .. "/oxwm-colors.lua")
if not ok or type(palette) ~= "table" then
	palette = fallback
end

for k, v in pairs(fallback) do
	if type(palette[k]) ~= "string" or palette[k] == "" then
		palette[k] = v
	end
end

M.bg = palette.bg
M.surface = palette.surface
M.fg = palette.fg
M.dim = palette.dim
M.accent = palette.accent
M.red = palette.red
M.green = palette.green
M.yellow = palette.yellow

function M.alpha(hex, alpha_hex)
	if type(hex) ~= "string" then
		return hex
	end
	local base = hex:match("^(#%x%x%x%x%x%x)")
	if not base then
		return hex
	end
	return base .. (alpha_hex or "ff")
end

function M.wallpaper()
	local f = io.open(cache_dir .. "/wallpaper", "r")
	if not f then
		return nil
	end
	local path = f:read("*a")
	f:close()
	if not path then
		return nil
	end
	path = path:gsub("^%s+", ""):gsub("%s+$", "")
	if path == "" then
		return nil
	end
	local check = io.open(path, "r")
	if not check then
		return nil
	end
	check:close()
	return path
end

return M
