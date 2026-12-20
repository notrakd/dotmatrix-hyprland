pragma Singleton
import QtQuick
import Quickshell

// All tunables of the shell in one place.
Singleton {
    // language of the interface: "en" or "ru"
    readonly property string language: "en"

    // monitors. The side panels and the tray live on the primary one.
    // Empty = the first monitor Hyprland reports. Example: "DP-1". DOTMATRIX_PRIMARY overrides it.
    readonly property string primaryName: ""
    readonly property string primaryScreen: Quickshell.env("DOTMATRIX_PRIMARY") || primaryName || (Quickshell.screens[0]?.name ?? "")

    // island
    readonly property int islandTop: 6
    readonly property int islandReserve: 46              // exclusive zone at the top
    readonly property int hoverOpenDelay: 220            // ms the mouse must rest before it expands
    readonly property int hoverCloseDelay: 450           // ms before it collapses after leaving
    readonly property int peekDuration: 3500             // new notification shown in the island
    readonly property int activityDuration: 1600         // volume / brightness bar
    readonly property int layoutFlashDuration: 700       // RU / EN flash
    readonly property int workspaceDots: 5
    readonly property bool showWeatherInIsland: true
    readonly property bool showTray: true

    // dock: bar at the bottom center, slides up when the mouse touches the bottom edge
    readonly property bool dock: true
    readonly property var dockApps: ["kitty", "org.kde.dolphin", "firefox", "org.telegram.desktop", "code"]   // desktop file ids; missing ones are skipped

    // side panels
    readonly property bool showPanels: true
    readonly property int panelTopGap: 64
    readonly property int panelBottomGap: 110
    readonly property int panelSideGap: 22

    // glyph strip & sounds
    readonly property bool glyph: true
    readonly property bool sounds: true
    readonly property bool notificationSound: false
    readonly property bool volumeTick: false
    readonly property string soundDir: Quickshell.shellDir + "/assets/sounds"

    // wallpaper
    readonly property int wallpaperFps: 30
    readonly property string sceneFile: Quickshell.env("HOME") + "/.local/state/dotmatrix/scene"

    // weather (wttr.in, empty = by IP)
    readonly property string weatherCity: ""
    readonly property int weatherMinutes: 20

    // screenshots folder (Super+Shift+S saves here)
    readonly property string screenshotDir: Quickshell.env("HOME") + "/Pictures/Screenshots"
    // Super+Shift+T translates into this language
    readonly property string translateTo: "en"

    // system stats poll
    readonly property int statsInterval: 2000
}
