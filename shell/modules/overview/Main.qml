import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import qs.core
import qs.kit
// The scrying pool: all open windows at once. Type to find one, Enter goes there, Delete closes it.
FocusScope { id: o; focus: true
    readonly property var all: ToplevelManager.toplevels.values
    readonly property var hits: { var q = find.text.toLowerCase(); return all.filter(t => !q || (t.title + " " + App.identify(t).name).toLowerCase().includes(q)) }
    property int sel: 0; onHitsChanged: sel = Math.max(0, Math.min(hits.length - 1, sel))
    readonly property int cols: hits.length <= 1 ? 1 : hits.length <= 4 ? 2 : hits.length <= 9 ? 3 : hits.length <= 16 ? 4 : 5
    readonly property int rows: Math.max(1, Math.ceil(hits.length / cols))
    readonly property real cw: Math.min(620, (width - 160) / cols); readonly property real ch: Math.min(cw * .62 + 44, (height - 230) / rows)
    function go(t) { App.overlay = ""; if (t) App.raise(t) }
    // our compositor photographs them one after the other; without it there are only names
    property var shots: ({}); property int at: 0; property var queue: []; Component.onCompleted: queue = all.slice()
    Process { id: snap; readonly property var t: o.queue[o.at] || null; running: App.ctl && !!t; command: [App.bin + "mosslight-ctl", "peek", t ? t.appId : "", t ? t.title : "", String(o.at), String(Math.round(o.cw - 32)), String(Math.round(o.ch - 64))]; stdout: StdioCollector { onStreamFinished: { var p = text.trim(), i = (p.match(/\.(\d+)\.ppm$/) || [])[1]; if (i !== undefined && o.queue[+i]) { var s = Object.assign({}, o.shots); s[i] = [o.queue[+i], "file://" + p]; o.shots = s } } } onExited: if (o.at < o.queue.length - 1) next.restart() }
    Timer { id: next; interval: 1; onTriggered: { o.at++; snap.running = Qt.binding(() => App.ctl && !!snap.t) } }
    function shot(t) { var k = Object.values(shots).find(s => s[0] === t); return k ? k[1] : "" }
    MouseArea { anchors.fill: parent; onClicked: App.overlay = "" }
    Title { anchors.horizontalCenter: parent.horizontalCenter; y: 46; px: 4; text: o.all.length ? "What is open" : "Nothing is open" }
    Field { id: find; anchors.horizontalCenter: parent.horizontalCenter; y: 104; width: 380; height: 40; icon: "lens"; hint: "Type to find a window"; focus: true; input.focus: true; onAccepted: o.go(o.hits[o.sel])
        input.Keys.onRightPressed: o.sel = (o.sel + 1) % Math.max(1, o.hits.length)
        input.Keys.onLeftPressed: o.sel = (o.sel + o.hits.length - 1) % Math.max(1, o.hits.length)
        input.Keys.onDownPressed: o.sel = Math.min(o.hits.length - 1, o.sel + o.cols)
        input.Keys.onUpPressed: o.sel = Math.max(0, o.sel - o.cols)
        input.Keys.onTabPressed: o.sel = (o.sel + 1) % Math.max(1, o.hits.length)
        input.Keys.onDeletePressed: if (o.hits[o.sel]) o.hits[o.sel].close() }
    Grid { anchors.horizontalCenter: parent.horizontalCenter; y: 172; columns: o.cols; Repeater { model: ScriptModel { values: o.hits } Item { id: c; required property var modelData; required property int index; readonly property var who: App.identify(modelData); readonly property bool on: index === o.sel; readonly property string pic: o.shot(modelData); width: o.cw; height: o.ch
        Surface { anchors { fill: parent; margins: 8 } role: "tip"; shadow: true } Rectangle { visible: c.on; anchors { fill: parent; margins: 6 } color: Qt.alpha(Theme.spell, .16); radius: Theme.r; border { width: 3; color: Theme.spell } }
        Item { anchors { fill: parent; margins: 16; topMargin: 48 } clip: true; Image { id: im; anchors.fill: parent; source: c.pic; cache: false; fillMode: Image.PreserveAspectFit; smooth: true } Icon { visible: im.status !== Image.Ready; anchors.centerIn: parent; size: 84; name: c.who.icon || "app"; img: c.who.img || ""; opacity: c.modelData.minimized ? .5 : .9 } }
        Icon { x: 18; y: 17; size: 24; name: c.who.icon || "app"; img: c.who.img || "" } Label { x: 50; y: 19; width: parent.width - 100; elide: Text.ElideRight; strong: true; text: c.modelData.title || c.who.name; font.italic: c.modelData.minimized }
        MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.MiddleButton; onPositionChanged: o.sel = c.index; onClicked: m => m.button === Qt.MiddleButton ? c.modelData.close() : o.go(c.modelData) }
        Btn { visible: c.on; anchors { right: parent.right; rightMargin: 14 } y: 13; flat: true; width: 32; height: 30; icon: "cross"; tip: "Close it"; onClicked: c.modelData.close() } } } }
    Label { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 26 } faint: true; text: "Enter goes there  ·  Delete closes it  ·  Esc leaves" } }
