import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Scope {
    id: root

    property int calYear: (new Date()).getFullYear()
    property int calMonth: (new Date()).getMonth()

    readonly property var monthNames: [
        "JAN", "FEV", "MAR", "ABR", "MAI", "JUN",
        "JUL", "AGO", "SET", "OUT", "NOV", "DEZ"
    ]

    readonly property var dayCells: {
        var first = new Date(root.calYear, root.calMonth, 1);
        var startDow = first.getDay();
        var daysInMonth = new Date(root.calYear, root.calMonth + 1, 0).getDate();
        var now = new Date();
        var isCurrentMonth = (now.getFullYear() === root.calYear && now.getMonth() === root.calMonth);
        var today = now.getDate();

        var cells = [];
        for (var i = 0; i < startDow; i++)
            cells.push({ day: "", isToday: false });
        for (var d = 1; d <= daysInMonth; d++)
            cells.push({ day: String(d), isToday: isCurrentMonth && d === today });
        while (cells.length % 7 !== 0)
            cells.push({ day: "", isToday: false });
        return cells;
    }

    function stepMonth(delta) {
        var m = root.calMonth + delta;
        var y = root.calYear;
        if (m < 0) {
            m = 11;
            y -= 1;
        } else if (m > 11) {
            m = 0;
            y += 1;
        }
        root.calMonth = m;
        root.calYear = y;
    }

    Connections {
        target: Backend
        function onControlsOpenChanged() {
            if (Backend.controlsOpen) {
                var now = new Date();
                root.calYear = now.getFullYear();
                root.calMonth = now.getMonth();
                Backend.refreshAll();
            }
        }
    }

    IpcHandler {
        target: "controls"

        function toggle(): void { Backend.toggleControls(); }
        function open(): void { Backend.openControlsPopup(); }
        function close(): void { Backend.closeControls(); }
    }

    OverlayPanel {
        shown: Backend.controlsOpen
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

        MouseArea {
            anchors.fill: parent
            onClicked: Backend.closeControls()
        }

        TactileSurface {
            id: panelCard
            variant: "chassis"
            width: 316
            implicitHeight: mainCol.implicitHeight + 28
            radius: Theme.chassisRadius
            fillColor: Theme.bg
            borderColor: Theme.borderSubtle

            anchors {
                left: !Backend.isI3 || IslandSettings.side === "left" ? parent.left : undefined
                right: Backend.isI3 && IslandSettings.side === "right" ? parent.right : undefined
                bottom: parent.bottom
                leftMargin: Backend.isI3 ? IslandSettings.width + 18 : Theme.sidebarWidth + 12
                rightMargin: IslandSettings.width + 18
                bottomMargin: 10
            }

            MouseArea {
                anchors.fill: parent
            }

            Item {
                id: keyScope
                anchors.fill: parent
                focus: true
                Keys.onEscapePressed: Backend.closeControls()

                ColumnLayout {
                    id: mainCol
                    anchors {
                        left: parent.left
                        right: parent.right
                        top: parent.top
                        margins: 14
                    }
                    spacing: 12

                    // ── 1. Calendar ──
                    TactileSurface {
                        variant: "chassis"
                        Layout.fillWidth: true
                        implicitHeight: calCol.implicitHeight + 20
                        radius: 9
                        fillColor: Theme.surface

                        ColumnLayout {
                            id: calCol
                            anchors {
                                left: parent.left
                                right: parent.right
                                top: parent.top
                                margins: 10
                            }
                            spacing: 8

                            RowLayout {
                                Layout.fillWidth: true

                                Text {
                                    text: root.monthNames[root.calMonth] + " // " + root.calYear
                                    font.family: Theme.displayFont
                                    font.bold: true
                                    font.pixelSize: 15
                                    color: Theme.fg
                                }

                                Item { Layout.fillWidth: true }

                                TactileSurface {
                                    width: 24
                                    height: 24
                                    radius: 6
                                    pressed: prevMouse.pressed
                                    fillColor: prevMouse.containsMouse ? Theme.hoverBg : Theme.surfaceRaised

                                    Text {
                                        anchors.centerIn: parent
                                        text: "‹"
                                        font.family: Theme.monoFont
                                        font.bold: true
                                        font.pixelSize: 12
                                        color: Theme.fg
                                    }

                                    MouseArea {
                                        id: prevMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.stepMonth(-1)
                                    }
                                }

                                TactileSurface {
                                    width: 24
                                    height: 24
                                    radius: 6
                                    pressed: nextMouse.pressed
                                    fillColor: nextMouse.containsMouse ? Theme.hoverBg : Theme.surfaceRaised

                                    Text {
                                        anchors.centerIn: parent
                                        text: "›"
                                        font.family: Theme.monoFont
                                        font.bold: true
                                        font.pixelSize: 12
                                        color: Theme.fg
                                    }

                                    MouseArea {
                                        id: nextMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.stepMonth(1)
                                    }
                                }
                            }

                            GridLayout {
                                Layout.fillWidth: true
                                columns: 7
                                rowSpacing: 3
                                columnSpacing: 3

                                Repeater {
                                    model: ["D", "S", "T", "Q", "Q", "S", "S"]

                                    delegate: Text {
                                        required property string modelData
                                        Layout.fillWidth: true
                                        horizontalAlignment: Text.AlignHCenter
                                        text: modelData
                                        font.family: Theme.monoFont
                                        font.bold: true
                                        font.pixelSize: 10
                                        color: Theme.dim
                                    }
                                }

                                Repeater {
                                    model: root.dayCells

                                    delegate: Rectangle {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        height: 24
                                        radius: 5
                                        color: modelData.isToday ? Theme.surfaceRecessed : "transparent"
                                        border.width: modelData.isToday ? 1 : 0
                                        border.color: Theme.accent

                                        Rectangle {
                                            visible: modelData.isToday
                                            anchors.top: parent.top
                                            anchors.right: parent.right
                                            anchors.margins: 3
                                            width: 4
                                            height: 4
                                            radius: 2
                                            color: Theme.signal
                                        }

                                        Text {
                                            anchors.centerIn: parent
                                            text: modelData.day
                                            font.family: Theme.monoFont
                                            font.bold: modelData.isToday
                                            font.pixelSize: 11
                                            color: modelData.isToday ? Theme.accent : Theme.fg
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // ── 2. Brightness (DDC/CI) ──
                    TactileSurface {
                        variant: "chassis"
                        Layout.fillWidth: true
                        implicitHeight: brightCol.implicitHeight + 20
                        radius: 9
                        fillColor: Theme.surface

                        ColumnLayout {
                            id: brightCol
                            anchors {
                                left: parent.left
                                right: parent.right
                                top: parent.top
                                margins: 10
                            }
                            spacing: 8

                            RowLayout {
                                Layout.fillWidth: true

                                Text {
                                    text: Backend.brightnessIcon + "  BRILHO"
                                    font.family: Theme.monoFont
                                    font.bold: true
                                    font.pixelSize: 11
                                    color: Theme.fg
                                }

                                Item { Layout.fillWidth: true }

                                Text {
                                    text: Backend.brightnessLabel
                                    font.family: Theme.displayFont
                                    font.bold: true
                                    font.pixelSize: 14
                                    color: Theme.accent
                                }
                            }

                            DotMeter {
                                Layout.fillWidth: true
                                implicitHeight: 14
                                dots: 12
                                percent: Backend.brightnessPercent
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 4

                                Repeater {
                                    model: [10, 30, 50, 75, 100]

                                    delegate: TactileSurface {
                                        required property int modelData
                                        readonly property bool active: Math.abs(Backend.brightnessPercent - modelData) <= 4

                                        Layout.fillWidth: true
                                        height: 26
                                        radius: 6
                                        variant: active ? "recessed" : "raised"
                                        pressed: presetMouse.pressed
                                        fillColor: active
                                            ? Theme.surfaceRecessed
                                            : (presetMouse.containsMouse ? Theme.hoverBg : Theme.surfaceRaised)
                                        borderColor: active ? Theme.accent : Theme.borderSubtle

                                        Text {
                                            anchors.centerIn: parent
                                            text: String(modelData)
                                            font.family: Theme.monoFont
                                            font.bold: true
                                            font.pixelSize: 10
                                            color: active ? Theme.accent : Theme.fg
                                        }

                                        MouseArea {
                                            id: presetMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: Backend.setBrightness(modelData)
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // ── 3. Audio & Media ──
                    TactileSurface {
                        variant: "chassis"
                        Layout.fillWidth: true
                        implicitHeight: audioCol.implicitHeight + 20
                        radius: 9
                        fillColor: Theme.surface

                        ColumnLayout {
                            id: audioCol
                            anchors {
                                left: parent.left
                                right: parent.right
                                top: parent.top
                                margins: 10
                            }
                            spacing: 8

                            RowLayout {
                                Layout.fillWidth: true

                                Text {
                                    text: Backend.volumeIcon + "  ÁUDIO"
                                    font.family: Theme.monoFont
                                    font.bold: true
                                    font.pixelSize: 11
                                    color: Theme.fg
                                }

                                Item { Layout.fillWidth: true }

                                Text {
                                    text: Backend.volumeLabel.toUpperCase()
                                    font.family: Theme.displayFont
                                    font.bold: true
                                    font.pixelSize: 14
                                    color: Backend.volumeMuted ? Theme.signal : Theme.accent
                                }
                            }

                            DotMeter {
                                Layout.fillWidth: true
                                implicitHeight: 14
                                dots: 12
                                percent: Backend.volumePercent
                                muted: Backend.volumeMuted
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 5

                                TactileSurface {
                                    Layout.preferredWidth: 38
                                    height: 28
                                    radius: 6
                                    pressed: volDownMouse.pressed
                                    fillColor: volDownMouse.containsMouse ? Theme.hoverBg : Theme.surfaceRaised

                                    Text {
                                        anchors.centerIn: parent
                                        text: "−"
                                        font.family: Theme.monoFont
                                        font.bold: true
                                        font.pixelSize: 13
                                        color: Theme.fg
                                    }

                                    MouseArea {
                                        id: volDownMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: Backend.volumeStep(-1)
                                    }
                                }

                                TactileSurface {
                                    Layout.fillWidth: true
                                    height: 28
                                    radius: 6
                                    variant: Backend.volumeMuted ? "recessed" : "raised"
                                    pressed: muteMouse.pressed
                                    fillColor: Backend.volumeMuted
                                        ? Theme.powerBg
                                        : (muteMouse.containsMouse ? Theme.hoverBg : Theme.surfaceRaised)
                                    borderColor: Backend.volumeMuted ? Theme.signal : Theme.borderSubtle

                                    Text {
                                        anchors.centerIn: parent
                                        text: Backend.volumeMuted ? "ATIVAR" : "MUDO"
                                        font.family: Theme.monoFont
                                        font.bold: true
                                        font.pixelSize: 10
                                        color: Backend.volumeMuted ? Theme.signal : Theme.fg
                                    }

                                    MouseArea {
                                        id: muteMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: Backend.volumeToggleMute()
                                    }
                                }

                                TactileSurface {
                                    Layout.preferredWidth: 38
                                    height: 28
                                    radius: 6
                                    pressed: volUpMouse.pressed
                                    fillColor: volUpMouse.containsMouse ? Theme.hoverBg : Theme.surfaceRaised

                                    Text {
                                        anchors.centerIn: parent
                                        text: "+"
                                        font.family: Theme.monoFont
                                        font.bold: true
                                        font.pixelSize: 13
                                        color: Theme.fg
                                    }

                                    MouseArea {
                                        id: volUpMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: Backend.volumeStep(1)
                                    }
                                }

                                TactileSurface {
                                    Layout.preferredWidth: 58
                                    height: 28
                                    radius: 6
                                    pressed: mixMouse.pressed
                                    fillColor: mixMouse.containsMouse ? Theme.hoverBg : Theme.surfaceRaised

                                    Text {
                                        anchors.centerIn: parent
                                        text: "MIXER"
                                        font.family: Theme.monoFont
                                        font.bold: true
                                        font.pixelSize: 10
                                        color: Theme.accent
                                    }

                                    MouseArea {
                                        id: mixMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            Backend.closeControls();
                                            Backend.openVolumeMixer();
                                        }
                                    }
                                }
                            }

                            // Mini Media strip
                            TactileSurface {
                                variant: "recessed"
                                Layout.fillWidth: true
                                visible: Backend.mediaVisible
                                implicitHeight: 42
                                radius: 7

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 8
                                    anchors.rightMargin: 6
                                    spacing: 6

                                    Text {
                                        Layout.fillWidth: true
                                        text: Backend.mediaTooltip
                                        font.family: Theme.uiFont
                                        font.pixelSize: 12
                                        color: Theme.fg
                                        elide: Text.ElideRight
                                    }

                                    TactileSurface {
                                        width: 24
                                        height: 24
                                        radius: 5
                                        pressed: mPrevMouse.pressed
                                        fillColor: mPrevMouse.containsMouse ? Theme.hoverBg : Theme.surfaceRaised

                                        Text {
                                            anchors.centerIn: parent
                                            text: "󰒮"
                                            font.family: Theme.iconFont
                                            font.pixelSize: 12
                                            color: Theme.fg
                                        }

                                        MouseArea {
                                            id: mPrevMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: Backend.mediaPrev()
                                        }
                                    }

                                    TactileSurface {
                                        width: 26
                                        height: 24
                                        radius: 5
                                        pressed: mPlayMouse.pressed
                                        fillColor: mPlayMouse.containsMouse ? Theme.hoverBg : Theme.surfaceRaised
                                        borderColor: Backend.mediaPlaying ? Theme.accent : Theme.borderSubtle

                                        Text {
                                            anchors.centerIn: parent
                                            text: Backend.mediaPlaying ? "󰏤" : "󰐊"
                                            font.family: Theme.iconFont
                                            font.pixelSize: 13
                                            color: Theme.accent
                                        }

                                        MouseArea {
                                            id: mPlayMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: Backend.mediaPlayPause()
                                        }
                                    }

                                    TactileSurface {
                                        width: 24
                                        height: 24
                                        radius: 5
                                        pressed: mNextMouse.pressed
                                        fillColor: mNextMouse.containsMouse ? Theme.hoverBg : Theme.surfaceRaised

                                        Text {
                                            anchors.centerIn: parent
                                            text: "󰒭"
                                            font.family: Theme.iconFont
                                            font.pixelSize: 12
                                            color: Theme.fg
                                        }

                                        MouseArea {
                                            id: mNextMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: Backend.mediaNext()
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
