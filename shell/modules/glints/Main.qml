import QtQuick
import qs.core
import qs.kit
Item { property var bar; width: r.width; height: 26; property bool shown: Config.s.glintHunt
    Row { id: r; spacing: 4; anchors.verticalCenter: parent.verticalCenter; Icon { name: "glint"; size: 24; anchors.verticalCenter: parent.verticalCenter } Label { anchors.verticalCenter: parent.verticalCenter; text: Config.s.glints; color: Theme.accent; strong: true; add: 1 } }
    TapHandler { onTapped: App.launch("burrow") } HoverHandler { id: h; cursorShape: Qt.PointingHandCursor } HoverTip { over: h.hovered; title: "Glints"; text: "Spend them in " + Config.s.pipName + "'s burrow" }
}
