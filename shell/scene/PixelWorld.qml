import Quickshell
import QtQuick
import qs.core
import "pixelworlds.js" as W
import "paint.js" as P

// The original low-resolution pixel style.
Item {
    id: win
    anchors.fill: parent
    readonly property string world: Theme.world
    property bool custom; property bool covered
    readonly property int k: Math.max(2, Math.round(height / 200))
    readonly property int lw: Math.max(16, Math.ceil(width / k))
    readonly property int lh: Math.max(16, Math.ceil(height / k))
    property int tick: 0
    property var ps: []
    property var burst: []
    property var glint: null
    property real pipX: 40
    property int pipDir: 1
    property int pipRest: 0
    function reseed() { var n = Math.round(38 * App.density), a = []; for (var i = 0; i < n; i++) a.push(W.spawn(world, lw, lh)); ps = a; glint = null
        back.requestPaint(); drift.requestPaint(); land.requestPaint(); act.requestPaint() }
    onWorldChanged: reseed()
    onLwChanged: reseed()
    onLhChanged: reseed()
    Component.onCompleted: reseed()
    Connections { target: Config.s; function onDensityChanged() { win.reseed() } }

    Item {
        width: win.lw; height: win.lh; scale: win.k; transformOrigin: Item.TopLeft
        visible: !win.custom
        Canvas { id: back; width: win.lw; height: win.lh; smooth: false; onPaint: { if (W.known(win.world)) { W.back(getContext("2d"), width, height, win.world); return } var g = getContext("2d"), h = new Date().getHours(), L = P.light(h, Config.s.skyTime); g.clearRect(0, 0, width, height); g.save(); g.scale(.25, .25); if (P.draw[win.world]) for (var n = 0; n < 4; n++) P.draw[win.world](g, width * 4, height * 4, n, L, h, .45); g.restore(); W.posterize(g, width, height) } }
        Canvas { id: drift; width: win.lw * 2; height: win.lh; smooth: false; x: -((win.tick / 6 | 0) % win.lw); visible: W.known(win.world); onPaint: if (visible) W.drift(getContext("2d"), win.lw, height, win.world) }
        Canvas { id: land; width: win.lw; height: win.lh; smooth: false; visible: W.known(win.world); onPaint: if (visible) W.land(getContext("2d"), width, height, win.world) }
    }
    Canvas {
        id: act; width: win.lw; height: win.lh; scale: win.k; transformOrigin: Item.TopLeft; smooth: false
        onPaint: {
            var g = getContext("2d"), t = win.tick; g.clearRect(0, 0, width, height)
            if (!win.custom) W.actors(g, width, height, win.world, win.ps, t)
            var gy = W.ground(height)
            if (Config.s.companion) W.pip(g, win.pipX, gy - 10, win.pipRest > 0 ? 0 : (t >> 2) % 2, win.pipDir, t)
            if (win.glint && Config.s.glintHunt) { var q = win.glint, s = (t >> 2) % 3; W.R(g, "#fff8d0", q.x, q.y - 1 - s, 1, 3 + s * 2); W.R(g, "#fff8d0", q.x - 1 - s, q.y, 3 + s * 2, 1); W.R(g, "#ffc857", q.x - 1, q.y - 1, 3, 3) }
            win.burst.forEach(b => W.R(g, b.a < 5 ? "#fff8d0" : Theme.accent, b.x, b.y, 1, 1))
        }
    }
    Rectangle { anchors.fill: parent; color: "#0a1030"; visible: Config.s.nightTint && opacity > 0; readonly property int f: Config.s.nightFrom; readonly property int u: Config.s.nightTo; opacity: (f === u ? false : f > u ? (Theme.hourNow >= f || Theme.hourNow < u) : (Theme.hourNow >= f && Theme.hourNow < u)) ? Config.s.nightStrength / 100 : 0 }
    Timer {
        interval: 1000 / Math.max(4, Math.min(30, App.fps)); repeat: true
        running: Config.s.animate && !win.covered
        onTriggered: {
            win.tick++
            if (Config.s.companion) {
                if (win.pipRest > 0) win.pipRest--
                else { win.pipX += win.pipDir * 0.5; if (win.pipX > win.lw - 30) win.pipDir = -1; if (win.pipX < 8) win.pipDir = 1
                    if (Math.random() < 0.006) win.pipRest = 60; if (Math.random() < 0.002) win.pipDir *= -1 }
            }
            if (Config.s.glintHunt && !win.glint && Math.random() < 0.002) win.glint = { x: 40 + Math.random() * (win.lw - 60), y: 14 + Math.random() * (win.lh * 0.6) }
            if (win.burst.length) win.burst = win.burst.map(b => ({ x: b.x + b.vx, y: b.y + b.vy, vx: b.vx, vy: b.vy + 0.12, a: b.a + 1 })).filter(b => b.a < 14)
            act.requestPaint()
        }
    }
    function press(m) {
            var x = m.x / win.k, y = m.y / win.k, a = []
            if (win.glint && Config.s.glintHunt && Math.abs(win.glint.x - x) < 7 && Math.abs(win.glint.y - y) < 7) { win.glint = null; Journal.earn(1); App.blip("glint") }
            if (Config.s.animate && Config.s.clickSparks) { for (var i = 0; i < 9; i++) a.push({ x: x, y: y, vx: Math.cos(i * 0.7) * 1.3, vy: Math.sin(i * 0.7) * 1.3 - 0.5, a: 0 }); win.burst = win.burst.concat(a) }
    }
}
