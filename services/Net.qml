pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Connection type/name via nmcli; cheap poll every 5 s.
Singleton {
    id: root
    property string type: ""      // "wifi" | "ethernet" | ""
    property string name: ""
    property int strength: 0      // wifi 0..100
    readonly property string icon: type === "ethernet" ? "lan"
        : type === "wifi" ? (strength > 66 ? "wifi" : strength > 33 ? "wifi_2_bar" : "wifi_1_bar")
        : "signal_disconnected"
    Process {
        id: proc
        command: ["bash", "-c", "nmcli -t -f TYPE,STATE,CONNECTION dev | grep ':connected:' | head -1; nmcli -t -f ACTIVE,SIGNAL dev wifi 2>/dev/null | grep '^yes' | head -1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                const a = (lines[0] || "").split(":");
                root.type = a[0] === "802-11-wireless" || a[0] === "wifi" ? "wifi" : a[0] === "ethernet" ? "ethernet" : "";
                root.name = a.slice(2).join(":");
                const s = (lines[1] || "").split(":");
                root.strength = parseInt(s[1]) || 0;
            }
        }
    }
    Timer { interval: 10000; repeat: true; running: true; triggeredOnStart: true; onTriggered: proc.running = true }
}
