import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import qs.core
import qs.kit

// One place on the taskbar: a pinned program (icon only) or a window. Drag it to put it somewhere else.
Item {
    id: tb
    property var entry; property var panel; property real wide: 190
    readonly property var win: entry.win || null
    readonly property var who: win ? App.identify(win) : entry.pin
    readonly property bool active: !!win && win.activated && !win.minimized
    width: win ? wide : 42; height: 40
    Behavior on width { NumberAnimation { duration: Theme.ms; easing.type: Easing.OutCubic } }
    opacity: 0; Component.onCompleted: { opacity = 1; tell(); if (win) sparks.go(9) } Behavior on opacity { NumberAnimation { duration: Theme.ms * 1.5 } }

    // tell the compositor where this button is: minimising windows fly here
    function tell() { spot.restart() }
    onXChanged: tell()
    onWidthChanged: tell()
    onWinChanged: tell()
    Timer { id: spot; interval: 250; onTriggered: if (tb.win) { var q = tb.mapToItem(null, 0, 0); tb.win.setRectangle(tb.panel, Qt.rect(q.x, q.y, tb.width, tb.height)) } }

    // ---- dragging: the picture follows the pointer while the place itself moves along the row
    property bool lifted: false; property real hand: 0   // where its left edge is held, in the row
    z: lifted ? 5 : 0
    function lift() { peek.open = false; wait.stop(); hand = x; lifted = true; panel.sorting = tb }
    function carry(px) { hand = Math.max(0, Math.min(parent.width - width, px)); panel.sortTo(tb, hand) }
    function drop() { if (!lifted) return; lifted = false; App.keepPins(); sparks.go(14); settle.restart() }
    Timer { id: settle; interval: 260; onTriggered: if (tb.panel.sorting === tb) tb.panel.sorting = null }
    Timer { interval: 90; repeat: true; running: tb.lifted; onTriggered: sparks.puff(sparks.width / 2 + (Math.random() - .5) * tb.width * .8, 34, 1) }
    Component.onDestruction: if (panel && panel.sorting === tb) panel.sorting = null

    Item { id: body; width: parent.width; height: parent.height; x: tb.lifted ? tb.hand - tb.x : 0; y: tb.lifted ? -1 : 0
        Behavior on x { enabled: !tb.lifted; NumberAnimation { duration: Theme.ms; easing.type: Easing.OutCubic } }
        Behavior on y { NumberAnimation { duration: Theme.ms * .7 } }
        Rectangle { visible: tb.lifted; anchors { fill: parent; margins: 1 } radius: Theme.r; color: Qt.alpha(Theme.spell, .30); border { width: 2; color: Theme.spell } }
        Surface { anchors.fill: parent; role: tb.win ? "btn" : "slot"; shadow: false; look: ta.pressed && !tb.lifted ? "down" : tb.active ? "on" : ta.containsMouse ? "hover" : ""; opacity: tb.win ? (tb.win.minimized && !ta.containsMouse ? .45 : 1) : ta.containsMouse ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Theme.ms } } }
        Icon { id: ic; size: tb.win ? 24 : 30; x: tb.win && tb.width > 60 ? 9 : (tb.width - size) / 2; anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: ta.pressed ? 1 : 0; name: tb.who.icon || "app"; img: tb.who.img || ""; opacity: tb.win && tb.win.minimized ? .6 : 1; scale: tb.lifted ? 1.18 : ta.containsMouse && !ta.pressed ? 1.12 : 1; Behavior on scale { NumberAnimation { duration: Theme.ms; easing.type: Easing.OutBack } } }
        Label { visible: !!tb.win && tb.width > 60; x: 40; width: parent.width - 50; anchors.verticalCenter: parent.verticalCenter; text: tb.win ? tb.win.title || tb.who.name : ""; elide: Text.ElideRight; add: -1; color: Theme.text; opacity: tb.win && tb.win.minimized && !ta.containsMouse ? .8 : 1; font.italic: !!tb.win && tb.win.minimized }
        Rectangle { visible: width > 0; width: tb.active ? Math.min(34, tb.width - 16) : 0; height: 3; radius: Theme.block ? 0 : 1.5; anchors { bottom: parent.bottom; bottomMargin: 3; horizontalCenter: parent.horizontalCenter } color: Theme.spell; Behavior on width { NumberAnimation { duration: Theme.ms; easing.type: Easing.OutCubic } } }
        Burst { id: sparks; anchors.fill: parent; reach: 44 }
    }

    function click(b, x) {
        peek.open = false
        if (b === Qt.RightButton) { var q = panel.onScreen(tb, x, 0); if (win) App.windowMenu(win, q.x, q.y); else App.programMenu(who, q.x, q.y); return }
        if (b === Qt.MiddleButton) { if (win) win.close(); else App.start(who); return }
        if (!win) App.start(who); else if (win.activated && !win.minimized) win.minimized = true; else App.raise(win)
    }
    MouseArea { id: ta; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        property real grabX: 0; property bool moved: false; preventStealing: true
        onPressed: m => { moved = false; grabX = m.x }
        onPositionChanged: m => { if (!(pressedButtons & Qt.LeftButton)) return; if (!moved && Math.abs(m.x - grabX) > 9) { moved = true; tb.lift() } if (tb.lifted) tb.carry(mapToItem(tb.parent, m.x, 0).x - grabX) }
        onReleased: tb.drop(); onCanceled: tb.drop()
        onClicked: m => { if (!moved) tb.click(m.button, m.x) }
        onContainsMouseChanged: { if (containsMouse && !pressed && tb.win && Config.s.winPreviews) wait.restart(); else { wait.stop(); peek.leave() } }
        onWheel: w => { var l = tb.panel.tops.filter(t => !t.minimized), i = l.findIndex(t => t.activated); if (l.length) App.raise(l[(i + (w.angleDelta.y > 0 ? -1 : 1) + l.length) % l.length]) } }
    HoverTip { over: ta.containsMouse && !ta.pressed && (!tb.win || !Config.s.winPreviews); title: tb.win ? tb.who.name : ""; text: tb.win ? tb.win.title : tb.who.name }

    // a small live picture of the window
    Timer { id: wait; interval: 420; onTriggered: peek.open = ta.containsMouse && !ta.pressed && App.menuAt === null }
    Item { id: peek; anchors.fill: parent; property bool open: false; property bool over: false; function leave() { away.restart() }
        Timer { id: away; interval: 220; onTriggered: if (!ta.containsMouse && !peek.over) peek.open = false }
        Loader { active: peek.open && !!tb.win; sourceComponent: PopupWindow { visible: true; color: "transparent"; anchor { item: peek; edges: Config.s.panelTop ? Edges.Bottom : Edges.Top; gravity: Config.s.panelTop ? Edges.Bottom : Edges.Top; margins { top: -8; bottom: -8 } adjustment: PopupAdjustment.Slide }
            implicitWidth: 292; implicitHeight: shotBox.height + 62
            Surface { role: "tip"; anchors.fill: parent; shadow: false }
            HoverHandler { onHoveredChanged: { peek.over = hovered; if (!hovered) peek.leave() } }
            Icon { x: 12; y: 10; size: 22; name: tb.who.icon || "app"; img: tb.who.img || "" }
            Label { x: 42; y: 10; width: 204; elide: Text.ElideRight; text: tb.win ? tb.win.title : ""; strong: true }
            Btn { flat: true; anchors { right: parent.right; rightMargin: 6 } y: 6; width: 30; height: 28; text: "✕"; onClicked: { peek.open = false; tb.win.close() } }
            Item { id: shotBox; x: 12; y: 42; width: 268; height: sc.last || 74
                // our compositor photographs the window, even a minimised one; a new picture every so often
                Image { id: sc; readonly property bool hasContent: status === Image.Ready || last > 0; property int last: 0; anchors.centerIn: parent; cache: false; onStatusChanged: if (status === Image.Ready) last = height }
                Process { id: snap; running: App.ctl && !!tb.win; command: [App.bin + "mosslight-ctl", "peek", tb.win ? tb.win.appId : "", tb.win ? tb.win.title : ""]; stdout: StdioCollector { onStreamFinished: { var p = text.trim(); if (p) { sc.source = ""; sc.source = "file://" + p } } } }
                Timer { running: App.ctl && !!tb.win && !tb.win.minimized; repeat: true; interval: 900; onTriggered: snap.running = true }
                Icon { visible: !sc.hasContent; anchors.centerIn: parent; size: 56; name: tb.who.icon || "app"; img: tb.who.img || "" }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { peek.open = false; App.raise(tb.win) } } } } } }
}
