pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.components

// Live wallpaper on the background layer of every monitor. Paused under fullscreen windows.
Variants {
    model: Quickshell.screens
    PanelWindow {
        id: win
        required property var modelData
        screen: modelData
        color: Theme.bg
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.namespace: "dotmatrix:wallpaper"
        LiveWall {
            anchors.fill: parent
            mirrored: win.modelData.name !== Settings.primaryScreen
            running: !Ui.locked && !Ui.game && !Ui.fullscreenOn(win.modelData.name)
        }
    }
}
