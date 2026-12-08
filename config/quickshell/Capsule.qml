import QtQuick

TactileSurface {
    id: root

    property real spacing: 5
    default property alias content: contentCol.data

    variant: "chassis"
    width: Theme.sidebarWidth
    implicitHeight: contentCol.implicitHeight + 14
    fillColor: Theme.bg
    borderColor: Theme.borderSubtle

    topLeftR: 0
    bottomLeftR: 0
    topRightR: Theme.chassisRadius
    bottomRightR: Theme.chassisRadius

    Column {
        id: contentCol
        anchors.horizontalCenter: parent.horizontalCenter
        y: 7
        spacing: root.spacing
    }
}
