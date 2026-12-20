import QtQuick
import qs

// Draggable dot meter: click or drag to set, wheel to nudge.
Item {
    id: root
    property real value: 0
    property int count: 28
    property real dot: 6
    signal moved(real v)
    implicitWidth: bar.implicitWidth
    implicitHeight: dot + 12
    DotBar {
        id: bar
        anchors.verticalCenter: parent.verticalCenter
        value: root.value; count: root.count; dot: root.dot; redHead: true
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        function set(x) { root.moved(Math.max(0, Math.min(1, x / width))); }
        onPressed: m => set(m.x)
        onPositionChanged: m => { if (pressed) set(m.x); }
        onWheel: w => root.moved(Math.max(0, Math.min(1, root.value + (w.angleDelta.y > 0 ? 0.03 : -0.03))))
    }
}
