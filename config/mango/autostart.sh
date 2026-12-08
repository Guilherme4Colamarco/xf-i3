#!/bin/sh
# mango autostart (run once by exec_once in config.conf).
# Every program is guarded, so a missing package never blocks the session.
has() { command -v "$1" >/dev/null 2>&1; }
iris="$HOME/.cache/iris"

# let portals and systemd --user see the Wayland session
dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE DISPLAY QT_FONT_DPI

# XWayland apps: same text DPI as the X11 session (xsettings Xft/DPI 125)
[ -n "$DISPLAY" ] && has xrdb && printf 'Xft.dpi: 125\n' | xrdb -merge

# wallpaper: awww keeps the last image; fall back to the iris wallpaper
wall=$(cat "$iris/wallpaper" 2>/dev/null)
if has awww-daemon; then
    awww-daemon &
    sleep 0.5
    awww restore 2>/dev/null || { [ -f "$wall" ] && awww img "$wall"; }
elif has swaybg && [ -f "$wall" ]; then
    swaybg -m fill -i "$wall" &
fi

if has quickshell; then
    quickshell &
else
    if has mangobar; then mangobar & elif has waybar; then waybar & fi
    has mako && mako -c "$iris/mako" &
fi
has nm-applet && nm-applet --indicator &
[ -x /usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1 ] && /usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1 &
has thunar && thunar --daemon &
has wl-paste && has cliphist && wl-paste --watch cliphist store &
has solaar && solaar -w hide &
