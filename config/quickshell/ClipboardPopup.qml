import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Scope {
    id: root

    property var entries: []
    property string query: ""
    property int selectedIndex: 0
    property int thumbRev: 0

    readonly property var filteredEntries: {
        var q = root.query.trim().toLowerCase();
        var list = root.entries || [];
        if (q === "")
            return list;
        var out = [];
        for (var i = 0; i < list.length; i++) {
            if (list[i].preview.toLowerCase().indexOf(q) !== -1)
                out.push(list[i]);
        }
        return out;
    }

    onFilteredEntriesChanged: {
        if (selectedIndex >= filteredEntries.length)
            selectedIndex = Math.max(0, filteredEntries.length - 1);
    }

    Connections {
        target: Backend
        function onClipboardOpenChanged() {
            if (Backend.clipboardOpen) {
                root.query = "";
                root.selectedIndex = 0;
                if (!listProc.running)
                    listProc.running = true;
            }
        }
    }

    function selectItem(item) {
        if (!item)
            return;
        if (Backend.isWayland) {
            Quickshell.execDetached(["sh", "-c", "cliphist decode \"$1\" | wl-copy", "_", item.id]);
        } else {
            var isPng = (item.isImage && /png/i.test(item.preview)) ? "1" : "0";
            Quickshell.execDetached([
                "sh", "-c",
                "if [ \"$2\" = \"1\" ]; then cliphist decode \"$1\" | xclip -selection clipboard -t image/png; else cliphist decode \"$1\" | xclip -selection clipboard; fi",
                "_", item.id, isPng
            ]);
        }
        Backend.closeClipboard();
    }

    function deleteItem(item) {
        if (!item || deleteProc.running)
            return;
        deleteProc.command = ["sh", "-c", "printf '%s\\n' \"$1\" | cliphist delete", "_", item.raw];
        deleteProc.running = true;
    }

    function wipeAll() {
        if (wipeProc.running)
            return;
        wipeProc.running = true;
    }

    IpcHandler {
        target: "clipboard"

        function toggle(): void { Backend.toggleClipboard(); }
        function open(): void { Backend.openClipboard(); }
        function close(): void { Backend.closeClipboard(); }
    }

    Process {
        id: listProc
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                var lines = this.text.split("\n");
                var parsed = [];
                var imageIds = [];
                var imgRe = /^\[\[ binary data .*(png|jpg|jpeg|webp|bmp|gif)/i;

                for (var i = 0; i < lines.length; i++) {
                    var line = lines[i];
                    if (line === "")
                        continue;
                    var tab = line.indexOf("\t");
                    if (tab === -1)
                        continue;
                    var id = line.slice(0, tab);
                    var preview = line.slice(tab + 1);
                    var isImg = imgRe.test(preview);
                    var thumbPath = isImg ? ("/tmp/qs-clip-thumbs/" + id + ".img") : "";
                    if (isImg && imageIds.length < 12)
                        imageIds.push(id);
                    parsed.push({
                        id: id,
                        preview: preview,
                        raw: line,
                        isImage: isImg,
                        thumbPath: thumbPath
                    });
                }

                root.entries = parsed;
                if (root.selectedIndex >= parsed.length)
                    root.selectedIndex = Math.max(0, parsed.length - 1);

                if (imageIds.length > 0 && !thumbProc.running) {
                    thumbProc.command = [
                        "sh", "-c",
                        "mkdir -p /tmp/qs-clip-thumbs; for id in \"$@\"; do f=\"/tmp/qs-clip-thumbs/$id.img\"; [ -s \"$f\" ] || cliphist decode \"$id\" > \"$f\" 2>/dev/null; done",
                        "_"
                    ].concat(imageIds);
                    thumbProc.running = true;
                }
            }
        }
    }

    Process {
        id: thumbProc
        onExited: root.thumbRev += 1
    }

    Process {
        id: deleteProc
        onExited: {
            if (!listProc.running)
                listProc.running = true;
        }
    }

    Process {
        id: wipeProc
        command: ["sh", "-c", "cliphist wipe && rm -rf /tmp/qs-clip-thumbs"]
        onExited: {
            root.entries = [];
            root.selectedIndex = 0;
        }
    }

    OverlayPanel {
        shown: Backend.clipboardOpen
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
                onClicked: Backend.closeClipboard()
            }
        }

        TactileSurface {
            anchors.centerIn: parent
            variant: "chassis"
            width: 640
            height: 540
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
                        text: "CLIPBOARD"
                        font.family: Theme.displayFont
                        font.bold: true
                        font.pixelSize: 18
                        font.letterSpacing: 1.0
                        color: Theme.fg
                    }

                    TactileSurface {
                        variant: "recessed"
                        implicitWidth: countTxt.implicitWidth + 16
                        implicitHeight: 24
                        radius: 6

                        Text {
                            id: countTxt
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
                        implicitWidth: clearTxt.implicitWidth + 20
                        implicitHeight: 28
                        radius: Theme.keyRadius
                        pressed: clearMouse.pressed
                        fillColor: clearMouse.containsMouse ? Theme.powerHoverBg : Theme.powerBg
                        borderColor: clearMouse.containsMouse ? Theme.signal : Theme.borderSubtle

                        Text {
                            id: clearTxt
                            anchors.centerIn: parent
                            text: "LIMPAR"
                            font.family: Theme.monoFont
                            font.bold: true
                            font.pixelSize: 10
                            color: Theme.signal
                        }

                        MouseArea {
                            id: clearMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.wipeAll()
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
                            onClicked: Backend.closeClipboard()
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
                                text: "FILTRAR HISTÓRICO..."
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

                                Keys.onEscapePressed: Backend.closeClipboard()
                                Keys.onDownPressed: {
                                    if (root.filteredEntries.length > 0) {
                                        root.selectedIndex = Math.min(root.filteredEntries.length - 1, root.selectedIndex + 1);
                                        listView.positionViewAtIndex(root.selectedIndex, ListView.Contain);
                                    }
                                }
                                Keys.onUpPressed: {
                                    if (root.filteredEntries.length > 0) {
                                        root.selectedIndex = Math.max(0, root.selectedIndex - 1);
                                        listView.positionViewAtIndex(root.selectedIndex, ListView.Contain);
                                    }
                                }
                                Keys.onReturnPressed: {
                                    if (root.filteredEntries.length > 0)
                                        root.selectItem(root.filteredEntries[root.selectedIndex]);
                                }
                                Keys.onEnterPressed: {
                                    if (root.filteredEntries.length > 0)
                                        root.selectItem(root.filteredEntries[root.selectedIndex]);
                                }
                                Keys.onDeletePressed: {
                                    if (root.filteredEntries.length > 0)
                                        root.deleteItem(root.filteredEntries[root.selectedIndex]);
                                }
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
                        spacing: 6
                        model: root.filteredEntries

                        delegate: TactileSurface {
                            id: rowCard

                            required property var modelData
                            required property int index

                            readonly property bool isSelected: index === root.selectedIndex

                            variant: isSelected ? "raised" : "chassis"
                            width: listView.width
                            height: modelData.isImage ? 72 : 46
                            radius: 8
                            fillColor: isSelected
                                ? Theme.surfaceRaised
                                : (rowMouse.containsMouse ? Theme.hoverBg : Theme.surface)
                            borderColor: isSelected ? Theme.accent : Theme.borderSubtle

                            MouseArea {
                                id: rowMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: root.selectedIndex = rowCard.index
                                onClicked: root.selectItem(rowCard.modelData)
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                spacing: 10

                                Rectangle {
                                    width: 3
                                    height: rowCard.modelData.isImage ? 44 : 20
                                    radius: 1.5
                                    color: rowCard.isSelected ? Theme.accent : Theme.borderSubtle
                                }

                                TactileSurface {
                                    variant: "recessed"
                                    visible: rowCard.modelData.isImage
                                    Layout.preferredWidth: 88
                                    Layout.preferredHeight: 56
                                    radius: 6

                                    Image {
                                        anchors.fill: parent
                                        anchors.margins: 2
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                        cache: false
                                        source: (rowCard.modelData.isImage && root.thumbRev >= 0)
                                            ? ("file://" + rowCard.modelData.thumbPath)
                                            : ""
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: rowCard.modelData.isImage
                                        ? ("󰋩  " + rowCard.modelData.preview)
                                        : rowCard.modelData.preview.replace(/\s+/g, " ")
                                    font.family: Theme.iconFont
                                    font.pixelSize: 13
                                    color: Theme.fg
                                    maximumLineCount: 2
                                    wrapMode: Text.Wrap
                                    elide: Text.ElideRight
                                }

                                TactileSurface {
                                    width: 28
                                    height: 28
                                    radius: 6
                                    pressed: delMouse.pressed
                                    fillColor: delMouse.containsMouse ? Theme.powerHoverBg : Theme.surfaceRecessed
                                    borderColor: delMouse.containsMouse ? Theme.signal : Theme.borderSubtle

                                    Text {
                                        anchors.centerIn: parent
                                        text: "󰆴"
                                        font.family: Theme.iconFont
                                        font.pixelSize: 13
                                        color: delMouse.containsMouse ? Theme.signal : Theme.dim
                                    }

                                    MouseArea {
                                        id: delMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.deleteItem(rowCard.modelData)
                                    }
                                }
                            }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: root.filteredEntries.length === 0
                        text: "HISTÓRICO VAZIO"
                        font.family: Theme.monoFont
                        font.pixelSize: 12
                        color: Theme.dim
                    }
                }

                // Footer
                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: "ENTER COPIAR  ·  DEL REMOVER  ·  ESC FECHAR"
                    font.family: Theme.monoFont
                    font.pixelSize: 10
                    color: Theme.dim
                }
            }
        }
        }
    }
}
