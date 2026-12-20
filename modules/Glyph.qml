pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.services

// Glyph strip along the bottom edge of the primary monitor + system sounds.
Scope {
    id: root
    readonly property var screen: Quickshell.screens.find(s => s.name === Settings.primaryScreen) ?? Quickshell.screens[0]
    readonly property bool fullscreen: Ui.fullscreenOn(screen?.name ?? "")

    // ---------- sounds ----------
    function play(name) {
        if (Settings.sounds) Quickshell.execDetached(["pw-play", "--volume", "0.6", `${Settings.soundDir}/${name}.wav`]);
    }
    Connections {
        target: Ui
        function onLockedChanged() { root.play(Ui.locked ? "lock" : "unlock"); }
    }
    property bool tickReady: true
    property bool volumeArmed: false   // ignore the first value after startup
    Timer { interval: 1500; running: true; onTriggered: root.volumeArmed = true }
    Timer { id: tickCooldown; interval: 70; onTriggered: root.tickReady = true }
    Connections {
        target: Audio
        function onVolumeChanged() {
            if (!Settings.volumeTick || !root.volumeArmed || !root.tickReady) return;
            root.tickReady = false; tickCooldown.restart();
            root.play("tick");
        }
    }

    // ---------- glyph state ----------
    property real flash: 0
    property real runnerX: -1
    Connections {
        target: Notifs
        function onArrived(n) {
            if (Settings.notificationSound) root.play("notify");
            if (!Settings.glyph || Ui.dnd) return;
            const app = (n?.appName ?? "").toLowerCase();
            if (app.includes("discord") || app.includes("vesktop")) doubleFlash.restart();
            else if (app.includes("telegram")) runner.restart();
            else softFlash.restart();
        }
    }
    SequentialAnimation {
        id: doubleFlash
        NumberAnimation { target: root; property: "flash"; to: 1; duration: 120 }
        NumberAnimation { target: root; property: "flash"; to: 0.15; duration: 220 }
        NumberAnimation { target: root; property: "flash"; to: 1; duration: 120 }
        NumberAnimation { target: root; property: "flash"; to: 0; duration: 900; easing.type: Easing.OutCubic }
    }
    SequentialAnimation {
        id: softFlash
        NumberAnimation { target: root; property: "flash"; to: 0.8; duration: 180 }
        NumberAnimation { target: root; property: "flash"; to: 0; duration: 1200; easing.type: Easing.OutCubic }
    }
    SequentialAnimation {
        id: runner
        NumberAnimation { target: root; property: "runnerX"; from: 0; to: 1; duration: 1100; easing.type: Easing.InOutQuad }
        NumberAnimation { target: root; property: "runnerX"; from: 1; to: 0; duration: 1100; easing.type: Easing.InOutQuad }
        PropertyAction { target: root; property: "runnerX"; value: -1 }
    }
    readonly property bool downloading: Events.downloading || Events.pacman

    PanelWindow {
        id: win
        screen: root.screen
        visible: Settings.glyph && !Ui.locked && !Ui.game && (root.flash > 0 || root.runnerX >= 0 || root.downloading || (Media.playing && !root.fullscreen))
        color: "transparent"
        implicitHeight: 6
        anchors { bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "dotmatrix:glyph"
        mask: Region {}

        Rectangle {   // music pulse
            visible: Media.playing && !root.fullscreen
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            height: 3; radius: 1.5
            width: parent.width * (0.04 + 0.5 * Media.bass)
            color: Theme.red
            opacity: 0.35 + 0.65 * Media.bass
            Behavior on width { NumberAnimation { duration: 80 } }
        }
        Rectangle {   // download sweep
            id: sweep
            visible: root.downloading
            anchors.bottom: parent.bottom
            height: 3; radius: 1.5
            width: parent.width * 0.18
            color: Theme.red
            SequentialAnimation on x {
                running: sweep.visible
                loops: Animation.Infinite
                NumberAnimation { from: -sweep.width; to: win.width; duration: 1600; easing.type: Easing.InOutSine }
            }
        }
        Rectangle {   // telegram runner
            visible: root.runnerX >= 0
            anchors.bottom: parent.bottom
            height: 4; width: 90; radius: 2
            x: root.runnerX * (parent.width - width)
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "transparent" }
                GradientStop { position: 1; color: Theme.red }
            }
        }
        Rectangle {   // notification flash
            anchors.fill: parent
            anchors.topMargin: 1
            radius: 3
            color: Theme.red
            opacity: root.flash
        }
    }
}
