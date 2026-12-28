import QtQuick
import qs.core
import qs.kit

Column { id: v; property var w; spacing: 6
    readonly property var here: Friends.all.filter(f => Friends.isHere(f.id))
    Heading { width: parent.width; text: "Living here"; note: v.here.length + " of at most 4"; Btn { icon: "plus"; text: "Invite"; onClicked: w.pane = all } }
    Plate { width: parent.width; Flow { width: parent.width; spacing: 20
        Repeater { model: v.here; Row { id: cf; required property var modelData; spacing: 12; Slot { size: 62; name: cf.modelData.icon; glow: Friends.main.id === cf.modelData.id } Column { anchors.verticalCenter: parent.verticalCenter; Label { text: Friends.name(cf.modelData); strong: true } Hint { text: (cf.modelData.species || "") + (Friends.main.id === cf.modelData.id ? ", leads" : "") } } } } }
        Btn { icon: Friends.main.icon; iconSize: 24; height: 38; text: "Names, clothes and more in the burrow"; onClicked: App.launch("burrow") } }
    Component { id: all; Gallery { title: "Companions"; note: "Up to four can live here together"; cell: 190; tall: 176; onWord: "Lives here"; items: Friends.all.map(f => ({ id: f.id, icon: f.icon, name: Friends.name(f), hint: f.species || "", words: f.hint, mine: f.mine })); isOn: f => Friends.isHere(f.id); filters: [["Living here", f => Friends.isHere(f.id)], ["Yours", f => f.mine]]
        onChosen: f => { if (!(Friends.isHere(f.id) && Friends.chosen.length < 2)) Friends.toggle(f.id) } } }
}
