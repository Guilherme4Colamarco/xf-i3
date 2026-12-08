pragma Singleton

import QtQuick
import QtCore
import Quickshell

Settings {
    location: "file://" + (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/quickshell-island.conf"

    property int width: 88
    property real scale: 0.85
    property string side: "left"
    property string alignment: "center"
    property real opacity: 0.95
    property int taper: 16

    property bool workspaces: true
    property bool media: true
    property bool volume: true
    property bool brightness: true
    property bool caffeine: true
    property bool layout: true
    property bool clock: true
    property bool tray: true
    property bool power: true
}
