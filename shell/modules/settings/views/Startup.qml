import Quickshell
import QtQuick
import qs.core
import qs.kit

Column { id: v; property var w; spacing: 6
    function add(n, c) { w.s.startup = w.s.startup.concat([{ name: n, cmd: c, on: true }]) }
    readonly property var programs: Registry.ofKind("app").filter(m => !m.hidden).map(m => ({ id: m.id, name: m.name, hint: m.hint, icon: m.icon, own: true, cmd: "'" + App.bin + "mosslight-ipc' launch " + m.id }))
        .concat(DesktopEntries.applications.values.filter(e => !e.noDisplay && !/quickshell|foot|Xwayland/i.test(e.id)).map(e => ({ id: "app:" + e.id, name: e.name, hint: e.comment || e.genericName, img: e.icon, cmd: e.command.map(a => "'" + a.replace(/'/g, "'\\''") + "'").join(" ") }))).sort((a, b) => a.name.localeCompare(b.name))
    Heading { width: parent.width; text: "At every login"; Btn { icon: "plus"; text: "Add a program"; on: true; onClicked: w.pane = all } }
    Plate { width: parent.width; pad: 0; spacing: 0
        Column { visible: !w.s.startup.length; width: parent.width; topPadding: 26; bottomPadding: 26; spacing: 8; Icon { anchors.horizontalCenter: parent.horizontalCenter; name: "door"; size: 48; faded: true } Hint { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: "Nothing starts by itself yet" } }
        Repeater { model: w.s.startup; Item { id: se; required property var modelData; required property int index; width: parent.width; height: 62
            Rectangle { visible: se.index > 0; x: 18; width: parent.width - 36; height: 1; color: Qt.alpha(Theme.edge, .2) }
            Check { x: 18; width: parent.width - 140; anchors.verticalCenter: parent.verticalCenter; text: se.modelData.name; hint: se.modelData.cmd; on: !!se.modelData.on; onToggled: q => { var a = JSON.parse(JSON.stringify(w.s.startup)); a[se.index].on = q; w.s.startup = a } }
            Btn { text: "Remove"; anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } onClicked: w.s.startup = w.s.startup.filter((x, i) => i !== se.index) } } } }
    Item { width: 1; height: 8 }
    Heading { width: parent.width; text: "A command of your own" }
    Row { spacing: 8; Field { id: sf; width: Math.min(420, v.width - 80); height: 36; icon: "tablet"; hint: "For example: syncthing --no-browser"; onAccepted: sa.clicked() } Btn { id: sa; height: 36; text: "Add"; enabled: sf.text.trim() !== ""; onClicked: { var c = sf.text.trim(); if (c) v.add(c.split(/\s+/)[0].split("/").pop(), c); sf.text = "" } } }
    Component { id: all; Gallery { title: "Programs"; cell: 180; tall: 158; onWord: "Starts"; items: v.programs; isOn: p => w.s.startup.some(x => x.cmd === p.cmd); filters: [["Mosslight's own", p => p.own], ["Installed", p => !p.own]]; onChosen: p => { if (isOn(p)) w.s.startup = w.s.startup.filter(x => x.cmd !== p.cmd); else v.add(p.name, p.cmd) } } }
}
