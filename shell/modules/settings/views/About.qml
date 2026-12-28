import Quickshell
import Quickshell.Io
import QtQuick
import qs.core
import qs.kit

Column { property var w; id: ab; spacing: 12; property var facts: []
    Process { running: true; command: [App.bin + "mosslight-about"]; stdout: StdioCollector { onStreamFinished: ab.facts = text.split("\n").filter(x => x).map(x => x.split("\t")) } }
    Plate { width: parent.width; pad: 24; Row { spacing: 24; Slot { size: 110; name: "orb"; glow: true } Column { anchors.verticalCenter: parent.verticalCenter; Title { text: "Mosslight"; px: 4 } Label { text: Theme.skin.name + ", in " + Theme.worldNow.name; faint: true } Label { visible: w.s.levels; text: (w.s.heroName || "Traveller") + ", level " + Journal.level + " " + Journal.rank } } } }
        Plate { width: parent.width; Repeater { model: ab.facts; Row { required property var modelData; Label { width: 180; text: modelData[0]; faint: true } Label { width: w.wide - 220; wrapMode: Text.Wrap; text: modelData[1] || "" } } } }
    Flow { width: parent.width; spacing: 8; Btn { icon: "copy"; text: "Copy"; onClicked: Quickshell.clipboardText = ab.facts.map(f => f.join(": ")).join("\n") } Btn { icon: "pulse"; text: "Task Manager"; onClicked: App.launch("tasks") } Btn { icon: "book"; text: "Chronicle"; onClicked: App.launch("chronicle") } Btn { icon: "potion"; text: "Update the system"; onClicked: App.terminal(["sh", "-c", "sudo pacman -Syu; echo; read -p 'Press Enter to close'"]) } } }
