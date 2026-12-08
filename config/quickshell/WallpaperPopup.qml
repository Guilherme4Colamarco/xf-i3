import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Scope {
    id: root

    property var wallpapers: []
    property string currentWallpaper: ""
    property string query: ""
    property string mode: "default"
    property int selectedIndex: 0

    readonly property var filteredWallpapers: {
        var q = root.query.trim().toLowerCase();
        var list = root.wallpapers || [];
        if (q === "")
            return list;
        var out = [];
        for (var i = 0; i < list.length; i++) {
            if (list[i].name.toLowerCase().indexOf(q) !== -1)
                out.push(list[i]);
        }
        return out;
    }

    onFilteredWallpapersChanged: {
        if (selectedIndex >= filteredWallpapers.length)
            selectedIndex = Math.max(0, filteredWallpapers.length - 1);
    }

    Connections {
        target: Backend
        function onWallpaperOpenChanged() {
            if (Backend.wallpaperOpen) {
                root.query = "";
                if (!scanProc.running)
                    scanProc.running = true;
            }
        }
    }

    function applyWallpaper(path) {
        if (!path)
            return;
        var cmd = [Backend.homeDir + "/.local/bin/iris-wall"];
        if (root.mode === "auto")
            cmd.push("--auto");
        else if (root.mode === "dark")
            cmd.push("--dark");
        else if (root.mode === "light")
            cmd.push("--light");
        cmd.push(path);

        Quickshell.execDetached(cmd);
        root.currentWallpaper = path;
        Backend.closeWallpaper();
    }

    IpcHandler {
        target: "wallpaper"

        function toggle(): void { Backend.toggleWallpaper(); }
        function open(): void { Backend.openWallpaper(); }
        function close(): void { Backend.closeWallpaper(); }
    }

    Process {
        id: scanProc
        command: [
            "sh", "-c",
            "state=\"$HOME/.cache/iris/wallpaper\"; "
            + "cur=$([ -f \"$state\" ] && cat \"$state\" || true); "
            + "printf 'CURRENT:%s\\n' \"$cur\"; "
            + "dirs=\"$HOME/Imagens/Wallpapers:$HOME/Pictures/Wallpapers:$HOME/Wallpapers\"; "
            + "[ -n \"${IRIS_WALL_DIRS:-}\" ] && dirs=\"$dirs:$IRIS_WALL_DIRS\"; "
            + "IFS=:; for d in $dirs; do [ -d \"$d\" ] && find \"$d\" -maxdepth 2 -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \\); done | LC_ALL=C sort -u"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                var lines = this.text.split("\n");
                var cur = "";
                var list = [];
                var curIdx = 0;

                for (var i = 0; i < lines.length; i++) {
                    var line = lines[i].trim();
                    if (line === "")
                        continue;
                    if (line.indexOf("CURRENT:") === 0) {
                        cur = line.slice(8);
                        continue;
                    }
                    var slash = line.lastIndexOf("/");
                    var base = slash >= 0 ? line.slice(slash + 1) : line;
                    var dot = base.lastIndexOf(".");
                    var name = dot > 0 ? base.slice(0, dot) : base;
                    if (line === cur)
                        curIdx = list.length;
                    list.push({
                        path: line,
                        base: base,
                        name: name
                    });
                }

                root.currentWallpaper = cur;
                root.wallpapers = list;
                root.selectedIndex = curIdx;
            }
        }
    }

    OverlayPanel {
        shown: Backend.wallpaperOpen
        grabKeyboard: true

        Item {
            anchors.fill: parent

            Component.onCompleted: {
                if (root.wallpapers.length > 0)
                    gridView.positionViewAtIndex(root.selectedIndex, GridView.Contain);
                Qt.callLater(function() {
                    searchInput.forceActiveFocus();
                });
            }

            Timer {
                interval: 40
                running: true
                repeat: false
                onTriggered: searchInput.forceActiveFocus()
            }

            Connections {
                target: root
                function onWallpapersChanged() {
                    if (root.wallpapers.length > 0)
                        gridView.positionViewAtIndex(root.selectedIndex, GridView.Contain);
                }
            }

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.45)

            MouseArea {
                anchors.fill: parent
                onClicked: Backend.closeWallpaper()
            }
        }

        TactileSurface {
            anchors.centerIn: parent
            variant: "chassis"
            width: 920
            height: 620
            radius: Theme.chassisRadius
            fillColor: Theme.bg
            borderColor: Theme.borderSubtle

            MouseArea {
                anchors.fill: parent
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
                        text: "WALLPAPERS"
                        font.family: Theme.displayFont
                        font.bold: true
                        font.pixelSize: 18
                        font.letterSpacing: 1.0
                        color: Theme.fg
                    }

                    TactileSurface {
                        variant: "recessed"
                        implicitWidth: wallCountTxt.implicitWidth + 16
                        implicitHeight: 24
                        radius: 6

                        Text {
                            id: wallCountTxt
                            anchors.centerIn: parent
                            text: "// " + String(root.filteredWallpapers.length)
                            font.family: Theme.monoFont
                            font.bold: true
                            font.pixelSize: 10
                            color: Theme.accent
                        }
                    }

                    Item { Layout.fillWidth: true }

                    // Segmented tactile Iris mode selector
                    TactileSurface {
                        variant: "recessed"
                        implicitWidth: modeRow.implicitWidth + 8
                        implicitHeight: 34
                        radius: 8

                        Row {
                            id: modeRow
                            anchors.centerIn: parent
                            spacing: 4

                            Repeater {
                                model: [
                                    { id: "default", label: "PADRÃO" },
                                    { id: "dark", label: "ESCURO" },
                                    { id: "light", label: "CLARO" },
                                    { id: "auto", label: "AUTO" }
                                ]

                                delegate: TactileSurface {
                                    required property var modelData
                                    readonly property bool active: root.mode === modelData.id

                                    variant: active ? "raised" : "chassis"
                                    pressed: modeMouse.pressed
                                    implicitWidth: modeTxt.implicitWidth + 16
                                    implicitHeight: 26
                                    radius: 6
                                    fillColor: active
                                        ? Theme.surfaceRaised
                                        : (modeMouse.containsMouse ? Theme.surface : "transparent")
                                    borderColor: active ? Theme.accent : "transparent"

                                    Text {
                                        id: modeTxt
                                        anchors.centerIn: parent
                                        text: modelData.label
                                        font.family: Theme.monoFont
                                        font.bold: true
                                        font.pixelSize: 10
                                        color: active ? Theme.accent : Theme.dim
                                    }

                                    MouseArea {
                                        id: modeMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.mode = modelData.id
                                    }
                                }
                            }
                        }
                    }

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
                            onClicked: Backend.closeWallpaper()
                        }
                    }
                }

                // Search input (recessed hardware slot)
                TactileSurface {
                    variant: "recessed"
                    Layout.fillWidth: true
                    height: 40
                    radius: Theme.keyRadius
                    borderColor: searchInput.activeFocus ? Theme.accent : Theme.borderSubtle

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 8

                        Text {
                            text: "󰍉"
                            font.family: Theme.iconFont
                            font.pixelSize: 15
                            color: searchInput.activeFocus ? Theme.accent : Theme.dim
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: searchInput.text === ""
                                text: "FILTRAR WALLPAPERS..."
                                font.family: Theme.monoFont
                                font.pixelSize: 11
                                color: Theme.dim
                            }

                            TextInput {
                                id: searchInput
                                focus: true
                                anchors.fill: parent
                                verticalAlignment: Text.AlignVCenter
                                font.family: Theme.uiFont
                                font.pixelSize: 13
                                color: Theme.fg
                                selectionColor: Theme.accent
                                selectedTextColor: Theme.bg
                                clip: true

                                onTextChanged: {
                                    root.query = text;
                                    root.selectedIndex = 0;
                                }

                                Keys.onEscapePressed: Backend.closeWallpaper()
                                Keys.onDownPressed: {
                                    if (root.filteredWallpapers.length > 0) {
                                        root.selectedIndex = Math.min(root.filteredWallpapers.length - 1, root.selectedIndex + 4);
                                        gridView.positionViewAtIndex(root.selectedIndex, GridView.Contain);
                                    }
                                }
                                Keys.onUpPressed: {
                                    if (root.filteredWallpapers.length > 0) {
                                        root.selectedIndex = Math.max(0, root.selectedIndex - 4);
                                        gridView.positionViewAtIndex(root.selectedIndex, GridView.Contain);
                                    }
                                }
                                Keys.onLeftPressed: event => {
                                    if (root.query === "" || (event.modifiers & Qt.ControlModifier)) {
                                        if (root.filteredWallpapers.length > 0) {
                                            root.selectedIndex = Math.max(0, root.selectedIndex - 1);
                                            gridView.positionViewAtIndex(root.selectedIndex, GridView.Contain);
                                        }
                                        event.accepted = true;
                                    } else {
                                        event.accepted = false;
                                    }
                                }
                                Keys.onRightPressed: event => {
                                    if (root.query === "" || (event.modifiers & Qt.ControlModifier)) {
                                        if (root.filteredWallpapers.length > 0) {
                                            root.selectedIndex = Math.min(root.filteredWallpapers.length - 1, root.selectedIndex + 1);
                                            gridView.positionViewAtIndex(root.selectedIndex, GridView.Contain);
                                        }
                                        event.accepted = true;
                                    } else {
                                        event.accepted = false;
                                    }
                                }
                                Keys.onReturnPressed: {
                                    if (root.filteredWallpapers.length > 0)
                                        root.applyWallpaper(root.filteredWallpapers[root.selectedIndex].path);
                                }
                                Keys.onEnterPressed: {
                                    if (root.filteredWallpapers.length > 0)
                                        root.applyWallpaper(root.filteredWallpapers[root.selectedIndex].path);
                                }
                            }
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
                        anchors.leftMargin: 6
                        clip: true
                        cellWidth: 218
                        cellHeight: 148
                        model: root.filteredWallpapers

                        delegate: Item {
                            id: tileWrap

                            required property var modelData
                            required property int index

                            readonly property bool isCurrent: modelData.path === root.currentWallpaper
                            readonly property bool isSelected: index === root.selectedIndex

                            width: 218
                            height: 148

                            TactileSurface {
                                anchors.centerIn: parent
                                width: 208
                                height: 138
                                radius: 9
                                variant: (tileWrap.isCurrent || tileWrap.isSelected) ? "raised" : "chassis"
                                pressed: tileMouse.pressed
                                fillColor: Theme.surface
                                borderColor: (tileWrap.isCurrent || tileWrap.isSelected)
                                    ? Theme.accent
                                    : (tileMouse.containsMouse ? Theme.dim : Theme.borderSubtle)

                                Image {
                                    anchors.fill: parent
                                    anchors.margins: 2
                                    source: "file://" + tileWrap.modelData.path
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    cache: true
                                    sourceSize.width: 320
                                    sourceSize.height: 180
                                }

                                Rectangle {
                                    anchors {
                                        left: parent.left
                                        right: parent.right
                                        bottom: parent.bottom
                                        leftMargin: 1
                                        rightMargin: 1
                                        bottomMargin: 1
                                    }
                                    height: 28
                                    color: Qt.alpha(Theme.bg, 0.90)

                                    Text {
                                        anchors.fill: parent
                                        anchors.leftMargin: 8
                                        anchors.rightMargin: 8
                                        verticalAlignment: Text.AlignVCenter
                                        text: tileWrap.modelData.name
                                        font.family: Theme.monoFont
                                        font.pixelSize: 11
                                        color: Theme.fg
                                        elide: Text.ElideRight
                                    }
                                }

                                Rectangle {
                                    visible: tileWrap.isCurrent
                                    anchors.top: parent.top
                                    anchors.right: parent.right
                                    anchors.margins: 8
                                    width: 18
                                    height: 18
                                    radius: 9
                                    color: Theme.bg
                                    border.width: 1
                                    border.color: Theme.signal

                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: 8
                                        height: 8
                                        radius: 4
                                        color: Theme.signal
                                    }
                                }

                                MouseArea {
                                    id: tileMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onEntered: root.selectedIndex = tileWrap.index
                                    onClicked: root.applyWallpaper(tileWrap.modelData.path)
                                }
                            }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: root.filteredWallpapers.length === 0
                        text: "NENHUM WALLPAPER ENCONTRADO"
                        font.family: Theme.monoFont
                        font.pixelSize: 12
                        color: Theme.dim
                    }
                }

                // Footer
                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: "CLIQUE OU ENTER APLICAR COM IRIS-WALL  ·  ESC FECHAR"
                    font.family: Theme.monoFont
                    font.pixelSize: 10
                    color: Theme.dim
                }
            }
        }
        }
    }
}
