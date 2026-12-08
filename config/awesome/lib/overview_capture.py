#!/usr/bin/env python3
"""Capture small X11 previews without selecting their workspaces."""

import base64
import signal
import sys
import time
from contextlib import contextmanager

from PIL import Image
from Xlib import X, display, error


@contextmanager
def server_transaction(connection):
    connection.grab_server()
    try:
        yield
    finally:
        connection.ungrab_server()
        connection.sync()


def desktop(window, atom):
    prop = window.get_full_property(atom, X.AnyPropertyType)
    return int(prop.value[0]) if prop is not None and len(prop.value) else None


def capture(connection, window_ids):
    root = connection.screen().root
    current_desktop = connection.intern_atom("_NET_CURRENT_DESKTOP")
    window_desktop = connection.intern_atom("_NET_WM_DESKTOP")
    parked = []
    frames = {}
    try:
        with server_transaction(connection):
            for window_id in window_ids:
                try:
                    window = connection.create_resource_object("window", window_id)
                    frame = window.query_tree().parent
                    if frame == root or frame.query_tree().parent != root:
                        continue
                    state = frame.get_attributes().map_state
                    if state == X.IsUnmapped and window.get_attributes().map_state == X.IsUnviewable:
                        geometry = frame.get_geometry()
                        # Leave the workspace and the client's own geometry alone.
                        # An off-screen frame still gives XComposite a drawable.
                        x = -geometry.width - 2 * geometry.border_width - 4
                        y = -geometry.height - 2 * geometry.border_width - 4
                        parked.append((window, frame, geometry, x, y, desktop(root, current_desktop)))
                        frame.configure(x=x, y=y)
                        frame.map()
                    elif state != X.IsViewable:
                        continue
                    frames[window_id] = frame
                except error.XError:
                    continue

        if parked:
            # Newly viewable clients need a chance to process their expose events.
            time.sleep(0.18)

        for window_id, frame in frames.items():
            try:
                image = read_pixmap(connection, frame)
                if image is not None:
                    yield window_id, image
            except error.XError:
                continue
    finally:
        with server_transaction(connection):
            for window, frame, geometry, x, y, previous in parked:
                try:
                    current = frame.get_geometry()
                    if (current.x, current.y) != (x, y):
                        continue  # The window manager has already repositioned it.
                    active = desktop(root, current_desktop)
                    window_area = desktop(window, window_desktop)
                    if active == previous or active != window_area:
                        frame.unmap()
                    frame.configure(x=geometry.x, y=geometry.y)
                except error.XError:
                    continue


def read_pixmap(connection, frame):
    # A pixmap remains valid even when a client is unmapped during capture.
    pixmap = frame.composite_name_window_pixmap(onerror=error.CatchError())
    try:
        geo = pixmap.get_geometry()
        width, height = geo.width, geo.height
        if geo.depth not in (24, 32) or not (0 < width * height <= 16_777_216):
            return None
        raw = pixmap.get_image(0, 0, width, height, X.ZPixmap, 0xFFFFFFFF)
        if raw is None or len(raw.data) != width * height * 4:
            return None
        source_format = "BGRX" if connection.display.info.image_byte_order == X.LSBFirst else "XRGB"
        image = Image.frombytes("RGB", (width, height), raw.data, "raw", source_format)
        # Some applications leave an empty buffer when they are obscured.
        if all(low == high == 0 for low, high in image.getextrema()):
            return None
        image.thumbnail((480, 360))
        return image
    finally:
        pixmap.free(onerror=error.CatchError())


def main():
    try:
        connection = display.Display()
    except error.DisplayError:
        return
    try:
        if not connection.has_extension("Composite"):
            return
        connection.composite_query_version()
        output_format = "BGRX" if sys.byteorder == "little" else "XRGB"
        windows = [int(window_id) for window_id in sys.argv[1:7]]
        # Finish restoring frame geometry before writing to the pipe.
        for window_id, image in list(capture(connection, windows)):
            pixels = base64.b64encode(image.tobytes("raw", output_format)).decode("ascii")
            print(window_id, image.width, image.height, pixels, sep="\t")
    finally:
        connection.close()


if __name__ == "__main__":
    # SIGTERM can arrive while frames are parked. Unwind the capture's finally block.
    def stop(_signum, _frame):
        raise SystemExit(0)

    signal.signal(signal.SIGTERM, stop)
    main()
