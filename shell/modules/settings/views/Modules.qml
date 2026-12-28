import Quickshell
import QtQuick
import qs.core
import qs.kit

Column { id: v; property var w; spacing: 18
    readonly property var kinds: [["Programs", "app", "app"], ["Overlays", "overlay", "windows"], ["On the taskbar", "panel", "taskbar"], ["Widgets", "widget", "puzzle"], ["In the background", "", "cogs"]]
    readonly property var parts: Registry.modules.map(m => Object.assign({ sort: kinds.some(k => k[1] === m.kind) ? m.kind : "" }, m)).concat(Registry.styles.map(s => ({ id: s.id, name: s.name, hint: s.blurb, icon: "palette", dir: s.dir, mine: s.mine, sort: "style" })), Registry.worlds.map(s => ({ id: s.id, name: s.name, hint: s.blurb, icon: "globe", dir: s.dir, mine: s.mine, sort: "world" })), Friends.all.map(s => ({ id: s.id, name: s.name, hint: s.species, icon: s.icon, dir: s.dir, mine: s.mine, sort: "friend" })))
    readonly property var tiles: [["Yours", null, "crown"], ["Styles", "style", "palette"], ["Worlds", "world", "globe"], ["Companions", "friend", "fox"]].concat(kinds)
    property int first: 0
    function of(k) { return parts.filter(p => k === null ? p.mine : p.sort === k) }
    Hint { width: parent.width; text: "Everything here is a folder that was found, not something wired in. Put your own in ~/.config/mosslight and it joins the rest." }
    Repeater { model: Registry.problems; Hint { required property var modelData; width: v.width; color: Theme.alarm; text: modelData.path + ": " + modelData.why } }
    Grid { id: gr; width: parent.width; columns: Math.max(1, Math.floor(width / 220)); spacing: 10
        Repeater { model: v.tiles; Rectangle { id: t; required property var modelData; readonly property int n: v.of(modelData[1]).length; width: (gr.width - (gr.columns - 1) * 10) / gr.columns; height: 72; radius: Theme.block ? 0 : Math.max(Theme.r, 5); color: ta.containsMouse && n ? Theme.raised : Qt.alpha(Theme.panel, .7); opacity: n ? 1 : .55; border { width: 1; color: Qt.alpha(Theme.edge, ta.containsMouse && n ? .8 : .3) }
            Icon { x: 16; anchors.verticalCenter: parent.verticalCenter; size: 36; name: t.modelData[2] } Column { x: 66; anchors.verticalCenter: parent.verticalCenter; Label { text: t.modelData[0]; strong: true } Hint { text: t.n || "None yet" } }
            MouseArea { id: ta; anchors.fill: parent; enabled: t.n > 0; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { v.kind = t.modelData; w.pane = all } } } } }
    property var kind: tiles[0]
    Flow { width: parent.width; spacing: 8; Btn { height: 38; icon: "folder"; text: "My folder"; onClicked: { App.run(["mkdir", "-p", App.home + "/.config/mosslight/modules"]); App.openFiles(App.home + "/.config/mosslight") } } Btn { height: 38; icon: "book"; text: "How to make one"; onClicked: App.openText(Quickshell.shellDir + "/../MODULES.md") } Btn { height: 38; icon: "refresh"; text: "Look again"; onClicked: Registry.rescan() } }
    Component { id: all; Gallery { title: v.kind[0]; cell: 190; tall: 164; onWord: "Yours"; items: v.of(v.kind[1]); isOn: m => !!m.mine; onChosen: m => App.openFiles(m.dir); Hint { anchors.verticalCenter: parent.verticalCenter; text: "Click one to open its folder" } } }
}
