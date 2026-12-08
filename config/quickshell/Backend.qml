pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    readonly property string homeDir: Quickshell.env("HOME") || "/home/geko"
    readonly property string runtimeDir: Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"
    readonly property bool isMango: Boolean(Quickshell.env("MANGO_INSTANCE_SIGNATURE"))
    readonly property bool isI3: !isMango && Boolean(Quickshell.env("I3SOCK"))
    readonly property bool isWayland: Boolean(Quickshell.env("WAYLAND_DISPLAY"))

    // MangoWM & i3 state
    property var mangoTagsByMonitor: ({})
    property var mangoLayoutByMonitor: ({})
    property string i3Layout: "SPLITH"

    // Media state
    property bool mediaVisible: false
    property bool mediaPlaying: false
    property string mediaIcon: "󰎈"
    property string mediaTooltip: "Mídia"

    // Volume state
    property int volumePercent: 0
    property bool volumeMuted: false
    property string volumeLabel: "--"
    property string volumeIcon: "󰝟"

    // Brightness state
    property int brightnessPercent: 0
    property string brightnessLabel: "?"
    property string brightnessIcon: "󰃠"

    // Caffeine state
    property bool caffeineActive: false

    // Shared UI overlay state
    property bool sidebarVisible: true
    property bool clipboardOpen: false
    property bool wallpaperOpen: false
    property bool launcherOpen: false
    property bool powerOpen: false
    property bool layoutsOpen: false
    property bool keybindsOpen: false
    property bool controlsOpen: false
    property bool islandSettingsOpen: false

    readonly property bool popupOpen: clipboardOpen || wallpaperOpen || launcherOpen
        || powerOpen || layoutsOpen || keybindsOpen || controlsOpen || islandSettingsOpen

    onPopupOpenChanged: {
        if (isI3 && !popupOpen)
            Qt.callLater(restoreI3Focus);
    }

    function restoreI3Focus() {
        if (!popupOpen)
            Quickshell.execDetached(["python3", Quickshell.shellPath("restore-i3-focus.py")]);
    }

    signal osdRequested(string kind)

    function parseMangoTags(line) {
        if (!line || line.trim() === "")
            return;
        try {
            var data = JSON.parse(line);
            var entries = data.all_tags;
            if (!Array.isArray(entries))
                return;

            var tagsMap = {};
            var layoutMap = {};

            for (var i = 0; i < entries.length; i++) {
                var monEntry = entries[i];
                var monName = monEntry.monitor || "";
                var allTags = Array.isArray(monEntry.tags) ? monEntry.tags : [];
                var visibleTags = [];
                var activeLayout = "";

                for (var j = 0; j < allTags.length; j++) {
                    var t = allTags[j];
                    if (t.is_active && t.layout)
                        activeLayout = t.layout;
                    if (t.is_active || t.is_urgent || t.client_count > 0)
                        visibleTags.push(t);
                }

                if (activeLayout === "" && allTags.length > 0 && allTags[0].layout)
                    activeLayout = allTags[0].layout;

                tagsMap[monName] = visibleTags;
                layoutMap[monName] = activeLayout;
            }

            root.mangoTagsByMonitor = tagsMap;
            root.mangoLayoutByMonitor = layoutMap;
        } catch (e) {
            console.warn("Backend: failed to parse mmsg all-tags:", e);
        }
    }

    function mangoTagsFor(monName) {
        if (mangoTagsByMonitor[monName] !== undefined)
            return mangoTagsByMonitor[monName];
        var keys = Object.keys(mangoTagsByMonitor);
        if (keys.length === 1)
            return mangoTagsByMonitor[keys[0]];
        return [];
    }

    function mangoLayoutFor(monName) {
        if (mangoLayoutByMonitor[monName] !== undefined)
            return mangoLayoutByMonitor[monName];
        var keys = Object.keys(mangoLayoutByMonitor);
        if (keys.length === 1)
            return mangoLayoutByMonitor[keys[0]];
        return "";
    }

    function mangoViewTag(idx) {
        Quickshell.execDetached(["mmsg", "dispatch", "view," + idx + ",0"]);
    }

    function mangoToggleTag(idx) {
        Quickshell.execDetached(["mmsg", "dispatch", "toggleview," + idx]);
    }

    function mangoStepTag(dir) {
        Quickshell.execDetached(["mmsg", "dispatch", (dir < 0 ? "viewtoleft" : "viewtoright") + ",0"]);
    }

    function mangoSwitchLayout() {
        Quickshell.execDetached(["mmsg", "dispatch", "switch_layout"]);
    }

    function i3SwitchLayout() {
        Quickshell.execDetached(["i3-msg", "-q", "layout toggle split tabbed stacking"]);
        delayedRefreshTimer.restart();
    }

    function i3SetLayout(mode) {
        var commands = {
            splith: ["i3-msg", "-q", "floating disable; split h; layout splith"],
            splitv: ["i3-msg", "-q", "floating disable; split v; layout splitv"],
            tabbed: ["i3-msg", "-q", "floating disable; layout tabbed"],
            stacking: ["i3-msg", "-q", "floating disable; layout stacking"],
            floating: [homeDir + "/.local/bin/i3-desktop-mode"]
        };

        Quickshell.execDetached(commands[mode]);
        delayedRefreshTimer.restart();
    }

    function closeAllPopups() {
        clipboardOpen = false;
        wallpaperOpen = false;
        launcherOpen = false;
        powerOpen = false;
        layoutsOpen = false;
        keybindsOpen = false;
        controlsOpen = false;
        islandSettingsOpen = false;
    }

    function openIslandSettings() {
        closeAllPopups();
        islandSettingsOpen = true;
    }

    function closeIslandSettings() {
        islandSettingsOpen = false;
    }

    function toggleIslandSettings() {
        if (islandSettingsOpen)
            closeIslandSettings();
        else
            openIslandSettings();
    }

    function openLauncher() {
        toggleLauncher();
    }

    function openOverview() {
        if (isMango)
            Quickshell.execDetached(["mmsg", "dispatch", "toggleworkspaceoverview,all"]);
        else if (!isI3)
            Quickshell.execDetached(["sh", "-c", "DISPLAY=${DISPLAY%.0} skippy-xd --expose"]);
    }

    function toggleSidebar() {
        sidebarVisible = !sidebarVisible;
    }

    function openClipboard() {
        closeAllPopups();
        clipboardOpen = true;
    }

    function closeClipboard() {
        clipboardOpen = false;
    }

    function toggleClipboard() {
        if (clipboardOpen)
            closeClipboard();
        else
            openClipboard();
    }

    function openWallpaper() {
        closeAllPopups();
        wallpaperOpen = true;
    }

    function closeWallpaper() {
        wallpaperOpen = false;
    }

    function toggleWallpaper() {
        if (wallpaperOpen)
            closeWallpaper();
        else
            openWallpaper();
    }

    function openLauncherPopup() {
        closeAllPopups();
        launcherOpen = true;
    }

    function closeLauncher() {
        launcherOpen = false;
    }

    function toggleLauncher() {
        if (launcherOpen)
            closeLauncher();
        else
            openLauncherPopup();
    }

    function openPowerPopup() {
        closeAllPopups();
        powerOpen = true;
    }

    function closePower() {
        powerOpen = false;
    }

    function togglePower() {
        if (powerOpen)
            closePower();
        else
            openPowerPopup();
    }

    function openLayoutsPopup() {
        closeAllPopups();
        layoutsOpen = true;
    }

    function closeLayouts() {
        layoutsOpen = false;
    }

    function toggleLayouts() {
        if (layoutsOpen)
            closeLayouts();
        else
            openLayoutsPopup();
    }

    function openKeybindsPopup() {
        closeAllPopups();
        keybindsOpen = true;
    }

    function closeKeybinds() {
        keybindsOpen = false;
    }

    function toggleKeybinds() {
        if (keybindsOpen)
            closeKeybinds();
        else
            openKeybindsPopup();
    }

    function openControlsPopup() {
        closeAllPopups();
        controlsOpen = true;
    }

    function closeControls() {
        controlsOpen = false;
    }

    function toggleControls() {
        if (controlsOpen)
            closeControls();
        else
            openControlsPopup();
    }

    function mangoOpenLayouts() {
        toggleLayouts();
    }

    function openPowerMenu() {
        togglePower();
    }

    function lockSession() {
        if (isMango)
            Quickshell.execDetached(["sh", "-c", "command -v swaylock >/dev/null && swaylock -f -C \"$HOME/.cache/iris/swaylock\""]);
        else if (isI3)
            Quickshell.execDetached([homeDir + "/.local/bin/i3-lock"]);
        else
            Quickshell.execDetached(["xfce4-screensaver-command", "--lock"]);
    }

    function suspendSession() {
        if (isMango)
            Quickshell.execDetached(["sh", "-c", "(command -v swaylock >/dev/null && swaylock -f -C \"$HOME/.cache/iris/swaylock\"); systemctl suspend"]);
        else if (isI3)
            Quickshell.execDetached(["sh", "-c", "\"$HOME/.local/bin/i3-lock\"; systemctl suspend"]);
        else
            Quickshell.execDetached(["systemctl", "suspend"]);
    }

    function logoutSession() {
        if (isMango)
            Quickshell.execDetached(["mmsg", "dispatch", "quit"]);
        else if (isI3)
            Quickshell.execDetached(["i3-msg", "exit"]);
        else
            Quickshell.execDetached(["xfce4-session-logout"]);
    }

    function rebootSession() {
        Quickshell.execDetached(["systemctl", "reboot"]);
    }

    function poweroffSession() {
        Quickshell.execDetached(["systemctl", "poweroff"]);
    }

    function triggerOsd(kind) {
        refreshAll();
        osdRequested(kind);
    }

    function mediaPlayPause() {
        Quickshell.execDetached(["playerctl", "play-pause"]);
        delayedRefreshTimer.restart();
    }

    function mediaNext() {
        Quickshell.execDetached(["playerctl", "next"]);
        delayedRefreshTimer.restart();
    }

    function mediaPrev() {
        Quickshell.execDetached(["playerctl", "previous"]);
        delayedRefreshTimer.restart();
    }

    function openVolumeMixer() {
        Quickshell.execDetached(["pavucontrol"]);
    }

    function volumeToggleMute() {
        Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]);
        delayedRefreshTimer.restart();
    }

    function volumeStep(delta) {
        if (delta > 0)
            Quickshell.execDetached(["wpctl", "set-volume", "-l", "1.0", "@DEFAULT_AUDIO_SINK@", "5%+"]);
        else
            Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", "5%-"]);
        delayedRefreshTimer.restart();
    }

    function openBrightnessMenu() {
        toggleControls();
    }

    function setBrightness(val) {
        var clamped = Math.max(0, Math.min(100, Math.round(val)));
        Quickshell.execDetached(["sh", "-c", "BRILHO_NO_OSD=1 brilho set \"$1\"", "_", String(clamped)]);
        root.brightnessPercent = clamped;
        root.brightnessLabel = clamped + "%";
        delayedRefreshTimer.restart();
    }

    function brightnessStep(dir) {
        Quickshell.execDetached(["sh", "-c", "BRILHO_NO_OSD=1 brilho \"$1\"", "_", dir > 0 ? "up" : "down"]);
        delayedRefreshTimer.restart();
    }

    function toggleCaffeine() {
        if (isWayland) {
            var next = !root.caffeineActive;
            root.caffeineActive = next;
            var flag = runtimeDir + "/caffeine.on";
            if (next)
                Quickshell.execDetached(["touch", flag]);
            else
                Quickshell.execDetached(["rm", "-f", flag]);
        } else {
            Quickshell.execDetached(["caffeine", "toggle"]);
            delayedRefreshTimer.restart();
        }
    }

    function refreshAll() {
        if (!mediaProc.running) mediaProc.running = true;
        if (!volumeProc.running) volumeProc.running = true;
        if (!brightnessProc.running) brightnessProc.running = true;
        if (!caffeineProc.running) caffeineProc.running = true;
        if (root.isI3 && !i3LayoutProc.running) i3LayoutProc.running = true;
    }

    property Process i3LayoutProc: Process {
        id: i3LayoutProc
        command: [
            "sh", "-c",
            "i3-msg -t get_tree | jq -r 'recurse(.nodes[]?, .floating_nodes[]?) | select(.nodes? and ([.nodes[]?, .floating_nodes[]?] | any(.focused == true))) | if ([.floating_nodes[]?] | any(.focused == true)) then \"FLOAT\" else .layout end' | tail -n1"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                var raw = this.text.trim().toLowerCase();
                if (raw === "splith")
                    root.i3Layout = "SPLITH";
                else if (raw === "splitv")
                    root.i3Layout = "SPLITV";
                else if (raw === "tabbed")
                    root.i3Layout = "TABBED";
                else if (raw === "stacking")
                    root.i3Layout = "STACK";
                else if (raw === "float")
                    root.i3Layout = "FLOAT";
            }
        }
    }

    property Process mangoWatchProc: Process {
        id: mangoWatchProc
        running: root.isMango
        command: ["mmsg", "watch", "all-tags"]
        stdout: SplitParser {
            onRead: line => root.parseMangoTags(line)
        }
    }

    property Process mediaProc: Process {
        id: mediaProc
        command: [
            "sh", "-c",
            "st=$(playerctl status 2>/dev/null) || exit 0; printf '%s\\n%s\\n%s\\n' \"$st\" \"$(playerctl metadata artist 2>/dev/null)\" \"$(playerctl metadata title 2>/dev/null)\""
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                var lines = this.text.split("\n");
                var st = (lines[0] || "").trim();
                var artist = (lines[1] || "").trim();
                var title = (lines[2] || "").trim();

                if ((st !== "Playing" && st !== "Paused") || title === "") {
                    root.mediaVisible = false;
                    root.mediaPlaying = false;
                    return;
                }

                root.mediaPlaying = (st === "Playing");
                root.mediaIcon = root.mediaPlaying ? "󰎈" : "󰏤";
                var label = artist !== "" ? (artist + " - " + title) : title;
                root.mediaTooltip = label + " (" + (root.mediaPlaying ? "Tocando" : "Pausado") + ")";
                root.mediaVisible = true;
            }
        }
    }

    property Process volumeProc: Process {
        id: volumeProc
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"]
        stdout: StdioCollector {
            onStreamFinished: {
                var out = this.text.trim();
                if (out === "") {
                    root.volumeIcon = "󰝟";
                    root.volumeLabel = "--";
                    root.volumePercent = 0;
                    root.volumeMuted = false;
                    return;
                }
                if (out.indexOf("MUTED") !== -1) {
                    root.volumeIcon = "󰝟";
                    root.volumeLabel = "mudo";
                    root.volumePercent = 0;
                    root.volumeMuted = true;
                    return;
                }
                var m = out.match(/Volume:\s*([\d.]+)/);
                if (!m)
                    return;
                var pct = Math.round(parseFloat(m[1]) * 100);
                root.volumeMuted = false;
                root.volumePercent = pct;
                root.volumeLabel = pct + "%";
                if (pct === 0)
                    root.volumeIcon = "󰝟";
                else if (pct < 35)
                    root.volumeIcon = "󰕿";
                else if (pct < 70)
                    root.volumeIcon = "󰖀";
                else
                    root.volumeIcon = "󰕾";
            }
        }
    }

    property Process brightnessProc: Process {
        id: brightnessProc
        command: [
            "sh", "-c",
            "f=\"${XDG_RUNTIME_DIR:-/tmp}/brilho/current\"; if [ -r \"$f\" ]; then cat \"$f\"; else brilho get 2>/dev/null; fi"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                var val = parseInt(this.text.trim(), 10);
                if (isNaN(val)) {
                    root.brightnessIcon = "󰃠";
                    root.brightnessLabel = "?";
                    root.brightnessPercent = 0;
                    return;
                }
                root.brightnessPercent = val;
                root.brightnessLabel = val + "%";
                if (val <= 30)
                    root.brightnessIcon = "󰃞";
                else if (val <= 70)
                    root.brightnessIcon = "󰃟";
                else
                    root.brightnessIcon = "󰃠";
            }
        }
    }

    property Process caffeineProc: Process {
        id: caffeineProc
        command: [
            "sh", "-c",
            "[ -f \"${XDG_RUNTIME_DIR:-/tmp}/caffeine.on\" ] && echo 1 || echo 0"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                root.caffeineActive = (this.text.trim() === "1");
            }
        }
    }

    property Timer delayedRefreshTimer: Timer {
        id: delayedRefreshTimer
        interval: 150
        repeat: false
        onTriggered: root.refreshAll()
    }

    property Timer pollTimer: Timer {
        id: pollTimer
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refreshAll()
    }
}
