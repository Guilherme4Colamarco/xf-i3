import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Scope {
    id: root

    IpcHandler {
        target: "island"
        function toggle(): void { Backend.toggleIslandSettings(); }
        function open(): void { Backend.openIslandSettings(); }
        function close(): void { Backend.closeIslandSettings(); }
    }

    OverlayPanel {
        shown: Backend.islandSettingsOpen
        grabKeyboard: true

        Item {
            anchors.fill: parent
            Component.onCompleted: Qt.callLater(() => panel.forceActiveFocus())

            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(0, 0, 0, 0.45)
                MouseArea {
                    anchors.fill: parent
                    onClicked: Backend.closeIslandSettings()
                }
            }

            TactileSurface {
                id: panel
                anchors.centerIn: parent
                width: 540
                height: Math.min(620, parent.height - 30)
                variant: "chassis"
                focus: true
                Keys.onEscapePressed: Backend.closeIslandSettings()
                MouseArea { anchors.fill: parent }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 20
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: "CONFIGURAÇÕES DA ILHA"
                            color: Theme.fg
                            font.family: Theme.displayFont
                            font.pixelSize: 20
                            Layout.fillWidth: true
                        }
                        Button { text: "✕"; onClicked: Backend.closeIslandSettings() }
                    }

                    ScrollView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        contentWidth: availableWidth

                        ColumnLayout {
                            width: parent.width
                            spacing: 8

                            Label { text: "POSIÇÃO"; color: Theme.accent; font.family: Theme.monoFont }
                            RowLayout {
                                Label { text: "Lado"; color: Theme.fg; Layout.fillWidth: true }
                                ComboBox {
                                    model: ["Esquerda", "Direita"]
                                    currentIndex: IslandSettings.side === "right" ? 1 : 0
                                    onActivated: IslandSettings.side = currentIndex === 1 ? "right" : "left"
                                }
                            }
                            RowLayout {
                                Label { text: "Alinhamento"; color: Theme.fg; Layout.fillWidth: true }
                                ComboBox {
                                    model: ["Topo", "Centro", "Base"]
                                    currentIndex: ["top", "center", "bottom"].indexOf(IslandSettings.alignment)
                                    onActivated: IslandSettings.alignment = ["top", "center", "bottom"][currentIndex]
                                }
                            }

                            Label { text: "FORMATO"; color: Theme.accent; font.family: Theme.monoFont }
                            RowLayout {
                                Label { text: "Largura"; color: Theme.fg; Layout.preferredWidth: 130 }
                                Slider { from: 78; to: 160; stepSize: 2; value: IslandSettings.width; Layout.fillWidth: true; onMoved: IslandSettings.width = value }
                                Label { text: IslandSettings.width + " px"; color: Theme.fg }
                            }
                            RowLayout {
                                Label { text: "Escala"; color: Theme.fg; Layout.preferredWidth: 130 }
                                Slider { from: 0.65; to: 1.05; stepSize: 0.05; value: IslandSettings.scale; Layout.fillWidth: true; onMoved: IslandSettings.scale = value }
                                Label { text: Math.round(IslandSettings.scale * 100) + "%"; color: Theme.fg }
                            }
                            RowLayout {
                                Label { text: "Inclinação"; color: Theme.fg; Layout.preferredWidth: 130 }
                                Slider { from: 0; to: 32; stepSize: 1; value: IslandSettings.taper; Layout.fillWidth: true; onMoved: IslandSettings.taper = value }
                                Label { text: IslandSettings.taper + " px"; color: Theme.fg }
                            }
                            RowLayout {
                                Label { text: "Opacidade"; color: Theme.fg; Layout.preferredWidth: 130 }
                                Slider { from: 0.35; to: 1; stepSize: 0.05; value: IslandSettings.opacity; Layout.fillWidth: true; onMoved: IslandSettings.opacity = value }
                                Label { text: Math.round(IslandSettings.opacity * 100) + "%"; color: Theme.fg }
                            }

                            Label { text: "ITENS VISÍVEIS"; color: Theme.accent; font.family: Theme.monoFont }
                            GridLayout {
                                columns: 2
                                Layout.fillWidth: true
                                Repeater {
                                    model: [
                                        { label: "Áreas de trabalho", key: "workspaces" },
                                        { label: "Mídia", key: "media" },
                                        { label: "Volume", key: "volume" },
                                        { label: "Brilho", key: "brightness" },
                                        { label: "Cafeína", key: "caffeine" },
                                        { label: "Layout", key: "layout" },
                                        { label: "Relógio", key: "clock" },
                                        { label: "Bandeja", key: "tray" },
                                        { label: "Energia", key: "power" }
                                    ]
                                    delegate: CheckBox {
                                        required property var modelData
                                        text: modelData.label
                                        id: itemCheck
                                        indicator: Rectangle {
                                            implicitWidth: 18
                                            implicitHeight: 18
                                            x: 0
                                            y: (itemCheck.height - height) / 2
                                            radius: 3
                                            color: itemCheck.checked ? Theme.accent : Theme.surfaceRecessed
                                            border.color: Theme.borderSubtle
                                            Text {
                                                anchors.centerIn: parent
                                                text: itemCheck.checked ? "✓" : ""
                                                color: Theme.bg
                                                font.bold: true
                                            }
                                        }
                                        contentItem: Text {
                                            leftPadding: 26
                                            verticalAlignment: Text.AlignVCenter
                                            text: itemCheck.text
                                            color: Theme.fg
                                            font.family: Theme.uiFont
                                            font.pixelSize: 13
                                        }
                                        checked: IslandSettings[modelData.key]
                                        onToggled: IslandSettings[modelData.key] = checked
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
