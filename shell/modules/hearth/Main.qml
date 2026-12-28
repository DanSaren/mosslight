import Quickshell
import Quickshell.Services.Mpris
import QtQuick
import qs.core
import qs.kit

// The Hearth: calendar, quests, focus campfire, ambience and whatever is playing.
FocusScope {
    id: h
    implicitWidth: 448; implicitHeight: Math.min(col.height + 48, 900)
    property int off: 0
    readonly property var now: new Date()
    readonly property var first: new Date(now.getFullYear(), now.getMonth() + off, 1)
    readonly property int lead: (first.getDay() + 6) % 7
    readonly property int days: new Date(first.getFullYear(), first.getMonth() + 1, 0).getDate()
    readonly property var player: Mpris.players.values.find(p => p.isPlaying) || Mpris.players.values[0] || null
    component T1: Label {}
    component Card: Rectangle { width: col.width; radius: Theme.block ? 0 : Math.max(Theme.r, 6); color: Qt.alpha(Theme.bg, .42); border { width: 1; color: Qt.alpha(Theme.edge, .22) } }
    Frame { anchors.fill: parent }
    Scroll { target: hf }
    Flickable { id: hf; anchors { fill: parent; margins: 24; rightMargin: 30 } contentHeight: col.height; clip: true; boundsBehavior: Flickable.StopAtBounds
        Column { id: col; width: parent.width; spacing: 14
            Item { width: parent.width; height: 54
                Title { px: Config.s.heroName.length > 7 ? 2 : 3; text: { var q = h.now.getHours(), g = q < 5 ? "Still up" : q < 12 ? "Good morning" : q < 18 ? "Good afternoon" : "Good evening"; return g + (Config.s.heroName ? ", " + Config.s.heroName : "") } }
                T1 { y: 31; color: Theme.dim; text: Qt.formatDate(h.now, "dddd d MMMM") } Icon { name: "flame"; size: 40; anchors.right: parent.right } }
            Card { visible: Config.s.levels; height: 58; Icon { x: 14; anchors.verticalCenter: parent.verticalCenter; name: "trophy"; size: 30 } T1 { x: 56; y: 9; font.weight: Font.Bold; text: "Level " + Journal.level + " " + Journal.rank } Rectangle { x: 56; y: 34; width: parent.width - 72; height: 9; radius: 3; color: Theme.bg; border { width: 1; color: Theme.edge } Rectangle { x: 1; y: 1; height: 7; radius: parent.radius; width: (parent.width - 2) * Journal.progress; color: Theme.accent2 } } }
            Card { height: cal.height + 24
                Column { id: cal; x: 14; y: 12; width: parent.width - 28; spacing: 6
                    Row { width: parent.width; T1 { width: parent.width - 76; height: 30; verticalAlignment: Text.AlignVCenter; font.weight: Font.Bold; text: Qt.formatDate(h.first, "MMMM yyyy") } Btn { width: 34; height: 30; flat: true; text: "‹"; onClicked: h.off-- } Item { width: 8; height: 1 } Btn { width: 34; height: 30; flat: true; text: "›"; onClicked: h.off++ } }
                    Grid { columns: 7; Repeater { model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]; T1 { required property string modelData; width: cal.width / 7; horizontalAlignment: Text.AlignHCenter; text: modelData; color: Theme.dim; font.pixelSize: Theme.fs - 3 } }
                        Repeater { model: Math.ceil((h.lead + h.days) / 7) * 7; Rectangle { id: dd; required property int index; readonly property int d: index - h.lead + 1; readonly property bool today: h.off === 0 && d === h.now.getDate(); width: cal.width / 7; height: 30; radius: Math.min(14, Theme.r); color: today ? Theme.accent : "transparent"; T1 { anchors.centerIn: parent; text: parent.d > 0 && parent.d <= h.days ? parent.d : ""; color: parent.today ? Theme.bg : parent.index % 7 > 4 ? Theme.dim : Theme.text; font.weight: parent.today ? Font.Black : Font.Medium } } } } } }
            Card { height: qs.height + 24
                Column { id: qs; x: 14; y: 12; width: parent.width - 28; spacing: 6
                    Row { spacing: 8; Icon { name: "quest"; size: 22 } T1 { text: "Quests"; font.weight: Font.Bold } T1 { color: Theme.dim; text: Journal.d.quests.filter(q => q.done).length + " of " + Journal.d.quests.length } }
                    Repeater { model: Journal.d.quests; Rectangle { id: qr; required property var modelData; required property int index; width: qs.width; height: 32; radius: Theme.r * .6; color: qa.containsMouse ? Theme.raised : "transparent"
                        Rectangle { x: 6; anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; radius: Theme.block ? 0 : 9; color: qr.modelData.done ? Theme.accent2 : "transparent"; border { width: 2; color: qr.modelData.done ? Theme.accent2 : Theme.edge } }
                        T1 { x: 34; width: parent.width - 66; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; text: qr.modelData.t; color: qr.modelData.done ? Theme.dim : Theme.text; font.strikeout: qr.modelData.done }
                        MouseArea { id: qa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Journal.toggleQuest(qr.index) }
                        Btn { visible: qa.containsMouse || hovered; readonly property bool hovered: qh.hovered; HoverHandler { id: qh } flat: true; width: 28; height: 28; anchors { right: parent.right; rightMargin: 2; verticalCenter: parent.verticalCenter } text: "✕"; onClicked: Journal.dropQuest(qr.index) } } }
                    Field { id: qf; width: parent.width; hint: "New quest, then Enter"; focus: true; input.focus: true; input.maximumLength: 120; onAccepted: { Journal.addQuest(text); text = "" } } } }
            Card { height: 74
                Icon { x: 14; anchors.verticalCenter: parent.verticalCenter; name: "hourglass"; size: 34 }
                Column { x: 60; anchors.verticalCenter: parent.verticalCenter; T1 { font { weight: Font.Bold; pixelSize: Journal.focusLeft ? 22 : Theme.fs } text: Journal.focusLeft ? Math.floor(Journal.focusLeft / 60) + ":" + String(Journal.focusLeft % 60).padStart(2, "0") : "Focus by the fire" } T1 { color: Theme.dim; font.pixelSize: Theme.fs - 1; text: Journal.focusLeft ? Friends.mainName + " is keeping watch" : Config.s.focusMinutes + " minutes, earns 2 glints" } }
                Row { anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } spacing: 6; Btn { text: Journal.focusing ? "Pause" : Journal.focusLeft ? "Go on" : "Begin"; on: Journal.focusing; onClicked: Journal.focusing ? Journal.focusing = false : Journal.startFocus() } Btn { visible: Journal.focusLeft > 0; text: "End"; onClicked: Journal.stopFocus() } } }
            Card { height: 92
                Row { x: 14; y: 12; spacing: 10; Btn { width: 128; icon: "leaf"; text: "Ambience"; on: Config.s.ambience; onClicked: Config.s.ambience = !Config.s.ambience } Slide { width: 190; anchors.verticalCenter: parent.verticalCenter; from: 0; to: 100; value: Config.s.ambienceVolume; onMoved: v => Config.s.ambienceVolume = Math.round(v) } }
                Row { x: 14; y: 50; spacing: 10; Btn { width: 128; icon: "note"; text: "Music"; on: Config.s.melody; onClicked: Config.s.melody = !Config.s.melody } Slide { width: 190; anchors.verticalCenter: parent.verticalCenter; from: 0; to: 100; value: Config.s.melodyVolume; onMoved: v => Config.s.melodyVolume = Math.round(v) } } }
            Card { visible: !!h.player; height: 70
                Column { x: 14; width: parent.width - 170; anchors.verticalCenter: parent.verticalCenter; T1 { width: parent.width; elide: Text.ElideRight; font.weight: Font.Bold; text: h.player ? h.player.trackTitle || h.player.identity : "" } T1 { width: parent.width; elide: Text.ElideRight; color: Theme.dim; text: h.player ? h.player.trackArtist || "" : "" } }
                Row { anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } spacing: 4; Btn { flat: true; text: "‹‹"; onClicked: h.player.previous() } Btn { text: h.player && h.player.isPlaying ? "Pause" : "Play"; onClicked: h.player.togglePlaying() } Btn { flat: true; text: "››"; onClicked: h.player.next() } } }
        } }
}
