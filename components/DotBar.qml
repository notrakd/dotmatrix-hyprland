import QtQuick
import qs

// Horizontal row of dots; the first `value * count` are lit. Last lit dot can be red.
Row {
    id: root
    property real value: 0
    property int count: 20
    property real dot: 5
    property color lit: Theme.text
    property color unlit: Theme.off
    property bool redHead: false
    spacing: dot * 0.6
    readonly property int on: Math.round(Math.max(0, Math.min(1, value)) * count)
    Repeater {
        model: root.count
        Rectangle {
            required property int index
            width: root.dot; height: root.dot; radius: root.dot / 2
            color: index < root.on ? (root.redHead && index === root.on - 1 ? Theme.red : root.lit) : root.unlit
            Behavior on color { ColorAnimation { duration: 120 } }
        }
    }
}
