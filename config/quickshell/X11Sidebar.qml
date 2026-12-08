import QtQuick
import Quickshell
import Quickshell.X11

// Keep the sidebar outside i3's dock containers and floating size limits.
XPanelWindow {
    id: root

    visible: Backend.sidebarVisible
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    aboveWindows: true
    focusable: false

    onWindowConnected: {
        root._backingWindow.title = "quickshell-sidebar";
        root._backingWindow.flags |= Qt.X11BypassWindowManagerHint;
    }

    anchors {
        left: IslandSettings.side === "left"
        right: IslandSettings.side === "right"
        top: true
        bottom: true
    }

    implicitWidth: Math.round((IslandSettings.width + 12) / devicePixelRatio)

    Item {
        id: physical
        width: parent.width * root.devicePixelRatio
        height: parent.height * root.devicePixelRatio
        transformOrigin: Item.TopLeft
        scale: 1 / root.devicePixelRatio

        Item {
            id: island
            width: IslandSettings.width
            height: Math.min(physical.height - 20, body.implicitHeight * contentScale + 36)
            x: 6
            y: IslandSettings.alignment === "top" ? 10
                : IslandSettings.alignment === "bottom" ? physical.height - height - 10
                : (physical.height - height) / 2

            readonly property real contentScale: Math.min(
                IslandSettings.scale,
                (width - 12 - Math.min(IslandSettings.taper, width / 3)) / 74,
                (physical.height - 56) / Math.max(1, body.implicitHeight)
            )

            Canvas {
                id: chassis
                anchors.fill: parent
                opacity: IslandSettings.opacity
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()
                Connections {
                    target: IslandSettings
                    function onTaperChanged() { chassis.requestPaint(); }
                }
                Connections {
                    target: Theme
                    function onBgChanged() { chassis.requestPaint(); }
                    function onBorderSubtleChanged() { chassis.requestPaint(); }
                    function onBevelLightChanged() { chassis.requestPaint(); }
                }
                onPaint: {
                    var ctx = getContext("2d");
                    ctx.reset();
                    var inset = Math.min(IslandSettings.taper, width / 3) / 2;
                    ctx.beginPath();
                    ctx.moveTo(inset + 1, 1);
                    ctx.lineTo(width - inset - 1, 1);
                    ctx.lineTo(width - 1, height - 1);
                    ctx.lineTo(1, height - 1);
                    ctx.closePath();
                    ctx.fillStyle = Theme.bg;
                    ctx.fill();
                    ctx.strokeStyle = Theme.borderSubtle;
                    ctx.lineWidth = 2;
                    ctx.stroke();
                    ctx.beginPath();
                    ctx.moveTo(inset + 4, 3);
                    ctx.lineTo(width - inset - 4, 3);
                    ctx.strokeStyle = Theme.bevelLight;
                    ctx.lineWidth = 1;
                    ctx.stroke();
                }
            }

            Item {
                width: 74
                height: body.implicitHeight
                anchors.centerIn: parent
                transformOrigin: Item.Center
                scale: island.contentScale

                SidebarBody {
                    id: body
                    hostWindow: root
                    screen: root.screen
                }
            }
        }
    }
}
