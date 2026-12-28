import Quickshell.WindowManager
import QtQuick
import qs.core
import qs.kit

Row { id: r; property var bar; spacing: 4; property bool shown: Config.s.workspaces > 1 && sets.length > 0
    readonly property var sets: WindowManager.windowsets
    function go(d) { var i = sets.findIndex(s => s.active); sets[(i + d + sets.length) % sets.length].activate() }
    Repeater { model: r.sets
        Item { id: ws; required property var modelData; required property int index; width: 26; height: 26
            Surface { anchors.fill: parent; role: "btn"; shadow: false; look: ws.modelData.active ? "on" : wa.containsMouse ? "hover" : "" }
            Label { anchors.centerIn: parent; text: ws.index + 1; strong: true; add: -1; opacity: ws.modelData.active || wa.containsMouse ? 1 : .85 }
            MouseArea { id: wa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton; onWheel: w => r.go(w.angleDelta.y > 0 ? -1 : 1)
                onClicked: m => { if (m.button === Qt.LeftButton) ws.modelData.activate(); else { var q = r.bar.onScreen(ws, m.x, 0); App.menu(q.x, q.y, [{ t: "Go to " + (ws.modelData.name || ws.index + 1), icon: "door", f: () => ws.modelData.activate() }, { t: "Add a workspace", icon: "plus", off: Config.s.workspaces >= 6, f: () => Config.s.workspaces++ }, { t: "Remove the last one", icon: "sword", off: Config.s.workspaces <= 1, f: () => Config.s.workspaces-- }]) } } }
            HoverTip { over: wa.containsMouse; title: ws.modelData.name || ""; text: Config.pretty(Config.keyFor("ws" + (ws.index + 1))) } } }
}
