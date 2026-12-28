import QtQuick
import qs.core
import qs.kit

Column { id: v; property var w; spacing: 6
    readonly property var signs: ["start", "crystal", "orb", "portal", "staff", "hat", "dice", "shield", "compass", "lantern"]
    Heading { width: parent.width; text: "Start button" }
    Plate { width: parent.width; Flow { width: parent.width; spacing: 10
        Repeater { model: v.signs; Item { id: sb; required property string modelData; width: 52; height: 52; Slot { size: 52; name: sb.modelData; glow: w.s.startIcon === sb.modelData || sh.containsMouse } MouseArea { id: sh; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: w.s.startIcon = sb.modelData } } } } }
    Item { width: 1; height: 8 }
    Heading { width: parent.width; text: "Pinned programs"; note: "Drag them along the taskbar to change their order" }
    Plate { width: parent.width; Hint { visible: !w.s.panelPins.length; text: "None yet" }
        Flow { width: parent.width; spacing: 10; Repeater { model: w.s.panelPins.map(id => App.program(id)).filter(p => p); Rectangle { id: pp; required property var modelData; width: pr.width + 20; height: 42; radius: Theme.block ? 0 : Math.max(Theme.r, 5); color: Theme.raised
            Row { id: pr; x: 10; anchors.verticalCenter: parent.verticalCenter; spacing: 9; Icon { size: 26; name: pp.modelData.icon || "app"; img: pp.modelData.img || "" } Label { anchors.verticalCenter: parent.verticalCenter; text: pp.modelData.name } Label { anchors.verticalCenter: parent.verticalCenter; text: "✕"; add: -1; faint: !px.containsMouse; MouseArea { id: px; anchors { fill: parent; margins: -8 } hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Config.flip("panelPins", pp.modelData.id) } HoverTip { over: px.containsMouse; text: "Unpin" } } } } } }
        Hint { width: parent.width; text: "To pin something, right-click it in the start menu or on the taskbar." } }
    Item { width: 1; height: 8 }
    Heading { width: parent.width; text: "On the right side"; note: "Right-click the taskbar for the quick way" }
    Plate { width: parent.width; pad: 0; spacing: 0; Repeater { model: Registry.ofKind("panel"); Item { id: pi; required property var modelData; required property int index; width: parent.width; height: 60
        Rectangle { visible: pi.index > 0; x: 18; width: parent.width - 36; height: 1; color: Qt.alpha(Theme.edge, .2) } Rectangle { visible: pm.containsMouse; anchors { fill: parent; margins: 3 } radius: Theme.r * .7; color: Qt.alpha(Theme.spell, .08) }
        Icon { x: 18; size: 30; name: pi.modelData.icon; anchors.verticalCenter: parent.verticalCenter } Column { x: 64; width: parent.width - 150; anchors.verticalCenter: parent.verticalCenter; Label { text: pi.modelData.name } Hint { width: parent.width; wrapMode: Text.NoWrap; elide: Text.ElideRight; text: pi.modelData.hint || "" } }
        Switch { anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter } on: !w.s.panelOff.includes(pi.modelData.id); hot: pm.containsMouse } MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Config.flip("panelOff", pi.modelData.id) } } } }
}
