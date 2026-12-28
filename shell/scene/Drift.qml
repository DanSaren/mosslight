import QtQuick
import qs.core
// What drifts through the air: a few leaves, fireflies, snow... Few, small and slow, so that the painting stays what you look at.
// "air" in a world.json chooses from KINDS; Settings > World has a slider for how many.
Item { id: d
    property string kind; property real u: 1; property int k: 1; property bool alive
    // n: how many. size, and "of" its picture. v: how it moves in a second, right and down; sway: how far to the sides, and how fast.
    // spin: how it turns. shine: it comes and goes. dot: its colour in the pixel look
    readonly property var kinds: ({
        rain:   { n: 34, size: 3, tall: 30, v: [-60, 620], sway: [0, 0], o: .42, tilt: 7, dot: "#a8c4e8" },
        snow:   { n: 30, size: 8, v: [4, 30], sway: [14, .5], o: .85, dot: "#ffffff" },
        fly:    { n: 9, size: 22, v: [0, 0], sway: [46, .22], shine: .55, low: .45, dot: "#e8ff8a" },
        leaf:   { n: 5, size: 13, v: [20, 15], sway: [22, .5], spin: 26, o: .9, dot: "#d8943c" },
        petal:  { n: 7, size: 11, v: [18, 13], sway: [20, .5], spin: 30, o: .9, dot: "#ffb8d0" },
        seed:   { n: 6, size: 17, v: [14, 5], sway: [26, .35], spin: 10, o: .85, dot: "#fff6dc" },
        spore:  { n: 9, size: 12, v: [2, -7], sway: [18, .4], shine: .4, dot: "#7ff0d0" },
        ember:  { n: 8, size: 9, v: [5, -20], sway: [12, .8], shine: .9, dot: "#ff9a3c" },
        bubble: { n: 7, size: 13, v: [0, -26], sway: [8, 1.1], o: .6, dot: "#a8e8ff" },
        sand:   { n: 9, size: 7, of: "dust", v: [46, 5], sway: [6, .6], o: .4, dot: "#e8c890" },
        dust:   { n: 9, size: 9, v: [2, -3], sway: [12, .25], shine: .3, dot: "#d8c8a0" },
        page:   { n: 2, size: 22, v: [10, 5], sway: [30, .35], spin: 12, o: .8, dot: "#f4e8cc" },
        spray:  { n: 5, size: 20, of: "puff", v: [10, -4], sway: [8, .3], o: .10, dot: "#e0f4ff" } })
    readonly property var is: kinds[kind] || null
    readonly property bool weather: kind === "rain" || kind === "snow"
    property real t: 0
    Timer { interval: 1000 / Math.min(App.fps, d.weather ? 24 : 16); repeat: true; running: d.alive && !!d.is && rep.count > 0; onTriggered: d.t += interval / 1000 }
    Repeater { id: rep; model: d.is && Config.s.animate && d.width > 50 ? Math.round(d.is.n * App.density) : 0
        Item { id: m; required property int index
            readonly property var q: d.is; readonly property real f: rnd(1) * 6.28; readonly property real near: .6 + rnd(2) * .7                   // nearer ones are larger and faster
            function rnd(n) { var s = Math.sin(index * 127.1 + n * 311.7) * 43758.5453; return s - Math.floor(s) }
            function wrap(v, n) { var w = n + 80; return ((v % w) + w) % w - 40 }
            function snap(v) { return d.k > 1 ? Math.round(v / d.k) * d.k : Math.round(v) }
            readonly property real sw: q ? Math.sin(d.t * q.sway[1] * near * 6.28 * .5 + f) * q.sway[0] * d.u : 0
            x: q ? snap(wrap(rnd(3) * d.width + (q.v[0] * d.t) * near * d.u, d.width) + sw) : 0
            y: q ? snap(q.low ? d.height * (q.low + rnd(4) * .42) + Math.cos(d.t * .3 * z + f * 2) * 26 * d.u : wrap(rnd(4) * d.height + (q.v[1] * d.t) * near * d.u, d.height)) : 0
            opacity: !q ? 0 : q.shine ? Math.round(Math.max(0, .12 + .75 * Math.sin(d.t * q.shine * near * 2 + f)) * 24) / 24 : q.o
            visible: opacity > 0
            Image { visible: d.k === 1; source: d.k === 1 && m.q ? "sprites/" + (m.q.of || d.kind) + ".png" : ""; width: m.q ? Math.round(m.q.size * m.near * Math.max(.7, d.u)) : 0; height: m.q && m.q.tall ? Math.round(m.q.tall * m.near * d.u) : width; rotation: !m.q ? 0 : m.q.tilt || (m.q.spin ? Math.round((Math.sin(d.t * .5 * m.near + m.f) * m.q.spin * 2) / 6) * 6 : 0) }
            Rectangle { visible: d.k > 1; width: d.k; height: d.kind === "rain" ? d.k * 3 : d.k; color: m.q ? m.q.dot : "white" } } }
}
