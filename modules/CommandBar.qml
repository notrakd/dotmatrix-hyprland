pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import qs
import qs.components
import qs.services

// Command bar: one prompt at the bottom of the screen for apps, clipboard, emoji and wallpaper scenes.
// Results grow upward from the prompt (best match sits right above it). Tab switches mode.
// Super (tap) - apps, Super+V - clipboard, Super+. - emoji.
Scope {
    id: root
    readonly property bool open: Ui.barScreen !== ""
    readonly property var screen: Quickshell.screens.find(s => s.name === Ui.barScreen) ?? Quickshell.screens[0]
    readonly property var modes: ["apps", "clip", "emoji", "wall"]
    readonly property var modeNames: ({ apps: Tr.t("приложения"), clip: Tr.t("буфер"), emoji: Tr.t("эмодзи"), wall: Tr.t("обои") })
    function focused() { return Hyprland.focusedMonitor?.name ?? Settings.primaryScreen; }

    property string query: ""
    property int current: 0
    onOpenChanged: { query = ""; current = 0; if (open) { if (Ui.barMode === "clip") clipProc.running = true; } }
    Connections { target: Ui; function onBarModeChanged() { root.current = 0; root.query = ""; if (Ui.barMode === "clip") clipProc.running = true; } }
    Connections { target: Ui; function onLockedChanged() { Ui.barScreen = ""; } }

    // ---------- Super tap ----------
    // Hyprland fires "SUPER + SUPER_L" only when Super was released without any other key,
    // and only as a release event (no press) - so the release alone means "tapped".
    GlobalShortcut {
        name: "launcher"
        description: "Command bar (tap Super)"
        onReleased: Ui.toggleBar("apps", root.focused())
    }
    GlobalShortcut { name: "searchToggle"; onPressed: Ui.toggleBar("apps", root.focused()) }
    GlobalShortcut { name: "clipboard"; onPressed: { Ui.toggleBar("clip", root.focused()); } }
    GlobalShortcut { name: "emoji"; onPressed: { Ui.toggleBar("emoji", root.focused()); } }
    IpcHandler {
        target: "bar"
        function apps(): void { Ui.toggleBar("apps", root.focused()); }
        function clipboard(): void { Ui.toggleBar("clip", root.focused()); }
        function emoji(): void { Ui.toggleBar("emoji", root.focused()); }
        function wallpaper(): void { Ui.toggleBar("wall", root.focused()); }
        function close(): void { Ui.barScreen = ""; }
        function type(text: string): void { root.query = text; }
    }

    // ================= data =================
    // apps: launch counts make frequent apps rise
    FileView {
        id: usageFile
        path: Quickshell.env("HOME") + "/.local/state/dotmatrix/launcher.json"
        printErrors: false
        watchChanges: false
        blockLoading: true
    }
    property var usage: { try { return JSON.parse(usageFile.text()) } catch (e) { return {} } }
    function bump(id) {
        const u = Object.assign({}, usage); u[id] = (u[id] || 0) + 1; usage = u;
        Quickshell.execDetached(["bash", "-c", `mkdir -p ~/.local/state/dotmatrix && printf '%s' '${JSON.stringify(u).replace(/'/g, "")}' > ~/.local/state/dotmatrix/launcher.json`]);
    }
    function score(e, q) {
        const n = (e.name || "").toLowerCase(), g = (e.genericName || "").toLowerCase();
        const kw = (e.keywords || []).join(" ").toLowerCase() + " " + (e.id || "").toLowerCase();
        let s = 0;
        if (n.startsWith(q)) s = 100;
        else if (n.split(/[\s\-_]/).some(w => w.startsWith(q))) s = 80;
        else if (n.includes(q)) s = 60;
        else if (g.includes(q)) s = 40;
        else if (kw.includes(q)) s = 30;
        else {   // letters in order (fuzzy)
            let i = 0; for (const ch of n) if (ch === q[i]) i++;
            if (i === q.length) s = 10; else return -1;
        }
        return s + Math.min(20, (root.usage[e.id] || 0) * 2);
    }
    readonly property var appResults: {
        const q = query.trim().toLowerCase();
        const all = DesktopEntries.applications.values.filter(e => !e.noDisplay);
        if (q === "") return all.slice().sort((a, b) => (usage[b.id] || 0) - (usage[a.id] || 0) || a.name.localeCompare(b.name)).slice(0, 8);
        return all.map(e => ({ e: e, s: score(e, q) })).filter(x => x.s >= 0).sort((a, b) => b.s - a.s).slice(0, 8).map(x => x.e);
    }
    // calculator: "=2+2" or anything that looks like math
    property string calc: ""
    function isMath(q) { return /^=/.test(q) || /^[\d\s.+\-*/^()%,]+$/.test(q) && /[+\-*/^%]/.test(q); }
    onQueryChanged: { current = 0; if (Ui.barMode === "apps" && isMath(query)) calcDebounce.restart(); else calc = ""; }
    Timer {
        id: calcDebounce; interval: 150
        onTriggered: {
            const ex = root.query.replace(/^=/, "").replace(/,/g, ".").replace(/\^/g, "**").trim();
            if (/^[\d\s.+\-*/()%]+$/.test(ex.replace(/\*\*/g, "*"))) {   // plain arithmetic: compute here
                try { const v = Function(`"use strict"; return (${ex});`)(); if (isFinite(v)) { root.calc = String(Math.round(v * 1e10) / 1e10); return; } } catch (e) {}
            }
            root.calcQuery = root.query.replace(/^=/, "");   // units, functions... -> qalc
            if (!calcProc.running) calcProc.running = true;
        }
    }
    property string calcQuery: ""
    Process {
        id: calcProc
        command: ["qalc", "-t", "--", root.calcQuery]
        stdout: StdioCollector { onStreamFinished: root.calc = text.trim() }
    }

    // clipboard
    property var clipItems: []
    Process {
        id: clipProc
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: root.clipItems = text.split("\n").filter(l => l.includes("\t")).slice(0, 200).map(l => {
                const i = l.indexOf("\t");
                return { id: l.slice(0, i), text: l.slice(i + 1) };
            })
        }
    }
    readonly property var clipResults: {
        const q = query.toLowerCase();
        return clipItems.filter(c => q === "" || c.text.toLowerCase().includes(q)).slice(0, 8);
    }

    // emoji: assets/emoji.txt, one "<emoji> <name>" per line
    FileView {
        id: emojiFile
        path: Quickshell.shellDir + "/assets/emoji.txt"
        printErrors: false
    }
    readonly property var emojiAll: {
        const t = emojiFile.text();
        return t.split("\n").filter(l => l.trim() !== "").map(l => {
            const sp = l.indexOf(" "); return { e: l.slice(0, sp), name: l.slice(sp + 1) };
        });
    }
    readonly property var emojiResults: {
        const q = query.toLowerCase().trim();
        if (q === "") return emojiAll.slice(0, 36);
        const words = q.split(/\s+/);
        return emojiAll.filter(x => words.every(w => x.name.includes(w))).slice(0, 36);
    }

    readonly property int count: Ui.barMode === "apps" ? appResults.length + (calc ? 1 : 0)
        : Ui.barMode === "clip" ? clipResults.length : Ui.barMode === "emoji" ? emojiResults.length : 3

    function activate(i) {
        const m = Ui.barMode;
        if (m === "apps") {
            if (calc) { if (i === 0) { Quickshell.execDetached(["wl-copy", calc.replace(/^.*=\s*/, "")]); Ui.barScreen = ""; return; } i--; }
            const e = appResults[i]; if (!e) return;
            bump(e.id); e.execute();
        } else if (m === "clip") {
            const c = clipResults[i]; if (!c) return;
            Quickshell.execDetached(["bash", "-c", `cliphist decode '${c.id}' | wl-copy`]);
        } else if (m === "emoji") {
            const x = emojiResults[i]; if (!x) return;
            Quickshell.execDetached(["wl-copy", x.e]);
        } else {
            Quickshell.execDetached(["bash", "-c", `mkdir -p "$(dirname '${Settings.sceneFile}')"; echo ${i} > '${Settings.sceneFile}'`]);
            return;   // stay open to compare scenes
        }
        Ui.barScreen = "";
    }
    function cycle(d) {
        Ui.barMode = modes[(modes.indexOf(Ui.barMode) + d + modes.length) % modes.length];
    }

    // ================= window =================
    PanelWindow {
        id: win
        screen: root.screen
        visible: root.open || rise.running
        color: "transparent"
        anchors.bottom: true
        margins.bottom: 22
        implicitWidth: 760
        implicitHeight: 540
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "dotmatrix:commandBar"
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        mask: Region { item: sheet }
        HyprlandFocusGrab { windows: [win]; active: root.open; onCleared: Ui.barScreen = "" }

        Rectangle {
            id: sheet
            width: parent.width
            height: content.implicitHeight + 32
            anchors.bottom: parent.bottom
            property real slide: root.open ? 0 : height + 20
            transform: Translate { y: sheet.slide }
            opacity: root.open ? 1 : 0
            Behavior on slide { NumberAnimation { id: rise; duration: 340; easing.type: Easing.OutCubic } }
            Behavior on height { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: 180 } }
            color: Theme.panel
            radius: 26
            border.width: 1
            border.color: Theme.line

            ColumnLayout {
                id: content
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 16 }
                spacing: 10

                // ---------- results ----------
                // apps / clipboard: rows, best match at the bottom
                Column {
                    Layout.fillWidth: true
                    visible: Ui.barMode === "apps" || Ui.barMode === "clip"
                    spacing: 2
                    Repeater {
                        model: Ui.barMode === "apps" ? (root.calc ? [{ calc: root.calc }].concat(root.appResults) : root.appResults) : root.clipResults
                        Rectangle {
                            id: row
                            required property var modelData
                            required property int index
                            readonly property int rev: root.count - 1 - index
                            readonly property var item: Ui.barMode === "apps" ? (root.calc ? [{ calc: root.calc }].concat(root.appResults) : root.appResults)[rev] : root.clipResults[rev]
                            readonly property bool sel: rev === root.current
                            width: parent.width
                            height: 46
                            radius: 14
                            color: sel ? Theme.panelHi : rowM.containsMouse ? "#181818" : "transparent"
                            border.width: sel ? 1 : 0
                            border.color: Theme.line
                            RowLayout {
                                anchors { fill: parent; leftMargin: 12; rightMargin: 14 }
                                spacing: 12
                                Txt { text: String(row.rev + 1).padStart(2, "0"); font.family: Theme.dotFont; font.pixelSize: 15; font.weight: Font.Black; color: row.sel ? Theme.red : "#444" }
                                Image {
                                    visible: Ui.barMode === "apps" && !row.item?.calc
                                    Layout.preferredWidth: 26; Layout.preferredHeight: 26
                                    source: visible ? Quickshell.iconPath(row.item?.icon ?? "", "application-x-executable") : ""
                                    sourceSize: Qt.size(52, 52)
                                    asynchronous: true
                                    opacity: row.sel ? 1 : 0.75
                                }
                                Icon { visible: Ui.barMode === "clip" || !!row.item?.calc; text: row.item?.calc ? "calculate" : (row.item?.text ?? "").startsWith("[[ binary") ? "image" : "content_paste"; size: 20; color: row.sel ? Theme.text : Theme.dim }
                                Txt {
                                    Layout.fillWidth: true
                                    text: row.item?.calc ?? (Ui.barMode === "apps" ? row.item?.name ?? "" : ((row.item?.text ?? "").startsWith("[[ binary") ? Tr.t("картинка: ") + (row.item?.text ?? "").replace(/^\[\[ binary data |\]\]$/g, "") : row.item?.text ?? ""))
                                    font.pixelSize: 14
                                    elide: Text.ElideRight
                                }
                                Txt {
                                    visible: Ui.barMode === "apps" && !row.item?.calc
                                    text: row.item?.genericName ?? ""
                                    muted: true; font.pixelSize: 11
                                    Layout.maximumWidth: 220; elide: Text.ElideRight
                                }
                                Txt { visible: row.sel; text: row.item?.calc ? Tr.t("Enter: копировать") : Ui.barMode === "clip" ? Tr.t("Enter: в буфер") : "↵"; color: Theme.red; font.pixelSize: 11 }
                            }
                            MouseArea {
                                id: rowM
                                anchors.fill: parent
                                hoverEnabled: true
                                onEntered: root.current = row.rev
                                onClicked: root.activate(row.rev)
                            }
                        }
                    }
                }

                // emoji grid
                Grid {
                    Layout.alignment: Qt.AlignHCenter
                    visible: Ui.barMode === "emoji"
                    columns: 12
                    spacing: 4
                    Repeater {
                        model: Ui.barMode === "emoji" ? root.emojiResults : []
                        Rectangle {
                            id: em
                            required property var modelData
                            required property int index
                            width: 54; height: 54; radius: 14
                            color: index === root.current ? Theme.panelHi : emM.containsMouse ? "#181818" : "transparent"
                            border.width: index === root.current ? 1 : 0
                            border.color: Theme.red
                            Text { anchors.centerIn: parent; text: em.modelData.e; font.pixelSize: 28 }
                            MouseArea { id: emM; anchors.fill: parent; hoverEnabled: true; onEntered: root.current = em.index; onClicked: root.activate(em.index) }
                        }
                    }
                }

                // wallpaper scenes, live
                Row {
                    Layout.alignment: Qt.AlignHCenter
                    visible: Ui.barMode === "wall"
                    spacing: 12
                    Repeater {
                        model: [Tr.t("поле точек"), Tr.t("кольца"), Tr.t("рельеф")]
                        Column {
                            id: sc
                            required property string modelData
                            required property int index
                            spacing: 6
                            Rectangle {
                                width: 228; height: 128; radius: 16; clip: true
                                color: "#000"
                                border.width: sc.index === root.current ? 2 : 1
                                border.color: sc.index === root.current ? Theme.red : Theme.line
                                LiveWall {
                                    anchors.fill: parent; anchors.margins: 2
                                    running: root.open && Ui.barMode === "wall"
                                    followMouse: false
                                    scene: sc.index
                                }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onEntered: root.current = sc.index; hoverEnabled: true; onClicked: root.activate(sc.index) }
                            }
                            Txt { anchors.horizontalCenter: parent.horizontalCenter; text: sc.modelData; font.pixelSize: 12; color: sc.index === root.current ? Theme.text : Theme.dim }
                        }
                    }
                }

                Txt {
                    Layout.alignment: Qt.AlignHCenter
                    visible: root.count === 0
                    text: Ui.barMode === "clip" ? Tr.t("буфер пуст") : Tr.t("ничего не найдено")
                    muted: true; font.pixelSize: 13
                    Layout.topMargin: 10; Layout.bottomMargin: 10
                }

                Rectangle { Layout.fillWidth: true; height: 1; color: Theme.line }

                // ---------- prompt ----------
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12
                    Txt { text: "›"; color: Theme.red; font.pixelSize: 28; font.weight: Font.Bold; Layout.leftMargin: 6 }
                    TextInput {
                        id: input
                        Layout.fillWidth: true
                        text: root.query
                        onTextChanged: root.query = text
                        color: Theme.text
                        font.family: Theme.font
                        font.pixelSize: 20
                        selectionColor: Theme.red
                        cursorDelegate: Rectangle { width: 2; color: Theme.red }
                        focus: root.open
                        opacity: Ui.barMode === "wall" ? 0 : 1
                        Txt {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: input.text === ""
                            text: Ui.barMode === "apps" ? Tr.t("приложение или =2+2") : Ui.barMode === "clip" ? Tr.t("поиск в буфере") : Tr.t("смайлик по-английски: fire, heart")
                            color: "#555"; font.pixelSize: 20
                        }
                        Keys.onPressed: e => {
                            const grid = Ui.barMode === "emoji", wall = Ui.barMode === "wall";
                            if (e.key === Qt.Key_Escape) Ui.barScreen = "";
                            else if (e.key === Qt.Key_Tab) root.cycle(1);
                            else if (e.key === Qt.Key_Backtab) root.cycle(-1);
                            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) root.activate(root.current);
                            else if (e.key === Qt.Key_Up) root.current = Math.min(root.count - 1, root.current + (grid ? -12 : 1)) < 0 ? root.current : Math.min(root.count - 1, root.current + (grid ? -12 : 1));
                            else if (e.key === Qt.Key_Down) root.current = Math.max(0, root.current + (grid ? 12 : -1)) >= root.count ? root.current : Math.max(0, root.current + (grid ? 12 : -1));
                            else if ((grid || wall) && e.key === Qt.Key_Left) root.current = Math.max(0, root.current - 1);
                            else if ((grid || wall) && e.key === Qt.Key_Right) root.current = Math.min(root.count - 1, root.current + 1);
                            else return;
                            e.accepted = true;
                        }
                    }
                    // mode switch
                    Row {
                        spacing: 14
                        Repeater {
                            model: root.modes
                            Column {
                                id: md
                                required property string modelData
                                spacing: 3
                                Txt { text: root.modeNames[md.modelData]; font.pixelSize: 11; color: Ui.barMode === md.modelData ? Theme.text : Theme.dim
                                    MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: { Ui.barMode = md.modelData; input.forceActiveFocus(); } } }
                                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 4; height: 4; radius: 2; color: Theme.red; visible: Ui.barMode === md.modelData }
                            }
                        }
                    }
                }
            }
        }
    }
}
