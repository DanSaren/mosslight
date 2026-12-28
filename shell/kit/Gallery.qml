import QtQuick
import qs.core
// A collection to choose from, however large it grows: search, filters, and as many columns as fit. Only the cards in
// sight exist, so a thousand cost no more than ten.
//   items    [{ id, name, hint, icon, img, words }] and whatever "picture" needs      isOn(item)   whether it is chosen
//   filters  [[words, item => true or false]]; one that fits nothing is not shown      picture      drawn from "entry"
FocusScope { id: g
    property string title; property string note: ""; property string backTo: ""
    property var items: []; property var filters: []; property int filter: 0
    property var isOn: it => false; property string onWord: "In use"
    property Component picture; property int cell: 220; property int tall: 178; property bool bare: false   // bare: the picture says it all
    default property alias kids: extra.data
    signal chosen(var item); signal back
    property int sel: -1
    readonly property var kinds: [["All", () => true]].concat(filters.filter(f => items.some(f[1])))
    readonly property string q: find.text.trim().toLowerCase()
    readonly property var shown: { var f = (kinds[filter] || kinds[0])[1], w = q.split(/\s+/); return items.filter(i => { if (!f(i)) return false; if (!q) return true; var t = (i.name + " " + (i.hint || "") + " " + (i.words || "")).toLowerCase(); return w.every(x => t.includes(x)) }) }
    onShownChanged: sel = q && shown.length ? 0 : -1
    function home() { var i = shown.findIndex(isOn); if (i >= 0) gv.positionViewAtIndex(i, GridView.Center) }
    function move(d) { if (!shown.length) return; sel = sel < 0 ? Math.max(0, shown.findIndex(isOn)) : Math.max(0, Math.min(shown.length - 1, sel + d)); gv.positionViewAtIndex(sel, GridView.Contain) }
    Component.onCompleted: { find.input.forceActiveFocus(); Qt.callLater(home) }
    Keys.onEscapePressed: find.text ? find.text = "" : back()

    Btn { id: bk; visible: g.backTo !== ""; flat: true; height: 38; text: "‹  " + g.backTo; onClicked: g.back() }
    Title { id: tt; x: bk.visible ? bk.width + 16 : 0; y: 5; px: 3; text: g.title }
    Label { anchors { left: tt.right; leftMargin: 14; right: extra.left; rightMargin: 8 } y: 14; elide: Text.ElideRight; faint: true; add: -1; text: g.note || (g.shown.length === g.items.length ? String(g.items.length) : g.shown.length + " of " + g.items.length) }
    Row { id: extra; anchors.right: parent.right; y: 2; spacing: 8 }
    Field { id: find; y: 52; width: Math.min(280, g.width); height: 38; icon: "lens"; hint: "Search"; focus: true
        input.Keys.onDownPressed: g.move(gv.across)
        input.Keys.onUpPressed: g.move(-gv.across)
        input.Keys.onRightPressed: e => { if (text) e.accepted = false; else g.move(1) }
        input.Keys.onLeftPressed: e => { if (text) e.accepted = false; else g.move(-1) }
        onAccepted: if (g.shown[g.sel]) g.chosen(g.shown[g.sel]) }
    Choice { id: ch; visible: g.kinds.length > 1; readonly property bool under: g.width - find.width - 14 < full; x: under ? 0 : find.width + 14; y: under ? 100 : 53; most: g.width; options: g.kinds.map((k, i) => [i, k[0]]); value: g.filter; onChosen: v => g.filter = v }
    Scroll { target: gv }
    GridView { id: gv; readonly property int across: Math.max(1, Math.floor(width / g.cell)); y: ch.visible && ch.under ? ch.y + ch.height + 14 : 106; width: g.width - 14; height: g.height - y; clip: true; cellWidth: Math.floor(width / across); cellHeight: g.tall + 12; boundsBehavior: Flickable.StopAtBounds; reuseItems: true; model: g.shown
        delegate: Item { id: c; required property var modelData; required property int index; readonly property var entry: modelData; readonly property bool on: g.isOn(modelData); readonly property bool hot: a.containsMouse || index === g.sel; width: gv.cellWidth; height: gv.cellHeight
            Item { width: parent.width - 12; height: g.tall
                Rectangle { visible: !g.bare; anchors.fill: parent; radius: Theme.block ? 0 : Math.max(Theme.r, 5); color: c.on ? Qt.tint(Theme.panel, Qt.alpha(Theme.accent, .16)) : c.hot ? Theme.raised : Qt.alpha(Theme.panel, .8); border { width: 1; color: Qt.alpha(Theme.edge, .35) } }
                Loader { id: pic; property var entry: c.entry; property bool hot: c.hot; property bool on: c.on; x: g.bare ? 0 : 6; y: x; width: parent.width - 2 * x; height: g.bare ? g.tall : g.tall - 64; clip: true; sourceComponent: g.picture || plain }
                Column { visible: !g.bare; x: 14; width: parent.width - 28; y: g.tall - 52; Label { width: parent.width; elide: Text.ElideRight; text: c.entry.name; strong: true } Label { width: parent.width; elide: Text.ElideRight; text: c.entry.hint || ""; faint: true; add: -2 } }
                Rectangle { visible: c.on || c.hot; anchors.fill: parent; radius: Theme.block ? 0 : Math.max(Theme.r, 5); color: "transparent"; border { width: 2; color: c.on ? Theme.accent : Qt.alpha(Theme.edge, .9) } }
                Rectangle { visible: c.on; anchors { right: parent.right; top: parent.top; margins: 10 } width: iw.width + 18; height: 22; radius: Theme.block ? 0 : 11; color: Theme.accent; Text { id: iw; anchors.centerIn: parent; text: g.onWord; color: Theme.bg; font { family: Theme.font; pixelSize: Theme.fs - 3; weight: Font.Bold } } }
                MouseArea { id: a; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: g.chosen(c.entry) } } } }
    Component { id: plain; Item { readonly property var e: parent ? parent.entry : ({}); Slot { anchors.centerIn: parent; size: Math.min(64, parent.height - 12); name: parent.e.icon || "app"; img: parent.e.img || ""; glow: !!parent.parent && (parent.parent.hot || parent.parent.on) } } }
    Column { visible: !g.shown.length; anchors.centerIn: gv; spacing: 10; Icon { anchors.horizontalCenter: parent.horizontalCenter; name: "lens"; size: 44; faded: true } Label { text: "Nothing by that name"; faint: true } }
}
