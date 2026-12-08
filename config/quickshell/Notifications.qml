import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

Scope {
    id: root

    NotificationServer {
        id: server

        keepOnReload: false
        actionsSupported: true
        bodySupported: true
        bodyMarkupSupported: false
        imageSupported: true
        persistenceSupported: false

        onNotification: notif => {
            notif.tracked = true;
        }
    }

    // Wait until the server is watching the D-Bus name before releasing it.
    Process {
        id: notificationHandoff
        command: ["sh", "-c", `
            owner=$(LC_ALL=C busctl --user status org.freedesktop.Notifications 2>/dev/null) || exit 0
            pid=$(printf '%s\\n' "$owner" | sed -n 's/^PID=\\([0-9][0-9]*\\)$/\\1/p')
            [ -n "$pid" ] && printf '%s\\n' "$owner" | grep -qx 'Comm=xfce4-notifyd' || exit 0

            if [ "$(systemctl --user show -p MainPID --value xfce4-notifyd.service)" = "$pid" ]; then
                systemctl --user stop xfce4-notifyd.service
            else
                kill "$pid"
            fi
        `]
    }

    Component.onCompleted: {
        if (Backend.isI3)
            notificationHandoff.running = true;
    }

    IpcHandler {
        target: "notifications"

        function dismissAll(): void {
            var list = server.trackedNotifications.values.slice();
            for (var i = 0; i < list.length; i++)
                list[i].dismiss();
        }
    }

    OverlayPanel {
        shown: server.trackedNotifications.values.length > 0
        layerNamespace: "notifications"
        anchorBottom: false
        anchorLeft: false
        panelWidth: 444
        maxHeight: 920

        Item {
            implicitWidth: 444
            implicitHeight: notifCol.implicitHeight + 24

        Column {
            id: notifCol

            anchors {
                top: parent.top
                right: parent.right
                topMargin: 12
                rightMargin: 12
            }
            width: 420
            spacing: 10

            Repeater {
                model: server.trackedNotifications.values.slice(-5).reverse()

                delegate: TactileSurface {
                    id: card

                    required property var modelData

                    readonly property bool isCritical: card.modelData.urgency === NotificationUrgency.Critical
                    readonly property bool isLow: card.modelData.urgency === NotificationUrgency.Low
                    readonly property color urgencyColor: isCritical ? Theme.signal : (isLow ? Theme.dim : Theme.accent)

                    variant: "chassis"
                    width: 420
                    implicitHeight: cardLayout.implicitHeight + 26
                    radius: 10
                    fillColor: Theme.bg
                    borderColor: isCritical ? Theme.signal : Theme.borderSubtle

                    Timer {
                        interval: card.modelData.expireTimeout > 0
                            ? Math.round(card.modelData.expireTimeout * 1000)
                            : 6000
                        running: !card.isCritical && !cardMouse.containsMouse
                        repeat: false
                        onTriggered: card.modelData.expire()
                    }

                    MouseArea {
                        id: cardMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor

                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton) {
                                var list = server.trackedNotifications.values.slice();
                                for (var i = 0; i < list.length; i++)
                                    list[i].dismiss();
                            } else {
                                card.modelData.dismiss();
                            }
                        }
                    }

                    // Left hardware urgency strip
                    Rectangle {
                        anchors {
                            left: parent.left
                            top: parent.top
                            bottom: parent.bottom
                            leftMargin: 10
                            topMargin: 13
                            bottomMargin: 13
                        }
                        width: 3
                        radius: 1.5
                        color: card.urgencyColor
                    }

                    RowLayout {
                        id: cardLayout

                        anchors {
                            left: parent.left
                            right: parent.right
                            top: parent.top
                            leftMargin: 22
                            rightMargin: 14
                            topMargin: 13
                        }
                        spacing: 12

                        TactileSurface {
                            variant: "recessed"
                            Layout.preferredWidth: 50
                            Layout.preferredHeight: 50
                            Layout.alignment: Qt.AlignTop
                            visible: iconImg.status === Image.Ready
                            radius: 7

                            Image {
                                id: iconImg
                                anchors.fill: parent
                                anchors.margins: 4
                                fillMode: Image.PreserveAspectFit
                                asynchronous: true
                                sourceSize.width: 64
                                sourceSize.height: 64
                                source: card.modelData.image !== ""
                                    ? card.modelData.image
                                    : (card.modelData.appIcon !== "" ? Quickshell.iconPath(card.modelData.appIcon, true) : "")
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Rectangle {
                                    width: 6
                                    height: 6
                                    radius: 3
                                    color: card.urgencyColor
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: (card.modelData.appName || "NOTIFICAÇÃO").toUpperCase()
                                    font.family: Theme.monoFont
                                    font.bold: true
                                    font.pixelSize: 10
                                    font.letterSpacing: 0.8
                                    color: card.isCritical ? Theme.signal : Theme.dim
                                    elide: Text.ElideRight
                                }

                                TactileSurface {
                                    width: 22
                                    height: 22
                                    radius: 5
                                    pressed: closeMouse.pressed
                                    fillColor: closeMouse.containsMouse ? Theme.hoverBg : Theme.surfaceRaised

                                    Text {
                                        anchors.centerIn: parent
                                        text: "✕"
                                        font.family: Theme.monoFont
                                        font.pixelSize: 10
                                        color: closeMouse.containsMouse ? Theme.fg : Theme.dim
                                    }

                                    MouseArea {
                                        id: closeMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: card.modelData.dismiss()
                                    }
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                text: card.modelData.summary || ""
                                font.family: Theme.uiFont
                                font.bold: true
                                font.pixelSize: 14
                                color: Theme.fg
                                wrapMode: Text.Wrap
                                maximumLineCount: 2
                                elide: Text.ElideRight
                            }

                            Text {
                                Layout.fillWidth: true
                                visible: (card.modelData.body || "") !== ""
                                text: card.modelData.body || ""
                                font.family: Theme.uiFont
                                font.pixelSize: 13
                                color: Qt.alpha(Theme.fg, 0.84)
                                wrapMode: Text.Wrap
                                maximumLineCount: 4
                                elide: Text.ElideRight
                            }

                            Flow {
                                Layout.fillWidth: true
                                Layout.topMargin: 4
                                visible: card.modelData.actions && card.modelData.actions.length > 0
                                spacing: 6

                                Repeater {
                                    model: card.modelData.actions || []

                                    delegate: TactileSurface {
                                        required property var modelData

                                        implicitWidth: actionLabel.implicitWidth + 20
                                        implicitHeight: 26
                                        radius: 6
                                        pressed: actionMouse.pressed
                                        fillColor: actionMouse.containsMouse ? Theme.hoverBg : Theme.surfaceRaised

                                        Text {
                                            id: actionLabel
                                            anchors.centerIn: parent
                                            text: modelData.text || ""
                                            font.family: Theme.uiFont
                                            font.weight: Font.Medium
                                            font.pixelSize: 12
                                            color: Theme.fg
                                        }

                                        MouseArea {
                                            id: actionMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: modelData.invoke()
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        }
    }
}
