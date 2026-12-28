import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.core
import qs.kit
// Shows App.menu(...) at the pointer, above everything. A click elsewhere or Esc closes it.
LazyLoader { active: App.menuAt !== null
    PanelWindow { id: w; anchors { top: true; bottom: true; left: true; right: true } color: "transparent"; exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay; WlrLayershell.namespace: "mosslight-menu"; WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: App.menuAt = null }
        Unveil { id: un; pad: 16; ms: Theme.ms * 1.1; up: m.up; x: m.toX - pad; y: m.toY - pad; width: m.width + pad * 2; height: m.height + pad * 2
        Menu { id: m; readonly property var spot: App.menuAt || ({ x: 0, y: 0, items: [] }); items: spot.items; focus: true; width: implicitWidth; height: implicitHeight
            readonly property bool up: spot.y + height + 8 > w.height
            readonly property real toY: Math.max(8, up ? Math.min(spot.y, w.height - 8) - height : spot.y)
            readonly property real toX: Math.max(8, Math.min(w.width - width - 8, spot.x))
            x: un.pad; y: un.pad
            onDone: App.menuAt = null
            Component.onCompleted: { forceActiveFocus(); un.play() }
            } } } }
