pragma Singleton
import QtQuick
import Quickshell
import qs

Singleton {
    readonly property var date: clock.date
    readonly property string hhmm: Qt.formatTime(clock.date, "hh:mm")
    SystemClock {
        id: clock
        precision: Ui.locked ? SystemClock.Seconds : SystemClock.Minutes
    }
    // seconds for the analog clock in the side panel
    SystemClock { id: secClock; precision: SystemClock.Seconds; enabled: secondsWanted }
    property bool secondsWanted: false
    readonly property var preciseDate: secClock.date
}
