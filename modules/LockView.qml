import QtQuick
import qs
import qs.components
import qs.services

// What the lock screen shows (also usable in a normal window for testing).
Item {
    id: root
    property string typed: ""
    property bool busy: false
    property bool failed: false
    property bool liveWall: true
    signal submit()
    signal keyText(string t)
    signal backspace()
    signal clear()

    Rectangle { anchors.fill: parent; color: Theme.bg }
    LiveWall { anchors.fill: parent; visible: root.liveWall; followMouse: false }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: parent.height * 0.16
        spacing: 26
        DotClock {
            anchors.horizontalCenter: parent.horizontalCenter
            dot: Math.round(root.height / 72)
            gap: Math.round(root.height / 200)
            scatter: 140
            color: Theme.text
        }
        DotClock {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDate(Time.date, "dd/MM")
            dot: Math.round(root.height / 200)
            gap: Math.round(root.height / 600)
            scatter: 40
            color: Theme.red
        }
        Txt {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Tr.locale.toString(Time.date, "dddd")
            muted: true
            font.pixelSize: 20
        }
    }

    // password: one red dot per character, a dim hint when empty; shakes on failure
    Item {
        id: pw
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.66
        width: 420; height: 40
        property real shake: 0
        transform: Translate { x: pw.shake }
        SequentialAnimation {
            id: shakeAnim
            NumberAnimation { target: pw; property: "shake"; to: -14; duration: 60 }
            NumberAnimation { target: pw; property: "shake"; to: 12; duration: 70 }
            NumberAnimation { target: pw; property: "shake"; to: -8; duration: 70 }
            NumberAnimation { target: pw; property: "shake"; to: 0; duration: 90 }
        }
        Connections { target: root; function onFailedChanged() { if (root.failed) shakeAnim.restart(); } }

        Row {
            anchors.centerIn: parent
            spacing: 10
            Repeater {
                model: Math.min(root.typed.length, 24)
                Rectangle {
                    width: 10; height: 10; radius: 5
                    color: root.busy ? Theme.dim : Theme.red
                    scale: 0
                    Component.onCompleted: scale = 1
                    Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }
                }
            }
        }
        Txt {
            anchors.centerIn: parent
            visible: root.typed.length === 0
            text: root.failed ? Tr.t("неверный пароль") : Tr.t("введите пароль")
            color: root.failed ? Theme.red : Theme.dim
            font.pixelSize: 14
        }
    }

    Row {
        visible: Media.title !== ""
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 110
        spacing: 10
        Rectangle { width: 8; height: 8; radius: 4; color: Theme.red; anchors.verticalCenter: parent.verticalCenter }
        Txt { text: Media.title + (Media.artist ? "  ·  " + Media.artist : ""); font.pixelSize: 16 }
    }

    focus: true
    Keys.onPressed: e => {
        if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) root.submit();
        else if (e.key === Qt.Key_Escape) root.clear();
        else if (e.key === Qt.Key_Backspace) root.backspace();
        else if (e.text.length > 0 && e.text.charCodeAt(0) >= 32) root.keyText(e.text);
        e.accepted = true;
    }
}
