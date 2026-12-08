import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Scope {
    id: root

    property var entries: []
    property string query: ""

    readonly property var filteredEntries: {
        var q = root.query.trim().toLowerCase();
        var list = root.entries || [];
        if (q === "")
            return list;
        var out = [];
        for (var i = 0; i < list.length; i++) {
            var item = list[i];
            if (item.searchBlob.indexOf(q) !== -1)
                out.push(item);
        }
        return out;
    }

    function parseMangoConfig(raw) {
        var lines = raw.split("\n");
        var cat = "GERAL";
        var out = [];
        var secRe = /^#\s*──\s*(.+?)\s*──/;
        for (var i = 0; i < lines.length; i++) {
            var line = lines[i].trim();
            if (line === "")
                continue;
            var sec = line.match(secRe);
            if (sec) {
                cat = sec[1].replace(/\s*\([^)]*\)\s*$/, "").toUpperCase();
                continue;
            }
            if (line.indexOf("#") === 0)
                continue;
            var m = line.match(/^(bind|mousebind|axisbind)=(.+)$/);
            if (!m)
                continue;
            var kind = m[1];
            var rest = m[2];
            var parts = rest.split(",");
            if (parts.length < 3)
                continue;
            var mod = parts[0].trim();
            var key = parts[1].trim();
            var combo = (mod !== "" && mod !== "NONE") ? (mod + " + " + key) : key;
            var act = parts.slice(2).join(", ").replace(/,\s*$/, "").trim();
            out.push({
                category: cat,
                keys: (kind === "mousebind" ? "MOUSE " : (kind === "axisbind" ? "SCROLL " : "")) + combo,
                action: act,
                searchBlob: (cat + " " + combo + " " + act).toLowerCase()
            });
        }
        return out;
    }

    function parseI3Config(raw) {
        var lines = raw.split("\n");
        var cat = "GERAL";
        var vars = {};
        var out = [];
        var secRe = /^#\s*──\s*(.+?)\s*──/;
        for (var i = 0; i < lines.length; i++) {
            var line = lines[i].trim();
            if (line === "")
                continue;
            var sec = line.match(secRe);
            if (sec) {
                cat = sec[1].replace(/\s*\([^)]*\)\s*$/, "").toUpperCase();
                continue;
            }
            var setM = line.match(/^set\s+(\$[A-Za-z0-9_]+)\s+(.+)$/);
            if (setM) {
                vars[setM[1]] = setM[2].trim();
                continue;
            }
            var m = line.match(/^bindsym\s+(\S+)\s+(.+)$/);
            if (!m)
                continue;
            var keys = m[1].replace(/\$mod/g, "SUPER");
            var act = m[2].replace(/^exec\s+(--no-startup-id\s+)?/, "").trim();
            for (var v in vars) {
                if (act.indexOf(v) !== -1)
                    act = act.split(v).join(vars[v]);
            }
            var qsM = act.match(/^sh\s+-c\s+'([^']*qs ipc call [^|']+)[^']*'/);
            if (qsM)
                act = qsM[1].trim();
            out.push({
                category: cat,
                keys: keys,
                action: act,
                searchBlob: (cat + " " + keys + " " + act).toLowerCase()
            });
        }
        return out;
    }

    Connections {
        target: Backend
        function onKeybindsOpenChanged() {
            if (Backend.keybindsOpen) {
                root.query = "";
                readProc.command = Backend.isI3
                    ? ["cat", Backend.homeDir + "/.config/i3/config"]
                    : ["cat", Backend.homeDir + "/.config/mango/config.conf"];
                if (!readProc.running)
                    readProc.running = true;
            }
        }
    }

    IpcHandler {
        target: "keybinds"

        function toggle(): void { Backend.toggleKeybinds(); }
        function open(): void { Backend.openKeybindsPopup(); }
        function close(): void { Backend.closeKeybinds(); }
    }

    Process {
        id: readProc
        stdout: StdioCollector {
            onStreamFinished: {
                root.entries = Backend.isI3
                    ? root.parseI3Config(this.text)
                    : root.parseMangoConfig(this.text);
            }
        }
    }

    OverlayPanel {
        shown: Backend.keybindsOpen
        grabKeyboard: true

        Item {
            anchors.fill: parent

            Component.onCompleted: {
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

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.45)

            MouseArea {
                anchors.fill: parent
                onClicked: Backend.closeKeybinds()
            }
        }

        TactileSurface {
            anchors.centerIn: parent
            variant: "chassis"
            width: 720
            height: 560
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
                        text: "ATALHOS"
                        font.family: Theme.displayFont
                        font.bold: true
                        font.pixelSize: 18
                        font.letterSpacing: 1.0
                        color: Theme.fg
                    }

                    TactileSurface {
                        variant: "recessed"
                        implicitWidth: bindCountTxt.implicitWidth + 16
                        implicitHeight: 24
                        radius: 6

                        Text {
                            id: bindCountTxt
                            anchors.centerIn: parent
                            text: "// " + String(root.filteredEntries.length)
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
                            onClicked: Backend.closeKeybinds()
                        }
                    }
                }

                // Search input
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
                                text: "FILTRAR POR TECLA, CATEGORIA OU COMANDO..."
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

                                onTextChanged: root.query = text
                                Keys.onEscapePressed: Backend.closeKeybinds()
                                Keys.onDownPressed: listView.incrementCurrentIndex()
                                Keys.onUpPressed: listView.decrementCurrentIndex()
                            }
                        }
                    }
                }

                // List
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    ListView {
                        id: listView
                        anchors.fill: parent
                        clip: true
                        spacing: 5
                        model: root.filteredEntries

                        delegate: TactileSurface {
                            required property var modelData

                            variant: "chassis"
                            width: listView.width
                            height: 40
                            radius: 7
                            fillColor: Theme.surface
                            borderColor: Theme.borderSubtle

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 12
                                spacing: 10

                                TactileSurface {
                                    variant: "recessed"
                                    Layout.preferredWidth: Math.min(220, Math.max(90, keyLbl.implicitWidth + 16))
                                    height: 26
                                    radius: 5

                                    Text {
                                        id: keyLbl
                                        anchors.centerIn: parent
                                        text: modelData.keys
                                        font.family: Theme.monoFont
                                        font.bold: true
                                        font.pixelSize: 11
                                        color: Theme.accent
                                        elide: Text.ElideRight
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.action
                                    font.family: Theme.uiFont
                                    font.pixelSize: 13
                                    color: Theme.fg
                                    elide: Text.ElideRight
                                }

                                Text {
                                    text: modelData.category
                                    font.family: Theme.monoFont
                                    font.pixelSize: 9
                                    color: Theme.dim
                                }
                            }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: root.filteredEntries.length === 0
                        text: "NENHUM ATALHO ENCONTRADO"
                        font.family: Theme.monoFont
                        font.pixelSize: 12
                        color: Theme.dim
                    }
                }

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: "DIGITE PARA FILTRAR  ·  ESC FECHAR"
                    font.family: Theme.monoFont
                    font.pixelSize: 10
                    color: Theme.dim
                }
            }
        }
        }
    }
}
