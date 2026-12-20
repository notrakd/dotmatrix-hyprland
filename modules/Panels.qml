pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs
import qs.components
import qs.services

// Desktop side panels on the primary monitor, under all windows.
// Left: analog clock, dot calendar, network, memory, CPU. Right: player, dot EQ, weather, dot clock.
Scope {
    id: root
    readonly property var screen: Quickshell.screens.find(s => s.name === Settings.primaryScreen) ?? Quickshell.screens[0]
    readonly property bool shown: Settings.showPanels && !Ui.locked && !Ui.game && !Ui.fullscreenOn(screen?.name ?? "")
    Binding { target: Time; property: "secondsWanted"; value: root.shown }
    Binding { target: Ui; property: "panelsShown"; value: root.shown }

    component Card: Rectangle {
        color: Theme.panel
        radius: 18
        border.width: 1
        border.color: Theme.line
    }
    component Title: Txt {
        font.pixelSize: 15
        Layout.alignment: Qt.AlignHCenter
    }
    component LegendRow: RowLayout {
        property string label
        property string value
        property color mark: Theme.red
        Layout.fillWidth: true
        spacing: 6
        Rectangle { width: 6; height: 6; radius: 3; color: parent.mark }
        Txt { text: parent.label; muted: true; font.pixelSize: 12; Layout.fillWidth: true }
        Txt { text: parent.value; font.pixelSize: 12 }
    }
    component RoundBtn: Rectangle {
        id: rb
        property string icon
        signal clicked
        implicitWidth: 40; implicitHeight: 40; radius: 20
        color: rbMouse.containsMouse ? Theme.panelHi : "transparent"
        border.width: 1.5
        border.color: rbMouse.containsMouse ? Theme.red : Theme.text
        Behavior on border.color { ColorAnimation { duration: 150 } }
        Icon { anchors.centerIn: parent; text: rb.icon; size: 21 }
        MouseArea { id: rbMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: rb.clicked() }
    }

    // ================= LEFT =================
    PanelWindow {
        screen: root.screen
        visible: root.shown
        color: "transparent"
        implicitWidth: 260
        anchors { top: true; bottom: true; left: true }
        margins { top: Settings.panelTopGap; bottom: Settings.panelBottomGap; left: Settings.panelSideGap }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.namespace: "dotmatrix:panelLeft"

        Card {
            anchors.fill: parent
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 10

                Canvas {
                    id: analog
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: 150; implicitHeight: 150
                    property var d: Time.preciseDate
                    onDChanged: requestPaint()
                    onPaint: {
                        const ctx = getContext("2d");
                        const r = width / 2;
                        ctx.reset();
                        ctx.translate(r, r);
                        ctx.fillStyle = String(Theme.off);
                        for (let i = 0; i < 60; i++) {   // dotted dial
                            const a = i * Math.PI / 30, big = i % 5 === 0;
                            ctx.fillStyle = String(big ? Theme.dim : Theme.off);
                            ctx.beginPath(); ctx.arc(Math.sin(a) * (r - 6), -Math.cos(a) * (r - 6), big ? 2.2 : 1.2, 0, Math.PI * 2); ctx.fill();
                        }
                        const h = d.getHours() % 12, m = d.getMinutes(), s = d.getSeconds();
                        const hand = (ang, len, w, col) => {
                            ctx.strokeStyle = col; ctx.lineWidth = w; ctx.lineCap = "round";
                            ctx.beginPath(); ctx.moveTo(0, 0); ctx.lineTo(Math.sin(ang) * len, -Math.cos(ang) * len); ctx.stroke();
                        };
                        hand((h + m / 60) * Math.PI / 6, r * 0.45, 4, String(Theme.text));
                        hand((m + s / 60) * Math.PI / 30, r * 0.68, 2.5, String(Theme.text));
                        hand(s * Math.PI / 30, r * 0.78, 1.5, String(Theme.red));
                        ctx.fillStyle = String(Theme.red);
                        ctx.beginPath(); ctx.arc(0, 0, 3.5, 0, Math.PI * 2); ctx.fill();
                    }
                }

                Title { text: Tr.locale.standaloneMonthName(Time.date.getMonth()) + " " + Time.date.getFullYear() }
                Grid {
                    id: cal
                    Layout.alignment: Qt.AlignHCenter
                    columns: 7; columnSpacing: 14; rowSpacing: 9
                    readonly property var d: Time.date
                    readonly property int today: d.getDate()
                    readonly property int daysIn: new Date(d.getFullYear(), d.getMonth() + 1, 0).getDate()
                    readonly property int lead: (new Date(d.getFullYear(), d.getMonth(), 1).getDay() + 6) % 7
                    Repeater {
                        model: 7
                        Txt {
                            required property int index
                            text: Tr.weekLetters[index]
                            color: index >= 5 ? Theme.red : Theme.dim
                            font.pixelSize: 10; width: 8
                            horizontalAlignment: Text.AlignHCenter
                        }
                    }
                    Repeater {
                        model: cal.lead + cal.daysIn
                        Item {
                            required property int index
                            readonly property int day: index - cal.lead + 1
                            width: 8; height: 8
                            Rectangle {
                                visible: parent.day >= 1
                                anchors.centerIn: parent
                                width: parent.day === cal.today ? 9 : 6
                                height: width; radius: width / 2
                                color: parent.day === cal.today ? Theme.red : parent.day < cal.today ? "#3a3a3a" : Theme.text
                            }
                        }
                    }
                }

                Item { implicitHeight: 4 }
                Title { text: Tr.t("Сеть") }
                DotGraph {
                    Layout.alignment: Qt.AlignHCenter
                    values: Sys.rxHistory.map(v => v / Sys.rxPeak)
                    columns: 36; rows: 8; dot: 3.6
                }
                LegendRow { label: Tr.t("Загрузка"); value: Sys.fmtRate(Sys.rx) }
                LegendRow { label: Tr.t("Отдача"); value: Sys.fmtRate(Sys.tx); mark: Theme.text }

                Item { Layout.fillHeight: true }
                Title { text: Tr.t("Память") }
                DotRing {
                    Layout.alignment: Qt.AlignHCenter
                    value: Sys.mem
                    label: (Sys.mem * 100).toFixed(0) + "%"
                }
                LegendRow { label: Tr.t("Занято"); value: Sys.memUsedGb.toFixed(1) + " / " + Sys.memTotalGb.toFixed(0) + " GB" }

                Item { Layout.fillHeight: true }
                Title { text: Tr.t("Процессор") }
                DotRing {
                    Layout.alignment: Qt.AlignHCenter
                    value: Sys.cpu
                    label: (Sys.cpu * 100).toFixed(0) + "%"
                }
                LegendRow { label: Tr.t("Своп"); value: (Sys.swap * 100).toFixed(0) + "%"; mark: Theme.text }
            }
        }
    }

    // ================= RIGHT =================
    PanelWindow {
        screen: root.screen
        visible: root.shown
        color: "transparent"
        implicitWidth: 240
        anchors { top: true; bottom: true; right: true }
        margins { top: Settings.panelTopGap; bottom: Settings.panelBottomGap; right: Settings.panelSideGap }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.namespace: "dotmatrix:panelRight"

        Card {
            anchors.fill: parent
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 8

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: 170; implicitHeight: 170
                    radius: 10
                    color: "#1a1a1a"
                    clip: true
                    Image {
                        anchors.fill: parent
                        source: Media.art
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        sourceSize: Qt.size(340, 340)
                    }
                    Icon { anchors.centerIn: parent; visible: Media.art === ""; text: "music_note"; size: 48; color: Theme.dim }
                }
                Txt {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    text: Media.title || Tr.t("Ничего не играет")
                    font.pixelSize: 14
                }
                Txt {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    text: Media.artist
                    muted: true; font.pixelSize: 12
                }
                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 18
                    Repeater {
                        model: [
                            { icon: "skip_previous", act: () => Media.prev() },
                            { icon: Media.playing ? "pause" : "play_arrow", act: () => Media.toggle() },
                            { icon: "skip_next", act: () => Media.next() }
                        ]
                        Icon {
                            required property var modelData
                            text: modelData.icon; size: 28; filled: true
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: parent.modelData.act() }
                        }
                    }
                }

                Item { Layout.fillHeight: true }

                Row {   // dot equalizer
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 3
                    Repeater {
                        model: 16
                        Column {
                            id: eqCol
                            required property int index
                            readonly property int lit: Math.round(Math.min(1, (Media.bars[index] ?? 0) / 1000) * 8)
                            spacing: 3
                            Repeater {
                                model: 8
                                Rectangle {
                                    required property int index
                                    width: 4; height: 4; radius: 2
                                    readonly property bool on: (7 - index) < eqCol.lit
                                    color: on ? ((7 - index) >= 6 ? Theme.red : Theme.text) : "#262626"
                                }
                            }
                        }
                    }
                }

                Item { Layout.fillHeight: true }

                Icon {
                    Layout.alignment: Qt.AlignHCenter
                    text: Weather.icon; size: 88; filled: true
                }
                Txt {
                    Layout.alignment: Qt.AlignHCenter
                    text: (Weather.temp || "--") + (Weather.city ? "  ·  " + Weather.city : "")
                    muted: true; font.pixelSize: 13
                }

                Item { Layout.fillHeight: true }

                DotClock { Layout.alignment: Qt.AlignHCenter; dot: 7; gap: 2.5; color: Theme.text }
                DotClock {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 8
                    text: Qt.formatDate(Time.date, "dd/MM")
                    dot: 3.5; gap: 1.5; scatter: 25
                    color: Theme.red
                }

                Item { Layout.fillHeight: true }

                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 12
                    RoundBtn { icon: "lock"; onClicked: Ui.locked = true }
                    RoundBtn { icon: "bedtime"; onClicked: Quickshell.execDetached(["systemctl", "suspend"]) }
                }
            }
        }
    }
}
