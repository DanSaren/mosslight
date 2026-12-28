import Quickshell
import Quickshell.Io
import QtQuick
import qs.core
import qs.kit
// Characters that are on no key. Click one, or find it by its name and press Enter: it is copied, ready to paste.
FocusScope { id: g; implicitWidth: 640; implicitHeight: 600; property var sets: ({}); property int sel: 0; property string got: ""
    FileView { path: Quickshell.shellDir + "/modules/glyphs/glyphs.json"; blockLoading: true; onLoaded: g.sets = JSON.parse(text()) }
    readonly property var names: Object.keys(sets); property string tab: ""
    readonly property var every: names.reduce((a, k) => a.concat(sets[k]), [])
    readonly property var list: { var q = find.text.toLowerCase().trim(); if (q) return every.filter(x => q.split(/\s+/).every(w => x[1].toLowerCase().includes(w) || x[0] === w)); if (tab) return sets[tab] || []; var u = Config.s.glyphsUsed.map(c => every.find(x => x[0] === c)).filter(x => x); return u.concat(every.filter(x => !u.includes(x)).slice(0, 80)) } onListChanged: sel = 0
    // with Shift several can be gathered before leaving
    function take(x, more) { if (!x) return; Config.s.glyphsUsed = [x[0]].concat(Config.s.glyphsUsed.filter(c => c !== x[0])).slice(0, 24); got = more ? got + x[0] : x[0]; App.run(["wl-copy", "--", got]); App.blip("glint"); if (!more) App.overlay = "" }
    Frame { anchors.fill: parent
        Icon { x: 26; y: 18; size: 42; name: "smile" } Title { x: 80; y: 26; text: "Glyphs" } Label { anchors { right: parent.right; rightMargin: 28 } y: 28; faint: true; add: -1; text: g.got ? "Copied: " + g.got : "Click to copy. Shift keeps this open" }
        Field { id: find; x: 24; y: 68; width: parent.width - 48; height: 38; icon: "lens"; hint: "Find by name: heart, arrow, fox, rune..."; focus: true; input.focus: true; onAccepted: g.take(g.list[g.sel])
            input.Keys.onDownPressed: g.sel = Math.min(g.list.length - 1, g.sel + gv.cols)
            input.Keys.onUpPressed: g.sel = Math.max(0, g.sel - gv.cols)
            input.Keys.onRightPressed: g.sel = Math.min(g.list.length - 1, g.sel + 1)
            input.Keys.onLeftPressed: g.sel = Math.max(0, g.sel - 1) }
        Flow { id: tabs; x: 24; y: 116; width: parent.width - 48; spacing: 5; Repeater { model: ["Used lately"].concat(g.names); Btn { required property string modelData; height: 30; text: modelData; on: !find.text && (g.tab || "Used lately") === modelData; onClicked: { find.text = ""; g.tab = modelData === "Used lately" ? "" : modelData } } } }
        GridView { id: gv; readonly property int cols: Math.floor(width / 56); x: 24; y: tabs.y + tabs.height + 12; width: parent.width - 60; height: parent.height - y - 58; clip: true; cellWidth: Math.floor(width / cols); cellHeight: 54; model: g.list; currentIndex: g.sel; boundsBehavior: Flickable.StopAtBounds
            delegate: Item { id: gl; required property var modelData; required property int index; width: gv.cellWidth; height: gv.cellHeight; Rectangle { anchors { fill: parent; margins: 2 } radius: Theme.r * .7; color: Qt.alpha(gl.index === g.sel ? Theme.spell : Theme.bg, gl.index === g.sel ? .28 : .4); border { width: gl.index === g.sel ? 1 : 0; color: Theme.spell } } Text { anchors.centerIn: parent; text: gl.modelData[0]; color: Theme.text; font { family: "Adwaita Sans"; pixelSize: 27 } }
                MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onPositionChanged: g.sel = gl.index; onClicked: m => g.take(gl.modelData, m.modifiers & Qt.ShiftModifier) } } }
        Scroll { target: gv } Label { anchors.centerIn: gv; visible: !gv.count; faint: true; text: "Nothing by that name" }
        Label { x: 28; anchors { bottom: parent.bottom; bottomMargin: 24 } text: g.list[g.sel] ? g.list[g.sel][0] + "   " + g.list[g.sel][1] : ""; strong: true } } }
