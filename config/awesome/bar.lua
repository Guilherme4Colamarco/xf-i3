-- AwesomeWM 4.3: compact rxyhn-inspired sidebar using the local Iris palette.
local awful = require("awful")
local beautiful = require("beautiful")
local gears = require("gears")
local wibox = require("wibox")
local dpi = require("beautiful.xresources").apply_dpi

local M = {}

local runtime_dir = os.getenv("XDG_RUNTIME_DIR") or "/tmp"

local function trim(s)
	return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function make_hsep(colors)
	return wibox.widget({
		{
			forced_height = dpi(1),
			forced_width = dpi(30),
			bg = colors.alpha(colors.dim, "88"),
			widget = wibox.container.background,
		},
		halign = "center",
		top = dpi(4),
		bottom = dpi(4),
		widget = wibox.container.margin,
	})
end

local function make_pill_card(widget, colors, opts)
	opts = opts or {}
	local card = wibox.widget({
		{
			widget,
			halign = "center",
			valign = "center",
			widget = wibox.container.place,
		},
		forced_width = dpi(opts.width or 48),
		forced_height = opts.height and dpi(opts.height) or nil,
		bg = opts.bg or colors.alpha(colors.surface, "66"),
		shape = function(cr, w, h)
			gears.shape.rounded_rect(cr, w, h, dpi(opts.radius or 10))
		end,
		shape_border_width = dpi(1),
		shape_border_color = opts.border_color or colors.alpha(colors.dim, "33"),
		widget = wibox.container.background,
	})

	local hover_bg = opts.hover_bg or colors.surface
	local hover_border = opts.hover_border or colors.accent
	local normal_bg = card.bg
	local normal_border = card.shape_border_color

	card:connect_signal("mouse::enter", function()
		card.bg = hover_bg
		card.shape_border_color = hover_border
	end)
	card:connect_signal("mouse::leave", function()
		card.bg = normal_bg
		card.shape_border_color = normal_border
	end)

	return wibox.widget({
		card,
		halign = "center",
		widget = wibox.container.place,
	}), card
end

