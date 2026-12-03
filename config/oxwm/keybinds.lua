-- OXWM keybindings (loaded by config.lua via require("keybinds")).
-- Returns a function that receives the modifier key defined in config.lua.
return function(modkey)

-------------------------------------------------------------------------------
-- Keybindings
-------------------------------------------------------------------------------
-- Keybindings are defined using oxwm.key.bind(modifiers, key, action)
-- Modifiers: {"Mod4"}, {"Mod1"}, {"Shift"}, {"Control"}, or combinations like {"Mod4", "Shift"}
-- Keys: Use uppercase for letters (e.g., "Return", "H", "J", "K", "L")
-- Actions: Functions that return actions (e.g., oxwm.spawn(), oxwm.client.kill())
--
-- A list of available keysyms can be found in the X11 keysym definitions.
-- Common keys: Return, Space, Tab, Escape, Backspace, Delete, Left, Right, Up, Down

-- Basic window management

oxwm.key.bind({ modkey }, "Return", oxwm.spawn_terminal())
-- Application launcher
oxwm.key.bind({ modkey }, "D", oxwm.spawn("rice-config --launch"))
-- Copy screenshot to clipboard
-- Screenshot: região -> clipboard (Mod+S), janela de opções (Mod+Shift+S), tela inteira -> clipboard (Print)
oxwm.key.bind({ modkey }, "S", oxwm.spawn({ "sh", "-c", "xfce4-screenshooter -r -c" }))
oxwm.key.bind({ modkey, "Shift" }, "S", oxwm.spawn({ "xfce4-screenshooter" }))
oxwm.key.bind({}, "Print", oxwm.spawn({ "sh", "-c", "xfce4-screenshooter -f -c" }))

-- Gerenciador de arquivos, histórico do clipboard e menu de sessão
oxwm.key.bind({ modkey }, "E", oxwm.spawn({ "thunar" }))
oxwm.key.bind({ modkey }, "V", oxwm.spawn({ "xfce4-popup-clipman" }))
oxwm.key.bind({ modkey, "Shift" }, "E", oxwm.spawn({ "oxwm-session" }))

-- Teclas de mídia: volume (PipeWire/wpctl, limitado a 100%), player (playerctl) e brilho (script `brilho`, DDC)
oxwm.key.bind({}, "XF86AudioRaiseVolume", oxwm.spawn({ "sh", "-c", "wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+" }))
oxwm.key.bind({}, "XF86AudioLowerVolume", oxwm.spawn({ "sh", "-c", "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-" }))
oxwm.key.bind({}, "XF86AudioMute", oxwm.spawn({ "sh", "-c", "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle" }))
oxwm.key.bind({}, "XF86AudioPlay", oxwm.spawn({ "sh", "-c", "playerctl play-pause" }))
oxwm.key.bind({}, "XF86AudioPause", oxwm.spawn({ "sh", "-c", "playerctl pause" }))
oxwm.key.bind({}, "XF86AudioNext", oxwm.spawn({ "sh", "-c", "playerctl next" }))
oxwm.key.bind({}, "XF86AudioPrev", oxwm.spawn({ "sh", "-c", "playerctl previous" }))
oxwm.key.bind({}, "XF86MonBrightnessUp", oxwm.spawn({ "sh", "-c", "brilho up" }))
oxwm.key.bind({}, "XF86MonBrightnessDown", oxwm.spawn({ "sh", "-c", "brilho down" }))
oxwm.key.bind({ modkey }, "Q", oxwm.client.kill())

-- Keybind overlay - Shows important keybindings on screen
oxwm.key.bind({ modkey, "Shift" }, "Slash", oxwm.show_keybinds())

-- Window state toggles
oxwm.key.bind({ modkey, "Shift" }, "F", oxwm.client.toggle_fullscreen())
oxwm.key.bind({ modkey }, "Space", oxwm.client.toggle_floating())

-- Layout management
oxwm.key.bind({ modkey }, "F", oxwm.layout.set("normie"))
oxwm.key.bind({ modkey }, "C", oxwm.layout.set("tiling"))
-- Cycle through layouts
oxwm.key.bind({ modkey }, "N", oxwm.layout.cycle())
-- Rofi layout selector menu
oxwm.key.bind({ modkey, "Shift" }, "L", oxwm.spawn(os.getenv("HOME") .. "/.config/oxwm/rofi-layout.sh"))
-- Direct layout hooks used by rofi-layout.sh
oxwm.key.bind({ modkey, "Control", "Mod1" }, "1", oxwm.layout.set("tiling"))
oxwm.key.bind({ modkey, "Control", "Mod1" }, "2", oxwm.layout.set("normie"))
oxwm.key.bind({ modkey, "Control", "Mod1" }, "3", oxwm.layout.set("monocle"))
oxwm.key.bind({ modkey, "Control", "Mod1" }, "4", oxwm.layout.set("grid"))
oxwm.key.bind({ modkey, "Control", "Mod1" }, "5", oxwm.layout.set("dwindle"))
oxwm.key.bind({ modkey, "Control", "Mod1" }, "6", oxwm.layout.set("scrolling"))

