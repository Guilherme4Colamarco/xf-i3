-- AwesomeWM 4.3 keybindings and mouse buttons (mango / dwm-stack workflow).
local awful = require("awful")
local beautiful = require("beautiful")
local gears = require("gears")
local hotkeys_popup = require("awful.hotkeys_popup")
require("awful.hotkeys_popup.keys")

local M = {}

local function spawn_and_emit(cmd, sig)
	return function()
		awful.spawn.easy_async_with_shell(cmd, function()
			if sig then
				awesome.emit_signal(sig)
			end
		end)
	end
end

function M.setup(modkey, terminal, menus, L)
	L = L or {}
	local scrolling, treetile = L.scrolling, L.treetile

	-- The screen keys act on: the focused client's screen, else the one under the mouse
	-- (awful.screen.focused() alone is always the mouse screen, while the treetile/scrolling
	-- helpers act on the focused client's screen).
	local function cur_screen()
		return client.focus and client.focus.screen or awful.screen.focused()
	end
	local function cur_layout()
		return awful.layout.get(cur_screen())
	end
	-- awful.layout.set(l) uses the mouse screen and errors when no tag is selected
	local function set_layout(l)
		local t = cur_screen().selected_tag
		if t and l then
			awful.layout.set(l, t)
		end
	end

	-- dwm-style stack focus & reorder (matching mango: Mod+j/k, Mod+Shift+j/k, Mod+h/l)
	local function focus_stack(delta)
		if scrolling and cur_layout() == scrolling then
			scrolling.focus(delta)
		else
			awful.client.focus.byidx(delta)
		end
		if client.focus then
			client.focus:raise()
		end
	end
	local function move_stack(delta)
		if scrolling and cur_layout() == scrolling then
			scrolling.swap(delta)
		else
			awful.client.swap.byidx(delta)
		end
	end
	local function resize_master(delta)
		if scrolling and cur_layout() == scrolling then
			scrolling.step_width(nil, delta > 0 and 0.1 or -0.1)
		elseif treetile and cur_layout() == treetile then
			treetile.resize_horizontal(delta)
		else
			awful.tag.incmwfact(delta)
		end
	end
	local function resize_client(dx, dy)
		local c = client.focus
		if c and (c.floating or cur_layout() == awful.layout.suit.floating) then
			c:relative_move(0, 0, dx, dy)
			return
		end
		if dx ~= 0 then
			resize_master(dx > 0 and 0.05 or -0.05)
		elseif dy ~= 0 then
			if treetile and cur_layout() == treetile then
				treetile.resize_vertical(dy > 0 and 0.05 or -0.05)
			else
				awful.client.incwfact(dy > 0 and 0.05 or -0.05)
			end
		end
	end

	-- Cycle through the stacked slave "tabs" of the mstab layout (falls back to plain focus cycling)
	local function tab_cycle(delta)
		local s = awful.screen.focused()
		local t = s.selected_tag
		local cls = awful.client.tiled(s)
		local nm = t and math.min(t.master_count, #cls) or 0
		local slaves = {}
		for i = nm + 1, #cls do
			slaves[#slaves + 1] = cls[i]
		end
		if #slaves == 0 then
			return
		end
		local idx = 0
		for i, c in ipairs(slaves) do
			if c == client.focus then
				idx = i
			end
		end
		local nxt = slaves[((idx - 1 + delta) % #slaves) + 1]
		if idx == 0 then
			nxt = slaves[1]
		end
		nxt:emit_signal("request::activate", "tab_cycle", { raise = true })
	end

	local globalkeys = gears.table.join(
		-- Sessão & ajuda
		awful.key({ modkey }, "F1", hotkeys_popup.show_help, {
			description = "mostrar atalhos",
			group = "awesome",
		}),
		awful.key({ modkey, "Shift" }, "slash", hotkeys_popup.show_help, {
			description = "mostrar atalhos",
			group = "awesome",
		}),
		awful.key({ modkey, "Shift" }, "r", awesome.restart, {
			description = "recarregar awesome",
			group = "awesome",
		}),
		awful.key({ modkey, "Shift" }, "q", awesome.quit, {
			description = "sair do awesome",
			group = "awesome",
		}),
		awful.key({ modkey, "Shift" }, "e", function()
			menus.show_power_menu()
		end, {
			description = "menu de sessão e energia",
			group = "awesome",
		}),
		awful.key({ modkey }, "Escape", function()
			awful.spawn("xfce4-screensaver-command --lock")
		end, {
			description = "bloquear tela",
			group = "awesome",
		}),
		awful.key({ modkey }, "r", function()
			menus.show_run_prompt()
		end, {
			description = "executar comando (modal)",
			group = "launcher",
		}),
		awful.key({ modkey }, "x", function()
			menus.show_lua_prompt()
		end, {
			description = "executar código Lua (modal)",
			group = "awesome",
		}),

		-- Programas e utilitários (igual ao mango)
		awful.key({ modkey }, "Return", function()
			awful.spawn(terminal)
		end, {
			description = "abrir terminal",
			group = "launcher",
		}),
		awful.key({ modkey }, "d", function()
			menus.show_app_launcher()
		end, {
			description = "menu de aplicativos",
			group = "launcher",
		}),
		awful.key({ modkey, "Shift" }, "d", function()
			awful.spawn("rice-config --launch")
		end, {
			description = "rofi drun",
			group = "launcher",
		}),
		awful.key({ modkey }, "e", function()
			awful.spawn("thunar")
		end, {
			description = "gerenciador de arquivos",
			group = "launcher",
		}),
		awful.key({ modkey }, "v", function()
			awful.spawn("xfce4-popup-clipman")
		end, {
			description = "histórico do clipboard",
			group = "launcher",
		}),
		awful.key({ modkey, "Shift" }, "b", function()
			awful.spawn("iris-wall --pick")
		end, {
			description = "escolher wallpaper (iris)",
			group = "launcher",
		}),
		awful.key({ modkey }, "b", function()
			local s = awful.screen.focused()
			if s and s.mywibox then
				s.mywibox.visible = not s.mywibox.visible
			end
		end, {
			description = "alternar barra",
			group = "screen",
		}),

		-- Screenshots (igual ao mango)
		awful.key({ modkey }, "s", function()
			awful.spawn.with_shell("xfce4-screenshooter -r -c")
		end, {
			description = "screenshot região (clipboard)",
			group = "launcher",
		}),
		awful.key({ modkey, "Shift" }, "s", function()
			awful.spawn("xfce4-screenshooter")
		end, {
			description = "screenshot opções",
			group = "launcher",
		}),
		awful.key({}, "Print", function()
			awful.spawn.with_shell("xfce4-screenshooter -f -c")
		end, {
			description = "screenshot tela inteira",
			group = "launcher",
		}),

		-- Foco e ordem na pilha (estilo dwm/mango: j/k + setas)
		awful.key({ modkey }, "j", function()
			focus_stack(1)
		end, {
			description = "focar próxima janela na pilha",
			group = "client",
		}),
		awful.key({ modkey }, "k", function()
			focus_stack(-1)
		end, {
			description = "focar janela anterior na pilha",
			group = "client",
		}),
		awful.key({ modkey }, "Down", function()
			focus_stack(1)
		end, {
			description = "focar próxima janela",
			group = "client",
		}),
		awful.key({ modkey }, "Up", function()
			focus_stack(-1)
		end, {
			description = "focar janela anterior",
			group = "client",
		}),
		awful.key({ modkey, "Shift" }, "j", function()
			move_stack(1)
		end, {
			description = "mover janela adiante na pilha",
			group = "client",
		}),
		awful.key({ modkey, "Shift" }, "k", function()
			move_stack(-1)
		end, {
			description = "mover janela atrás na pilha",
			group = "client",
		}),
		awful.key({ modkey, "Shift" }, "Down", function()
			move_stack(1)
		end, {
			description = "mover janela adiante",
			group = "client",
		}),
		awful.key({ modkey, "Shift" }, "Up", function()
			move_stack(-1)
		end, {
			description = "mover janela atrás",
			group = "client",
		}),
		awful.key({ modkey, "Shift" }, "Left", function()
			if scrolling and cur_layout() == scrolling then
				scrolling.swap(-1)
			else
				awful.client.swap.bydirection("left")
			end
		end, {
			description = "trocar janela p/ esquerda",
			group = "client",
		}),
		awful.key({ modkey, "Shift" }, "Right", function()
			if scrolling and cur_layout() == scrolling then
				scrolling.swap(1)
			else
				awful.client.swap.bydirection("right")
			end
		end, {
			description = "trocar janela p/ direita",
			group = "client",
		}),
		awful.key({ modkey }, "Tab", awful.tag.history.restore, {
			description = "alternar para tag anterior",
			group = "tag",
		}),
		awful.key({ modkey, "Shift" }, "Tab", function()
			awful.client.focus.history.previous()
			if client.focus then
				client.focus:raise()
			end
		end, {
			description = "janela anterior",
			group = "client",
		}),
		awful.key({ "Mod1" }, "Tab", function()
			focus_stack(1)
		end, {
			description = "ciclar janelas (Alt+Tab)",
			group = "client",
		}),
		awful.key({ modkey }, "u", awful.client.urgent.jumpto, {
			description = "ir para janela urgente",
			group = "client",
		}),
		awful.key({ modkey, "Shift" }, "w", function()
			local c = awful.client.restore()
			if c then
				c:emit_signal("request::activate", "key.unminimize", { raise = true })
			end
		end, {
			description = "restaurar minimizada",
			group = "client",
		}),

		-- Área master / tamanho (igual ao mango: Mod+h/l e setas = mfact, Mod+i/p = nmaster, Mod+Ctrl+hjkl = resize)
		awful.key({ modkey }, "h", function()
			resize_master(-0.05)
		end, {
			description = "diminuir área master",
			group = "layout",
		}),
		awful.key({ modkey }, "l", function()
			resize_master(0.05)
		end, {
			description = "aumentar área master",
			group = "layout",
		}),
		awful.key({ modkey }, "Left", function()
			resize_master(-0.05)
		end, {
			description = "diminuir master",
			group = "layout",
		}),
		awful.key({ modkey }, "Right", function()
			resize_master(0.05)
		end, {
			description = "aumentar master",
			group = "layout",
		}),
		awful.key({ modkey }, "i", function()
			awful.tag.incnmaster(1, nil, true)
		end, {
			description = "aumentar nº masters",
			group = "layout",
		}),
		awful.key({ modkey }, "p", function()
			awful.tag.incnmaster(-1, nil, true)
		end, {
			description = "diminuir nº masters",
			group = "layout",
		}),
		awful.key({ modkey, "Control" }, "h", function()
			resize_client(-50, 0)
		end, {
			description = "reduzir largura da janela",
			group = "layout",
		}),
		awful.key({ modkey, "Control" }, "l", function()
			resize_client(50, 0)
		end, {
			description = "aumentar largura da janela",
			group = "layout",
		}),
		awful.key({ modkey, "Control" }, "j", function()
			resize_client(0, 50)
		end, {
			description = "aumentar altura da janela",
			group = "layout",
		}),
		awful.key({ modkey, "Control" }, "k", function()
			resize_client(0, -50)
		end, {
			description = "reduzir altura da janela",
			group = "layout",
		}),
		awful.key({ modkey, "Control" }, "Left", function()
			resize_client(-50, 0)
		end, {
			description = "reduzir largura / estreitar coluna",
			group = "layout",
		}),
		awful.key({ modkey, "Control" }, "Right", function()
			resize_client(50, 0)
		end, {
			description = "aumentar largura / alargar coluna",
			group = "layout",
		}),
		awful.key({ modkey, "Control" }, "Up", function()
			resize_client(0, -50)
		end, {
			description = "reduzir altura da janela",
			group = "layout",
		}),
		awful.key({ modkey, "Control" }, "Down", function()
			resize_client(0, 50)
		end, {
			description = "aumentar altura da janela",
			group = "layout",
		}),
		awful.key({ modkey, "Control", "Shift" }, "h", function()
			awful.tag.incncol(-1, nil, true)
		end, {
			description = "diminuir colunas",
			group = "layout",
		}),
		awful.key({ modkey, "Control", "Shift" }, "l", function()
			awful.tag.incncol(1, nil, true)
		end, {
			description = "aumentar colunas",
			group = "layout",
		}),

		-- Layouts (igual ao mango: n=próximo, Shift+n=seletor, c=tile, f=floating, Shift+space=monocle, o/y/z/g extras)
		awful.key({ modkey }, "n", function()
			awful.layout.inc(1)
		end, {
			description = "próximo layout",
			group = "layout",
		}),
		awful.key({ modkey, "Shift" }, "n", function()
			menus.show_layout_switcher()
		end, {
			description = "seletor visual de layout",
			group = "layout",
		}),
		awful.key({ modkey }, "c", function()
			set_layout(awful.layout.suit.tile)
		end, {
			description = "layout tiling",
			group = "layout",
		}),
		awful.key({ modkey }, "f", function()
			set_layout(awful.layout.suit.floating)
		end, {
			description = "layout flutuante",
			group = "layout",
		}),
		awful.key({ modkey, "Shift" }, "space", function()
			set_layout(awful.layout.suit.max)
		end, {
			description = "layout monocle (max)",
			group = "layout",
		}),
		awful.key({ modkey }, "a", function()
			local t = awful.screen.focused().selected_tag
			if t then
				t.gap = (t.gap == 0) and beautiful.useless_gap or 0
			end
		end, {
			description = "alternar gaps na tag",
			group = "layout",
		}),

		-- Layouts extras (igual ao mango)
		awful.key({ modkey }, "o", function()
			set_layout(scrolling)
		end, { description = "layout scrolling (estilo niri)", group = "layouts extra" }),
		awful.key({ modkey }, "y", function()
			set_layout(treetile)
		end, { description = "layout treetile (estilo i3/bspwm)", group = "layouts extra" }),
		awful.key({ modkey }, "z", function()
			set_layout(L.bling.centered)
		end, { description = "layout centered (bling)", group = "layouts extra" }),
		awful.key({ modkey }, "g", function()
			set_layout(L.bling.mstab)
		end, { description = "layout mstab (master + abas)", group = "layouts extra" }),
		awful.key({ modkey, "Control" }, "g", function()
			set_layout(L.lain.cascade)
		end, { description = "layout cascade (lain)", group = "layouts extra" }),
		awful.key({ modkey, "Shift" }, "g", function()
			set_layout(L.lain.cascade.tile)
		end, { description = "layout cascade tile (lain)", group = "layouts extra" }),

		-- Scrolling (niri)
		awful.key({ modkey, "Control" }, "o", function()
			if cur_layout() == scrolling then
				scrolling.cycle_width()
			end
		end, { description = "ciclar largura 85%/100%/50% (scrolling)", group = "scrolling" }),

		-- Treetile: divisões manuais
		awful.key({ modkey, "Control" }, "backslash", function()
			if cur_layout() == treetile then
				treetile.vertical()
			end
		end, { description = "próxima divisão lado a lado (treetile)", group = "treetile" }),
		awful.key({ modkey, "Control" }, "slash", function()
			if cur_layout() == treetile then
				treetile.horizontal()
			end
		end, { description = "próxima divisão empilhada (treetile)", group = "treetile" }),
		awful.key({ modkey, "Control" }, "r", function()
			if cur_layout() == treetile and client.focus then
				treetile.rotate(client.focus)
			end
		end, { description = "girar divisão (treetile)", group = "treetile" }),
		awful.key({ modkey, "Control", "Shift" }, "r", function()
			if cur_layout() == treetile and client.focus then
				treetile.swap(client.focus)
			end
		end, { description = "trocar os dois lados da divisão (treetile)", group = "treetile" }),

		-- Mstab: navegação por abas
		awful.key({ modkey, "Control" }, "Tab", function()
			tab_cycle(1)
		end, { description = "próxima aba (mstab)", group = "mstab" }),
		awful.key({ modkey, "Control", "Shift" }, "Tab", function()
			tab_cycle(-1)
		end, { description = "aba anterior (mstab)", group = "mstab" }),

		-- Monitores
		awful.key({ modkey }, "comma", function()
			awful.screen.focus_relative(-1)
		end, {
			description = "focar monitor anterior",
			group = "screen",
		}),
		awful.key({ modkey }, "period", function()
			awful.screen.focus_relative(1)
		end, {
			description = "focar próximo monitor",
			group = "screen",
		}),

		-- Navegação sequencial de tags (Mod+Alt+vim/setas)
		awful.key({ modkey, "Mod1" }, "h", awful.tag.viewprev, {
			description = "tag anterior",
			group = "tag",
		}),
		awful.key({ modkey, "Mod1" }, "k", awful.tag.viewprev, {
			description = "tag anterior",
			group = "tag",
		}),
		awful.key({ modkey, "Mod1" }, "Left", awful.tag.viewprev, {
			description = "tag anterior",
			group = "tag",
		}),
		awful.key({ modkey, "Mod1" }, "Up", awful.tag.viewprev, {
			description = "tag anterior",
			group = "tag",
		}),
		awful.key({ modkey, "Mod1" }, "j", awful.tag.viewnext, {
			description = "próxima tag",
			group = "tag",
		}),
		awful.key({ modkey, "Mod1" }, "l", awful.tag.viewnext, {
			description = "próxima tag",
			group = "tag",
		}),
		awful.key({ modkey, "Mod1" }, "Right", awful.tag.viewnext, {
			description = "próxima tag",
			group = "tag",
		}),
		awful.key({ modkey, "Mod1" }, "Down", awful.tag.viewnext, {
			description = "próxima tag",
			group = "tag",
		}),

		-- Mídia, volume e brilho
		awful.key({}, "XF86AudioRaiseVolume",
			spawn_and_emit("wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+", "widget::volume"),
			{ description = "aumentar volume", group = "media" }),
		awful.key({}, "XF86AudioLowerVolume",
			spawn_and_emit("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-", "widget::volume"),
			{ description = "diminuir volume", group = "media" }),
		awful.key({}, "XF86AudioMute",
			spawn_and_emit("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle", "widget::volume"),
			{ description = "silenciar áudio", group = "media" }),
		awful.key({}, "XF86AudioPlay",
			spawn_and_emit("playerctl play-pause", "widget::media"),
			{ description = "play/pause mídia", group = "media" }),
		awful.key({}, "XF86AudioPause",
			spawn_and_emit("playerctl pause", "widget::media"),
			{ description = "pausar mídia", group = "media" }),
		awful.key({}, "XF86AudioNext",
			spawn_and_emit("playerctl next", "widget::media"),
			{ description = "próxima faixa", group = "media" }),
		awful.key({}, "XF86AudioPrev",
			spawn_and_emit("playerctl previous", "widget::media"),
			{ description = "faixa anterior", group = "media" }),

		awful.key({}, "XF86MonBrightnessUp",
			spawn_and_emit("brilho up", "widget::brightness"),
			{ description = "aumentar brilho", group = "media" }),
		awful.key({}, "XF86MonBrightnessDown",
			spawn_and_emit("brilho down", "widget::brightness"),
			{ description = "diminuir brilho", group = "media" }),
		awful.key({ modkey, "Control" }, "equal",
			spawn_and_emit("brilho up", "widget::brightness"),
			{ description = "aumentar brilho", group = "media" }),
		awful.key({ modkey, "Control" }, "minus",
			spawn_and_emit("brilho down", "widget::brightness"),
			{ description = "diminuir brilho", group = "media" }),
		awful.key({ modkey, "Control", "Shift" }, "equal",
			spawn_and_emit("brilho up 2", "widget::brightness"),
			{ description = "aumentar brilho (fino)", group = "media" }),
		awful.key({ modkey, "Control", "Shift" }, "minus",
			spawn_and_emit("brilho down 2", "widget::brightness"),
			{ description = "diminuir brilho (fino)", group = "media" })
	)

	-- Tags 1..9
	for i = 1, 9 do
		local key = "#" .. (i + 9)
		globalkeys = gears.table.join(
			globalkeys,
			awful.key({ modkey }, key, function()
				local s = awful.screen.focused()
				local tag = s.tags[i]
				if tag then
					tag:view_only()
				end
			end, {
				description = "ir para tag #" .. i,
				group = "tag",
			}),
			awful.key({ modkey, "Control" }, key, function()
				local s = awful.screen.focused()
				local tag = s.tags[i]
				if tag then
					awful.tag.viewtoggle(tag)
				end
			end, {
				description = "alternar visualização tag #" .. i,
				group = "tag",
			}),
			awful.key({ modkey, "Shift" }, key, function()
				if client.focus then
					local tag = client.focus.screen.tags[i]
					if tag then
						client.focus:move_to_tag(tag)
					end
				end
			end, {
				description = "mover janela para tag #" .. i,
				group = "tag",
			}),
			awful.key({ modkey, "Control", "Shift" }, key, function()
				if client.focus then
					local tag = client.focus.screen.tags[i]
					if tag then
						client.focus:toggle_tag(tag)
					end
				end
			end, {
				description = "fixar janela na tag #" .. i,
				group = "tag",
			})
		)
	end

	-- Janela focada (igual ao mango)
	local clientkeys = gears.table.join(
		awful.key({ modkey }, "q", function(c)
			c:kill()
		end, {
			description = "fechar janela",
			group = "client",
		}),
		awful.key({ modkey, "Shift" }, "f", function(c)
			c.fullscreen = not c.fullscreen
			c:raise()
		end, {
			description = "alternar tela cheia",
			group = "client",
		}),
		awful.key({ modkey }, "space", awful.client.floating.toggle, {
			description = "alternar flutuante",
			group = "client",
		}),
		awful.key({ modkey }, "m", function(c)
			c.maximized = not c.maximized
			c:raise()
		end, {
			description = "alternar maximizado",
			group = "client",
		}),
		awful.key({ modkey }, "w", function(c)
			c.minimized = true
		end, {
			description = "minimizar",
			group = "client",
		}),
		awful.key({ modkey, "Shift" }, "Return", function(c)
			local master = awful.client.getmaster(c.screen)
			if not master then
				return
			end
			if c == master then
				local tiled = awful.client.tiled(c.screen)
				if tiled[2] then
					c:swap(tiled[2])
				end
			else
				c:swap(master)
			end
		end, {
			description = "promover para master (zoom)",
			group = "client",
		}),
		awful.key({ modkey }, "t", function(c)
			c.ontop = not c.ontop
		end, {
			description = "alternar sempre no topo",
			group = "client",
		}),
		awful.key({ modkey, "Shift" }, "t", function(c)
			c.sticky = not c.sticky
		end, {
			description = "alternar sticky",
			group = "client",
		}),
		awful.key({ modkey, "Shift" }, "comma", function(c)
			c:move_to_screen(c.screen.index - 1)
		end, {
			description = "mover para monitor anterior",
			group = "client",
		}),
		awful.key({ modkey, "Shift" }, "period", function(c)
			c:move_to_screen(c.screen.index + 1)
		end, {
			description = "mover para próximo monitor",
			group = "client",
		})
	)

	local function unmaximize(c)
		if c.maximized or c.maximized_horizontal or c.maximized_vertical then
			c.maximized = false
			c.maximized_horizontal = false
			c.maximized_vertical = false
		end
	end

	local clientbuttons = gears.table.join(
		awful.button({}, 1, function(c)
			-- The titlebar's minimize button runs first on the same click; activating here
			-- would un-minimize the client again (awful.ewmh.activate sets minimized = false).
			if c.minimized then
				return
			end
			c:emit_signal("request::activate", "mouse_click", { raise = true })
		end),
		awful.button({ modkey }, 1, function(c)
			c:emit_signal("request::activate", "mouse_click", { raise = true })
			unmaximize(c)
			awful.mouse.client.move(c)
		end),
		awful.button({ modkey }, 3, function(c)
			c:emit_signal("request::activate", "mouse_click", { raise = true })
			unmaximize(c)
			awful.mouse.client.resize(c)
		end)
	)

	return {
		globalkeys = globalkeys,
		clientkeys = clientkeys,
		clientbuttons = clientbuttons,
	}
end

return M
