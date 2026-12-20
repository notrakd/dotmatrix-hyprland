import QtQuick
import qs

// Material Symbols glyph (temporary - stage 3 may swap to own dot icons).
Text {
    property real size: 18
    property bool filled: false
    color: Theme.text
    font.family: Theme.iconFont
    font.pixelSize: size
    font.variableAxes: ({ "FILL": filled ? 1 : 0, "wght": 400, "opsz": 24 })
    verticalAlignment: Text.AlignVCenter
    horizontalAlignment: Text.AlignHCenter
}
