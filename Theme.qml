pragma Singleton
import QtQuick
import Quickshell

// One palette, one font set, one motion language for the whole shell.
Singleton {
    // --- colors ---
    readonly property color bg: "#0b0b0b"
    readonly property color panel: "#121212"
    readonly property color panelHi: "#1c1c1c"
    readonly property color line: "#2a2a2a"
    readonly property color text: "#e8e8e8"
    readonly property color dim: "#8c8c8c"
    readonly property color off: "#333333"      // unlit dot
    readonly property color red: "#D71921"

    // --- fonts ---
    readonly property string font: "IBM Plex Mono"
    readonly property string iconFont: "Material Symbols Rounded"
    readonly property string dotFont: "Doto"

    // --- motion: one spring for every shape change, short fades for content ---
    // shape morph: fixed-length ease with a light overshoot (SpringAnimation can keep ticking forever)
    readonly property int morph: 460
    readonly property real overshoot: 1.15
    readonly property int fadeOut: 90
    readonly property int fadeIn: 200
    readonly property int contentDelay: 170   // content appears after the shape has mostly morphed
}
