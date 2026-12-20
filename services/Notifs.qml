pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// Minimal notification daemon for stage 1: keeps the list, counts unread, emits `arrived`.
// The full notification center comes in stage 2.
Singleton {
    id: root
    property int unread: 0
    readonly property var list: server.trackedNotifications.values
    signal arrived(var n)
    function markRead() { unread = 0; }
    function clearAll() { for (const n of list.slice()) n.dismiss(); unread = 0; }

    NotificationServer {
        id: server
        keepOnReload: true
        bodySupported: true
        bodyMarkupSupported: false
        imageSupported: true
        actionsSupported: true
        persistenceSupported: true
        onNotification: n => {
            n.tracked = true;
            root.unread++;
            root.arrived(n);
        }
    }
}
