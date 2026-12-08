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

	local modal_bg = colors.bg
	local card_bg = colors.surface
	local card_hover_bg = colors.surface_raised
	local line_border = colors.border_subtle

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
	-- 2. Versatile Centered Launcher (Apps, @Windows, =Calc, !Shell, ?Web)
	-- =========================================================================
	local all_apps = {}
	local apps_loaded = false
	local usage_counts = {}
	local usage_file = (os.getenv("XDG_CACHE_HOME") or (os.getenv("HOME") .. "/.cache")) .. "/awesome-launcher-usage"

	local function load_usage()
		local f = io.open(usage_file, "r")
		if not f then
			return
		end
		for line in f:lines() do
			local count, key = line:match("^(%d+)\t(.+)$")
			if count and key then
				usage_counts[key] = tonumber(count) or 0
			end
		end
		f:close()
	end

	local function save_usage()
		local f = io.open(usage_file, "w")
		if not f then
			return
		end
		for key, count in pairs(usage_counts) do
			f:write(string.format("%d\t%s\n", count, key))
		end
		f:close()
	end

	local function record_usage(key)
		if not key or key == "" then
			return
		end
		usage_counts[key] = (usage_counts[key] or 0) + 1
		save_usage()
	end

	load_usage()

	local function load_apps(cb)
		menubar.menu_gen.generate(function(entries)
			local seen = {}
			local list = {}
			for _, e in ipairs(entries or {}) do
				if e.name and e.cmdline and not seen[e.name .. "\0" .. e.cmdline] then
					seen[e.name .. "\0" .. e.cmdline] = true
					local bin = e.cmdline:match("^%s*([^%s]+)") or e.cmdline
					bin = bin:match("([^/]+)$") or bin
					list[#list + 1] = {
						kind = "app",
						name = e.name,
						subtitle = bin,
						cmdline = e.cmdline,
						icon = e.icon,
						search_name = e.name:lower(),
						search_cmd = e.cmdline:lower(),
					}
				end
			end
			table.sort(list, function(a, b)
				return a.search_name < b.search_name
			end)
			all_apps = list
			apps_loaded = true
			if cb then
				cb()
			end
		end)
	end
	load_apps()

	local function url_encode(str)
		return (str:gsub("([^%w%-_%.~])", function(c)
			return string.format("%%%02X", string.byte(c))
		end))
	end

	local calc_env = {
		abs = math.abs,
		acos = math.acos,
		asin = math.asin,
		atan = math.atan,
		ceil = math.ceil,
		cos = math.cos,
		deg = math.deg,
		exp = math.exp,
		floor = math.floor,
		log = math.log,
		max = math.max,
		min = math.min,
		pi = math.pi,
		pow = function(a, b) return a ^ b end,
		rad = math.rad,
		round = function(x) return math.floor(x + 0.5) end,
		sin = math.sin,
		sqrt = math.sqrt,
		tan = math.tan,
	}

	local function eval_calc(expr)
		local clean = expr:gsub("^%s+", ""):gsub("%s+$", "")
		if clean == "" then
			return nil
		end
		local fn, err = load("return (" .. clean .. ")", "calc", "t", calc_env)
		if not fn then
			return nil, err
		end
		local ok, res = pcall(fn)
		if not ok or type(res) ~= "number" or res ~= res or res == math.huge or res == -math.huge then
			return nil
		end
		if res == math.floor(res) then
			return string.format("%.0f", res)
		end
		return string.format("%.6g", res)
	end

	local MAX_VISIBLE = 7 -- single column
	local filtered_items = {}
	local selected_idx = 1
	local last_query = nil
	local current_mode = "all"
	local prev_page_btn, next_page_btn
	local app_popup
	local app_prompt_tb = wibox.widget.textbox()
	local app_footer_tb = wibox.widget.textbox()
	local start_launcher_prompt
	local filter_items
	local move_app_selection
	local switching_mode = false
	local app_grid = wibox.widget({
		spacing = dpi(10),
		layout = wibox.layout.fixed.vertical,
	})

	local function close_app_launcher()
		if app_popup then
			app_popup.visible = false
		end
		app_prompt_tb.text = ""
		-- awful-level stop: the raw C keygrabber.stop left awful.prompt's grabber on the stack
		awful.keygrabber.stop()
	end

	local function launch_selected_item(idx)
		local entry = filtered_items[idx or selected_idx]
		close_app_launcher()
		if not entry then
			return
		end
		if entry.kind == "app" and entry.cmdline then
			record_usage(entry.name)
			awful.spawn(entry.cmdline)
		elseif entry.kind == "window" and entry.client and entry.client.valid then
			local c = entry.client
			local t = c.first_tag
			if t then
				t:view_only()
			end
			c.minimized = false
			client.focus = c
			c:raise()
		elseif entry.kind == "calc" and entry.value then
			local escaped = entry.value:gsub("'", "'\\''")
			awful.spawn.with_shell(
				string.format("printf '%%s' '%s' | (xclip -selection clipboard 2>/dev/null || xsel -ib 2>/dev/null)", escaped)
			)
		elseif entry.kind == "file" and entry.path then
			awful.spawn({ "xdg-open", entry.path })
		elseif entry.kind == "web" and entry.url then
			awful.spawn({ "xdg-open", entry.url })
		end
	end

	local mode_defs = {
		{ id = "all", prefix = "", label = "Tudo" },
		{ id = "apps", prefix = "!sys apps ", label = "󰣆 Apps" },
		{ id = "windows", prefix = "!sys janelas ", label = "󰖯 Janelas" },
		{ id = "files", prefix = "!sys arquivos ", label = "󰈔 Arquivos" },
		{ id = "calc", prefix = "=", label = "󰃬 Calc" },
		{ id = "bang", prefix = "!", label = "󰖟 Bangs" },
	}
	local mode_pills = {}
	local mode_pills_row = wibox.widget({
		spacing = dpi(8),
		layout = wibox.layout.fixed.horizontal,
	})

	local function make_icon_btn(glyph, tooltip_fn, on_click)
		local tb = wibox.widget({
			markup = string.format('<span foreground="%s" font="JetBrainsMono Nerd Font Propo 12">%s</span>', colors.fg, glyph),
			align = "center",
			valign = "center",
			widget = wibox.widget.textbox,
		})
		local btn = wibox.widget({
			{
				tb,
				left = dpi(8),
				right = dpi(8),
				top = dpi(4),
				bottom = dpi(4),
				widget = wibox.container.margin,
			},
			bg = colors.alpha(colors.bg, "66"),
			shape = function(cr, w, h)
				gears.shape.rounded_rect(cr, w, h, dpi(6))
			end,
			widget = wibox.container.background,
		})
		btn:connect_signal("mouse::enter", function()
			btn.bg = colors.alpha(colors.accent, "33")
			tb.markup = string.format('<span foreground="%s" font="JetBrainsMono Nerd Font Propo 12">%s</span>', colors.accent, glyph)
		end)
		btn:connect_signal("mouse::leave", function()
			btn.bg = colors.alpha(colors.bg, "66")
			tb.markup = string.format('<span foreground="%s" font="JetBrainsMono Nerd Font Propo 12">%s</span>', colors.fg, glyph)
		end)
		btn:buttons(gears.table.join(awful.button({}, 1, on_click)))
		return btn
	end

	local function make_page_btn(label, on_click)
		local tb = wibox.widget({
			markup = string.format('<span foreground="%s" size="small">%s</span>', colors.fg, pango_escape(label)),
			align = "center",
			valign = "center",
			widget = wibox.widget.textbox,
		})
		local btn = wibox.widget({
			{
				tb,
				left = dpi(10),
				right = dpi(10),
				top = dpi(4),
				bottom = dpi(4),
				widget = wibox.container.margin,
			},
			bg = card_bg,
			shape = function(cr, w, h)
				gears.shape.rounded_rect(cr, w, h, dpi(6))
			end,
			shape_border_width = dpi(1),
			shape_border_color = line_border,
			widget = wibox.container.background,
		})
		btn:connect_signal("mouse::enter", function()
			btn.bg = card_hover_bg
			btn.shape_border_color = colors.accent
		end)
		btn:connect_signal("mouse::leave", function()
			btn.bg = card_bg
			btn.shape_border_color = line_border
		end)
		btn:buttons(gears.table.join(awful.button({}, 1, on_click)))
		return btn
	end

	for _, m in ipairs(mode_defs) do
		local tb = wibox.widget({
			markup = string.format('<span foreground="%s" size="small">%s</span>', colors.fg, pango_escape(m.label)),
			align = "center",
			valign = "center",
			widget = wibox.widget.textbox,
		})
		local pill = wibox.widget({
			{
				tb,
				left = dpi(12),
				right = dpi(12),
				top = dpi(5),
				bottom = dpi(5),
				widget = wibox.container.margin,
			},
			bg = card_bg,
			shape = function(cr, w, h)
				gears.shape.rounded_rect(cr, w, h, dpi(7))
			end,
			shape_border_width = dpi(1),
			shape_border_color = line_border,
			widget = wibox.container.background,
		})
		pill:connect_signal("mouse::enter", function()
			if current_mode ~= m.id then
				pill.bg = card_hover_bg
				pill.shape_border_color = colors.dim
			end
		end)
		pill:connect_signal("mouse::leave", function()
			if current_mode ~= m.id then
				pill.bg = card_bg
				pill.shape_border_color = line_border
			end
		end)
		pill:buttons(gears.table.join(awful.button({}, 1, function()
			if start_launcher_prompt then
				switching_mode = true
				awful.keygrabber.stop()
				start_launcher_prompt(m.prefix)
			end
		end)))
		mode_pills[m.id] = { root = pill, tb = tb, def = m }
		mode_pills_row:add(pill)
	end

	local function render_mode_bar()
		for _, m in ipairs(mode_defs) do
			local p = mode_pills[m.id]
			if m.id == current_mode then
				p.root.bg = colors.surface_raised
				p.root.shape_border_color = colors.accent
				p.tb.markup = string.format('<span foreground="%s" size="small"><b>%s</b></span>', colors.accent, pango_escape(m.label))
			else
				p.root.bg = card_bg
				p.root.shape_border_color = line_border
				p.tb.markup = string.format('<span foreground="%s" size="small">%s</span>', colors.fg, pango_escape(m.label))
			end
		end
	end

	local app_cards = {}
	local function render_app_cards()
		render_mode_bar()
		app_grid:reset()
		local page_start = math.floor((selected_idx - 1) / MAX_VISIBLE) * MAX_VISIBLE + 1
		for slot = 1, MAX_VISIBLE do
			local card = app_cards[slot]
			local item_idx = page_start + slot - 1
			local entry = filtered_items[item_idx]
			if entry then
				app_grid:add(card.root)
				card.root.visible = true
				card.entry_idx = item_idx
				card.title.markup = string.format(
					'<span foreground="%s">%s%s%s</span>',
					(item_idx == selected_idx) and colors.accent or colors.fg,
					(item_idx == selected_idx) and "<b>" or "",
					pango_escape(entry.name),
					(item_idx == selected_idx) and "</b>" or ""
				)
				if entry.subtitle and entry.subtitle ~= "" then
					card.subtitle.markup = string.format(
						'<span foreground="%s" size="small">%s</span>',
						colors.fg,
						pango_escape(entry.subtitle)
					)
					card.subtitle.visible = true
				else
					card.subtitle.visible = false
				end
				if entry.icon and entry.icon ~= "" then
					card.icon.image = entry.icon
					card.icon.visible = true
					card.fallback_icon.visible = false
				else
					card.icon.visible = false
					card.fallback_icon.markup = string.format(
						'<span foreground="%s" font="JetBrainsMono Nerd Font Propo 18">%s</span>',
						colors.accent,
						entry.glyph or "󰣆"
					)
					card.fallback_icon.visible = true
				end
				if item_idx == selected_idx then
					card.root.bg = card_hover_bg
					card.root.shape_border_color = colors.accent
					card.root.shape_border_width = dpi(1)
					card.icon_bg.bg = colors.surface_recessed
				else
					card.root.bg = card_bg
					card.root.shape_border_color = line_border
					card.root.shape_border_width = dpi(1)
					card.icon_bg.bg = colors.surface_recessed
				end
			else
				card.root.visible = false
				card.entry_idx = nil
			end
		end

		local total = #filtered_items
		prev_page_btn.visible = total > MAX_VISIBLE
		next_page_btn.visible = total > MAX_VISIBLE
		if total == 0 then
			app_footer_tb.markup = string.format(
				'<span foreground="%s" size="small">Nenhum resultado · Esc fechar</span>',
				colors.fg
			)
		else
			local page = math.floor((selected_idx - 1) / MAX_VISIBLE) + 1
			local pages = math.max(1, math.ceil(total / MAX_VISIBLE))
			app_footer_tb.markup = string.format(
				'<span foreground="%s" size="small">%d/%d · pág. %d/%d · clique ou Enter</span>',
				colors.fg,
				selected_idx,
				total,
				page,
				pages
			)
		end
	end

	for slot = 1, MAX_VISIBLE do
		local icon_w = wibox.widget({
			forced_width = dpi(30),
			forced_height = dpi(30),
			resize = true,
			widget = wibox.widget.imagebox,
		})
		local fallback_w = wibox.widget({
			markup = string.format('<span foreground="%s" font="JetBrainsMono Nerd Font Propo 18">󰣆</span>', colors.accent),
			align = "center",
			valign = "center",
			forced_width = dpi(30),
			forced_height = dpi(30),
			visible = false,
			widget = wibox.widget.textbox,
		})
		local icon_bg = wibox.widget({
			{
				{
					icon_w,
					fallback_w,
					layout = wibox.layout.stack,
				},
				margins = dpi(6),
				widget = wibox.container.margin,
			},
			bg = colors.alpha(colors.bg, "99"),
			shape = function(cr, w, h)
				gears.shape.rounded_rect(cr, w, h, dpi(8))
			end,
			widget = wibox.container.background,
		})
		local title_w = wibox.widget({
			ellipsize = "end",
			valign = "center",
			widget = wibox.widget.textbox,
		})
		local subtitle_w = wibox.widget({
			ellipsize = "end",
			valign = "center",
			widget = wibox.widget.textbox,
		})
		local card_root = wibox.widget({
			{
				{
					icon_bg,
					{
						title_w,
						subtitle_w,
						spacing = dpi(2),
						layout = wibox.layout.fixed.vertical,
					},
					spacing = dpi(12),
					layout = wibox.layout.fixed.horizontal,
				},
				left = dpi(12),
				right = dpi(14),
				top = dpi(8),
				bottom = dpi(8),
				widget = wibox.container.margin,
			},
			forced_width = dpi(610),
			forced_height = dpi(62),
			bg = card_bg,
			shape = function(cr, w, h)
				gears.shape.rounded_rect(cr, w, h, dpi(8))
			end,
			shape_border_width = dpi(1),
			shape_border_color = line_border,
			widget = wibox.container.background,
		})

		local card_obj = {
			root = card_root,
			icon = icon_w,
			icon_bg = icon_bg,
			fallback_icon = fallback_w,
			title = title_w,
			subtitle = subtitle_w,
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
					launch_selected_item(card_obj.entry_idx)
				end
			end)
		))
		app_cards[slot] = card_obj
	end

	local reload_btn = make_icon_btn("󰑐", nil, function()
		load_apps(function()
			if filter_items then
				filter_items(last_query or "")
			end
		end)
	end)
	local close_btn = make_icon_btn("󰅖", nil, function()
		close_app_launcher()
	end)
	prev_page_btn = make_page_btn("‹ Anterior", function()
		if move_app_selection then
			move_app_selection(-MAX_VISIBLE)
		end
	end)
	next_page_btn = make_page_btn("Próxima ›", function()
		if move_app_selection then
			move_app_selection(MAX_VISIBLE)
		end
	end)

	app_popup = awful.popup({
		widget = wibox.widget({
			{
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
						nil,
						{
							reload_btn,
							close_btn,
							spacing = dpi(6),
							layout = wibox.layout.fixed.horizontal,
						},
						layout = wibox.layout.align.horizontal,
					},
					left = dpi(14),
					right = dpi(10),
					top = dpi(8),
					bottom = dpi(8),
					widget = wibox.container.margin,
				},
				bg = colors.surface_recessed,
				shape = function(cr, w, h)
					gears.shape.rounded_rect(cr, w, h, dpi(8))
				end,
				shape_border_width = dpi(1),
				shape_border_color = line_border,
				widget = wibox.container.background,
			},
			{
				mode_pills_row,
				align = "center",
				widget = wibox.container.place,
			},
			app_grid,
			{
				prev_page_btn,
				{
					app_footer_tb,
					align = "center",
					widget = wibox.container.place,
				},
				next_page_btn,
				layout = wibox.layout.align.horizontal,
			},
			spacing = dpi(12),
			forced_width = dpi(640),
			layout = wibox.layout.fixed.vertical,
		}),
		bg = colors.bg,
		fg = colors.fg,
		border_color = line_border,
		border_width = dpi(1),
		placement = function(popup)
			awful.placement.top(popup, { honor_workarea = true, margins = { top = math.floor(popup.screen.workarea.height * 0.08) } })
		end,
		ontop = true,
		visible = false,
		shape = function(cr, w, h)
			gears.shape.rounded_rect(cr, w, h, dpi(10))
		end,
	})
	-- Outer padding around popup content
	local inner_widget = app_popup.widget
	app_popup.widget = wibox.widget({
		inner_widget,
		margins = dpi(18),
		widget = wibox.container.margin,
	})

	move_app_selection = function(delta)
		if #filtered_items == 0 then
			return
		end
		selected_idx = ((selected_idx - 1 + delta) % #filtered_items) + 1
		render_app_cards()
	end

	app_popup:buttons(gears.table.join(
		awful.button({}, 3, function() close_app_launcher() end),
		awful.button({}, 4, function() move_app_selection(-MAX_VISIBLE) end),
		awful.button({}, 5, function() move_app_selection(MAX_VISIBLE) end)
	))

	local function score_app(app, q)
		local usage_boost = (usage_counts[app.name] or 0) * 10
		if q == "" then
			return usage_boost
		end
		local pos = app.search_name:find(q, 1, true)
		if pos == 1 then
			return 1000 + usage_boost
		elseif pos then
			return 600 - pos + usage_boost
		end
		local cpos = app.search_cmd:find(q, 1, true)
		if cpos then
			return 300 - cpos + usage_boost
		end
		return nil
	end

	local search_serial = 0
	local search_script = gears.filesystem.get_configuration_dir() .. "lib/launcher_search.py"
	local function search_async(action, query, serial)
		awful.spawn.easy_async({ "python3", search_script, action, query }, function(stdout)
			if serial ~= search_serial or not app_popup.visible then return end
			local GLib = require("lgi").GLib
			for line in stdout:gmatch("[^\n]+") do
				local kind, title, detail, value = line:match("^([^\t]*)\t([^\t]*)\t([^\t]*)\t(.*)$")
				if kind then
					kind = GLib.uri_unescape_string(kind)
					title = GLib.uri_unescape_string(title)
					detail = GLib.uri_unescape_string(detail)
					value = GLib.uri_unescape_string(value)
					if kind and title and detail and value then
						filtered_items[#filtered_items + 1] = {
							kind = kind, name = title, subtitle = detail,
							url = kind == "web" and value or nil,
							path = kind == "file" and value or nil,
							glyph = kind == "file" and "󰈔" or "󰖟",
						}
					end
				end
			end
			render_app_cards()
		end)
	end

	filter_items = function(query)
		local raw = query or ""
		search_serial = search_serial + 1
		local serial = search_serial
		filtered_items = {}
		local q = raw:lower()
		local sys_mode, sys_query = q:match("^!sys%s+(%S+)%s*(.*)$")
		local bang_mode = raw:sub(1, 1) == "!" and not q:match("^!sys[%s]*$") and not sys_mode
		local modes = { janelas = "windows", arquivos = "files", apps = "apps" }
		current_mode = raw:sub(1, 1) == "=" and "calc" or modes[sys_mode] or (raw:sub(1, 1) == "!" and "bang" or "all")
		if raw:sub(1, 1) == "=" then
			local result = eval_calc(raw:sub(2))
			if result then filtered_items[1] = { kind = "calc", name = "= " .. result,
				subtitle = "Enter para copiar", value = result, glyph = "󰃬" } end
		elseif sys_mode == "pastas" then
			local GLib = require("lgi").GLib
			for _, folder in ipairs({{"Documentos", "DOCUMENTS"}, {"Downloads", "DOWNLOAD"}, {"Imagens", "PICTURES"}}) do
				local path = GLib.get_user_special_dir(GLib.UserDirectory["DIRECTORY_" .. folder[2]])
				if path and folder[1]:lower():find(sys_query, 1, true) then
					filtered_items[#filtered_items + 1] = { kind = "file", name = folder[1], subtitle = path, path = path, glyph = "󰉋" }
				end
			end
		elseif bang_mode then
			search_async("bang", raw, serial)
		elseif raw:sub(1, 1) == "!" and not sys_mode then
			filtered_items[1] = { kind = "hint", name = "!sys arquivos · !sys janelas · !sys apps · !sys pastas", subtitle = "Atalhos do sistema" }
		else
			local find_apps = not sys_mode or sys_mode == "apps"
			local find_windows = not sys_mode or sys_mode == "janelas"
			local find_files = not sys_mode or sys_mode == "arquivos"
			local needle = sys_mode and sys_query or q
			if find_windows then
				for _, c in ipairs(client.get()) do
					local name = c.name or c.class or "Janela"
					if c.valid and not c.skip_taskbar and (name:lower():find(needle, 1, true) or (c.class or ""):lower():find(needle, 1, true)) then
						filtered_items[#filtered_items + 1] = { kind = "window", name = name, subtitle = "Janela · Tag " .. ((c.first_tag and c.first_tag.name) or "?"), icon = c.icon, client = c }
					end
				end
			end
			if find_apps then
				local scored = {}
				for _, app in ipairs(all_apps) do
					local score = score_app(app, needle)
					if score then scored[#scored + 1] = { app = app, score = score } end
				end
				table.sort(scored, function(a, b)
					return a.score == b.score and a.app.search_name < b.app.search_name or a.score > b.score
				end)
				for i = 1, math.min(#scored, 8) do filtered_items[#filtered_items + 1] = scored[i].app end
			end
			if find_files and needle ~= "" then search_async("files", needle, serial) end
			if not sys_mode and raw ~= "" then
				filtered_items[#filtered_items + 1] = { kind = "web", name = "Pesquisar: " .. raw, subtitle = "DuckDuckGo", url = "https://duckduckgo.com/?q=" .. url_encode(raw), glyph = "󰖟" }
			end
		end
		if raw ~= last_query then selected_idx = 1; last_query = raw end
		render_app_cards()
	end

	start_launcher_prompt = function(initial_text)
		local text = initial_text or ""
		last_query = nil
		selected_idx = 1
		app_popup.visible = true
		filter_items(text)

		awful.prompt.run({
			prompt = "",
			text = text,
			textbox = app_prompt_tb,
			bg_cursor = colors.accent,
			fg_cursor = colors.bg,
			changed_callback = function(cmd)
				filter_items(cmd)
			end,
			keypressed_callback = function(mod, key)
				if key == "Down" then
					move_app_selection(1)
					return true
				elseif key == "Up" then
					move_app_selection(-1)
					return true
				elseif key == "Tab" then
					move_app_selection(1)
					return true
				elseif key == "ISO_Left_Tab" then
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
				elseif mod.Control and key == "r" then
					load_apps(function()
						filter_items(last_query or "")
					end)
					return true
				end
			end,
			exe_callback = function()
				launch_selected_item(selected_idx)
			end,
			done_callback = function()
				if switching_mode then
					switching_mode = false
					return
				end
				app_popup.visible = false
				app_prompt_tb.text = ""
			end,
		})
	end

	show_app_launcher = function()
		if app_popup.visible then
			close_app_launcher()
			return
		end
		local function open_modal()
			awful.spawn.easy_async({ "python3", search_script, "update" }, function() end)
			local s = awful.screen.focused()
			app_popup.screen = s
			start_launcher_prompt("")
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
				gears.shape.rounded_rect(cr, w, h, dpi(8))
			end,
			shape_border_width = dpi(1),
			shape_border_color = line_border,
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
		border_color = line_border,
		border_width = dpi(1),
		placement = awful.placement.centered,
		ontop = true,
		visible = false,
		shape = function(cr, w, h)
			gears.shape.rounded_rect(cr, w, h, dpi(10))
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
		border_color = line_border,
		border_width = dpi(1),
		placement = awful.placement.centered,
		ontop = true,
		visible = false,
		shape = function(cr, w, h)
			gears.shape.rounded_rect(cr, w, h, dpi(10))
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
		border_color = line_border,
		border_width = dpi(1),
		placement = awful.placement.centered,
		ontop = true,
		visible = false,
		shape = function(cr, w, h)
			gears.shape.rounded_rect(cr, w, h, dpi(10))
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
