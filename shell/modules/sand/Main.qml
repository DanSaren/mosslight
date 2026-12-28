import QtQuick
import qs.core
import qs.kit
// The timer that ends next, on the taskbar.
Item { id: s; property var bar; property bool shown: !!Hours.next || Tales.out; width: r.width; height: 26
    Row { id: r; spacing: 5; anchors.verticalCenter: parent.verticalCenter; Icon { visible: Tales.out; size: 24; name: "compass"; anchors.verticalCenter: parent.verticalCenter; SequentialAnimation on rotation { running: Tales.back && Theme.ms > 0; loops: 6; NumberAnimation { to: 14; duration: 160 } NumberAnimation { to: -14; duration: 260 } NumberAnimation { to: 0; duration: 160 } PauseAnimation { duration: 900 } } } Icon { visible: !!Hours.next; size: 24; name: "hourglass"; anchors.verticalCenter: parent.verticalCenter } Label { visible: !!Hours.next; anchors.verticalCenter: parent.verticalCenter; strong: true; font.features: ({ tnum: 1 }); text: Hours.next ? Hours.text(Hours.left(Hours.next)) : "" } }
    MouseArea { id: a; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: m => App.launch(Tales.out && (!Hours.next || m.x < 26) ? "expeditions" : "hours") }
    HoverTip { over: a.containsMouse; title: Hours.next ? Hours.next.name || "Timer" : Tales.nameOf(Tales.trip.who); text: Tales.out ? (Tales.back ? "Home from the expedition. Click to see" : Tales.nameOf(Tales.trip.who) + " is " + Math.round(Tales.gone * 100) + "% of the way through the expedition") : "Click for all timers" } }
