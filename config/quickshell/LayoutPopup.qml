import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Scope {
    id: root

    property var layouts: []
    property string activeLayoutName: ""
    property string statusText: ""
    property int selectedIndex: 0

    readonly property var orderList: [
        "tile", "right_tile", "center_tile", "vertical_tile", "dwindle",
        "scroller", "vertical_scroller", "monocle", "deck", "vertical_deck",
        "grid", "vertical_grid", "fair", "vertical_fair"
    ]

    readonly property var labelMap: ({
        tile: "Tile",
        right_tile: "Right",
        center_tile: "Center",
        vertical_tile: "Top",
        dwindle: "Dwindle",
        scroller: "Scroller",
        vertical_scroller: "V-Scroller",
        monocle: "Monocle",
        deck: "Deck",
        vertical_deck: "V-Deck",
        grid: "Grid",
        vertical_grid: "V-Grid",
        fair: "Fair",
        vertical_fair: "V-Fair"
    })

    readonly property var rectMap: ({
        tile: [
            { x: 3, y: 3, w: 34, h: 38, f: true },
            { x: 40, y: 3, w: 21, h: 17.5, f: false },
            { x: 40, y: 23.5, w: 21, h: 17.5, f: false }
        ],
        right_tile: [
            { x: 27, y: 3, w: 34, h: 38, f: true },
            { x: 3, y: 3, w: 21, h: 17.5, f: false },
            { x: 3, y: 23.5, w: 21, h: 17.5, f: false }
        ],
        center_tile: [
            { x: 3, y: 3, w: 14, h: 38, f: false },
            { x: 47, y: 3, w: 14, h: 38, f: false },
            { x: 20, y: 3, w: 24, h: 38, f: true }
        ],
        vertical_tile: [
            { x: 3, y: 3, w: 58, h: 21, f: true },
            { x: 3, y: 27, w: 27.5, h: 14, f: false },
            { x: 33.5, y: 27, w: 27.5, h: 14, f: false }
        ],
        dwindle: [
            { x: 3, y: 3, w: 28, h: 38, f: true },
            { x: 34, y: 3, w: 27, h: 17.5, f: false },
            { x: 34, y: 23.5, w: 12, h: 17.5, f: false },
            { x: 49, y: 23.5, w: 12, h: 17.5, f: false }
        ],
        scroller: [
            { x: 2, y: 3, w: 14, h: 38, f: false },
            { x: 48, y: 3, w: 14, h: 38, f: false },
            { x: 19, y: 3, w: 26, h: 38, f: true }
        ],
        vertical_scroller: [
            { x: 3, y: 2, w: 58, h: 10, f: false },
            { x: 3, y: 32, w: 58, h: 10, f: false },
            { x: 3, y: 15, w: 58, h: 14, f: true }
        ],
        monocle: [
            { x: 11, y: 3, w: 50, h: 30, f: false },
            { x: 7, y: 7, w: 50, h: 30, f: false },
            { x: 3, y: 11, w: 50, h: 30, f: true }
        ],
        deck: [
            { x: 46, y: 3, w: 15, h: 32, f: false },
            { x: 43, y: 6, w: 15, h: 32, f: false },
            { x: 40, y: 9, w: 15, h: 32, f: false },
            { x: 3, y: 3, w: 34, h: 38, f: true }
        ],
        vertical_deck: [
            { x: 11, y: 25, w: 50, h: 10, f: false },
            { x: 7, y: 28, w: 50, h: 10, f: false },
            { x: 3, y: 31, w: 50, h: 10, f: false },
            { x: 3, y: 3, w: 58, h: 19, f: true }
        ],
        grid: [
            { x: 3, y: 3, w: 27.5, h: 17.5, f: true },
            { x: 33.5, y: 3, w: 27.5, h: 17.5, f: false },
            { x: 3, y: 23.5, w: 27.5, h: 17.5, f: false },
            { x: 33.5, y: 23.5, w: 27.5, h: 17.5, f: false }
        ],
        vertical_grid: [
            { x: 3, y: 3, w: 27.5, h: 17.5, f: true },
            { x: 3, y: 23.5, w: 27.5, h: 17.5, f: false },
            { x: 33.5, y: 3, w: 27.5, h: 38, f: false }
        ],
        fair: [
            { x: 3, y: 3, w: 17.3, h: 17.5, f: true },
            { x: 23.3, y: 3, w: 17.3, h: 17.5, f: false },
            { x: 43.7, y: 3, w: 17.3, h: 17.5, f: false },
            { x: 3, y: 23.5, w: 27.5, h: 17.5, f: false },
            { x: 33.5, y: 23.5, w: 27.5, h: 17.5, f: false }
        ],
        vertical_fair: [
            { x: 3, y: 3, w: 27.5, h: 10.7, f: true },
            { x: 3, y: 16.7, w: 27.5, h: 10.7, f: false },
            { x: 3, y: 30.3, w: 27.5, h: 10.7, f: false },
            { x: 33.5, y: 3, w: 27.5, h: 17.5, f: false },
            { x: 33.5, y: 23.5, w: 27.5, h: 17.5, f: false }
        ],
        floating: [
            { x: 6, y: 5, w: 32, h: 22, f: false },
            { x: 24, y: 15, w: 34, h: 24, f: true }
        ],
        generic: [
            { x: 3, y: 3, w: 58, h: 38, f: true }
        ]
    })

    function applyLayout(name) {
        if (!name)
            return;
        Backend.closeLayouts();
        if (Backend.isI3)
            Backend.i3SetLayout(name);
        else
            Quickshell.execDetached(["mmsg", "dispatch", "setlayout," + name]);
    }

    function loadI3Layouts() {
        var defs = [
            { name: "splith", label: "Split H", code: "SPLITH", rects: root.rectMap.tile },
            { name: "splitv", label: "Split V", code: "SPLITV", rects: root.rectMap.vertical_tile },
            { name: "tabbed", label: "Tabbed", code: "TABBED", rects: root.rectMap.monocle },
            { name: "stacking", label: "Stacking", code: "STACK", rects: root.rectMap.vertical_deck },
            { name: "floating", label: "Desktop", code: "FLOAT", rects: root.rectMap.floating }
        ];
        var items = [];
        var activeIdx = 0;
        for (var i = 0; i < defs.length; i++) {
            var d = defs[i];
            var isCur = Backend.i3Layout === d.code;
            if (isCur)
                activeIdx = i;
            items.push({
                name: d.name,
                label: d.label,
                symbol: d.code,
                isCurrent: isCur,
                rects: d.rects
            });
        }
        root.layouts = items;
        root.selectedIndex = activeIdx;
        root.statusText = "I3 // LAYOUT ATUAL: " + Backend.i3Layout;
    }

    Connections {
        target: Backend
        function onLayoutsOpenChanged() {
            if (Backend.layoutsOpen) {
                if (Backend.isI3) {
                    root.loadI3Layouts();
                } else if (!fetchProc.running) {
                    fetchProc.running = true;
                }
            }
        }
    }

    IpcHandler {
        target: "layouts"

        function toggle(): void { Backend.toggleLayouts(); }
        function open(): void { Backend.openLayoutsPopup(); }
        function close(): void { Backend.closeLayouts(); }
    }

    Process {
        id: fetchProc
        command: ["sh", "-c", "mmsg get layouts; echo '---SPLIT---'; mmsg get all-monitors"]
        stdout: StdioCollector {
            onStreamFinished: {
                var parts = this.text.split("---SPLIT---");
                if (parts.length < 2)
                    return;
                try {
                    var layJson = JSON.parse(parts[0].trim());
                    var monJson = JSON.parse(parts[1].trim());
                    var rawLayouts = layJson.layouts || [];
                    var symMap = {};
                    for (var i = 0; i < rawLayouts.length; i++)
                        symMap[rawLayouts[i].name] = rawLayouts[i].symbol || "";

                    var curSym = "";
                    var tagIdx = "?";
                    var clientCount = 0;
                    var mons = monJson.monitors || [];
                    for (var m = 0; m < mons.length; m++) {
                        if (mons[m].active || m === 0) {
                            curSym = mons[m].layout_symbol || "";
                            var tags = mons[m].tags || [];
                            for (var t = 0; t < tags.length; t++) {
                                if (tags[t].is_active) {
                                    tagIdx = tags[t].index !== undefined ? String(tags[t].index) : "?";
                                    clientCount = tags[t].client_count || 0;
                                    break;
                                }
                            }
                            if (mons[m].active)
                                break;
                        }
                    }

                    var ordered = [];
                    for (var o = 0; o < root.orderList.length; o++) {
                        var nm = root.orderList[o];
                        if (symMap[nm] !== undefined)
                            ordered.push(nm);
                    }
                    for (var k in symMap) {
                        if (ordered.indexOf(k) === -1)
                            ordered.push(k);
                    }

                    var items = [];
                    var activeIdx = 0;
                    var activeLabel = "?";
                    for (var x = 0; x < ordered.length; x++) {
                        var name = ordered[x];
                        var sym = symMap[name] || "";
                        var isCur = curSym !== "" && sym === curSym;
                        var label = root.labelMap[name] || name;
                        if (isCur) {
                            activeIdx = x;
                            activeLabel = label;
                            root.activeLayoutName = name;
                        }
                        items.push({
                            name: name,
                            label: label,
                            symbol: sym,
                            isCurrent: isCur,
                            rects: root.rectMap[name] || root.rectMap.generic
                        });
                    }

                    root.layouts = items;
                    root.selectedIndex = activeIdx;
                    var plural = clientCount === 1 ? "JANELA" : "JANELAS";
                    root.statusText = "TAG " + tagIdx + " · " + clientCount + " " + plural + " · " + activeLabel.toUpperCase();
                } catch (e) {
                    console.warn("LayoutPopup: parse failed:", e);
                }
            }
        }
    }

    OverlayPanel {
        shown: Backend.layoutsOpen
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
                onClicked: Backend.closeLayouts()
            }
        }

        TactileSurface {
            anchors.centerIn: parent
            variant: "chassis"
            width: 820
            height: 490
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

                Keys.onEscapePressed: Backend.closeLayouts()
                Keys.onLeftPressed: {
                    if (root.layouts.length > 0)
                        root.selectedIndex = Math.max(0, root.selectedIndex - 1);
                }
                Keys.onRightPressed: {
                    if (root.layouts.length > 0)
                        root.selectedIndex = Math.min(root.layouts.length - 1, root.selectedIndex + 1);
                }
                Keys.onUpPressed: {
                    if (root.layouts.length > 0)
                        root.selectedIndex = Math.max(0, root.selectedIndex - 5);
                }
                Keys.onDownPressed: {
                    if (root.layouts.length > 0)
                        root.selectedIndex = Math.min(root.layouts.length - 1, root.selectedIndex + 5);
                }
                Keys.onReturnPressed: {
                    if (root.layouts.length > 0)
                        root.applyLayout(root.layouts[root.selectedIndex].name);
                }
                Keys.onEnterPressed: {
                    if (root.layouts.length > 0)
                        root.applyLayout(root.layouts[root.selectedIndex].name);
                }
                Keys.onPressed: event => {
                    if (root.layouts.length === 0)
                        return;
                    if (event.key === Qt.Key_H) {
                        root.selectedIndex = Math.max(0, root.selectedIndex - 1);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_L) {
                        root.selectedIndex = Math.min(root.layouts.length - 1, root.selectedIndex + 1);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_K) {
                        root.selectedIndex = Math.max(0, root.selectedIndex - 5);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_J) {
                        root.selectedIndex = Math.min(root.layouts.length - 1, root.selectedIndex + 5);
                        event.accepted = true;
                    }
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 18
                    spacing: 12

                    // Header
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Rectangle {
                            width: 8
                            height: 8
                            radius: 4
                            color: Theme.accent
                        }

                        Text {
                            text: "LAYOUTS"
                            font.family: Theme.displayFont
                            font.bold: true
                            font.pixelSize: 18
                            font.letterSpacing: 1.0
                            color: Theme.fg
                        }

                        TactileSurface {
                            variant: "recessed"
                            visible: root.statusText !== ""
                            implicitWidth: statusTxt.implicitWidth + 18
                            implicitHeight: 24
                            radius: 6

                            Text {
                                id: statusTxt
                                anchors.centerIn: parent
                                text: root.statusText
                                font.family: Theme.monoFont
                                font.bold: true
                                font.pixelSize: 10
                                color: Theme.accent
                            }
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
                                onClicked: Backend.closeLayouts()
                            }
                        }
                    }

                    // Grid
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        GridView {
                            id: gridView
                            anchors.fill: parent
                            clip: true
                            cellWidth: 156
                            cellHeight: 124
                            model: root.layouts

                            delegate: Item {
                                id: tileWrap
                                required property var modelData
                                required property int index

                                readonly property bool isSelected: index === root.selectedIndex
                                readonly property bool isCurrent: Boolean(modelData.isCurrent)

                                width: 156
                                height: 124

                                TactileSurface {
                                    anchors.centerIn: parent
                                    width: 146
                                    height: 114
                                    radius: 8
                                    variant: isSelected ? "raised" : "chassis"
                                    pressed: tileMouse.pressed
                                    fillColor: isSelected
                                        ? Theme.surfaceRaised
                                        : (tileMouse.containsMouse ? Theme.hoverBg : Theme.surface)
                                    borderColor: isSelected
                                        ? Theme.accent
                                        : (isCurrent ? Theme.signal : Theme.borderSubtle)

                                    Rectangle {
                                        visible: tileWrap.isCurrent
                                        anchors.top: parent.top
                                        anchors.right: parent.right
                                        anchors.margins: 7
                                        width: 6
                                        height: 6
                                        radius: 3
                                        color: Theme.signal
                                    }

                                    Column {
                                        anchors.centerIn: parent
                                        spacing: 8

                                        TactileSurface {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            variant: "recessed"
                                            width: 112
                                            height: 70
                                            radius: 6

                                            Item {
                                                anchors.centerIn: parent
                                                width: 96
                                                height: 66

                                                Repeater {
                                                    model: tileWrap.modelData.rects

                                                    delegate: Rectangle {
                                                        required property var modelData
                                                        readonly property real sx: 96 / 64.0
                                                        readonly property real sy: 66 / 44.0

                                                        x: modelData.x * sx
                                                        y: modelData.y * sy
                                                        width: modelData.w * sx
                                                        height: modelData.h * sy
                                                        radius: 3
                                                        color: modelData.f ? Theme.accent : Theme.dim
                                                        opacity: modelData.f ? 1.0 : 0.45
                                                        border.width: 1
                                                        border.color: Theme.bg
                                                    }
                                                }
                                            }
                                        }

                                        Text {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            text: tileWrap.modelData.label.toUpperCase()
                                            font.family: Theme.monoFont
                                            font.bold: true
                                            font.pixelSize: 10
                                            color: tileWrap.isSelected || tileWrap.isCurrent ? Theme.accent : Theme.fg
                                        }
                                    }

                                    MouseArea {
                                        id: tileMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onEntered: root.selectedIndex = tileWrap.index
                                        onClicked: root.applyLayout(tileWrap.modelData.name)
                                    }
                                }
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: "HJKL / SETAS NAVEGAR  ·  ENTER APLICAR  ·  ESC FECHAR"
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
