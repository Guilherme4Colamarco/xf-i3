import QtQuick

Rectangle {
    id: root

    property real percent: 0
    property int dots: 6
    property bool muted: false
    property color activeColor: Theme.accent

    implicitWidth: 40
    implicitHeight: 10
    radius: 4
    color: Theme.surfaceRecessed
    border.width: 1
    border.color: Theme.borderSubtle

    Row {
        anchors.centerIn: parent
        spacing: 2

        Repeater {
            model: root.dots

            delegate: Rectangle {
                required property int index

                readonly property bool lit: root.percent > (index * 100.0 / root.dots)
                readonly property bool isPeak: index === root.dots - 1 && root.percent >= 95

                width: 4
                height: 4
                radius: 2
                color: {
                    if (!lit)
                        return Theme.borderSubtle;
                    if (root.muted)
                        return Theme.dim;
                    return isPeak ? Theme.signal : root.activeColor;
                }
                opacity: lit ? 1.0 : 0.55

                Behavior on color {
                    ColorAnimation { duration: 90 }
                }
            }
        }
    }
}
