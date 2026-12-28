import Quickshell
import QtQuick
import qs.core
import qs.kit
// The character sheet: a calling, what you are good at by what you do, and what you have to show for it.
FloatingWindow {
    id: w
    property var ctx
    title: "Character sheet"; implicitWidth: 900; implicitHeight: 660; minimumSize: Qt.size(760, 540); color: Theme.bg
    onVisibleChanged: if (!visible) App.closed(ctx)
    readonly property var j: Journal.d
    readonly property var callings: [["mage", "Mage", "hat", "Reads the footnotes first"], ["knight", "Knight", "shield", "Finishes what was promised"], ["ranger", "Ranger", "leaf", "Knows a way round"], ["druid", "Druid", "sprout", "On good terms with moss"], ["rogue", "Rogue", "key", "Finds the door you forgot"], ["bard", "Bard", "note", "Has a song about this"]]
    readonly property var me: callings.find(c => c[0] === j.calling) || null
    function grade(v, k) { return Math.min(20, 1 + Math.floor(Math.sqrt(v * k))) }
    readonly property int opened: Object.values(j.uses).reduce((a, b) => a + b, 0)
    readonly property var gifts: [["Valour", "sword", grade(j.questsDone, 3), j.questsDone + " quests finished"], ["Wisdom", "book", grade(j.focusDone, 7), j.focusDone + " fires kept"], ["Kindness", "heart", grade(j.pets, .6), j.pets + " pats given"], ["Luck", "glint", grade(j.glintsFound, .8), j.glintsFound + " glints found"], ["Wanderlust", "globe", grade(j.seen.length * 2 + j.trips * 3, 1.6), j.seen.length + " worlds seen, " + j.trips + " expeditions"], ["Craft", "hammer", grade(opened, .12), opened + " programs opened"], ["Cunning", "dice", grade(j.gamesWon, 5), j.gamesWon + " games won"], ["Green fingers", "sprout", grade((j.garden || {}).blooms || 0, 14), ((j.garden || {}).blooms || 0) + " flowers grown"]]
    Item { anchors { fill: parent; margins: 24 }
        Slot { id: face; size: 128; name: w.me ? w.me[2] : "hat"; glow: true }
        Title { x: 150; y: 4; px: 4; text: Config.s.heroName || "Traveller" } Label { x: 150; y: 48; add: 2; text: "Level " + Journal.level + " " + Journal.rank + (w.me ? ", " + w.me[1] : "") } Label { x: 150; y: 72; faint: true; text: w.me ? w.me[3] : "No calling yet. Choose one below" }
        Item { x: 150; y: 100; width: 420; height: 22; Surface { role: "field"; anchors.fill: parent } Rectangle { x: 3; y: 3; height: 16; width: (parent.width - 6) * Journal.progress; color: Theme.spell } Label { anchors.centerIn: parent; add: -2; strong: true; color: "#fff"; style: Text.Outline; styleColor: "#101018"; text: Journal.d.xp + " of " + 30 * Math.pow(Journal.level, 2) + " experience" } }
        Column { anchors.right: parent.right; spacing: 8; Btn { width: 170; icon: "compass"; text: "Expeditions"; onClicked: App.launch("expeditions") } Btn { width: 170; icon: "trophy"; text: "Deeds " + w.j.deeds.length + "/" + Journal.deedList.length; onClicked: App.launch("burrow", "deeds") } Btn { width: 170; icon: "dice"; text: "Tavern"; onClicked: App.launch("tavern") } }
        Rule { y: 146; width: parent.width }
        Flickable { id: fl; y: 172; width: parent.width - 16; height: parent.height - y; contentHeight: col.height; clip: true; boundsBehavior: Flickable.StopAtBounds
            Column { id: col; width: parent.width; spacing: 12
                Flow { width: parent.width; spacing: 10; Repeater { model: w.gifts; Item { id: gi; required property var modelData; width: (col.width - 10) / 2; height: 60; Surface { anchors.fill: parent; role: "tip"; shadow: false } Icon { x: 12; anchors.verticalCenter: parent.verticalCenter; size: 36; name: gi.modelData[1] } Label { x: 60; y: 9; strong: true; text: gi.modelData[0] } Label { anchors { right: parent.right; rightMargin: 14 } y: 6; add: 5; strong: true; color: Theme.accent; text: gi.modelData[2] }
                    Rectangle { x: 60; y: 35; width: parent.width - 74; height: 6; radius: 3; color: Theme.bg; Rectangle { height: 6; radius: 3; width: parent.width * gi.modelData[2] / 20; color: Theme.accent2 } } HoverHandler { id: gh } HoverTip { over: gh.hovered; text: gi.modelData[3] } } } }
                Label { text: w.me ? "Your calling" : "Choose a calling"; strong: true; color: Theme.accent; topPadding: 4 }
                Flow { width: parent.width; spacing: 10; Repeater { model: w.callings; Item { id: ca; required property var modelData; readonly property bool on: w.j.calling === modelData[0]; width: (col.width - 20) / 3; height: 78; Surface { anchors.fill: parent; role: "tip"; shadow: false } Rectangle { visible: ca.on || cm.containsMouse; anchors.fill: parent; color: Qt.alpha(Theme.spell, ca.on ? .18 : .08); border { width: ca.on ? 2 : 1; color: Theme.spell } } Icon { x: 14; anchors.verticalCenter: parent.verticalCenter; size: 44; name: ca.modelData[2] } Label { x: 70; y: 15; strong: true; add: 1; text: ca.modelData[1] } Label { x: 70; y: 40; width: parent.width - 78; elide: Text.ElideRight; faint: true; add: -2; text: ca.modelData[3] } MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { if (!ca.on) App.blip("done"); Journal.d.calling = ca.modelData[0] } } } } } } }
        Scroll { target: fl } }
}
