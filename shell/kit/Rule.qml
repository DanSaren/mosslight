import QtQuick
import qs.core
// A divider: a gold line with a stone in it, or a plain one.
Item { implicitHeight: 16; implicitWidth: 200
    Image { visible: Theme.art; anchors.centerIn: parent; source: Theme.pic("rule"); width: Math.min(parent.width, 420); height: 16 }
    Rectangle { visible: !Theme.art; width: parent.width; height: Theme.block ? 2 : 1; anchors.verticalCenter: parent.verticalCenter; color: Qt.alpha(Theme.edge, .45) } }