-- Scrolling layout controls
-- oxwm.key.bind({ modkey }, "G", oxwm.layout.set("scrolling"))
-- oxwm.key.bind({ modkey }, "Left", oxwm.layout.scroll_left())
-- oxwm.key.bind({ modkey }, "Right", oxwm.layout.scroll_right())
-- oxwm.key.bind({ modkey }, "R", oxwm.layout.cycle_width(1))
-- oxwm.key.bind({ modkey, "Shift" }, "R", oxwm.layout.cycle_width(-1))
-- oxwm.key.bind({ modkey }, "M", oxwm.layout.set_width(1))
-- In the scrolling layout set_master_factor resizes the focused window instead

-- Master area controls (tiling layout)

-- Decrease/Increase master area width
oxwm.key.bind({ modkey }, "H", oxwm.set_master_factor(-5))
oxwm.key.bind({ modkey }, "L", oxwm.set_master_factor(5))
-- Enable tiled resize mode: Mod+RMB drag adjusts mfact instead of floating
-- oxwm.tiled_resize_mode(true)
-- Increment/Decrement number of master windows
oxwm.key.bind({ modkey }, "I", oxwm.inc_num_master(1))
oxwm.key.bind({ modkey }, "P", oxwm.inc_num_master(-1))

-- Gaps toggle
oxwm.key.bind({ modkey }, "A", oxwm.toggle_gaps())
-- Bar toggle
oxwm.key.bind({ modkey }, "B", oxwm.toggle_bar())

-- Window manager controls
oxwm.key.bind({ modkey, "Shift" }, "Q", oxwm.quit())
oxwm.key.bind({ modkey, "Shift" }, "R", oxwm.restart())

-- Focus movement [1 for up in the stack, -1 for down]
oxwm.key.bind({ modkey }, "J", oxwm.client.focus_stack(1))
oxwm.key.bind({ modkey }, "K", oxwm.client.focus_stack(-1))

-- Window movement (swap position in stack)
oxwm.key.bind({ modkey, "Shift" }, "J", oxwm.client.move_stack(1))
oxwm.key.bind({ modkey, "Shift" }, "K", oxwm.client.move_stack(-1))

-- Multi-monitor support

-- Focus next/previous Monitors
oxwm.key.bind({ modkey }, "Comma", oxwm.monitor.focus(-1))
oxwm.key.bind({ modkey }, "Period", oxwm.monitor.focus(1))
-- Move window to next/previous Monitors
oxwm.key.bind({ modkey, "Shift" }, "Comma", oxwm.monitor.tag(-1))
oxwm.key.bind({ modkey, "Shift" }, "Period", oxwm.monitor.tag(1))

-- Warp the cursor to the focused monitor when switching monitors
-- oxwm.monitor.warp_cursor(true)
-- Warp the cursor along when sending a window to another monitor
-- oxwm.monitor.warp_cursor_on_send(true)

-- Workspace (tag) navigation
-- Switch to workspace N (tags are 0-indexed, so tag "1" is index 0)
oxwm.key.bind({ modkey }, "1", oxwm.tag.view(0))
oxwm.key.bind({ modkey }, "2", oxwm.tag.view(1))
oxwm.key.bind({ modkey }, "3", oxwm.tag.view(2))
oxwm.key.bind({ modkey }, "4", oxwm.tag.view(3))
oxwm.key.bind({ modkey }, "5", oxwm.tag.view(4))
oxwm.key.bind({ modkey }, "6", oxwm.tag.view(5))
oxwm.key.bind({ modkey }, "7", oxwm.tag.view(6))
oxwm.key.bind({ modkey }, "8", oxwm.tag.view(7))
oxwm.key.bind({ modkey }, "9", oxwm.tag.view(8))
-- Tags 10-12 (opt-in): set 12 tags above, then pick keys you like and uncomment.
-- oxwm.key.bind({ modkey }, "0", oxwm.tag.view(9))
-- oxwm.key.bind({ modkey }, "minus", oxwm.tag.view(10))
-- oxwm.key.bind({ modkey }, "equal", oxwm.tag.view(11))