local function build_shared_widgets(colors, menus)
	local shared = {}

	-- 1. Media widget (icon only in sidebar, full artist/title in tooltip)
	local media_tb = wibox.widget({
		markup = string.format('<span foreground="%s" font="JetBrainsMono Nerd Font Propo 15">󰎈</span>', colors.accent),
		align = "center",
		widget = wibox.widget.textbox,
	})
	local media_wrap, media_card = make_pill_card(media_tb, colors, { height = 34 })
	media_wrap.visible = false
	local media_tooltip = awful.tooltip({
		objects = { media_card },
		delay_show = 0.15,
		text = "Mídia",
	})

	local media_cmd = "sh -c 'st=$(playerctl status 2>/dev/null) || exit 0; "
		.. "artist=$(playerctl metadata artist 2>/dev/null); "
		.. "title=$(playerctl metadata title 2>/dev/null); "
		.. "printf \"%s\\n%s\\n%s\\n\" \"$st\" \"$artist\" \"$title\"'"

	local function update_media_from_stdout(stdout)
		local lines = {}
		for line in (stdout .. "\n"):gmatch("([^\n]*)\n") do
			lines[#lines + 1] = line
		end
		local st = trim(lines[1] or "")
		local artist = trim(lines[2] or "")
		local title = trim(lines[3] or "")

		local icon
		if st == "Playing" then
			icon = "󰎈"
		elseif st == "Paused" then
			icon = "󰏤"
		else
			media_wrap.visible = false
			return
		end

		local text = ""
		if artist ~= "" and title ~= "" then
			text = artist .. " - " .. title
		elseif title ~= "" then
			text = title
		else
			media_wrap.visible = false
			return
		end

		media_tb.markup = string.format(
			'<span foreground="%s" font="JetBrainsMono Nerd Font Propo 15">%s</span>',
			colors.accent,
			icon
		)
		media_tooltip:set_text(string.format("%s (%s)", text, st == "Playing" and "Tocando" or "Pausado"))
		media_wrap.visible = true
	end

	awful.widget.watch(media_cmd, 2, function(_, stdout)
		update_media_from_stdout(stdout)
	end)

	local function refresh_media()
		awful.spawn.easy_async(media_cmd, function(stdout)
			update_media_from_stdout(stdout)
		end)
	end
	awesome.connect_signal("widget::media", refresh_media)

	media_card:buttons(gears.table.join(
		awful.button({}, 1, function()
			awful.spawn.easy_async("playerctl play-pause", refresh_media)
		end),
		awful.button({}, 4, function()
			awful.spawn.easy_async("playerctl next", refresh_media)
		end),
		awful.button({}, 5, function()
			awful.spawn.easy_async("playerctl previous", refresh_media)
		end)
	))
	shared.media = media_wrap

	-- 2. CPU widget (pure Lua reading /proc/stat)
	local cpu_tb = wibox.widget({
		markup = string.format('<span foreground="%s">󰻠\n--%%</span>', colors.fg),
		align = "center",
		widget = wibox.widget.textbox,
	})
	local prev_idle, prev_total = 0, 0
	local function update_cpu()
		local f = io.open("/proc/stat", "r")
		if not f then
			return
		end
		local line = f:read("*l")
		f:close()
		if not line then
			return
		end
		local user, nice, sys, idle, iowait, irq, softirq, steal =
			line:match("^cpu%s+(%d+)%s+(%d+)%s+(%d+)%s+(%d+)%s+(%d+)%s+(%d+)%s+(%d+)%s+(%d+)")
		if not user then
			return
		end
		local idle_all = tonumber(idle) + tonumber(iowait)
		local total = tonumber(user) + tonumber(nice) + tonumber(sys) + idle_all
			+ tonumber(irq) + tonumber(softirq) + tonumber(steal)
		local pct = 0
		local diff_total = total - prev_total
		local diff_idle = idle_all - prev_idle
		if prev_total > 0 and diff_total > 0 then
			pct = math.floor((100 * (diff_total - diff_idle)) / diff_total)
		end
		prev_idle = idle_all
		prev_total = total
		local col = (pct >= 80) and colors.red or colors.fg
		cpu_tb.markup = string.format(
			'<span foreground="%s" font="JetBrainsMono Nerd Font Propo 12">󰻠</span>\n<span foreground="%s" font="JetBrainsMono Nerd Font Propo 9">%d%%</span>',
			col,
			col,
			pct
		)
	end
	gears.timer({ timeout = 3, call_now = true, autostart = true, callback = update_cpu })
	local cpu_wrap, cpu_card = make_pill_card(cpu_tb, colors, { height = 40, bg = "transparent", border_color = "transparent" })
	awful.tooltip({ objects = { cpu_card }, delay_show = 0.2, text = "CPU (clique para abrir btop)" })
	cpu_card:buttons(gears.table.join(
		awful.button({}, 1, function() awful.spawn("kitty -e btop") end)
	))
	shared.cpu = cpu_wrap

	-- 3. RAM widget (pure Lua reading /proc/meminfo)
	local ram_tb = wibox.widget({
		markup = string.format('<span foreground="%s">󰍛\n--G</span>', colors.fg),
		align = "center",
		widget = wibox.widget.textbox,
	})
	local function update_ram()
		local f = io.open("/proc/meminfo", "r")
		if not f then
			return
		end
		local total_kb, avail_kb
		for line in f:lines() do
			local k, v = line:match("^([%w_]+):%s+(%d+)")
			if k == "MemTotal" then
				total_kb = tonumber(v)
			elseif k == "MemAvailable" then
				avail_kb = tonumber(v)
			end
			if total_kb and avail_kb then
				break
			end
		end
		f:close()
		if total_kb and avail_kb then
			local used_gb = (total_kb - avail_kb) / (1024 * 1024)
			ram_tb.markup = string.format(
				'<span foreground="%s" font="JetBrainsMono Nerd Font Propo 12">󰍛</span>\n<span foreground="%s" font="JetBrainsMono Nerd Font Propo 9">%.1fG</span>',
				colors.fg,
				colors.fg,
				used_gb
			)
		end
	end
	gears.timer({ timeout = 5, call_now = true, autostart = true, callback = update_ram })
	local ram_wrap, ram_card = make_pill_card(ram_tb, colors, { height = 40, bg = "transparent", border_color = "transparent" })
	awful.tooltip({ objects = { ram_card }, delay_show = 0.2, text = "RAM (clique para abrir btop)" })
	ram_card:buttons(gears.table.join(
		awful.button({}, 1, function() awful.spawn("kitty -e btop") end)
	))
	shared.ram = ram_wrap

	-- 4. Volume widget
	local vol_tb = wibox.widget({
		markup = string.format('<span foreground="%s">󰝟\n--</span>', colors.yellow),
		align = "center",
		widget = wibox.widget.textbox,
	})
	local vol_cmd = "wpctl get-volume @DEFAULT_AUDIO_SINK@"

	local function update_volume_from_stdout(stdout)
		local out = trim(stdout or "")
		if out == "" then
			vol_tb.markup = string.format('<span foreground="%s">󰝟\n--</span>', colors.yellow)
			return
		end
		if out:find("MUTED", 1, true) then
			vol_tb.markup = string.format(
				'<span foreground="%s" font="JetBrainsMono Nerd Font Propo 12">󰝟</span>\n<span foreground="%s" font="JetBrainsMono Nerd Font Propo 9">mudo</span>',
				colors.red,
				colors.red
			)
			return
		end
		local num = tonumber(out:match("Volume:%s*([%d%.]+)"))
		if not num then
			return
		end
		local pct = math.floor(num * 100 + 0.5)
		local icon = "󰕾"
		if pct == 0 then
			icon = "󰝟"
		elseif pct < 35 then
			icon = "󰕿"
		elseif pct < 70 then
			icon = "󰖀"
		end
		vol_tb.markup = string.format(
			'<span foreground="%s" font="JetBrainsMono Nerd Font Propo 12">%s</span>\n<span foreground="%s" font="JetBrainsMono Nerd Font Propo 9">%d%%</span>',
			colors.yellow,
			icon,
			colors.yellow,
			pct
		)
	end

	awful.widget.watch(vol_cmd, 2, function(_, stdout)
		update_volume_from_stdout(stdout)
	end)
	local function refresh_volume()
		awful.spawn.easy_async(vol_cmd, update_volume_from_stdout)
	end
	awesome.connect_signal("widget::volume", refresh_volume)

	local vol_wrap, vol_card = make_pill_card(vol_tb, colors, { height = 40, bg = "transparent", border_color = "transparent" })
	awful.tooltip({ objects = { vol_card }, delay_show = 0.2, text = "Volume (clique: pavucontrol · meio: mudo · scroll: ±5%)" })
	vol_card:buttons(gears.table.join(
		awful.button({}, 1, function() awful.spawn("pavucontrol") end),
		awful.button({}, 2, function() awful.spawn.easy_async("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle", refresh_volume) end),
		awful.button({}, 4, function() awful.spawn.easy_async("wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+", refresh_volume) end),
		awful.button({}, 5, function() awful.spawn.easy_async("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-", refresh_volume) end)
	))
	shared.volume = vol_wrap

	-- 5. Brightness widget
	local bright_tb = wibox.widget({
		markup = string.format('<span foreground="%s">󰃠\n--</span>', colors.yellow),
		align = "center",
		widget = wibox.widget.textbox,
	})
	local function set_brightness_text(val)
		local v = tonumber(val)
		if not v then
			bright_tb.markup = string.format('<span foreground="%s">󰃠\n?</span>', colors.yellow)
			return
		end
		local icon = "󰃠"
		if v <= 30 then
			icon = "󰃞"
		elseif v <= 70 then
			icon = "󰃟"
		end
		bright_tb.markup = string.format(
			'<span foreground="%s" font="JetBrainsMono Nerd Font Propo 12">%s</span>\n<span foreground="%s" font="JetBrainsMono Nerd Font Propo 9">%d%%</span>',
			colors.yellow,
			icon,
			colors.yellow,
			v
		)
	end

	local fetched_once = false
	local function update_brightness()
		local f = io.open(runtime_dir .. "/brilho/current", "r")
		if f then
			local content = trim(f:read("*a") or "")
			f:close()
			if content:match("^%d+$") then
				set_brightness_text(content)
				return
			end
		end
		if not fetched_once then
			fetched_once = true
			awful.spawn.easy_async("brilho get", function(stdout)
				set_brightness_text(trim(stdout or ""))
			end)
		end
	end
	gears.timer({ timeout = 2, call_now = true, autostart = true, callback = update_brightness })
	awesome.connect_signal("widget::brightness", update_brightness)

	local bright_wrap, bright_card = make_pill_card(bright_tb, colors, { height = 40, bg = "transparent", border_color = "transparent" })
	awful.tooltip({ objects = { bright_card }, delay_show = 0.2, text = "Brilho (clique: menu · scroll: ajustar)" })
	bright_card:buttons(gears.table.join(
		awful.button({}, 1, function() awful.spawn("brilho menu") end),
		awful.button({}, 4, function() awful.spawn.easy_async("brilho up", update_brightness) end),
		awful.button({}, 5, function() awful.spawn.easy_async("brilho down", update_brightness) end)
	))
	shared.brightness = bright_wrap

	-- 6. Caffeine widget
	local caf_tb = wibox.widget({
		markup = string.format('<span foreground="%s" font="JetBrainsMono Nerd Font Propo 13">󰾪</span>', colors.dim),
		align = "center",
		widget = wibox.widget.textbox,
	})
	local caf_wrap, caf_card = make_pill_card(caf_tb, colors, { height = 30, bg = "transparent", border_color = "transparent" })
	local caf_tooltip = awful.tooltip({ objects = { caf_card }, delay_show = 0.2, text = "Cafeína: off" })
	local function update_caffeine()
		local f = io.open(runtime_dir .. "/caffeine.on", "r")
		if f then
			f:close()
			caf_tb.markup = string.format('<span foreground="%s" font="JetBrainsMono Nerd Font Propo 13">󰅶</span>', colors.accent)
			caf_tooltip:set_text("Cafeína: ativa (tela não apaga)")
		else
			caf_tb.markup = string.format('<span foreground="%s" font="JetBrainsMono Nerd Font Propo 13">󰾪</span>', colors.dim)
			caf_tooltip:set_text("Cafeína: desligada")
		end
	end
	gears.timer({ timeout = 2, call_now = true, autostart = true, callback = update_caffeine })
	caf_card:buttons(gears.table.join(
		awful.button({}, 1, function() awful.spawn.easy_async("caffeine toggle", update_caffeine) end)
	))
	shared.caffeine = caf_wrap

	-- 8. X11 only supports one systray; keep it on the primary monitor.
	local tray = wibox.widget.systray()
	tray:set_screen("primary")
	tray:set_horizontal(false)
	tray:set_base_size(dpi(20))
	shared.systray = wibox.widget({
		tray,
		halign = "center",
		top = dpi(2),
		bottom = dpi(2),
		widget = wibox.container.place,
	})

	-- Awesome 4.3's tray draw rejects zero-sized allocations.
	local place_tray = shared.systray.layout
	function shared.systray:layout(context, width, height)
		if context.screen ~= screen.primary or awesome.systray() == 0 or width < 1 or height < 1 then
			return
		end
		return place_tray(self, context, width, height)
	end

	-- 9. Apps button (top) & Power button (bottom)
	local apps_tb = wibox.widget({
		markup = string.format('<span foreground="%s" font="JetBrainsMono Nerd Font Propo 18">󰀻</span>', colors.accent),
		align = "center",
		widget = wibox.widget.textbox,
	})
	local apps_wrap, apps_card = make_pill_card(apps_tb, colors, { height = 44, bg = colors.surface })
	awful.tooltip({ objects = { apps_card }, delay_show = 0.2, text = "Aplicativos (Mod+d · clique dir: menu)" })
	apps_card:buttons(gears.table.join(
		awful.button({}, 1, function() menus.show_app_launcher() end),
		awful.button({}, 3, function() menus.main_menu:toggle() end)
	))
	shared.apps_btn = apps_wrap

	local power_tb = wibox.widget({
		markup = string.format('<span foreground="%s" font="JetBrainsMono Nerd Font Propo 16">⏻</span>', colors.red),
		align = "center",
		widget = wibox.widget.textbox,
	})
	local power_wrap, power_card = make_pill_card(power_tb, colors, {
		height = 40,
		bg = colors.surface,
		hover_border = colors.red,
	})
	awful.tooltip({ objects = { power_card }, delay_show = 0.2, text = "Sessão & Energia (Mod+Shift+e)" })
	power_card:buttons(gears.table.join(
		awful.button({}, 1, function() menus.show_power_menu() end)
	))
	shared.power_btn = power_wrap

	return shared
end

local function build_clock(s, colors)
	local clock = wibox.widget.textclock(
		string.format(
			'<span foreground="%s" font="JetBrainsMono Nerd Font Propo Bold 16">%%H</span>\n'
				.. '<span foreground="%s" font="JetBrainsMono Nerd Font Propo Bold 16">%%M</span>\n'
				.. '<span foreground="%s" font="JetBrainsMono Nerd Font Propo 9">%%d/%%m</span>',
			colors.fg,
			colors.accent,
			colors.dim
		),
		15
	)
	clock.align = "center"

	local month_calendar = awful.widget.calendar_popup.month({
		screen = s,
		start_sunday = true,
		margin = dpi(6),
		bg = colors.alpha(colors.bg, "f2"),
		style_month = {
			border_color = colors.accent,
			border_width = dpi(2),
			bg_color = colors.alpha(colors.bg, "f2"),
			padding = dpi(8),
		},
		style_header = { fg_color = colors.accent, bg_color = colors.bg, border_width = 0 },
		style_weekday = { fg_color = colors.dim, bg_color = colors.bg, border_width = 0 },
		style_normal = { fg_color = colors.fg, bg_color = colors.bg, border_width = 0 },
		style_focus = { fg_color = colors.bg, bg_color = colors.accent, border_width = 0 },
	})
	local clock_wrap, clock_card = make_pill_card(clock, colors, { height = 70, radius = 13 })
	month_calendar:attach(clock_card, "bl", { on_hover = false })
	return clock_wrap
end


local shared_widgets = nil

function M.setup(s, colors, menus, modkey)
	if not shared_widgets then
		shared_widgets = build_shared_widgets(colors, menus)
	end

	-- Built-in layoutbox (left click next, right click layout switcher, wheel cycle)
	local layoutbox = awful.widget.layoutbox(s)
	layoutbox:buttons(gears.table.join(
		awful.button({}, 1, function() awful.layout.inc(1, s) end),
		awful.button({}, 3, function() menus.show_layout_switcher() end),
		awful.button({}, 4, function() awful.layout.inc(-1, s) end),
		awful.button({}, 5, function() awful.layout.inc(1, s) end)
	))
	local layoutbox_wrap = wibox.widget({
		{
			{
				layoutbox,
				forced_width = dpi(24),
				forced_height = dpi(24),
				widget = wibox.container.constraint,
			},
			halign = "center",
			valign = "center",
			widget = wibox.container.place,
		},
		forced_width = dpi(48),
		forced_height = dpi(34),
		bg = colors.alpha(colors.surface, "66"),
		shape = function(cr, w, h)
			gears.shape.rounded_rect(cr, w, h, dpi(10))
		end,
		widget = wibox.container.background,
	})
	awful.tooltip({ objects = { layoutbox_wrap }, delay_show = 0.2, text = "Layout (clique dir: seletor visual)" })

	-- Per-screen tags with a Pac-Man marker and readable workspace numbers.
	local taglist_buttons = gears.table.join(
		awful.button({}, 1, function(t) t:view_only() end),
		awful.button({ modkey }, 1, function(t)
			if client.focus then
				client.focus:move_to_tag(t)
			end
		end),
		awful.button({}, 3, awful.tag.viewtoggle),
		awful.button({ modkey }, 3, function(t)
			if client.focus then
				client.focus:toggle_tag(t)
			end
		end),
		awful.button({}, 4, function(t) awful.tag.viewprev(t.screen) end),
		awful.button({}, 5, function(t) awful.tag.viewnext(t.screen) end)
	)

	local function workspace_marker()
		local marker = wibox.widget.base.make_widget(nil, nil, { enable_properties = true })
		marker.forced_width = dpi(20)
		marker.forced_height = dpi(20)

		function marker:draw(_, cr, width, height)
			local x, y = width / 2, height / 2
			cr:set_source(gears.color(self._tag_color or colors.dim))
			if self._tag_selected then
				local radius = math.min(width, height) * 0.39
				cr:move_to(x, y)
				cr:arc(x, y, math.pi / 5, 2 * math.pi - math.pi / 5)
				cr:close_path()
			else
				cr:arc(x, y, dpi(3), 0, 2 * math.pi)
			end
			cr:fill()
		end
		return marker
	end

	local function update_tag_item(self, t)
		local marker = self:get_children_by_id("marker")[1]
		marker._tag_selected = t.selected
		marker._tag_color = t.urgent and colors.red or (t.selected and colors.accent or colors.fg)
		marker:emit_signal("widget::redraw_needed")
	end

	s.mytaglist = awful.widget.taglist({
		screen = s,
		filter = awful.widget.taglist.filter.noempty,
		buttons = taglist_buttons,
		layout = {
			spacing = dpi(4),
			layout = wibox.layout.fixed.vertical,
		},
		widget_template = {
			{
				{
					{
						id = "marker",
						widget = workspace_marker,
					},
					{
						id = "text_role",
						align = "center",
						widget = wibox.widget.textbox,
					},
					spacing = dpi(2),
					layout = wibox.layout.fixed.horizontal,
				},
				halign = "center",
				valign = "center",
				widget = wibox.container.place,
			},
			id = "background_role",
			forced_width = dpi(48),
			forced_height = dpi(30),
			shape = function(cr, w, h)
				gears.shape.rounded_rect(cr, w, h, dpi(11))
			end,
			widget = wibox.container.background,
			create_callback = update_tag_item,
			update_callback = update_tag_item,
		},
	})

	-- Reinvented TWM Taskbar (vertical icon cards scoped to current tags + tooltip)
	local tasklist_buttons = gears.table.join(
		awful.button({}, 1, function(c)
			if c == client.focus then
				c.minimized = true
			else
				c:emit_signal("request::activate", "tasklist", { raise = true })
			end
		end),
		awful.button({}, 2, function(c)
			c:kill()
		end),
		awful.button({}, 3, function(c)
			c.floating = not c.floating
			c:emit_signal("request::activate", "tasklist", { raise = true })
		end),
		awful.button({}, 4, function() awful.client.focus.byidx(-1) end),
		awful.button({}, 5, function() awful.client.focus.byidx(1) end)
	)

	local function update_task_item(self, c)
		local icon_w = self:get_children_by_id("clienticon")[1]
		if icon_w then
			icon_w.client = c
		end

		local ind = self:get_children_by_id("focus_ind")[1]
		if ind then
			ind.bg = (c == client.focus) and colors.accent or "transparent"
		end

		local float_dot = self:get_children_by_id("float_dot")[1]
		if float_dot then
			if c.ontop then
				float_dot.bg = colors.red
			elseif c.floating then
				float_dot.bg = colors.yellow
			else
				float_dot.bg = "transparent"
			end
		end

		local card_bg = self:get_children_by_id("background_role")[1]
		if card_bg then
			card_bg.opacity = c.minimized and 0.45 or 1.0
		end

		if self._tooltip then
			local state = c.minimized and "minimizada" or (c.floating and "flutuante" or "tiled")
			local title = c.name or c.class or "Janela"
			self._tooltip:set_text(string.format("%s  [%s]", title, state))
		end
	end

	s.mytasklist = awful.widget.tasklist({
		screen = s,
		filter = awful.widget.tasklist.filter.currenttags,
		buttons = tasklist_buttons,
		layout = {
			spacing = dpi(6),
			layout = wibox.layout.fixed.vertical,
		},
		widget_template = {
			{
				{
					{
						{
							id = "focus_ind",
							forced_width = dpi(3),
							forced_height = dpi(22),
							bg = "transparent",
							shape = function(cr, w, h)
								gears.shape.rounded_rect(cr, w, h, dpi(2))
							end,
							widget = wibox.container.background,
						},
						valign = "center",
						widget = wibox.container.place,
					},
					{
						{
							id = "clienticon",
							forced_width = dpi(28),
							forced_height = dpi(28),
							widget = awful.widget.clienticon,
						},
						halign = "center",
						valign = "center",
						widget = wibox.container.place,
					},
					{
						{
							id = "float_dot",
							forced_width = dpi(6),
							forced_height = dpi(6),
							bg = "transparent",
							shape = gears.shape.circle,
							widget = wibox.container.background,
						},
						valign = "top",
						halign = "right",
						widget = wibox.container.place,
					},
					layout = wibox.layout.align.horizontal,
				},
				left = dpi(4),
				right = dpi(4),
				top = dpi(4),
				bottom = dpi(4),
				widget = wibox.container.margin,
			},
			id = "background_role",
			forced_width = dpi(48),
			forced_height = dpi(46),
			shape = function(cr, w, h)
				gears.shape.rounded_rect(cr, w, h, dpi(10))
			end,
			widget = wibox.container.background,
			create_callback = function(self, c)
				self._tooltip = awful.tooltip({
					objects = { self },
					delay_show = 0.15,
					text = c.name or "",
				})
				update_task_item(self, c)
			end,
			update_callback = function(self, c)
				update_task_item(self, c)
			end,
		},
	})

	-- Lean left vertical wibar
	s.sidebar_variant = "rxyhn-rounded"
	s.mywibox = awful.wibar({
		position = "left",
		screen = s,
		width = beautiful.wibar_width,
		bg = "transparent",
		fg = beautiful.wibar_fg,
	})

	local contents = wibox.widget({
		{
			layout = wibox.layout.align.vertical,
			{
				layout = wibox.layout.fixed.vertical,
				spacing = dpi(8),
				shared_widgets.apps_btn,
				{
					s.mytaglist,
					halign = "center",
					widget = wibox.container.place,
				},
				make_hsep(colors),
			},
			{
				s.mytasklist,
				halign = "center",
				valign = "top",
				widget = wibox.container.place,
			},
			{
				layout = wibox.layout.fixed.vertical,
				spacing = dpi(4),
				make_hsep(colors),
				shared_widgets.media,
				shared_widgets.cpu,
				shared_widgets.ram,
				make_hsep(colors),
				shared_widgets.volume,
				shared_widgets.brightness,
				shared_widgets.caffeine,
				make_hsep(colors),
				{
					layoutbox_wrap,
					halign = "center",
					widget = wibox.container.place,
				},
				build_clock(s, colors),
				awful.widget.only_on_screen(shared_widgets.systray, "primary"),
				shared_widgets.power_btn,
			},
		},
		top = dpi(10),
		bottom = dpi(10),
		left = dpi(4),
		right = dpi(4),
		widget = wibox.container.margin,
	})
	-- Keep the wibar's strut, but draw the dock inset inside it.
	s.mywibox:setup({
		{
			contents,
			bg = colors.alpha(colors.bg, "ed"),
			shape = function(cr, w, h)
				gears.shape.rounded_rect(cr, w, h, dpi(14))
			end,
			widget = wibox.container.background,
		},
		top = dpi(12),
		bottom = dpi(12),
		left = dpi(7),
		right = dpi(3),
		widget = wibox.container.margin,
	})
end

return M
