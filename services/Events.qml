pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Hyprland
import qs

// Things that briefly take over the island: clipboard, screenshots, bluetooth devices, charger.
// Also long-running tasks (downloads, pacman) and privacy (mic / camera in use).
Singleton {
    id: root
    property bool armed: false
    Timer { interval: 2500; running: true; onTriggered: root.armed = true }

    // ---------- clipboard (text) ----------
    property string clip: ""
    Process {
        running: true
        command: ["wl-paste", "--type", "text", "--watch", "bash", "-c", "head -c 160 | tr '\\n\\t' '  '; echo"]
        stdout: SplitParser {
            onRead: data => {
                const t = data.trim();
                if (!root.armed || t === "" || Ui.locked) return;
                root.clip = t;
                Ui.showActivity("copy", t, 1800);
            }
        }
    }

    // ---------- screenshots ----------
    readonly property string shotDir: Settings.screenshotDir
    property string shot: ""
    Process {
        running: true
        command: ["bash", "-c", `mkdir -p "${root.shotDir}"; exec inotifywait -m -q -e close_write -e moved_to --format '%w%f' "${root.shotDir}"`]
        stdout: SplitParser {
            onRead: data => {
                if (!/\.(png|jpe?g|webp)$/i.test(data)) return;
                root.shot = data.trim();
                Ui.showActivity("shot", root.shot, 4000);
            }
        }
    }
    function takeShot(region) {
        const f = `${shotDir}/Screenshot_$(date '+%Y-%m-%d_%H.%M.%S').png`;
        Quickshell.execDetached(["bash", "-c", region
            ? `g=$(slurp) && grim -g "$g" ${f} && wl-copy < ${f}`
            : `sleep 0.4; grim -o "$(hyprctl activeworkspace -j | jq -r .monitor)" ${f} && wl-copy < ${f}`]);
    }

    // ---------- bluetooth devices ----------
    Instantiator {
        model: Bluetooth.devices
        delegate: Connections {
            required property BluetoothDevice modelData
            target: modelData
            function onConnectedChanged() {
                if (!root.armed) return;
                const d = modelData;
                Ui.showActivity("bt", { name: d.name || d.deviceName || Tr.t("Устройство"), on: d.connected,
                    battery: d.batteryAvailable ? d.battery : -1, icon: d.icon || "" }, 3500);
            }
        }
    }

    // ---------- charger ----------
    Connections {
        target: Sys
        function onChargingChanged() {
            if (root.armed && Sys.battery >= 0) Ui.showActivity("charge", Sys.charging, 2600);
        }
    }

    // ---------- tasks + privacy (one cheap poll) ----------
    property bool downloading: false
    property bool pacman: false
    property bool micInUse: false
    property bool camInUse: false
    // ---------- screen recording (wf-recorder) ----------
    property bool recording: false
    property real recStart: 0
    property int recSeconds: 0
    readonly property string recordText: Math.floor(recSeconds / 60) + ":" + String(recSeconds % 60).padStart(2, "0")
    onRecordingChanged: { recStart = Date.now(); recSeconds = 0; }
    Timer { interval: 1000; repeat: true; running: root.recording; onTriggered: root.recSeconds = Math.round((Date.now() - root.recStart) / 1000) }
    Process {
        id: recCheck
        command: ["pgrep", "-x", "wf-recorder"]
        onExited: code => root.recording = code === 0
    }
    // the record script starts after slurp; check often for a short while after the key
    Connections {
        target: Hyprland
        function onRawEvent(e) { if (e.name === "openlayer" || e.name === "closelayer") recBurst.restart(); }
    }
    Timer { id: recBurst; interval: 15000 }
    Timer { interval: 1000; repeat: true; running: recBurst.running || root.recording; onTriggered: recCheck.running = true }
    Process {
        id: poll
        command: ["bash", "-c", [
            "compgen -G \"$HOME/Downloads/*.part\" >/dev/null || compgen -G \"$HOME/Downloads/*.crdownload\" >/dev/null && echo 1 || echo 0",
            "pgrep -x 'pacman|yay|paru' >/dev/null && echo 1 || echo 0",
            // source outputs that record a real input (not a .monitor, i.e. not cava)
            "mics=$(pactl list short sources | awk '$2 !~ /monitor/ {print $1}'); n=0; for s in $(pactl list short source-outputs | awk '{print $2}'); do echo \"$mics\" | grep -qx \"$s\" && n=1; done; echo $n",
            "ls /dev/video* >/dev/null 2>&1 && fuser /dev/video* >/dev/null 2>&1 && echo 1 || echo 0"
        ].join("; ")]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.trim().split("\n");
                root.downloading = l[0] === "1";
                root.pacman = l[1] === "1";
                root.micInUse = l[2] === "1";
                root.camInUse = l[3] === "1";
            }
        }
    }
    Timer { interval: 4000; repeat: true; running: !Ui.locked; triggeredOnStart: true; onTriggered: poll.running = true }
}