-- Move focused window to workspace N
oxwm.key.bind({ modkey, "Shift" }, "1", oxwm.tag.move_to(0))
oxwm.key.bind({ modkey, "Shift" }, "2", oxwm.tag.move_to(1))
oxwm.key.bind({ modkey, "Shift" }, "3", oxwm.tag.move_to(2))
oxwm.key.bind({ modkey, "Shift" }, "4", oxwm.tag.move_to(3))
oxwm.key.bind({ modkey, "Shift" }, "5", oxwm.tag.move_to(4))
oxwm.key.bind({ modkey, "Shift" }, "6", oxwm.tag.move_to(5))
oxwm.key.bind({ modkey, "Shift" }, "7", oxwm.tag.move_to(6))
oxwm.key.bind({ modkey, "Shift" }, "8", oxwm.tag.move_to(7))
oxwm.key.bind({ modkey, "Shift" }, "9", oxwm.tag.move_to(8))
-- oxwm.key.bind({ modkey, "Shift" }, "0", oxwm.tag.move_to(9))
-- oxwm.key.bind({ modkey, "Shift" }, "minus", oxwm.tag.move_to(10))
-- oxwm.key.bind({ modkey, "Shift" }, "equal", oxwm.tag.move_to(11))

-- Combo view (view multiple tags at once) {argos_nothing}
-- Example: Mod+Ctrl+2 while on tag 1 will show BOTH tags 1 and 2
oxwm.key.bind({ modkey, "Control" }, "1", oxwm.tag.toggleview(0))
oxwm.key.bind({ modkey, "Control" }, "2", oxwm.tag.toggleview(1))
oxwm.key.bind({ modkey, "Control" }, "3", oxwm.tag.toggleview(2))
oxwm.key.bind({ modkey, "Control" }, "4", oxwm.tag.toggleview(3))
oxwm.key.bind({ modkey, "Control" }, "5", oxwm.tag.toggleview(4))
oxwm.key.bind({ modkey, "Control" }, "6", oxwm.tag.toggleview(5))
oxwm.key.bind({ modkey, "Control" }, "7", oxwm.tag.toggleview(6))
oxwm.key.bind({ modkey, "Control" }, "8", oxwm.tag.toggleview(7))
oxwm.key.bind({ modkey, "Control" }, "9", oxwm.tag.toggleview(8))
-- oxwm.key.bind({ modkey, "Control" }, "0", oxwm.tag.toggleview(9))
-- oxwm.key.bind({ modkey, "Control" }, "minus", oxwm.tag.toggleview(10))
-- oxwm.key.bind({ modkey, "Control" }, "equal", oxwm.tag.toggleview(11))

-- Multi tag (window on multiple tags)
-- Example: Mod+Ctrl+Shift+2 puts focused window on BOTH current tag and tag 2
oxwm.key.bind({ modkey, "Control", "Shift" }, "1", oxwm.tag.toggletag(0))
oxwm.key.bind({ modkey, "Control", "Shift" }, "2", oxwm.tag.toggletag(1))
oxwm.key.bind({ modkey, "Control", "Shift" }, "3", oxwm.tag.toggletag(2))
oxwm.key.bind({ modkey, "Control", "Shift" }, "4", oxwm.tag.toggletag(3))
oxwm.key.bind({ modkey, "Control", "Shift" }, "5", oxwm.tag.toggletag(4))
oxwm.key.bind({ modkey, "Control", "Shift" }, "6", oxwm.tag.toggletag(5))
oxwm.key.bind({ modkey, "Control", "Shift" }, "7", oxwm.tag.toggletag(6))
oxwm.key.bind({ modkey, "Control", "Shift" }, "8", oxwm.tag.toggletag(7))
oxwm.key.bind({ modkey, "Control", "Shift" }, "9", oxwm.tag.toggletag(8))
-- oxwm.key.bind({ modkey, "Control", "Shift" }, "0", oxwm.tag.toggletag(9))
-- oxwm.key.bind({ modkey, "Control", "Shift" }, "minus", oxwm.tag.toggletag(10))
-- oxwm.key.bind({ modkey, "Control", "Shift" }, "equal", oxwm.tag.toggletag(11))

-------------------------------------------------------------------------------
-- Advanced: Keychords
-------------------------------------------------------------------------------
-- Keychords allow you to bind multiple-key sequences (like Emacs or Vim)
-- Format: {{modifiers}, key1}, {{modifiers}, key2}, ...
-- Example: Press Mod4+Space, then release and press T to spawn a terminal
oxwm.key.chord({
	{ { modkey }, "Space" },
	{ {}, "T" },
}, oxwm.spawn_terminal())

end
