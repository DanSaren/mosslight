import QtQuick
import qs.core
// A slider over a band of colours: stops are what it runs through, value goes from 0 to 1.
Item { id: s; property var stops: ["#000000", "#ffffff"]; property real value: 0; signal moved(real v); signal done
    implicitWidth: 240; implicitHeight: 26; activeFocusOnTab: true
    Rectangle { anchors { fill: parent; topMargin: 5; bottomMargin: 5 } radius: Theme.block ? 0 : 8; border { width: 1; color: s.activeFocus ? Theme.accent : Qt.alpha(Theme.edge, .8) }
        gradient: Gradient { orientation: Gradient.Horizontal
            GradientStop { position: 0; color: s.stops[0] } GradientStop { position: .1667; color: s.at(1 / 6) } GradientStop { position: .3333; color: s.at(2 / 6) } GradientStop { position: .5; color: s.at(3 / 6) } GradientStop { position: .6667; color: s.at(4 / 6) } GradientStop { position: .8333; color: s.at(5 / 6) } GradientStop { position: 1; color: s.stops[s.stops.length - 1] } } }
    function at(t) { var p = t * (stops.length - 1), i = Math.min(stops.length - 2, Math.floor(p)), f = p - i, a = Qt.color(stops[i]), b = Qt.color(stops[i + 1]); return Qt.rgba(a.r + (b.r - a.r) * f, a.g + (b.g - a.g) * f, a.b + (b.b - a.b) * f, 1) }
    Rectangle { x: (s.width - width) * Math.max(0, Math.min(1, s.value)); anchors.verticalCenter: parent.verticalCenter; width: 14; height: 26; radius: Theme.block ? 0 : 7; color: s.at(Math.max(0, Math.min(1, s.value))); border { width: 3; color: "#ffffff" } Rectangle { anchors { fill: parent; margins: -1 } radius: parent.radius + 1; color: "transparent"; border { width: 1; color: "#80000000" } } }
    MouseArea { id: a; anchors.fill: parent; hoverEnabled: true; preventStealing: true; cursorShape: Qt.PointingHandCursor; function go(x) { s.moved(Math.max(0, Math.min(1, (x - 7) / (width - 14)))) }
        onPressed: m => go(m.x); onPositionChanged: m => { if (pressed) go(m.x) } onReleased: s.done(); onWheel: w => { if (App.paged(s)) { w.accepted = false; return } s.moved(Math.max(0, Math.min(1, s.value + (w.angleDelta.y > 0 ? .02 : -.02)))); s.done() } }
    Keys.onRightPressed: { moved(Math.min(1, value + .01)); done() }
    Keys.onLeftPressed: { moved(Math.max(0, value - .01)); done() }
}
