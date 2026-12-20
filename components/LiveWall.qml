import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.services

// Live wallpaper: shader scenes (0 dot field, 1 rings, 2 terrain).
// Scene number (0, 1, 2) is read from Settings.sceneFile; the wallpaper picker writes it.
ShaderEffect {
    id: root
    property bool running: true
    property bool mirrored: false            // second monitor gets the mirrored composition
    property bool followMouse: true
    property real time: 0
    property vector2d res: Qt.vector2d(width, height)
    property vector2d mouse: Qt.vector2d(mx, my)
    property real variant: mirrored ? 1 : 0
    property real scene: { const v = parseInt(sceneFile.text()); return v >= 0 && v <= 2 ? v : 0; }
    property real night: {
        const d = Time.date;
        const h = d.getHours() + d.getMinutes() / 60;
        if (h >= 21 || h < 5) return 1;
        if (h >= 18) return (h - 18) / 3;
        if (h < 8) return 1 - (h - 5) / 3;
        return 0;
    }
    Behavior on night { NumberAnimation { duration: 4000 } }
    property real mx: 0
    property real my: 0
    Behavior on mx { NumberAnimation { duration: 900; easing.type: Easing.OutCubic } }
    Behavior on my { NumberAnimation { duration: 900; easing.type: Easing.OutCubic } }
    fragmentShader: Qt.resolvedUrl("../shaders/live.frag.qsb")

    FileView {
        id: sceneFile
        path: Settings.sceneFile
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }
    Timer {
        interval: Math.round(1000 / Settings.wallpaperFps)
        repeat: true
        running: root.running && root.visible
        onTriggered: root.time += interval / 1000
    }
    MouseArea {
        enabled: root.followMouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
        onPositionChanged: m => { root.mx = m.x / width * 2 - 1; root.my = m.y / height * 2 - 1; }
        onExited: { root.mx = 0; root.my = 0; }
    }
}
