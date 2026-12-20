pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs

// A short wave of dots across the screen when the workspace changes.
Variants {
    model: Quickshell.screens
    PanelWindow {
        id: win
        required property var modelData
        screen: modelData
        readonly property int wsId: Hyprland.monitorFor(modelData)?.activeWorkspace?.id ?? 0
        property int prevWs: 0
        property real progress: 0
        property real dir: 1
        onWsIdChanged: {
            if (prevWs !== 0 && wsId > 0 && wsId !== prevWs && !Ui.locked) {
                dir = wsId > prevWs ? 1 : -1;
                anim.restart();
            }
            prevWs = wsId;
        }
        visible: anim.running
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "dotmatrix:wave"
        mask: Region {}
        NumberAnimation { id: anim; target: win; property: "progress"; from: 0; to: 1; duration: 520; easing.type: Easing.OutCubic }
        ShaderEffect {
            anchors.fill: parent
            property real progress: win.progress
            property vector2d res: Qt.vector2d(width, height)
            property real dir: win.dir
            fragmentShader: Qt.resolvedUrl("../shaders/dotwave.frag.qsb")
        }
    }
}
