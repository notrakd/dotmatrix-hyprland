import QtQuick
import qs

Text {
    property bool muted: false
    color: muted ? Theme.dim : Theme.text
    font.family: Theme.font
    font.pixelSize: 13
    verticalAlignment: Text.AlignVCenter
}
