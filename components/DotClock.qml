import QtQuick
import qs.services

// Dot-matrix clock. On every change the dots of the new digits
// fly in from scattered positions and the old ones fade out.
Canvas {
    id: root
    property string text: Time.hhmm
    property real dot: 8            // dot diameter
    property real gap: 3            // space between dots
    property color color: "#e8e8e8"
    property real scatter: 60       // how far dots fly from, px

    readonly property real cell: dot + gap
    readonly property var glyphs: ({
        "0": ["01110","10001","10011","10101","11001","10001","01110"],
        "1": ["00100","01100","00100","00100","00100","00100","01110"],
        "2": ["01110","10001","00001","00010","00100","01000","11111"],
        "3": ["11110","00001","00001","01110","00001","00001","11110"],
        "4": ["00010","00110","01010","10010","11111","00010","00010"],
        "5": ["11111","10000","11110","00001","00001","10001","01110"],
        "6": ["00110","01000","10000","11110","10001","10001","01110"],
        "7": ["11111","00001","00010","00100","01000","01000","01000"],
        "8": ["01110","10001","10001","01110","10001","10001","01110"],
        "9": ["01110","10001","10001","01111","00001","00010","01100"],
        ":": ["0","0","1","0","1","0","0"],
        "/": ["001","001","010","010","010","100","100"],
        " ": ["0","0","0","0","0","0","0"]
    })

    function layout(str) {
        let pts = [], x = 0;
        for (const ch of str) {
            const g = glyphs[ch] ?? glyphs[" "];
            for (let r = 0; r < 7; r++)
                for (let c = 0; c < g[r].length; c++)
                    if (g[r][c] === "1") pts.push({ gx: x + c, gy: r, key: `${x + c},${r}` });
            x += g[0].length + 1;
        }
        return { pts: pts, cols: x - 1 };
    }

    property var cur: layout(text)
    property var prev: ({ pts: [], cols: 0 })
    property var offsets: []
    property real p: 1   // animation progress 0..1

    implicitWidth: Math.max(1, cur.cols) * cell
    implicitHeight: 7 * cell

    onTextChanged: {
        prev = cur;
        cur = layout(text);
        const stay = new Set(prev.pts.map(d => d.key));
        offsets = cur.pts.map(d => stay.has(d.key) ? null : {
            dx: (Math.random() - 0.5) * 2 * scatter,
            dy: (Math.random() - 0.5) * 2 * scatter,
            delay: Math.random() * 0.35
        });
        anim.restart();
    }
    NumberAnimation on p { id: anim; from: 0; to: 1; duration: 900; running: false }
    onPChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onAvailableChanged: requestPaint()
    Component.onCompleted: requestPaint()
    onColorChanged: requestPaint()
    onCellChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        const r = dot / 2;
        const curKeys = new Set(cur.pts.map(d => d.key));
        // old dots that disappear: shrink + fade
        ctx.fillStyle = String(color);
        for (const d of prev.pts) {
            if (curKeys.has(d.key) || p >= 1) continue;
            ctx.globalAlpha = 1 - p;
            ctx.beginPath(); ctx.arc(d.gx * cell + r, d.gy * cell + r, r * (1 - p * 0.6), 0, Math.PI * 2); ctx.fill();
        }
        // new dots: fly in from scattered positions
        for (let i = 0; i < cur.pts.length; i++) {
            const d = cur.pts[i], o = offsets[i];
            let x = d.gx * cell, y = d.gy * cell, a = 1;
            if (o && p < 1) {
                const t = Math.max(0, Math.min(1, (p - o.delay) / (1 - o.delay)));
                const e = 1 - Math.pow(1 - t, 3);
                x += o.dx * (1 - e); y += o.dy * (1 - e); a = t;
            }
            ctx.globalAlpha = a;
            ctx.beginPath(); ctx.arc(x + r, y + r, r, 0, Math.PI * 2); ctx.fill();
        }
        ctx.globalAlpha = 1;
    }
}
// rev 2
