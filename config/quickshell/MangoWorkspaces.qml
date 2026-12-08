import QtQuick

Column {
    id: root

    property string screenName: ""

    spacing: 4

    Repeater {
        model: Backend.mangoTagsFor(root.screenName)

        delegate: PillButton {
            id: tagBtn
            required property var modelData

            readonly property bool isActive: Boolean(modelData.is_active)
            readonly property bool isUrgent: Boolean(modelData.is_urgent)

            height: 34
            active: isActive || isUrgent
            activeBorder: isUrgent ? Theme.signal : Theme.accent
            normalColor: Theme.surfaceRaised
            hoverColor: Theme.hoverBg
            ledColor: isUrgent ? Theme.signal : (isActive ? Theme.accent : "transparent")

            onLeftClicked: Backend.mangoViewTag(modelData.index)
            onRightClicked: Backend.mangoToggleTag(modelData.index)
            onWheelUp: Backend.mangoStepTag(-1)
            onWheelDown: Backend.mangoStepTag(1)

            Rectangle {
                visible: tagBtn.isActive || tagBtn.isUrgent
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 4
                width: 3
                height: 14
                radius: 1.5
                color: tagBtn.isUrgent ? Theme.signal : Theme.accent
            }

            Text {
                anchors.centerIn: parent
                text: String(modelData.index)
                font.family: Theme.displayFont
                font.bold: true
                font.pixelSize: 15
                color: tagBtn.isUrgent ? Theme.signal : (tagBtn.isActive ? Theme.accent : Theme.fg)
            }
        }
    }
}
