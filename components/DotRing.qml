import QtQuick
import qs

// Circle of dots; lit clockwise from the top by `value`. Value text in the middle.
Item {
    id: root
    property real value: 0
    property string label: ""
    property int count: 36
    property real dot: 5
    implicitWidth: 120; implicitHeight: 120
    readonly property int on: Math.round(Math.max(0, Math.min(1, value)) * count)
    Repeater {
        model: root.count
        Rectangle {
            required property int index
            readonly property real a: index / root.count * Math.PI * 2
            readonly property real r: root.width / 2 - root.dot
            x: root.width / 2 + Math.sin(a) * r - width / 2
            y: root.height / 2 - Math.cos(a) * r - height / 2
            width: root.dot; height: root.dot; radius: root.dot / 2
            color: index < root.on ? (index === root.on - 1 ? Theme.red : Theme.text) : Theme.off
            Behavior on color { ColorAnimation { duration: 300 } }
        }
    }
    Txt { anchors.centerIn: parent; text: root.label; font.pixelSize: 15 }
}
