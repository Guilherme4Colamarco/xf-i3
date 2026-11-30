-- AwesomeWM 4.3 client rules (based on i3/config and oxwm/rules.lua).
local awful = require("awful")
local beautiful = require("beautiful")

local M = {}

function M.setup(clientkeys, clientbuttons)
	awful.rules.rules = {
		-- Base rule for all clients
		{
			rule = {},
			properties = {
				border_width = beautiful.border_width,
				border_color = beautiful.border_normal,
				focus = awful.client.focus.filter,
				raise = true,
				keys = clientkeys,
				buttons = clientbuttons,
				screen = awful.screen.preferred,
				placement = awful.placement.no_overlap + awful.placement.no_offscreen,
				titlebars_enabled = false,
				maximized = false,
				maximized_horizontal = false,
				maximized_vertical = false,
			},
		},

		-- Floating utilities, dialogs, settings, and popups (centered)
		{
			rule_any = {
				type = { "dialog", "utility", "splash", "toolbar" },
				role = {
					"pop-up",
					"bubble",
					"task_dialog",
					"Preferences",
					"AlarmWindow",
					"ConfigManager",
				},
				class = {
					"pavucontrol",
					"Pavucontrol",
					"Gimp",
					"gimp",
					"Nm-connection-editor",
					"Blueman-manager",
					"File-roller",
					"Engrampa",
					"qt6ct",
					"Galculator",
					"Gnome-calculator",
					"Xfce4-appfinder",
					"Xfce4-settings-manager",
					"Xfce4-display-settings",
					"Xfce4-taskmanager",
					"Xfce4-about",
					"Xfce4-clipman-history",
					"Xfce4-screenshooter",
					"Arandr",
					"Solaar",
				},
				name = {
					"btop",
					"Event Tester",
					"File Operation Progress",
					"Confirm to replace files",
				},
			},
			properties = {
				floating = true,
				placement = awful.placement.centered + awful.placement.no_overlap + awful.placement.no_offscreen,
			},
		},

		-- Thunar operation / property dialogs
		{
			rule = { class = "Thunar" },
			rule_any = {
				name = {
					"Progress",
					"Transfer",
					"Copiando",
					"Movendo",
					"Apagando",
					"Propriedades",
					"Properties",
					"Confirm",
				},
			},
			properties = {
				floating = true,
				placement = awful.placement.centered + awful.placement.no_overlap + awful.placement.no_offscreen,
			},
		},

		-- Picture-in-Picture windows stay on top and floating
		{
			rule_any = {
				name = { "Picture-in-Picture", "Picture in picture" },
			},
			properties = {
				floating = true,
				ontop = true,
			},
		},
	}
end

return M
