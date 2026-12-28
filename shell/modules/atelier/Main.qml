import Quickshell
import Quickshell.Io
import QtQuick
import qs.core
import qs.kit
import "palette.js" as P

// The style workshop: every part of a style as a slider, a switch or a colour to click. What it changes is shown by
// the whole desktop at once (Theme.draft) and saved by itself a moment later (bin/mosslight-style save).
FloatingWindow {
    id: w
    property var ctx
    title: "Style workshop"; implicitWidth: 1180; implicitHeight: 780; minimumSize: Qt.size(980, 560); color: Theme.bg
    onVisibleChanged: if (!visible) { flush(); Theme.draft = null; App.closed(ctx) }
    function receive(a) { if (a === "new") fresh(Theme.skin.id) }
    Component.onCompleted: { open(); if (ctx.arg === "new") Qt.callLater(() => fresh(Theme.skin.id)) }

    // ---- the style being worked on
    readonly property var saved: Registry.find(Registry.styles, Config.s.style) || Theme.skin
    readonly property bool own: !!saved.mine
    property var d: saved                       // as it is now; replaced as a whole with every change
    property var past: []; property bool dirty: false; property string note: ""; property string tab: "colour"; property string sure: ""
    property string key: "accent"; property string group: "palette"
    property var base: null; property real turn: 0; property real vivid: 1; property real light: 0     // "all at once"
    Connections { target: Config.s; function onStyleChanged() { w.flush(); w.open() } }
    Connections { target: Registry; function onRefreshed() { if (w.want) w.arrive(); else if (!w.dirty && !save.running && w.d.id !== w.saved.id) w.open() } }
    property string want: ""                    // a new style, chosen as soon as it has been found
    function arrive() { if (!want || !Registry.find(Registry.styles, want)) return; var id = want; want = ""; if (Config.s.style === id) open(); else Config.s.style = id }
    function copy(o) { return JSON.parse(JSON.stringify(o)) }
    function open() { d = copy(saved); past = []; dirty = false; Theme.draft = null; name.text = d.name; calm(); if (d.palette === "world" && group === "palette") group = "palette" }
    function calm() { base = null; turn = 0; vivid = 1; light = 0 }
    readonly property bool worldly: d.palette === "world"
    readonly property var colours: worldly ? Theme.worldNow.palette : d.palette
    function get(path) { return path.split(".").reduce((o, k) => o === undefined || o === null ? undefined : o[k], d) }
    // change something: f gets the style to alter. Changes that follow each other quickly are one step for "undo"
    function change(f, quiet) {
        if (!own) { note = "Make a copy first, then everything can be changed"; nudge.restart(); return }
        if (!step.running) { past = past.concat([copy(d)]).slice(-60) } step.restart()
        var n = copy(d); f(n); if (n.auto !== false && n.palette !== "world") P.dress(Qt, n)
        d = n; dirty = true; Theme.draft = n; late.restart(); if (!quiet) note = ""
    }
    function set(path, v) { change(n => { var k = path.split("."), o = n; while (k.length > 1) { var q = k.shift(); o[q] = Object.assign({}, o[q] || {}); o = o[q] } o[k[0]] = v }) }
    function undo() { if (!past.length) return; var l = past.slice(), n = l.pop(); past = l; step.stop(); d = n; name.text = n.name; dirty = true; Theme.draft = n; calm(); late.restart(); note = "Taken back" }
    Timer { id: step; interval: 700 }
    Timer { id: late; interval: 380; onTriggered: w.flush() }
    function flush() { if (!dirty) return; if (save.running) { late.restart(); return } dirty = false; late.stop(); save.id = d.id; save.running = true; save.write(JSON.stringify(d) + "\n"); save.stdinEnabled = false }
    Process { id: save; property string id; command: [App.bin + "mosslight-style", "save", id]; stdinEnabled: true
        stdout: StdioCollector { onStreamFinished: { try { var r = JSON.parse(text); if (!r.ok) { w.note = r.error; return } if (w.d.id === save.id && r.pics !== undefined && w.d.pics !== r.pics) { var n = w.copy(w.d); n.pics = r.pics; w.d = n } if (Theme.draft && Theme.draft.id === save.id) Theme.draft = w.copy(w.d); if (!w.dirty) w.note = "Saved" } catch (e) { w.note = "That could not be saved" } } }
        onExited: stdinEnabled = true }
    // ---- styles come and go
    function fresh(from) { if (maker.running) return; flush(); var n = 1, base = from === saved.id && own ? saved.name.replace(/ \d+$/, "") : "My " + (Registry.find(Registry.styles, from) || saved).name.toLowerCase().replace(/^my /, ""), t = base; while (Registry.styles.some(s => s.name === t)) t = base + " " + ++n; maker.command = [App.bin + "mosslight-style", "new", "-", from, t]; maker.running = true; note = "Making a copy..." }
    Process { id: maker; stdout: StdioCollector { onStreamFinished: { var i = text.trim(); if (i) { w.want = i; w.note = "This one is yours. Change anything you like"; w.arrive() } else w.note = "The copy could not be made" } } onExited: Registry.rescan() }
    Process { id: bye; property string id; command: [App.bin + "mosslight-style", "delete", id]; onExited: { w.note = "It is in the Trash, should you miss it"; Registry.rescan() } }
    function remove() { bye.id = saved.id; dirty = false; late.stop(); Theme.draft = null; var o = Registry.styles.find(s => s.mine && s.id !== saved.id) || Registry.styles[0]; Config.s.style = o.id; bye.running = true }
    Process { id: share; stdout: StdioCollector { onStreamFinished: { var p = text.trim(); w.note = p ? "Packed: " + p.replace(App.home, "~") : "That did not work" } } }
    // a file that somebody shared: the newest one in Downloads or Documents
    Process { id: got; command: ["sh", "-c", "f=$(ls -t \"$HOME\"/Downloads/*.mosslight-style.tar.gz \"$HOME\"/Documents/*.mosslight-style.tar.gz 2>/dev/null | head -1); [ -n \"$f\" ] && \"$1\" get \"$f\"", "sh", App.bin + "mosslight-style"]; stdout: StdioCollector { onStreamFinished: { var i = text.trim(); if (i) { w.want = i; w.note = "Added"; Registry.rescan(); w.arrive() } else w.note = "Put a .mosslight-style.tar.gz in Downloads first" } } }

    Shortcut { sequences: ["Ctrl+Z"]; onActivated: w.undo() }
    Shortcut { sequences: ["Ctrl+W"]; onActivated: w.visible = false }
    component Head: Text { color: Theme.accent; topPadding: 6; font { family: Theme.titleFont; pixelSize: Theme.fs + 2; weight: Font.Bold } textFormat: Text.PlainText }
    component Hint: Label { faint: true; add: -2; wrapMode: Text.Wrap }

    // ---- left: every style there is
    Rectangle { id: side; function fits(s) { return s.name.toLowerCase().includes(seek.text.trim().toLowerCase()) } width: 226; height: parent.height; color: Theme.panel; Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Qt.alpha(Theme.edge, .4) }
        Title { x: 16; y: 18; text: "Styles" }
        Field { id: seek; visible: Registry.styles.length > 8; x: 12; y: 50; width: 200; height: 34; icon: "lens"; hint: "Find a style" }
        Flickable { id: sf; x: 10; y: seek.visible ? 94 : 52; width: parent.width - 28; height: parent.height - y - 98; clip: true; contentHeight: sl.height; boundsBehavior: Flickable.StopAtBounds
            Column { id: sl; width: parent.width; spacing: 2
                Repeater { model: [["Yours", Registry.styles.filter(s => s.mine && side.fits(s))], ["Mosslight's own", Registry.styles.filter(s => !s.mine && side.fits(s))]]
                    Column { id: grp; required property var modelData; width: sl.width; spacing: 2; visible: modelData[1].length > 0; Hint { text: grp.modelData[0]; topPadding: 6; leftPadding: 4 }
                        Repeater { model: grp.modelData[1]; Item { id: st; required property var modelData; readonly property bool here: modelData.id === w.saved.id; readonly property var q: here && w.d.palette !== "world" ? w.d.palette : modelData.palette === "world" ? Theme.worldNow.palette : modelData.palette; width: grp.width; height: 44
                            Rectangle { anchors.fill: parent; radius: Theme.r * .6; color: Qt.alpha(Theme.spell, st.here ? .26 : sa.containsMouse ? .1 : 0); Rectangle { visible: st.here; width: 3; height: parent.height; color: Theme.spell } }
                            Rectangle { x: 10; y: 9; width: 26; height: 26; radius: st.modelData.surface === "block" ? 0 : 6; color: st.q.panel; border { width: 2; color: st.q.edge } Rectangle { anchors.centerIn: parent; width: 10; height: 10; radius: parent.radius ? 5 : 0; color: st.q.accent } }
                            Label { x: 46; width: parent.width - 50; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; text: st.here ? w.d.name : st.modelData.name; strong: st.here }
                            MouseArea { id: sa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { w.sure = ""; Config.s.style = st.modelData.id } } } } } } } }
        Scroll { target: sf }
        Column { x: 12; anchors { bottom: parent.bottom; bottomMargin: 14 } spacing: 6
            Btn { width: 200; icon: "plus"; text: "New, from this one"; on: !w.own; onClicked: w.fresh(w.saved.id) }
            Btn { width: 200; icon: "download"; text: "Get a shared style"; tip: "Takes the newest .mosslight-style.tar.gz from Downloads or Documents"; onClicked: got.running = true } } }

    // ---- top: its name, and what can be done with it
    Item { id: top; anchors { left: side.right; right: parent.right; margins: 20 } y: 14; height: 54
        Icon { id: ti; name: "brush"; size: 40; anchors.verticalCenter: parent.verticalCenter }
        Item { x: 54; width: 330; height: 42; anchors.verticalCenter: parent.verticalCenter
            Field { id: name; anchors.fill: parent; enabled: w.own; opacity: w.own ? 1 : .85; input.maximumLength: 40; input.font { family: Theme.titleFont; pixelSize: Theme.fs + 7; weight: Font.Bold } input.color: Theme.accent; input.onTextEdited: if (text.trim()) w.set("name", text.trim()); onAccepted: input.focus = false }
            HoverTip { over: nh.hovered; text: w.own ? "Click to rename it" : "Make a copy to give it a name" } HoverHandler { id: nh } }
        Row { anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 6
            Btn { icon: "undo"; text: "Undo"; tip: "Ctrl + Z"; enabled: w.past.length > 0; onClicked: w.undo() }
            Btn { visible: w.own; icon: "copy"; tip: "Make a copy of it"; onClicked: w.fresh(w.saved.id) }
            Btn { visible: w.own; icon: "archive"; tip: "Pack it into one file, for somebody else"; onClicked: { w.flush(); share.command = [App.bin + "mosslight-style", "share", w.saved.id]; share.running = true } }
            Btn { visible: w.own; icon: "trash"; text: w.sure === "delete" ? "Really?" : ""; danger: w.sure === "delete"; tip: "Delete this style"; onClicked: if (w.sure === "delete") { w.sure = ""; w.remove() } else w.sure = "delete" } } }
    // Mosslight's own styles stay as they are
    Item { id: tell; visible: !w.own; anchors { left: side.right; right: parent.right; margins: 20 } y: 76; height: visible ? 72 : 0
        Rectangle { id: tb; anchors.fill: parent; radius: Theme.r; color: Qt.alpha(Theme.accent, .14); border { width: 2; color: Theme.accent } SequentialAnimation { id: nudge; NumberAnimation { target: tb; property: "anchors.leftMargin"; to: 14; duration: 60 } NumberAnimation { target: tb; property: "anchors.leftMargin"; to: 0; duration: 120; easing.type: Easing.OutBack } } }
        Label { x: 18; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 270; wrapMode: Text.Wrap; text: "\"" + w.saved.name + "\" belongs to Mosslight and stays as it is. Make it yours, and every slider here comes to life." }
        Btn { anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } height: 40; icon: "plus"; text: "Make it mine"; on: true; onClicked: w.fresh(w.saved.id) } }
    Row { id: tabs; anchors { left: side.right; leftMargin: 20; top: tell.bottom; topMargin: w.own ? -58 + 64 : 10 } spacing: 6
        Choice { value: w.tab; options: [["colour", "Colours", "palette"], ["shape", "Shapes", "puzzle"], ["letters", "Letters", "quill"], ["bars", "Taskbar and windows", "windows"], ["extra", "Magic and more", "staff"]]; onChosen: v => w.tab = v } }
    Label { anchors { left: tabs.left; bottom: parent.bottom; bottomMargin: 10 } faint: true; add: -1; text: w.note || (w.own ? "Changes show everywhere at once, and are saved by themselves" : "") }

    // ---- right: a piece of everything, to see it together
    Item { id: show; width: 292; anchors { right: parent.right; rightMargin: 20; top: tabs.bottom; topMargin: 14; bottom: parent.bottom; bottomMargin: 38 } clip: true
        Frame { width: parent.width; height: 392
            Title { x: 24; y: 22; text: "A sample" } Icon { anchors { right: parent.right; rightMargin: 24 } y: 18; size: 34; name: Theme.school.icon }
            Label { x: 24; y: 50; width: 244; wrapMode: Text.Wrap; text: "The lantern swung once, and the road went on." } Label { x: 24; y: 94; faint: true; add: -1; text: "Small print, for those who read it" }
            Row { x: 24; y: 122; spacing: 6; Btn { text: "Button" } Btn { text: "Chosen"; on: true } Btn { text: "No!"; danger: true } }
            Field { x: 24; y: 166; width: 244; icon: "lens"; hint: "Something to find" }
            Slide { x: 24; y: 208; width: 244; value: demo; property real demo: .6; onMoved: v => demo = v }
            Check { x: 24; y: 238; width: 244; text: "A switch"; on: demo; property bool demo: true; onToggled: v => demo = v }
            Row { x: 24; y: 282; spacing: 10; Slot { size: 52; name: "potion" } Slot { size: 52; name: "sword"; glow: true } Slot { size: 52; name: "map" } Repeater { model: 2; Rectangle { required property int index; width: 24; height: 52; radius: Theme.block ? 0 : 12; gradient: Gradient { GradientStop { position: 0; color: Theme.orbs[index][0] } GradientStop { position: 1; color: Theme.orbs[index][1] } } border { width: 2; color: Theme.ring[0] } } } }
            Rule { x: 24; y: 346; width: 244 } }
        Column { y: 404; width: parent.width; spacing: 6; readonly property real c: P.contrast(Qt, w.colours.text, w.colours.panel); readonly property real q: P.contrast(Qt, w.colours.dim, w.colours.panel)
            Row { spacing: 8; Icon { size: 22; name: parent.parent.c >= 7 ? "tick" : parent.parent.c >= 4.5 ? "eye" : "cross" } Label { anchors.verticalCenter: parent.verticalCenter; text: parent.parent.c >= 7 ? "Text is easy to read" : parent.parent.c >= 4.5 ? "Text is readable" : "Text is hard to read" } }
            Row { spacing: 8; Icon { size: 22; name: parent.parent.q >= 4.5 ? "tick" : parent.parent.q >= 3 ? "eye" : "cross" } Label { anchors.verticalCenter: parent.verticalCenter; text: parent.parent.q >= 4.5 ? "So is the small print" : parent.parent.q >= 3 ? "Small print is a little faint" : "Small print is too faint" } }
            Btn { visible: w.own && !w.worldly && (parent.c < 7 || parent.q < 4.5); icon: "lens"; text: "Mend the contrast"; onClicked: w.change(n => { var dark = P.luma(Qt, n.palette.panel) < .5, to = dark ? "#ffffff" : "#000000"; for (var i = 0; i < 20 && P.contrast(Qt, n.palette.text, n.palette.panel) < 7.2; i++) n.palette.text = P.mix(Qt, n.palette.text, to, .15); for (i = 0; i < 20 && P.contrast(Qt, n.palette.dim, n.palette.panel) < 4.8; i++) n.palette.dim = P.mix(Qt, n.palette.dim, to, .12) }) } } }

    // ---- the middle: one page of controls
    Scroll { target: fl }
    Flickable { id: fl; anchors { left: side.right; leftMargin: 20; right: show.left; rightMargin: 34; top: tabs.bottom; topMargin: 14; bottom: parent.bottom; bottomMargin: 38 } clip: true; contentHeight: pg.height + 12; boundsBehavior: Flickable.StopAtBounds
        Loader { id: pg; width: fl.width; sourceComponent: ({ colour: colour, shape: shape, letters: letters, bars: bars, extra: extra })[w.tab]; onLoaded: { fl.contentY = 0; if (Theme.ms) turnIn.restart() } NumberAnimation { id: turnIn; target: pg; property: "opacity"; from: 0; to: 1; duration: Theme.ms * 1.3 } } }

    // a slider, a switch or a choice for one entry of the style
    component Num: Item { id: nm; property string t; property string h: ""; property string path; property real from; property real to; property real by: 1; property real def: 0; property string unit: ""; readonly property real v: { var q = w.get(path); return typeof q === "number" ? q : def } width: pg.width; height: h ? 48 : 38; opacity: w.own ? 1 : .6
        Column { anchors.verticalCenter: parent.verticalCenter; width: 180; Label { text: nm.t } Hint { visible: nm.h !== ""; text: nm.h; width: parent.width } }
        Slide { x: 190; width: parent.width - 260; anchors.verticalCenter: parent.verticalCenter; from: nm.from; to: nm.to; value: nm.v; onMoved: q => { var z = Math.round(q / nm.by) * nm.by; if (z !== nm.v) w.set(nm.path, z) } }
        Label { anchors { right: parent.right; verticalCenter: parent.verticalCenter } faint: true; text: nm.v + nm.unit } }
    component Pick: Item { id: pk; property string t; property string h: ""; property string path; property var opts: []; property var def: ""; readonly property var v: { var q = w.get(path); return q === undefined ? def : q } width: pg.width; height: Math.max(h ? 48 : 40, fw_.height + 6); opacity: w.own ? 1 : .6
        Column { y: 6; width: 180; Label { text: pk.t } Hint { visible: pk.h !== ""; text: pk.h; width: parent.width } }
        Flow { id: fw_; x: 190; y: 3; width: parent.width - 190; spacing: 6; Repeater { model: pk.opts; Btn { required property var modelData; icon: modelData[2] || ""; text: modelData[1]; on: pk.v === modelData[0]; onClicked: w.set(pk.path, modelData[0]) } } } }
    component Turn: Check { property string path; property bool def: true; width: pg.width; opacity: w.own ? 1 : .6; on: { var q = w.get(path); return q === undefined ? def : q } onToggled: v => w.set(path, v) }
    component Dot: Item { id: dt; property string c; property string t; property bool on; property string tip: ""; signal clicked; width: 104; height: 66; opacity: w.own ? 1 : .75
        Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 2; width: dt.on ? 42 : 36; height: width; radius: Theme.block ? 0 : width / 2; color: dt.c || "#000000"; border { width: dt.on ? 3 : 1; color: dt.on ? Theme.accent : Qt.alpha(Theme.text, .5) } scale: da.containsMouse && !dt.on ? 1.1 : 1; Behavior on scale { NumberAnimation { duration: Theme.ms } } }
        Label { y: 46; width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; add: -2; text: dt.t; strong: dt.on; faint: !dt.on }
        MouseArea { id: da; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: dt.clicked() } HoverTip { over: da.containsMouse; text: dt.tip } }

    // the colour that is being changed, wherever it is kept
    function colourOf(g, k) { if (g === "palette") return colours[k] || "#808080"; if (g === "art") return "#" + String((d.art || {})[k] || "808080").replace("#", ""); if (g === "win") return (d.window || {})[k] || colours.panel; var o = g === "orb" ? (d.orbs || [["#808080", "#202020"], ["#808080", "#202020"]])[+k[0]] : d.ring || ["#808080", "#202020"]; return o[+k[g === "orb" ? 1 : 0]] }
    function paint(c) { var g = group, k = key; change(n => { if (g === "palette") n.palette[k] = c; else if (g === "art") n.art = Object.assign({}, n.art, { [k]: c.slice(1) }); else if (g === "win") n.window = Object.assign({}, n.window, { [k]: c }); else if (g === "orb") { n.orbs = n.orbs || copy(Theme.orbs); n.orbs[+k[0]][+k[1]] = c } else { n.ring = n.ring || copy(Theme.ring); n.ring[+k[0]] = c } }) }
    function sel(g, k) { group = g; key = k }
    function roll() { var h = Math.random(), a = h + (Math.random() < .5 ? .5 : .28 + Math.random() * .2) + (Math.random() - .5) * .1, v = .35 + Math.random() * .6, l = w.d.light === true; change(n => n.palette = P.make(Qt, h, a, v, l)); calm() }
    function whole() { var b = base || (base = copy(d.palette)); change(n => n.palette = P.shift(Qt, b, turn, vivid, light)) }

    Component { id: colour; Column { spacing: 8
        Turn { path: "_"; text: "Take the colours of the world"; hint: "They change with the place you are in. Switch off to choose your own"; on: w.worldly; onToggled: v => { w.change(n => n.palette = v ? "world" : Object.assign({}, Theme.worldNow.palette)); w.calm() } }
        Column { visible: !w.worldly; width: parent.width; spacing: 8
            Row { spacing: 6; Btn { icon: "dice"; text: "Surprise me"; tip: "A new set of colours that go together. Undo brings the old ones back"; onClicked: w.roll() } Btn { icon: "moon"; text: "Dark"; on: P.luma(Qt, w.colours.bg) < .5; onClicked: if (!on) { w.change(n => n.palette = P.make(Qt, P.hue(Qt, n.palette.edge), P.hue(Qt, n.palette.accent), .55, false)); w.calm() } } Btn { icon: "sun"; text: "Bright"; on: P.luma(Qt, w.colours.bg) >= .5; onClicked: if (!on) { w.change(n => n.palette = P.make(Qt, P.hue(Qt, n.palette.edge), P.hue(Qt, n.palette.accent), .55, true)); w.calm() } } }
            Head { text: "All at once" }
            Repeater { model: [["Turn the colours", "turn", -.5, .5, 0], ["Vividness", "vivid", 0, 2, 1], ["Brightness", "light", -1, 1, 0]]; Item { id: al; required property var modelData; width: pg.width; height: 36; opacity: w.own ? 1 : .6; Label { text: al.modelData[0]; anchors.verticalCenter: parent.verticalCenter } Slide { x: 190; width: parent.width - 260; anchors.verticalCenter: parent.verticalCenter; from: al.modelData[2]; to: al.modelData[3]; value: w[al.modelData[1]]; onMoved: v => { if (!w.own) { w.change(() => {}); return } w[al.modelData[1]] = Math.abs(v - al.modelData[4]) < .03 ? al.modelData[4] : v; w.whole() } } } }
            Head { text: "One by one" }
            Flow { width: parent.width; Repeater { model: P.KEYS; Dot { required property var modelData; c: w.colours[modelData[0]]; t: modelData[1]; tip: modelData[2]; on: w.group === "palette" && w.key === modelData[0]; onClicked: { w.sel("palette", modelData[0]); w.calm() } } } } }
        Item { visible: !w.worldly || w.group !== "palette"; width: parent.width; height: cp.height + 28; Surface { anchors.fill: parent; role: "tip"; shadow: false } ColorPick { id: cp; x: 16; y: 14; width: Math.min(parent.width - 32, 470); color: w.colourOf(w.group, w.key); onPicked: c => w.paint(c) } }
        Turn { visible: !w.worldly; path: "auto"; text: "Match everything else to these"; hint: "Carved pieces, title bars and orbs follow the nine colours" }
        Column { visible: w.d.auto === false || w.worldly; width: parent.width; spacing: 8
            Head { visible: w.d.surface === "art"; text: "Carved pieces" } Flow { visible: w.d.surface === "art"; width: parent.width; Repeater { model: P.ART; Dot { required property var modelData; c: w.colourOf("art", modelData[0]); t: modelData[1]; on: w.group === "art" && w.key === modelData[0]; onClicked: w.sel("art", modelData[0]) } } }
            Head { text: "Title bars and orbs" } Flow { width: parent.width; Repeater { model: [["win", "titleTop", "Title, above"], ["win", "titleBottom", "Title, below"], ["orb", "00", "First orb"], ["orb", "01", "Its depth"], ["orb", "10", "Second orb"], ["orb", "11", "Its depth"], ["ring", "0", "Ring, lit"], ["ring", "1", "Ring, shade"]]; Dot { required property var modelData; c: w.colourOf(modelData[0], modelData[1]); t: modelData[2]; on: w.group === modelData[0] && w.key === modelData[1]; onClicked: w.sel(modelData[0], modelData[1]) } } } } } }

    Component { id: shape; Column { spacing: 8
        Head { text: "What things are made of" }
        Flow { width: parent.width; spacing: 10; Repeater { model: [["art", "Carved", "Stone, metal and jewels", "hammer"], ["round", "Smooth", "Soft or clear as glass", "crystal"], ["block", "Pixels", "Chunky, like old games", "grid"]]; Item { id: su; required property var modelData; readonly property bool on: w.d.surface === modelData[0]; width: 170; height: 96; Surface { anchors.fill: parent; role: "tip"; shadow: false } Rectangle { visible: su.on || sm.containsMouse; anchors.fill: parent; color: Qt.alpha(Theme.spell, su.on ? .18 : .08); border { width: su.on ? 2 : 1; color: Theme.spell } } Icon { x: 14; y: 14; size: 34; name: su.modelData[3] } Label { x: 58; y: 20; strong: true; text: su.modelData[1] } Hint { x: 14; y: 58; width: parent.width - 24; text: su.modelData[2] } MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: w.change(n => { n.surface = su.modelData[0]; if (n.surface === "art" && !n.art) P.dress(Qt, Object.assign(n, n.palette === "world" ? {} : {})) }) } } } }
        Num { visible: w.d.surface !== "block"; t: "Rounded corners"; path: "radius"; from: 0; to: 28; def: Theme.r; unit: " px" }
        Column { visible: w.d.surface === "round"; width: parent.width; spacing: 8
            Num { t: "See-through"; h: "100% hides what is behind"; path: "look.opacity"; from: 40; to: 100; by: 2; def: 100; unit: "%" }
            Num { t: "Gloss"; h: "Light from above"; path: "look.gloss"; from: 0; to: 100; by: 5; def: 14; unit: "%" }
            Num { t: "Outline strength"; path: "look.line"; from: 0; to: 100; by: 5; def: 50; unit: "%" }
            Num { t: "Outline width"; path: "look.lineWidth"; from: 0; to: 4; def: 1; unit: " px" } }
        Turn { path: "window.shadow"; text: "Shadows"; hint: "Under menus and windows" }
        Head { text: "Places and pictures" }
        Pick { t: "Scenery"; path: "scene"; def: "painted"; opts: [["rendered", "Three dimensions", "globe"], ["painted", "Painted", "palette"], ["pixel", "Pixels", "grid"]] }
        Pick { t: "Icons"; path: "icons"; def: "realm"; opts: [["realm", "Sculpted", "potion"], ["pixel", "Pixels", "grid"]] } } }

    Component { id: letters; Column { id: lt; spacing: 8; property string path: "font"; readonly property var all: Qt.fontFamilies().filter(f => !/^(\.|Noto Color|Symbols|D050|Standard Symbols|.*(Emoji|Math|Barcode))/.test(f))
        Num { t: "Size"; h: "On top of the text size in Settings"; path: "fontAdd"; from: -3; to: 8; def: 0; unit: " px" }
        Row { spacing: 6; Btn { text: "Letters for reading"; on: lt.path === "font"; onClicked: lt.path = "font" } Btn { text: "Letters for titles"; on: lt.path === "titleFont"; onClicked: lt.path = "titleFont" } }
        Field { id: fq; width: 300; icon: "lens"; hint: "Find a font" }
        Flow { width: parent.width; spacing: 8; Repeater { model: (lt.path === "titleFont" ? ["pixel"] : []).concat(lt.all.filter(f => !fq.text || f.toLowerCase().includes(fq.text.toLowerCase()))).slice(0, 60); Item { id: fo; required property string modelData; readonly property bool on: (w.d[lt.path] || "") === modelData; width: (pg.width - 8) / 2; height: 58; Surface { anchors.fill: parent; role: "tip"; shadow: false } Rectangle { visible: fo.on || fm_.containsMouse; anchors.fill: parent; color: Qt.alpha(Theme.spell, fo.on ? .18 : .08); border { width: fo.on ? 2 : 1; color: Theme.spell } }
            Text { x: 14; y: 7; width: parent.width - 24; elide: Text.ElideRight; text: "The lantern road"; color: Theme.text; font { family: fo.modelData === "pixel" ? Theme.font : fo.modelData; pixelSize: 21 } } Hint { x: 14; y: 36; width: parent.width - 24; elide: Text.ElideRight; wrapMode: Text.NoWrap; text: fo.modelData === "pixel" ? "Hand-made pixels" : fo.modelData } MouseArea { id: fm_; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: w.set(lt.path, fo.modelData) } } } }
        Hint { width: parent.width; text: "Fonts you install with pacman appear here the next time you log in." } } }

    Component { id: bars; Column { spacing: 8
        Head { text: "The taskbar" }
        Num { t: "Height"; path: "panel.height"; from: 44; to: 76; by: 2; def: 50; unit: " px" }
        Num { t: "Gap around it"; h: "When it floats"; path: "panel.margin"; from: 0; to: 30; def: 10; unit: " px" }
        Num { t: "Space at its ends"; path: "panel.inset"; from: 4; to: 80; by: 2; def: 8; unit: " px" }
        Check { width: parent.width; text: "Floating"; hint: "For every style"; on: Config.s.floatPanel; onToggled: v => Config.s.floatPanel = v }
        Head { text: "Windows" }
        Num { t: "Round corners"; path: "window.corner"; from: 0; to: 20; def: 8; unit: " px" }
        Num { t: "Frame"; path: "window.border"; from: 0; to: 8; def: 1; unit: " px" }
        Num { t: "Title bar"; h: "Room above and below"; path: "window.titlePad"; from: 1; to: 14; def: 6; unit: " px" }
        Pick { t: "Buttons"; path: "window.buttons"; def: "dots"; opts: [["gems", "Jewels", "crystal"], ["dots", "Dots", "orb"], ["plain", "Signs", "cross"]] }
        Hint { visible: w.d.surface !== "art" && (w.d.window || {}).buttons === "gems"; width: parent.width; text: "Jewels are carved: choose Carved under Shapes to see them." } } }

    Component { id: extra; Column { spacing: 8
        Head { text: "The school of magic it prefers" } Hint { width: parent.width; text: "Used while Settings > Magic says \"The style's own\"" + (Config.s.windowMagic === "style" ? "." : ". Right now you have chosen one yourself.") } Btn { visible: Config.s.windowMagic !== "style"; text: "Follow the style"; onClicked: Config.s.windowMagic = "style" }
        Flow { width: parent.width; spacing: 6; Repeater { model: Theme.schools; Btn { required property var modelData; icon: modelData.icon; iconSize: 26; height: 38; text: modelData.name; tip: modelData.hint; on: (w.d.magic || "arcane") === modelData.id; onClicked: w.set("magic", modelData.id) } } }
        Head { text: "And the rest" }
        Pick { t: "Pointer"; path: "cursor"; def: "MosslightSoft"; opts: [["MosslightForged", "Forged"], ["MosslightSoft", "Soft"], ["Mosslight", "Pixels"]] }
        Pick { t: "Sounds"; path: "sounds"; def: ""; opts: [["", "Plucked strings", "note"], ["pixel/", "Bleeps", "horn"]] }
        Num { visible: w.d.scene === "pixel"; t: "Pictures a second"; h: "Of the pixel scenery"; path: "maxFps"; from: 6; to: 60; by: 2; def: 12 }
        Item { id: bl; width: pg.width; height: 44; opacity: w.own ? 1 : .6; Label { text: "In a few words"; anchors.verticalCenter: parent.verticalCenter } Field { x: 190; width: parent.width - 190; anchors.verticalCenter: parent.verticalCenter; enabled: w.own; text: w.saved.blurb || ""; hint: "Shown in Settings"; input.maximumLength: 60; input.onTextEdited: w.set("blurb", text) } }
        Btn { icon: "folder"; text: "Open its folder"; tip: "style.json holds all of this as text"; onClicked: App.openFiles(w.saved.dir) } } }
}
