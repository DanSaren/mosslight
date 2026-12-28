import QtQuick
import qs.core
import qs.kit

Row { id: r; property var bar; spacing: 6
    Repeater { model: [["Processor", App.stat.cpu / 100], ["Memory", App.stat.memUsed / App.stat.memTotal]]
        Item { id: o; required property var modelData; required property int index; width: 38; height: 38
            Canvas { id: cv; anchors.fill: parent; readonly property int lv: Math.max(2, Math.round(o.modelData[1] * 24)); readonly property var c: Theme.orbs[o.index]; readonly property var k: Theme.ring; onLvChanged: requestPaint(); onCChanged: requestPaint()
                onPaint: { var g = getContext("2d"), y = 34 - 30 * lv / 24; g.clearRect(0, 0, 38, 38); var e = g.createRadialGradient(19, 24, 1, 19, 19, 16); e.addColorStop(0, c[1]); e.addColorStop(1, String(Qt.darker(c[1], 1.7))); g.fillStyle = e; g.beginPath(); g.arc(19, 19, 16, 0, 6.2832); g.fill(); g.save(); g.beginPath(); g.arc(19, 19, 14.5, 0, 6.2832); g.clip()
                    var q = g.createLinearGradient(0, y - 4, 0, 34); q.addColorStop(0, c[0]); q.addColorStop(1, c[1]); g.fillStyle = q; g.beginPath(); g.moveTo(0, y); g.bezierCurveTo(12, y - 3.5, 26, y + 3.5, 38, y); g.lineTo(38, 38); g.lineTo(0, 38); g.fill(); g.strokeStyle = "rgba(255,255,255,.55)"; g.lineWidth = 1; g.beginPath(); g.moveTo(0, y); g.bezierCurveTo(12, y - 3.5, 26, y + 3.5, 38, y); g.stroke(); g.restore()
                    g.fillStyle = "rgba(255,255,255,.26)"; g.beginPath(); g.ellipse(11, 6, 12, 7); g.fill(); q = g.createLinearGradient(0, 0, 38, 38); q.addColorStop(0, k[0]); q.addColorStop(1, k[1]); g.strokeStyle = q; g.lineWidth = 2.8; g.beginPath(); g.arc(19, 19, 16.4, 0, 6.2832); g.stroke() } }
            MouseArea { id: a; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: App.launch("tasks") }
            HoverTip { over: a.containsMouse; title: o.modelData[0] + "  " + Math.round(o.modelData[1] * 100) + "%"; text: o.index ? Files.size(App.stat.memUsed) + " of " + Files.size(App.stat.memTotal) : App.cores + " cores" } } }
}
