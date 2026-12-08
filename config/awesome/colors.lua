-- Live iris palette loader with fallback and wallpaper helper.
local M = {}

local fallback = {
	dark = true,
	bg = "#0e0e10",
	surface = "#18181c",
	surface_raised = "#212126",
	surface_recessed = "#09090b",
	bevel_light = "#303038",
	bevel_dark = "#040406",
	border_subtle = "#292930",
	fg = "#f0f0ee",
	dim = "#7a7a82",
	accent = "#9d5ecb",
	signal = "#d71921",
	red = "#e24b50",
	green = "#53b88b",
	yellow = "#dfb14e",
}

local home = os.getenv("HOME") or ""
local cache_dir = home .. "/.cache/iris"

local ok, palette = pcall(dofile, cache_dir .. "/awesome-colors.lua")
if not ok or type(palette) ~= "table" then
	palette = fallback
end

for k, v in pairs(fallback) do
	if k == "dark" then
		if type(palette.dark) ~= "boolean" then
			palette.dark = v
		end
	elseif type(palette[k]) ~= "string" or palette[k] == "" then
		palette[k] = v
	end
end

M.dark = palette.dark
M.bg = palette.bg
M.surface = palette.surface
M.surface_raised = palette.surface_raised
M.surface_recessed = palette.surface_recessed
M.bevel_light = palette.bevel_light
M.bevel_dark = palette.bevel_dark
M.border_subtle = palette.border_subtle
M.fg = palette.fg
M.dim = palette.dim
M.accent = palette.accent
M.signal = palette.signal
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
