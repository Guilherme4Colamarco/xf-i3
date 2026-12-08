local awful = require("awful")
local gears = require("gears")
local wibox = require("wibox")
local lgi = require("lgi")
local cairo = lgi.cairo
local GLib = lgi.GLib
local dpi = require("beautiful.xresources").apply_dpi

local M = {}

function M.setup(colors)
	local popup = wibox({ visible = false, ontop = true, bg = colors.bg, fg = colors.fg })
	local snapshots = setmetatable({}, { __mode = "k" })
	local active_screen, area_index, selection, drag_active
	local areas, windows, targets, columns, page_size
	local grabber, wallpaper
	local render
	local capture_pending, capture_attempts = false, {}
	local capture_script = gears.filesystem.get_configuration_dir() .. "lib/overview_capture.py"

	local line = colors.border_subtle
	local rounded = function(cr, w, h) gears.shape.rounded_rect(cr, w, h, dpi(10)) end
	popup.shape = rounded
	popup.border_width = dpi(1)
	popup.border_color = line

	local function label(value, font, align)
		return wibox.widget({
			text = value,
			font = font,
			align = align or "left",
			valign = "center",
			ellipsize = "end",
			widget = wibox.widget.textbox,
		})
	end

	local function box(widget, bg, border)
		return wibox.widget({
			widget,
			bg = bg,
			shape = rounded,
			shape_clip = true,
			shape_border_width = dpi(1),
			shape_border_color = border or line,
			widget = wibox.container.background,
		})
	end

	local function pad(widget, amount)
		return wibox.widget({ widget, margins = dpi(amount), widget = wibox.container.margin })
	end

	local function action(value, callback)
		local button = box(pad(label(value, "SpaceMono Nerd Font Bold 10", "center"), 4), colors.surface_raised)
		button:connect_signal("mouse::enter", function() button.shape_border_color = colors.accent end)
		button:connect_signal("mouse::leave", function() button.shape_border_color = line end)
		button:buttons(awful.button({}, 1, callback))
		return button
	end

	local function clients_for(area)
		local result = {}
		for _, c in ipairs(area:clients()) do
			if c.valid and not c.skip_taskbar and not c.hidden and (c.type == "normal" or c.type == "dialog") then
				result[#result + 1] = c
			end
		end
		return result
	end

	local function capture(c)
		local source = gears.surface(c.content)
		if not source then return end
		local width, height = gears.surface.get_size(source)
		if width < 1 or height < 1 then return end
		local scale = math.min(1, 640 / width, 480 / height)
		local image = cairo.ImageSurface(cairo.Format.ARGB32, math.ceil(width * scale), math.ceil(height * scale))
		local cr = cairo.Context(image)
		cr:scale(scale, scale)
		cr:set_source_surface(source, 0, 0)
		cr:paint()
		if cr.status == "SUCCESS" then snapshots[c] = image end
	end

	local function load_previews(first, last)
		if capture_pending then return end
		local command = { "python3", capture_script }
		local requested = {}
		for i = first, last do
			local c = windows[i]
			if c.valid and not snapshots[c] and not capture_attempts[c] then
				command[#command + 1] = tostring(c.window)
				requested[c.window] = c
				capture_attempts[c] = true
			end
		end
		if not next(requested) then return end
		capture_pending = true
		awful.spawn.easy_async(command, function(stdout)
			capture_pending = false
			for row in stdout:gmatch("[^\n]+") do
				local id, width, height, encoded = row:match("^(%d+)\t(%d+)\t(%d+)\t(.+)$")
				local c = requested[tonumber(id)]
				if c and c.valid and not snapshots[c] then
					width, height = tonumber(width), tonumber(height)
					local data = GLib.base64_decode(encoded)
					if #data == width * height * 4 then
						local source = cairo.ImageSurface.create_for_data(data, cairo.Format.RGB24, width, height, width * 4)
						-- Copy before the Lua string backing the temporary surface is collected.
						snapshots[c] = gears.surface.duplicate_surface(source)
					end
				end
			end
			if popup.visible and not drag_active then render() end
		end)
	end

	local function close()
		if not popup.visible then return end
		popup.visible = false
		if drag_active then mousegrabber.stop() end
		drag_active = false
		awful.keygrabber.stop(grabber)
		grabber = nil
		active_screen = nil
	end

	local function open_window(c)
		local area = areas[area_index]
		close()
		if area and area.activated then area:view_only() end
		if c and c.valid then
			c.minimized = false
			c:emit_signal("request::activate", "overview", { raise = true })
		end
	end

	local function move_window(c, destination)
		local area = areas[destination]
		if not area or not area.activated or not c or not c.valid or destination == area_index then return end
		c:move_to_tag(area)
		area_index, selection = destination, 0
		for i, item in ipairs(clients_for(area)) do
			if item == c then selection = i; break end
		end
		render()
	end

	local function pick_area(index)
		area_index, selection = index, 0
		render()
	end

	local function area_map(items, monitor)
		local map = wibox.widget.base.make_widget()
		function map:draw(_, cr, width, height)
			local scale = math.min(width / monitor.width, height / monitor.height)
			local w, h = monitor.width * scale, monitor.height * scale
			cr:translate((width - w) / 2, (height - h) / 2)
			cr:rectangle(0, 0, w, h)
			cr:clip()
			cr:set_source(gears.color(colors.bg))
			cr:paint()
			if wallpaper then
				local image_w, image_h = gears.surface.get_size(wallpaper)
				local fit = math.max(w / image_w, h / image_h)
				cr:save()
				cr:translate((w - image_w * fit) / 2, (h - image_h * fit) / 2)
				cr:scale(fit, fit)
				cr:set_source_surface(wallpaper, 0, 0)
				cr:paint_with_alpha(0.48)
				cr:restore()
			end
			for _, c in ipairs(items) do
				if c.valid then
					local g = c:geometry()
					local cw, ch = math.min(g.width * scale, w - 4), math.min(g.height * scale, h - 4)
					local x = math.max(2, math.min(w - cw - 2, (g.x - monitor.x) * scale))
					local y = math.max(2, math.min(h - ch - 2, (g.y - monitor.y) * scale))
					if cw > 0 and ch > 0 then
						cr:set_source(gears.color(colors.alpha(c.minimized and colors.fg or colors.accent, "65")))
						-- Draw each window in its approximate position within the workspace.
						cr:rectangle(x, y, cw, ch)
						cr:fill_preserve()
						cr:set_source(gears.color(colors.alpha(colors.fg, "88")))
						cr:set_line_width(1)
						cr:stroke()
					end
				end
			end
		end
		return map
	end

	local function start_drag(c)
		local start = mouse.coords()
		local hovered, moved
		drag_active = true
		mousegrabber.run(function(state)
			if not popup.visible then return false end
			moved = moved or math.abs(state.x - start.x) + math.abs(state.y - start.y) > dpi(8)
			local target
			if moved then
				for i, tile in ipairs(targets) do
					local x, y = state.x - popup.x, state.y - popup.y
					if x >= tile.x and x < tile.x + tile.width and y >= tile.y and y < tile.y + tile.height then
						target = i
						break
					end
				end
			end
			if target ~= hovered then
				if hovered then targets[hovered].widget.shape_border_color = targets[hovered].border end
				if target then targets[target].widget.shape_border_color = colors.accent end
				hovered = target
			end
			if state.buttons[1] then return true end
			drag_active = false
			gears.timer.delayed_call(function()
				if not popup.visible then return end
				if target then move_window(c, target)
				elseif not moved and c.valid then open_window(c)
				else render() end
			end)
			return false
		end, "fleur")
	end

	local function window_card(c, index)
		local image = wibox.widget({
			wibox.widget.imagebox(snapshots[c]),
			halign = "center", valign = "center",
			widget = wibox.container.place,
		})
		local icon = awful.widget.clienticon(c)
		if not snapshots[c] then
			image = wibox.widget({
				{ icon, width = dpi(60), height = dpi(60), strategy = "exact", widget = wibox.container.constraint },
				halign = "center", valign = "center", widget = wibox.container.place,
			})
		end
		local name = c.name or c.class or "Janela"
		local title = label(name, "Space Grotesk Medium 12")
		local caption = title
		if c.minimized then
			caption = wibox.widget({
				title, label("Minimizada", "SpaceMono Nerd Font 9"),
				layout = wibox.layout.flex.vertical,
			})
		end
		local card = box(wibox.widget({
			nil,
			pad(image, 8),
			{ pad(caption, 8), forced_height = dpi(c.minimized and 55 or 39), bg = colors.surface, widget = wibox.container.background },
			layout = wibox.layout.align.vertical,
		}), index == selection and colors.surface_raised or colors.bg, index == selection and colors.accent or line)
		if index == selection then card.shape_border_width = dpi(2) end
		card:connect_signal("mouse::enter", function()
			if not drag_active then card.shape_border_color = colors.accent end
		end)
		card:connect_signal("mouse::leave", function()
			if not drag_active and index ~= selection then card.shape_border_color = line end
		end)
		card:buttons(awful.button({}, 1, function() start_drag(c) end))
		return card
	end

	render = function()
		if not active_screen or not active_screen.valid or not areas[area_index] then close(); return end
		local area = areas[area_index]
		windows = clients_for(area)
		selection = math.min(selection, #windows)
		targets = {}

		local layout = wibox.layout.manual()
		local width, height = popup.width, popup.height
		local margin, gap = dpi(24), dpi(10)
		local inner_width = width - margin * 2
		local function place(widget, x, y, w, h)
			widget.forced_width, widget.forced_height = w, h
			layout:add_at(widget, { x = x, y = y, width = w, height = h })
		end

		place(label("ÁREAS DE TRABALHO", "Doto Bold 20"), margin, dpi(14), inner_width - dpi(70), dpi(38))
		place(action("Esc ×", close), width - margin - dpi(64), dpi(17), dpi(64), dpi(30))

		local strip_y = dpi(65)
		local strip_height = math.min(dpi(112), math.floor(height * 0.20))
		local tile_width = math.floor((inner_width - gap * (#areas - 1)) / #areas)
		for i, tag in ipairs(areas) do
			local items = clients_for(tag)
			local description = (tag.selected and "● " or "") .. tag.name .. "  //  " .. #items
			local tile = box(pad(wibox.widget({
				nil,
				area_map(items, active_screen.geometry),
				{ label(description, "SpaceMono Nerd Font Bold 9.5", "center"), forced_height = dpi(22), widget = wibox.container.background },
				layout = wibox.layout.align.vertical,
			}), 5), i == area_index and colors.surface_raised or colors.surface,
				i == area_index and colors.accent or line)
			if i == area_index then tile.shape_border_width = dpi(2) end
			local x = margin + (i - 1) * (tile_width + gap)
			targets[i] = { x = x, y = strip_y, width = tile_width, height = strip_height, widget = tile, border = tile.shape_border_color }
			tile:buttons(awful.button({}, 1, function() pick_area(i) end))
			place(tile, x, strip_y, tile_width, strip_height)
		end

		local section_y = strip_y + strip_height + dpi(12)
		place(label("Área " .. area.name .. "  //  " .. (#windows == 1 and "1 janela" or (#windows .. " janelas")),
			"Space Grotesk Medium 13"), margin, section_y, inner_width - dpi(140), dpi(32))
		place(action("Ir para área ↵", function() open_window() end),
			width - margin - dpi(134), section_y, dpi(134), dpi(31))

		local grid_y = section_y + dpi(40)
		local footer_y = height - dpi(40)
		columns = math.min(3, math.max(1, math.floor(inner_width / dpi(230))))
		local max_rows = footer_y - grid_y >= dpi(360) and 2 or 1
		page_size = columns * max_rows
		local page = math.floor((math.max(1, selection) - 1) / page_size)
		local pages = math.max(1, math.ceil(#windows / page_size))
		local shown = math.min(page_size, #windows - page * page_size)
		local cols = math.max(1, math.min(columns, shown))
		local rows = math.max(1, math.ceil(shown / cols))
		local cell_width = math.min(dpi(440), math.floor((inner_width - (cols - 1) * gap) / cols))
		local available = footer_y - grid_y
		local cell_height = math.min(dpi(390), math.max(dpi(80), math.floor((available - (rows + 1) * gap) / rows)))
		grid_y = grid_y + math.max(0, math.floor((available - rows * cell_height - (rows - 1) * gap) / 2))
		local grid_x = math.floor((width - (cols * cell_width + (cols - 1) * gap)) / 2)
		for position = 0, shown - 1 do
			local index = page * page_size + position + 1
			place(window_card(windows[index], index), grid_x + position % cols * (cell_width + gap),
				grid_y + math.floor(position / cols) * (cell_height + gap), cell_width, cell_height)
		end
		if #windows == 0 then
			place(label("Nenhuma janela nesta área", "Space Grotesk 15", "center"), margin, grid_y, inner_width, cell_height)
		end

		local hint = "← → Área  ·  Tab Janelas  ·  Enter Abrir  ·  Arraste para mover"
		if pages > 1 then
			hint = hint .. string.format("  ·  PgUp/PgDn %d/%d", page + 1, pages)
		end
		place(label(hint, "SpaceMono Nerd Font 10", "center"), margin, footer_y, inner_width, dpi(32))
		popup.widget = layout
		load_previews(page * page_size + 1, page * page_size + shown)
	end

	local function select_window(delta)
		if #windows == 0 then return end
		if selection == 0 then selection = delta < 0 and #windows or 1
		else selection = ((selection - 1 + delta) % #windows) + 1 end
		render()
	end

	popup:buttons(gears.table.join(
		awful.button({}, 4, function() if #windows > page_size then select_window(-page_size) end end),
		awful.button({}, 5, function() if #windows > page_size then select_window(page_size) end end)
	))

	local function toggle(s)
		if popup.visible then close(); return end
		active_screen = s or awful.screen.focused()
		areas = active_screen.tags
		if #areas == 0 then return end
		area_index, selection = 1, 0
		capture_attempts = {}
		for i, area in ipairs(areas) do
			if area == active_screen.selected_tag then area_index = i end
		end
		for _, c in ipairs(client.get(active_screen)) do
			if c:isvisible() and not c.skip_taskbar then pcall(capture, c) end
		end

		local wallpaper_path = colors.wallpaper()
		wallpaper = wallpaper_path and gears.surface.load_silently(wallpaper_path) or nil
		local workarea = active_screen.workarea
		local inset = dpi(10)
		popup.screen = active_screen
		popup:geometry({
			x = workarea.x + inset, y = workarea.y + inset,
			width = workarea.width - inset * 2, height = workarea.height - inset * 2,
		})
		render()
		popup.visible = true
		grabber = awful.keygrabber.run(function(modifiers, key, event)
			if event ~= "press" then return end
			local mods = gears.table.hasitem
			if key == "Escape" or (key == "w" and mods(modifiers, "Mod4") and mods(modifiers, "Control")) then
				close()
			elseif drag_active then
				return
			elseif key == "Left" or key == "Right" then
				local step = key == "Left" and -1 or 1
				local next_area = ((area_index - 1 + step) % #areas) + 1
				if mods(modifiers, "Shift") and windows[selection] then move_window(windows[selection], next_area)
				else pick_area(next_area) end
			elseif key == "Tab" or key == "ISO_Left_Tab" then
				select_window((key == "ISO_Left_Tab" or mods(modifiers, "Shift")) and -1 or 1)
			elseif key == "Up" or key == "Down" then
				select_window(key == "Up" and -columns or columns)
			elseif key == "Prior" or key == "Next" then
				select_window(key == "Prior" and -page_size or page_size)
			elseif key == "Return" or key == "KP_Enter" then
				open_window(windows[selection])
			end
		end)
	end

	local function refresh()
		if popup.visible and not drag_active then
			gears.timer.delayed_call(function()
				if popup.visible and not drag_active then render() end
			end)
		end
	end
	for _, signal in ipairs({ "manage", "unmanage", "tagged", "untagged", "property::name", "property::minimized" }) do
		client.connect_signal(signal, refresh)
	end
	screen.connect_signal("removed", function(s) if active_screen == s then close() end end)

	return { toggle = toggle }
end

return M
