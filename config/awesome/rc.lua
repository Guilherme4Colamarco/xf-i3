-- AwesomeWM 4.3 main configuration (lateral desktop+TWM hybrid, centered modals, iris-themed).
pcall(require, "luarocks.loader")

local gears = require("gears")
local awful = require("awful")
require("awful.autofocus")
local wibox = require("wibox")
local beautiful = require("beautiful")
local naughty = require("naughty")
local dpi = beautiful.xresources.apply_dpi

-- Error handling (startup + runtime via built-in naughty)
if awesome.startup_errors then
	naughty.notify({
		preset = naughty.config.presets.critical,
		title = "Erro na inicialização do AwesomeWM",
		text = awesome.startup_errors,
	})
end

do
	local in_error = false
	awesome.connect_signal("debug::error", function(err)
		if in_error then
			return
		end
		in_error = true
		naughty.notify({
			preset = naughty.config.presets.critical,
			title = "Erro no AwesomeWM",
			text = tostring(err),
		})
		in_error = false
	end)
end

-- Fix logical DPI before initializing theme (DP-0 1080p reports ~70 physical DPI)
local LOGICAL_DPI = 110
beautiful.xresources.set_dpi(LOGICAL_DPI)
for s in screen do
	beautiful.xresources.set_dpi(LOGICAL_DPI, s)
end

-- Palette & Theme
local colors = require("colors")
beautiful.init(gears.filesystem.get_configuration_dir() .. "theme.lua")

-- Built-in naughty notification presets
naughty.config.defaults.timeout = 5
naughty.config.defaults.margin = dpi(12)
naughty.config.defaults.position = "top_right"
naughty.config.presets.critical.bg = colors.alpha(colors.bg, "f2")
naughty.config.presets.critical.fg = colors.fg
naughty.config.presets.critical.border_color = colors.red
naughty.config.presets.low.border_color = colors.dim

-- Variables
local modkey = "Mod4"
local terminal = "kitty"

-- Custom layout modules live in ~/.config/awesome/lib (isolated from the system Lua path)
package.path = gears.filesystem.get_configuration_dir() .. "lib/?.lua;"
	.. gears.filesystem.get_configuration_dir() .. "lib/?/init.lua;" .. package.path

local scrolling = require("scrolling") -- niri-style scrolling strip (name = "carousel")
local treetile = require("treetile") -- i3/bspwm-style binary tree
treetile.new_focus = true -- new clients take focus via rules (focus = awful.client.focus.filter)
local bling_layout = require("bling.layout")
local lain_layout = require("lain.layout")

-- Layouts: native Tile/Floating/Max + 6 custom ones
awful.layout.layouts = {
	awful.layout.suit.tile,
	awful.layout.suit.floating,
	awful.layout.suit.max,
	scrolling,
	treetile,
	bling_layout.centered,
	bling_layout.mstab,
	lain_layout.cascade,
	lain_layout.cascade.tile,
}

-- Menus, wibar, keybinds, rules
local menus = require("menus").setup(terminal, colors)
local bar = require("bar")
local keys = require("keybinds").setup(modkey, terminal, menus, { scrolling = scrolling, treetile = treetile, bling = bling_layout, lain = lain_layout })

root.keys(keys.globalkeys)
root.buttons(gears.table.join(
	awful.button({}, 3, function()
		menus.main_menu:toggle()
	end),
	awful.button({}, 4, awful.tag.viewnext),
	awful.button({}, 5, awful.tag.viewprev)
))

require("rules").setup(keys.clientkeys, keys.clientbuttons)

-- Native wallpaper via gears.wallpaper
local function set_wallpaper(s)
	if beautiful.wallpaper then
		local wallpaper = beautiful.wallpaper
		if type(wallpaper) == "function" then
			wallpaper = wallpaper(s)
		end
		gears.wallpaper.maximized(wallpaper, s, true)
	else
		gears.wallpaper.set(colors.bg)
	end
end

screen.connect_signal("property::geometry", set_wallpaper)

awful.screen.connect_for_each_screen(function(s)
	beautiful.xresources.set_dpi(LOGICAL_DPI, s)
	set_wallpaper(s)
	awful.tag({ "1", "2", "3", "4", "5", "6", "7", "8", "9" }, s, awful.layout.layouts[1])
	bar.setup(s, colors, menus, modkey)
end)

-- Dynamic titlebars & rounded corners: only for normal floating (non-fullscreen/maximized) windows
local function sync_titlebar(c)
	if not c or not c.valid then
		return
	end
	-- macOS-style: titlebar on every normal window (tiled or floating), hidden only in fullscreen
	if not c.requests_no_titlebar and c.type == "normal" and not c.fullscreen then
		awful.titlebar.show(c)
	else
		awful.titlebar.hide(c)
	end

	if not c.fullscreen and not c.maximized then
		c.shape = function(cr, w, h)
			gears.shape.rounded_rect(cr, w, h, dpi(10))
		end
	else
		c.shape = gears.shape.rectangle
	end
end

-- Signals
client.connect_signal("manage", function(c)
	if awesome.startup and not c.size_hints.user_position and not c.size_hints.program_position then
		awful.placement.no_offscreen(c)
	elseif not awesome.startup then
		-- Attach new clients as slave (matches oxwm attach_method = "aside")
		awful.client.setslave(c)
	end
	sync_titlebar(c)
end)

