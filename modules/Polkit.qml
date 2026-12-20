pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Polkit
import qs
import qs.components

// Polkit agent: asks for the admin password in a narrow strip across the screen (on the focused monitor).
Scope {
    id: root
    readonly property var flow: agent.flow
    readonly property bool open: agent.isActive && flow !== null
    property string typed: ""
    property bool failed: false
    property bool busy: false
    property string screenName: ""
    onOpenChanged: { typed = ""; failed = false; busy = false; if (open) screenName = Hyprland.focusedMonitor?.name ?? Settings.primaryScreen; }

    PolkitAgent { id: agent }
    Connections {
        target: root.flow
        function onAuthenticationFailed() { root.failed = true; root.busy = false; root.typed = ""; }
    }
    function submit() { if (!flow || busy) return; busy = true; failed = false; flow.submit(typed); }
    function cancel() { flow?.cancelAuthenticationRequest(); }

    PanelWindow {
        id: win
        screen: Quickshell.screens.find(s => s.name === root.screenName) ?? Quickshell.screens[0]
        visible: root.open
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "dotmatrix:polkit"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.6) }

        Rectangle {
            id: strip
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: 210
            color: Theme.panel
            border.width: 1
            border.color: Theme.line
            property real shake: 0
            transform: Translate { x: strip.shake }
            SequentialAnimation {
                id: shakeAnim
                NumberAnimation { target: strip; property: "shake"; to: -16; duration: 60 }
                NumberAnimation { target: strip; property: "shake"; to: 12; duration: 70 }
                NumberAnimation { target: strip; property: "shake"; to: 0; duration: 90 }
            }
            Connections { target: root; function onFailedChanged() { if (root.failed) shakeAnim.restart(); } }

            RowLayout {
                anchors.centerIn: parent
                width: Math.min(parent.width - 120, 1000)
                spacing: 40
                // key drawn with dots
                Grid {
                    columns: 9; spacing: 4
                    Repeater {
                        model: ["001110000","010001000","010001111","010001010","001110010"].join("").split("")
                        Rectangle { required property string modelData; width: 7; height: 7; radius: 3.5; color: modelData === "1" ? Theme.red : "#1f1f1f" }
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    Txt { text: Tr.t("НУЖЕН ПАРОЛЬ АДМИНИСТРАТОРА"); muted: true; font.pixelSize: 11; font.letterSpacing: 2 }
                    Txt { Layout.fillWidth: true; text: (root.flow?.message ?? "").replace(/\.$/, ""); font.pixelSize: 16; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight }
                    Item { implicitHeight: 8 }
                    RowLayout {
                        spacing: 10
                        Txt { text: (root.flow?.inputPrompt ?? "").replace(/:\s*$/, "") || Tr.t("Пароль"); muted: true; font.pixelSize: 13 }
                        Row {
                            spacing: 8
                            Repeater {
                                model: Math.min(root.typed.length, 30)
                                Rectangle { width: 9; height: 9; radius: 4.5; color: root.busy ? Theme.dim : Theme.red }
                            }
                        }
                        Txt { visible: root.failed && root.typed === ""; text: Tr.t("неверно, ещё раз"); color: Theme.red; font.pixelSize: 13 }
                    }
                }
                Column {
                    spacing: 8
                    Txt { text: Tr.t("Enter  подтвердить"); font.pixelSize: 12 }
                    Txt { text: Tr.t("Esc  отмена"); muted: true; font.pixelSize: 12 }
                }
            }

            focus: root.open
            Keys.onPressed: e => {
                if (e.key === Qt.Key_Escape) root.cancel();
                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) root.submit();
                else if (e.key === Qt.Key_Backspace) root.typed = root.typed.slice(0, -1);
                else if (e.text.length > 0 && e.text.charCodeAt(0) >= 32 && !root.busy) { root.typed += e.text; root.failed = false; }
                e.accepted = true;
            }
        }
    }
}
