import QtQuick

TactileSurface {
    id: root

    property color normalColor: Theme.surfaceRaised
    property color hoverColor: Theme.hoverBg
    property color normalBorder: Theme.borderSubtle
    property color activeBorder: Theme.accent
    property bool active: false
    property bool elevated: true
    property color ledColor: "transparent"
    default property alias content: contentItem.data

    signal leftClicked()
    signal middleClicked()
    signal rightClicked()
    signal wheelUp()
    signal wheelDown()

    width: Theme.pillWidth
    implicitHeight: 34
    radius: Theme.keyRadius
    variant: (active || !elevated) ? "recessed" : "raised"
    pressed: mouseArea.pressed
    fillColor: {
        if (mouseArea.pressed)
            return Theme.surfaceRecessed;
        if (mouseArea.containsMouse)
            return hoverColor;
        return normalColor;
    }
    borderColor: active ? activeBorder : (mouseArea.containsMouse ? Theme.dim : normalBorder)

    Item {
        id: contentItem
        anchors.fill: parent
    }

    Rectangle {
        visible: root.ledColor !== Qt.rgba(0, 0, 0, 0) && root.ledColor !== "transparent"
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 4
        anchors.rightMargin: 4
        width: 4
        height: 4
        radius: 2
        color: root.ledColor
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton

        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton)
                root.leftClicked();
            else if (mouse.button === Qt.MiddleButton)
                root.middleClicked();
            else if (mouse.button === Qt.RightButton)
                root.rightClicked();
        }

        onWheel: wheel => {
            if (wheel.angleDelta.y > 0)
                root.wheelUp();
            else if (wheel.angleDelta.y < 0)
                root.wheelDown();
        }
    }
}
