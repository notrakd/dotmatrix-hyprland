pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

// Active MPRIS player + cava bars (only while something is playing).
Singleton {
    id: root
    // prefer a playing player, else the first one
    readonly property MprisPlayer player: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null
    readonly property bool playing: player?.isPlaying ?? false
    readonly property string title: player?.trackTitle ?? ""
    readonly property string artist: player?.trackArtist ?? ""
    readonly property string art: player?.trackArtUrl ?? ""
    readonly property real length: player?.length ?? 0
    property real position: 0
    // position is not notified continuously by MPRIS -> poll while visible & playing
    property bool positionWanted: false
    Timer {
        interval: 1000; repeat: true; triggeredOnStart: true
        running: root.positionWanted && root.player !== null
        onTriggered: { root.player.positionChanged(); root.position = root.player.position; }
    }

    function toggle() { player?.togglePlaying(); }
    function next() { player?.next(); }
    function prev() { player?.previous(); }
    function seek(sec) { if (player?.canSeek) player.position = Math.max(0, player.position + sec); }

    // ---- cava ----
    property bool barsWanted: true
    property list<real> bars: []
    readonly property real bass: bars.length >= 4 ? Math.min(1, (bars[0] + bars[1] + bars[2] + bars[3]) / 4000) : 0
    Process {
        running: root.playing && root.barsWanted
        command: ["cava", "-p", Qt.resolvedUrl("cava.conf").toString().replace("file://", "")]
        onRunningChanged: if (!running) root.bars = []
        stdout: SplitParser {
            onRead: data => root.bars = data.split(";").map(p => parseFloat(p)).filter(p => !isNaN(p))
        }
    }
}
