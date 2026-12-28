import QtQuick
import qs.core
import qs.kit

Item { id: b; property var bar; width: 28; height: 28
    Icon { id: ic; anchors.centerIn: parent; size: 26; name: "bell"; faded: Config.s.dnd; transformOrigin: Item.Top
        SequentialAnimation { id: ring; NumberAnimation { target: ic; property: "rotation"; to: 16; duration: 90 } NumberAnimation { target: ic; property: "rotation"; to: -13; duration: 130 } NumberAnimation { target: ic; property: "rotation"; to: 7; duration: 110 } NumberAnimation { target: ic; property: "rotation"; to: 0; duration: 110 } } }
    Connections { target: Alerts; function onCame() { if (Theme.ms) ring.restart() } }
    Rectangle { visible: Alerts.unread > 0; width: Math.max(17, c.width + 8); height: 17; radius: Theme.block ? 0 : 8.5; color: Theme.danger; anchors { right: parent.right; top: parent.top; margins: -4 } Label { id: c; anchors.centerIn: parent; text: Alerts.unread; color: "#fff"; strong: true; font.pixelSize: 11 } }
    MouseArea { id: a; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: m => { if (m.button === Qt.LeftButton) App.toggle("sanctum"); else { var q = b.bar.onScreen(b, m.x, 0); App.menu(q.x, q.y, [{ t: "Do not disturb", icon: "moon", on: Config.s.dnd, f: () => Config.s.dnd = !Config.s.dnd }, { t: "Clear all", icon: "cauldron", off: !Alerts.log.length, f: () => Alerts.clear() }, App.line, { t: "Notification settings", icon: "gear", f: () => App.settings("Notifications") }]) } } }
    HoverTip { over: a.containsMouse; title: Config.s.dnd ? "Do not disturb is on" : Alerts.unread ? Alerts.unread + " new" : "No new messages" }
}
