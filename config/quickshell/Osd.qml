import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Scope {
    id: root

    property string kind: "volume"
    property bool showing: false

    function showKind(k) {
        root.kind = k;
        root.showing = true;
        Backend.refreshAll();
        syncTimer.restart();
        hideTimer.restart();
    }

    Connections {
        target: Backend
        function onOsdRequested(kind) {
            root.showKind(kind);
        }
    }

    IpcHandler {
        target: "osd"

        function volume(): void { root.showKind("volume"); }
        function brightness(): void { root.showKind("brightness"); }
    }

    Timer {
        id: syncTimer
        interval: 80
        repeat: false
        onTriggered: Backend.refreshAll()
    }

    Timer {
        id: hideTimer
        interval: 1600
        repeat: false
        onTriggered: root.showing = false
    }

    OverlayPanel {
        shown: root.showing
        layerNamespace: "quickshell-osd"
        anchorTop: false
        anchorLeft: false
        anchorRight: false
        marginBottom: 34
        panelWidth: 280
        panelHeight: 74

        Item {
            id: osdBody
            anchors.fill: parent

            readonly property bool isBright: root.kind === "brightness"
            readonly property bool isMuted: !isBright && Backend.volumeMuted
            readonly property real pct: isBright ? Backend.brightnessPercent : Backend.volumePercent

        TactileSurface {
            anchors.fill: parent
            variant: "chassis"
            radius: 10
            fillColor: Theme.bg
            borderColor: osdBody.isMuted ? Theme.signal : Theme.borderSubtle

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                anchors.topMargin: 10
                anchors.bottomMargin: 10
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: osdBody.isBright ? Backend.brightnessIcon : Backend.volumeIcon
                        font.family: Theme.iconFont
                        font.pixelSize: 17
                        color: osdBody.isMuted ? Theme.signal : Theme.accent
                    }

                    Text {
                        text: osdBody.isBright ? "BRILHO" : (osdBody.isMuted ? "MUDO" : "VOLUME")
                        font.family: Theme.monoFont
                        font.bold: true
                        font.pixelSize: 11
                        font.letterSpacing: 0.8
                        color: osdBody.isMuted ? Theme.signal : Theme.dim
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: osdBody.isBright
                            ? Backend.brightnessLabel
                            : Backend.volumeLabel.toUpperCase()
                        font.family: Theme.displayFont
                        font.bold: true
                        font.pixelSize: 16
                        color: osdBody.isMuted ? Theme.signal : Theme.fg
                    }
                }

                DotMeter {
                    Layout.fillWidth: true
                    implicitHeight: 14
                    dots: 14
                    percent: osdBody.pct
                    muted: osdBody.isMuted
                }
            }
        }
        }
    }
}
