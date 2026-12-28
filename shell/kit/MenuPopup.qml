import QtQuick
import Quickshell
import qs.core
// A context menu inside a window: put it in an item and call show(x, y) with that item's coordinates.
Item { id: p; property var items: []; property bool open: false; property point at; anchors.fill: parent
    function show(x, y) { at = Qt.point(x, y); open = true }
    Loader { active: p.open; sourceComponent: PopupWindow { id: w; visible: true; color: "transparent"; grabFocus: true; onVisibleChanged: if (!visible) p.open = false
        anchor { item: p; rect: Qt.rect(p.at.x, p.at.y, 1, 1); edges: Edges.Bottom | Edges.Right; gravity: Edges.Bottom | Edges.Right; adjustment: PopupAdjustment.All }
        implicitWidth: mn.implicitWidth + 16; implicitHeight: mn.implicitHeight + 16
        Menu { id: mn; items: p.items; focus: true; x: 4; y: 2; width: implicitWidth; height: implicitHeight; onDone: p.open = false; Component.onCompleted: { forceActiveFocus(); if (Theme.ms) rise.start() }
            ParallelAnimation { id: rise; NumberAnimation { target: mn; property: "opacity"; from: 0; to: 1; duration: Theme.ms * .7 } NumberAnimation { target: mn; property: "y"; from: -8; to: 2; duration: Theme.ms; easing.type: Easing.OutCubic } } } } } }
