import QtQuick
import qs.core
// A world of your own that has no picture yet: a sky and a few hills in its colours. Drawn once.
Canvas { id: c; readonly property var p: Theme.worldNow.palette || Theme.p; onPChanged: requestPaint(); onWidthChanged: requestPaint(); onHeightChanged: requestPaint()
    onPaint: { var g = getContext("2d"), W = width, H = height, s = g.createLinearGradient(0, 0, 0, H); s.addColorStop(0, String(p.bg)); s.addColorStop(.62, String(p.edge)); s.addColorStop(1, String(p.accent)); g.fillStyle = s; g.fillRect(0, 0, W, H)
        g.fillStyle = String(Qt.alpha(p.accent, .85)); g.beginPath(); g.arc(W * .72, H * .34, H * .06, 0, 6.29); g.fill()
        for (var i = 0; i < 5; i++) { var y = H * (.58 + i * .085); g.fillStyle = String(Qt.tint(p.edge, Qt.alpha(p.bg, .30 + i * .16))); g.beginPath(); g.moveTo(0, H); for (var x = 0; x <= W; x += 12) g.lineTo(x, y + Math.sin(x / W * (5 + i * 1.7) + i * 2.1) * H * (.045 - i * .006) + Math.sin(x / W * 17 + i) * H * .008); g.lineTo(W, H); g.fill() } }
}
