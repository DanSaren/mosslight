import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.core
import qs.kit
import qs.desktop

// The background of one screen: the scene, and the desktop (icons and widgets) on top of it.
PanelWindow {
    id: win
    required property var modelData
    screen: modelData
    anchors { top: true; bottom: true; left: true; right: true }
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "mosslight-world"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore
    color: Theme.bg
    readonly property bool custom: Config.s.wallpaper !== ""
    // no point animating what nobody can see
    readonly property bool covered: ToplevelManager.toplevels.values.some(t => (t.maximized || t.fullscreen) && !t.minimized) || App.away || App.locked
    Image { anchors.fill: parent; visible: win.custom; source: win.custom ? App.fileUrl(Config.s.wallpaper) : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: win.width }
    Binding { target: App; property: "working"; value: ToplevelManager.toplevels.values.some(t => t.activated && !t.minimized) }
    IdleMonitor { timeout: 120; respectInhibitors: true; onIsIdleChanged: App.away = isIdle }
    Loader { id: scene; anchors.fill: parent; sourceComponent: Theme.scene === "pixel" ? px : painted }
    Component { id: px; PixelWorld { custom: win.custom; covered: win.covered } }
    Component { id: painted; Scenery { forged: Theme.scene === "rendered"; custom: win.custom; covered: win.covered; mx: hov.hovered ? hov.point.position.x / Math.max(1, win.width) - .5 : mx; my: hov.hovered ? hov.point.position.y / Math.max(1, win.height) - .5 : my } }
    HoverHandler { id: hov }
    Loader { active: Config.s.scanlines; anchors.fill: parent; sourceComponent: Canvas { onPaint: { var g = getContext("2d"); g.fillStyle = "rgba(0,0,0,0.22)"; for (var y = 0; y < height; y += 4) g.fillRect(0, y, width, 1) } } }
    Desktop { anchors.fill: parent; screenWindow: win
        onPressed: m => scene.item.press(m)
        onCalled: x => { if (scene.item.call) scene.item.call(x) } }
}
