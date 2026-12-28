import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.core
import qs.kit
// Shows one module of kind "overlay" at a time: App.toggle("<id>"). Its module.json says where:
//   "place": "start" | "end" | "center" | "full"      "dim": darken what is behind
PanelWindow {
    id: o
    readonly property var mod: Registry.module(App.overlay)
    anchors { top: true; bottom: true; left: true; right: true }
    visible: !!mod
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "mosslight-overlay"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: mod && mod.place === "full" ? ExclusionMode.Ignore : ExclusionMode.Normal
    Rectangle { anchors.fill: parent; color: Theme.bg; opacity: o.mod && o.mod.dim ? .62 : 0; Behavior on opacity { NumberAnimation { duration: Theme.ms } } }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onClicked: App.overlay = "" }
    FocusScope { id: fs; anchors.fill: parent; focus: true; Keys.onEscapePressed: App.overlay = ""
        Unveil { id: un; readonly property bool whole: ld.place === "full"; up: !Config.s.panelTop; mid: ld.place === "center"; pad: whole ? 0 : 30
            width: ld.width + pad * 2; height: ld.height + pad * 2; x: ld.toX - pad; y: ld.toY - pad
        Loader { id: ld; focus: true; active: o.visible; source: o.mod ? Registry.url(o.mod) : ""
            readonly property string place: o.mod ? o.mod.place || "center" : "center"
            width: place === "full" ? fs.width : item ? Math.min(item.implicitWidth, fs.width - 24) : 0; height: place === "full" ? fs.height : item ? Math.min(item.implicitHeight, fs.height - 24) : 0
            x: un.pad; y: un.pad
            readonly property real toX: place === "start" ? 12 : place === "end" ? fs.width - width - 12 : (fs.width - width) / 2
            readonly property real toY: place === "center" || place === "full" ? (fs.height - height) / 2 : Config.s.panelTop ? 12 : fs.height - height - 12
            onLoaded: { item.forceActiveFocus(); if (un.whole) { if (Theme.ms) rise.restart() } else un.play() }
            onStatusChanged: if (status === Loader.Error) { App.notify("Could not open " + o.mod.name, "Run mosslight from a console to see why."); App.overlay = "" }
            ParallelAnimation { id: rise; NumberAnimation { target: ld; property: "opacity"; from: 0; to: 1; duration: Theme.ms } } } } }
}
