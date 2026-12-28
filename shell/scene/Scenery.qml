import Quickshell
import Quickshell.Io
import QtQuick
import qs.core
import "paint.js" as P

// A painted scene in four parallax layers, with weather, wildlife and companions.
Item {
    id: r
    property bool custom; property bool covered; property bool forged
    // Forged: "pic" is the prefix of a rendered picture already fitted to this screen, empty until it is ready
    property string pic: ""; property string wantPic: ""; property var lamps: []
    readonly property string phase: Config.s.skyTime !== "auto" ? Config.s.skyTime : hour < 6 || hour >= 20 ? "night" : hour < 9 ? "dawn" : hour < 16.5 ? "day" : "dusk"
    readonly property bool live: !pic && !custom && (!forged || none)   // drawing the scene ourselves
    function fetch() { if (!forged || custom || width < 100 || !shown) { pic = ""; lamps = []; wantPic = ""; return } var k = [shown, phase, Math.round(width) + 2 * pad, Math.round(height) + 32].join(" "); if (k === wantPic) return; wantPic = k; none = false; fit.kick() }
    onForgedChanged: { fit.doing = ""; wantPic = ""; fetch() }
    onPhaseChanged: fetch()
    onShownChanged: fetch()
    onCustomChanged: fetch()
    onPicChanged: snap.restart()
    Process { id: fit; property string doing: ""; function kick() { if (running || !r.wantPic || r.wantPic === doing) return; doing = r.wantPic; command = [App.bin + "mosslight-scenes", "fit"].concat(doing.split(" ")); running = true }
        onExited: { if (doing !== r.wantPic) { doing = ""; kick() } }
        stdout: SplitParser { onRead: l => { if (!r.forged || fit.doing !== r.wantPic) return; var i = l.indexOf("\t"); if (i > 0) { try { var q = JSON.parse(l.slice(i + 1)).lamps; r.pic = l.slice(0, i); r.lamps = q; r.none = false } catch (e) { r.none = true } } else if (l === "none") { r.pic = ""; r.lamps = []; r.none = true } r.reseed() } } }
    // a saved picture that will not open is thrown away and made again, once; after that, paint the scene
    property string mended: ""
    function mend() { if (!pic) return; if (pic.indexOf("/art/") >= 0 || mended === pic) { pic = ""; lamps = []; none = true; return } mended = pic; bin.command = ["rm", "-f", pic + "-bg.png", pic + "-fg.png"]; pic = ""; bin.running = true }
    Process { id: bin; onExited: { fit.doing = ""; r.wantPic = ""; r.fetch() } }
    property bool none: false   // no picture for this place: paint it ourselves
    property real mx: 0; property real my: 0
    property string world: Theme.world
    property real hour: 12
    readonly property var li: P.light(hour, Config.s.skyTime)
    readonly property bool outdoors: Theme.worldNow.outdoors !== false
    readonly property string weather: !outdoors ? "clear" : Config.s.weather !== "auto" ? (Config.s.weather === "rain" && Theme.worldNow.cold ? "snow" : Config.s.weather) : sky
    property string sky: "clear"
    readonly property real gy: P.ground(height)
    readonly property real u: height / 1080
    readonly property int pad: 36
    property int t: 0
    property int rev: 0
    readonly property int slow: t >> 1  // big soft things need fewer updates
    property real px: 0
    property real py: 0
    property var parts: []
    property var glint: null
    onWeatherChanged: { App.weather = weather; reseed(); if (weather === "rain") App.pip("rain") }
    function fog(a) { var c = P.mix(li.s[2], [255, 255, 255], .3); return Qt.rgba(c[0] / 255, c[1] / 255, c[2] / 255, a) }
    function clock() { var d = new Date(); hour = d.getHours() + d.getMinutes() / 60 }
    function repaint() { rev++; mill.requestPaint(); snap.restart() }
    function redo() { veil.opacity = 1; swap.restart() }
    onWidthChanged: { repaint(); reseed(); fetch() }
    onHeightChanged: { repaint(); reseed(); fetch() }
    onLiChanged: repaint()
    Component.onCompleted: { clock(); shown = world; reseed() }
    property string shown: ""
    onWorldChanged: if (shown) redo()
    Timer { id: swap; interval: Theme.ms ? 320 : 1; onTriggered: { r.shown = r.world; r.repaint(); r.reseed(); lift.restart() } }
    Timer { id: lift; interval: 60; onTriggered: veil.opacity = 0 }
    Timer { interval: 600000; running: true; repeat: true; triggeredOnStart: true; onTriggered: r.clock() }
    Timer { interval: 1500000; running: Config.s.weather === "auto"; repeat: true; triggeredOnStart: true; onTriggered: { var q = Math.random(); r.sky = q < .55 ? "clear" : q < .75 ? "mist" : Theme.worldNow.cold ? "snow" : Theme.worldNow.dry ? "clear" : "rain" } }
    Timer { id: late; property var shot: null; interval: 300; onTriggered: { if (shot) shot.saveToFile(App.home + "/.cache/mosslight-lock.png"); shot = null } }  // never write through the link
    // a still of the scene for the lock screen
    Timer { id: snap; interval: 2500; onTriggered: if (r.pic) App.run(["ln", "-sfn", r.pic + "-bg.png", App.home + "/.cache/mosslight-lock.png"]); else if (!r.custom && r.width > 100 && !r.covered) stage.grabToImage(i => { App.run(["rm", "-f", App.home + "/.cache/mosslight-lock.png"]); late.shot = i; late.restart() }) }

    component Layer: Item { id: ly; property int n; property real depth; default property alias kids: hold.data
        x: Math.round(-r.pad - r.px * depth); y: Math.round(-16 - r.py * depth * .4); width: r.width + 2 * r.pad; height: r.height + 32
        Loader { anchors.fill: parent; active: r.live; sourceComponent: Canvas { readonly property int rev: r.rev; onRevChanged: requestPaint(); onPaint: { var g = getContext("2d"); g.clearRect(0, 0, width, height); if (P.draw[r.shown]) { g.save(); P.draw[r.shown](g, width, height, ly.n, r.li, r.hour, P.moonAge(new Date())); g.restore(); if (ly.n === 3) { g.fillStyle = P.vgrad(g, 0, height, ["rgba(0,8,20,.17)", "rgba(0,8,20,0)", "rgba(0,8,20,0)", "rgba(0,8,20,0)", "rgba(0,8,20,.24)"]); g.fillRect(0, 0, width, height) } } } } }
        Item { id: hold; anchors.fill: parent; visible: !r.custom } }
    // a flame or steady light, placed where the renderer says it is
    component Lamp: Item { id: lm; required property var modelData; required property int index; readonly property real k: modelData.s * l0.height; x: modelData.x * l0.width; y: modelData.y * l0.height; visible: modelData.kind < 3
        readonly property bool cold: modelData.c[2] > modelData.c[0]
        Image { source: lm.cold ? "sprites/cool.png" : "sprites/warm.png"; width: Math.round(lm.k * 5); height: width; anchors.centerIn: parent; opacity: r.li.n > .3 || !r.outdoors ? .8 : .4 }
        // a candle or a brazier; ten pictures a second, however fast the rest goes
        Image { id: fl; visible: lm.modelData.kind === 1; readonly property bool wax: lm.modelData.c[1] > .55; readonly property int f: visible ? (Math.floor(r.t * 10 / App.fps) + lm.index * 7) % 24 : 0
            source: (fl.wax ? "sprites/candle" : "sprites/hearth") + f + ".png"; height: Math.round(lm.k * (fl.wax ? .62 : .80)); width: Math.round(height * (fl.wax ? .643 : 1.333)); x: -Math.round(width / 2); y: -Math.round(height * (fl.wax ? .80 : .80)) } }
    component Puffs: Repeater { id: pf; property real ox; property real oy; property real s: 1; model: 4
        Image { required property int index; readonly property real a: ((r.slow * .012 * (30 / App.fps)) + index / 4) % 1; source: "sprites/puff.png"; width: (14 + a * 44) * r.u * pf.s; height: width; x: pf.ox + Math.sin(a * 5 + index) * 9 * r.u + a * 26 * r.u - width / 2; y: pf.oy - a * 110 * r.u * pf.s - height / 2; opacity: Math.min(a * 5, 1) * (1 - a) * .55 } }

    Item { id: stage; anchors.fill: parent
        Layer { id: l0; n: 0; depth: r.pic ? 10 : 4; Image { visible: !!r.pic; anchors.fill: parent; source: r.pic ? App.fileUrl(r.pic + "-bg.png") : ""; asynchronous: true; onStatusChanged: if (status === Image.Error) r.mend(); retainWhileLoading: true; smooth: sourceSize.width !== width; mipmap: false }
            Repeater { model: r.pic ? r.lamps.filter(q => !q.near) : []; Lamp {} } }
        Layer { id: l1; n: 1; depth: 11
            Repeater { model: r.li.n < .5 && r.weather !== "rain" && Theme.worldNow.birds ? 6 : 0
                Image { required property int index; readonly property real s: 15 + index % 3 * 6; x: (index * 53 + 260 + r.t * (.7 + index % 3 * .25)) % (l1.width + 80) - 40; y: l1.height * (.16 + (index * 37 % 20) / 100) + Math.sin(r.t * .03 + index) * 14; width: s * r.u * 1.6; height: s * r.u; source: "sprites/bird" + ((r.t >> 3) + index) % 2 + ".png" } } }
        Layer { id: l2; n: 2; depth: 20
            Puffs { model: r.world === "forest" && r.live ? 4 : 0; ox: l2.width * .435 + 60 * r.u; oy: l2.height * .555 }
            Repeater { model: r.world === "village" && r.live ? 5 : 0; Item { required property int index; Puffs { ox: l2.width * (.1 + index * .2) + 62 * r.u; oy: l2.height * .612; s: .9 } } }
            Repeater { model: Theme.worldNow.fish ? 8 : 0
                Canvas { id: fish; required property int index; readonly property int dir: index % 2 ? 1 : -1; width: 60 * r.u * (0.6 + index % 3 * .3); height: width * .6; onPaint: { var g = getContext("2d"), w = width, h = height; g.clearRect(0, 0, w, h); g.save(); if (dir < 0) { g.translate(w, 0); g.scale(-1, 1) } var c = ["#ffb865", "#f58fa5", "#ffe28a", "#a9b8ff"][index % 4]; g.fillStyle = c; g.beginPath(); g.moveTo(w * .28, h * .5); g.lineTo(w * .02, h * .16); g.quadraticCurveTo(w * .1, h * .5, w * .02, h * .84); g.closePath(); g.fill(); P.ell(g, w * .58, h * .5, w * .36, h * .33, c); P.ell(g, w * .56, h * .62, w * .24, h * .15, "rgba(255,255,255,.35)"); P.dot(g, w * .8, h * .43, w * .035, "#22304a"); g.restore() }
                    x: { var s = l2.width + 200, q = (index * 311 + r.t * (.5 + index % 3 * .35)) % s; return dir > 0 ? q - 100 : s - q - 100 } y: l2.height * (.16 + index * .066) + Math.sin(r.t * .03 + index * 2) * 12 } } }
        Layer { id: l3; n: 3; depth: 34
            Canvas { id: mill; readonly property var hub: r.pic ? r.lamps.find(q => q.kind === 3) : null; visible: r.world === "isles" && (r.live || !!hub); width: Math.round(hub ? hub.s * r.height * 5.4 : r.height * .3); height: width; x: Math.round((hub ? hub.x * l3.width : l3.width * .1) - width / 2); y: Math.round((hub ? hub.y * l3.height : r.gy - 14 - r.height * .2) - height / 2); rotation: visible && App.tier > 0 ? r.slow % 360 : 20; onWidthChanged: requestPaint()
                onPaint: { var g = getContext("2d"), s = width / 2; g.clearRect(0, 0, width, height); g.translate(s, s); for (var i = 0; i < 4; i++) { g.rotate(1.5708); g.fillStyle = P.T(r.li, "#8a5f48"); g.fillRect(-2, 0, 4, s * .92); g.fillStyle = P.T(r.li, "#fff6e4", .94); g.beginPath(); g.moveTo(3, s * .2); g.quadraticCurveTo(s * .2, s * .5, s * .13, s * .92); g.lineTo(3, s * .92); g.closePath(); g.fill() } P.dot(g, 0, 0, s * .06, P.T(r.li, "#6b4434")); g.resetTransform() } }
            Repeater { model: r.world === "forest" && r.live ? [[.115, .20, 1], [.875, .15, 1.15], [.80, .10, .8]] : []
                Item { required property var modelData; required property int index; x: l3.width * modelData[0]; y: -10; Image { id: lg; anchors.horizontalCenter: lamp.horizontalCenter; y: lamp.height - height / 2 - 20; width: 300 * r.u * modelData[2]; height: width; source: "sprites/warm.png"; opacity: .25 + .6 * r.li.n }
                    Canvas { id: lamp; width: 60 * r.u * modelData[2]; height: l3.height * modelData[1] + 60 * r.u; x: -width / 2; transformOrigin: Item.Top; rotation: Math.round(Math.sin(r.slow * .05 + index * 1.7) * 12) / 5
                        onPaint: { var g = getContext("2d"), w = width, h = height, s = w * .5; g.clearRect(0, 0, w, h); g.strokeStyle = "#3a2c25"; g.lineWidth = 2; g.beginPath(); g.moveTo(w / 2, 0); g.lineTo(w / 2, h - s * 1.9); g.stroke(); g.fillStyle = "#5a4036"; g.beginPath(); g.roundedRect(w / 2 - s * .55, h - s * 1.9, s * 1.1, s * .25, 4, 4); g.roundedRect(w / 2 - s * .5, h - s * .3, s, s * .24, 4, 4); g.fill(); g.fillStyle = P.vgrad(g, h - s * 1.7, h - s * .3, ["#ffcf73", "#fff0b8", "#ffbd5c"]); g.beginPath(); g.roundedRect(w / 2 - s * .62, h - s * 1.7, s * 1.24, s * 1.45, s * .5, s * .5); g.fill() } } } }
            Canvas { id: fire; visible: Journal.focusing; width: 170 * r.u; height: 170 * r.u; x: l3.width * .5 + 70 * r.u; y: r.gy + 78 * r.u - height
                readonly property int tk: visible ? Math.floor(r.t * 10 / App.fps) : 0; onTkChanged: requestPaint()
                onPaint: { var g = getContext("2d"), s = width / 170, k = tk; g.clearRect(0, 0, width, height); g.save(); g.scale(s, s); P.glow(g, 85, 125, 84, "#ffab4a", .5 + .02 * Math.sin(k * .25)); g.lineCap = "round"; g.lineWidth = 11; g.strokeStyle = "#6b4434"; g.beginPath(); g.moveTo(52, 156); g.lineTo(116, 146); g.moveTo(54, 145); g.lineTo(118, 157); g.stroke(); [["#ff7a35", 30, 66], ["#ffab45", 21, 48], ["#ffe79a", 11, 28]].forEach(function (f, i) { var w = f[1], h = f[2] * (.72 + .035 * Math.sin(k * (.22 + i * .07) + i)), b = Math.sin(k * .16 + i) * 2.5; g.fillStyle = f[0]; g.beginPath(); g.moveTo(85 - w, 143); g.bezierCurveTo(85 - w, 143 - h * .5, 85 - w * .2 + b * .4, 143 - h * .6, 85 + b, 143 - h); g.bezierCurveTo(85 + w * .4, 143 - h * .55, 85 + w, 143 - h * .4, 85 + w, 143); g.quadraticCurveTo(85, 156, 85 - w, 143); g.fill() }); g.restore() } }
            Companions { id: pip; anchors.fill: parent; visible: !r.custom; u: r.u; span: l3.width; baseY: r.gy + 62 * r.u; night: r.li.n; active: Config.s.animate && !r.covered && !r.custom; onSparkle: (x, y) => r.sparks(l3.x + x, y) }
            Image { visible: !!r.pic; anchors.fill: parent; source: r.pic ? App.fileUrl(r.pic + "-fg.png") : ""; asynchronous: true; onStatusChanged: if (status === Image.Error) r.mend(); retainWhileLoading: true; smooth: sourceSize.width !== width }
            Repeater { model: r.pic ? r.lamps.filter(q => q.near) : []; Lamp {} } }
        Repeater { id: rep; model: r.parts.length
            Image { required property int index; readonly property var p: r.parts[index] || ({}); source: p.src ? "sprites/" + p.src + ".png" : ""; width: (p.w || 1); height: (p.h || 1); rotation: p.rot || 0; x: p.x || 0; y: p.y || 0 } }
        Rectangle { anchors.fill: parent; visible: r.weather === "rain" && !r.custom; color: "#1c2c44"; opacity: .22 }
        Rectangle { anchors.fill: parent; visible: r.weather === "mist" && !r.custom; opacity: .55; gradient: Gradient { GradientStop { position: .35; color: "transparent" } GradientStop { position: .72; color: r.fog(.62) } GradientStop { position: 1; color: r.fog(.22) } } }
    }
    Image { id: gl; visible: !!r.glint && Config.s.glintHunt; source: "sprites/glint.png"; width: 46 * r.u; height: width; x: r.glint ? r.glint.x - width / 2 : 0; y: r.glint ? r.glint.y - height / 2 : 0; opacity: .7 + .3 * Math.sin(r.t * .15); scale: Config.s.animate ? .85 + .15 * Math.round(Math.sin(r.t * .1) * 5) / 5 : 1 }
    Item { id: fx; anchors.fill: parent }
    Component { id: spark; Image { id: sp; property real dx; property real dy; source: Theme.sparkPic; width: 20; height: 20; ParallelAnimation { running: true; onFinished: sp.destroy(); NumberAnimation { target: sp; property: "x"; to: sp.x + sp.dx; duration: 700; easing.type: Easing.OutCubic } NumberAnimation { target: sp; property: "y"; to: sp.y + sp.dy; duration: 700; easing.type: Easing.OutQuad } NumberAnimation { target: sp; property: "opacity"; from: 1; to: 0; duration: 700 } } } }
    function sparks(x, y) { for (var i = 0; i < 9; i++) { var a = i * .698 + Math.random() * .4, d = 24 + Math.random() * 34; spark.createObject(fx, { x: x - 8, y: y - 8, dx: Math.cos(a) * d, dy: Math.sin(a) * d - 8 }) } }
    Rectangle { id: veil; anchors.fill: parent; color: Theme.bg; opacity: 0; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: Theme.ms ? 320 : 0; easing.type: Easing.InOutQuad } } }

    function kind() { if (weather === "rain") return "rain"; if (weather === "snow") return "snow"; var a = Theme.worldNow.air || {}; return (li.n > .35 ? a.night : a.day) || "spore" }
    function reseed() {
        if (custom || width < 50) { parts = []; return }
        var k = kind(), n = Math.round({ rain: 60, snow: 60, fly: 28, leaf: 18, bubble: 26, ember: 34, petal: 24, spore: 22, seed: 20, sand: 34, spray: 20, page: 9, dust: 30 }[k] * App.density), a = []
        for (var i = 0; i < n; i++) { var z = .5 + Math.random() * .8, q = { k: k, z: z, f: Math.random() * 6.28, x: Math.random() * width, y: Math.random() * height, src: ({ sand: "dust", spray: "puff" })[k] || k }
            var s = { rain: 3, snow: 11, fly: 30, leaf: 16, bubble: 17, ember: 15, petal: 15, spore: 18, seed: 22, sand: 9, spray: 26, page: 26, dust: 12 }[k] * z * Math.max(.7, u); q.w = s; q.h = k === "rain" ? 34 * z * u : s; if (k === "rain") q.rot = 8; if (k === "fly") q.y = height * (.4 + Math.random() * .5); a.push(q) }
        parts = a
    }
    function step() {
        t++; var W = width, H = height, d = 30 / App.fps
        for (var i = 0; i < parts.length; i++) { var p = parts[i], it = rep.itemAt(i); if (!it) continue; var z = p.z
            switch (p.k) {
            case "rain": p.y += 26 * z * d; p.x -= 3.6 * z * d; it.opacity = .5; break
            case "snow": p.y += 1.5 * z * d; p.x += Math.sin(t * .02 + p.f) * .7 * d; break
            case "fly": p.x += Math.sin(t * .013 * z + p.f) * .9 * d; p.y += Math.cos(t * .017 * z + p.f * 2) * .6 * d; if (t & 1) it.opacity = Math.max(0, Math.sin(t * .05 * z + p.f)) * .95; break
            case "spore": p.y -= .45 * z * d; p.x += Math.sin(t * .02 + p.f) * .6 * d; if (t % 3 === 0) it.opacity = .25 + .6 * Math.abs(Math.sin(t * .03 * z + p.f)); break
            case "sand": p.x += (2.6 + Math.sin(t * .015 + p.f) * 1.2) * z * d; p.y += (.35 + Math.sin(t * .05 + p.f) * .5) * z * d; it.opacity = .55; break
            case "spray": p.x += .5 * z * d; p.y -= .25 * z * d; it.opacity = .10 + .08 * Math.sin(t * .02 + p.f); break
            case "dust": p.y -= .12 * z * d; p.x += Math.sin(t * .008 + p.f) * .3 * d; if (t % 3 === 0) it.opacity = .15 + .5 * Math.abs(Math.sin(t * .012 * z + p.f)); break
            case "page": p.x += Math.sin(t * .012 + p.f) * 1.1 * z * d; p.y += (.25 + Math.cos(t * .02 + p.f) * .35) * z * d; it.opacity = .85; if (t % 2 === 0) it.rotation = Math.round(Math.sin(t * .016 + p.f) * 14) * 3; break
            case "leaf": case "petal": case "seed": p.x += (1 + Math.sin(t * .02 + p.f) * .7) * z * d; p.y += (.7 + Math.cos(t * .03 + p.f) * .5) * z * d; if (t % 3 === 0) it.rotation = Math.round(Math.sin(t * .03 + p.f) * 9) * 8; break
            case "bubble": p.y -= 1.3 * z * d; p.x += Math.sin(t * .05 + p.f) * .5 * d; it.opacity = .75; break
            case "ember": p.y -= 1.4 * z * d; p.x += Math.sin(t * .03 + p.f) * .8 * d; it.opacity = .35 + .65 * Math.abs(Math.sin(t * .06 * z + p.f)); break
            }
            if (p.x < -40) p.x = W + 30; if (p.x > W + 40) p.x = -30; if (p.y < -40) { p.y = H + 20; p.x = Math.random() * W } if (p.y > H + 40) { p.y = -30; p.x = Math.random() * W }
            it.x = Math.round(p.x); it.y = Math.round(p.y) }
        if (Config.s.parallax && App.tier > 0) { var ax = mx * 2 - px, ay = my * 2 - py; if (Math.abs(ax) + Math.abs(ay) > .02) { px += ax * Math.min(1, .1 * d); py += ay * Math.min(1, .1 * d) } }
        if (Config.s.glintHunt && !glint && Math.random() < .0008 * d) glint = { x: W * (.12 + Math.random() * .8), y: H * (.12 + Math.random() * .6) }
    }
    Timer { interval: 1000 / App.fps; repeat: true; running: Config.s.animate && !r.covered; onTriggered: r.step() }
    Connections { target: App; function onDensityChanged() { r.reseed() } }
    onLiNChanged: reseed()
    readonly property bool liN: li.n > .35
    function call(x) { if (Config.s.companion) pip.call(x - l3.x) }
    function press(m) {
        if (glint && Config.s.glintHunt && Math.abs(glint.x - m.x) < 34 && Math.abs(glint.y - m.y) < 34) { sparks(glint.x, glint.y); glint = null; Journal.earn(1); App.blip("glint"); pip.say("glint"); return }
        if (pip.visible && pip.petAt(m.x - l3.x, m.y - l3.y)) return
        if (Config.s.clickSparks && Config.s.animate) sparks(m.x, m.y)
    }
}
