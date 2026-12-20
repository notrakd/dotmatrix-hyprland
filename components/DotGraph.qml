import QtQuick
import qs

// Column-of-dots history graph (values 0..1, newest on the right).
Row {
    id: root
    property list<real> values: []
    property int columns: 40
    property int rows: 8
    property real dot: 3.5
    spacing: dot * 0.55
    Repeater {
        model: root.columns
        Column {
            id: col
            required property int index
            readonly property real v: root.values[root.values.length - root.columns + index] ?? 0
            readonly property int on: v > 0.001 ? Math.max(1, Math.round(v * root.rows)) : 0
            spacing: root.dot * 0.55
            Repeater {
                model: root.rows
                Rectangle {
                    required property int index
                    readonly property int level: root.rows - 1 - index
                    width: root.dot; height: root.dot; radius: root.dot / 2
                    color: level < col.on ? (level === col.on - 1 ? Theme.red : Theme.text) : "#222222"
                }
            }
        }
    }
}
