import Quickshell
import QtQuick
import qs.core
import qs.kit
// Your portrait with health, mana and the way to the next level, as heroes have in the corner of their eye.
Item { implicitWidth: 330; implicitHeight: 112
    component Bar: Item { id: b; property real v; property color a; property color deep; property string t; property string tip; width: 214; height: 20
        Surface { anchors.fill: parent; role: "field"; shadow: false } Rectangle { x: 3; y: 3; height: parent.height - 6; width: Math.max(0, (parent.width - 6) * Math.min(1, b.v)); radius: Theme.block ? 0 : 2; gradient: Gradient { GradientStop { position: 0; color: Qt.lighter(b.a, 1.25) } GradientStop { position: .5; color: b.a } GradientStop { position: 1; color: b.deep } } Behavior on width { NumberAnimation { duration: Theme.ms * 3; easing.type: Easing.OutCubic } } }
        Text { anchors.centerIn: parent; text: b.t; color: "#ffffff"; style: Text.Outline; styleColor: "#0a0810"; font { family: Theme.font; pixelSize: Theme.fs - 2; weight: Font.Bold } } HoverHandler { id: h } HoverTip { over: h.hovered; text: b.tip } TapHandler { onTapped: App.launch("tasks") } }
    Surface { role: "tip"; anchors { fill: parent; leftMargin: 44; topMargin: 6; bottomMargin: 6 } shadow: true }
    Slot { size: 92; y: 10; name: ({ mage: "hat", knight: "shield", ranger: "leaf", druid: "sprout", rogue: "key", bard: "note" })[Journal.d.calling] || "hat"; glow: hv.hovered; HoverHandler { id: hv; cursorShape: Qt.PointingHandCursor } TapHandler { onTapped: App.launch("hero") } }
    Rectangle { x: 68; y: 82; width: 30; height: 22; radius: Theme.block ? 0 : 11; color: Theme.bg; border { width: 2; color: Theme.accent } Label { anchors.centerIn: parent; text: Journal.level; strong: true; add: -1; color: Theme.accent } }
    Label { x: 104; y: 13; width: 214; elide: Text.ElideRight; strong: true; text: Config.s.heroName || "Traveller" }
    Bar { x: 104; y: 35; v: 1 - App.stat.cpu / 100; a: "#d8403a"; deep: "#7a1512"; t: Math.round(100 - App.stat.cpu) + "%"; tip: "Health: how much of the processor is free" }
    Bar { x: 104; y: 58; v: 1 - App.stat.memUsed / Math.max(1, App.stat.memTotal); a: "#3f7be0"; deep: "#143a86"; t: Files.size(App.stat.memTotal - App.stat.memUsed); tip: "Mana: free memory" }
    Bar { x: 104; y: 81; height: 14; v: Journal.progress; a: Theme.spell; deep: Qt.darker(Theme.spell, 2); t: ""; tip: Math.round(Journal.progress * 100) + "% of the way to level " + (Journal.level + 1) } }
