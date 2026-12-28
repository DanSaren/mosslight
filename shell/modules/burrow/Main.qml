import Quickshell
import QtQuick
import qs.core
import qs.kit
import "../../scene/paint.js" as P

// Where the companions live: who comes along, what they are called and what they wear, and the deeds.
FloatingWindow {
    id: w
    property var ctx
    title: Friends.mainName + "'s burrow"; implicitWidth: 940; implicitHeight: 660; minimumSize: Qt.size(780, 520); color: Theme.bg
    onVisibleChanged: if (!visible) App.closed(ctx)
    property real t: 0; property real glad: 0; property string tab: ctx.arg || "friends"
    property var who: Friends.main; Connections { target: Friends; function onAllChanged() { w.who = Registry.find(Friends.all, w.who.id) || Friends.main } }
    readonly property bool gone: Friends.away === who.id
    readonly property string mood: gone ? "Away on an expedition" : glad > 0 ? "Delighted" : Journal.focusing ? "Keeping watch" : App.cpu > 80 ? "A bit flustered" : new Date().getHours() >= 22 || new Date().getHours() < 6 ? "Sleepy" : "Content"
    function n(k, t) { return k + " " + t + (k === 1 ? "" : "s") }
    Timer { interval: 50; running: w.visible; repeat: true; onTriggered: { var l = who.loops || {}; w.t += .05 / (w.glad > 0 ? l.happy || .8 : l.sit || 3.6); if (w.glad > 0) { w.glad -= .05; if (w.glad <= 0) w.t = 0 } } }
    // the room
    Canvas { id: room; width: 330; height: parent.height; onHeightChanged: requestPaint()
        onPaint: { var g = getContext("2d"), W = width, H = height; g.fillStyle = P.vgrad(g, 0, H, ["#3b2a2c", "#5a3f36"]); g.fillRect(0, 0, W, H); P.ell(g, W * .5, H * .46, W * .43, H * .34, "#7a5642"); P.ell(g, W * .5, H * .48, W * .39, H * .31, "#8f684d"); g.strokeStyle = "#4b342c"; g.lineWidth = 5; g.lineCap = "round"; [[.2, .02, .28, .16], [.5, 0, .46, .13], [.78, .01, .72, .17]].forEach(q => { g.beginPath(); g.moveTo(W * q[0], 0); g.quadraticCurveTo(W * q[0] + 14, H * q[3] * .5, W * q[2], H * q[3]); g.stroke() }); P.dot(g, W * .72, H * .3, 34, "#4b342c"); P.dot(g, W * .72, H * .3, 28, "#24406b"); P.dot(g, W * .75, H * .285, 7, "#fff3cf"); P.dot(g, W * .69, H * .32, 1.6, "#fff"); P.dot(g, W * .71, H * .27, 1.2, "#fff"); g.fillStyle = "#6b4a38"; g.fillRect(0, H * .76, W, H); P.ell(g, W * .5, H * .82, W * .42, H * .06, "#b5525a"); P.ell(g, W * .5, H * .82, W * .34, H * .044, "#d98a6c"); g.fillStyle = "#4b342c"; g.fillRect(W * .1, H * .36, W * .3, 6); ["#7ea6c9", "#d9a066", "#8fb573", "#c98a9a"].forEach((c, i) => { g.fillStyle = c; g.beginPath(); g.roundedRect(W * .12 + i * 18, H * .36 - 30 + i % 2 * 6, 14, 30 - i % 2 * 6, 2, 2); g.fill() }) } }
    Image { x: 40; y: room.height * .82 - 210; width: 250; height: 250; source: "../../scene/sprites/warm.png"; opacity: .35 }
    Friend { id: big; visible: !w.gone; who: w.who; large: true; pct: 175; pose: w.glad > 0 ? "happy" : "sit"; t: w.t; x: 165 - width / 2; y: room.height * .83 - height + ground }
    Label { visible: !big.drawnLarge && !w.gone; x: 0; width: 330; y: room.height * .92; horizontalAlignment: Text.AlignHCenter; faint: true; add: -2; color: "#d8c2a8"; text: "Coming closer..." }
    Column { visible: w.gone; x: 40; width: 250; y: room.height * .6; spacing: 8; Icon { anchors.horizontalCenter: parent.horizontalCenter; size: 64; name: "compass" } Label { width: 250; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; color: "#f3e2c6"; text: "Out at " + Tales.goal.name.replace(/^The/, "the") } }
    Burst { id: sp; x: 65; y: room.height * .83 - 220; width: 200; height: 200; reach: 110 }
    MouseArea { width: 330; height: parent.height; cursorShape: Qt.PointingHandCursor; onClicked: { if (w.gone) return; w.t = 0; w.glad = 2.2; Journal.d.pets++; App.blip("pip"); sp.go(10) } }

    Item { x: 354; y: 20; width: parent.width - 378; height: parent.height - 34
        Item { width: parent.width; height: 46
            Field { id: nm; width: 270; height: 42; input.maximumLength: 18; input.font { family: Theme.titleFont; pixelSize: Theme.fs + 7; weight: Font.Bold } input.color: Theme.accent; text: Friends.name(w.who); input.onTextEdited: Friends.rename(w.who.id, text); HoverHandler { id: nh } HoverTip { over: nh.hovered && !nm.input.activeFocus; text: "Click to give a new name" }
                Connections { target: w; function onWhoChanged() { nm.input.focus = false; nm.text = Friends.name(w.who) } } }
            Row { anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 7; Icon { name: "glint"; size: 26 } Label { anchors.verticalCenter: parent.verticalCenter; strong: true; text: w.n(Config.s.glints, "glint") } } }
        Label { id: about; y: 54; width: parent.width; wrapMode: Text.Wrap; faint: true; text: (w.who.species || "Friend") + ". " + (w.who.hint || "") + "\n" + w.mood + ". Petted " + w.n(Journal.d.pets, "time") + ", " + w.n(Journal.d.questsDone, "quest") + " done, " + w.n(Journal.d.trips, "expedition") + " home" }
        Item { id: tabs; anchors { top: about.bottom; topMargin: 16 } width: parent.width; height: 36
            Choice { value: w.tab; options: [["friends", "Friends", "heart"], ["wear", "Wardrobe", "hat"]].concat(Config.s.levels ? [["deeds", "Deeds " + Journal.d.deeds.length + "/" + Journal.deedList.length, "trophy"]] : []); onChosen: v => w.tab = v }
            Btn { anchors.right: parent.right; height: 36; icon: "compass"; text: "Expeditions"; onClicked: App.launch("expeditions") } }
        Scroll { target: pf }
        Flickable { id: pf; anchors { top: tabs.bottom; topMargin: 16; bottom: parent.bottom } width: parent.width - 16; contentHeight: ld.height; clip: true; boundsBehavior: Flickable.StopAtBounds
            Loader { id: ld; width: pf.width; sourceComponent: w.tab === "wear" ? wear : w.tab === "deeds" ? deeds : friends; onLoaded: pf.contentY = 0 } } }

    component Card: Rectangle { id: cd; property bool on: false; property bool can: true; property alias hot: cm.containsMouse; signal clicked; radius: Theme.r; color: cm.containsMouse && can ? Theme.raised : Theme.panel; opacity: can ? 1 : .55; border { width: on ? 2 : 1; color: on ? Theme.accent : Qt.alpha(Theme.edge, .4) } Behavior on color { ColorAnimation { duration: Theme.ms } } MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: cd.clicked() } }
    Component { id: friends; Column { spacing: 8
        Label { width: parent.width; wrapMode: Text.Wrap; faint: true; add: -1; text: "Click one to get to know it. Up to four can live on the desktop together; the one with the crown leads and does most of the talking." }
        Field { id: fq; visible: Friends.all.length > 10; width: 260; height: 36; icon: "lens"; hint: "Find a friend" }
        Flow { id: ff; width: parent.width; spacing: 8; Repeater { model: Friends.all.filter(f => !fq.text || (Friends.name(f) + " " + (f.species || "")).toLowerCase().includes(fq.text.trim().toLowerCase())); Card { id: fc; required property var modelData; readonly property bool here: Friends.isHere(modelData.id); on: w.who.id === modelData.id; width: (ff.width - 8) / 2; height: 92; onClicked: { w.who = modelData; w.t = 0 }
            Slot { x: 10; y: 14; size: 62; name: fc.modelData.icon || "heart"; glow: fc.here } Label { x: 84; y: 12; width: parent.width - 116; elide: Text.ElideRight; strong: true; text: Friends.name(fc.modelData) } Icon { visible: Friends.main.id === fc.modelData.id; anchors { right: parent.right; rightMargin: 12 } y: 10; size: 22; name: "crown" } Label { x: 84; y: 32; width: parent.width - 92; elide: Text.ElideRight; faint: true; add: -2; text: fc.modelData.species || "" }
            Row { x: 84; y: 54; spacing: 6; Btn { height: 30; text: Friends.away === fc.modelData.id ? "Away" : fc.here ? "Lives here" : "Invite"; on: fc.here; enabled: !(fc.here && Friends.chosen.length < 2); onClicked: Friends.toggle(fc.modelData.id) } Btn { visible: fc.here && Friends.main.id !== fc.modelData.id; height: 30; icon: "crown"; tip: "Let it lead"; onClicked: Friends.lead(fc.modelData.id) } } } } }
        Label { width: parent.width; wrapMode: Text.Wrap; faint: true; add: -2; text: "Drew one yourself? MODULES.md explains how to bring it in." } } }
    Component { id: wear; Column { spacing: 10
        Label { width: parent.width; wrapMode: Text.Wrap; faint: true; add: -1; text: "Everybody shares the wardrobe. Find glints on the desktop, finish quests, keep the fire, or send somebody on an expedition." }
        Repeater { model: [["scarf", "Scarves"], ["hat", "Hats"], ["lantern", "Lanterns"]]; Column { id: sl; required property var modelData; width: parent.width; spacing: 6; Label { text: sl.modelData[1]; strong: true; color: Theme.accent }
            Flow { id: wf; width: parent.width; spacing: 8; Repeater { model: Journal.shop.filter(i => i.slot === sl.modelData[0]); Card { id: it; required property var modelData; readonly property bool own: modelData.cost === 0 || Journal.d.owned.includes(modelData.id); on: Journal.d[modelData.slot] === modelData.v; can: own || Config.s.glints >= modelData.cost; width: (wf.width - 16) / 3; height: 60; onClicked: if (Journal.buy(modelData)) { w.t = 0; w.glad = 1.6 }
                Label { x: 14; y: 10; width: parent.width - 20; elide: Text.ElideRight; strong: true; text: it.modelData.name } Label { x: 14; y: 32; faint: !it.on; add: -1; color: it.on ? Theme.accent : Theme.dim; text: it.on ? "Wearing" : it.own ? "Click to wear" : it.modelData.cost + " glints" } } } } } } } }
    Component { id: deeds; Column { spacing: 6; Repeater { model: Journal.deedList; Rectangle { id: dd; required property var modelData; readonly property bool got: Journal.d.deeds.includes(modelData.id); width: parent.width; height: 48; radius: Theme.r; color: Theme.panel; opacity: got ? 1 : .55; Icon { x: 10; anchors.verticalCenter: parent.verticalCenter; size: 28; name: dd.got ? "trophy" : "lock" } Label { x: 50; y: 6; text: dd.modelData.name; strong: true } Label { x: 50; y: 26; text: dd.modelData.how; faint: true; add: -2 } } } } }
}
