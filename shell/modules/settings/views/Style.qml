import QtQuick
import qs.core
import qs.kit

Column { id: v; property var w; spacing: 18
    readonly property var skin: Theme.skin
    readonly property var tint: Registry.find(Registry.worlds, w.s.palette)
    Hero { width: parent.width; over: v.skin.mine ? "A style of your own" : "Drawn in the style of"; title: v.skin.name; hint: v.skin.blurb || ""; picture: StylePic { look: v.skin; large: true }
        onStep: d => { var l = Registry.styles, i = l.findIndex(x => x.id === v.skin.id); w.s.style = l[(i + d + l.length) % l.length].id }
        Btn { height: 38; icon: "brush"; text: v.skin.mine ? "Change or rename" : "Design my own"; onClicked: App.launch("atelier", v.skin.mine ? undefined : "new") }
        Btn { height: 38; icon: "palette"; text: "All " + Registry.styles.length + " styles"; onClicked: w.pane = all } }
    Plate { visible: !Theme.ownColors; width: parent.width
        Item { width: parent.width; height: 38; Column { anchors.verticalCenter: parent.verticalCenter; Label { text: "Colours" } Hint { text: v.tint ? "Those of " + v.tint.name : "Those of the world you are in" } }
            Row { anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 6; Repeater { model: [Theme.raised, Theme.edge, Theme.accent, Theme.accent2, Theme.danger]; Rectangle { required property var modelData; width: 22; height: 22; radius: Theme.block ? 0 : 11; anchors.verticalCenter: parent.verticalCenter; color: modelData } } Item { width: 6; height: 1 } Btn { text: "Change"; onClicked: w.pane = colours } } } }
    Component { id: all; Gallery { title: "Styles"; bare: true; cell: 270; tall: 132; items: Registry.styles.map(x => Object.assign({ hint: x.blurb, words: x.magic + " " + x.scene }, x)); isOn: x => v.skin.id === x.id
        filters: [["Yours", x => x.mine], ["Carved", x => x.surface === "art"], ["Smooth", x => x.surface === "round"], ["Pixels", x => x.surface === "block"], ["Bright", x => x.light]]
        picture: StylePic { look: parent ? parent.entry : ({}) }
        onChosen: x => w.s.style = x.id
        Btn { height: 36; icon: "brush"; text: "Workshop"; onClicked: App.launch("atelier") } } }
    Component { id: colours; Gallery { title: "Colours"; cell: 210; tall: 124; items: [{ id: "world", name: "Match the world", hint: "They change as you travel", palette: Theme.worldNow.palette }].concat(Registry.worlds.map(x => ({ id: x.id, name: x.name, hint: "", palette: x.palette }))); isOn: x => w.s.palette === x.id
        picture: Rectangle { id: sw; readonly property var q: parent && parent.entry.palette ? parent.entry.palette : Theme.p; color: q.panel; Row { anchors.centerIn: parent; spacing: 5; Repeater { model: [sw.q.raised, sw.q.edge, sw.q.accent, sw.q.accent2, sw.q.danger]; Rectangle { required property var modelData; width: 22; height: 22; radius: Theme.block ? 0 : 11; color: modelData } } } }
        onChosen: x => w.s.palette = x.id } }
}
