pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Bluetooth
import Quickshell.Services.SystemTray
import qs
import qs.components
import qs.services

// Island: one capsule that morphs between faces with a single spring.
// Faces: compact, music, peek (new notification), volume, layout, full (hover/click).
// The shape moves first, the content fades in after it. Works the same on every monitor.
Scope {
    id: root

    // ---------- live activities fed from services ----------
    property bool armed: false            // skip the initial property values at startup
    Timer { interval: 1500; running: true; onTriggered: root.armed = true }
    Connections {
        target: Audio
        function onVolumeChanged() { if (root.armed) Ui.showActivity("volume", Audio.volume, Settings.activityDuration); }
        function onMutedChanged() { if (root.armed) Ui.showActivity("volume", Audio.volume, Settings.activityDuration); }
    }
    Connections {
        target: Kb
        function onChanged() { if (root.armed) Ui.showActivity("layout", Kb.code, Settings.layoutFlashDuration); }
    }

    // ---------- notification peek ----------
    property var peek: null
    Connections {
        target: Notifs
        function onArrived(n) {
            root.peek = { app: n.appName ?? "", title: n.summary ?? "", body: (n.body ?? "").replace(/<[^>]*>/g, "") };
            peekTimer.restart();
        }
    }
    Timer { id: peekTimer; interval: Settings.peekDuration }

    signal toggleRequested()
    IpcHandler {
        target: "island"
        function toggle(): void { root.toggleRequested(); }
    }

    readonly property bool btOn: Bluetooth.defaultAdapter?.enabled ?? false
    readonly property bool btConnected: Bluetooth.devices.values.some(d => d.connected)

    // full island open on any monitor -> poll track position and system stats
    readonly property bool anyFull: islands.instances.some(w => w.showsFull)
    Binding { target: Media; property: "positionWanted"; value: root.anyFull; when: Ui.playerScreen === "" }
    Binding { target: Ui; property: "islandFull"; value: root.anyFull }

    Variants {
        id: islands
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            readonly property bool primary: modelData.name === Settings.primaryScreen
            readonly property var hmon: Hyprland.monitorFor(modelData)
            readonly property bool fullscreen: Ui.fullscreenOn(modelData.name)

            // ---------- open / close with hysteresis ----------
            property bool open: false
            property bool pinned: false
            Timer { id: openTimer; interval: Settings.hoverOpenDelay; onTriggered: win.open = true }
            Timer { id: closeTimer; interval: Settings.hoverCloseDelay; onTriggered: { win.open = false; win.pinned = false; } }
            function hoverChanged(h) {
                if (h) { closeTimer.stop(); if (!win.open) openTimer.restart(); }
                else { openTimer.stop(); if (win.open) closeTimer.restart(); }
            }

            // fullscreen: island slides away; touching the top edge brings it back
            property bool reveal: false
            readonly property bool tucked: (fullscreen || Ui.islandHidden) && !reveal && !open && Ui.activity === ""

            // ---------- which face ----------
            readonly property string mode: {
                if (open || pinned) return "full";
                if (["volume", "layout", "copy", "shot", "bt", "charge", "timerDone"].includes(Ui.activity)) return Ui.activity;
                if (peekTimer.running && root.peek && !Ui.dnd && !Ui.game) return "peek";
                if (Ui.game || Ui.dnd) return "mini";
                if (Events.recording) return "rec";
                if (Events.pacman || Events.downloading) return "task";
                if (Timers.active) return "timer";
                if (Media.playing) return "music";
                return "compact";
            }
            readonly property var sizes: ({
                compact: Qt.size(268, 36),
                music: Qt.size(430, 36),
                peek: Qt.size(520, 78),
                volume: Qt.size(380, 36),
                layout: Qt.size(150, 56),
                mini: Qt.size(124, 32),
                copy: Qt.size(440, 36),
                shot: Qt.size(380, 112),
                bt: Qt.size(380, 56),
                charge: Qt.size(320, 36),
                timerDone: Qt.size(380, 56),
                task: Qt.size(380, 36),
                timer: Qt.size(330, 36),
                rec: Qt.size(210, 36),
                full: Qt.size(700, Weather.hourly.length > 0 ? 306 : 196)
            })
            property string face: "compact"   // the face whose content is currently shown
            property real contentOpacity: 1
            onModeChanged: {
                swap.restart();
                if (mode === "full") Notifs.markRead();
            }
            SequentialAnimation {
                id: swap
                NumberAnimation { target: win; property: "contentOpacity"; to: 0; duration: Theme.fadeOut }
                ScriptAction { script: win.face = win.mode }
                PauseAnimation { duration: Theme.contentDelay }
                NumberAnimation { target: win; property: "contentOpacity"; to: 1; duration: Theme.fadeIn; easing.type: Easing.OutCubic }
            }
            Connections {
                target: root
                function onToggleRequested() { if (win.primary) { win.pinned = !win.pinned; win.open = win.pinned; } }
            }
            property bool showsFull: face === "full"

            visible: !Ui.locked
            color: "transparent"
            anchors { top: true; left: true; right: true }
            implicitHeight: 330
            exclusionMode: ExclusionMode.Normal
            exclusiveZone: Settings.islandReserve
            WlrLayershell.namespace: "dotmatrix:island"
            WlrLayershell.layer: fullscreen ? WlrLayer.Overlay : WlrLayer.Top
            mask: Region {
                item: win.tucked ? edge : pill
                Region { item: win.tucked ? null : leftPill }
                Region { item: win.tucked ? null : rightPill }
            }

            // thin strip at the very top that reveals the island over fullscreen windows
            Item {
                id: edge
                anchors { top: parent.top; left: parent.left; right: parent.right }
                height: 2
                HoverHandler { onHoveredChanged: if (hovered) { win.reveal = true; revealTimer.restart(); } }
            }
            Timer { id: revealTimer; interval: 2500; onTriggered: if (!pillHover.hovered) win.reveal = false }

            // ================= the island =================
            Rectangle {
                id: pill
                readonly property size target: win.sizes[win.mode]
                anchors.horizontalCenter: parent.horizontalCenter
                y: win.tucked ? -height - 4 : Settings.islandTop
                opacity: win.tucked ? 0 : 1
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: 220 } }
                width: target.width
                height: target.height
                radius: Math.min(height / 2, 26)
                color: Theme.panel
                border.width: 1
                border.color: win.mode === "peek" ? Qt.darker(Theme.red, 1.4) : Theme.line
                Behavior on border.color { ColorAnimation { duration: 300 } }
                Behavior on width { NumberAnimation { duration: Theme.morph; easing.type: Easing.OutBack; easing.overshoot: Theme.overshoot } }
                Behavior on height { NumberAnimation { duration: Theme.morph; easing.type: Easing.OutBack; easing.overshoot: Theme.overshoot } }
                Behavior on y { NumberAnimation { duration: 380; easing.type: Easing.OutCubic } }
                clip: true

                HoverHandler {
                    id: pillHover
                    onHoveredChanged: {
                        win.hoverChanged(hovered);
                        if (!hovered && win.reveal) revealTimer.restart();
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                    onClicked: m => {
                        if (m.button === Qt.MiddleButton) Media.toggle();
                        else if (m.button === Qt.RightButton) Ui.toggleCc(win.modelData.name);
                        else if (win.face === "shot") Quickshell.execDetached(["xdg-open", Events.shot]);
                        else if (win.face === "music") Ui.playerScreen = Ui.playerScreen === win.modelData.name ? "" : win.modelData.name;
                        else if (win.face === "timer") Timers.togglePause();
                        else if (win.face === "rec") Quickshell.execDetached(["pkill", "-INT", "wf-recorder"]);
                        else { win.pinned = !(win.open || win.pinned); win.open = win.pinned; }
                    }
                    onWheel: w => {
                        const up = w.angleDelta.y > 0;
                        if (win.face === "music" && w.x > 40 && w.x < pill.width - 110) Media.seek(up ? 5 : -5);
                        else Audio.step(up ? 0.02 : -0.02);
                    }
                }

                // all faces share the pill; only the current one is visible
                component Face: Item {
                    required property string name
                    anchors.top: parent.top
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: win.sizes[name].width
                    height: win.sizes[name].height
                    opacity: win.face === name ? win.contentOpacity : 0
                    visible: opacity > 0.001
                }

                // ---------- compact ----------
                Face {
                    name: "compact"
                    RowLayout {
                        anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                        spacing: 10
                        WsDots {}
                        Item { Layout.fillWidth: true }
                        DotClock { dot: 2.6; gap: 1.2; scatter: 14; color: Theme.text; Layout.alignment: Qt.AlignVCenter }
                        Item { Layout.fillWidth: true }
                        Txt {
                            visible: Settings.showWeatherInIsland && Weather.temp !== ""
                            text: Weather.temp; muted: true; font.pixelSize: 12
                        }
                        UnreadMark {}
                    }
                }

                // ---------- music ----------
                Face {
                    name: "music"
                    RowLayout {
                        anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                        spacing: 10
                        MiniEq {}
                        Txt {
                            Layout.fillWidth: true
                            text: Media.title + (Media.artist ? "  ·  " + Media.artist : "")
                            elide: Text.ElideRight
                            muted: true; font.pixelSize: 12
                        }
                        DotClock { dot: 2.6; gap: 1.2; scatter: 14; color: Theme.text; Layout.alignment: Qt.AlignVCenter }
                        UnreadMark {}
                    }
                }

                // ---------- peek: new notification ----------
                Face {
                    name: "peek"
                    ColumnLayout {
                        anchors { fill: parent; leftMargin: 18; rightMargin: 18; topMargin: 10; bottomMargin: 10 }
                        spacing: 2
                        RowLayout {
                            spacing: 8
                            Rectangle { width: 6; height: 6; radius: 3; color: Theme.red }
                            Txt { text: (root.peek?.app ?? "").toUpperCase(); muted: true; font.pixelSize: 10; font.letterSpacing: 1.5 }
                            Item { Layout.fillWidth: true }
                            Txt { text: Time.hhmm; muted: true; font.pixelSize: 10 }
                        }
                        Txt { Layout.fillWidth: true; text: root.peek?.title ?? ""; font.pixelSize: 13; font.weight: Font.DemiBold; elide: Text.ElideRight }
                        Txt { Layout.fillWidth: true; text: root.peek?.body ?? ""; muted: true; font.pixelSize: 12; elide: Text.ElideRight }
                    }
                }

                // ---------- volume ----------
                Face {
                    name: "volume"
                    RowLayout {
                        anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
                        spacing: 12
                        Icon { text: Audio.muted ? "volume_off" : Audio.volume < 0.35 ? "volume_down" : "volume_up"; size: 17 }
                        DotBar {
                            Layout.fillWidth: true
                            value: Audio.muted ? 0 : Audio.volume
                            count: 26; dot: 5; redHead: true
                        }
                        Txt { text: Math.round(Audio.volume * 100); font.pixelSize: 12; Layout.minimumWidth: 24; horizontalAlignment: Text.AlignRight }
                    }
                }

                // ---------- keyboard layout ----------
                Face {
                    name: "layout"
                    Txt {
                        anchors.centerIn: parent
                        text: Kb.code
                        font.family: Theme.dotFont
                        font.pixelSize: 34
                        font.weight: Font.Black
                    }
                }

                // ---------- full ----------
                Face {
                    name: "full"
                    ColumnLayout {
                        anchors { fill: parent; leftMargin: 18; rightMargin: 18; topMargin: 12; bottomMargin: 14 }
                        spacing: 10

                        // row 1: workspaces, date, clock, weather
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 14
                            WsDots {}
                            Item { Layout.fillWidth: true }
                            Column {
                                Txt { text: Tr.locale.toString(Time.date, "dddd"); font.pixelSize: 13 }
                                Txt { text: Tr.locale.toString(Time.date, "d MMMM"); color: Theme.red; font.pixelSize: 11 }
                            }
                            DotClock { dot: 4; gap: 1.6; scatter: 18; color: Theme.text; Layout.alignment: Qt.AlignVCenter }
                            Row {
                                visible: Weather.temp !== ""
                                spacing: 4
                                Icon { text: Weather.icon; size: 20; filled: true }
                                Txt { text: Weather.temp; font.pixelSize: 13 }
                            }
                            Item { Layout.fillWidth: true }
                            UnreadMark {}
                        }

                        Rectangle { Layout.fillWidth: true; height: 1; color: Theme.line }

                        // row 2: media
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 14
                            Rectangle {
                                implicitWidth: 64; implicitHeight: 64; radius: 10
                                color: "#121212"; clip: true
                                DotImage { anchors.fill: parent; source: Media.art; cells: 22 }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Ui.playerScreen = win.modelData.name; win.open = false; win.pinned = false; } }
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 3
                                Txt { Layout.fillWidth: true; text: Media.title || Tr.t("Ничего не играет"); font.pixelSize: 13; elide: Text.ElideRight }
                                Txt { Layout.fillWidth: true; text: Media.artist; muted: true; font.pixelSize: 11; elide: Text.ElideRight; visible: text !== "" }
                                RowLayout {
                                    visible: Media.length > 0
                                    spacing: 8
                                    Txt { text: fmt(Media.position); muted: true; font.pixelSize: 10; function fmt(s) { return Math.floor(s / 60) + ":" + String(Math.floor(s % 60)).padStart(2, "0"); } }
                                    DotBar { value: Media.position / Math.max(1, Media.length); count: 34; dot: 3.5; redHead: true }
                                    Txt { text: fmt(Media.length); muted: true; font.pixelSize: 10; function fmt(s) { return Math.floor(s / 60) + ":" + String(Math.floor(s % 60)).padStart(2, "0"); } }
                                }
                            }
                            Repeater {
                                model: [
                                    { icon: "skip_previous", act: () => Media.prev() },
                                    { icon: Media.playing ? "pause" : "play_arrow", act: () => Media.toggle() },
                                    { icon: "skip_next", act: () => Media.next() }
                                ]
                                Icon {
                                    required property var modelData
                                    text: modelData.icon; size: 26; filled: true
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: parent.modelData.act() }
                                }
                            }
                        }

                        Rectangle { Layout.fillWidth: true; height: 1; color: Theme.line }

                        // row 3: system at a glance
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 16
                            Stat { label: "CPU"; value: Sys.cpu }
                            Stat { label: "RAM"; value: Sys.mem }
                            Stat { label: "VOL"; value: Audio.muted ? 0 : Audio.volume }
                            Item { Layout.fillWidth: true }
                            Row {
                                visible: Sys.battery >= 0
                                spacing: 6
                                Txt { text: "BAT"; muted: true; font.pixelSize: 10; font.letterSpacing: 1; anchors.verticalCenter: parent.verticalCenter }
                                DotBar { value: Sys.battery; count: 10; dot: 4; redHead: true; anchors.verticalCenter: parent.verticalCenter }
                                Txt { text: Math.round(Sys.battery * 100) + (Sys.charging ? "+" : ""); font.pixelSize: 10; anchors.verticalCenter: parent.verticalCenter }
                            }
                            Txt {
                                visible: Sys.rx > 50 * 1024 || Sys.tx > 50 * 1024
                                text: "↓ " + Sys.fmtRate(Sys.rx) + "  ↑ " + Sys.fmtRate(Sys.tx)
                                muted: true; font.pixelSize: 11
                            }
                        }

                        // row 4: forecast - one dot column per 3 hours
                        Rectangle { Layout.fillWidth: true; height: 1; color: Theme.line; visible: Weather.hourly.length > 0 }
                        RowLayout {
                            Layout.fillWidth: true
                            visible: Weather.hourly.length > 0
                            readonly property real tmin: Math.min(...Weather.hourly.map(h => h.temp))
                            readonly property real tmax: Math.max(...Weather.hourly.map(h => h.temp))
                            id: fc
                            spacing: 0
                            Repeater {
                                model: Weather.hourly
                                Column {
                                    id: hc
                                    required property var modelData
                                    required property int index
                                    Layout.fillWidth: true
                                    spacing: 3
                                    readonly property int lit: 1 + Math.round((modelData.temp - fc.tmin) / Math.max(1, fc.tmax - fc.tmin) * 4)
                                    Txt { anchors.horizontalCenter: parent.horizontalCenter; text: (hc.modelData.temp > 0 ? "+" : "") + hc.modelData.temp + "°"; font.pixelSize: 11 }
                                    Column {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        spacing: 2
                                        Repeater {
                                            model: 5
                                            Rectangle {
                                                required property int index
                                                width: 4; height: 4; radius: 2
                                                readonly property int lvl: 4 - index
                                                color: lvl < hc.lit ? (lvl === hc.lit - 1 && hc.index === 0 ? Theme.red : Theme.text) : "#333"
                                            }
                                        }
                                    }
                                    Txt { anchors.horizontalCenter: parent.horizontalCenter; text: hc.index === 0 ? Tr.t("сейчас") : hc.modelData.hour; muted: true; font.pixelSize: 9 }
                                }
                            }
                        }
                    }
                }

                // ---------- mini (do not disturb / game) ----------
                Face {
                    name: "mini"
                    Row {
                        anchors.centerIn: parent
                        spacing: 8
                        Rectangle { width: 5; height: 5; radius: 2.5; color: Ui.game ? Theme.red : Theme.dim; anchors.verticalCenter: parent.verticalCenter }
                        DotClock { dot: 2.4; gap: 1.1; scatter: 10; color: Theme.text; anchors.verticalCenter: parent.verticalCenter }
                    }
                }

                // ---------- copied text ----------
                Face {
                    name: "copy"
                    RowLayout {
                        anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
                        spacing: 10
                        Icon { text: "content_paste"; size: 16; color: Theme.red }
                        Txt { text: Tr.t("скопировано"); muted: true; font.pixelSize: 11 }
                        Txt { Layout.fillWidth: true; text: "«" + Events.clip + "»"; font.pixelSize: 12; elide: Text.ElideRight }
                    }
                }

                // ---------- screenshot ----------
                Face {
                    name: "shot"
                    RowLayout {
                        anchors { fill: parent; margins: 10; leftMargin: 12; rightMargin: 18 }
                        spacing: 14
                        Rectangle {
                            Layout.preferredWidth: 152; Layout.fillHeight: true
                            radius: 12; color: "#000"; clip: true
                            border.width: 1; border.color: Theme.line
                            Image { anchors.fill: parent; anchors.margins: 1; source: win.face === "shot" ? "file://" + Events.shot : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(320, 200) }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4
                            RowLayout { spacing: 6; Rectangle { width: 6; height: 6; radius: 3; color: Theme.red } Txt { text: Tr.t("СКРИНШОТ"); muted: true; font.pixelSize: 10; font.letterSpacing: 1.5 } }
                            Txt { Layout.fillWidth: true; text: Events.shot.split("/").pop(); font.pixelSize: 11; elide: Text.ElideMiddle }
                            Txt { text: Tr.t("клик, чтобы открыть"); muted: true; font.pixelSize: 10 }
                        }
                    }
                }

                // ---------- bluetooth device ----------
                Face {
                    name: "bt"
                    readonly property var d: Ui.activity === "bt" ? Ui.activityValue : null
                    RowLayout {
                        anchors { fill: parent; leftMargin: 18; rightMargin: 18 }
                        spacing: 12
                        Icon { text: (parent.parent.d?.icon ?? "").includes("head") || (parent.parent.d?.icon ?? "").includes("audio") ? "headphones" : "bluetooth"; size: 24; color: parent.parent.d?.on ? Theme.text : Theme.dim }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Txt { Layout.fillWidth: true; text: parent.parent.parent.d?.name ?? ""; font.pixelSize: 13; font.weight: Font.DemiBold; elide: Text.ElideRight }
                            Txt { text: parent.parent.parent.d?.on ? Tr.t("подключено") : Tr.t("отключено"); color: parent.parent.parent.d?.on ? Theme.red : Theme.dim; font.pixelSize: 11 }
                        }
                        DotBar { visible: (parent.parent.d?.battery ?? -1) >= 0 && parent.parent.d?.on; value: parent.parent.d?.battery ?? 0; count: 10; dot: 5; redHead: true }
                        Txt { visible: (parent.parent.d?.battery ?? -1) >= 0 && parent.parent.d?.on; text: Math.round((parent.parent.d?.battery ?? 0) * 100) + "%"; font.pixelSize: 12 }
                    }
                }

                // ---------- charger plugged / unplugged ----------
                Face {
                    id: chargeFace
                    name: "charge"
                    property real fill: 0
                    onVisibleChanged: if (visible) { fill = 0; fillAnim.restart(); }
                    NumberAnimation { id: fillAnim; target: chargeFace; property: "fill"; from: 0; to: Sys.battery; duration: 1400; easing.type: Easing.OutCubic }
                    RowLayout {
                        anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
                        spacing: 10
                        Icon { text: Sys.charging ? "bolt" : "power_off"; size: 17; color: Sys.charging ? Theme.red : Theme.dim; filled: true }
                        DotBar { Layout.fillWidth: true; value: chargeFace.fill; count: 20; dot: 5; redHead: true }
                        Txt { text: Math.round(Sys.battery * 100) + "%"; font.pixelSize: 12 }
                    }
                }

                // ---------- timer finished ----------
                Face {
                    name: "timerDone"
                    RowLayout {
                        anchors { fill: parent; leftMargin: 18; rightMargin: 18 }
                        spacing: 12
                        Icon { text: "timer"; size: 24; color: Theme.red }
                        Txt { Layout.fillWidth: true; text: Ui.activity === "timerDone" ? Ui.activityValue : ""; font.pixelSize: 14; font.weight: Font.DemiBold; elide: Text.ElideRight }
                    }
                }

                // ---------- running task: download / pacman ----------
                Face {
                    id: taskFace
                    name: "task"
                    property int step: 0
                    Timer { interval: 120; repeat: true; running: taskFace.visible; onTriggered: taskFace.step = (taskFace.step + 1) % 16 }
                    RowLayout {
                        anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
                        spacing: 10
                        Icon { text: Events.pacman ? "system_update_alt" : "download"; size: 17; color: Theme.red }
                        Txt { text: Events.pacman ? Tr.t("обновление") : Tr.t("загрузка"); font.pixelSize: 12 }
                        Row {   // a lit dot running along a dotted track
                            Layout.fillWidth: true
                            spacing: 4
                            Repeater {
                                model: 16
                                Rectangle {
                                    required property int index
                                    width: 4; height: 4; radius: 2
                                    readonly property int dist: (taskFace.step - index + 16) % 16
                                    color: dist === 0 ? Theme.red : dist < 4 ? Qt.rgba(0.9, 0.9, 0.9, 1 - dist * 0.25) : "#2a2a2a"
                                }
                            }
                        }
                        Txt { text: Sys.fmtRate(Sys.rx); muted: true; font.pixelSize: 11 }
                    }
                    Binding { target: Ui; property: "taskVisible"; value: taskFace.visible; when: win.primary }
                }

                // ---------- screen recording ----------
                Face {
                    name: "rec"
                    RowLayout {
                        anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
                        spacing: 10
                        Rectangle { width: 10; height: 10; radius: 5; color: Theme.red }
                        Txt { text: Tr.t("запись"); font.pixelSize: 12 }
                        Item { Layout.fillWidth: true }
                        Txt { text: Events.recordText; font.family: Theme.dotFont; font.pixelSize: 18; font.weight: Font.Black }
                    }
                }

                // ---------- timer / pomodoro / stopwatch ----------
                Face {
                    name: "timer"
                    RowLayout {
                        anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
                        spacing: 10
                        Icon { text: Timers.kind === "stopwatch" ? "timer" : Timers.kind === "pomodoro" ? (Timers.breakTime ? "coffee" : "self_improvement") : "hourglass_top"; size: 17; color: Timers.paused ? Theme.dim : Theme.red }
                        DotBar { Layout.fillWidth: true; value: Timers.progress; count: 20; dot: 4; redHead: !Timers.paused }
                        Txt { text: Timers.text; font.family: Theme.dotFont; font.pixelSize: 18; font.weight: Font.Black; color: Timers.paused ? Theme.dim : Theme.text }
                    }
                }
            }

            // ================= left capsule: tray =================
            Rectangle {
                id: leftPill
                anchors.left: parent.left
                anchors.leftMargin: 12
                y: win.tucked ? -height - 4 : Settings.islandTop
                opacity: win.tucked ? 0 : 1
                visible: opacity > 0 && Settings.showTray && win.primary && SystemTray.items.values.length > 0
                Behavior on opacity { NumberAnimation { duration: 220 } }
                Behavior on y { NumberAnimation { duration: 380; easing.type: Easing.OutCubic } }
                height: 36
                width: trayRow.implicitWidth + 24
                radius: 18
                color: Theme.panel
                border.width: 1
                border.color: Theme.line
                Behavior on width { NumberAnimation { duration: Theme.morph; easing.type: Easing.OutBack; easing.overshoot: Theme.overshoot } }
                Row {
                    id: trayRow
                    anchors.centerIn: parent
                    spacing: 8
                    Repeater {
                        model: SystemTray.items
                        Item {
                            id: trayIt
                            required property SystemTrayItem modelData
                            width: 20; height: 20
                            anchors.verticalCenter: parent.verticalCenter
                            Image { anchors.fill: parent; source: trayIt.modelData.icon; sourceSize: Qt.size(40, 40); smooth: true }
                            MouseArea {
                                id: trayMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: m => {
                                    if (m.button === Qt.LeftButton) trayIt.modelData.activate();
                                    else if (trayIt.modelData.hasMenu) trayIt.modelData.display(win, trayIt.mapToItem(null, 0, 0).x, 46);
                                }
                            }
                            Rectangle {   // red × on hover: quit completely
                                visible: trayMouse.containsMouse || quitMouse.containsMouse
                                z: 5
                                x: parent.width - 8; y: -4
                                width: 13; height: 13; radius: 6.5
                                color: Theme.red
                                Txt { anchors.centerIn: parent; text: "×"; color: "white"; font.pixelSize: 11; font.bold: true }
                                MouseArea {
                                    id: quitMouse
                                    anchors.fill: parent; anchors.margins: -2
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Quickshell.execDetached([Quickshell.shellDir + "/scripts/tray-quit", trayIt.modelData.id])
                                }
                            }
                            ToolTip {
                                visible: trayMouse.containsMouse
                                delay: 500
                                text: (trayIt.modelData.tooltipTitle || trayIt.modelData.title || trayIt.modelData.id) + Tr.t(". Клик: открыть, ПКМ: меню, красная точка: закрыть")
                            }
                        }
                    }
                }
            }

            // ================= right capsule: status =================
            Rectangle {
                id: rightPill
                anchors.right: parent.right
                anchors.rightMargin: 12
                y: win.tucked ? -height - 4 : Settings.islandTop
                opacity: win.tucked ? 0 : 1
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: 220 } }
                Behavior on y { NumberAnimation { duration: 380; easing.type: Easing.OutCubic } }
                height: 36
                width: statusRow.implicitWidth + 28
                radius: 18
                color: Theme.panel
                border.width: 1
                border.color: Theme.line
                Behavior on width { NumberAnimation { duration: Theme.morph; easing.type: Easing.OutBack; easing.overshoot: Theme.overshoot } }
                Row {
                    id: statusRow
                    anchors.centerIn: parent
                    spacing: 12
                    Txt { text: Kb.code; font.pixelSize: 12; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter }
                    Row {
                        spacing: 4
                        anchors.verticalCenter: parent.verticalCenter
                        Icon { text: Audio.muted ? "volume_off" : "volume_up"; size: 16 }
                        Txt { text: Math.round(Audio.volume * 100); font.pixelSize: 12 }
                    }
                    Icon { text: Net.icon; size: 16; anchors.verticalCenter: parent.verticalCenter }
                    Icon {
                        visible: Bluetooth.adapters.values.length > 0
                        text: root.btConnected ? "bluetooth_connected" : root.btOn ? "bluetooth" : "bluetooth_disabled"
                        color: root.btConnected ? Theme.red : Theme.text
                        size: 16; anchors.verticalCenter: parent.verticalCenter
                    }
                    Row {
                        visible: Sys.battery >= 0
                        spacing: 3
                        anchors.verticalCenter: parent.verticalCenter
                        Icon { text: Sys.charging ? "battery_charging_full" : "battery_full"; size: 16; color: Sys.battery < 0.2 && !Sys.charging ? Theme.red : Theme.text }
                        Txt { text: Math.round(Sys.battery * 100); font.pixelSize: 12 }
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    onWheel: w => Audio.step(w.angleDelta.y > 0 ? 0.02 : -0.02)
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    onClicked: m => { if (m.button === Qt.MiddleButton) Audio.toggleMute(); else Ui.toggleCc(win.modelData.name); }
                    cursorShape: Qt.PointingHandCursor
                }
            }

            // ---------- small building blocks ----------
            component WsDots: Row {
                spacing: 5
                Layout.alignment: Qt.AlignVCenter
                Repeater {
                    model: Settings.workspaceDots
                    Rectangle {
                        required property int index
                        readonly property int ws: index + 1
                        readonly property bool active: (win.hmon?.activeWorkspace?.id ?? 0) === ws
                        readonly property bool used: Hyprland.workspaces.values.some(w => w.id === ws && w.toplevels.values.length > 0)
                        anchors.verticalCenter: parent.verticalCenter
                        width: active ? 14 : 6; height: 6; radius: 3
                        color: active ? Theme.red : used ? Theme.text : "#3a3a3a"
                        Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
                        Behavior on color { ColorAnimation { duration: 200 } }
                        MouseArea {
                            anchors.fill: parent; anchors.margins: -4
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Hypr.workspace(parent.ws)
                        }
                    }
                }
            }
            component UnreadMark: Row {
                spacing: 6
                Layout.alignment: Qt.AlignVCenter
                // privacy: red ring while the microphone or camera is in use
                Rectangle {
                    visible: Events.micInUse || Events.camInUse
                    anchors.verticalCenter: parent.verticalCenter
                    width: 9; height: 9; radius: 4.5
                    color: "transparent"; border.width: 2; border.color: Theme.red
                }
                UnreadDot {}
            }
            component UnreadDot: Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                implicitWidth: Notifs.unread > 0 ? Math.max(16, cnt.implicitWidth + 10) : 7
                implicitHeight: Notifs.unread > 0 ? 16 : 7
                radius: implicitHeight / 2
                color: Notifs.unread > 0 ? Theme.red : "#3a3a3a"
                Behavior on implicitWidth { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
                Txt { id: cnt; anchors.centerIn: parent; visible: Notifs.unread > 0; text: Notifs.unread; color: "white"; font.pixelSize: 10; font.weight: Font.DemiBold }
            }
            component MiniEq: Row {
                spacing: 2
                Layout.alignment: Qt.AlignVCenter
                Repeater {
                    model: 6
                    Column {
                        id: mcol
                        required property int index
                        readonly property int lit: Math.round(Math.min(1, (Media.bars[index * 2] ?? 0) / 1000) * 4)
                        spacing: 2
                        Repeater {
                            model: 4
                            Rectangle {
                                required property int index
                                width: 3; height: 3; radius: 1.5
                                color: (3 - index) < mcol.lit ? ((3 - index) === 3 ? Theme.red : Theme.text) : "#2a2a2a"
                            }
                        }
                    }
                }
            }
            component Stat: Row {
                property string label
                property real value
                spacing: 8
                Txt { text: parent.label; muted: true; font.pixelSize: 10; font.letterSpacing: 1; anchors.verticalCenter: parent.verticalCenter }
                DotBar { value: parent.value; count: 10; dot: 4; redHead: true; anchors.verticalCenter: parent.verticalCenter }
            }
        }
    }
}
