pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs

// CPU, RAM, swap, network speed, battery. Read straight from /proc and /sys, polled.
Singleton {
    id: root
    readonly property bool wanted: Ui.panelsShown || Ui.islandFull || Ui.taskVisible   // poll only while shown
    property real cpu: 0                // 0..1
    property real mem: 0                // 0..1
    property real memUsedGb: 0
    property real memTotalGb: 0
    property real swap: 0
    property real rx: 0                 // bytes/s
    property real tx: 0
    property list<real> rxHistory: []
    property real rxPeak: 1024
    property real battery: -1           // 0..1, -1 = no battery
    property bool charging: false

    property var _prevCpu: null
    property real _prevRx: -1
    property real _prevTx: -1

    function fmtRate(b) {
        if (b < 1024) return b.toFixed(0) + " B/s";
        if (b < 1048576) return (b / 1024).toFixed(1) + " KB/s";
        return (b / 1048576).toFixed(1) + " MB/s";
    }

    FileView { id: statF; path: "/proc/stat" }
    FileView { id: memF; path: "/proc/meminfo" }
    FileView { id: netF; path: "/proc/net/dev" }
    FileView { id: batCap; path: "/sys/class/power_supply/BAT1/capacity"; printErrors: false }
    FileView { id: batSt; path: "/sys/class/power_supply/BAT1/status"; printErrors: false }

    // battery: always, but slowly (capsule + charger animation need it)
    Timer {
        interval: 5000; repeat: true; running: true; triggeredOnStart: true
        onTriggered: {
            batCap.reload(); batSt.reload();
            const cap = parseInt(batCap.text());
            root.battery = isNaN(cap) ? -1 : cap / 100;
            root.charging = ["Charging", "Full"].includes(batSt.text().trim()) && batSt.text().trim() === "Charging";
        }
    }
    Timer {
        interval: Settings.statsInterval
        repeat: true
        running: root.wanted
        triggeredOnStart: true
        onTriggered: {
            statF.reload(); memF.reload(); netF.reload();
            // cpu
            const c = statF.text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number);
            const idle = c[3] + (c[4] || 0), total = c.reduce((a, b) => a + b, 0);
            if (root._prevCpu) {
                const dt = total - root._prevCpu.total, di = idle - root._prevCpu.idle;
                root.cpu = dt > 0 ? Math.max(0, Math.min(1, 1 - di / dt)) : 0;
            }
            root._prevCpu = { total: total, idle: idle };
            // memory
            const m = {};
            for (const l of memF.text().split("\n")) {
                const p = l.split(/:\s+/);
                if (p.length === 2) m[p[0]] = parseInt(p[1]);
            }
            const tot = m.MemTotal || 1, avail = m.MemAvailable || 0;
            root.mem = 1 - avail / tot;
            root.memUsedGb = (tot - avail) / 1048576;
            root.memTotalGb = tot / 1048576;
            root.swap = m.SwapTotal ? 1 - (m.SwapFree || 0) / m.SwapTotal : 0;
            // network
            let rx = 0, tx = 0;
            for (const l of netF.text().split("\n").slice(2)) {
                const p = l.trim().split(/[:\s]+/);
                if (p.length < 10 || /^(lo|docker|veth|br-|virbr)/.test(p[0])) continue;
                rx += Number(p[1]); tx += Number(p[9]);
            }
            const sec = Settings.statsInterval / 1000;
            if (root._prevRx >= 0) {
                root.rx = Math.max(0, (rx - root._prevRx) / sec);
                root.tx = Math.max(0, (tx - root._prevTx) / sec);
            }
            root._prevRx = rx; root._prevTx = tx;
            const h = root.rxHistory.slice(-39); h.push(root.rx);
            root.rxHistory = h;
            root.rxPeak = Math.max(1024, ...h);
        }
    }
}
