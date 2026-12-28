import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.core
import qs.kit

// The taskbar: start button, pinned programs and windows on the left, modules of kind "panel" on the right.
PanelWindow {
    id: bar
    required property var modelData
    screen: modelData
    anchors { left: true; right: true; bottom: !Config.s.panelTop; top: Config.s.panelTop }
    readonly property int m: Config.s.floatPanel ? Theme.bar.margin : 0
    readonly property int h: Theme.bar.height
    readonly property int inset: Theme.bar.inset + m
    implicitHeight: h + 2 * m
    exclusiveZone: h + m
    color: "transparent"
    WlrLayershell.namespace: "mosslight-panel"
    // where a point in the panel is on the screen, for menus
    function onScreen(item, x, y) { var q = item.mapToItem(null, x, y); return Qt.point(q.x, Config.s.panelTop ? implicitHeight : screen.height - implicitHeight) }

    function barMenu(x) {
        var tops = ToplevelManager.toplevels.values
        App.menu(x, Config.s.panelTop ? implicitHeight : screen.height - implicitHeight, [
            { t: "Task Manager", icon: "pulse", key: Config.pretty(Config.keyFor("tasks")), f: () => App.launch("tasks") }, { t: "Terminal", icon: "tablet", f: () => App.launch("terminal") }, { t: "All windows at once", icon: "windows", key: Config.pretty(Config.keyFor("overview")), f: () => App.toggle("overview") }, App.line,
            { t: "Minimise all windows", icon: "winmin", off: !tops.length, f: () => tops.forEach(t => t.minimized = true) }, { t: "Bring all windows back", icon: "windows", off: !tops.some(t => t.minimized), f: () => tops.forEach(t => t.minimized = false) },
            { t: "Close all windows", icon: "cross", danger: true, off: !tops.length, f: () => tops.forEach(t => t.close()) }, App.line,
            { t: "Move to the " + (Config.s.panelTop ? "bottom" : "top"), icon: "taskbar", f: () => Config.s.panelTop = !Config.s.panelTop }, { t: "Floating", icon: "ontop", on: Config.s.floatPanel, f: () => Config.s.floatPanel = !Config.s.floatPanel },
            { t: "Window previews", icon: "eye", on: Config.s.winPreviews, f: () => Config.s.winPreviews = !Config.s.winPreviews }, App.line,
            { t: "Lock", icon: "lock", key: Config.pretty(Config.keyFor("lock")), f: () => App.lock() }, { t: "Taskbar settings", icon: "gear", f: () => App.settings("Taskbar") } ])
    }
    IdleInhibitor { window: bar; enabled: App.vigil !== 0 }
    PointHandler { acceptedButtons: Qt.AllButtons; onActiveChanged: if (active) App.closePopup() }
    Surface { role: "bar"; anchors { fill: parent; margins: bar.m } shadow: false }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.RightButton; onClicked: m => bar.barMenu(m.x) }

    Row { id: left; x: bar.inset; anchors.verticalCenter: parent.verticalCenter; spacing: 4
        Btn { text: "Start"; id: startBtn; icon: Registry.hasIcon(Theme.icons, Config.s.startIcon) ? Config.s.startIcon : "start"; iconSize: 30; spin: true; height: 38; on: App.overlay === "launcher"; onClicked: { sparks.go(12); App.toggle("launcher") } Burst { id: sparks; x: 0; width: 54; height: parent.height; reach: 40 }
            onMenu: (x, y) => { var q = bar.onScreen(this, x, y); App.menu(q.x, q.y, [ { t: "Files", icon: "satchel", f: () => App.launch("files") }, { t: "Terminal", icon: "tablet", f: () => App.launch("terminal") }, { t: "Task Manager", icon: "pulse", f: () => App.launch("tasks") }, { t: "Settings", icon: "gear", f: () => App.settings() }, App.line, { t: "Network", icon: "net", f: () => App.settings("Network") }, { t: "Display", icon: "monitor", f: () => App.settings("Display") }, { t: "About this computer", icon: "orb", f: () => App.settings("About") }, App.line, { t: "Lock", icon: "lock", f: () => App.lock() }, { t: "Power", icon: "power", f: () => App.toggle("power") } ]) } } }

    // pinned programs come first, and one that is running shows its windows in that place; then the order somebody
    // dragged them into. key: the window itself, or the id of a pinned program
    readonly property var tops: ToplevelManager.toplevels.values
    readonly property var natural: { var out = [], used = []; Config.s.panelPins.forEach(id => { var pr = App.program(id); if (!pr) return; var w = tops.filter(t => App.identify(t).id === id); if (w.length) w.forEach(t => { used.push(t); out.push({ win: t, key: t, pid: id }) }); else out.push({ pin: pr, key: id, pid: id }) }); tops.forEach(t => { if (!used.includes(t)) out.push({ win: t, key: t, pid: "" }) }); return out }
    readonly property var entries: { var o = App.taskOrder; if (!o.length) return natural; var r = e => { var i = o.indexOf(e.key); if (i < 0 && e.pid) i = o.indexOf(e.pid); return i < 0 ? 1e6 : i }; return natural.map((e, i) => [r(e), i, e]).sort((a, b) => a[0] - b[0] || a[1] - b[1]).map(x => x[2]) }
    property var sorting: null   // the one being dragged
    // it has its left edge at x now: where does it belong?
    function sortTo(task, x) {
        var from = entries.findIndex(e => e.key === task.entry.key), rest = entries.slice(), at = 0, to = 0; if (from < 0) return
        var me = rest.splice(from, 1)[0]; rest.forEach(e => { var w = (e.win ? tasks.each : 42) + 4; if (at + w / 2 <= x) to++; at += w })
        if (to === from) return
        rest.splice(to, 0, me); var out = []
        rest.forEach((e, i) => { out.push(e.key); if (e.win && e.pid && !rest.slice(i + 1).some(q => q.pid === e.pid)) out.push(e.pid) }); App.taskOrder = out
    }
    readonly property int pinCount: entries.filter(e => e.pin).length
    Row { id: tasks; anchors { left: left.right; leftMargin: 12; right: right.left; rightMargin: 12; verticalCenter: parent.verticalCenter } spacing: 4; clip: true
        // the others step aside for the one being dragged
        move: bar.sorting && Theme.ms ? aside : null; Transition { id: aside; NumberAnimation { property: "x"; duration: Theme.ms * 1.2; easing.type: Easing.OutCubic } }
        readonly property real each: Math.min(200, Math.max(44, (width - bar.pinCount * 46) / Math.max(1, bar.entries.length - bar.pinCount) - 4))
        Repeater { model: ScriptModel { values: bar.entries; objectProp: "key" }
            Task { required property var modelData; entry: modelData; panel: bar; wide: tasks.each } } }

    Row { id: right; anchors { right: parent.right; rightMargin: bar.inset; verticalCenter: parent.verticalCenter } spacing: 11
        Repeater { model: Registry.ofKind("panel").filter(p => !Config.s.panelOff.includes(p.id))
            Loader { required property var modelData; anchors.verticalCenter: parent ? parent.verticalCenter : undefined; visible: status === Loader.Ready && item.shown !== false; Component.onCompleted: setSource(Registry.url(modelData), { bar: bar }) } } }
    // the far corner shows the desktop, as corners do
    MouseArea { width: Math.max(8, bar.m); anchors { right: parent.right; top: parent.top; bottom: parent.bottom } hoverEnabled: true; onClicked: { var any = bar.tops.some(t => !t.minimized); bar.tops.forEach(t => t.minimized = any) }
        Rectangle { visible: parent.containsMouse; width: 3; height: parent.height - 20; anchors.centerIn: parent; radius: 1.5; color: Theme.spell } HoverTip { text: "Show the desktop"; over: parent.containsMouse } }
}
