import QtQuick
import qs

// Picture rendered as a dot matrix (album art). Falls back to a dotted note when empty.
Item {
    id: root
    property string source: ""
    property real cells: 28
    property bool colored: false
    Image {
        id: img
        anchors.fill: parent
        visible: false
        source: root.source
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize: Qt.size(256, 256)
    }
    ShaderEffect {
        anchors.fill: parent
        visible: img.status === Image.Ready
        property var source: img
        property real cells: root.cells
        property real color: root.colored ? 1 : 0
        fragmentShader: Qt.resolvedUrl("../shaders/dotimage.frag.qsb")
    }
    Icon { anchors.centerIn: parent; visible: img.status !== Image.Ready; text: "music_note"; size: root.width * 0.4; color: Theme.dim }
}
