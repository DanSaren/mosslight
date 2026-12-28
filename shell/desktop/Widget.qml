import QtQuick
import qs.core
import qs.kit
// Holds a desktop widget (a module of kind "widget"): loads it, lets it be dragged and made larger or smaller, and
// remembers both. id is the module's name, or "name#2" for a second one of those that allow it ("multi": true).
//   "size": [w, h]  the widget lays itself out in whatever room it gets, at least "least": [w, h]
//   without it, it has a size of its own (implicitWidth/Height) and is drawn larger or smaller as a whole
Item {
    id: w
    required property string modelData
    readonly property string inst: modelData
    readonly property var mod: Registry.module(inst.replace(/#.*/, ""))
    property var desk
    readonly property bool free: !!mod && !!mod.size
    readonly property var saved: Config.s.widgetPlaces[inst]
    readonly property var spot: saved || (mod && mod.place) || [.8, .1]      // as a share of the free space
    readonly property var kept: Config.s.widgetSizes[inst]
    readonly property var least: (mod && mod.least) || [140, 90]
    readonly property bool busy: hold.drag.active || gl.sizing || gr.sizing
    property real fw: 200; property real fh: 100; property real zoom: 1       // while and after resizing
    function fresh() { if (busy || desk.width < 50) return; if (free) { var s = kept && kept.length ? kept : mod.size; fw = Math.max(least[0], Math.min(desk.width, s[0])); fh = Math.max(least[1], Math.min(desk.height - 80, s[1])) } else zoom = typeof kept === "number" ? kept : 1 }
    onKeptChanged: fresh()
    Connections { target: w.desk; function onWidthChanged() { w.fresh() } function onHeightChanged() { w.fresh() } }
    Component.onCompleted: fresh()
    width: free ? fw : ld.item ? ld.item.implicitWidth * zoom : 0; height: free ? fh : ld.item ? ld.item.implicitHeight * zoom : 0
    readonly property real roomX: Math.max(1, desk.width - width); readonly property real roomY: Math.max(1, desk.height - height - desk.padT - 90)
    Binding on x { when: !w.busy; restoreMode: Binding.RestoreNone; value: Math.round(w.spot[0] * w.roomX) }
    Binding on y { when: !w.busy; restoreMode: Binding.RestoreNone; value: Math.round(w.desk.padT + w.spot[1] * w.roomY) }
    function remember() {
        var p = Config.copy(Config.s.widgetPlaces); p[inst] = [w.x / roomX, (w.y - desk.padT) / roomY].map(v => Math.max(0, Math.min(1, Math.round(v * 10000) / 10000)))
        var s = Config.copy(Config.s.widgetSizes); if (free) s[inst] = [Math.round(fw), Math.round(fh)]; else if (Math.abs(zoom - 1) > .01) s[inst] = Math.round(zoom * 100) / 100; else delete s[inst]
        Config.s.widgetPlaces = p; if (!Config.same(s, Config.s.widgetSizes)) Config.s.widgetSizes = s }
    // another one of the same kind, a little beside this one
    function more() { var n = 2, id = mod.id; if (Config.s.widgets.includes(id)) { while (Config.s.widgets.includes(mod.id + "#" + n)) n++; id = mod.id + "#" + n } var p = Config.copy(Config.s.widgetPlaces); p[id] = [Math.max(0, spot[0] - .05), Math.min(1, spot[1] + .06)]; Config.s.widgetPlaces = p; desk.topWidget = id; Config.s.widgets = Config.s.widgets.concat([id]); return id }
    function away() { Config.s.widgets = Config.s.widgets.filter(x => x !== inst) }
    function menu(x, y) { App.menu(x, y, [mod.multi ? { t: "Another one like this", icon: "plus", f: () => more() } : null, { t: "Size", icon: "winfull", row: (free ? [["S", .75], ["M", 1], ["L", 1.4]] : [["S", .75], ["M", 1], ["L", 1.35], ["XL", 1.75]]).map(q => ({ t: q[0], f: () => { if (free) { fw = Math.max(least[0], mod.size[0] * q[1]); fh = Math.max(least[1], mod.size[1] * q[1]) } else zoom = q[1]; remember() } })) },
        { t: "Put back where it was", icon: "undo", off: !w.saved && w.kept === undefined, f: () => { var p = Config.copy(Config.s.widgetPlaces), s = Config.copy(Config.s.widgetSizes); delete p[inst]; delete s[inst]; Config.s.widgetSizes = s; Config.s.widgetPlaces = p; fresh() } },
        { t: ld.item && ld.item.gone ? "Remove" : "Hide this widget", icon: ld.item && ld.item.gone ? "trash" : "hide", danger: !!(ld.item && ld.item.gone), f: () => { if (ld.item && ld.item.gone) ld.item.gone(); else away() } }, App.line, { t: "All widgets", icon: "puzzle", f: () => App.settings("Widgets") }]) }

    z: desk.topWidget === inst ? 2 : 1
    HoverHandler { id: over }
    Rectangle { visible: w.busy; anchors { fill: parent; margins: -5 } radius: Theme.r + 4; color: Qt.alpha(Theme.spell, .10); border { width: 2; color: Theme.spell } }
    // it can be taken by its upper edge; what the widget itself puts there (z: 1) comes first
    Loader { id: ld; source: w.mod ? Registry.url(w.mod) : ""; transformOrigin: Item.TopLeft; scale: w.free ? 1 : w.zoom
        Binding { target: ld; property: "width"; when: w.free; value: w.width } Binding { target: ld; property: "height"; when: w.free; value: w.height }
        onLoaded: { if ("inst" in item) item.inst = w.inst; if ("host" in item) item.host = w } onStatusChanged: if (status === Loader.Error) console.warn("Widget", w.inst, "did not load") }
    MouseArea { id: hold; anchors { left: parent.left; right: parent.right; top: parent.top; rightMargin: w.free && w.mod.keepRight ? w.mod.keepRight : 0; leftMargin: w.free && w.mod.keepLeft ? w.mod.keepLeft : 0 } height: Math.min(34, w.height); acceptedButtons: Qt.LeftButton | Qt.RightButton; drag { target: w; threshold: 6; minimumX: 0; minimumY: 0; maximumX: w.desk.width - w.width; maximumY: w.desk.height - w.height } cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        onPressed: { App.closePopup(); w.desk.topWidget = w.inst } onClicked: m => { if (m.button === Qt.RightButton) { var q = mapToItem(null, m.x, m.y); w.menu(q.x, q.y) } }
        onReleased: if (drag.active) w.remember() }

    // the two lower corners change the size
    component Grip: MouseArea { id: g; property bool lefty: false; property bool sizing: false; property real sx; property real sy; property real ow; property real oh; property real ox; width: 22; height: 22; hoverEnabled: true; preventStealing: true; anchors { bottom: parent.bottom; bottomMargin: -5 } cursorShape: lefty ? Qt.SizeBDiagCursor : Qt.SizeFDiagCursor; opacity: sizing || containsMouse ? 1 : over.hovered ? .65 : 0; Behavior on opacity { NumberAnimation { duration: Theme.ms } }
        Repeater { model: 3; Rectangle { required property int index; width: 4 + index * 6; height: 3; radius: 1.5; rotation: g.lefty ? 45 : -45; x: g.lefty ? 9 - index * .5 - width / 2 : 13 + index * .5 - width / 2; y: 15 - index * 5; color: index % 2 ? "#ffffff" : Theme.spell; border { width: 0 } } }
        onPressed: m => { App.closePopup(); var q = mapToItem(w.desk, m.x, m.y); sx = q.x; sy = q.y; ow = w.width; oh = w.height; ox = w.x; sizing = true }
        onPositionChanged: m => { if (!sizing) return; var q = mapToItem(w.desk, m.x, m.y), dx = (q.x - sx) * (lefty ? -1 : 1), dy = q.y - sy, most = lefty ? ox + ow : w.desk.width - ox
            if (w.free) { w.fw = Math.max(w.least[0], Math.min(most, ow + dx)); w.fh = Math.max(w.least[1], Math.min(w.desk.height - w.y - 70, oh + dy)) } else { var iw = ow / w.zoom, z = Math.max(.6, Math.min(2.4, Math.max((ow + dx) / iw, (oh + dy) / (oh / w.zoom)))); w.zoom = Math.min(z, most / iw) }
            if (lefty) w.x = ox + ow - w.width }
        onReleased: { w.remember(); sizing = false } onCanceled: sizing = false }
    Grip { id: gl; lefty: true; anchors { left: parent.left; leftMargin: -5 } }
    Grip { id: gr; anchors { right: parent.right; rightMargin: -5 } }
}
