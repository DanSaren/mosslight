.pragma library
// Small helpers for drawing on a Canvas.
function vgrad(g, y0, y1, stops) { var q = g.createLinearGradient(0, y0, 0, y1); stops.forEach(function (c, i) { q.addColorStop(i / (stops.length - 1), c) }); return q }
function ell(g, x, y, rx, ry, c) { g.save(); g.translate(x, y); g.scale(rx, ry); g.beginPath(); g.arc(0, 0, 1, 0, 6.2832); g.restore(); g.fillStyle = c; g.fill() }
function dot(g, x, y, r, c) { g.fillStyle = c; g.beginPath(); g.arc(x, y, r, 0, 6.2832); g.fill() }
