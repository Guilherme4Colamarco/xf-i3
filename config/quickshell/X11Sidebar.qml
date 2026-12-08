import QtQuick
import Quickshell
import Quickshell.X11

// Keep the sidebar outside i3's dock containers and floating size limits.
XPanelWindow {
    id: root

    visible: Backend.sidebarVisible
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    aboveWindows: true
    focusable: false

    onWindowConnected: {
        root._backingWindow.title = "quickshell-sidebar";
        root._backingWindow.flags |= Qt.X11BypassWindowManagerHint;
    }

    anchors {
        left: true
        top: true
        bottom: true
    }

    // Match i3's gap in native pixels without losing the screen's full height.
    implicitWidth: Math.round((Theme.sidebarWidth + 6) / devicePixelRatio)

    Item {
        width: parent.width * root.devicePixelRatio
        height: parent.height * root.devicePixelRatio
        transformOrigin: Item.TopLeft
        scale: 1 / root.devicePixelRatio

        SidebarBody {
            hostWindow: root
            screen: root.screen
        }
    }
}
