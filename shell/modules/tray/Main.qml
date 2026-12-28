import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import QtQuick
import qs.core
import qs.kit

Row { id: r; property var bar; spacing: 8; property bool shown: SystemTray.items.values.length > 0
    Repeater { model: SystemTray.items
        IconImage { id: ti; required property var modelData; implicitSize: 22; source: modelData.icon
            MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                onClicked: m => { if (m.button === Qt.LeftButton && !ti.modelData.onlyMenu) ti.modelData.activate(); else if (m.button === Qt.MiddleButton) ti.modelData.secondaryActivate(); else if (ti.modelData.hasMenu) { var q = ti.mapToItem(null, m.x, 0); ti.modelData.display(r.bar, q.x, q.y) } } }
            HoverTip { over: ma.containsMouse; title: ti.modelData.title; text: ti.modelData.tooltipTitle || "" } } }
}
