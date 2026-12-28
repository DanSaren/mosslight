import QtQuick
import qs.core
// A panel to put things on. Swallows clicks and scrolling so nothing behind it reacts.
Surface { role: "panel"; default property alias kids: inner.data
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: w => w.accepted = true }
    Item { id: inner; anchors.fill: parent } }
