import QtQuick
import qs.core
import "../kit/draw.js" as P
// The fire that companions sit at while you concentrate. Logs that lie still, and one small flame.
Item { id: c; property real u: 1; property bool alive; property int f: 0; width: 170 * u; height: 130 * u
    Image { source: "sprites/warm.png"; width: 260 * c.u; height: width; anchors.horizontalCenter: parent.horizontalCenter; y: c.height - height * .66; opacity: .5 }
    Canvas { anchors.fill: parent; onWidthChanged: requestPaint(); onPaint: { var g = getContext("2d"), s = width / 170; g.clearRect(0, 0, width, height); g.save(); g.scale(s, s); P.ell(g, 85, 116, 46, 9, "rgba(20,10,8,.35)"); g.lineCap = "round"; [["#4a2f24", 13], ["#7a5038", 8]].forEach(q => { g.strokeStyle = q[0]; g.lineWidth = q[1]; g.beginPath(); g.moveTo(52, 116); g.lineTo(116, 106); g.moveTo(54, 105); g.lineTo(118, 117); g.stroke() }); g.restore() } }
    Image { source: "sprites/hearth" + c.f + ".png"; width: Math.round(84 * c.u); height: Math.round(63 * c.u); anchors.horizontalCenter: parent.horizontalCenter; y: c.height - 78 * c.u }
    Timer { interval: 110; repeat: true; running: c.alive && c.visible; onTriggered: c.f = (c.f + 1) % 24 }
}
