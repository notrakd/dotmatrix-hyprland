pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import qs
import qs.components
import qs.services

// Power menu (Ctrl+Alt+Del): a column of big words on the left, the dot clock on the right.
// ↑↓ / 1-5 / mouse, Enter to run, Esc to close.
Scope {
    id: root
    property string screenName: ""
    readonly property bool open: screenName !== ""
    property int current: 0
    readonly property var items: [
        { label: Tr.t("заблокировать"), icon: "lock", act: () => { Ui.locked = true; } },
        { label: Tr.t("сон"), icon: "bedtime", act: () => Quickshell.execDetached(["systemctl", "suspend"]) },
        { label: Tr.t("выйти"), icon: "logout", act: () => Hypr.exit() },
        { label: Tr.t("перезагрузить"), icon: "restart_alt", act: () => Quickshell.execDetached(["systemctl", "reboot"]) },
        { label: Tr.t("выключить"), icon: "power_settings_new", act: () => Quickshell.execDetached(["systemctl", "poweroff"]) }
    ]
    function toggle() { screenName = open ? "" : (Hyprland.focusedMonitor?.name ?? Settings.primaryScreen); current = 0; }
    function run(i) { screenName = ""; items[i].act(); }
    GlobalShortcut { name: "session"; description: "Power menu"; onPressed: root.toggle() }
    IpcHandler { target: "session"; function toggle(): void { root.toggle(); } }

    PanelWindow {
        id: win
        screen: Quickshell.screens.find(s => s.name === root.screenName) ?? Quickshell.screens[0]
        visible: root.open || fade.running
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "dotmatrix:session"
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0.02, 0.02, 0.02, 0.94)
            opacity: root.open ? 1 : 0
            Behavior on opacity { NumberAnimation { id: fade; duration: 240 } }
            focus: root.open
            Keys.onPressed: e => {
                if (e.key === Qt.Key_Escape) root.screenName = "";
                else if (e.key === Qt.Key_Up) root.current = (root.current + 4) % 5;
                else if (e.key === Qt.Key_Down || e.key === Qt.Key_Tab) root.current = (root.current + 1) % 5;
                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) root.run(root.current);
                else if (e.key >= Qt.Key_1 && e.key <= Qt.Key_5) root.run(e.key - Qt.Key_1);
            }
            MouseArea { anchors.fill: parent; onClicked: root.screenName = "" }

            Column {
                id: list
                anchors.verticalCenter: parent.verticalCenter
                x: parent.width * 0.1
                spacing: 4
                Txt { text: Tr.t("СЕАНС  ") + Controls.uptime; muted: true; font.pixelSize: 12; font.letterSpacing: 3; bottomPadding: 24 }
                Repeater {
                    model: root.items
                    Item {
                        id: it
                        required property var modelData
                        required property int index
                        readonly property bool sel: root.current === index
                        width: row.implicitWidth + 40; height: 84
                        opacity: root.open ? 1 : 0
                        x: root.open ? 0 : -40
                        Behavior on x { NumberAnimation { duration: 300 + it.index * 60; easing.type: Easing.OutCubic } }
                        Behavior on opacity { NumberAnimation { duration: 300 + it.index * 60 } }
                        Row {
                            id: row
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 22
                            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: it.sel ? 14 : 6; height: 6; radius: 3; color: it.sel ? Theme.red : "#333"
                                Behavior on width { NumberAnimation { duration: 180 } } }
                            Txt { anchors.verticalCenter: parent.verticalCenter; text: String(it.index + 1); font.family: Theme.dotFont; font.pixelSize: 22; font.weight: Font.Black; color: it.sel ? Theme.red : "#3a3a3a" }
                            Txt {
                                anchors.verticalCenter: parent.verticalCenter
                                text: it.modelData.label
                                font.pixelSize: it.sel ? 60 : 44
                                font.weight: it.sel ? Font.DemiBold : Font.Light
                                color: it.sel ? Theme.text : "#555"
                                Behavior on font.pixelSize { NumberAnimation { duration: 160 } }
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: root.current = it.index
                            onClicked: root.run(it.index)
                        }
                    }
                }
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                anchors.right: parent.right
                anchors.rightMargin: parent.width * 0.1
                spacing: 18
                DotClock { anchors.right: parent.right; dot: 14; gap: 5; scatter: 80; color: Theme.text }
                Txt { anchors.right: parent.right; text: Tr.locale.toString(Time.date, "dddd, d MMMM"); muted: true; font.pixelSize: 18 }
                Row {
                    anchors.right: parent.right
                    spacing: 8
                    visible: Sys.battery >= 0
                    Txt { text: Tr.t("батарея"); muted: true; font.pixelSize: 13 }
                    DotBar { value: Sys.battery; count: 14; dot: 6; redHead: true; anchors.verticalCenter: parent.verticalCenter }
                    Txt { text: Math.round(Sys.battery * 100) + "%"; font.pixelSize: 13 }
                }
            }
        }
    }
    Connections { target: root; function onOpenChanged() { if (root.open) Controls.refresh(); } }
}
