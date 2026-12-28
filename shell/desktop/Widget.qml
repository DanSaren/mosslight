import QtQuick
import qs.core
import qs.kit
// Holds a desktop widget (a module of kind "widget"): loads it, lets it be dragged, remembers where it was put.
Item {
    id: w
    property var mod; property var desk
    readonly property var saved: Config.s.widgetPlaces[mod.id]
    readonly property var spot: saved || mod.place || [.8, .1]      // as a share of the free space
    width: ld.item ? ld.item.implicitWidth : 0; height: ld.item ? ld.item.implicitHeight : 0
    Binding on x { when: !hold.drag.active; value: Math.round(spot[0] * (desk.width - w.width)) }
    Binding on y { when: !hold.drag.active; value: Math.round(desk.padT + spot[1] * (desk.height - w.height - desk.padT - 90)) }
    Loader { id: ld; source: Registry.url(w.mod); onStatusChanged: if (status === Loader.Error) console.warn("Widget", w.mod.id, "did not load") }
    MouseArea { id: hold; anchors { left: parent.left; right: parent.right; top: parent.top } height: Math.min(34, w.height); acceptedButtons: Qt.LeftButton | Qt.RightButton; drag { target: w; threshold: 6 } cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        onClicked: m => { if (m.button === Qt.RightButton) { var q = mapToItem(null, m.x, m.y); App.menu(q.x, q.y, [{ t: "Put back where it was", icon: "map", off: !w.saved, f: () => { var p = Config.copy(Config.s.widgetPlaces); delete p[w.mod.id]; Config.s.widgetPlaces = p } }, { t: "Hide this widget", icon: "moon", f: () => Config.flip("widgets", w.mod.id) }, App.line, { t: "All widgets", icon: "puzzle", f: () => App.settings("Widgets") }]) } }
        onReleased: if (drag.active) { var p = Config.copy(Config.s.widgetPlaces); p[w.mod.id] = [w.x / Math.max(1, desk.width - w.width), (w.y - desk.padT) / Math.max(1, desk.height - w.height - desk.padT - 90)].map(v => Math.max(0, Math.min(1, Math.round(v * 1000) / 1000))); Config.s.widgetPlaces = p } }
}
