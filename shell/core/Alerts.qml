pragma Singleton
import Quickshell
import Quickshell.Services.Notifications
import QtQuick
// Receives notifications. Shown by the toasts module, remembered here (until logout) for the Sanctum.
Singleton {
    id: a
    property var log: []            // newest first: { key, time, app, icon, title, body, urgent }
    property int unread: 0
    property int seq: 0
    readonly property alias live: srv.trackedNotifications
    signal came
    function clear() { log = []; unread = 0 }
    function drop(key) { log = log.filter(l => l.key !== key) }
    NotificationServer { id: srv; bodySupported: true; actionsSupported: true; imageSupported: true; keepOnReload: false
        onNotification: n => {
            var urgent = n.urgency === NotificationUrgency.Critical
            if (!n.transient) { a.log = [{ key: ++a.seq, time: new Date(), app: n.appName, icon: n.appIcon, title: n.summary, body: n.body, urgent: urgent }].concat(a.log).slice(0, 60); if (App.overlay !== "sanctum") a.unread++ }
            if ((!Config.s.notify || Config.s.dnd || App.locked) && !urgent) return
            n.tracked = true; a.came(); App.blip("note") } }
}
