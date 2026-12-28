pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import QtQml

// Turns the chosen style (styles/<id>/style.json) and world (worlds/<id>/world.json) into values to draw with.
// Components ask for roles here ("accent", Surface { role: "btn" }), never for a particular style.
Singleton {
    id: t
    // the style workshop puts what it is working on here, so that every change shows at once
    property var draft: null
    readonly property var skin: draft || Registry.find(Registry.styles, Config.s.style) || Registry.styles[0] || ({ id: "none", surface: "round", scene: "painted", palette: "world" })
    readonly property string dir: "file://" + (skin.dir || "") + "/"
    // carved pieces lie in the folder of the style, or in one inside it ("pics") when the workshop carved them
    function folder(s) { return "file://" + s.dir + "/" + (s.pics ? s.pics + "/" : "") }
    function pic(name) { return skin.surface === "art" ? folder(skin) + name + ".png" : "" }
    // for smooth surfaces: how solid, how glossy, how strong and wide the line around them (percent, pixels)
    readonly property var look: Object.assign({ opacity: 100, gloss: 14, line: 50, lineWidth: 1 }, skin.look || {})
    readonly property var win: skin.window || ({})
    readonly property var bar: Object.assign({ height: 50, inset: 8, margin: 10 }, skin.panel || {})

    // how things are drawn: art (carved pictures), round, block, or a .qml file of the style's own
    readonly property string surface: skin.surface || "round"
    readonly property bool art: surface === "art"
    readonly property bool block: surface === "block"
    readonly property string scene: skin.scene || "painted"
    readonly property string icons: skin.icons || "realm"

    readonly property var worlds: Registry.worlds
    readonly property string world: {
        // several worlds may share an hour; they take turns by the day
        if (Config.s.journey) { var l = worlds.filter(x => (x.hours || []).includes(hourNow)), day = Math.floor((Date.now() - new Date().getTimezoneOffset() * 60000) / 86400000); if (l.length) return l[day % l.length].id }
        return Registry.find(worlds, Config.s.world) ? Config.s.world : worlds.length ? worlds[0].id : "none"
    }
    readonly property var worldNow: Registry.find(worlds, world) || ({ id: "none", name: "Nowhere", palette: p, air: {} })
    readonly property bool ownColors: !!skin.palette && skin.palette !== "world"
    readonly property var p: {
        if (ownColors) return skin.palette
        var w = Registry.find(worlds, Config.s.palette) || Registry.find(worlds, world)
        return w ? w.palette : { bg: "#12100d", panel: "#1f1a15", raised: "#352b20", edge: "#8c6a38", text: "#eee0c2", dim: "#ab9a7a", accent: "#edb54a", accent2: "#8fb567", danger: "#e0604a" }
    }
    readonly property color bg: p.bg
    readonly property color panel: p.panel
    readonly property color raised: p.raised
    readonly property color edge: p.edge
    readonly property color text: p.text
    readonly property color dim: p.dim
    readonly property color accent: p.accent
    readonly property color accent2: p.accent2
    readonly property bool light: .3 * bg.r + .59 * bg.g + .11 * bg.b > .5
    readonly property color alarm: light ? danger : Qt.lighter(danger, 1.25)          // red letters
    // the accent for words that stand on the scenery with a dark outline
    readonly property color shine: light ? Qt.hsla(Math.max(0, accent.hslHue), .95, .72, 1) : accent
    readonly property color danger: p.danger

    readonly property int fs: Config.s.fontSize + (skin.fontAdd || 0)
    readonly property string font: skin.font || "Adwaita Sans"
    readonly property bool pixelTitles: skin.titleFont === "pixel" && Config.s.pixelTitles
    readonly property string titleFont: !Config.s.titleFont || skin.titleFont === "pixel" ? font : skin.titleFont || font
    readonly property string mono: "Adwaita Mono"
    readonly property int r: skin.radius !== undefined ? skin.radius : Config.s.roundness
    readonly property int ms: Config.s.motion && App.tier > 0 ? 180 : 0
    readonly property bool shadows: Config.s.shadows && App.tier > 0 && win.shadow !== false
    readonly property var orbs: skin.orbs || [[String(accent), String(Qt.darker(accent, 3))], [String(accent2), String(Qt.darker(accent2, 3))]]
    readonly property var ring: skin.ring || [String(Qt.lighter(edge, 1.4)), String(Qt.darker(edge, 1.8))]

    // the school of magic: what windows and sparks look like
    readonly property string magic: Config.s.windowMagic === "style" ? skin.magic || "arcane" : Config.s.windowMagic
    // core/schools.json: name, icon, colour, spark... of each
    readonly property var schools: JSON.parse(schoolFile.text())
    readonly property var school: schools.find(s => s.id === magic) || schools[schools.length - 1]
    readonly property color spell: school.color || accent
    readonly property string sparkPic: Quickshell.shellDir + "/scene/sprites/" + school.spark + ".png"
    FileView { id: schoolFile; path: Quickshell.shellDir + "/core/schools.json"; blockLoading: true }

    // fonts that come along with Mosslight or a style ("fonts": ["Name.ttf"]) work without being installed
    readonly property var fontFiles: ["file://" + Quickshell.shellDir + "/../fonts/Cinzel-Bold.ttf"].concat((skin.fonts || []).map(f => dir + f))
    Instantiator { model: t.fontFiles; FontLoader { required property string modelData; source: modelData } }

    readonly property int hourNow: hour.hours
    // the light outside: by the clock, or as somebody chose it. bin/termrc and terminal/realm use the same hours
    readonly property string phase: Config.s.skyTime !== "auto" ? Config.s.skyTime : hourNow < 6 || hourNow >= 20 ? "night" : hourNow < 9 ? "dawn" : hourNow < 17 ? "day" : "dusk"
    SystemClock { id: hour; precision: SystemClock.Hours }

    // keep window borders, title bars and the terminal in step with the shell
    onWorldChanged: push.restart()
    onPChanged: push.restart()
    onSkinChanged: push.restart()
    onMagicChanged: push.restart()
    Connections { target: Config; function onChanged(k) { if (/^(term|border|appLook|skyTime|magic|roundness|shadows)/.test(k)) { push.interval = 900; push.restart() } } }
    Component.onCompleted: push.restart()
    Timer { id: push; interval: 400; onTriggered: { interval = 400; if (Config.greeter) return
        Quickshell.execDetached([App.bin + "mosslight-theme", t.p.bg, t.p.panel, t.p.raised, t.p.edge, t.p.text, t.p.dim, t.p.accent, t.p.accent2, t.p.danger, t.world, t.skin.id, t.magic]) } }
}
