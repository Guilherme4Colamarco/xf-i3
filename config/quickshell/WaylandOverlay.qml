import QtQuick
import Quickshell
import Quickshell.Wayland

// Wayland-only overlay window. The only file allowed to touch WlrLayershell;
// it is never instantiated on X11 (see OverlayPanel.qml).
PanelWindow {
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

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: spec.layerNamespace
    WlrLayershell.keyboardFocus: spec.grabKeyboard ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    Loader {
        id: body
        anchors.fill: parent
        sourceComponent: spec.content
    }
}
