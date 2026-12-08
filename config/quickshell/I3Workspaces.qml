import QtQuick
import Quickshell.I3

Column {
    id: root

    property string screenName: ""

    spacing: 4

    // The dynamic workspace helper can rename and remove a workspace in one burst.
    Connections {
        target: I3
        function onRawEvent(event) {
            if (event.type === "workspace" && JSON.parse(event.data).change === "rename")
                refreshAfterRename.restart();
        }
    }

    Timer {
        id: refreshAfterRename
        interval: 40
        onTriggered: I3.refreshWorkspaces()
    }

    Repeater {
        model: I3.workspaces.values.filter(ws => !ws.monitor || ws.monitor.name === root.screenName)

        delegate: PillButton {
            id: wsBtn
            required property var modelData

            readonly property bool isActive: Boolean(modelData.focused)
            readonly property bool isUrgent: Boolean(modelData.urgent)

            height: 34
            active: isActive || isUrgent
            activeBorder: isUrgent ? Theme.signal : Theme.accent
            normalColor: Theme.surfaceRaised
            hoverColor: Theme.hoverBg
            ledColor: isUrgent ? Theme.signal : (isActive ? Theme.accent : "transparent")

            onLeftClicked: modelData.activate()
            onRightClicked: I3.dispatch("move container to workspace " + modelData.name)
            onWheelUp: I3.dispatch("workspace prev_on_output")
            onWheelDown: I3.dispatch("workspace next_on_output")

            Rectangle {
                visible: wsBtn.isActive || wsBtn.isUrgent
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 4
                width: 3
                height: 14
                radius: 1.5
                color: wsBtn.isUrgent ? Theme.signal : Theme.accent
            }

            Text {
                anchors.centerIn: parent
                text: modelData.name.replace(/:.*$/, "")
                font.family: Theme.displayFont
                font.bold: true
                font.pixelSize: 15
                color: wsBtn.isUrgent ? Theme.signal : (wsBtn.isActive ? Theme.accent : Theme.fg)
            }
        }
    }
}
