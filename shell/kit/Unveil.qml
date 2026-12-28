import QtQuick
import qs.core
// Uncovers what is put inside, from one edge to the other, behind a line of light. Only while it runs is
// anything clipped. up: from the bottom; mid: from the middle outwards. The content must fill or sit at (pad, pad).
Item { id: u; property bool up: true; property bool mid: false; property real pad: 24; property real t: 1; property int ms: Theme.ms * 1.9
    default property alias inner: hold.data
    readonly property real seen: height * t
    function play() { if (Theme.ms) run.restart(); else t = 1 }
    NumberAnimation { id: run; target: u; property: "t"; from: 0; to: 1; duration: u.ms; easing.type: Easing.InOutQuad }
    Item { id: veil; clip: u.t < 1; width: parent.width; height: u.seen; y: u.mid ? (u.height - height) / 2 : u.up ? u.height - height : 0
        Item { id: hold; width: u.width; height: u.height; y: -veil.y } }
    component Edge: Item { width: u.width - u.pad * 2 + 24; x: u.pad - 12; height: 14; visible: u.t < 1; opacity: Math.min(1, u.t * 8) * Math.min(1, (1 - u.t) * 6)
        Rectangle { anchors { fill: parent } gradient: Gradient { GradientStop { position: 0; color: Qt.alpha(Theme.spell, 0) } GradientStop { position: .5; color: Qt.alpha(Theme.spell, .75) } GradientStop { position: 1; color: Qt.alpha(Theme.spell, 0) } } }
        Rectangle { width: parent.width; height: 2; anchors.verticalCenter: parent.verticalCenter; color: Qt.lighter(Theme.spell, 1.35) } }
    Edge { visible: u.t < 1 && (u.up || u.mid); y: veil.y - 7 }
    Edge { visible: u.t < 1 && (!u.up || u.mid); y: veil.y + veil.height - 7 }
}
