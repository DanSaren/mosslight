import Quickshell
import QtQuick
import qs.core
import qs.kit
// A clock with hands, and the sun and moon where they are in the sky.
Item { id: a; implicitWidth: 230; implicitHeight: 230
    SystemClock { id: c; precision: Config.s.clockSeconds ? SystemClock.Seconds : SystemClock.Minutes }
    readonly property real hour: c.date.getHours() + c.date.getMinutes() / 60
    readonly property real moon: ((c.date.getTime() / 86400000 - 10962.76) / 29.530588) % 1
    readonly property string phase: ["New moon", "Waxing crescent", "First quarter", "Waxing gibbous", "Full moon", "Waning gibbous", "Last quarter", "Waning crescent"][Math.floor(moon * 8 + .5) % 8]
    readonly property string look: String(Theme.edge) + Theme.accent + Theme.text + Theme.panel + Math.floor(hour * 4) + (Theme.block ? 1 : 0); onLookChanged: face.requestPaint()
    Canvas { id: face; anchors.fill: parent
        onPaint: { var g = getContext("2d"), r = 108, k = Theme.ring; g.reset(); g.translate(115, 115); var q = g.createRadialGradient(0, -20, 10, 0, 0, r), day = a.hour > 6 && a.hour < 19; q.addColorStop(0, String(Qt.lighter(Theme.panel, 1.5))); q.addColorStop(1, String(Theme.bg)); g.globalAlpha = .93; g.fillStyle = q; g.beginPath(); g.arc(0, 0, r, 0, 6.2832); g.fill(); g.globalAlpha = 1
            // the sky of today: night below, day above
            for (var i = 0; i < 48; i++) { var h = i / 2, x = h / 24 * 6.2832 + 1.5708, lit = Math.max(0, Math.cos((h - 13) / 24 * 6.2832)); g.strokeStyle = String(Qt.rgba(.10 + .75 * lit, .14 + .60 * lit, .38 + .30 * lit, 1)); g.lineWidth = 11; g.beginPath(); g.arc(0, 0, r - 13, x, x + .135); g.stroke() }
            q = g.createLinearGradient(-r, -r, r, r); q.addColorStop(0, k[0]); q.addColorStop(1, k[1]); g.strokeStyle = q; g.lineWidth = 7; g.beginPath(); g.arc(0, 0, r - 3, 0, 6.2832); g.stroke(); g.lineWidth = 2; g.beginPath(); g.arc(0, 0, r - 20, 0, 6.2832); g.stroke()
            for (i = 0; i < 60; i++) { var big = i % 5 === 0, t = i / 60 * 6.2832; g.strokeStyle = big ? String(Theme.accent) : String(Qt.alpha(Theme.text, .4)); g.lineWidth = big ? 3 : 1; g.beginPath(); g.moveTo(Math.sin(t) * (r - 24), -Math.cos(t) * (r - 24)); g.lineTo(Math.sin(t) * (r - (big ? 34 : 29)), -Math.cos(t) * (r - (big ? 34 : 29))); g.stroke() }
            var s = a.hour / 24 * 6.2832 + 1.5708, X = Math.cos(s + Math.PI * 0) * (r - 13), Y = Math.sin(s) * (r - 13); g.fillStyle = "#ffd75a"; g.beginPath(); g.arc(X, Y, 8, 0, 6.2832); g.fill(); g.strokeStyle = "#8a4a10"; g.lineWidth = 1.5; g.stroke()
            // tonight's moon, small, above the middle
            var R = 13, wax = a.moon < .5, m = Math.cos(a.moon * 6.2832); g.save(); g.translate(0, 40); g.fillStyle = "#2a3048"; g.beginPath(); g.arc(0, 0, R, 0, 6.2832); g.fill(); g.fillStyle = "#fff6d8"; g.beginPath(); for (i = 0; i <= 24; i++) { t = -1.5708 + i / 24 * 3.1416; g.lineTo(Math.cos(t) * R * (wax ? 1 : -1), Math.sin(t) * R) } for (i = 24; i >= 0; i--) { t = -1.5708 + i / 24 * 3.1416; g.lineTo(Math.cos(t) * R * m * (wax ? 1 : -1), Math.sin(t) * R) } g.fill(); g.restore() } }
    component Hand: Item { id: hd; property real turn; property real len; property real wide; property color c; anchors.centerIn: parent; width: 1; height: 1; rotation: turn; Rectangle { width: hd.wide; height: hd.len; x: -width / 2; y: -height + 10; radius: Theme.block ? 0 : width / 2; color: hd.c; border { width: 1; color: "#80000000" } antialiasing: true } }
    Hand { turn: (a.hour % 12) * 30; len: 58; wide: 7; c: Theme.text } Hand { turn: c.date.getMinutes() * 6; len: 84; wide: 4.5; c: Theme.text } Hand { visible: Config.s.clockSeconds; turn: c.date.getSeconds() * 6; len: 88; wide: 2; c: Theme.accent }
    Rectangle { anchors.centerIn: parent; width: 14; height: 14; radius: 7; color: Theme.accent; border { width: 2; color: Qt.darker(Theme.accent, 2) } }
    HoverHandler { id: h } HoverTip { over: h.hovered; title: Qt.formatDateTime(c.date, "dddd d MMMM"); text: a.phase } }
