"""Return X11 keyboard focus to i3's active app when a shell menu closes."""

from Xlib import X, Xatom, Xutil
from Xlib.display import Display
from Xlib.error import BadMatch, BadWindow, DisplayConnectionError
from Xlib.protocol.event import ClientMessage


def get_window_id(root, display, name):
    prop = root.get_full_property(display.intern_atom(name), Xatom.WINDOW)
    return prop.value[0] if prop is not None and len(prop.value) else X.NONE


def restore_focus(display):
    root = display.screen().root
    wm_window_id = get_window_id(root, display, "_NET_SUPPORTING_WM_CHECK")
    active_id = get_window_id(root, display, "_NET_ACTIVE_WINDOW")
    focus = display.get_input_focus().focus

    # Skip the restore when an app or a newer shell menu already has focus.
    if getattr(focus, "id", focus) not in (X.NONE, X.PointerRoot, root.id, wm_window_id):
        return
    if active_id in (X.NONE, root.id, wm_window_id):
        return

    app = display.create_resource_object("window", active_id)
    if app.get_attributes().map_state != X.IsViewable:
        return

    hints = app.get_wm_hints()
    if hints and hints.flags & Xutil.InputHint and not hints.input:
        take_focus = display.intern_atom("WM_TAKE_FOCUS")
        if take_focus in (app.get_wm_protocols() or ()):
            app.send_event(ClientMessage(
                window=app,
                client_type=display.intern_atom("WM_PROTOCOLS"),
                data=(32, [take_focus, X.CurrentTime, 0, 0, 0]),
            ))
    else:
        app.set_input_focus(X.RevertToPointerRoot, X.CurrentTime)
    display.sync()


if __name__ == "__main__":
    try:
        restore_focus(Display())
    except (BadMatch, BadWindow, DisplayConnectionError):
        # The app or the X11 session may disappear while the menu closes.
        pass
