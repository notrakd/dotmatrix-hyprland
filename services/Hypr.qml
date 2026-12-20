pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Hyprland dispatchers for both config styles: Lua (hyprland.lua, 0.55+) and the classic hyprland.conf.
Singleton {
    id: root
    property bool lua: false
    Process {
        running: true
        command: ["sh", "-c", "test -f \"${XDG_CONFIG_HOME:-$HOME/.config}/hypr/hyprland.lua\""]
        onExited: code => root.lua = code === 0
    }
    function run(luaCmd, classicCmd) { Hyprland.dispatch(lua ? luaCmd : classicCmd); }
    function workspace(n) { run(`hl.dsp.focus({ workspace = "${n}" })`, `workspace ${n}`); }
    function focusWindow(addr) { run(`hl.dsp.focus({ window = "address:${addr}" })`, `focuswindow address:${addr}`); }
    function moveWindow(addr, ws) { run(`hl.dsp.window.move({ workspace = ${ws}, follow = false, window = "address:${addr}" })`, `movetoworkspacesilent ${ws},address:${addr}`); }
    function exit() { run("hl.dsp.exit()", "exit"); }
}
