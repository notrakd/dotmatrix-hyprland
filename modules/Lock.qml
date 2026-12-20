pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Pam
import qs

// Session lock (ext-session-lock) with PAM. Triggered by the "quickshell:lock" global shortcut
// (hypridle already calls it) or `qs -c dotmatrix ipc call lock lock`.
Scope {
    id: root
    property string typed: ""
    property bool busy: false
    property bool failed: false

    function lock() { Ui.locked = true; }
    function tryUnlock() {
        if (busy || typed.length === 0) return;
        busy = true;
        pam.start();
    }
    Timer { id: clearTimer; interval: 10000; onTriggered: root.typed = "" }

    PamContext {
        id: pam
        onPamMessage: { if (this.responseRequired) this.respond(root.typed); }
        onCompleted: result => {
            root.busy = false;
            if (result === PamResult.Success) {
                root.typed = "";
                root.failed = false;
                Ui.locked = false;
            } else {
                root.typed = "";
                root.failed = false;
                root.failed = true;
            }
        }
    }

    // debug: show the lock view for a few seconds without locking
    property bool previewing: false
    Timer { id: previewTimer; interval: 4000; onTriggered: root.previewing = false }
    LazyLoader {
        active: root.previewing
        PanelWindow {
            screen: Quickshell.screens.find(s => s.name === Settings.primaryScreen) ?? Quickshell.screens[0]
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "dotmatrix:lockPreview"
            LockView { anchors.fill: parent; typed: "•••••" }
        }
    }

    WlSessionLock {
        id: sessionLock
        locked: Ui.locked
        WlSessionLockSurface {
            id: surf
            color: Theme.bg
            LockView {
                anchors.fill: parent
                typed: root.typed
                busy: root.busy
                failed: root.failed
                onSubmit: root.tryUnlock()
                onKeyText: t => { if (!root.busy) { root.typed += t; root.failed = false; clearTimer.restart(); } }
                onBackspace: root.typed = root.typed.slice(0, -1)
                onClear: root.typed = ""
                Component.onCompleted: forceActiveFocus()
            }
        }
    }

    GlobalShortcut { name: "lock"; description: "Lock the screen"; onPressed: root.lock() }
    GlobalShortcut { name: "lockFocus"; description: "Refocus the lock screen"; onPressed: {} }
    IpcHandler {
        target: "lock"
        function lock(): void { root.lock(); }
        function isLocked(): bool { return Ui.locked; }
        function preview(): void { root.previewing = true; previewTimer.restart(); }
    }
}
