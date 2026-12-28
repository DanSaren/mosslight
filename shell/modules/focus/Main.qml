import QtQuick
import qs.core
import qs.kit

Row { property var bar; spacing: 4; property bool shown: Journal.focusLeft > 0
    Icon { name: "flame"; size: 24; anchors.verticalCenter: parent.verticalCenter; faded: !Journal.focusing }
    Label { anchors.verticalCenter: parent.verticalCenter; text: Math.ceil(Journal.focusLeft / 60) + "m"; strong: true }
    TapHandler { onTapped: App.toggle("hearth") } HoverHandler { cursorShape: Qt.PointingHandCursor }
}
