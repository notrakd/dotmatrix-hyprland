pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Current keyboard layout as a short code (RU / EN / ...). Shows a flash in the island on change.
Singleton {
    id: root
    property string code: ""
    signal changed()
    function codeOf(name) {
        const n = name.toLowerCase();
        if (n.startsWith("russian")) return "RU";
        if (n.startsWith("english")) return "EN";
        if (n.startsWith("ukrainian")) return "UA";
        return name.slice(0, 2).toUpperCase();
    }
    Process {
        running: true
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const k = JSON.parse(text).keyboards.find(k => k.main);
                    if (k) root.code = root.codeOf(k.active_keymap);
                } catch (e) {}
            }
        }
    }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "activelayout") return;
            const parts = event.data.split(",");
            const c = root.codeOf(parts.slice(1).join(","));
            if (c !== root.code) { root.code = c; root.changed(); }
        }
    }
}
