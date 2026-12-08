import QtQuick

Rectangle {
    id: root

    // "raised" | "recessed" | "chassis"
    property string variant: "raised"
    property bool pressed: false
    property real topLeftR: radius
    property real topRightR: radius
    property real bottomLeftR: radius
    property real bottomRightR: radius
    property color fillColor: variant === "recessed"
        ? Theme.surfaceRecessed
        : (variant === "chassis" ? Theme.bg : Theme.surfaceRaised)
    property color borderColor: Theme.borderSubtle

    readonly property bool isSunken: pressed || variant === "recessed"

    radius: Theme.keyRadius
    topLeftRadius: topLeftR
    topRightRadius: topRightR
    bottomLeftRadius: bottomLeftR
    bottomRightRadius: bottomRightR
    color: fillColor
    border.width: 1
    border.color: borderColor
    clip: true

    Behavior on color {
        ColorAnimation { duration: 110 }
    }

    Behavior on border.color {
        ColorAnimation { duration: 110 }
    }

    Rectangle {
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            leftMargin: 2
            rightMargin: 2
            topMargin: 1
        }
        height: 1
        color: root.isSunken ? Theme.bevelDark : Theme.bevelLight
        opacity: root.variant === "chassis" ? 0.65 : 0.90
    }

    Rectangle {
        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
            leftMargin: 2
            rightMargin: 2
            bottomMargin: 1
        }
        height: 1
        color: root.isSunken ? Theme.bevelLight : Theme.bevelDark
        opacity: root.variant === "chassis" ? 0.55 : 0.85
    }
}
