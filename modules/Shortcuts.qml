pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs
import qs.services

// Global shortcuts. Hyprland calls them as "quickshell:<name>" (see hypr/ in the repo).
Scope {
    id: root
    function focused() { return Hyprland.focusedMonitor?.name ?? Settings.primaryScreen; }
    function sh(cmd) { Quickshell.execDetached(["bash", "-c", cmd]); }
    readonly property string scripts: Quickshell.shellDir + "/scripts"

    component Key: GlobalShortcut {}

    // Super+A / B / O - show the dock (the old left sidebar keys)
    Key { name: "dock"; onPressed: Ui.dockPinned = !Ui.dockPinned }
    // Super+M - big player
    Key { name: "player"; onPressed: Ui.playerScreen = Ui.playerScreen !== "" ? "" : root.focused() }
    // Super+G - game mode
    Key { name: "gameMode"; onPressed: Ui.game = !Ui.game }
    // Super+J - hide / show the island
    Key { name: "island"; onPressed: Ui.islandHidden = !Ui.islandHidden }
    // Ctrl+Super+T - wallpaper scenes, Ctrl+Super+Alt+T - next scene
    Key { name: "wallpaper"; onPressed: Ui.toggleBar("wall", root.focused()) }
    Key { name: "wallpaperNext"; onPressed: root.sh(`n=$(( ($(cat '${Settings.sceneFile}' 2>/dev/null || echo 1) + 1) % 3 )); echo $n > '${Settings.sceneFile}'`) }
    // Ctrl+Super+Shift+D - the theme is always dark: toggles the night light instead
    Key { name: "nightLight"; onPressed: Controls.setNight(!Controls.nightOn) }
    // Super+Shift+S - region screenshot (saved + copied, shown in the island)
    Key { name: "screenshot"; onPressed: Events.takeShot(true) }
    // Super+Shift+X - text from a screen region to the clipboard
    Key {
        name: "ocr"
        onPressed: root.sh(`pidof slurp || { g=$(slurp) && grim -g "$g" /tmp/dotmatrix_ocr.png && tesseract /tmp/dotmatrix_ocr.png stdout -l $(tesseract --list-langs | awk 'NR>1 && $1!="osd"{print $1}' | paste -sd+) 2>/dev/null | wl-copy; rm -f /tmp/dotmatrix_ocr.png; }`)
    }
    // Super+Shift+A - search a screen region with Google Lens (uploads the image to uguu.se)
    Key { name: "lens"; onPressed: root.sh(`pidof slurp || ${root.scripts}/lens.sh`) }
    // Super+Shift+T - OCR a region, then open it in Google Translate
    Key {
        name: "translate"
        onPressed: root.sh(`pidof slurp || { g=$(slurp) && grim -g "$g" /tmp/dotmatrix_tr.png && t=$(tesseract /tmp/dotmatrix_tr.png stdout -l eng 2>/dev/null | tr '\\n' ' ') && xdg-open "https://translate.google.com/?sl=auto&tl=${Settings.translateTo}&op=translate&text=$(printf %s "$t" | jq -sRr @uri)"; rm -f /tmp/dotmatrix_tr.png; }`)
    }
    // Super+Shift+R / Super+Alt+R - record a region (again to stop); the island shows a red dot + time
    Key { name: "record"; onPressed: root.sh(`${root.scripts}/record.sh`) }
    // Super+/ - cheatsheet
    Key { name: "cheatsheet"; onPressed: Ui.cheatsheetScreen = Ui.cheatsheetScreen !== "" ? "" : root.focused() }
    // restart the whole shell
    Key { name: "restart"; onPressed: Quickshell.reload(true) }
}
