-- AwesomeWM 4.3 beautiful theme driven by the iris palette (110 DPI glass style).
local gears = require("gears")
local xresources = require("beautiful.xresources")
local dpi = xresources.apply_dpi
local c = require("colors")

local default_dir = "/usr/share/awesome/themes/default"
local layouts_dir = default_dir .. "/layouts"
local titlebar_dir = default_dir .. "/titlebar"

local theme = {}

-- Typography
theme.font = "JetBrainsMono Nerd Font Propo SemiBold 11"
theme.hotkeys_font = "JetBrainsMono Nerd Font Propo SemiBold 11"
theme.hotkeys_description_font = "JetBrainsMono Nerd Font Propo 10.5"

-- Base palette
theme.bg_normal = c.bg
theme.bg_focus = c.surface
theme.bg_urgent = c.red
theme.bg_minimize = c.bg
theme.bg_systray = c.bg

theme.fg_normal = c.fg
theme.fg_focus = c.accent
theme.fg_urgent = c.bg
theme.fg_minimize = c.dim

-- Gaps & Borders (smart gaps via gap_single_client = false)
theme.useless_gap = dpi(6)
theme.gap_single_client = false
theme.border_width = dpi(3)
theme.border_normal = c.dim
theme.border_focus = c.accent
theme.border_marked = c.yellow

-- Lateral Wibar & Systray
theme.wibar_width = dpi(66)
theme.wibar_bg = c.alpha(c.bg, "e8")
theme.wibar_fg = c.fg
theme.systray_icon_spacing = dpi(6)

-- Taglist
theme.taglist_fg_focus = c.accent
theme.taglist_bg_focus = c.surface
theme.taglist_fg_occupied = c.fg
theme.taglist_bg_occupied = c.alpha(c.surface, "66")
theme.taglist_fg_empty = c.dim
theme.taglist_bg_empty = c.bg
theme.taglist_fg_urgent = c.bg
theme.taglist_bg_urgent = c.red

-- Tasklist
theme.tasklist_bg_focus = c.surface
theme.tasklist_fg_focus = c.accent
theme.tasklist_bg_normal = c.alpha(c.surface, "55")
theme.tasklist_fg_normal = c.dim
theme.tasklist_bg_minimize = c.alpha(c.bg, "80")
theme.tasklist_fg_minimize = c.dim
theme.tasklist_bg_urgent = c.red
theme.tasklist_fg_urgent = c.bg
theme.tasklist_plain_task_name = true

-- Menu
theme.menu_height = dpi(32)
theme.menu_width = dpi(210)
theme.menu_border_width = dpi(2)
theme.menu_border_color = c.accent
theme.menu_bg_normal = c.alpha(c.bg, "f0")
theme.menu_fg_normal = c.fg
theme.menu_bg_focus = c.surface
theme.menu_fg_focus = c.accent
theme.menu_submenu_icon = nil

-- Menubar
theme.menubar_bg_normal = c.alpha(c.bg, "f0")
theme.menubar_fg_normal = c.fg
theme.menubar_bg_focus = c.surface
theme.menubar_fg_focus = c.accent
theme.menubar_border_color = c.accent
theme.menubar_border_width = dpi(2)

-- Notifications (naughty)
theme.notification_bg = c.alpha(c.bg, "f0")
theme.notification_fg = c.fg
theme.notification_border_color = c.accent
theme.notification_border_width = dpi(2)
theme.notification_max_width = dpi(460)
theme.notification_icon_size = dpi(54)
theme.notification_shape = function(cr, w, h)
	gears.shape.rounded_rect(cr, w, h, dpi(12))
end

-- Hotkeys popup
theme.hotkeys_bg = c.alpha(c.bg, "f2")
theme.hotkeys_fg = c.fg
theme.hotkeys_border_color = c.accent
theme.hotkeys_border_width = dpi(2)
theme.hotkeys_modifiers_fg = c.yellow
theme.hotkeys_label_bg = c.accent
theme.hotkeys_label_fg = c.bg
theme.hotkeys_group_margin = dpi(18)

