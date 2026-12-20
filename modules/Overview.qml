pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import qs
import qs.services
import qs.components

// Workspace map (Super+Tab): every workspace as a scaled outline of its monitor with its windows
// drawn to scale. Click a window to focus it, click empty space to switch, drag a window onto
// another workspace to move it. Number keys jump, Esc closes.
Scope {
    id: root
    property string screenName: ""
    readonly property bool open: screenName !== ""
    readonly property var screen: Quickshell.screens.find(s => s.name === screenName) ?? Quickshell.screens[0]
    function toggle() {
        if (open) { screenName = ""; return; }
        screenName = Hyprland.focusedMonitor?.name ?? Settings.primaryScreen;
        load.running = true;
    }
    GlobalShortcut { name: "workspaceMap"; description: "Workspace map"; onPressed: { root.toggle(); } }
    GlobalShortcut { name: "workspaceMapClose"; onPressed: root.screenName = "" }
    IpcHandler { target: "overview"; function toggle(): void { root.toggle(); } }
    Connections { target: Ui; function onLockedChanged() { root.screenName = ""; } }

    property var clients: []
    property var monitors: []
    property int activeWs: 1
    Process {
        id: load
        command: ["bash", "-c", "hyprctl clients -j; echo '@@'; hyprctl monitors -j"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.split("@@");
                try {
                    root.clients = JSON.parse(p[0]).filter(c => c.workspace.id > 0 && c.mapped !== false);
                    root.monitors = JSON.parse(p[1]);
                    root.activeWs = root.monitors.find(m => m.focused)?.activeWorkspace?.id ?? 1;
                } catch (e) {}
            }
        }
    }
    readonly property int wsCount: Math.max(Settings.workspaceDots, ...clients.map(c => c.workspace.id), activeWs)

    PanelWindow {
        id: win
        screen: root.screen
        visible: root.open || fade.running
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "dotmatrix:overview"
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        Rectangle {
            id: backdrop
            anchors.fill: parent
            color: Qt.rgba(0.03, 0.03, 0.03, 0.88)
            opacity: root.open ? 1 : 0
            Behavior on opacity { NumberAnimation { id: fade; duration: 220 } }
            focus: root.open
            Keys.onPressed: e => {
                if (e.key === Qt.Key_Escape || e.key === Qt.Key_Tab) root.screenName = "";
                else if (e.key >= Qt.Key_1 && e.key <= Qt.Key_9) { Hypr.workspace(e.key - Qt.Key_0); root.screenName = ""; }
            }
            MouseArea { anchors.fill: parent; onClicked: root.screenName = "" }

            // header
            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                y: grid.y - 90
                spacing: 6
                Txt { anchors.horizontalCenter: parent.horizontalCenter; text: Tr.t("КАРТА СТОЛОВ"); muted: true; font.pixelSize: 11; font.letterSpacing: 3 }
                Txt { anchors.horizontalCenter: parent.horizontalCenter; text: Tr.t("клик открывает, окно можно перетащить на другой стол, 1-9, Esc"); color: "#555"; font.pixelSize: 11 }
            }

            Flow {
                id: grid
                anchors.centerIn: parent
                width: Math.min(parent.width - 120, (tileW + spacing) * Math.min(5, root.wsCount))
                spacing: 22
                readonly property real tileW: Math.min(340, (parent.width - 220) / Math.min(5, root.wsCount))
                scale: root.open ? 1 : 0.96
                Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

                Repeater {
                    model: root.wsCount
                    Item {
                        id: tile
                        required property int index
                        readonly property int ws: index + 1
                        readonly property var wins: root.clients.filter(c => c.workspace.id === ws)
                        readonly property var mon: root.monitors.find(m => m.id === (wins[0]?.monitor ?? -1))
                            ?? root.monitors.find(m => m.name === root.screenName) ?? { x: 0, y: 0, width: 1920, height: 1080, scale: 1 }
                        readonly property real k: grid.tileW / (mon.width / (mon.scale || 1))
                        width: grid.tileW
                        height: tileRect.height + 26
                        Rectangle {
                            id: tileRect
                            width: parent.width
                            height: parent.width * (mon.height / mon.width)
                            radius: 14
                            color: drop.containsDrag ? "#1d1d1d" : "#111"
                            border.width: root.activeWs === tile.ws ? 2 : 1
                            border.color: drop.containsDrag || root.activeWs === tile.ws ? Theme.red : Theme.line
                            clip: true
                            MouseArea {
                                anchors.fill: parent
                                onClicked: { Hypr.workspace(tile.ws); root.screenName = ""; }
                            }
                            DropArea {
                                id: drop
                                anchors.fill: parent
                                onDropped: d => {
                                    const a = d.source?.addr;
                                    if (a) { Hypr.moveWindow(a, tile.ws); reload.restart(); }
                                }
                            }
                            // dotted grid inside empty workspaces
                            Grid {
                                anchors.centerIn: parent
                                visible: tile.wins.length === 0
                                columns: 9; spacing: 10
                                Repeater { model: 27; Rectangle { width: 3; height: 3; radius: 1.5; color: "#262626" } }
                            }
                            Repeater {
                                model: tile.wins
                                Rectangle {
                                    id: w
                                    required property var modelData
                                    readonly property string addr: modelData.address
                                    x: (modelData.at[0] - tile.mon.x) * tile.k
                                    y: (modelData.at[1] - tile.mon.y) * tile.k
                                    width: Math.max(24, modelData.size[0] * tile.k)
                                    height: Math.max(18, modelData.size[1] * tile.k)
                                    radius: 8
                                    color: wM.containsMouse ? "#2a2a2a" : "#1b1b1b"
                                    border.width: 1
                                    border.color: wM.containsMouse ? Theme.text : "#3a3a3a"
                                    Drag.active: wM.drag.active
                                    Drag.source: w
                                    Drag.hotSpot.x: width / 2; Drag.hotSpot.y: height / 2
                                    z: wM.drag.active ? 10 : 1
                                    Image {
                                        anchors.centerIn: parent
                                        width: Math.min(32, parent.height * 0.5); height: width
                                        source: Quickshell.iconPath(DesktopEntries.heuristicLookup(w.modelData.class)?.icon ?? w.modelData.class, "application-x-executable")
                                        sourceSize: Qt.size(64, 64)
                                        asynchronous: true
                                    }
                                    Txt {
                                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 5 }
                                        visible: parent.height > 60
                                        text: w.modelData.title; font.pixelSize: 9; muted: true; elide: Text.ElideRight
                                        horizontalAlignment: Text.AlignHCenter
                                    }
                                    MouseArea {
                                        id: wM
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        drag.target: w
                                        cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                                        onReleased: {
                                            if (drag.active) { w.Drag.drop(); w.x = (w.modelData.at[0] - tile.mon.x) * tile.k; w.y = (w.modelData.at[1] - tile.mon.y) * tile.k; }
                                        }
                                        onClicked: { Hypr.focusWindow(w.addr); root.screenName = ""; }
                                    }
                                }
                            }
                        }
                        RowLayout {
                            anchors { left: parent.left; right: parent.right; top: tileRect.bottom; topMargin: 6 }
                            Txt { text: String(tile.ws).padStart(2, "0"); font.family: Theme.dotFont; font.pixelSize: 15; font.weight: Font.Black; color: root.activeWs === tile.ws ? Theme.red : Theme.dim }
                            Item { Layout.fillWidth: true }
                            Txt { text: tile.wins.length ? tile.wins.length + Tr.t(" окн.") : Tr.t("пусто"); muted: true; font.pixelSize: 10 }
                        }
                    }
                }
            }
        }
        Timer { id: reload; interval: 250; onTriggered: load.running = true }
    }
}
