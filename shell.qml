//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic

// Dotmatrix: a Quickshell desktop shell for Hyprland.
// Wallpaper, island, side panels, glyph strip, dot wave, lock, control center, player,
// command bar (apps/clipboard/emoji/wallpaper), workspace map, polkit, power menu, dock.
import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.modules
import qs.services

ShellRoot {
    Wallpaper {}
    Panels {}
    Island {}
    Glyph {}
    DotWave {}
    Lock {}
    ControlCenter {}
    Player {}
    CommandBar {}
    Overview {}
    Polkit {}
    Session {}
    Dock {}
    Shortcuts {}
    Cheatsheet {}

    IpcHandler {
        target: "dotmatrix"
        function ping(): string { return "ok"; }
        function game(): void { Ui.game = !Ui.game; }
        function dnd(): void { Ui.dnd = !Ui.dnd; }
        function player(screen: string): void { Ui.playerScreen = screen; }
        function timer(minutes: int): void { Timers.start(minutes); }
        function stopTimer(): void { Timers.stop(); }
    }
}
