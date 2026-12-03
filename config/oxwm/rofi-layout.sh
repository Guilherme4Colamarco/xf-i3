#!/usr/bin/env bash
# rofi-layout.sh: menu rofi para escolher o layout do OXWM.
# Aciona os atalhos internos Mod4+Ctrl+Alt+1..6 configurados em keybinds.lua
# via XSendEvent direto na janela root do X11 (sem precisar de xdotool).
set -uo pipefail

choice=$(printf '%s\n' \
	"󰙀  Tiling       master + pilha" \
	"󰖲  Floating     janelas soltas" \
	"󰊓  Monocle      janela cheia" \
	"󰕰  Grid         grade equilibrada" \
	"󰕮  Dwindle      espiral" \
	"󰆾  Scrolling    faixa horizontal" \
	| rofi -dmenu -i -p "Layout" \
		-theme-str 'window { width: 24%; } listview { lines: 6; }') || exit 0

case "$choice" in
	*Tiling*)    key="1" ;;
	*Floating*)  key="2" ;;
	*Monocle*)   key="3" ;;
	*Grid*)      key="4" ;;
	*Dwindle*)   key="5" ;;
	*Scrolling*) key="6" ;;
	*)           exit 0 ;;
esac

python3 - "$key" <<'PY'
import ctypes, sys

class XKeyEvent(ctypes.Structure):
    _fields_ = [
        ("type", ctypes.c_int),
        ("serial", ctypes.c_ulong),
        ("send_event", ctypes.c_int),
        ("display", ctypes.c_void_p),
        ("window", ctypes.c_ulong),
        ("root", ctypes.c_ulong),
        ("subwindow", ctypes.c_ulong),
        ("time", ctypes.c_ulong),
        ("x", ctypes.c_int),
        ("y", ctypes.c_int),
        ("x_root", ctypes.c_int),
        ("y_root", ctypes.c_int),
        ("state", ctypes.c_uint),
        ("keycode", ctypes.c_uint),
        ("same_screen", ctypes.c_int),
    ]

x11 = ctypes.CDLL("libX11.so.6")
x11.XOpenDisplay.restype = ctypes.c_void_p
x11.XDefaultRootWindow.argtypes = [ctypes.c_void_p]
x11.XDefaultRootWindow.restype = ctypes.c_ulong
x11.XStringToKeysym.argtypes = [ctypes.c_char_p]
x11.XStringToKeysym.restype = ctypes.c_ulong
x11.XKeysymToKeycode.argtypes = [ctypes.c_void_p, ctypes.c_ulong]
x11.XKeysymToKeycode.restype = ctypes.c_ubyte
x11.XSendEvent.argtypes = [
    ctypes.c_void_p, ctypes.c_ulong, ctypes.c_int, ctypes.c_long, ctypes.c_void_p
]
x11.XFlush.argtypes = [ctypes.c_void_p]
x11.XCloseDisplay.argtypes = [ctypes.c_void_p]

dpy = x11.XOpenDisplay(None)
if not dpy:
    sys.exit(1)

root = x11.XDefaultRootWindow(dpy)
keysym = x11.XStringToKeysym(sys.argv[1].encode())
keycode = x11.XKeysymToKeycode(dpy, keysym)

KeyPress = 2
ControlMask = 1 << 2
Mod1Mask = 1 << 3
Mod4Mask = 1 << 6
SubstructureRedirectMask = 1 << 20

ev = XKeyEvent()
ev.type = KeyPress
ev.display = dpy
ev.window = root
ev.root = root
ev.state = Mod4Mask | ControlMask | Mod1Mask
ev.keycode = keycode
ev.same_screen = 1

x11.XSendEvent(dpy, root, 0, SubstructureRedirectMask, ctypes.byref(ev))
x11.XFlush(dpy)
x11.XCloseDisplay(dpy)
PY
