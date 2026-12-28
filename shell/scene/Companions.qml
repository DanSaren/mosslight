import QtQuick
import qs.core
// Everybody who lives here, in one band of ground.
Item { id: a; property real u: 1; property real span: width; property real baseY; property real night; property bool pixel; property int k: 1; property bool active: true
    signal sparkle(real x, real y)
    Repeater { id: rep; model: Config.s.companion ? Friends.here : []
        Companion { required property var modelData; required property int index; def: modelData; rank: index; u: a.u; span: a.span; baseY: a.baseY + (index % 2) * 7 * a.u; night: a.night; pixel: a.pixel; k: a.k; active: a.active; onSparkle: (x, y) => a.sparkle(x, y) } }
    function each(f) { for (var i = 0; i < rep.count; i++) { var c = rep.itemAt(i); if (c) f(c) } }
    function say(about) { var c = rep.itemAt(0); if (c) c.say(about) }
    function call(x) { each(c => c.call(x)) }
    function petAt(x, y) { var done = false; each(c => { if (!done && c.hit(x, y)) { c.pet(); done = true } }); return done }
    Connections { target: App; function onPip(kind) { a.say(kind) } }
}
