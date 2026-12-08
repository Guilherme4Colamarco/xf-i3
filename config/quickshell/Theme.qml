pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    property bool isDark: true
    property color bg: "#0e0e10"
    property color surface: "#18181c"
    property color surfaceRaised: "#212126"
    property color surfaceRecessed: "#09090b"
    property color bevelLight: "#303038"
    property color bevelDark: "#040406"
    property color borderSubtle: "#292930"
    property color fg: "#f0f0ee"
    property color dim: "#7a7a82"
    property color accent: "#9d5ecb"
    property color signal: "#d71921"
    property color red: "#e24b50"
    property color green: "#53b88b"
    property color yellow: "#dfb14e"

    function blend(base, tint, amount) {
        var b = Qt.color(base);
        var t = Qt.color(tint);
        return Qt.rgba(
            b.r + (t.r - b.r) * amount,
            b.g + (t.g - b.g) * amount,
            b.b + (t.b - b.b) * amount,
            1.0
        );
    }

    readonly property color capsuleBg: bg
    readonly property color mediaCapsuleBg: surface
    readonly property color mediaPillBg: surfaceRaised
    readonly property color hoverBg: blend(surfaceRaised, fg, 0.08)
    readonly property color pressedBg: surfaceRecessed
    readonly property color accentHoverBg: blend(accent, fg, 0.12)
    readonly property color meterTrackBg: surfaceRecessed
    readonly property color powerBg: surfaceRaised
    readonly property color powerHoverBg: blend(surfaceRaised, signal, 0.22)

    readonly property string displayFont: "Doto"
    readonly property string uiFont: "Space Grotesk"
    readonly property string monoFont: "SpaceMono Nerd Font"
    readonly property string iconFont: "JetBrainsMono Nerd Font Propo"

    readonly property int sidebarWidth: 68
    readonly property int pillWidth: 50
    readonly property int chassisRadius: 12
    readonly property int keyRadius: 7
    readonly property int capsuleRadius: 12

    function applyPalette() {
        var raw = paletteFile.text();
        if (!raw || raw.trim() === "")
            return;
        try {
            var data = JSON.parse(raw);
            if (typeof data.dark === "boolean") root.isDark = data.dark;
            if (data.bg) root.bg = data.bg;
            if (data.surface) root.surface = data.surface;
            if (data.fg) root.fg = data.fg;
            if (data.dim) root.dim = data.dim;
            if (data.accent) root.accent = data.accent;
            if (data.red) root.red = data.red;
            if (data.green) root.green = data.green;
            if (data.yellow) root.yellow = data.yellow;

            root.signal = data.signal ? data.signal : "#d71921";
            root.surfaceRaised = data.surface_raised
                ? data.surface_raised
                : blend(root.surface, root.fg, root.isDark ? 0.07 : 0.35);
            root.surfaceRecessed = data.surface_recessed
                ? data.surface_recessed
                : blend(root.bg, root.isDark ? "#000000" : root.dim, root.isDark ? 0.35 : 0.14);
            root.bevelLight = data.bevel_light
                ? data.bevel_light
                : (root.isDark ? blend(root.surface, root.fg, 0.14) : "#ffffff");
            root.bevelDark = data.bevel_dark
                ? data.bevel_dark
                : (root.isDark ? "#040406" : blend(root.bg, "#000000", 0.20));
            root.borderSubtle = data.border_subtle
                ? data.border_subtle
                : blend(root.surface, root.dim, 0.35);
        } catch (e) {
            console.warn("Theme: failed to parse iris colors.json:", e);
        }
    }

    property FileView paletteFile: FileView {
        id: paletteFile
        path: (Quickshell.env("HOME") || "/home/geko") + "/.cache/iris/colors.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.applyPalette()
    }
}
