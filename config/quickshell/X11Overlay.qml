import QtQuick
import Quickshell
import Quickshell.X11

// X11 (i3) overlay window. No Wayland attached properties here.
XPanelWindow {
    id: win

    property var spec

    anchors {
        top: spec.anchorTop
        bottom: spec.anchorBottom
        left: spec.anchorLeft
        right: spec.anchorRight
    }

    margins {
        top: spec.marginTop
        bottom: spec.marginBottom
        left: spec.marginLeft
        right: spec.marginRight
    }

    implicitWidth: spec.panelWidth > 0 ? spec.panelWidth : (body.item ? Math.max(1, body.item.implicitWidth) : 1)
    implicitHeight: spec.panelHeight > 0 ? spec.panelHeight : (body.item ? Math.max(1, Math.min(spec.maxHeight, body.item.implicitHeight)) : 1)
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    aboveWindows: true
    focusable: false
    // Keep notification and OSD geometry out of i3's dock containers.
    onWindowConnected: {
        win._backingWindow.title = "quickshell-overlay";
        win._backingWindow.flags |= Qt.X11BypassWindowManagerHint;
    }

    Loader {
        id: body
        anchors.fill: parent
        sourceComponent: spec.content
    }
}
