pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import qs

// State + actions for the control center toggles.
Singleton {
    id: root
    // ---- wifi ----
    property bool wifiOn: true
    function setWifi(on) { wifiOn = on; Quickshell.execDetached(["nmcli", "radio", "wifi", on ? "on" : "off"]); }
    // ---- bluetooth ----
    readonly property bool btAvailable: Bluetooth.defaultAdapter !== null
    readonly property bool btOn: Bluetooth.defaultAdapter?.enabled ?? false
    readonly property var btDevice: Bluetooth.devices.values.find(d => d.connected) ?? null
    function setBt(on) { if (Bluetooth.defaultAdapter) Bluetooth.defaultAdapter.enabled = on; }
    // ---- microphone ----
    readonly property PwNode source: Pipewire.defaultAudioSource
    readonly property bool micMuted: source?.audio?.muted ?? false
    function toggleMic() { if (source?.audio) source.audio.muted = !source.audio.muted; }
    PwObjectTracker { objects: [root.source] }
    // ---- night light (hyprsunset) ----
    property bool nightOn: false
    function setNight(on) {
        nightOn = on;
        Quickshell.execDetached(["bash", "-c", on ? "pkill -x hyprsunset; sleep 0.2; hyprsunset -t 4300 >/dev/null 2>&1 &" : "pkill -x hyprsunset"]);
    }
    // ---- brightness (laptop panel) ----
    property real brightness: -1   // 0..1, -1 = no backlight
    function setBrightness(v) {
        v = Math.max(0.02, Math.min(1, v));
        brightness = v;
        Quickshell.execDetached(["brightnessctl", "-q", "set", Math.round(v * 100) + "%"]);
    }
    // ---- uptime ----
    property string uptime: ""

    function refresh() { poll.running = true; }
    Process {
        id: poll
        command: ["bash", "-c", "nmcli radio wifi; pidof hyprsunset >/dev/null && echo 1 || echo 0; brightnessctl -m 2>/dev/null | cut -d, -f4 | tr -d '%' || echo -1; cut -d' ' -f1 /proc/uptime"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.trim().split("\n");
                root.wifiOn = (l[0] || "").trim() === "enabled";
                root.nightOn = (l[1] || "").trim() === "1";
                const b = parseInt(l[2]);
                root.brightness = isNaN(b) || b < 0 ? -1 : b / 100;
                const s = parseFloat(l[3]) || 0;
                const d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60);
                root.uptime = (d ? d + Tr.t(" д ") : "") + (h ? h + Tr.t(" ч ") : "") + m + Tr.t(" мин");
            }
        }
    }
    Timer { interval: 5000; repeat: true; running: Ui.ccOpen; triggeredOnStart: true; onTriggered: root.refresh() }
}
