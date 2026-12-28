import QtQuick
import qs.core
Item {
    id: c
    property string text; property string hint; property bool on
    signal toggled(bool v)
    implicitHeight: hint ? 46 : 32; implicitWidth: 420; activeFocusOnTab: true
    Surface { id: tr; width: 46; height: 24; role: "field"; look: c.activeFocus || a.containsMouse ? "on" : ""; anchors.verticalCenter: parent.verticalCenter
        Rectangle { anchors { fill: parent; margins: 3 } radius: Theme.art ? 2 : Theme.block ? 0 : height / 2; color: Theme.accent2; opacity: c.on ? (Theme.art ? .35 : 1) : 0; Behavior on opacity { NumberAnimation { duration: Theme.ms } } }
        Item { x: c.on ? 23 : 1; width: 22; height: 24; Behavior on x { NumberAnimation { duration: Theme.ms; easing.type: Easing.OutBack } }
            Image { visible: Theme.art; anchors.centerIn: parent; source: Theme.pic(c.on ? "knob-on" : "knob") }
            Rectangle { visible: !Theme.art; anchors.centerIn: parent; width: 16; height: 16; radius: Theme.block ? 0 : 8; color: c.on ? Theme.bg : Theme.dim } } }
    Column { x: 58; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 58; Label { text: c.text } Label { visible: c.hint !== ""; text: c.hint; faint: true; add: -2; width: parent.width; elide: Text.ElideRight } }
    MouseArea { id: a; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: c.toggled(!c.on) }
    Keys.onSpacePressed: toggled(!on)
}
