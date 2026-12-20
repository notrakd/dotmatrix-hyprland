pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs
import qs.components

// Dock: a horizontal bar hidden at the bottom edge of every monitor; touch the edge to slide it up.
// Monochrome icons, red dots = open windows. Click: focus (or launch), middle click: new window.
Scope {
    id: root
    readonly property var running: ToplevelManager.toplevels.values
    function entryFor(id) { return DesktopEntries.byId(id) ?? DesktopEntries.heuristicLookup(id); }
    function windowsOf(appId) {
        const a = (appId || "").toLowerCase();
        return running.filter(t => (t.appId || "").toLowerCase() === a || (t.appId || "").toLowerCase() === a.split(".").pop());
    }
    // pinned first, then running apps that are not pinned
    readonly property var apps: {
        const pinned = Settings.dockApps.filter(id => root.entryFor(id)).map(id => ({ id: id, pinned: true }));
        const seen = new Set(Settings.dockApps.map(x => x.toLowerCase()));
        const extra = [];
        for (const t of running) {
            const id = t.appId || ""; if (!id || seen.has(id.toLowerCase())) continue;
            if (Settings.dockApps.some(p => p.toLowerCase().split(".").pop() === id.toLowerCase())) continue;
            seen.add(id.toLowerCase()); extra.push({ id: id, pinned: false });
        }
        return pinned.concat(extra);
    }

    Variants {
        model: Settings.dock ? Quickshell.screens : []
        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            visible: !Ui.locked && !Ui.game
            readonly property bool shown: Ui.dockPinned || edgeHover.hovered || railHover.hovered || hold.running
            color: "transparent"
            anchors { bottom: true; left: true; right: true }
            implicitHeight: 120
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "dotmatrix:dock"
            mask: Region { item: win.shown ? rail : edge }
            Timer { id: hold; interval: 600 }

            Item {
                id: edge
                anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
                height: 2; width: parent.width * 0.6
                HoverHandler { id: edgeHover }
            }

            Rectangle {
                id: rail
                anchors.horizontalCenter: parent.horizontalCenter
                y: win.shown ? parent.height - height - 12 : parent.height + 4
                Behavior on y { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                height: 68
                width: col.implicitWidth + 28
                radius: 34
                color: Theme.panel
                border.width: 1
                border.color: Theme.line
                HoverHandler { id: railHover; onHoveredChanged: if (!hovered) hold.restart() }

                Row {
                    id: col
                    anchors.centerIn: parent
                    spacing: 8
                    Repeater {
                        model: root.apps
                        Item {
                            id: app
                            required property var modelData
                            required property int index
                            readonly property var entry: root.entryFor(modelData.id)
                            readonly property var wins: root.windowsOf(modelData.id).concat(entry ? root.windowsOf(entry.id) : []).filter((v, i, a) => a.indexOf(v) === i)
                            readonly property bool active: wins.some(t => t.activated)
                            width: 48; height: 48
                            // divider between pinned and running
                            Rectangle {
                                visible: !app.modelData.pinned && (app.index === 0 || root.apps[app.index - 1].pinned)
                                anchors { verticalCenter: parent.verticalCenter; right: parent.left; rightMargin: 3 }
                                width: 2; height: 18; radius: 1; color: Theme.line
                            }
                            Rectangle {
                                anchors.fill: parent
                                radius: 16
                                color: m.containsMouse ? Theme.panelHi : "transparent"
                            }
                            Image {
                                id: ic
                                anchors.centerIn: parent
                                width: 32; height: 32
                                source: Quickshell.iconPath(app.entry?.icon ?? app.modelData.id, "application-x-executable")
                                sourceSize: Qt.size(64, 64)
                                asynchronous: true
                                visible: false
                            }
                            MultiEffect {
                                anchors.fill: ic
                                source: ic
                                saturation: m.containsMouse || app.active ? 0 : -1
                                brightness: app.wins.length ? 0 : -0.15
                                Behavior on saturation { NumberAnimation { duration: 200 } }
                            }
                            // one dot per window (max 3), under the icon
                            Row {
                                anchors { top: parent.bottom; topMargin: 1; horizontalCenter: parent.horizontalCenter }
                                spacing: 3
                                Repeater {
                                    model: Math.min(3, app.wins.length)
                                    Rectangle { width: 4; height: 4; radius: 2; color: app.active ? Theme.red : Theme.text }
                                }
                            }
                            MouseArea {
                                id: m
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: e => {
                                    if (e.button === Qt.LeftButton && app.wins.length) {
                                        // cycle through this app's windows
                                        const i = app.wins.findIndex(t => t.activated);
                                        app.wins[(i + 1) % app.wins.length].activate();
                                    } else if (app.entry) app.entry.execute();
                                    hold.restart();
                                }
                            }
                            Rectangle {   // name tooltip above
                                visible: m.containsMouse
                                anchors { bottom: parent.top; bottomMargin: 18; horizontalCenter: parent.horizontalCenter }
                                width: tipT.implicitWidth + 18; height: 26; radius: 13
                                color: Theme.panel; border.width: 1; border.color: Theme.line
                                Txt { id: tipT; anchors.centerIn: parent; text: app.entry?.name ?? app.modelData.id; font.pixelSize: 11 }
                            }
                        }
                    }
                    // command bar button
                    Rectangle {
                        width: 48; height: 48; radius: 16
                        color: gm.containsMouse ? Theme.red : "transparent"
                        border.width: 1; border.color: gm.containsMouse ? Theme.red : Theme.line
                        Grid {
                            anchors.centerIn: parent; columns: 3; spacing: 4
                            Repeater { model: 9; Rectangle { width: 4; height: 4; radius: 2; color: gm.containsMouse ? "white" : Theme.text } }
                        }
                        MouseArea { id: gm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Ui.openBar("apps", win.modelData.name) }
                    }
                }
            }
        }
    }
}
