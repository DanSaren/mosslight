import QtQuick
import qs.core
// The top of a window: its sign, its name, a line about how things are, and at the right end what belongs to all of it.
Item { id: h; property string icon: "app"; property string title; property string hint; default property alias kids: end.data
    implicitHeight: 60; implicitWidth: 500
    Icon { id: ic; size: 46; y: 4; name: h.icon }
    Title { x: 62; y: 0; px: 4; text: h.title }
    Label { x: 63; y: 37; width: Math.max(60, end.x - x - 12); elide: Text.ElideRight; faint: true; add: -1; text: h.hint }
    Row { id: end; anchors.right: parent.right; y: 10; spacing: 8 }
}
