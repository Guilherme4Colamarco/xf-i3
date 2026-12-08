import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets

Scope {
    id: root

    property string query: ""
    property int selectedIndex: 0
    property var usageCounts: ({})

    readonly property var allEntries: {
        var vals = DesktopEntries.applications.values || [];
        var out = [];
        for (var i = 0; i < vals.length; i++) {
            var e = vals[i];
            if (!e || e.noDisplay || !e.name)
                continue;
            var kw = Array.isArray(e.keywords) ? e.keywords.join(" ") : "";
            var sub = e.genericName || e.comment || e.id || "";
            out.push({
                entry: e,
                id: e.id || e.name,
                name: e.name,
                subtitle: sub,
                icon: e.icon || "",
                searchBlob: (e.name + " " + (e.genericName || "") + " " + (e.comment || "") + " " + kw + " " + (e.id || "")).toLowerCase()
            });
        }
        out.sort(function(a, b) {
            var ua = root.usageCounts[a.id] || 0;
            var ub = root.usageCounts[b.id] || 0;
            if (ua !== ub)
                return ub - ua;
            return a.name.toLowerCase().localeCompare(b.name.toLowerCase());
        });
        return out;
    }

    readonly property var calcResult: {
        var q = root.query.trim();
        if (q.indexOf("=") !== 0)
            return null;
        var expr = q.slice(1).trim();
        if (expr === "" || !/^[0-9+\-*/().%\s]+$/.test(expr))
            return null;
        try {
            var val = Function('"use strict"; return (' + expr + ');')();
            if (typeof val === "number" && isFinite(val)) {
                var formatted = Number.isInteger(val) ? String(val) : String(Math.round(val * 1000000) / 1000000);
                return {
                    isCalc: true,
                    id: "__calc__",
                    name: "= " + formatted,
                    subtitle: "CALC // ENTER COPIA RESULTADO (" + expr + ")",
                    value: formatted,
                    icon: ""
                };
            }
        } catch (err) {
        }
        return null;
    }

    readonly property var filteredEntries: {
        var list = root.allEntries || [];
        var q = root.query.trim().toLowerCase();
        var out = [];
        if (root.calcResult)
            out.push(root.calcResult);

        if (q === "") {
            for (var i = 0; i < list.length; i++)
                out.push(list[i]);
            return out;
        }
        if (q.indexOf("=") === 0 && root.calcResult)
            return out;

        var tokens = q.split(/\s+/);
        for (var j = 0; j < list.length; j++) {
            var item = list[j];
            var ok = true;
            for (var t = 0; t < tokens.length; t++) {
                if (tokens[t] !== "" && item.searchBlob.indexOf(tokens[t]) === -1) {
                    ok = false;
                    break;
                }
            }
            if (ok)
                out.push(item);
        }
        return out;
    }

    onFilteredEntriesChanged: {
        if (selectedIndex >= filteredEntries.length)
            selectedIndex = Math.max(0, filteredEntries.length - 1);
    }

    Connections {
        target: Backend
        function onLauncherOpenChanged() {
            if (Backend.launcherOpen) {
                root.query = "";
                root.selectedIndex = 0;
            }
        }
    }

    function activateItem(item) {
        if (!item)
            return;
        if (item.isCalc) {
            if (Backend.isWayland)
                Quickshell.execDetached(["wl-copy", item.value]);
            else
                Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | xclip -selection clipboard", "_", item.value]);
            Backend.closeLauncher();
            return;
        }
        var nextCounts = Object.assign({}, root.usageCounts);
        nextCounts[item.id] = (nextCounts[item.id] || 0) + 1;
        root.usageCounts = nextCounts;
        Backend.closeLauncher();
        if (item.entry)
            item.entry.execute();
    }

    IpcHandler {
        target: "launcher"

        function toggle(): void { Backend.toggleLauncher(); }
        function open(): void { Backend.openLauncherPopup(); }
        function close(): void { Backend.closeLauncher(); }
    }

    OverlayPanel {
        shown: Backend.launcherOpen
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
                onClicked: Backend.closeLauncher()
            }
        }

        TactileSurface {
            anchors.centerIn: parent
            variant: "chassis"
            width: 620
            height: 520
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
                        color: Theme.signal
                    }

                    Text {
                        text: "APPS"
                        font.family: Theme.displayFont
                        font.bold: true
                        font.pixelSize: 18
                        font.letterSpacing: 1.0
                        color: Theme.fg
                    }

                    TactileSurface {
                        variant: "recessed"
                        implicitWidth: appCountTxt.implicitWidth + 16
                        implicitHeight: 24
                        radius: 6

                        Text {
                            id: appCountTxt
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
                            onClicked: Backend.closeLauncher()
                        }
                    }
                }

                // Search input
                TactileSurface {
                    variant: "recessed"
                    Layout.fillWidth: true
                    height: 42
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
                                text: "BUSCAR APPS OU =CALC..."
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
                                font.pixelSize: 14
                                color: Theme.fg
                                selectionColor: Theme.accent
                                selectedTextColor: Theme.bg
                                clip: true

                                onTextChanged: {
                                    root.query = text;
                                    root.selectedIndex = 0;
                                }

                                Keys.onEscapePressed: Backend.closeLauncher()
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
                                Keys.onPressed: event => {
                                    if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_J) {
                                        if (root.filteredEntries.length > 0) {
                                            root.selectedIndex = Math.min(root.filteredEntries.length - 1, root.selectedIndex + 1);
                                            listView.positionViewAtIndex(root.selectedIndex, ListView.Contain);
                                        }
                                        event.accepted = true;
                                    } else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_K) {
                                        if (root.filteredEntries.length > 0) {
                                            root.selectedIndex = Math.max(0, root.selectedIndex - 1);
                                            listView.positionViewAtIndex(root.selectedIndex, ListView.Contain);
                                        }
                                        event.accepted = true;
                                    }
                                }
                                Keys.onReturnPressed: {
                                    if (root.filteredEntries.length > 0)
                                        root.activateItem(root.filteredEntries[root.selectedIndex]);
                                }
                                Keys.onEnterPressed: {
                                    if (root.filteredEntries.length > 0)
                                        root.activateItem(root.filteredEntries[root.selectedIndex]);
                                }
                            }
                        }
                    }
                }

                // Applications list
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
                            id: appCard

                            required property var modelData
                            required property int index

                            readonly property bool isSelected: index === root.selectedIndex

                            variant: isSelected ? "raised" : "chassis"
                            pressed: appMouse.pressed
                            width: listView.width
                            height: 52
                            radius: 8
                            fillColor: isSelected
                                ? Theme.surfaceRaised
                                : (appMouse.containsMouse ? Theme.hoverBg : Theme.surface)
                            borderColor: isSelected ? Theme.accent : Theme.borderSubtle

                            MouseArea {
                                id: appMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: root.selectedIndex = appCard.index
                                onClicked: root.activateItem(appCard.modelData)
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 12
                                spacing: 10

                                Rectangle {
                                    width: 3
                                    height: 24
                                    radius: 1.5
                                    color: appCard.isSelected
                                        ? (appCard.modelData.isCalc ? Theme.signal : Theme.accent)
                                        : Theme.borderSubtle
                                }

                                TactileSurface {
                                    variant: "recessed"
                                    Layout.preferredWidth: 34
                                    Layout.preferredHeight: 34
                                    radius: 7

                                    IconImage {
                                        anchors.centerIn: parent
                                        width: 22
                                        height: 22
                                        visible: !appCard.modelData.isCalc && status === Image.Ready
                                        source: appCard.modelData.icon
                                            ? Quickshell.iconPath(appCard.modelData.icon, true)
                                            : ""
                                    }

                                    Text {
                                        anchors.centerIn: parent
                                        visible: appCard.modelData.isCalc || !appCard.modelData.icon
                                        text: appCard.modelData.isCalc ? "󰃬" : "󰣆"
                                        font.family: Theme.iconFont
                                        font.pixelSize: 16
                                        color: appCard.modelData.isCalc ? Theme.signal : Theme.accent
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1

                                    Text {
                                        Layout.fillWidth: true
                                        text: appCard.modelData.name
                                        font.family: Theme.uiFont
                                        font.weight: Font.DemiBold
                                        font.pixelSize: 14
                                        color: appCard.isSelected ? Theme.fg : Qt.alpha(Theme.fg, 0.92)
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        visible: appCard.modelData.subtitle !== ""
                                        text: appCard.modelData.subtitle
                                        font.family: Theme.monoFont
                                        font.pixelSize: 10
                                        color: Theme.dim
                                        elide: Text.ElideRight
                                    }
                                }
                            }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: root.filteredEntries.length === 0
                        text: "NENHUM RESULTADO"
                        font.family: Theme.monoFont
                        font.pixelSize: 12
                        color: Theme.dim
                    }
                }

                // Footer
                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: "ENTER ABRIR  ·  = CALCULAR  ·  ESC FECHAR"
                    font.family: Theme.monoFont
                    font.pixelSize: 10
                    color: Theme.dim
                }
            }
        }
        }
    }
}
