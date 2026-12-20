pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Current weather from wttr.in (city from Settings, empty = by IP).
Singleton {
    id: root
    property string temp: ""       // "+3°"
    property string city: ""
    property int code: 0           // wttr weather code
    property var hourly: []        // [{ hour: "15", temp: 3, code: 116 }] for today+tomorrow, from now
    readonly property string icon: iconFor(code)
    function iconFor(c) {
        {
        if (c === 113) return "clear_day";
        if (c === 116) return "partly_cloudy_day";
        if (c === 119 || c === 122) return "cloud";
        if ([143, 248, 260].includes(c)) return "foggy";
        if ([200, 386, 389, 392, 395].includes(c)) return "thunderstorm";
        if ([179, 227, 230, 323, 326, 329, 332, 335, 338, 368, 371].includes(c)) return "weather_snowy";
        if (c > 0) return "rainy";
        return "cloud";
        }
    }
    Process {
        id: proc
        command: ["bash", "-c", `curl -sf --max-time 10 'wttr.in/${encodeURIComponent(Settings.weatherCity)}?format=j1'`]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text);
                    const cur = d.current_condition[0];
                    const t = parseInt(cur.temp_C);
                    root.temp = (t > 0 ? "+" : "") + t + "°";
                    root.code = parseInt(cur.weatherCode);
                    root.city = d.nearest_area?.[0]?.areaName?.[0]?.value ?? "";
                    const nowH = new Date().getHours();
                    const out = [];
                    (d.weather || []).slice(0, 2).forEach((day, di) => (day.hourly || []).forEach(h => {
                        const hr = parseInt(h.time) / 100;
                        if (di === 0 && hr + 3 <= nowH) return;
                        out.push({ hour: String(hr).padStart(2, "0"), temp: parseInt(h.tempC), code: parseInt(h.weatherCode) });
                    }));
                    root.hourly = out.slice(0, 8);
                } catch (e) {}
            }
        }
    }
    Timer { interval: Settings.weatherMinutes * 60000; repeat: true; running: true; triggeredOnStart: true; onTriggered: proc.running = true }
}
