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

// Control center: slides in from the right on the primary monitor.
// Session buttons, quick toggles, volume/brightness, notifications.
// Open: Super+N (quickshell:sidebarRightToggle), click on the status capsule, right click on the island.
Scope {
    id: root
    // opens on the monitor where it was called: the clicked island, or the focused monitor for Super+N
    readonly property var screen: Quickshell.screens.find(s => s.name === Ui.ccScreen)
        ?? Quickshell.screens.find(s => s.name === Settings.primaryScreen) ?? Quickshell.screens[0]
    function toggle() { Ui.toggleCc(Hyprland.focusedMonitor?.name ?? Settings.primaryScreen); }

    GlobalShortcut { name: "controlCenter"; description: "Control center"; onPressed: { root.toggle(); } }
    IpcHandler {
        target: "controlCenter"
        function toggle(): void { root.toggle(); }
        function open(): void { Ui.ccScreen = Hyprland.focusedMonitor?.name ?? Settings.primaryScreen; Ui.ccOpen = true; }
        function close(): void { Ui.ccOpen = false; }
        function openOn(name: string): void { Ui.ccScreen = name; Ui.ccOpen = true; }
    }
    Connections { target: Ui; function onLockedChanged() { Ui.ccOpen = false; } }

    PanelWindow {
        id: win
        screen: root.screen
        visible: Ui.ccOpen || slide.running
        color: "transparent"
        anchors { top: true; bottom: true; right: true }
        margins { top: Settings.islandReserve + 6; bottom: 12; right: 12 }
        implicitWidth: 420
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "dotmatrix:controlCenter"
        WlrLayershell.keyboardFocus: Ui.ccOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        HyprlandFocusGrab {
            windows: [win]
            active: Ui.ccOpen
            onCleared: Ui.ccOpen = false
        }

        Rectangle {
            id: card
            width: parent.width
            height: parent.height
            property real shift: Ui.ccOpen ? 0 : 440
            transform: Translate { x: card.shift }
            opacity: Ui.ccOpen ? 1 : 0
            Behavior on shift { NumberAnimation { id: slide; duration: 380; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: 220 } }
            color: Theme.panel
            radius: 22
            border.width: 1
            border.color: Theme.line
            focus: Ui.ccOpen
            Keys.onEscapePressed: Ui.ccOpen = false

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 14

                // ---------- header: uptime + session ----------
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Column {
                        Layout.fillWidth: true
                        Txt { text: Tr.t("работает"); muted: true; font.pixelSize: 10; font.letterSpacing: 1.5 }
                        Txt { text: Controls.uptime; font.pixelSize: 14 }
                    }
                    SessionBtn { icon: "lock"; tip: Tr.t("Заблокировать"); onActivated: { Ui.ccOpen = false; Ui.locked = true; } }
                    SessionBtn { icon: "bedtime"; tip: Tr.t("Сон"); onActivated: { Ui.ccOpen = false; Quickshell.execDetached(["systemctl", "suspend"]); } }
                    SessionBtn { icon: "logout"; tip: Tr.t("Выйти"); confirm: true; onActivated: Hypr.exit() }
                    SessionBtn { icon: "restart_alt"; tip: Tr.t("Перезагрузить"); confirm: true; onActivated: Quickshell.execDetached(["systemctl", "reboot"]) }
                    SessionBtn { icon: "power_settings_new"; tip: Tr.t("Выключить"); confirm: true; onActivated: Quickshell.execDetached(["systemctl", "poweroff"]) }
                }
                Txt {
                    Layout.fillWidth: true
                    visible: hintTimer.running
                    text: root.hint
                    color: Theme.red; font.pixelSize: 11
                    horizontalAlignment: Text.AlignRight
                }

                // ---------- toggles ----------
                GridLayout {
                    Layout.fillWidth: true
                    columns: 3
                    rowSpacing: 8; columnSpacing: 8
                    Toggle {
                        icon: Controls.wifiOn ? Net.icon : "wifi_off"; label: "Wi-Fi"
                        sub: Controls.wifiOn ? (Net.name || Tr.t("нет сети")) : Tr.t("выкл")
                        on: Controls.wifiOn; onClicked: Controls.setWifi(!Controls.wifiOn)
                    }
                    Toggle {
                        icon: Controls.btDevice ? "bluetooth_connected" : Controls.btOn ? "bluetooth" : "bluetooth_disabled"; label: "Bluetooth"
                        sub: Controls.btDevice ? Controls.btDevice.name : Controls.btOn ? Tr.t("вкл") : Tr.t("выкл")
                        on: Controls.btOn; onClicked: Controls.setBt(!Controls.btOn)
                    }
                    Toggle {
                        icon: Audio.muted ? "volume_off" : "volume_up"; label: Tr.t("Звук")
                        sub: Audio.muted ? Tr.t("выкл") : Math.round(Audio.volume * 100) + "%"
                        on: !Audio.muted; onClicked: Audio.toggleMute()
                    }
                    Toggle {
                        icon: Controls.micMuted ? "mic_off" : "mic"; label: Tr.t("Микрофон")
                        sub: Controls.micMuted ? Tr.t("выкл") : Tr.t("вкл")
                        on: !Controls.micMuted; onClicked: Controls.toggleMic()
                    }
                    Toggle {
                        icon: "nightlight"; label: Tr.t("Ночной свет")
                        sub: Controls.nightOn ? Tr.t("тёплый") : Tr.t("выкл")
                        on: Controls.nightOn; onClicked: Controls.setNight(!Controls.nightOn)
                    }
                    Toggle {
                        icon: Ui.dnd ? "do_not_disturb_on" : "do_not_disturb_off"; label: Tr.t("Не беспокоить")
                        sub: Ui.dnd ? Tr.t("вкл") : Tr.t("выкл")
                        on: Ui.dnd; onClicked: Ui.dnd = !Ui.dnd
                    }
                    Toggle {
                        icon: "sports_esports"; label: Tr.t("Игровой")
                        sub: Ui.game ? Tr.t("всё лишнее выкл") : Tr.t("выкл")
                        on: Ui.game; onClicked: Ui.game = !Ui.game
                    }
                    Toggle {
                        icon: "screenshot_region"; label: Tr.t("Скриншот")
                        sub: Tr.t("выделить область")
                        on: false; onClicked: { Ui.ccOpen = false; Events.takeShot(true); }
                    }
                    Toggle {
                        icon: "blur_on"; label: Tr.t("Обои")
                        sub: [Tr.t("поле точек"), Tr.t("кольца"), Tr.t("рельеф")][Math.max(0, Math.min(2, root.scene))]
                        on: false; onClicked: Ui.openBar("wall", root.screen.name)
                    }
                }

                // ---------- sliders ----------
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    RowLayout {
                        spacing: 12
                        Icon { text: "volume_up"; size: 18; Layout.preferredWidth: 22 }
                        DotSlider { Layout.fillWidth: true; value: Audio.muted ? 0 : Audio.volume; count: 30; onMoved: v => Audio.setVolume(v) }
                        Txt { text: Math.round(Audio.volume * 100); font.pixelSize: 12; Layout.preferredWidth: 26; horizontalAlignment: Text.AlignRight }
                    }
                    RowLayout {
                        visible: Controls.brightness >= 0
                        spacing: 12
                        Icon { text: "light_mode"; size: 18; Layout.preferredWidth: 22 }
                        DotSlider { Layout.fillWidth: true; value: Controls.brightness; count: 30; onMoved: v => Controls.setBrightness(v) }
                        Txt { text: Math.round(Controls.brightness * 100); font.pixelSize: 12; Layout.preferredWidth: 26; horizontalAlignment: Text.AlignRight }
                    }
                }

                // ---------- timer ----------
                Rectangle { Layout.fillWidth: true; height: 1; color: Theme.line }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    visible: !Timers.active
                    Txt { text: Tr.t("ТАЙМЕР"); muted: true; font.pixelSize: 10; font.letterSpacing: 1.5; Layout.rightMargin: 4 }
                    Chip { text: Tr.t("5 мин"); onClicked: Timers.start(5) }
                    Chip { text: "15"; onClicked: Timers.start(15) }
                    Chip { text: Tr.t("помодоро"); onClicked: Timers.pomodoro() }
                    Chip { text: Tr.t("секундомер"); onClicked: Timers.stopwatch() }
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12
                    visible: Timers.active
                    Txt { text: Timers.text; font.family: Theme.dotFont; font.pixelSize: 30; font.weight: Font.Black; color: Timers.paused ? Theme.dim : Theme.text }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        Txt { text: Timers.kind === "stopwatch" ? Tr.t("секундомер") : Timers.kind === "pomodoro" ? (Timers.breakTime ? Tr.t("помодоро, перерыв") : Tr.t("помодоро, работа")) : Tr.t("таймер"); muted: true; font.pixelSize: 11 }
                        DotBar { value: Timers.progress; count: 22; dot: 4; redHead: true }
                    }
                    Chip { text: Timers.paused ? "▶" : "❚❚"; onClicked: Timers.togglePause() }
                    Chip { text: Tr.t("стоп"); onClicked: Timers.stop() }
                }

                Rectangle { Layout.fillWidth: true; height: 1; color: Theme.line }

                // ---------- notifications ----------
                RowLayout {
                    Layout.fillWidth: true
                    Txt { text: Tr.t("УВЕДОМЛЕНИЯ"); muted: true; font.pixelSize: 10; font.letterSpacing: 1.5 }
                    Txt { text: Notifs.list.length > 0 ? Notifs.list.length : ""; color: Theme.red; font.pixelSize: 11 }
                    Item { Layout.fillWidth: true }
                    Txt {
                        visible: Notifs.list.length > 0
                        text: Tr.t("очистить"); muted: !clearMouse.containsMouse; font.pixelSize: 11
                        MouseArea { id: clearMouse; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Notifs.clearAll() }
                    }
                }
                ListView {
                    id: list
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 8
                    model: Notifs.list.slice().reverse()
                    boundsBehavior: Flickable.StopAtBounds
                    add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 200 } }
                    delegate: Rectangle {
                        id: nc
                        required property var modelData
                        width: list.width
                        height: col.implicitHeight + 20
                        radius: 14
                        color: ncMouse.containsMouse ? Theme.panelHi : "#161616"
                        border.width: 1
                        border.color: modelData.urgency === 2 ? Theme.red : Theme.line
                        MouseArea {
                            id: ncMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const a = nc.modelData.actions.find(a => a.identifier === "default") ?? nc.modelData.actions[0];
                                if (a) a.invoke(); else nc.modelData.dismiss();
                                Ui.ccOpen = false;
                            }
                        }
                        ColumnLayout {
                            id: col
                            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10; leftMargin: 14; rightMargin: 34 }
                            spacing: 2
                            RowLayout {
                                spacing: 6
                                Rectangle { width: 5; height: 5; radius: 2.5; color: Theme.red }
                                Txt { text: (nc.modelData.appName || "").toUpperCase(); muted: true; font.pixelSize: 9; font.letterSpacing: 1.2 }
                            }
                            Txt { Layout.fillWidth: true; text: nc.modelData.summary; font.pixelSize: 13; font.weight: Font.DemiBold; elide: Text.ElideRight }
                            Txt { Layout.fillWidth: true; visible: text !== ""; text: (nc.modelData.body || "").replace(/<[^>]*>/g, ""); muted: true; font.pixelSize: 12; wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight }
                        }
                        Icon {
                            anchors { right: parent.right; top: parent.top; margins: 8 }
                            text: "close"; size: 16
                            color: xMouse.containsMouse ? Theme.red : Theme.dim
                            MouseArea { id: xMouse; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: nc.modelData.dismiss() }
                        }
                    }
                    Txt {
                        anchors.centerIn: parent
                        visible: list.count === 0
                        text: Tr.t("Нет уведомлений"); muted: true; font.pixelSize: 13
                    }
                }
            }
        }
    }

    // ---------- pieces ----------
    property string hint: ""
    Timer { id: hintTimer; interval: 3000 }

    readonly property int scene: parseInt(sceneFile.text()) || 0
    FileView { id: sceneFile; path: Settings.sceneFile; watchChanges: true; printErrors: false; onFileChanged: reload() }

    component Chip: Rectangle {
        id: ch
        property string text
        signal clicked
        implicitWidth: chT.implicitWidth + 20; implicitHeight: 28; radius: 14
        color: chM.containsMouse ? Theme.text : "transparent"
        border.width: 1; border.color: chM.containsMouse ? Theme.text : Theme.line
        Behavior on color { ColorAnimation { duration: 140 } }
        Txt { id: chT; anchors.centerIn: parent; text: ch.text; font.pixelSize: 11; color: chM.containsMouse ? "#111" : Theme.text }
        MouseArea { id: chM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ch.clicked() }
    }

    component SessionBtn: Rectangle {
        id: sb
        property string icon
        property string tip
        property bool confirm: false
        property bool armed: false
        signal activated
        implicitWidth: 38; implicitHeight: 38; radius: 19
        color: armed ? Theme.red : sbMouse.containsMouse ? Theme.panelHi : "transparent"
        border.width: 1
        border.color: armed ? Theme.red : sbMouse.containsMouse ? Theme.dim : Theme.line
        Behavior on color { ColorAnimation { duration: 150 } }
        Icon { anchors.centerIn: parent; text: sb.icon; size: 19; color: sb.armed ? "white" : Theme.text }
        Timer { id: disarm; interval: 3000; onTriggered: sb.armed = false }
        MouseArea {
            id: sbMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (sb.confirm && !sb.armed) {
                    sb.armed = true; disarm.restart();
                    root.hint = sb.tip + Tr.t(": нажми ещё раз"); hintTimer.restart();
                    return;
                }
                sb.armed = false;
                sb.activated();
            }
            onContainsMouseChanged: if (containsMouse && !sb.armed) { root.hint = sb.tip; hintTimer.restart(); }
        }
    }

    component Toggle: Rectangle {
        id: tg
        property string icon
        property string label
        property string sub
        property bool on
        signal clicked
        Layout.fillWidth: true
        implicitHeight: 64
        radius: 16
        color: on ? Theme.text : (tgMouse.containsMouse ? Theme.panelHi : "#181818")
        border.width: 1
        border.color: on ? Theme.text : Theme.line
        Behavior on color { ColorAnimation { duration: 180 } }
        Column {
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 12; rightMargin: 8 }
            spacing: 2
            Icon { text: tg.icon; size: 19; color: tg.on ? "#111" : Theme.text; filled: tg.on }
            Txt { width: parent.width; text: tg.label; font.pixelSize: 12; font.weight: Font.DemiBold; color: tg.on ? "#111" : Theme.text; elide: Text.ElideRight }
            Txt { width: parent.width; text: tg.sub; font.pixelSize: 10; color: tg.on ? "#555" : Theme.dim; elide: Text.ElideRight }
        }
        Rectangle {   // red dot = active
            anchors { right: parent.right; top: parent.top; margins: 10 }
            width: 6; height: 6; radius: 3
            color: Theme.red
            visible: tg.on
        }
        MouseArea { id: tgMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: tg.clicked() }
    }
}
