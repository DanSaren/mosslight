import Quickshell
import QtQuick
import qs.core
import qs.kit
import "../../scene/pip.js" as Fox
import "../../scene/paint.js" as P

FloatingWindow {
    id: w
    property var ctx
    title: Config.s.pipName + "'s burrow"; implicitWidth: 720; implicitHeight: 520; minimumSize: Qt.size(620, 440); color: Theme.bg
    onVisibleChanged: if (!visible) App.closed(ctx)
    property int t: 0; property int glad: 0; property bool deeds: false
    readonly property string mood: glad > 0 ? "Delighted" : Journal.focusing ? "Keeping watch" : App.cpu > 80 ? "A bit flustered" : new Date().getHours() >= 22 || new Date().getHours() < 6 ? "Sleepy" : "Content"
    function n(k, t) { return k + " " + t + (k === 1 ? "" : "s") }
    component T1: Text { color: Theme.text; textFormat: Text.PlainText; font { family: Theme.font; pixelSize: Theme.fs } }
    Timer { interval: 50; running: w.visible; repeat: true; onTriggered: { w.t++; if (w.glad > 0) w.glad--; if (w.t % 2 === 0) cv.requestPaint() } }
    Canvas { id: room; width: 300; height: parent.height; onHeightChanged: requestPaint()
        onPaint: { var g = getContext("2d"), W = width, H = height; g.fillStyle = P.vgrad(g, 0, H, ["#3b2a2c", "#5a3f36"]); g.fillRect(0, 0, W, H); P.ell(g, W * .5, H * .46, W * .43, H * .34, "#7a5642"); P.ell(g, W * .5, H * .48, W * .39, H * .31, "#8f684d"); g.strokeStyle = "#4b342c"; g.lineWidth = 5; g.lineCap = "round"; [[.2, .02, .28, .16], [.5, 0, .46, .13], [.78, .01, .72, .17]].forEach(q => { g.beginPath(); g.moveTo(W * q[0], 0); g.quadraticCurveTo(W * q[0] + 14, H * q[3] * .5, W * q[2], H * q[3]); g.stroke() }); P.dot(g, W * .72, H * .3, 34, "#4b342c"); P.dot(g, W * .72, H * .3, 28, "#24406b"); P.dot(g, W * .75, H * .285, 7, "#fff3cf"); P.dot(g, W * .69, H * .32, 1.6, "#fff"); P.dot(g, W * .71, H * .27, 1.2, "#fff"); g.fillStyle = "#6b4a38"; g.fillRect(0, H * .76, W, H); P.ell(g, W * .5, H * .8, W * .4, H * .06, "#b5525a"); P.ell(g, W * .5, H * .8, W * .32, H * .044, "#d98a6c"); g.fillStyle = "#4b342c"; g.fillRect(W * .1, H * .36, W * .3, 6); ["#7ea6c9", "#d9a066", "#8fb573", "#c98a9a"].forEach((c, i) => { g.fillStyle = c; g.beginPath(); g.roundedRect(W * .12 + i * 18, H * .36 - 30 + i % 2 * 6, 14, 30 - i % 2 * 6, 2, 2); g.fill() }) } }
    Canvas { id: cv; width: 300; height: 260; y: parent.height * .8 - 236; onPaint: { var g = getContext("2d"); g.clearRect(0, 0, width, height); g.save(); g.translate(138, 238); g.scale(2.5, 2.5); Fox.draw(g, { t: w.t, pose: "sit", shut: w.glad > 0 || w.t % 90 < 4, happy: w.glad > 0, ear: w.t % 140 < 9 ? Math.sin(w.t) * .2 : 0, tilt: w.t % 400 > 330 ? -.16 : 0, scarf: Journal.d.scarf, hat: Journal.d.hat, lantern: Journal.d.lantern }); g.restore() }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { w.glad = 40; Journal.d.pets++; App.blip("pip") } } }
    Column { x: 324; y: 22; width: parent.width - 346; spacing: 12
        Title { text: Config.s.pipName; px: 3 }
        T1 { width: parent.width; wrapMode: Text.Wrap; color: Theme.dim; text: "Mood: " + w.mood + "\nPetted " + w.n(Journal.d.pets, "time") + ", " + w.n(Journal.d.questsDone, "quest") + " done, " + w.n(Journal.d.focusDone, "fire") + " kept" }
        Row { spacing: 8; Icon { name: "glint"; size: 24 } T1 { anchors.verticalCenter: parent.verticalCenter; text: w.n(Config.s.glints, "glint") + " to spend"; font.weight: Font.Bold } }
        T1 { width: parent.width; wrapMode: Text.Wrap; color: Theme.dim; font.pixelSize: Theme.fs - 1; text: "Find glints on the desktop, finish quests or sit through a focus session." }
        Row { spacing: 6; Btn { text: "Wardrobe"; on: !w.deeds; onClicked: w.deeds = false } Btn { visible: Config.s.levels; text: "Deeds " + Journal.d.deeds.length + "/" + Journal.deedList.length; on: w.deeds; onClicked: w.deeds = true } }
        Item { width: parent.width; height: w.height - y - 24; Scroll { target: pf }
        Flickable { id: pf; width: parent.width - 16; height: parent.height; contentHeight: w.deeds ? Journal.deedList.length * 52 : fl.height; clip: true; boundsBehavior: Flickable.StopAtBounds
            Column { visible: w.deeds; width: parent.width; spacing: 6; Repeater { model: w.deeds ? Journal.deedList : []; Rectangle { required property var modelData; readonly property bool got: Journal.d.deeds.includes(modelData.id); width: parent.width; height: 46; radius: Theme.r; color: Theme.panel; opacity: got ? 1 : .55; Icon { x: 10; anchors.verticalCenter: parent.verticalCenter; size: 26; name: parent.got ? "trophy" : "hourglass" } T1 { x: 48; y: 5; text: modelData.name; font.weight: Font.Bold } T1 { x: 48; y: 24; text: modelData.how; color: Theme.dim; font.pixelSize: Theme.fs - 2 } } } }
            Flow { id: fl; visible: !w.deeds; width: parent.width; spacing: 8; Repeater { model: w.deeds ? [] : Journal.shop
                Rectangle { id: it; required property var modelData; readonly property bool own: modelData.cost === 0 || Journal.d.owned.includes(modelData.id); readonly property bool worn: Journal.d[modelData.slot] === modelData.v; readonly property bool can: own || Config.s.glints >= modelData.cost; width: (fl.width - 8) / 2; height: 62; radius: Theme.r; color: ma.containsMouse && can ? Theme.raised : Theme.panel; opacity: can ? 1 : .55; border { width: worn ? 2 : 1; color: worn ? Theme.accent : Qt.alpha(Theme.edge, .4) } Behavior on color { ColorAnimation { duration: Theme.ms } }
                    T1 { x: 14; y: 11; text: it.modelData.name; font.weight: Font.Bold } T1 { x: 14; y: 33; color: it.worn ? Theme.accent : Theme.dim; font.pixelSize: Theme.fs - 1; text: it.worn ? "Wearing" : it.own ? "Yours. Click to wear" : it.modelData.cost + " glints" }
                    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (Journal.buy(it.modelData)) w.glad = 30 } } } } } } }
}
