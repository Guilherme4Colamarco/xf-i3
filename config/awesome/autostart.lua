-- Idempotent startup commands for AwesomeWM (matching oxwm/autostart.lua).
local awful = require("awful")

local function run_once_exact(proc, cmd)
	awful.spawn.with_shell(string.format(
		"pgrep -u \"$USER\" -x %q >/dev/null || (%s) &",
		proc,
		cmd
	))
end

local function run_once_match(pattern, cmd)
	awful.spawn.with_shell(string.format(
		"pgrep -u \"$USER\" -f %q >/dev/null || (%s) &",
		pattern,
		cmd
	))
end

-- Monitor: 1920x1080 @ 165 Hz
awful.spawn.with_shell("xrandr --output DP-0 --mode 1920x1080 --rate 165 --primary")

-- XFCE settings daemon (GTK theme, DPI, fonts)
run_once_exact("xfsettingsd", "xfsettingsd")

-- Compositor (picom via rice-picom)
run_once_exact("picom", "rice-picom")

-- Generate iris palette cache if missing (wallpaper itself is drawn natively by gears.wallpaper)
local cache_palette = (os.getenv("HOME") or "") .. "/.cache/iris/oxwm-colors.lua"
local f = io.open(cache_palette, "r")
if f then
	f:close()
else
	awful.spawn.with_shell("iris-wall --restore")
end

-- Network applet, polkit agent, Thunar daemon, clipboard history
run_once_exact("nm-applet", "nm-applet")
run_once_match("polkit-gnome-authentication-agent-1", "/usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1")
run_once_match("thunar --daemon", "thunar --daemon")
run_once_exact("xfce4-clipman", "xfce4-clipman")
