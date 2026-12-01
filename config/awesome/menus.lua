-- Built-in centered modals (Apps, Power/Session, Layouts, Run/Lua prompts) & context menu.
local awful = require("awful")
local beautiful = require("beautiful")
local gears = require("gears")
local wibox = require("wibox")
local menubar = require("menubar")
local hotkeys_popup = require("awful.hotkeys_popup")
local dpi = require("beautiful.xresources").apply_dpi

local M = {}

local function pango_escape(s)
	return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

function M.setup(terminal, colors)
	menubar.utils.terminal = terminal
	menubar.show_categories = false

	local modal_bg = colors.alpha(colors.bg, "f0")
	local card_bg = colors.alpha(colors.surface, "cc")
	local card_hover_bg = colors.surface

	-- =========================================================================
	-- 1. Context Menu (desktop right-click)
	-- =========================================================================
	local session_items = {
		{ "Bloquear", "xfce4-screensaver-command --lock" },
		{ "Suspender", "systemctl suspend" },
		{ "Recarregar", awesome.restart },
		{ "Sair", function() awesome.quit() end },
		{ "Reiniciar", "systemctl reboot" },
		{ "Desligar", "systemctl poweroff" },
	}

	local show_app_launcher
	local show_power_menu

	local main_menu = awful.menu({
		items = {
			{ "Apps", function() show_app_launcher() end },
			{ "Terminal", terminal },
			{ "Arquivos", "thunar" },
			{ "Wallpaper", "iris-wall --pick" },
			{ "Atalhos", function() hotkeys_popup.show_help(nil, awful.screen.focused()) end },
			{ "Sessão", session_items },
		},
	})

	-- =========================================================================
	-- 2. Centered App Launcher (menubar.menu_gen + awful.popup + awful.prompt)
	-- =========================================================================
	local all_apps = {}
	local apps_loaded = false

	local function load_apps(cb)
		menubar.menu_gen.generate(function(entries)
			local seen = {}
			local list = {}
			for _, e in ipairs(entries or {}) do
				if e.name and e.cmdline and not seen[e.name .. "\0" .. e.cmdline] then
					seen[e.name .. "\0" .. e.cmdline] = true
					list[#list + 1] = {
						name = e.name,
						cmdline = e.cmdline,
						icon = e.icon,
					}
				end
			end
			table.sort(list, function(a, b)
				return a.name:lower() < b.name:lower()
			end)
			all_apps = list
			apps_loaded = true
			if cb then
				cb()
			end
		end)
	end
	load_apps()

	local MAX_VISIBLE = 10 -- 2 cols x 5 rows
	local filtered_apps = {}
	local selected_idx = 1
	local last_query = nil
	local app_popup
	local app_prompt_tb = wibox.widget.textbox()
	local app_footer_tb = wibox.widget.textbox()
	local app_grid = wibox.widget({
		forced_num_cols = 2,
		homogeneous = true,
		expand = true,
		spacing = dpi(10),
		layout = wibox.layout.grid,
	})

	local function close_app_launcher()
		if app_popup then
			app_popup.visible = false
		end
		app_prompt_tb.text = ""
		-- awful-level stop: the raw C keygrabber.stop left awful.prompt's grabber on the stack
		awful.keygrabber.stop()
	end

	local function launch_selected_app(idx)
		local entry = filtered_apps[idx or selected_idx]
		close_app_launcher()
		if entry and entry.cmdline then
			awful.spawn(entry.cmdline)
		end
	end

	local app_cards = {}
	local function render_app_cards()
		local page_start = math.floor((selected_idx - 1) / MAX_VISIBLE) * MAX_VISIBLE + 1
		for slot = 1, MAX_VISIBLE do
			local card = app_cards[slot]
			local app_idx = page_start + slot - 1
			local entry = filtered_apps[app_idx]
			if entry then
				card.root.visible = true
				card.entry_idx = app_idx
				card.title.markup = string.format(
					'<span foreground="%s">%s%s%s</span>',
					(app_idx == selected_idx) and colors.accent or colors.fg,
					(app_idx == selected_idx) and "<b>" or "",
					pango_escape(entry.name),
					(app_idx == selected_idx) and "</b>" or ""
				)
				if entry.icon and entry.icon ~= "" then
					card.icon.image = entry.icon
					card.icon.visible = true
					card.fallback_icon.visible = false
				else
					card.icon.visible = false
					card.fallback_icon.visible = true
				end
				if app_idx == selected_idx then
					card.root.bg = card_hover_bg
					card.root.shape_border_color = colors.accent
					card.root.shape_border_width = dpi(2)
				else
					card.root.bg = card_bg
					card.root.shape_border_color = colors.alpha(colors.dim, "55")
					card.root.shape_border_width = dpi(1)
				end
			else
				card.root.visible = false
				card.entry_idx = nil
			end
		end

		local total = #filtered_apps
		if total == 0 then
			app_footer_tb.markup = string.format(
				'<span foreground="%s">Nenhum aplicativo encontrado · Esc para fechar</span>',
				colors.dim
			)
		else
			local page = math.floor((selected_idx - 1) / MAX_VISIBLE) + 1
			local pages = math.max(1, math.ceil(total / MAX_VISIBLE))
			app_footer_tb.markup = string.format(
				'<span foreground="%s">%d/%d apps (pág. %d/%d) · ↑↓←→/Tab navegar · Enter abrir · Esc fechar</span>',
				colors.dim,
				selected_idx,
				total,
				page,
				pages
			)
		end
	end

	for slot = 1, MAX_VISIBLE do
		local icon_w = wibox.widget({
			forced_width = dpi(34),
			forced_height = dpi(34),
			resize = true,
			widget = wibox.widget.imagebox,
		})
		local fallback_w = wibox.widget({
			markup = string.format('<span foreground="%s" font="JetBrainsMono Nerd Font Propo 18">󰣆</span>', colors.accent),
			align = "center",
			valign = "center",
			forced_width = dpi(34),
			forced_height = dpi(34),
			visible = false,
			widget = wibox.widget.textbox,
		})
		local title_w = wibox.widget({
			ellipsize = "end",
			forced_height = dpi(26),
			valign = "center",
			widget = wibox.widget.textbox,
		})
		local card_root = wibox.widget({
			{
				{
					{
						icon_w,
						fallback_w,
						layout = wibox.layout.stack,
					},
					title_w,
					spacing = dpi(12),
					layout = wibox.layout.fixed.horizontal,
				},
				left = dpi(14),
				right = dpi(14),
				top = dpi(10),
				bottom = dpi(10),
				widget = wibox.container.margin,
			},
			forced_width = dpi(312),
			forced_height = dpi(56),
			bg = card_bg,
			shape = function(cr, w, h)
				gears.shape.rounded_rect(cr, w, h, dpi(10))
			end,
			shape_border_width = dpi(1),
			shape_border_color = colors.alpha(colors.dim, "55"),
			widget = wibox.container.background,
		})

		local card_obj = {
			root = card_root,
			icon = icon_w,
			fallback_icon = fallback_w,
			title = title_w,
			entry_idx = nil,
		}
		card_root:connect_signal("mouse::enter", function()
			if card_obj.entry_idx and card_obj.entry_idx ~= selected_idx then
				selected_idx = card_obj.entry_idx
				render_app_cards()
			end
		end)
		card_root:buttons(gears.table.join(
			awful.button({}, 1, function()
				if card_obj.entry_idx then
					launch_selected_app(card_obj.entry_idx)
				end
			end)
		))
		app_cards[slot] = card_obj
		app_grid:add(card_root)
	end

	app_popup = awful.popup({
		widget = wibox.widget({
			{
				{
					{
						{
							markup = string.format('<span foreground="%s" font="JetBrainsMono Nerd Font Propo 14">󰍉</span>', colors.accent),
							widget = wibox.widget.textbox,
						},
						app_prompt_tb,
						spacing = dpi(10),
						layout = wibox.layout.fixed.horizontal,
					},
					left = dpi(14),
					right = dpi(14),
					top = dpi(10),
					bottom = dpi(10),
					widget = wibox.container.margin,
				},
				bg = colors.surface,
				shape = function(cr, w, h)
					gears.shape.rounded_rect(cr, w, h, dpi(10))
				end,
				shape_border_width = dpi(1),
				shape_border_color = colors.alpha(colors.accent, "88"),
				widget = wibox.container.background,
			},
			app_grid,
			{
				app_footer_tb,
				align = "center",
				widget = wibox.container.place,
			},
			spacing = dpi(14),
			forced_width = dpi(640),
			layout = wibox.layout.fixed.vertical,
		}),
		bg = modal_bg,
		fg = colors.fg,
		border_color = colors.accent,
		border_width = dpi(2),
		placement = awful.placement.centered,
		ontop = true,
		visible = false,
		shape = function(cr, w, h)
			gears.shape.rounded_rect(cr, w, h, dpi(14))
		end,
	})
	-- Outer padding around popup content
	local inner_widget = app_popup.widget
	app_popup.widget = wibox.widget({
		inner_widget,
		margins = dpi(18),
		widget = wibox.container.margin,
	})

	local function filter_apps(query)
		local q = (query or ""):lower()
		filtered_apps = {}
		for _, app in ipairs(all_apps) do
			if q == "" or app.name:lower():find(q, 1, true) or app.cmdline:lower():find(q, 1, true) then
				filtered_apps[#filtered_apps + 1] = app
			end
		end
		if q ~= last_query then
			selected_idx = 1
			last_query = q
		elseif selected_idx > #filtered_apps then
			selected_idx = math.max(1, #filtered_apps)
		end
		render_app_cards()
	end

	local function move_app_selection(delta)
		if #filtered_apps == 0 then
			return
		end
		selected_idx = ((selected_idx - 1 + delta) % #filtered_apps) + 1
		render_app_cards()
	end

	show_app_launcher = function()
		if app_popup.visible then
			close_app_launcher()
			return
		end
		local function open_modal()
			local s = awful.screen.focused()
			app_popup.screen = s
			last_query = nil
			selected_idx = 1
			filter_apps("")
			app_popup.visible = true

			awful.prompt.run({
				prompt = "",
				textbox = app_prompt_tb,
				bg_cursor = colors.accent,
				fg_cursor = colors.bg,
				changed_callback = function(cmd)
					filter_apps(cmd)
				end,
				keypressed_callback = function(mod, key)
					if key == "Down" then
						move_app_selection(2)
						return true
					elseif key == "Up" then
						move_app_selection(-2)
						return true
					elseif key == "Right" or key == "Tab" then
						move_app_selection(1)
						return true
					elseif key == "Left" or key == "ISO_Left_Tab" then
						move_app_selection(-1)
						return true
					elseif key == "Next" then
						move_app_selection(MAX_VISIBLE)
						return true
					elseif key == "Prior" then
						move_app_selection(-MAX_VISIBLE)
						return true
					elseif mod.Control and (key == "n" or key == "j") then
						move_app_selection(1)
						return true
					elseif mod.Control and (key == "p" or key == "k") then
						move_app_selection(-1)
						return true
					end
				end,
				exe_callback = function()
					launch_selected_app(selected_idx)
				end,
				done_callback = function()
					app_popup.visible = false
					app_prompt_tb.text = ""
				end,
			})
		end

		if not apps_loaded then
			load_apps(open_modal)
		else
			open_modal()
		end
	end

	-- =========================================================================
	-- 3. Centered Power / Session Menu (3x2 grid of large cards)
	-- =========================================================================
	local power_actions = {
		{ label = "Bloquear", key = "x", icon = "󰌾", cmd = "xfce4-screensaver-command --lock" },
		{ label = "Suspender", key = "s", icon = "󰤄", cmd = "systemctl suspend" },
		{ label = "Recarregar", key = "r", icon = "󰜉", fn = function() awesome.restart() end },
		{ label = "Sair", key = "e", icon = "󰍃", fn = function() awesome.quit() end },
		{ label = "Reiniciar", key = "b", icon = "󰑓", cmd = "systemctl reboot", danger = true },
		{ label = "Desligar", key = "p", icon = "⏻", cmd = "systemctl poweroff", danger = true },
	}

	local power_idx = 1
	local power_cards = {}
	local power_popup
	local power_grabber

	local function close_power_menu()
		if power_popup then
			power_popup.visible = false
		end
		if power_grabber and power_grabber.grabber then -- 4.3: instances have no is_running
			power_grabber:stop()
		end
	end

	local function run_power_action(idx)
		local item = power_actions[idx or power_idx]
		close_power_menu()
		if not item then
			return
		end
		if item.fn then
			item.fn()
		elseif item.cmd then
			awful.spawn(item.cmd)
		end
	end

	local function render_power_cards()
		for i, card in ipairs(power_cards) do
			local item = power_actions[i]
			local active = (i == power_idx)
			local hl = item.danger and colors.red or colors.accent
			card.icon_tb.markup = string.format(
				'<span foreground="%s" font="JetBrainsMono Nerd Font Propo 26">%s</span>',
				active and hl or colors.fg,
				item.icon
			)
			card.label_tb.markup = string.format(
				'<span foreground="%s"><b>%s</b></span>',
				active and hl or colors.fg,
				item.label
			)
			card.key_tb.markup = string.format(
				'<span foreground="%s">[%s]</span>',
				active and hl or colors.dim,
				item.key:upper()
			)
			if active then
				card.root.bg = card_hover_bg
				card.root.shape_border_color = hl
				card.root.shape_border_width = dpi(2)
			else
				card.root.bg = card_bg
				card.root.shape_border_color = colors.alpha(colors.dim, "55")
				card.root.shape_border_width = dpi(1)
			end
		end
	end

	local power_grid = wibox.widget({
		forced_num_cols = 3,
		homogeneous = true,
		expand = true,
		spacing = dpi(12),
		layout = wibox.layout.grid,
	})

	for i, _ in ipairs(power_actions) do
		local icon_tb = wibox.widget({ align = "center", widget = wibox.widget.textbox })
		local label_tb = wibox.widget({ align = "center", widget = wibox.widget.textbox })
		local key_tb = wibox.widget({ align = "center", widget = wibox.widget.textbox })

		local card_root = wibox.widget({
			{
				{
					icon_tb,
					label_tb,
					key_tb,
					spacing = dpi(6),
					layout = wibox.layout.fixed.vertical,
				},
				valign = "center",
				halign = "center",
				widget = wibox.container.place,
			},
			forced_width = dpi(142),
			forced_height = dpi(116),
			bg = card_bg,
			shape = function(cr, w, h)
				gears.shape.rounded_rect(cr, w, h, dpi(12))
			end,
			shape_border_width = dpi(1),
			shape_border_color = colors.alpha(colors.dim, "55"),
			widget = wibox.container.background,
		})

		card_root:connect_signal("mouse::enter", function()
			power_idx = i
			render_power_cards()
		end)
		card_root:buttons(gears.table.join(
			awful.button({}, 1, function()
				run_power_action(i)
			end)
		))
		power_cards[i] = {
			root = card_root,
			icon_tb = icon_tb,
			label_tb = label_tb,
			key_tb = key_tb,
		}
		power_grid:add(card_root)
	end

	power_popup = awful.popup({
		widget = wibox.widget({
			{
				{
					markup = string.format('<span foreground="%s"><b>Sessão &amp; Energia</b></span>', colors.accent),
					align = "center",
					widget = wibox.widget.textbox,
				},
				power_grid,
				{
					markup = string.format(
						'<span foreground="%s">Setas/hjkl navegar · Enter confirmar · Tecla direta (x s r e b p) · Esc fechar</span>',
						colors.dim
					),
					align = "center",
					widget = wibox.widget.textbox,
				},
				spacing = dpi(14),
				layout = wibox.layout.fixed.vertical,
			},
			margins = dpi(20),
			widget = wibox.container.margin,
		}),
		bg = modal_bg,
		fg = colors.fg,
		border_color = colors.accent,
		border_width = dpi(2),
		placement = awful.placement.centered,
		ontop = true,
		visible = false,
		shape = function(cr, w, h)
			gears.shape.rounded_rect(cr, w, h, dpi(14))
		end,
	})

	local function move_power_idx(delta)
		power_idx = ((power_idx - 1 + delta) % #power_actions) + 1
		render_power_cards()
	end

	power_grabber = awful.keygrabber({
		stop_key = {},
		keybindings = {
			{ {}, "x", function() run_power_action(1) end },
			{ {}, "s", function() run_power_action(2) end },
			{ {}, "l", function() move_power_idx(1) end },
			{ {}, "r", function() run_power_action(3) end },
			{ {}, "e", function() run_power_action(4) end },
			{ {}, "b", function() run_power_action(5) end },
			{ {}, "p", function() run_power_action(6) end },
			{ {}, "Right", function() move_power_idx(1) end },
			{ {}, "Tab", function() move_power_idx(1) end },
			{ {}, "Left", function() move_power_idx(-1) end },
			{ {}, "ISO_Left_Tab", function() move_power_idx(-1) end },
			{ { "Shift" }, "ISO_Left_Tab", function() move_power_idx(-1) end },
			{ {}, "KP_Enter", function() run_power_action(power_idx) end },
			{ {}, "Down", function() move_power_idx(3) end },
			{ {}, "j", function() move_power_idx(3) end },
			{ {}, "Up", function() move_power_idx(-3) end },
			{ {}, "k", function() move_power_idx(-3) end },
			{ {}, "h", function() move_power_idx(-1) end },
			{ {}, "Return", function() run_power_action(power_idx) end },
			{ {}, "Escape", function() close_power_menu() end },
		},
	})

	show_power_menu = function()
		if power_popup.visible then
			close_power_menu()
			return
		end
		power_idx = 1
		render_power_cards()
		power_popup.screen = awful.screen.focused()
		power_popup.visible = true
		power_grabber:start()
	end

	-- =========================================================================
	-- 4. Upgraded Centered Layout Switcher (larger modern cards)
	-- =========================================================================
	local ll = awful.widget.layoutlist({
		base_layout = wibox.widget({
			spacing = dpi(12),
			forced_num_cols = 3,
			layout = wibox.layout.grid,
		}),
		widget_template = {
			{
				{
					{
						{
							id = "icon_role",
							forced_height = dpi(40),
							forced_width = dpi(40),
							widget = wibox.widget.imagebox,
						},
						halign = "center",
						widget = wibox.container.place,
					},
					{
						id = "text_role",
						align = "center",
						widget = wibox.widget.textbox,
					},
					spacing = dpi(8),
					layout = wibox.layout.fixed.vertical,
				},
				valign = "center",
				halign = "center",
				widget = wibox.container.place,
			},
			id = "background_role",
			forced_width = dpi(120),
			forced_height = dpi(98),
			shape = function(cr, w, h)
				gears.shape.rounded_rect(cr, w, h, dpi(12))
			end,
			widget = wibox.container.background,
		},
	})

	local layout_popup = awful.popup({
		widget = wibox.widget({
			{
				{
					markup = string.format('<span foreground="%s"><b>Selecionar Layout</b></span>', colors.accent),
					align = "center",
					widget = wibox.widget.textbox,
				},
				ll,
				{
					markup = string.format('<span foreground="%s">hjkl / Tab · Enter confirmar · Esc cancelar</span>', colors.dim),
					align = "center",
					widget = wibox.widget.textbox,
				},
				spacing = dpi(12),
				layout = wibox.layout.fixed.vertical,
			},
			margins = dpi(18),
			widget = wibox.container.margin,
		}),
		bg = modal_bg,
		fg = colors.fg,
		border_color = colors.accent,
		border_width = dpi(2),
		placement = awful.placement.centered,
		ontop = true,
		visible = false,
		shape = function(cr, w, h)
			gears.shape.rounded_rect(cr, w, h, dpi(14))
		end,
	})

	local initial_layout = nil
	local layout_grabber = nil

	local function close_layout_switcher(restore)
		local t = awful.screen.focused().selected_tag
		if restore and initial_layout and t then -- layout.set errors with no selected tag
			awful.layout.set(initial_layout, t)
		end
		initial_layout = nil
		layout_popup.visible = false
		if layout_grabber and layout_grabber.grabber then -- 4.3: instances have no is_running
			layout_grabber:stop()
		end
	end

	local function cycle_layout(delta)
		-- gears.table.iterate_value does not exist in 4.3
		awful.layout.inc(delta, awful.screen.focused())
	end

	layout_grabber = awful.keygrabber({
		stop_key = {},
		keybindings = {
			{ {}, "j", function() cycle_layout(1) end },
			{ {}, "l", function() cycle_layout(1) end },
			{ {}, "Right", function() cycle_layout(1) end },
			{ {}, "Down", function() cycle_layout(1) end },
			{ {}, "Tab", function() cycle_layout(1) end },
			{ {}, "space", function() cycle_layout(1) end },
			{ {}, "k", function() cycle_layout(-1) end },
			{ {}, "h", function() cycle_layout(-1) end },
			{ {}, "Left", function() cycle_layout(-1) end },
			{ {}, "Up", function() cycle_layout(-1) end },
			{ {}, "ISO_Left_Tab", function() cycle_layout(-1) end },
			{ { "Shift" }, "ISO_Left_Tab", function() cycle_layout(-1) end },
			{ {}, "KP_Enter", function() close_layout_switcher(false) end },
			{ {}, "Return", function() close_layout_switcher(false) end },
			{ {}, "Escape", function() close_layout_switcher(true) end },
		},
	})

	ll:connect_signal("button::press", function()
		gears.timer.delayed_call(function()
			close_layout_switcher(false)
		end)
	end)

	local function show_layout_switcher()
		local s = awful.screen.focused()
		if not s then
			return
		end
		if layout_popup.visible then
			close_layout_switcher(false)
			return
		end
		initial_layout = awful.layout.get(s)
		layout_popup.screen = s
		layout_popup.visible = true
		layout_grabber:start()
	end

	-- =========================================================================
	-- 5. Centered Run & Lua Prompts (so prompts aren't squeezed in sidebar)
	-- =========================================================================
	local prompt_icon_tb = wibox.widget.textbox()
	local prompt_input_tb = wibox.widget.textbox()
	local prompt_popup = awful.popup({
		widget = wibox.widget({
			{
				{
					prompt_icon_tb,
					prompt_input_tb,
					spacing = dpi(12),
					layout = wibox.layout.fixed.horizontal,
				},
				left = dpi(18),
				right = dpi(18),
				top = dpi(14),
				bottom = dpi(14),
				widget = wibox.container.margin,
			},
			forced_width = dpi(520),
			layout = wibox.layout.fixed.vertical,
		}),
		bg = modal_bg,
		fg = colors.fg,
		border_color = colors.accent,
		border_width = dpi(2),
		placement = awful.placement.centered,
		ontop = true,
		visible = false,
		shape = function(cr, w, h)
			gears.shape.rounded_rect(cr, w, h, dpi(12))
		end,
	})

	local function show_run_prompt()
		prompt_icon_tb.markup = string.format('<span foreground="%s" font="JetBrainsMono Nerd Font Propo 16">󰆍</span>', colors.accent)
		prompt_popup.screen = awful.screen.focused()
		prompt_popup.visible = true
		awful.prompt.run({
			prompt = "Executar: ",
			textbox = prompt_input_tb,
			completion_callback = awful.completion.shell,
			history_path = awful.util.get_cache_dir() .. "/history",
			bg_cursor = colors.accent,
			fg_cursor = colors.bg,
			exe_callback = function(cmd)
				if cmd and cmd ~= "" then
					awful.spawn(cmd)
				end
			end,
			done_callback = function()
				prompt_popup.visible = false
				prompt_input_tb.text = ""
			end,
		})
	end

	local function show_lua_prompt()
		prompt_icon_tb.markup = string.format('<span foreground="%s" font="JetBrainsMono Nerd Font Propo 16">󰢱</span>', colors.yellow)
		prompt_popup.screen = awful.screen.focused()
		prompt_popup.visible = true
		awful.prompt.run({
			prompt = "Lua: ",
			textbox = prompt_input_tb,
			history_path = awful.util.get_cache_dir() .. "/history_eval",
			bg_cursor = colors.yellow,
			fg_cursor = colors.bg,
			exe_callback = awful.util.eval,
			done_callback = function()
				prompt_popup.visible = false
				prompt_input_tb.text = ""
			end,
		})
	end

	return {
		main_menu = main_menu,
		show_app_launcher = show_app_launcher,
		show_power_menu = show_power_menu,
		show_layout_switcher = show_layout_switcher,
		show_run_prompt = show_run_prompt,
		show_lua_prompt = show_lua_prompt,
	}
end

return M
