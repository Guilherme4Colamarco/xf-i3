import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets

// Pure sidebar drawing; geometry comes from the platform wrapper in Sidebar.qml.
Item {
    id: root

    implicitHeight: topGroup.implicitHeight + bottomGroup.implicitHeight + 24

    anchors.fill: parent

    required property var hostWindow
    required property var screen

    SystemClock {
        id: sysClock
        precision: SystemClock.Minutes
    }

            Item {
                width: Theme.sidebarWidth + 6
                anchors {
                    fill: parent
                    topMargin: 10
                    bottomMargin: 10
                    leftMargin: 0
                    rightMargin: 6
                }

                ColumnLayout {
                    anchors.fill: parent
                    spacing: 8

                    // Top group: launcher, overview where available, and workspaces.
                    Column {
                        id: topGroup
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 8

                        Capsule {
                            spacing: 5

                            PillButton {
                                height: 44
                                normalColor: Theme.surfaceRaised
                                hoverColor: Theme.hoverBg
                                onLeftClicked: Backend.openLauncher()

                                Grid {
                                    anchors.centerIn: parent
                                    columns: 3
                                    spacing: 4

                                    Repeater {
                                        model: 9

                                        delegate: Rectangle {
                                            required property int index

                                            width: 4
                                            height: 4
                                            radius: 2
                                            color: index === 4 ? Theme.signal : Theme.fg
                                        }
                                    }
                                }
                            }

                            PillButton {
                                visible: !Backend.isI3
                                height: 38
                                onLeftClicked: Backend.openOverview()

                                Text {
                                    anchors.centerIn: parent
                                    text: "󰕰"
                                    font.family: Theme.iconFont
                                    font.pixelSize: 19
                                    color: Theme.accent
                                }
                            }
                        }

                        Capsule {
                            visible: (!Backend.isI3 || IslandSettings.workspaces) && wsLoader.status === Loader.Ready
                                && wsLoader.item !== null
                                && wsLoader.item.implicitHeight > 0

                            Loader {
                                id: wsLoader
                                source: Backend.isMango
                                    ? "MangoWorkspaces.qml"
                                    : (Backend.isI3 ? "I3Workspaces.qml" : "")
                                onLoaded: {
                                    if (item)
                                        item.screenName = hostWindow.screen.name;
                                }
                            }
                        }
                    }

                    // Spacer
                    Item {
                        visible: !Backend.isI3
                        Layout.fillHeight: !Backend.isI3
                    }

                    // Bottom group: Media/Telemetry + System
                    Column {
                        id: bottomGroup
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 8

                        Capsule {
                            fillColor: Theme.surface
                            spacing: 5

                            PillButton {
                                height: 34
                                visible: Backend.mediaVisible && (!Backend.isI3 || IslandSettings.media)
                                active: Backend.mediaPlaying
                                ledColor: Backend.mediaPlaying ? Theme.accent : Theme.dim
                                onLeftClicked: Backend.mediaPlayPause()
                                onWheelUp: Backend.mediaNext()
                                onWheelDown: Backend.mediaPrev()

                                Text {
                                    anchors.centerIn: parent
                                    text: Backend.mediaIcon
                                    font.family: Theme.iconFont
                                    font.pixelSize: 17
                                    color: Backend.mediaPlaying ? Theme.accent : Theme.fg
                                }
                            }

                            LevelPill {
                                visible: !Backend.isI3 || IslandSettings.volume
                                icon: Backend.volumeIcon
                                label: Backend.volumeLabel
                                percent: Backend.volumePercent
                                muted: Backend.volumeMuted
                                onLeftClicked: Backend.toggleControls()
                                onRightClicked: Backend.openVolumeMixer()
                                onMiddleClicked: Backend.volumeToggleMute()
                                onWheelUp: Backend.volumeStep(1)
                                onWheelDown: Backend.volumeStep(-1)
                            }

                            LevelPill {
                                visible: !Backend.isI3 || IslandSettings.brightness
                                icon: Backend.brightnessIcon
                                label: Backend.brightnessLabel
                                percent: Backend.brightnessPercent
                                onLeftClicked: Backend.toggleControls()
                                onWheelUp: Backend.brightnessStep(1)
                                onWheelDown: Backend.brightnessStep(-1)
                            }

                            PillButton {
                                height: 34
                                visible: !Backend.isI3 || IslandSettings.caffeine
                                active: Backend.caffeineActive
                                ledColor: Backend.caffeineActive ? Theme.accent : "transparent"
                                onLeftClicked: Backend.toggleCaffeine()

                                Text {
                                    anchors.centerIn: parent
                                    text: Backend.caffeineActive ? "󰅶" : "󰾪"
                                    font.family: Theme.iconFont
                                    font.pixelSize: 16
                                    color: Backend.caffeineActive ? Theme.accent : Theme.dim
                                }
                            }
                        }

                        Capsule {
                            spacing: 5

                            PillButton {
                                height: 32
                                visible: (Backend.isMango && Backend.mangoLayoutFor(hostWindow.screen.name) !== "") || (Backend.isI3 && IslandSettings.layout)
                                onLeftClicked: Backend.isI3 ? Backend.i3SwitchLayout() : Backend.mangoSwitchLayout()
                                onRightClicked: Backend.toggleLayouts()

                                Text {
                                    anchors.centerIn: parent
                                    text: Backend.isI3
                                        ? Backend.i3Layout
                                        : Backend.mangoLayoutFor(hostWindow.screen.name).toUpperCase()
                                    font.family: Theme.monoFont
                                    font.bold: true
                                    font.pixelSize: 10
                                    color: Theme.accent
                                }
                            }

                            PillButton {
                                height: 70
                                visible: !Backend.isI3 || IslandSettings.clock
                                elevated: false
                                normalColor: Theme.surfaceRecessed
                                hoverColor: Theme.surface
                                onLeftClicked: Backend.toggleControls()

                                Column {
                                    anchors.centerIn: parent
                                    spacing: 0

                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: Qt.formatDateTime(sysClock.date, "HH")
                                        font.family: Theme.displayFont
                                        font.bold: true
                                        font.pixelSize: 20
                                        color: Theme.fg
                                    }

                                    Row {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        spacing: 4
                                        topPadding: 1
                                        bottomPadding: 1

                                        Rectangle { width: 3; height: 3; radius: 1.5; color: Theme.dim }
                                        Rectangle { width: 3; height: 3; radius: 1.5; color: Theme.signal }
                                    }

                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: Qt.formatDateTime(sysClock.date, "mm")
                                        font.family: Theme.displayFont
                                        font.bold: true
                                        font.pixelSize: 20
                                        color: Theme.accent
                                    }

                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        topPadding: 2
                                        text: Qt.formatDateTime(sysClock.date, "dd.MM")
                                        font.family: Theme.monoFont
                                        font.bold: true
                                        font.pixelSize: 9
                                        color: Theme.dim
                                    }
                                }
                            }

                            TactileSurface {
                                variant: "recessed"
                                width: Theme.pillWidth
                                implicitHeight: trayCol.implicitHeight + 10
                                visible: (!Backend.isI3 || IslandSettings.tray) && hostWindow.screen === Quickshell.screens[0] && trayRepeater.count > 0

                                Column {
                                    id: trayCol
                                    anchors.centerIn: parent
                                    spacing: 6

                                    Repeater {
                                        id: trayRepeater
                                        model: SystemTray.items

                                        delegate: Item {
                                            required property var modelData

                                            width: 24
                                            height: 24

                                            IconImage {
                                                anchors.centerIn: parent
                                                width: 18
                                                height: 18
                                                source: modelData.icon
                                            }

                                            QsMenuAnchor {
                                                id: trayMenu
                                                anchor.window: hostWindow
                                                anchor.item: parent
                                                menu: modelData.menu
                                            }

                                            MouseArea {
                                                anchors.fill: parent
                                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: mouse => {
                                                    if (mouse.button === Qt.RightButton) {
                                                        if (modelData.hasMenu)
                                                            trayMenu.open();
                                                    } else {
                                                        if (modelData.onlyMenu && modelData.hasMenu)
                                                            trayMenu.open();
                                                        else
                                                            modelData.activate();
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            PillButton {
                                visible: Backend.isI3
                                height: 34
                                onLeftClicked: Backend.toggleIslandSettings()
                                Text {
                                    anchors.centerIn: parent
                                    text: "⚙"
                                    font.family: Theme.uiFont
                                    font.pixelSize: 18
                                    color: Theme.fg
                                }
                            }

                            PillButton {
                                visible: !Backend.isI3 || IslandSettings.power
                                height: 38
                                normalColor: Theme.powerBg
                                hoverColor: Theme.powerHoverBg
                                ledColor: Theme.signal
                                onLeftClicked: Backend.openPowerMenu()

                                Text {
                                    anchors.centerIn: parent
                                    text: "⏻"
                                    font.family: Theme.iconFont
                                    font.pixelSize: 19
                                    color: Theme.signal
                                }
                            }
                        }
                    }
                }
            }
        }

