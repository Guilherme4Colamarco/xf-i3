-- Idempotent startup commands for AwesomeWM.
local awful = require("awful")

local user = os.getenv("USER") or ""

-- pgrep runs directly (argv, no shell): with `sh -c "pgrep -f X || (X) &"` the pattern
-- always matched the checking shell's own command line, so -f programs never started.
local function run_once(pgrep_args, cmd)
	local argv = { "pgrep", "-u", user }
	for _, a in ipairs(pgrep_args) do
		argv[#argv + 1] = a
	end
	awful.spawn.easy_async(argv, function(_, _, _, code)
		if code ~= 0 then
			awful.spawn.with_shell(cmd)
		end
	end)
end

-- pgrep -x compares the kernel comm name (max 15 chars); longer names need run_once_match
local function run_once_exact(proc, cmd)
	run_once({ "-x", proc }, cmd)
end

local function run_once_match(pattern, cmd)
	run_once({ "-f", pattern }, cmd)
end

-- Monitor: 1920x1080 @ 165 Hz
awful.spawn.with_shell("xrandr | grep -q '^DP-0 connected' && xrandr --output DP-0 --mode 1920x1080 --rate 165 --primary")

-- XFCE settings daemon (GTK theme, DPI, fonts)
run_once_exact("xfsettingsd", "xfsettingsd")

-- Compositor (picom via rice-picom)
run_once_exact("picom", "rice-picom")

-- Generate iris palette cache if missing (wallpaper itself is drawn natively by gears.wallpaper)
local cache_palette = (os.getenv("HOME") or "") .. "/.cache/iris/awesome-colors.lua"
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
run_once_match("(^|/)solaar( |$)", "solaar -w hide")

-- Lock screen daemon ("Bloquear" / suspend use xfce4-screensaver-command --lock)
run_once_match("(^|/)xfce4-screensaver( |$)", "xfce4-screensaver")

-- Caffeine: inhibit screen lock/DPMS by default
awful.spawn.with_shell("caffeine on")
