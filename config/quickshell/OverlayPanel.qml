import QtQuick
import Quickshell

// Platform-neutral overlay: picks WaylandOverlay (layer-shell) or X11Overlay.
// Usage: OverlayPanel { shown: ...; grabKeyboard: true; Item { anchors.fill: parent; ... } }
Scope {
    id: panel

    property bool shown: false
    property bool grabKeyboard: false
    property string layerNamespace: "quickshell-popup"

    property bool anchorTop: true
    property bool anchorBottom: true
    property bool anchorLeft: true
    property bool anchorRight: true

    property int marginTop: 0
    property int marginBottom: 0
    property int marginLeft: 0
    property int marginRight: 0

    // 0 = size from anchors / content implicit size
    property int panelWidth: 0
    property int panelHeight: 0
    property int maxHeight: 100000

    default property Component content

    LazyLoader {
        active: panel.shown && Backend.isWayland
        WaylandOverlay { spec: panel }
    }

    LazyLoader {
        active: panel.shown && !Backend.isWayland && !panel.grabKeyboard
        X11Overlay { spec: panel }
    }

    LazyLoader {
        active: panel.shown && !Backend.isWayland && panel.grabKeyboard
        X11FocusOverlay { spec: panel }
    }
}
