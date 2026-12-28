import QtQuick
import qs.core
// A style in its own colours, letters and carving, whichever style is on.
Item { id: p; property var look: ({}); property bool large: false
    readonly property var q: look.palette === "world" ? Theme.worldNow.palette : look.palette || Theme.p; readonly property bool art: look.surface === "art"; readonly property bool block: look.surface === "block"; readonly property string d: Theme.folder(look)
    // large: a window of it, standing in the world outside
    WorldPic { anchors.fill: parent; visible: p.large; large: p.large; world: p.large ? Theme.worldNow : ({}) }
    Loader { id: win; x: p.large ? p.width - width - 108 : 0; y: p.large ? 22 : 0; width: p.large ? Math.min(340, p.width - 140) : p.width; height: p.large ? 112 : p.height; active: !!p.look.id; sourceComponent: p.art ? carved : plain }
    Component { id: carved; BorderImage { source: p.d + "panel.png"; border { left: 24; right: 24; top: 24; bottom: 24 } } }
    Component { id: plain; Rectangle { radius: p.block ? 0 : 14; color: p.q.panel; border { width: p.block ? 4 : 1; color: p.q.edge } } }
    Text { x: win.x + 24; y: win.y + 18; width: win.width - 48; elide: Text.ElideRight; text: p.large ? "Once upon a time" : p.look.name || ""; color: p.q.accent; textFormat: Text.PlainText; font { family: p.look.titleFont === "pixel" ? p.look.font : p.look.titleFont || p.look.font || Theme.font; pixelSize: 20; weight: Font.Bold } }
    Text { visible: !p.large; x: 24; y: 48; width: parent.width - 48; elide: Text.ElideRight; text: p.look.blurb || ""; color: p.q.dim; textFormat: Text.PlainText; font { family: p.look.font || Theme.font; pixelSize: 14 } }
    Row { x: win.x + 24; y: win.y + win.height - 50; spacing: 7; Repeater { model: [p.q.raised, p.q.edge, p.q.accent, p.q.accent2, p.q.danger]; Rectangle { required property var modelData; width: 24; height: 24; radius: p.block ? 0 : width / 2; color: modelData; border { width: 1; color: "#40ffffff" } } } }
    Icon { x: win.x + win.width - 62; y: win.y + win.height - 58; size: 40; name: (Theme.schools.find(m => m.id === p.look.magic) || {}).icon || "leaf" }
}
