pragma Singleton
import QtQuick
import Quickshell
import qs

// One timer at a time: countdown, pomodoro (25/5 cycles) or stopwatch.
Singleton {
    id: root
    property string kind: ""        // "" | "timer" | "pomodoro" | "stopwatch"
    property bool paused: false
    property real total: 0          // seconds (countdown)
    property real elapsed: 0
    property bool breakTime: false  // pomodoro phase
    readonly property bool active: kind !== ""
    readonly property real left: Math.max(0, total - elapsed)
    readonly property real progress: kind === "stopwatch" ? (elapsed % 60) / 60 : total > 0 ? left / total : 0
    readonly property string text: {
        const s = Math.floor(kind === "stopwatch" ? elapsed : left);
        const h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60), ss = s % 60;
        return (h ? h + ":" + String(m).padStart(2, "0") : m) + ":" + String(ss).padStart(2, "0");
    }
    function start(minutes) { kind = "timer"; total = minutes * 60; elapsed = 0; paused = false; breakTime = false; }
    function pomodoro() { kind = "pomodoro"; total = 25 * 60; elapsed = 0; paused = false; breakTime = false; }
    function stopwatch() { kind = "stopwatch"; total = 0; elapsed = 0; paused = false; }
    function stop() { kind = ""; elapsed = 0; paused = false; }
    function togglePause() { if (active) paused = !paused; }

    Timer {
        interval: 1000; repeat: true
        running: root.active && !root.paused
        onTriggered: {
            root.elapsed += 1;
            if (root.kind === "stopwatch" || root.left > 0) return;
            Quickshell.execDetached(["pw-play", "--volume", "0.7", Settings.soundDir + "/notify.wav"]);
            if (root.kind === "pomodoro") {
                root.breakTime = !root.breakTime;
                root.total = (root.breakTime ? 5 : 25) * 60;
                root.elapsed = 0;
                Ui.showActivity("timerDone", root.breakTime ? Tr.t("Перерыв 5 минут") : Tr.t("Снова работа, 25 минут"), 4000);
            } else {
                Ui.showActivity("timerDone", Tr.t("Таймер закончился"), 5000);
                root.stop();
            }
        }
    }
}
