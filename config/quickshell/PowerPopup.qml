import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Scope {
    id: root

    property int selectedIndex: 0

    readonly property var actions: [
        { id: "lock", key: "X", label: "Bloquear", icon: "󰌾", danger: false },
        { id: "suspend", key: "S", label: "Suspender", icon: "󰤄", danger: false },
        { id: "logout", key: "E", label: "Sair", icon: "󰍃", danger: false },
        { id: "reboot", key: "R", label: "Reiniciar", icon: "󰜉", danger: true },
        { id: "poweroff", key: "P", label: "Desligar", icon: "⏻", danger: true }
    ]

    function triggerAction(actionId) {
        Backend.closePower();
        if (actionId === "lock")
            Backend.lockSession();
        else if (actionId === "suspend")
            Backend.suspendSession();
        else if (actionId === "logout")
            Backend.logoutSession();
        else if (actionId === "reboot")
            Backend.rebootSession();
        else if (actionId === "poweroff")
            Backend.poweroffSession();
    }

    Connections {
        target: Backend
        function onPowerOpenChanged() {
            if (Backend.powerOpen)
                root.selectedIndex = 0;
        }
    }

    IpcHandler {
        target: "power"

        function toggle(): void { Backend.togglePower(); }
        function open(): void { Backend.openPowerPopup(); }
        function close(): void { Backend.closePower(); }
    }

    OverlayPanel {
        shown: Backend.powerOpen
        grabKeyboard: true

        Item {
            anchors.fill: parent

            Component.onCompleted: {
                Qt.callLater(function() {
                    keyScope.forceActiveFocus();
                });
            }

            Timer {
                interval: 40
                running: true
                repeat: false
                onTriggered: keyScope.forceActiveFocus()
            }

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.45)

            MouseArea {
                anchors.fill: parent
                onClicked: Backend.closePower()
            }
        }

        TactileSurface {
            id: chassis
            anchors.centerIn: parent
            variant: "chassis"
            width: 580
            height: 224
            radius: Theme.chassisRadius
            fillColor: Theme.bg
            borderColor: Theme.borderSubtle

            MouseArea {
                anchors.fill: parent
            }

            Item {
                id: keyScope
                anchors.fill: parent
                focus: true

                Keys.onEscapePressed: Backend.closePower()
                Keys.onLeftPressed: root.selectedIndex = (root.selectedIndex - 1 + root.actions.length) % root.actions.length
                Keys.onRightPressed: root.selectedIndex = (root.selectedIndex + 1) % root.actions.length
                Keys.onReturnPressed: root.triggerAction(root.actions[root.selectedIndex].id)
                Keys.onEnterPressed: root.triggerAction(root.actions[root.selectedIndex].id)
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_H) {
                        root.selectedIndex = (root.selectedIndex - 1 + root.actions.length) % root.actions.length;
                        event.accepted = true;
                    } else if (event.key === Qt.Key_L) {
                        root.selectedIndex = (root.selectedIndex + 1) % root.actions.length;
                        event.accepted = true;
                    } else if (event.key === Qt.Key_X) {
                        root.triggerAction("lock");
                        event.accepted = true;
                    } else if (event.key === Qt.Key_S) {
                        root.triggerAction("suspend");
                        event.accepted = true;
                    } else if (event.key === Qt.Key_E) {
                        root.triggerAction("logout");
                        event.accepted = true;
                    } else if (event.key === Qt.Key_R) {
                        root.triggerAction("reboot");
                        event.accepted = true;
                    } else if (event.key === Qt.Key_P) {
                        root.triggerAction("poweroff");
                        event.accepted = true;
                    }
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 18
                    spacing: 14

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Rectangle {
                            width: 8
                            height: 8
                            radius: 4
                            color: Theme.signal
                        }

                        Text {
                            text: "SESSÃO // ENERGIA"
                            font.family: Theme.displayFont
                            font.bold: true
                            font.pixelSize: 17
                            font.letterSpacing: 1.0
                            color: Theme.fg
                        }

                        Item { Layout.fillWidth: true }

                        TactileSurface {
                            width: 28
                            height: 28
                            radius: Theme.keyRadius
                            pressed: closeBtnMouse.pressed
                            fillColor: closeBtnMouse.containsMouse ? Theme.hoverBg : Theme.surfaceRaised

                            Text {
                                anchors.centerIn: parent
                                text: "✕"
                                font.family: Theme.monoFont
                                font.pixelSize: 11
                                color: Theme.fg
                            }

                            MouseArea {
                                id: closeBtnMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Backend.closePower()
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 10

                        Repeater {
                            model: root.actions

                            delegate: TactileSurface {
                                id: actionCard
                                required property var modelData
                                required property int index

                                readonly property bool isSelected: index === root.selectedIndex
                                readonly property bool isPoweroff: modelData.id === "poweroff"

                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: 9
                                variant: isSelected ? "raised" : "chassis"
                                pressed: cardMouse.pressed
                                fillColor: isPoweroff
                                    ? (isSelected || cardMouse.containsMouse ? Theme.powerHoverBg : Theme.powerBg)
                                    : (isSelected || cardMouse.containsMouse ? Theme.surfaceRaised : Theme.surface)
                                borderColor: isSelected
                                    ? (modelData.danger ? Theme.signal : Theme.accent)
                                    : Theme.borderSubtle

                                Column {
                                    anchors.centerIn: parent
                                    spacing: 6

                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: actionCard.modelData.icon
                                        font.family: Theme.iconFont
                                        font.pixelSize: 24
                                        color: actionCard.modelData.danger
                                            ? Theme.signal
                                            : (actionCard.isSelected ? Theme.accent : Theme.fg)
                                    }

                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: actionCard.modelData.label
                                        font.family: Theme.uiFont
                                        font.weight: Font.DemiBold
                                        font.pixelSize: 13
                                        color: Theme.fg
                                    }

                                    TactileSurface {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        variant: "recessed"
                                        width: 24
                                        height: 18
                                        radius: 4

                                        Text {
                                            anchors.centerIn: parent
                                            text: actionCard.modelData.key
                                            font.family: Theme.monoFont
                                            font.bold: true
                                            font.pixelSize: 10
                                            color: actionCard.modelData.danger ? Theme.signal : Theme.dim
                                        }
                                    }
                                }

                                MouseArea {
                                    id: cardMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onEntered: root.selectedIndex = actionCard.index
                                    onClicked: root.triggerAction(actionCard.modelData.id)
                                }
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: "← → NAVEGAR  ·  ENTER CONFIRMAR  ·  TECLA DIRETA  ·  ESC FECHAR"
                        font.family: Theme.monoFont
                        font.pixelSize: 10
                        color: Theme.dim
                    }
                }
            }
        }
        }
    }
}
