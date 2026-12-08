import QtQuick
import Quickshell
import Quickshell.I3
import Quickshell.Io

ShellRoot {
    // i3 only reserves dock space on the top and bottom edges.
    function syncI3SidebarGap() {
        if (Backend.isI3)
            I3.dispatch("gaps left all set " + (Backend.sidebarVisible ? Theme.sidebarWidth + 6 : 0));
    }

    Component.onCompleted: syncI3SidebarGap()

    Connections {
        target: Backend
        function onSidebarVisibleChanged() { syncI3SidebarGap(); }
    }

    Connections {
        target: Backend.isI3 ? I3 : null
        function onConnected() { syncI3SidebarGap(); }
        function onRawEvent(event) {
            if (event.type === "workspace" && JSON.parse(event.data).change === "reload")
                syncI3SidebarGap();
        }
    }

    IpcHandler {
        target: "sidebar"

        function toggle(): void {
            Backend.toggleSidebar();
        }
    }

    Variants {
        model: Quickshell.screens
        Sidebar {}
    }

    LazyLoader {
        active: Backend.isMango || Backend.isI3
        source: "Notifications.qml"
    }

    ClipboardPopup {}
    WallpaperPopup {}
    LauncherPopup {}
    PowerPopup {}
    LayoutPopup {}
    KeybindsPopup {}
    QuickControlsPopup {}
    Osd {}
}