client.connect_signal("request::titlebars", function(c)
	local function unmaximize_client()
		if c.maximized or c.maximized_horizontal or c.maximized_vertical then
			c.maximized = false
			c.maximized_horizontal = false
			c.maximized_vertical = false
		end
	end

	local buttons = gears.table.join(
		awful.button({}, 1, function()
			c:emit_signal("request::activate", "titlebar", { raise = true })
			unmaximize_client()
			if awful.mouse.client.move then
				awful.mouse.client.move(c)
			end
		end),
		awful.button({}, 3, function()
			c:emit_signal("request::activate", "titlebar", { raise = true })
			unmaximize_client()
			awful.mouse.client.resize(c)
		end)
	)

	-- Double-click title to toggle maximize
	local last_click = 0
	local title_buttons = gears.table.join(
		awful.button({}, 1, function()
			c:emit_signal("request::activate", "titlebar", { raise = true })
			local now = os.clock()
			if (now - last_click) < 0.35 then
				c.maximized = not c.maximized
				c:raise()
				last_click = 0
			else
				last_click = now
				unmaximize_client()
				awful.mouse.client.move(c)
			end
		end),
		awful.button({}, 3, function()
			c:emit_signal("request::activate", "titlebar", { raise = true })
			unmaximize_client()
			awful.mouse.client.resize(c)
		end)
	)

	-- macOS traffic lights: close (red) · minimize (yellow) · zoom (green)
	local dot_size = dpi(14)
	local dot_gap = dpi(8)
	local dots = {}
	local group_hover = false

	local function refresh_dots()
		for _, d in ipairs(dots) do
			d.bg_widget.bg = (client.focus == c or group_hover) and d.color or colors.dim
			d.glyph.markup = group_hover
					and string.format(
						'<span foreground="%s" font="JetBrainsMono Nerd Font Propo Bold 8">%s</span>',
						colors.bg,
						d.symbol
					)
				or ""
		end
	end

	local function make_dot(color, symbol, action)
		local glyph = wibox.widget({ align = "center", valign = "center", widget = wibox.widget.textbox })
		local bg_widget = wibox.widget({
			glyph,
			forced_width = dot_size,
			forced_height = dot_size,
			bg = color,
			shape = gears.shape.circle,
			widget = wibox.container.background,
		})
		bg_widget:buttons(gears.table.join(awful.button({}, 1, function()
			action()
		end)))
		dots[#dots + 1] = { bg_widget = bg_widget, glyph = glyph, color = color, symbol = symbol }
		return bg_widget
	end

	local traffic_lights = wibox.widget({
		make_dot(colors.red, "×", function()
			c:kill()
		end),
		make_dot(colors.yellow, "−", function()
			c.minimized = true
		end),
		make_dot(colors.green, "+", function()
			c.maximized = not c.maximized
			c:raise()
		end),
		spacing = dot_gap,
		layout = wibox.layout.fixed.horizontal,
	})
	traffic_lights:connect_signal("mouse::enter", function()
		group_hover = true
		refresh_dots()
	end)
	traffic_lights:connect_signal("mouse::leave", function()
		group_hover = false
		refresh_dots()
	end)
	c:connect_signal("focus", refresh_dots)
	c:connect_signal("unfocus", refresh_dots)
	refresh_dots()

	local lights_width = 3 * dot_size + 2 * dot_gap
	local side_pad = dpi(14)

	awful.titlebar(c, { size = dpi(32) }):setup({
		{
			{
				traffic_lights,
				left = side_pad,
				widget = wibox.container.margin,
			},
			valign = "center",
			widget = wibox.container.place,
		},
		{
			{
				align = "center",
				widget = awful.titlebar.widget.titlewidget(c),
			},
			buttons = title_buttons,
			layout = wibox.layout.flex.horizontal,
		},
		{
			-- spacer mirroring the traffic lights so the title is truly centered
			forced_width = lights_width + side_pad,
			buttons = buttons,
			widget = wibox.container.background,
		},
		layout = wibox.layout.align.horizontal,
	})
end)

client.connect_signal("property::floating", sync_titlebar)
client.connect_signal("property::fullscreen", sync_titlebar)
client.connect_signal("property::maximized", sync_titlebar)
client.connect_signal("tagged", sync_titlebar)

tag.connect_signal("property::layout", function(t)
	for _, c in ipairs(t:clients()) do
		sync_titlebar(c)
	end
end)

-- Smart borders: hide border when only 1 visible tiled client or in max/fullscreen
screen.connect_signal("arrange", function(s)
	local max_layout = s.selected_tag and (s.selected_tag.layout == awful.layout.suit.max)
	local only_one = #s.tiled_clients == 1
	for _, c in ipairs(s.clients) do
		if c.fullscreen or c.maximized then
			c.border_width = 0
		elseif (only_one and not c.floating) or (max_layout and not c.floating) then
			c.border_width = 0
		else
			c.border_width = beautiful.border_width
		end
	end
end)

-- Click-to-focus (no mouse::enter focus, matching i3 focus_follows_mouse = no)
client.connect_signal("focus", function(c)
	c.border_color = beautiful.border_focus
end)

client.connect_signal("unfocus", function(c)
	c.border_color = beautiful.border_normal
end)

-- Autostart
require("autostart")
