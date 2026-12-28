import Quickshell.Io
import QtQuick
import qs.core

// The world you are in: a painting, the companions who walk in it, and what stands in front of them. The painting comes
// first. What moves is little, small and slow (Drift, Lamp), and nothing here knows any world or style by name:
// a world says what it is like in its world.json, and a style says which look the picture should have ("scene").
Item { id: r
    property bool custom                    // somebody's own picture is shown instead
    property bool covered                   // nobody can see it: rest
    property real mx: 0; property real my: 0
    readonly property var here: Registry.find(Registry.worlds, shown) || Theme.worldNow
    readonly property string look: Theme.scene
    readonly property bool pixel: look === "pixel"
    readonly property real u: height / 1080
    readonly property int k: pixel ? Math.max(2, Math.round(height / 216)) : 1      // one dot of the pixel look
    readonly property int pad: Config.s.parallax && App.tier > 0 ? 36 : 0           // room for the picture to shift in
    readonly property real floor: Math.min(height * (here.ground || .89), height - (Config.s.panelTop ? 0 : Theme.bar.height + 2 * Theme.bar.margin) + 4)
    readonly property bool alive: Config.s.animate && !covered

    // ---- the pictures, fitted to this screen by bin/mosslight-scenes
    property string back; property string fore; property var lamps: []
    property bool none                      // this world has no picture: draw a simple one in its colours
    property string want; property string shown; property string mended
    function fetch() { if (custom || width < 100 || !shown) return; var q = [shown, Theme.phase, Math.round(width) + 2 * pad, Math.round(height) + pad, look].join(" "); if (q === want) return; want = q; fit.kick() }
    function show(l) { var p = l.split("\t"); none = p.length < 3; back = none ? "" : p[0]; fore = none ? "" : p[1]; try { lamps = none ? [] : JSON.parse(p[2]).lamps } catch (e) { lamps = [] } snap.restart(); if (none) reveal() }
    Process { id: fit; property string doing
        function kick() { if (running || !r.want || r.want === doing) return; doing = r.want; command = [App.bin + "mosslight-scenes", "fit"].concat(doing.split(" ")); running = true }
        onExited: if (doing !== r.want) { doing = ""; kick() }
        stdout: SplitParser { onRead: l => { if (fit.doing === r.want) r.show(l) } } }
    // one that will not open is thrown away and made again, once
    function mend() { if (!back) return; var bad = [back, fore]; if (mended === want || back.indexOf("/.cache/") < 0) { show(""); return } mended = want; bin.command = ["rm", "-f"].concat(bad.filter(p => p)); bin.running = true }
    Process { id: bin; onExited: { fit.doing = ""; r.want = ""; r.fetch() } }
    Component.onCompleted: { shown = Theme.world; fetch() }
    onWidthChanged: fetch()
    onHeightChanged: fetch()
    onPadChanged: { px = 0; py = 0; fetch() }
    onLookChanged: fetch()
    onCustomChanged: fetch()
    Connections { target: Theme; function onPhaseChanged() { r.fetch() } function onWorldChanged() { veil.opacity = 1; swap.restart() } }
    Timer { id: swap; interval: Theme.ms ? 320 : 1; onTriggered: { r.shown = Theme.world; r.fetch(); lift.restart() } }
    // the curtain opens as soon as the new picture is there, and in any case after a moment
    Timer { id: lift; interval: 1500; onTriggered: r.reveal() }
    function reveal() { if (!swap.running) { lift.stop(); veil.opacity = 0 } }
    // the lock screen shows the same picture
    Timer { id: snap; interval: 2500; onTriggered: if (r.back && !r.custom) App.run(["ln", "-sfn", r.back, App.home + "/.cache/mosslight-lock.png"]) }

    // ---- weather, where there is a sky
    property string sky: "clear"
    readonly property string weather: here.outdoors === false ? "clear" : Config.s.weather === "auto" ? sky : Config.s.weather === "rain" && here.cold ? "snow" : Config.s.weather
    onWeatherChanged: { App.weather = weather; if (weather === "rain") App.pip("rain") }
    Timer { interval: 1500000; running: Config.s.weather === "auto"; repeat: true; triggeredOnStart: true; onTriggered: { var q = Math.random(); r.sky = q < .65 ? "clear" : q < .82 ? "mist" : r.here.cold ? "snow" : r.here.dry ? "clear" : "rain" } }

    // ---- what there is to see
    property real px: 0; property real py: 0
    component Sheet: Item { property real depth; x: Math.round(-r.pad - r.px * depth); y: Math.round(-r.pad / 2 - r.py * depth * .4); width: r.width + 2 * r.pad; height: r.height + r.pad }
    component Painting: Image { anchors.fill: parent; asynchronous: true; retainWhileLoading: true; smooth: !r.pixel && sourceSize.width !== width; onStatusChanged: if (status === Image.Error) r.mend() }
    Item { anchors.fill: parent; visible: !r.custom
        Sheet { id: far; depth: 10
            Loader { anchors.fill: parent; active: r.none; sourceComponent: Plain {} }
            Painting { visible: !!r.back; source: r.back ? App.fileUrl(r.back) : ""; onStatusChanged: if (status === Image.Ready) r.reveal() }
            Repeater { model: r.pixel ? [] : r.lamps; Lamp { alive: r.alive; box: far } } }
        Rectangle { anchors.fill: parent; visible: r.weather === "rain"; color: "#1c2c44"; opacity: .2 }
        Rectangle { id: mist; anchors.fill: parent; visible: r.weather === "mist"; opacity: .5; readonly property color c: Theme.phase === "night" ? "#5a6a98" : "#dfe4ea"
            gradient: Gradient { GradientStop { position: .35; color: "transparent" } GradientStop { position: .72; color: Qt.alpha(mist.c, .6) } GradientStop { position: 1; color: Qt.alpha(mist.c, .2) } } }
        Sheet { id: near; depth: 26
            Campfire { visible: Journal.focusing; x: near.width / 2 + 70 * r.u; y: r.floor + 14 * r.u - height; u: r.u; alive: r.alive }
            Companions { id: pip; anchors.fill: parent; u: r.u; span: near.width; baseY: r.floor; night: Theme.phase === "night" ? 1 : Theme.phase === "dusk" ? .5 : 0; pixel: r.pixel; k: r.k; active: r.alive && !r.custom; onSparkle: (x, y) => r.sparks(near.x + x, y) }
            Painting { visible: !!r.fore; source: r.fore ? App.fileUrl(r.fore) : "" } }
        Drift { id: drift; anchors.fill: parent; u: r.u; k: r.k; alive: r.alive && !r.custom
            kind: { if (r.weather === "rain" || r.weather === "snow") return r.weather; var a = r.here.air || {}; return (Theme.phase === "night" || Theme.phase === "dusk" ? a.night : a.day) || "" } } }

    // ---- glints to find, and sparks where you click
    property var glint: null
    Image { visible: !!r.glint && Config.s.glintHunt; source: "sprites/glint.png"; width: 46 * r.u; height: width; smooth: !r.pixel; x: r.glint ? r.glint.x - width / 2 : 0; y: r.glint ? r.glint.y - height / 2 : 0
        SequentialAnimation on opacity { running: r.alive && !!r.glint; loops: Animation.Infinite; NumberAnimation { to: .55; duration: 1400; easing.type: Easing.InOutSine } NumberAnimation { to: 1; duration: 1400; easing.type: Easing.InOutSine } } }
    Timer { interval: 60000; repeat: true; running: r.alive && Config.s.glintHunt && !r.glint; onTriggered: if (Math.random() < .7) r.glint = { x: r.width * (.12 + Math.random() * .8), y: r.height * (.12 + Math.random() * .6) } }
    Item { id: fx; anchors.fill: parent }
    Component { id: spark; Image { id: sp; property real dx; property real dy; source: Theme.sparkPic; width: 20; height: 20; ParallelAnimation { running: true; onFinished: sp.destroy(); NumberAnimation { target: sp; property: "x"; to: sp.x + sp.dx; duration: 700; easing.type: Easing.OutCubic } NumberAnimation { target: sp; property: "y"; to: sp.y + sp.dy; duration: 700; easing.type: Easing.OutQuad } NumberAnimation { target: sp; property: "opacity"; from: 1; to: 0; duration: 700 } } } }
    function sparks(x, y) { for (var i = 0; i < 9; i++) { var a = i * .698 + Math.random() * .4, d = 24 + Math.random() * 34; spark.createObject(fx, { x: x - 8, y: y - 8, dx: Math.cos(a) * d, dy: Math.sin(a) * d - 8 }) } }
    Rectangle { id: veil; anchors.fill: parent; color: Theme.bg; opacity: 0; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: Theme.ms ? 320 : 0; easing.type: Easing.InOutQuad } } }

    // "Depth": the picture follows the mouse a little, only while there is something to catch up with
    readonly property bool behind: pad > 0 && alive && Math.abs(mx * 2 - px) + Math.abs(my * 2 - py) > .02
    Timer { interval: 1000 / App.fps; repeat: true; running: r.behind; onTriggered: { r.px += (r.mx * 2 - r.px) * .12; r.py += (r.my * 2 - r.py) * .12 } }

    // ---- what the desktop asks for
    function call(x) { if (Config.s.companion) pip.call(x - near.x) }
    function press(m) {
        if (glint && Config.s.glintHunt && Math.abs(glint.x - m.x) < 34 && Math.abs(glint.y - m.y) < 34) { sparks(glint.x, glint.y); glint = null; Journal.earn(1); App.blip("glint"); pip.say("glint"); return }
        if (!custom && pip.petAt(m.x - near.x, m.y - near.y)) return
        if (Config.s.clickSparks && Config.s.animate) sparks(m.x, m.y)
    }
}
