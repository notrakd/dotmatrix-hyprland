pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.components

// Super+/ : every keybind that has a description, read live from `hyprctl binds -j`.
// Type to filter, Esc to close.
Scope {
    id: root
    readonly property bool open: Ui.cheatsheetScreen !== ""
    property var binds: []
    property string filter: ""
    onOpenChanged: { filter = ""; if (open) load.running = true; }
    Connections { target: Ui; function onLockedChanged() { Ui.cheatsheetScreen = ""; } }

    // Descriptions look like "Section: what it does". In Russian mode the known ones are translated.
    readonly property var secRu: ({ Shell: "Оболочка", Utilities: "Утилиты", Window: "Окна", Workspace: "Столы", Media: "Медиа",
        Screen: "Экран", Session: "Сеанс", Apps: "Приложения", Scratchpad: "Скретчпады", Other: "Другое" })
    readonly property var secAlias: ({ Windows: "Window", Workspaces: "Workspace", App: "Apps", Utility: "Utilities", Magnifier: "Screen", Overview: "Workspace" })
    readonly property var textRu: ({
        "Launcher (tap Super)": "Командная строка (коротко нажать Super)",
        "Clipboard history": "Буфер обмена (история)",
        "Emoji": "Эмодзи",
        "Workspace map": "Карта столов",
        "Control center": "Центр управления",
        "Big player": "Большой плеер",
        "Game mode": "Игровой режим",
        "Hide or show the island": "Спрятать или показать остров",
        "Pin the dock": "Закрепить или убрать док",
        "Keybind cheatsheet": "Эта шпаргалка",
        "Power menu": "Меню питания",
        "Wallpaper picker": "Живые обои: выбрать сцену",
        "Next wallpaper scene": "Живые обои: следующая сцена",
        "Night light": "Ночной свет",
        "Restart the shell": "Перезапустить оболочку",
        "Lock": "Заблокировать",
        "Region screenshot": "Скриншот области (файл и буфер)",
        "Copy text from a region (OCR)": "Распознать текст области в буфер",
        "Translate text on screen": "Перевести текст с экрана",
        "Search a region with Google Lens": "Найти область экрана в Google Lens",
        "Record a region (again to stop)": "Запись области (ещё раз, чтобы остановить)",
        "Record the screen with sound": "Запись экрана со звуком",
        "Screenshot to clipboard": "Скриншот экрана в буфер",
        "Color picker": "Пипетка: цвет в буфер"
    })
    readonly property var order: ["Shell", "Utilities", "Window", "Workspace", "Media", "Screen", "Session", "Apps", "Scratchpad", "Other"]
    function secName(k) { return Tr.ru ? (secRu[k] ?? k) : k; }
    function split(d) {
        const i = d.indexOf(": ");
        let sec = i > 0 ? d.slice(0, i) : "Other";
        sec = secAlias[sec] ?? sec;
        if (!order.includes(sec)) sec = "Other";
        const text = i > 0 ? d.slice(i + 2) : d;
        return [sec, Tr.ru ? (textRu[text] ?? text) : text];
    }

    function keyName(k) {
        const m = { SUPER_L: "", SUPER_R: "", Slash: "/", slash: "/", Period: ".", period: ".", grave: "`", Return: "Enter", Escape: "Esc", Delete: "Del",
            Minus: "−", Equal: "=", Page_Up: "PgUp", Page_Down: "PgDn", Left: "←", Right: "→", Up: "↑", Down: "↓",
            "mouse:272": Tr.t("ЛКМ"), "mouse:273": Tr.t("ПКМ"), "mouse:274": Tr.t("СКМ"), "mouse:275": Tr.t("мышь назад"), "mouse:276": Tr.t("мышь вперёд"), Print: "PrtSc", space: "Space", Space: "Space" };
        return k in m ? m[k] : k.length === 1 ? k.toUpperCase() : k;
    }
    function combo(b) {
        const mods = [];
        if (b.modmask & 64) mods.push("Super");
        if (b.modmask & 4) mods.push("Ctrl");
        if (b.modmask & 8) mods.push("Alt");
        if (b.modmask & 1) mods.push("Shift");
        const k = keyName(b.key);
        if (k) mods.push(k);
        return mods;
    }
    Process {
        id: load
        command: ["hyprctl", "binds", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                let list;
                try { list = JSON.parse(text).filter(b => b.description); } catch (e) { return; }
                const out = [], seen = new Set();
                let wsDone = false, sendDone = false;
                for (const b of list) {
                    const d = b.description;
                    if (/^Workspace: Focus \d+$/.test(d)) { if (!wsDone) out.push({ sec: "Workspace", text: Tr.t("Перейти на стол 1-10"), keys: ["Super", "1-0"] }); wsDone = true; continue; }
                    if (/^Window: (Send|Move) to workspace \d+$/.test(d)) { if (!sendDone) out.push({ sec: "Window", text: Tr.t("Отправить окно на стол 1-10"), keys: combo(b).slice(0, -1).concat(["1-0"]) }); sendDone = true; continue; }
                    const t = root.split(d);
                    const sig = t[1] + combo(b).join("+");
                    if (seen.has(sig)) continue; seen.add(sig);
                    out.push({ sec: t[0], text: t[1], keys: combo(b) });
                }
                // things that are not Hyprland binds
                out.push({ sec: "Shell", text: Tr.t("Раскрыть остров"), keys: [Tr.t("навести на 0.2 с")] });
                out.push({ sec: "Shell", text: Tr.t("Центр управления"), keys: [Tr.t("ПКМ по острову")] });
                out.push({ sec: "Shell", text: Tr.t("Док"), keys: [Tr.t("мышь к нижнему краю")] });
                root.binds = out;
            }
        }
    }
    readonly property var sections: {
        const f = filter.toLowerCase();
        const res = [];
        for (const s of order) {
            const items = binds.filter(b => b.sec === s && (f === "" || b.text.toLowerCase().includes(f) || b.keys.join(" ").toLowerCase().includes(f)));
            if (items.length) res.push({ name: root.secName(s), items: items });
        }
        return res;
    }

    PanelWindow {
        id: win
        screen: Quickshell.screens.find(s => s.name === Ui.cheatsheetScreen) ?? Quickshell.screens[0]
        visible: root.open || fade.running
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "dotmatrix:cheatsheet"
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0.03, 0.03, 0.03, 0.96)
            opacity: root.open ? 1 : 0
            Behavior on opacity { NumberAnimation { id: fade; duration: 200 } }
            focus: root.open
            Keys.onPressed: e => {
                if (e.key === Qt.Key_Escape) { if (root.filter) root.filter = ""; else Ui.cheatsheetScreen = ""; }
                else if (e.key === Qt.Key_Backspace) root.filter = root.filter.slice(0, -1);
                else if (e.key === Qt.Key_Slash && e.modifiers & Qt.MetaModifier) Ui.cheatsheetScreen = "";
                else if (e.text.length && e.text.charCodeAt(0) >= 32) root.filter += e.text;
            }
            MouseArea { anchors.fill: parent; onClicked: Ui.cheatsheetScreen = "" }

            RowLayout {
                id: head
                anchors { top: parent.top; left: parent.left; right: parent.right; topMargin: 70; leftMargin: 70; rightMargin: 70 }
                Txt { text: Tr.t("ГОРЯЧИЕ КЛАВИШИ"); font.pixelSize: 13; font.letterSpacing: 4 }
                Rectangle { width: 6; height: 6; radius: 3; color: Theme.red; Layout.leftMargin: 6 }
                Item { Layout.fillWidth: true }
                Txt { text: root.filter ? Tr.t("поиск: ") + root.filter : Tr.t("печатай для поиска, Esc закрыть"); color: root.filter ? Theme.red : "#555"; font.pixelSize: 13 }
            }

            Flickable {
                anchors { top: head.bottom; left: parent.left; right: parent.right; bottom: parent.bottom; topMargin: 30; leftMargin: 70; rightMargin: 40; bottomMargin: 30 }
                contentHeight: flow.implicitHeight
                clip: true
                Flow {
                    id: flow
                    width: parent.width
                    spacing: 30
                    Repeater {
                        model: root.sections
                        Column {
                            id: sec
                            required property var modelData
                            width: (flow.width - 30 * 2) / 3 - 1
                            spacing: 7
                            Row {
                                spacing: 8
                                Txt { text: sec.modelData.name.toUpperCase(); color: Theme.red; font.pixelSize: 11; font.letterSpacing: 2.5 }
                                Txt { text: sec.modelData.items.length; color: "#444"; font.pixelSize: 11 }
                            }
                            Repeater {
                                model: sec.modelData.items
                                RowLayout {
                                    id: r
                                    required property var modelData
                                    width: sec.width
                                    spacing: 10
                                    Txt { Layout.fillWidth: true; text: r.modelData.text; font.pixelSize: 13; elide: Text.ElideRight; color: "#cfcfcf" }
                                    Row {
                                        spacing: 4
                                        Repeater {
                                            model: r.modelData.keys
                                            Rectangle {
                                                required property string modelData
                                                implicitWidth: kt.implicitWidth + 14; height: 22; radius: 6
                                                color: "transparent"; border.width: 1; border.color: modelData === "Super" ? Theme.red : "#3a3a3a"
                                                Txt { id: kt; anchors.centerIn: parent; text: parent.modelData; font.pixelSize: 11; color: Theme.text }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
