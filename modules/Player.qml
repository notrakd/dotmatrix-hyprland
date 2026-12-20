pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs
import qs.components
import qs.services

// Big player: drops down from the island on the monitor where the track was clicked.
// Dot-matrix cover, seekable dot progress, big dot equalizer.
Scope {
    id: root
    readonly property bool open: Ui.playerScreen !== ""
    readonly property var screen: Quickshell.screens.find(s => s.name === Ui.playerScreen) ?? Quickshell.screens[0]
    Binding { target: Media; property: "positionWanted"; value: true; when: root.open }
    Connections { target: Ui; function onLockedChanged() { Ui.playerScreen = ""; } }
    function fmt(s) { return Math.floor(s / 60) + ":" + String(Math.floor(s % 60)).padStart(2, "0"); }

    PanelWindow {
        id: win
        screen: root.screen
        visible: root.open || drop.running
        color: "transparent"
        anchors.top: true
        margins.top: Settings.islandReserve + 4
        implicitWidth: 600
        implicitHeight: 300
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "dotmatrix:player"
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        HyprlandFocusGrab { windows: [win]; active: root.open; onCleared: Ui.playerScreen = "" }

        Rectangle {
            id: card
            width: parent.width
            height: parent.height
            y: root.open ? 0 : -40
            opacity: root.open ? 1 : 0
            scale: root.open ? 1 : 0.94
            transformOrigin: Item.Top
            Behavior on y { NumberAnimation { id: drop; duration: 360; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
            Behavior on opacity { NumberAnimation { duration: 200 } }
            Behavior on scale { NumberAnimation { duration: 360; easing.type: Easing.OutBack } }
            color: Theme.panel
            radius: 28
            border.width: 1
            border.color: Theme.line
            focus: root.open
            Keys.onEscapePressed: Ui.playerScreen = ""
            Keys.onSpacePressed: Media.toggle()
            Keys.onLeftPressed: Media.seek(-5)
            Keys.onRightPressed: Media.seek(5)

            RowLayout {
                anchors.fill: parent
                anchors.margins: 20
                spacing: 22

                Rectangle {
                    Layout.preferredWidth: 260; Layout.preferredHeight: 260
                    radius: 18; color: "#121212"; clip: true
                    DotImage { anchors.fill: parent; source: Media.art; cells: 46 }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 6
                    RowLayout {
                        spacing: 6
                        Rectangle { width: 6; height: 6; radius: 3; color: Media.playing ? Theme.red : Theme.dim }
                        Txt { text: (Media.player?.identity ?? Tr.t("плеер")).toUpperCase(); muted: true; font.pixelSize: 10; font.letterSpacing: 1.5 }
                    }
                    Txt { Layout.fillWidth: true; text: Media.title || Tr.t("Ничего не играет"); font.pixelSize: 20; font.weight: Font.DemiBold; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight }
                    Txt { Layout.fillWidth: true; text: Media.artist; muted: true; font.pixelSize: 14; elide: Text.ElideRight }

                    Item { Layout.fillHeight: true }

                    // big dot equalizer
                    Row {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 4
                        Repeater {
                            model: 16
                            Column {
                                id: eq
                                required property int index
                                readonly property int lit: Math.round(Math.min(1, (Media.bars[index] ?? 0) / 1000) * 6)
                                spacing: 4
                                Repeater {
                                    model: 6
                                    Rectangle {
                                        required property int index
                                        width: 6; height: 6; radius: 3
                                        readonly property int lvl: 5 - index
                                        color: lvl < eq.lit ? (lvl >= 4 ? Theme.red : Theme.text) : "#222"
                                    }
                                }
                            }
                        }
                    }

                    Item { Layout.fillHeight: true }

                    DotSlider {
                        Layout.fillWidth: true
                        visible: Media.length > 0
                        value: Media.position / Math.max(1, Media.length)
                        count: 32; dot: 5
                        onMoved: v => { if (Media.player?.canSeek) { Media.player.position = v * Media.length; Media.position = v * Media.length; } }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        visible: Media.length > 0
                        Txt { text: root.fmt(Media.position); muted: true; font.pixelSize: 11 }
                        Item { Layout.fillWidth: true }
                        Txt { text: "−" + root.fmt(Math.max(0, Media.length - Media.position)); muted: true; font.pixelSize: 11 }
                    }
                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 26
                        Repeater {
                            model: [
                                { icon: "skip_previous", act: () => Media.prev(), big: false },
                                { icon: Media.playing ? "pause" : "play_arrow", act: () => Media.toggle(), big: true },
                                { icon: "skip_next", act: () => Media.next(), big: false }
                            ]
                            Rectangle {
                                id: pb
                                required property var modelData
                                implicitWidth: modelData.big ? 52 : 40; implicitHeight: implicitWidth; radius: implicitWidth / 2
                                color: modelData.big ? Theme.text : "transparent"
                                border.width: modelData.big ? 0 : 1; border.color: Theme.line
                                Icon { anchors.centerIn: parent; text: pb.modelData.icon; size: pb.modelData.big ? 28 : 22; filled: true; color: pb.modelData.big ? "#111" : Theme.text }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: pb.modelData.act() }
                            }
                        }
                    }
                }
            }
        }
    }
}
