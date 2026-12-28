import Quickshell.Io
import QtQuick
import qs.core
import "pip.js" as Fox

Item {
    id: p
    property real u: 1; property real span: 1920; property real baseY: 800; property real night: 0
    property string pose: "stand"; property int dir: 1; property real cx: 420; property int t: 0; property int wait: 60; property int glad: 0; property int still: 0; property real goal: -1; property bool shut: false; property real ear: 0; property string words: ""
    property bool forged; property string sheet: ""; property int frame: 10
    readonly property int pct: Math.abs(u - 1) < .06 ? 100 : Math.max(30, Math.round(u * 20) * 5)
    readonly property string want: forged ? [Journal.d.scarf, Journal.d.hat, Journal.d.lantern, pct].join(" ") : ""
    onWantChanged: { if (!want) sheet = ""; knit.kick() }
    // one helper at a time; an answer to an old question is dropped and the current one asked again
    Process { id: knit; property string doing: ""; function kick() { if (running || !p.want || p.want === doing) return; doing = p.want; command = [App.bin + "mosslight-scenes", "pip"].concat(doing.split(" ")); running = true }
        onExited: { if (doing !== p.want) { doing = ""; kick() } }
        stdout: StdioCollector { onStreamFinished: if (text.trim() && knit.doing === p.want) p.sheet = text.trim() } }
    signal sparkle(real x, real y)
    readonly property real s: u * 1.25
    readonly property bool camping: Journal.focusing
    onCampingChanged: if (camping) goal = span * .5; else { wait = 40; still = 0 }
    function hit(x, y) { return Math.abs(x - cx) < 60 * s && y > baseY - 80 * s && y < baseY + 12 }
    function pet() { glad = 70; still = 0; Journal.d.pets++; if (pose === "walk" || pose === "sleep") { pose = "sit"; goal = -1; wait = 200 } sparkle(cx, baseY - 60 * s); App.blip("pip"); if (Math.random() < .6) say("pet") }
    function call(x) { if (camping) return; goal = Math.max(60, Math.min(span - 60, x)); still = 0; if (Math.random() < .4) say("call") }
    function say(k) { if (!Config.s.pipTalk || !visible) return; var a = Fox.lines[k]; if (!a) return; words = a[Math.floor(Math.random() * a.length)].replace(/,? ?%n/, m => Config.s.heroName ? m.replace("%n", Config.s.heroName) : ""); bub.show = true; hush.restart() }
    function chat() { if (App.cpu > 80) { say("busy"); return } var h = new Date().getHours(); say(h < 5 || h >= 22 ? "night" : h < 11 ? "morning" : h < 18 ? "day" : "evening") }
    Timer { id: hush; interval: 5500; onTriggered: bub.show = false }
    Timer { interval: 540000; running: true; repeat: true; onTriggered: if (Math.random() < .7 && p.pose !== "sleep") p.chat() }
    Timer { interval: 3500; running: true; onTriggered: p.say("hello") }
    function step() {
        var d = 30 / App.fps; t++; if (glad > 0) glad--; still++
        shut = glad > 0 || (t % 130) < 5; ear = (t % 210) < 14 ? Math.sin(t * .9) * .18 : 0
        if (goal >= 0) { var q = goal - cx; if (Math.abs(q) < 4) { goal = -1; pose = camping ? "sit" : "stand"; if (camping) dir = 1; wait = 90 } else { dir = q > 0 ? 1 : -1; cx += dir * Math.min(Math.abs(q), 2.6 * u * d); pose = "walk" } }
        else if (camping) pose = "sit"
        else if ((wait -= d) <= 0) { var c = Math.random(); if (pose === "sleep" && c < .8) wait = 600; else if (still > 1500 && (night > .5 ? c < .6 : c < .15)) { pose = "sleep"; wait = 1200 } else if (c < .5) { goal = 80 + Math.random() * (span - 160) } else { pose = c < .8 ? "sit" : "stand"; wait = 150 + Math.random() * 300; if (Math.random() < .3) dir *= -1 } }
        if (sheet) { var q0 = t * d
            frame = pose === "walk" ? Math.floor(q0 * .6) % 10 : pose === "sleep" ? 18 + (Math.floor(q0 / 40) & 1) : pose === "sit" ? (shut ? 16 + (Math.floor(q0 / 8) & 1) : 12 + Math.floor(q0 / 12) % 4) : shut ? 11 : 10 }
        else if (pose === "walk" || t % (pose === "sleep" ? 4 : 2) === 0) cv.requestPaint()
    }
    Item { id: spr; visible: !!p.sheet; clip: true; width: Math.floor(4760 * p.pct / 100) / 20; height: Math.floor(220 * p.pct / 100); x: Math.round(p.cx - width / 2); y: Math.round(p.baseY - height + 57.5 * p.pct / 100)
        Image { source: p.sheet ? App.fileUrl(p.sheet) : ""; mirror: p.dir < 0; smooth: false; x: -Math.round((p.dir < 0 ? 19 - p.frame : p.frame) * spr.width) } }
    Image { visible: !!p.sheet; source: Journal.d.lantern === "moon" ? "sprites/cool.png" : "sprites/warm.png"; width: 130 * p.u; height: width; opacity: .55; x: Math.round(p.cx + p.dir * (p.pose === "sit" ? 37 : p.pose === "sleep" ? 55 : 62) * p.u - width / 2); y: Math.round(p.baseY - (p.pose === "sit" || p.pose === "sleep" ? 9 : 32) * p.u - height / 2) }
    Canvas { id: cv; visible: !p.sheet; width: Math.round(190 * p.s); height: Math.round(176 * p.s); x: Math.round(p.cx - width / 2); y: Math.round(p.baseY - height + 46 * p.s)
        onPaint: { var g = getContext("2d"); g.clearRect(0, 0, width, height); g.save(); g.translate(width / 2, height - 46 * p.s); g.scale(p.s * p.dir, p.s); Fox.draw(g, { t: p.t * (30 / App.fps), pose: p.pose, shut: p.shut, happy: p.glad > 0, ear: p.ear, hop: p.glad > 40 && p.pose === "stand" ? Math.abs(Math.sin(p.glad * .3)) * 9 : 0, tilt: p.pose === "sit" && (p.t % 700) > 600 ? -.16 : 0, scarf: Journal.d.scarf, hat: Journal.d.hat, lantern: Journal.d.lantern }); g.restore() } }
    Text { visible: p.pose === "sleep"; x: p.cx + 26 * p.s * p.dir; y: p.baseY - 60 * p.s - (p.t % 90) / 4; opacity: 1 - (p.t % 90) / 90; text: "z"; color: "#ffffff"; font { family: Theme.font; pixelSize: 22 * p.u; bold: true } }
    Rectangle { id: bub; property bool show: false; opacity: show ? 1 : 0; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: Theme.ms } }
        width: bt.width + 30; height: bt.height + 20; radius: p.forged ? 3 : 18; color: p.forged ? "#e8d7ad" : "#fff8e8"; border { width: p.forged ? 2 : 1; color: p.forged ? "#8c6a38" : "#e2cfa6" } x: Math.round(Math.max(44, Math.min(p.span - width - 44, p.cx - width / 2))); y: Math.round(p.baseY - 96 * p.s - height - (show ? 0 : -8)); Behavior on y { NumberAnimation { duration: Theme.ms; easing.type: Easing.OutBack } }
        Rectangle { width: 14; height: 14; rotation: 45; color: parent.color; y: parent.height - 8; x: Math.max(16, Math.min(parent.width - 30, p.cx - parent.x - 7)) }
        Text { id: bt; anchors.centerIn: parent; width: Math.min(280, implicitWidth); wrapMode: Text.Wrap; text: p.words; color: "#4a352f"; textFormat: Text.PlainText; font { family: Theme.block ? "Nunito" : Theme.font; pixelSize: p.forged ? 18 : 16; weight: Font.DemiBold } } }
}
