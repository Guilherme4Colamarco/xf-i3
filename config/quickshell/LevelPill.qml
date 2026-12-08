import QtQuick

PillButton {
    id: root

    property string icon: ""
    property string label: "--"
    property real percent: 0
    property bool muted: false

    implicitHeight: 54

    Column {
        anchors.centerIn: parent
        spacing: 2

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.icon
            font.family: Theme.iconFont
            font.pixelSize: 15
            color: root.muted ? Theme.dim : Theme.fg
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.label
            font.family: Theme.monoFont
            font.bold: true
            font.pixelSize: 10
            color: root.muted ? Theme.dim : Theme.fg
        }

        DotMeter {
            anchors.horizontalCenter: parent.horizontalCenter
            percent: root.percent
            muted: root.muted
        }
    }
}
