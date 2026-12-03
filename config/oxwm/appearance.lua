-- OXWM layouts, borders, gaps and floating position.
-- Loaded by config.lua via require().
return function(colors)

-- Set custom symbols for layouts (displayed in the status bar)
-- Available layouts: "tiling", "normie" (floating), "grid", "monocle", "tabbed", "dwindle"
oxwm.set_layout_symbol("tiling", "󰙀")
oxwm.set_layout_symbol("normie", "󰖲")
oxwm.set_layout_symbol("tabbed", "󰓩")
oxwm.set_layout_symbol("grid", "󰕰")
oxwm.set_layout_symbol("monocle", "󰊓")
oxwm.set_layout_symbol("dwindle", "󰕮")
oxwm.set_layout_symbol("scrolling", "󰆾")

-- Example: bind dwindle (fibonacci) layout
-- oxwm.key.bind({ modkey }, "R", oxwm.layout.set("dwindle"))

-- Set default layout of specific tag (tag_index, layout_name)
-- Unset value uses oxwm.set_layout value
-- oxwm.set_tag_layout(1, "grid")

-- Scrolling layout: windows sit side by side in an infinite strip (like niri)
-- Widths at or below 1 are a proportion of the screen, larger values are pixels
-- oxwm.scroll.set_default_width(0.5)
-- oxwm.scroll.set_width_presets({ 1 / 3, 1 / 2, 2 / 3 })
-- Three-finger touchpad swipes scroll the strip and snap to the nearest window
-- Off by default. Uncomment this to enable trackpad gestures
-- (needs libinput at build time and read access to /dev/input, usually the "input" group)
-- oxwm.scroll.set_gesture_enabled(true)
-- oxwm.scroll.set_gesture_fingers(3)
-- oxwm.scroll.set_gesture_speed(2.0)
-- oxwm.scroll.set_gesture_natural(false)
-- Minimap of the strip in the bar (one box per window, focused highlighted)
-- oxwm.scroll.set_indicator(true)
-- oxwm.scroll.set_indicator_width(0) -- pixels, 0 = 4x bar height

-- Set the default attach method, similar to the patches from dwm
-- Available methods: "aside" (default), "top", "bottom", "above", "below"
-- For example "above" makes new clients appear above the currently selected one
oxwm.set_attach_method("aside")

-- Border configuration

-- Width in pixels
oxwm.border.set_width(3)
-- Color of focused window border
oxwm.border.set_focused_color(colors.blue)
-- Color of unfocused window borders
oxwm.border.set_unfocused_color(colors.grey)

-- Where floating windows spawn: "top-left", "top-center", "top-right",
-- "center-left", "center", "center-right", "bottom-left", "bottom-center", "bottom-right"
oxwm.set_floating_position("center")

-- Smart Enabled = No border if 1 window
oxwm.gaps.set_smart(true)
-- Inner gaps (horizontal, vertical) in pixels
oxwm.gaps.set_inner(5, 5)
-- Outer gaps (horizontal, vertical) in pixels
oxwm.gaps.set_outer(10, 10)
end
