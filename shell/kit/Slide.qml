import QtQuick
import qs.core
Item {
    id: s
    property real value: 0; property real from: 0; property real to: 1; property color fill: Theme.accent
    signal moved(real v)
    implicitWidth: 180; implicitHeight: 24; activeFocusOnTab: true; opacity: enabled ? 1 : .4
    readonly property real frac: Math.max(0, Math.min(1, (value - from) / (to - from)))
    function nudge(d) { s.moved(Math.max(from, Math.min(to, value + d * (to - from) / 20))) }
    Surface { role: "field"; width: parent.width; height: 12; anchors.verticalCenter: parent.verticalCenter }
    Rectangle { x: 3; anchors.verticalCenter: parent.verticalCenter; width: (parent.width - 6) * s.frac; height: 6; radius: Theme.block ? 0 : 3; gradient: Gradient { GradientStop { position: 0; color: Qt.lighter(s.fill, 1.25) } GradientStop { position: 1; color: Qt.darker(s.fill, 1.3) } } }
    Item { x: (s.width - width) * s.frac; width: 22; height: 22; anchors.verticalCenter: parent.verticalCenter; scale: a.pressed ? 1.18 : a.containsMouse || s.activeFocus ? 1.1 : 1; Behavior on scale { NumberAnimation { duration: Theme.ms; easing.type: Easing.OutBack } }
        Image { visible: Theme.art; anchors.centerIn: parent; source: Theme.pic("knob") }
        Rectangle { visible: !Theme.art; anchors.centerIn: parent; width: Theme.block ? 12 : 18; height: Theme.block ? 20 : 18; radius: Theme.block ? 0 : 9; color: Theme.text; border { width: 3; color: s.fill } } }
    MouseArea { id: a; anchors.fill: parent; hoverEnabled: true; preventStealing: true; cursorShape: Qt.PointingHandCursor
        function go(x) { s.moved(s.from + Math.max(0, Math.min(1, (x - 11) / (width - 22))) * (s.to - s.from)) }
        onPressed: m => go(m.x); onPositionChanged: m => { if (pressed) go(m.x) }
        onWheel: w => { if (App.paged(s)) w.accepted = false; else s.nudge(w.angleDelta.y > 0 ? 1 : -1) } }
    Keys.onRightPressed: nudge(1)
    Keys.onLeftPressed: nudge(-1)
}
