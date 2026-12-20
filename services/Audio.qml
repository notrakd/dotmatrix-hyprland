pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    id: root
    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property bool ready: sink?.ready ?? false
    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false
    function setVolume(v) { if (sink?.audio) sink.audio.volume = Math.max(0, Math.min(1.5, v)); }
    function step(d) { setVolume(volume + d); }
    function toggleMute() { if (sink?.audio) sink.audio.muted = !sink.audio.muted; }
    PwObjectTracker { objects: [root.sink] }
}