-- Tooltips
theme.tooltip_bg = c.alpha(c.surface, "f2")
theme.tooltip_fg = c.fg
theme.tooltip_border_color = c.accent
theme.tooltip_border_width = dpi(1)
theme.tooltip_shape = function(cr, w, h)
	gears.shape.rounded_rect(cr, w, h, dpi(8))
end

-- Calendar popup
theme.calendar_month_bg_color = c.alpha(c.bg, "f2")
theme.calendar_month_border_color = c.accent
theme.calendar_month_border_width = dpi(2)
theme.calendar_header_fg_color = c.accent
theme.calendar_weekday_fg_color = c.dim
theme.calendar_normal_fg_color = c.fg
theme.calendar_focus_fg_color = c.bg
theme.calendar_focus_bg_color = c.accent

-- Titlebar (shown only on floating windows)
theme.titlebar_bg_normal = c.surface
theme.titlebar_fg_normal = c.dim
theme.titlebar_bg_focus = c.bg
theme.titlebar_fg_focus = c.fg

-- Recolored built-in layout icons
theme.layout_tile = gears.color.recolor_image(layouts_dir .. "/tilew.png", c.accent)
theme.layout_floating = gears.color.recolor_image(layouts_dir .. "/floatingw.png", c.accent)
theme.layout_max = gears.color.recolor_image(layouts_dir .. "/maxw.png", c.accent)
-- Custom layouts (names: carousel, treetile, centered, mstab, cascade, cascadetile)
local lib_icons = require("gears.filesystem").get_configuration_dir() .. "lib/bling/icons/layouts"
theme.layout_carousel = gears.color.recolor_image(layouts_dir .. "/fairhw.png", c.accent)
theme.layout_treetile = gears.color.recolor_image(layouts_dir .. "/dwindlew.png", c.accent)
theme.layout_centered = gears.color.recolor_image(lib_icons .. "/centered.png", c.accent)
theme.layout_mstab = gears.color.recolor_image(lib_icons .. "/mstab.png", c.accent)
theme.layout_cascade = gears.color.recolor_image(layouts_dir .. "/magnifierw.png", c.accent)
theme.layout_cascadetile = gears.color.recolor_image(layouts_dir .. "/tileleftw.png", c.accent)

-- Recolored built-in titlebar icons
theme.titlebar_close_button_normal = gears.color.recolor_image(titlebar_dir .. "/close_normal.png", c.dim)
theme.titlebar_close_button_focus = gears.color.recolor_image(titlebar_dir .. "/close_focus.png", c.red)

theme.titlebar_maximized_button_normal_inactive = gears.color.recolor_image(titlebar_dir .. "/maximized_normal_inactive.png", c.dim)
theme.titlebar_maximized_button_focus_inactive = gears.color.recolor_image(titlebar_dir .. "/maximized_focus_inactive.png", c.accent)
theme.titlebar_maximized_button_normal_active = gears.color.recolor_image(titlebar_dir .. "/maximized_normal_active.png", c.dim)
theme.titlebar_maximized_button_focus_active = gears.color.recolor_image(titlebar_dir .. "/maximized_focus_active.png", c.accent)

theme.titlebar_floating_button_normal_inactive = gears.color.recolor_image(titlebar_dir .. "/floating_normal_inactive.png", c.dim)
theme.titlebar_floating_button_focus_inactive = gears.color.recolor_image(titlebar_dir .. "/floating_focus_inactive.png", c.accent)
theme.titlebar_floating_button_normal_active = gears.color.recolor_image(titlebar_dir .. "/floating_normal_active.png", c.dim)
theme.titlebar_floating_button_focus_active = gears.color.recolor_image(titlebar_dir .. "/floating_focus_active.png", c.accent)

-- Wallpaper
theme.wallpaper = c.wallpaper()

return theme
