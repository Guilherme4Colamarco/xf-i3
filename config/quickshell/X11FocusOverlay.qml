import QtQuick
import Quickshell
import Quickshell.I3
import Quickshell.X11

// Request X11 keyboard focus without changing i3's focused container or fullscreen state.
XPanelWindow {
    id: win

    property var spec

    screen: Backend.isI3
        ? (Quickshell.screens.find(candidate => candidate.name === I3.focusedMonitor?.name) || null)
        : null

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    aboveWindows: true
    focusable: true

    onWindowConnected: {
        win._backingWindow.title = "quickshell-popup";
        win._backingWindow.flags |= Qt.X11BypassWindowManagerHint;
    }

    onBackingWindowVisibleChanged: {
        if (backingWindowVisible)
            win._backingWindow.requestActivate();
    }

    Connections {
        target: Backend.isI3 ? I3 : null
        function onFocusedWorkspaceChanged() { Backend.closeAllPopups(); }
    }

    Loader {
        anchors.fill: parent
        sourceComponent: spec.content
    }
}
