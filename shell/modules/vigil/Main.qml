import QtQuick
import qs.core
import qs.kit
// Lit while the computer is kept awake.
Item { id: v; property var bar; property bool shown: App.vigil !== 0; width: 26; height: 26
    Icon { anchors.centerIn: parent; size: 26; name: "candle" }
    MouseArea { id: a; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: m => { if (m.button === Qt.LeftButton) App.vigil = 0; else { var q = v.bar.onScreen(v, m.x, 0); App.menu(q.x, q.y, App.vigilMenu()) } } }
    HoverTip { over: a.containsMouse; title: "Keeping watch"; text: (App.vigil < 0 ? "The screen will not lock or switch off by itself" : "Until " + Qt.formatDateTime(new Date(App.vigil), Config.s.clock24 ? "HH:mm" : "h:mm AP")) + ". Click to put the candle out" } }
