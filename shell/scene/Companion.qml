import QtQuick
import qs.core
import qs.kit

// One companion on the desktop: where it goes, what it does and says. How it looks is kit/Friend.qml, who it is
// shell/companions/<id>.json. It keeps its own time: while it moves it is redrawn with every picture of the screen,
// however slowly the scenery goes, and since that is a small spot it costs little.
Item {
    id: p
    property var def; property int rank: 0                // 0 leads the way and does most of the talking
    property real u: 1; property real span: 1920; property real baseY: 800; property real night: 0
    property bool pixel: false; property int k: 1         // the pixel style moves in steps of k
    property bool active: true                            // somebody can see it
    property string pose: "stand"; property int dir: 1; property real cx: 420 + rank * 150; property real goal: -1
    property real t: Math.random(); property real wait: 2 + rank * 1.7; property real still: 0; property real glad: 0; property real going: 0; property real air: 0
    property string words: ""
    signal sparkle(real x, real y)
    readonly property real unit: 12.5 * u                 // the measure used in the .json files
    readonly property bool camping: Journal.focusing
    readonly property var loops: def.loops || ({})
    readonly property bool moving: goal >= 0
    visible: Config.s.companion

    onCampingChanged: if (camping) go(span * .5 - rank * 95 * u); else { wait = 1.5; still = 0 }
    function hit(x, y) { return visible && Math.abs(x - cx) < 62 * u && y > baseY - 96 * u && y < baseY + 12 }
    function take(what) { if (pose !== what) { pose = what; t = 0 } }
    function go(x) { goal = Math.max(60 * u, Math.min(span - 60 * u, x)); if (Math.abs(goal - cx) < 5) goal = -1; else if (pose !== "walk") going = 0; still = 0 }
    function pet() { glad = 2.4; still = 0; goal = -1; Journal.d.pets++; take("happy"); sparkle(cx, baseY - 60 * u); App.blip("pip"); if (Math.random() < .6) say("pet") }
    function call(x) { if (camping) return; glad = 0; go(x + (rank ? (rank % 2 ? -1 : 1) * Math.ceil(rank / 2) * 90 * u : 0)); if (!rank && Math.random() < .4) say("call") }
    function say(about) { if (!Config.s.pipTalk || !visible) return; var w = Friends.words(def, about); if (!w) return; words = w; bub.show = true; hush.restart() }
    function chat() { if (App.cpu > 80) { say("busy"); return } var h = new Date().getHours(); say(h < 5 || h >= 22 ? "night" : h < 11 ? "morning" : h < 18 ? "day" : "evening") }
    Timer { id: hush; interval: 5500; onTriggered: bub.show = false }
    Timer { interval: 540000 + p.rank * 170000; running: true; repeat: true; onTriggered: if (Math.random() < .7 && p.pose !== "sleep") p.chat() }
    Timer { interval: 3500; running: !p.rank; onTriggered: p.say("hello") }

    // ---- time passes: d is in seconds
    function step(d) {
        t += d / (loops[pose] || 2.6); still += d
        if (glad > 0) { glad -= d; if (glad <= 0) { take("sit"); wait = 4 } return }
        if (moving) {
            var left = goal - cx, far = Math.abs(left), fly = def.gait === "fly"; going += d; take("walk"); dir = left > 0 ? 1 : -1
            // a hop only gets ahead while it is in the air
            var pace = def.gait === "hop" ? (t % 1 > .25 && t % 1 < .85 ? 1.67 : 0) : Math.min(1, .3 + going * 2.4)
            cx += dir * Math.min(far, (def.speed || 4.8) * unit * pace * d)
            // flyers rise at first and come down in time
            var up = !fly ? 1 : far < (def.speed || 4.8) * unit * .55 ? 0 : 1; air += Math.max(-d * 2.2, Math.min(d * 2.6, up - air))
            if (Math.abs(goal - cx) < 1) { goal = -1; air = 0; take(camping ? "sit" : "stand"); if (camping) dir = 1; wait = 3 }
            return
        }
        if (camping) { take("sit"); return }
        wait -= d; if (wait > 0) return
        var c = Math.random(), tired = (night > .5 ? .6 : .15) * (def.nap || 1)
        if (pose === "sleep" && c < .8) wait = 20
        else if (still > 50 && c < tired) { take("sleep"); wait = 40 }
        else if (c < .5) go(80 * u + Math.random() * (span - 160 * u))
        else { take(c < .8 ? "sit" : "stand"); wait = 5 + Math.random() * 10; if (Math.random() < .3) dir *= -1 }
    }
    readonly property bool quick: moving || glad > 0
    readonly property bool brisk: Config.s.friendFps > 30 && !(Config.s.easeOff && App.working && App.drawn)
    FrameAnimation { running: p.active && p.visible && p.quick && p.brisk; onTriggered: p.step(Math.min(.1, frameTime)) }
    Timer { interval: 33; repeat: true; running: p.active && p.visible && p.quick && !p.brisk; onTriggered: p.step(.033) }
    Timer { interval: 80; repeat: true; running: p.active && p.visible && !p.quick; onTriggered: p.step(.08) }

    // ---- what there is to see
    function snap(v) { return p.k > 1 ? Math.round(v / p.k) * p.k : Math.round(v) }
    readonly property real drop: def.gait === "fly" && pose === "walk" ? (1 - air) * (def.rise === undefined ? 3.1 : def.rise) * unit * (def.glow ? 0 : 1) : 0
    readonly property var shine: Journal.d.lantern !== "none" || def.lantern ? (def.light || {})[pose] || null : null
    Image { visible: !!p.def.glow && !p.pixel; source: p.def.glow ? "sprites/" + p.def.glow.sprite + ".png" : ""; width: visible ? p.def.glow.size * p.u : 0; height: width; opacity: .7; readonly property var q: p.def.glow ? (p.pose === "sleep" ? p.def.glow.low : p.def.glow.at) : [0, 0]; x: Math.round(p.cx + p.dir * q[0] * p.unit - width / 2); y: Math.round(p.baseY - q[1] * p.unit - height / 2) }
    Friend { id: spr; who: p.def; pose: p.pose; t: p.t; flip: p.dir < 0; pixel: p.pixel; zoom: p.k
        pct: p.pixel ? 20 : Math.abs(p.u - 1) < .06 ? 100 : Math.max(30, Math.round(p.u * 20) * 5)
        x: p.snap(p.cx - width / 2); y: p.snap(p.baseY - height + ground + p.drop) }
    Image { visible: !!p.shine && spr.ready && !p.pixel; source: "sprites/" + ({ moon: "cool", rose: "violet" }[Journal.d.lantern] || "warm") + ".png"; width: 130 * p.u; height: width; opacity: .55; x: p.shine ? Math.round(p.cx + p.dir * p.shine[0] * p.unit - width / 2) : 0; y: p.shine ? Math.round(p.baseY - p.shine[1] * p.unit - height / 2 + p.drop) : 0 }
    Repeater { model: p.pose === "sleep" ? 2 : 0; Text { required property int index; readonly property real a: (p.t * .8 + index * .5) % 1; x: p.cx + (24 + a * 16) * p.u * p.dir; y: p.baseY - (58 + a * 34) * p.u; opacity: Math.min(1, a * 5) * (1 - a); text: "z"; color: "#ffffff"; style: Text.Outline; styleColor: "#30101018"; font { family: Theme.font; pixelSize: (16 + a * 9) * p.u; bold: true } } }
    Rectangle { id: bub; property bool show: false; readonly property bool carved: Theme.art; opacity: show ? 1 : 0; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: Theme.ms } }
        width: bt.width + 30; height: bt.height + 20; radius: Theme.block ? 0 : carved ? 3 : 18; color: carved ? "#e8d7ad" : "#fff8e8"; border { width: Theme.block ? 3 : carved ? 2 : 1; color: carved ? "#8c6a38" : Theme.block ? "#3a2430" : "#e2cfa6" } x: Math.round(Math.max(44, Math.min(p.span - width - 44, p.cx - width / 2))); y: Math.round(p.baseY - 118 * p.u - height - (show ? 0 : -8)); Behavior on y { enabled: bub.show; NumberAnimation { duration: Theme.ms; easing.type: Easing.OutBack } }
        Rectangle { width: 14; height: 14; rotation: 45; color: parent.color; y: parent.height - 8; x: Math.max(16, Math.min(parent.width - 30, p.cx - parent.x - 7)) }
        Text { id: bt; anchors.centerIn: parent; width: Math.min(280, implicitWidth); wrapMode: Text.Wrap; text: p.words; color: "#4a352f"; textFormat: Text.PlainText; font { family: Theme.block ? "Nunito" : Theme.font; pixelSize: bub.carved ? 18 : 16; weight: Font.DemiBold } } }
}
