pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland

// Shared runtime state.
Singleton {
    id: root
    property bool locked: false
    property bool islandFull: false     // primary island is expanded
    property bool panelsShown: false
    property bool ccOpen: false          // control center
    property string ccScreen: ""         // monitor the control center opens on
    function toggleCc(screenName) {
        if (ccOpen && screenName === ccScreen) { ccOpen = false; return; }
        ccScreen = screenName;
        ccOpen = true;
    }
    property bool game: false            // game mode: minimal island, no panels/glyph, wallpaper paused
    property string playerScreen: ""     // big player open on this monitor ("" = closed)
    property bool taskVisible: false
    property bool dockPinned: false        // Super+A: keep the dock out
    property bool islandHidden: false      // Super+J
    property string cheatsheetScreen: ""   // Super+/
    // command bar (launcher / clipboard / emoji / wallpaper); opens at the bottom of a monitor
    property string barScreen: ""          // "" = closed
    property bool superMight: false        // Super was pressed alone; any other shortcut clears it
    property string barMode: "apps"        // apps | clip | emoji | wall
    function openBar(mode, screenName) { barMode = mode; barScreen = screenName; ccOpen = false; }
    function toggleBar(mode, screenName) {
        if (barScreen !== "" && barMode === mode) barScreen = "";
        else openBar(mode, screenName);
    }
    property bool dnd: false             // do not disturb: no peeks, no glyph flashes

    // true while the active workspace on that monitor has a fullscreen window
    function fullscreenOn(monitorName) {
        return Hyprland.workspaces.values.some(ws => ws.monitor?.name === monitorName && ws.active
            && ws.toplevels.values.some(w => w.wayland?.fullscreen));
    }

    // ---- island live activities ----
    // kind: "volume" | "layout" | ... ; value: number 0..1 or string
    property string activity: ""
    property var activityValue: null
    function showActivity(kind, value, ms) {
        activity = kind;
        activityValue = value;
        activityTimer.interval = ms;
        activityTimer.restart();
    }
    Timer { id: activityTimer; onTriggered: root.activity = "" }
}
