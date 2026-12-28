import QtQuick
import Quickshell
import qs.core
// An inventory slot with an item in it. "glow" lights it up, like something worth picking up.
Item { id: s; property alias name: ic.name; property alias img: ic.img; property int size: 56; property bool glow: false; property bool pressed: false
    width: size; height: size
    Image { anchors.centerIn: parent; width: s.size * 1.7; height: width; visible: opacity > 0; opacity: s.glow && Theme.ms ? .55 : 0; source: Quickshell.shellDir + "/scene/sprites/" + Theme.school.glow + ".png"; Behavior on opacity { NumberAnimation { duration: Theme.ms } } }
    Surface { role: "slot"; anchors.fill: parent; shadow: false; line: s.glow ? Theme.accent : Theme.edge }
    Rectangle { anchors { fill: parent; margins: 3 } radius: Theme.r * .5; color: "transparent"; border { width: s.glow ? 1.5 : 0; color: Theme.spell } visible: s.glow }
    Icon { id: ic; size: Math.round(s.size * .74); anchors.centerIn: parent; anchors.verticalCenterOffset: s.pressed ? 2 : 0; scale: s.pressed ? .92 : s.glow ? 1.07 : 1; Behavior on scale { NumberAnimation { duration: Theme.ms; easing.type: Easing.OutBack } } } }
