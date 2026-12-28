import QtQuick
import qs.core
// A handful of sparks in the colours of the current school: go(howMany) from the middle of this item,
// or puff(x, y, howMany) from a point in it. Costs nothing while it rests.
Item { id: b; property real reach: 46; property real rise: 0; property int ms: 620
    function go(n) { puff(width / 2, height / 2, n) }
    function puff(x, y, n) { if (!Theme.ms || !Config.s.magicSparks) return; if (rep.count > 60) return; for (var i = 0; i < (n || 10); i++) { var a = Math.random() * 6.283, d = reach * (.35 + Math.random() * .75); bag.append({ px: x, py: y, dx: Math.cos(a) * d, dy: Math.sin(a) * d - rise, late: Math.random() * 90, big: 13 + Math.random() * 15 }) } }
    ListModel { id: bag }
    // all gone at once, when the last one has burnt out
    Timer { interval: b.ms + 140; running: bag.count > 0; onTriggered: bag.clear() }
    Repeater { id: rep; model: bag
        Image { id: s; required property real px; required property real py; required property real dx; required property real dy; required property real late; required property real big; property real t: 0
            source: Theme.sparkPic; width: big; height: big; opacity: t <= 0 ? 0 : 1 - t * t; x: px + dx * (1 - (1 - t) * (1 - t)) - big / 2; y: py + dy * (1 - (1 - t) * (1 - t)) - big / 2; rotation: Theme.school.spark === "leaf" ? dx * 6 + t * 160 : 0
            SequentialAnimation { running: true; PauseAnimation { duration: s.late } NumberAnimation { target: s; property: "t"; from: 0; to: 1; duration: b.ms } } } }
}
