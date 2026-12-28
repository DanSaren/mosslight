import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import QtQuick
import qs.core
import qs.kit

// Settings. Pages and their rows are data (pages.json, and "settings" in each module.json); a page may also
// name a "view": one of the components below, shown above its rows.
//   rows: b = switch, n = slider [min, max, step, unit], c = choices, x = text; t = label, h = hint, "if" = hide unless that is on
FloatingWindow {
    id: w
    property var ctx
    title: "Settings"; implicitWidth: 1060; implicitHeight: 740; minimumSize: Qt.size(780, 460); color: Theme.bg
    onVisibleChanged: if (!visible) App.closed(ctx)
    readonly property var s: Config.s
    property string page: Pages.pages[ctx.arg] ? ctx.arg : "World"
    function receive(p) { if (Pages.pages[p]) { find.text = ""; page = p } }
    readonly property string q: find.text.trim()
    readonly property var hits: Pages.search(q)
    readonly property var views: ({ world: world, style: style, magic: magic, taskbar: taskbar, widgets: widgets, companions: companions, display: disp, sound: snd, network: net, keyboard: kb, shortcuts: cuts, terminal: term, defaults: defaults, startup: start, date: date, modules: modules, about: about })
    property string ask: ""
    onPageChanged: { fl.contentY = 0; ask = ""; if (Theme.ms) turn.restart() }
    ParallelAnimation { id: turn; NumberAnimation { target: body; property: "opacity"; from: 0; to: 1; duration: Theme.ms * 1.2 } NumberAnimation { target: body; property: "x"; from: 18; to: 0; duration: Theme.ms * 1.4; easing.type: Easing.OutCubic } }
    component Hint: Label { faint: true; add: -2; wrapMode: Text.Wrap }
    Shortcut { sequences: ["Ctrl+F", "/"]; onActivated: { find.input.forceActiveFocus(); find.input.selectAll() } }
    Shortcut { sequences: ["Ctrl+W"]; onActivated: w.visible = false }

    Rectangle { id: side; width: 244; height: parent.height; color: Theme.panel; Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Qt.alpha(Theme.edge, .4) }
        Field { id: find; x: 12; y: 14; width: parent.width - 24; height: 38; icon: "lens"; hint: "Search settings"; focus: true; Keys.onEscapePressed: text = ""; onAccepted: if (w.hits.length) { var p = w.hits[0].page; text = ""; w.page = p } }
        Scroll { target: nf }
        Flickable { id: nf; x: 10; y: 62; width: parent.width - 28; height: parent.height - y - 8; clip: true; contentHeight: nav.height; boundsBehavior: Flickable.StopAtBounds
            Column { id: nav; width: parent.width; spacing: 1
                Repeater { model: Pages.categories
                    Column { id: cat; required property var modelData; required property int index; width: nav.width; spacing: 1
                        Text { text: cat.modelData.name; color: Theme.accent; topPadding: cat.index ? 12 : 2; bottomPadding: 4; leftPadding: 4; font { family: Theme.titleFont; pixelSize: Theme.fs - 1; weight: Font.Bold } }
                        Repeater { model: cat.modelData.pages
                            Item { id: nb; required property string modelData; readonly property bool here: w.page === modelData && !w.q; readonly property bool match: !w.q || w.hits.some(h => h.page === modelData); width: nav.width; height: 34; opacity: match ? 1 : .35
                                Rectangle { anchors.fill: parent; radius: Theme.r * .6; color: Qt.alpha(Theme.spell, nb.here ? .26 : na.containsMouse ? .1 : 0); Behavior on color { ColorAnimation { duration: Theme.ms * .6 } } Rectangle { visible: nb.here; width: 3; height: parent.height; color: Theme.spell } }
                                Icon { x: 9; size: 24; anchors.verticalCenter: parent.verticalCenter; name: Pages.pages[nb.modelData].icon; scale: na.containsMouse ? 1.12 : 1; Behavior on scale { NumberAnimation { duration: Theme.ms; easing.type: Easing.OutBack } } } Label { x: 42; width: parent.width - 46; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter; text: nb.modelData; strong: nb.here }
                                MouseArea { id: na; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { find.text = ""; w.page = nb.modelData } } } } } } } } }

    Scroll { target: fl }
    Flickable { id: fl; anchors { left: side.right; right: parent.right; top: parent.top; bottom: parent.bottom; margins: 24; rightMargin: 28 } clip: true; contentHeight: body.height + 10; boundsBehavior: Flickable.StopAtBounds
        Column { id: body; width: fl.width; spacing: 10
            // ---- one page
            Item { visible: !w.q; width: parent.width; height: 62
                Slot { size: 52; name: (Pages.pages[w.page] || {}).icon || "gear" } Title { x: 68; y: 4; px: 3; text: w.page } Label { x: 68; y: 33; faint: true; text: (Pages.pages[w.page] || {}).hint || "" }
                Btn { visible: Pages.keys(w.page).length > 0; enabled: Pages.keys(w.page).some(k => { w.s[k]; return !Config.isDefault(k) }); anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: w.ask === "page" ? "Really reset?" : "Reset page"; danger: w.ask === "page"; onClicked: if (w.ask === "page") { Config.reset(Pages.keys(w.page)); w.ask = "" } else w.ask = "page" } }
            Rule { visible: !w.q; width: parent.width }
            Loader { visible: active; active: !w.q && !!w.views[(Pages.pages[w.page] || {}).view]; width: parent.width; sourceComponent: active ? w.views[Pages.pages[w.page].view] : null }
            Repeater { model: w.q ? [] : (Pages.pages[w.page] || {}).rows || []; Row2 {} }
            Btn { visible: !w.q && w.page === "About"; text: w.ask === "all" ? "Confirm: reset every setting" : "Reset every setting"; danger: w.ask === "all"; onClicked: if (w.ask === "all") { Config.reset(); w.ask = "" } else w.ask = "all" }
            // ---- what the search found: settings can be changed right here
            Title { visible: !!w.q; px: 3; text: w.hits.length ? "Found " + w.hits.length : "Nothing found" }
            Label { visible: !!w.q && !w.hits.length; text: "Try another word, such as \"animation\", \"wifi\" or \"text size\"."; faint: true }
            Repeater { model: w.hits.slice(0, 40); Item { id: hr; required property var modelData; width: body.width; height: hc.height + 18
                Rectangle { anchors.fill: parent; radius: Theme.r; color: Qt.alpha(Theme.panel, .8); border { width: 1; color: Qt.alpha(Theme.edge, .35) } }
                Icon { x: 12; y: 12; size: 28; name: hr.modelData.icon }
                Column { id: hc; x: 52; y: 9; width: parent.width - 150; Label { visible: !hr.modelData.row; text: hr.modelData.title; strong: true } Hint { visible: !hr.modelData.row; text: hr.modelData.hint } Loader { active: !!hr.modelData.row; width: parent.width; sourceComponent: Row2 { modelData: hr.modelData.row } } Hint { visible: !!hr.modelData.row; text: "In " + hr.modelData.page } }
                Btn { anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } flat: true; text: "Go there"; onClicked: { var p = hr.modelData.page; find.text = ""; w.page = p } } } } } }

    component Row2: Item {
        id: r; required property var modelData; readonly property var m: modelData; readonly property var v: w.s[m.k]
        visible: !m.if || w.s[m.if]; width: parent ? parent.width : 500; height: m.b ? (m.h ? 48 : 36) : Math.max(m.h ? 50 : 38, ld.height + 4)
        Check { visible: !!r.m.b; width: parent.width - 30; anchors.verticalCenter: parent.verticalCenter; text: r.m.t; hint: r.m.h || ""; on: r.v === true; onToggled: q => w.s[r.m.k] = q }
        Column { visible: !r.m.b; anchors.verticalCenter: parent.verticalCenter; width: 236; Label { text: r.m.t } Hint { visible: !!r.m.h; text: r.m.h || ""; width: parent.width } }
        Loader { id: ld; x: 250; width: Math.max(200, parent.width - 290); anchors.verticalCenter: parent.verticalCenter; active: !r.m.b; sourceComponent: r.m.n ? num : r.m.c ? cho : txt }
        // back to how it was
        Label { visible: r.v !== undefined && !Config.isDefault(r.m.k); text: "↺"; add: 3; faint: !ua.containsMouse; anchors { right: parent.right; verticalCenter: parent.verticalCenter } MouseArea { id: ua; anchors { fill: parent; margins: -6 } hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Config.reset([r.m.k]) } HoverTip { over: ua.containsMouse; text: "Back to the default" } }
        Component { id: num; Row { spacing: 14
            Slide { width: 240; from: r.m.n[0]; to: r.m.n[1]; value: r.v; onMoved: q => { var z = Math.round(q / r.m.n[2]) * r.m.n[2]; w.s[r.m.k] = r.m.n[2] < 1 ? Math.round(z * 100) / 100 : Math.round(z) } }
            Label { anchors.verticalCenter: parent.verticalCenter; faint: true; text: (r.m.n[2] < 1 ? r.v.toFixed(r.m.n[2] < 0.1 ? 2 : 1) : r.v) + r.m.n[3] } } }
        Component { id: cho; Flow { spacing: 6; Repeater { model: r.m.c; Btn { required property var modelData; text: modelData[1]; on: r.v === modelData[0]; onClicked: w.s[r.m.k] = modelData[0] } } } }
        Component { id: txt; Field { id: tf; input.maximumLength: 200; text: r.v; input.onTextEdited: late.restart(); Timer { id: late; interval: 700; onTriggered: w.s[r.m.k] = tf.text }
            Connections { target: r; function onVChanged() { if (!tf.input.activeFocus) tf.text = r.v } } } }
    }

    Component { id: world; Column { spacing: 14
        Flow { width: parent.width; spacing: 12
            Repeater { model: Registry.worlds
                Item { id: card; required property var modelData; readonly property bool on: !w.s.wallpaper && Theme.world === modelData.id; width: 198; height: 168
                    Surface { anchors.fill: parent; role: "tip"; shadow: false; line: card.on ? Theme.accent : Theme.edge } Rectangle { visible: card.on || wm.containsMouse; anchors.fill: parent; color: Qt.alpha(Theme.spell, .12); border { width: card.on ? 2 : 1; color: Theme.spell } }
                    Item { x: 10; y: 10; width: 178; height: 100; clip: true; Rectangle { anchors.fill: parent; gradient: Gradient { GradientStop { position: 0; color: card.modelData.palette.raised } GradientStop { position: 1; color: card.modelData.palette.bg } } } Image { anchors.centerIn: parent; width: 178; height: 100; scale: wm.containsMouse ? 1.06 : 1; Behavior on scale { NumberAnimation { duration: Theme.ms * 2; easing.type: Easing.OutCubic } } source: "file://" + card.modelData.dir + "/thumbs/" + card.modelData.id + ".png" } }
                    Label { x: 14; y: 114; text: card.modelData.name; strong: true } Hint { x: 14; y: 138; width: 172; wrapMode: Text.NoWrap; elide: Text.ElideRight; text: card.modelData.blurb || "" }
                    MouseArea { id: wm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { w.s.journey = false; w.s.wallpaper = ""; w.s.world = card.modelData.id } } } } }
        Row { spacing: 8; Field { id: wp; width: 330; icon: "image"; hint: "Or your own image: /path/to/picture.png"; text: w.s.wallpaper; onAccepted: use.clicked() } Btn { id: use; text: "Use image"; onClicked: w.s.wallpaper = wp.text.replace(/^~/, App.home) } Btn { text: "Clear"; enabled: w.s.wallpaper !== ""; onClicked: { w.s.wallpaper = ""; wp.text = "" } } } } }

    // every style, drawn in its own colours, whatever they are
    Component { id: style; Column { spacing: 14
        Flow { width: parent.width; spacing: 12; Repeater { model: Registry.styles
            Item { id: sc; required property var modelData; readonly property bool on: Theme.skin.id === modelData.id; readonly property var q: modelData.palette === "world" ? Theme.worldNow.palette : modelData.palette; readonly property bool art: modelData.surface === "art"; readonly property string d: Theme.folder(modelData); width: 300; height: 148
                Loader { anchors.fill: parent; sourceComponent: sc.art ? carved : plain } Component { id: carved; BorderImage { source: sc.d + "panel.png"; border { left: 24; right: 24; top: 24; bottom: 24 } } } Component { id: plain; Rectangle { radius: sc.modelData.surface === "block" ? 0 : 14; color: sc.q.panel; border { width: sc.modelData.surface === "block" ? 4 : 1; color: sc.q.edge } } }
                Rectangle { visible: sc.on || sm.containsMouse; anchors { fill: parent; margins: -3 } color: "transparent"; radius: sc.modelData.surface === "round" ? 16 : 4; border { width: 2; color: sc.on ? Theme.spell : Qt.alpha(Theme.spell, .5) } }
                Text { x: 24; y: 22; text: sc.modelData.name; color: sc.q.accent; font { family: sc.modelData.titleFont === "pixel" ? sc.modelData.font : sc.modelData.titleFont || sc.modelData.font; pixelSize: 21; weight: Font.Bold } } Text { x: 24; y: 50; width: 250; elide: Text.ElideRight; text: sc.modelData.blurb || ""; color: sc.q.dim; font { family: sc.modelData.font; pixelSize: 15 } }
                Row { x: 24; y: 88; spacing: 8; Repeater { model: [sc.q.raised, sc.q.edge, sc.q.accent, sc.q.accent2, sc.q.danger]; Rectangle { required property var modelData; width: 26; height: 26; radius: sc.modelData.surface === "block" ? 0 : 13; color: modelData; border { width: 1; color: "#40ffffff" } } } }
                Icon { x: parent.width - 72; y: 74; size: 44; name: (Theme.schools.find(m => m.id === sc.modelData.magic) || {}).icon || "leaf" }
                MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: w.s.style = sc.modelData.id }
                Btn { visible: !!sc.modelData.mine; anchors { right: parent.right; rightMargin: 18 } y: 16; icon: "brush"; tip: "Change or rename it"; onClicked: { w.s.style = sc.modelData.id; App.launch("atelier") } } } } }
        Row { spacing: 8; Btn { icon: "brush"; height: 40; iconSize: 26; text: Theme.skin.mine ? "Change or rename this style" : "Design my own"; on: true; onClicked: App.launch("atelier", Theme.skin.mine ? undefined : "new") } Btn { height: 40; icon: "palette"; text: "Style workshop"; visible: !Theme.skin.mine; onClicked: App.launch("atelier") } Btn { height: 40; icon: "folder"; text: "Open its folder"; onClicked: App.openFiles(Theme.skin.dir) } }
        Label { visible: !Theme.ownColors; text: "Colours"; strong: true }
        Flow { visible: !Theme.ownColors; width: parent.width; spacing: 8
            Btn { text: "Match the world"; on: w.s.palette === "world"; onClicked: w.s.palette = "world" }
            Repeater { model: Registry.worlds; Rectangle { id: sw; required property var modelData; readonly property var q: modelData.palette; width: 114; height: 34; radius: Theme.r * .75; color: q.panel; border { width: w.s.palette === modelData.id ? 3 : 1; color: w.s.palette === modelData.id ? q.accent : q.edge }
                Row { anchors.centerIn: parent; spacing: 4; Repeater { model: [sw.q.raised, sw.q.edge, sw.q.accent, sw.q.accent2, sw.q.danger]; Rectangle { required property var modelData; width: 14; height: 14; radius: Theme.block ? 0 : 7; color: modelData } } }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: w.s.palette = sw.modelData.id } } } } } }
    Component { id: magic; Column { spacing: 14
        Item { visible: !App.ctl; width: parent.width; height: 92; Surface { anchors.fill: parent; role: "tip"; shadow: false; line: Theme.accent } Rectangle { anchors.fill: parent; color: Qt.alpha(Theme.accent, .12); border { width: 2; color: Theme.accent } }
            Slot { x: 16; anchors.verticalCenter: parent.verticalCenter; size: 60; name: "hourglass"; glow: true }
            Label { x: 92; y: 14; strong: true; add: 1; text: App.magicState === "broken" ? "Window magic is asleep" : "Log out and in once to see these" } Label { x: 92; y: 38; width: parent.width - 260; wrapMode: Text.Wrap; add: -1; text: App.magicState === "broken" ? "A system update got in its way. Run ~/mosslight/compositor/build.sh, then log in again." : "They come from Mosslight's own window manager, which only starts at login. Save your work first." }
            Btn { visible: App.magicState !== "broken"; anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } height: 40; icon: "door"; iconSize: 26; text: "Log out..."; on: true; onClicked: App.overlay = "power" } }
        Flow { width: parent.width; spacing: 12; Repeater { model: [["style", "The style's own", "palette", "Each style knows a school"]].concat(Theme.schools.map(m => [m.id, m.name, m.icon, m.hint]), [["off", "None", "hammer", "Appear and vanish at once"]])
            Item { id: mc; required property var modelData; readonly property bool on: w.s.windowMagic === modelData[0]; width: 198; height: 132; Surface { anchors.fill: parent; role: "tip"; shadow: false } Rectangle { visible: mc.on || mm.containsMouse; anchors.fill: parent; color: Qt.alpha(Theme.spell, mc.on ? .18 : .08); border { width: mc.on ? 2 : 1; color: Theme.spell } }
                Slot { x: 71; y: 12; size: 56; name: mc.modelData[2]; glow: mc.on || mm.containsMouse } Label { y: 72; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: mc.modelData[1]; strong: true } Hint { x: 8; y: 95; width: parent.width - 16; horizontalAlignment: Text.AlignHCenter; text: mc.modelData[3]; maximumLineCount: 2; lineHeight: .85 }
                MouseArea { id: mm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: w.s.windowMagic = mc.modelData[0] } } } }
        Btn { icon: "eye"; text: "Try it on a small window"; onClicked: App.launch("scribe") } } }
    Component { id: taskbar; Column { spacing: 6
        Label { text: "Start button"; strong: true } Flow { width: parent.width; spacing: 8; bottomPadding: 10
            Repeater { model: ["start", "crystal", "orb", "portal", "staff", "hat", "dice", "shield", "compass", "lantern"]; Item { id: sb; required property string modelData; width: 52; height: 52; Slot { size: 52; name: sb.modelData; glow: Config.s.startIcon === sb.modelData || sh.containsMouse } MouseArea { id: sh; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Config.s.startIcon = sb.modelData } } } }
        Label { text: "On the right side"; strong: true } Hint { text: "Right-click the taskbar itself for quick options." }
        Repeater { model: Registry.ofKind("panel"); Row { id: pi; required property var modelData; spacing: 12; Icon { size: 30; name: pi.modelData.icon; anchors.verticalCenter: parent.verticalCenter } Check { width: 460; text: pi.modelData.name; hint: pi.modelData.hint || ""; on: !w.s.panelOff.includes(pi.modelData.id); onToggled: Config.flip("panelOff", pi.modelData.id) } } }
        Label { text: "Pinned programs"; strong: true; topPadding: 10 }
        Flow { width: parent.width; spacing: 8; Repeater { model: w.s.panelPins.map(id => App.program(id)).filter(p => p); Row { id: pp; required property var modelData; required property int index; spacing: 2
            Btn { text: "‹"; width: 26; enabled: pp.index > 0; onClicked: { var l = w.s.panelPins.slice(), x = l[pp.index]; l[pp.index] = l[pp.index - 1]; l[pp.index - 1] = x; w.s.panelPins = l } } Item { width: 40; height: 34; Icon { anchors.centerIn: parent; size: 30; name: pp.modelData.icon || "app"; img: pp.modelData.img || "" } HoverHandler { id: ph } HoverTip { over: ph.hovered; text: pp.modelData.name } } Btn { text: "✕"; width: 26; tip: "Unpin"; onClicked: Config.flip("panelPins", pp.modelData.id) } } } }
        Hint { text: "To pin something, right-click it in the start menu or on the taskbar. Drag it along the taskbar to move it." } Item { width: 1; height: 6 } } }
    Component { id: widgets; Column { spacing: 8
        Hint { width: parent.width; text: "Drag a widget by its top edge to move it, and by its lower corners to change its size. Right-click it for more." }
        Repeater { model: Registry.ofKind("widget"); Row { id: wi; required property var modelData; spacing: 12; Slot { size: 48; name: wi.modelData.icon; glow: w.s.widgets.includes(wi.modelData.id); anchors.verticalCenter: parent.verticalCenter } Check { width: 460; height: 52; text: wi.modelData.name; hint: wi.modelData.hint || ""; on: w.s.widgets.includes(wi.modelData.id); onToggled: Config.flip("widgets", wi.modelData.id) } Btn { visible: !!wi.modelData.multi && w.s.widgets.includes(wi.modelData.id); anchors.verticalCenter: parent.verticalCenter; icon: "plus"; text: "Another"; onClicked: { var n = 2; while (w.s.widgets.includes(wi.modelData.id + "#" + n)) n++; var p = Config.copy(w.s.widgetPlaces), at = wi.modelData.place || [.8, .3]; p[wi.modelData.id + "#" + n] = [Math.max(0, at[0] - .06 * n), Math.min(1, at[1] + .04 * n)]; w.s.widgetPlaces = p; w.s.widgets = w.s.widgets.concat([wi.modelData.id + "#" + n]) } } } } } }
    Component { id: companions; Column { spacing: 10
        Flow { width: parent.width; spacing: 8; Repeater { model: Friends.all; Item { id: cf; required property var modelData; readonly property bool here: Friends.isHere(modelData.id); width: 104; height: 104; Slot { x: 20; y: 4; size: 64; name: cf.modelData.icon; glow: cf.here || cm.containsMouse } Icon { visible: Friends.main.id === cf.modelData.id; x: 72; y: 0; size: 20; name: "crown" } Label { y: 74; width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; add: -1; strong: cf.here; text: Friends.name(cf.modelData) } MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Friends.toggle(cf.modelData.id) } HoverTip { over: cm.containsMouse; title: cf.modelData.species || ""; text: cf.here ? "Lives here. Click to say goodbye for now" : "Click to invite" } } } }
        Btn { icon: Friends.main.icon; iconSize: 26; height: 40; text: "Names, clothes and more in the burrow"; onClicked: App.launch("burrow") } } }
    Component { id: defaults; Column { id: df; spacing: 12; property var kinds: [["Web pages", "x-scheme-handler/https", "compass"], ["Email", "x-scheme-handler/mailto", "scroll"], ["Text", "text/plain", "quill"], ["Pictures", "image/png", "image"], ["Music", "audio/mpeg", "note"], ["Video", "video/mp4", "film"], ["PDF", "application/pdf", "book"], ["Folders", "inode/directory", "folder"]]
        Hint { width: parent.width; text: "What other programs, and \"Open with the usual program\" in Files, will use." }
        Repeater { model: df.kinds; Row { id: dk; required property var modelData; spacing: 12; property var choices: []; property string now: ""
            Process { id: gm; running: true; command: ["gio", "mime", dk.modelData[1]]; stdout: StdioCollector { onStreamFinished: { var l = text.split("\n"); dk.now = (l[0].match(/: (\S+\.desktop)/) || ["", ""])[1]; var s = {}; l.slice(1).forEach(x => { var m = x.match(/^\s+(\S+)\.desktop/); if (m) s[m[1]] = 1 }); dk.choices = Object.keys(s) } } }
            Icon { size: 28; name: dk.modelData[2]; anchors.verticalCenter: parent.verticalCenter } Label { width: 110; text: dk.modelData[0]; anchors.verticalCenter: parent.verticalCenter }
            Flow { width: 480; spacing: 6; Label { visible: !dk.choices.length; text: "No installed program offers this"; faint: true; height: 34; verticalAlignment: Text.AlignVCenter } Repeater { model: dk.choices; Btn { required property string modelData; readonly property var e: DesktopEntries.byId(modelData); text: e ? e.name : modelData; on: dk.now === modelData + ".desktop"; onClicked: { App.run(["xdg-mime", "default", modelData + ".desktop", dk.modelData[1]]); dk.now = modelData + ".desktop" } } } } } } } }
    Component { id: date; Column { id: dt; spacing: 10; property string zone: ""; property bool ntp: false; property var zones: []; property string msg: ""
        Process { id: td; running: true; command: ["timedatectl", "show"]; stdout: StdioCollector { onStreamFinished: { dt.zone = (text.match(/Timezone=(.*)/) || ["", ""])[1]; dt.ntp = /NTP=yes/.test(text) } } } Process { running: true; command: ["timedatectl", "list-timezones"]; stdout: StdioCollector { onStreamFinished: dt.zones = text.split("\n").filter(x => x) } }
        Process { id: ts; stderr: StdioCollector { id: te } onExited: c => { dt.msg = c ? te.text.trim() || "That was not allowed" : ""; td.running = true } } SystemClock { id: tc; precision: SystemClock.Seconds }
        Text { text: Qt.formatDateTime(tc.date, "HH:mm:ss"); color: Theme.accent; font { family: Theme.titleFont; pixelSize: 46; weight: Font.Bold } } Label { text: Qt.formatDateTime(tc.date, "dddd d MMMM yyyy") + "   ·   " + dt.zone.replace(/_/g, " "); faint: true }
        Hint { visible: dt.msg !== ""; text: dt.msg; color: Theme.danger; width: parent.width }
        Check { text: "Set the time from the internet"; on: dt.ntp; onToggled: v => { ts.command = ["timedatectl", "set-ntp", v ? "true" : "false"]; ts.running = true } }
        Field { id: zq; width: 340; icon: "lens"; hint: "Change time zone: type a city" }
        Flow { width: parent.width; spacing: 6; visible: zq.text.length > 1; Repeater { model: zq.text.length > 1 ? dt.zones.filter(z => z.toLowerCase().replace(/_/g, " ").includes(zq.text.toLowerCase())).slice(0, 12) : []; Btn { required property string modelData; text: modelData.replace(/_/g, " "); on: dt.zone === modelData; onClicked: { ts.command = ["timedatectl", "set-timezone", modelData]; ts.running = true; zq.text = "" } } } } } }
    Component { id: modules; Column { spacing: 10
        Hint { width: parent.width; text: "Everything here is a folder that was found, not something wired in. Put your own in ~/.config/mosslight/modules (also styles and worlds). MODULES.md explains how." }
        Row { spacing: 8; Btn { icon: "lens"; text: "Look again"; onClicked: Registry.rescan() } Btn { icon: "folder"; text: "My folder"; onClicked: { App.run(["mkdir", "-p", App.home + "/.config/mosslight/modules"]); App.openFiles(App.home + "/.config/mosslight") } } Btn { icon: "book"; text: "How to make one"; onClicked: App.openText(Quickshell.shellDir + "/../MODULES.md") } }
        Repeater { model: Registry.problems; Hint { required property var modelData; width: 700; color: Theme.danger; text: modelData.path + ": " + modelData.why } }
        Repeater { model: [["Styles", Registry.styles, "palette"], ["Worlds", Registry.worlds, "globe"], ["Programs", Registry.ofKind("app"), ""], ["Overlays", Registry.ofKind("overlay"), ""], ["Taskbar", Registry.ofKind("panel"), ""], ["Widgets", Registry.ofKind("widget"), ""], ["Always there", Registry.ofKind("hud").concat(Registry.ofKind("service")), ""]]
            Column { id: mk; required property var modelData; width: body.width; spacing: 6; Label { text: mk.modelData[0]; strong: true; topPadding: 6 }
                Flow { width: parent.width; spacing: 6; Repeater { model: mk.modelData[1]; Btn { required property var modelData; icon: modelData.icon || mk.modelData[2]; text: modelData.name + (modelData.mine ? "  (yours)" : ""); tip: modelData.hint || modelData.blurb || ""; onClicked: App.openFiles(modelData.dir) } } } } } } }
    Component { id: about; Column { id: ab; spacing: 12; property var facts: []
        Process { running: true; command: [App.bin + "mosslight-about"]; stdout: StdioCollector { onStreamFinished: ab.facts = text.split("\n").filter(x => x).map(x => x.split("\t")) } }
        Row { spacing: 22; Slot { size: 110; name: "orb"; glow: true } Column { anchors.verticalCenter: parent.verticalCenter; Title { text: "Mosslight"; px: 4 } Label { text: Theme.skin.name + ", in " + Theme.worldNow.name; faint: true } Label { visible: w.s.levels; text: (w.s.heroName || "Traveller") + ", level " + Journal.level + " " + Journal.rank } } }
        Rule { width: Math.min(parent.width, 560) }
        Repeater { model: ab.facts; Row { required property var modelData; Label { width: 180; text: modelData[0]; faint: true } Label { width: 440; wrapMode: Text.Wrap; text: modelData[1] || "" } } }
        Row { spacing: 8; Btn { icon: "copy"; text: "Copy"; onClicked: Quickshell.clipboardText = ab.facts.map(f => f.join(": ")).join("\n") } Btn { icon: "pulse"; text: "Task Manager"; onClicked: App.launch("tasks") } Btn { icon: "book"; text: "Chronicle"; onClicked: App.launch("chronicle") } Btn { icon: "potion"; text: "Update the system"; onClicked: App.terminal(["sh", "-c", "sudo pacman -Syu; echo; read -p 'Press Enter to close'"]) } } } }

    Component { id: term; Column { spacing: 10
        Rectangle { width: Math.min(parent.width, 520); height: 92; radius: Theme.r; color: w.s.termBgMode === "black" ? "#000000" : w.s.termBgMode === "match" ? Theme.bg : /^#[0-9a-f]{6}$/i.test(w.s.termBg) ? w.s.termBg : "#000000"; opacity: .35 + .65 * w.s.termOpacity / 100; border { width: 1; color: Theme.edge }
            Column { x: 14; y: 12; spacing: 4; Text { text: "<b><font color='" + Theme.accent + "'>◆ traveller</font></b> <font color='" + Theme.accent2 + "'>~/quests</font>"; font { family: Theme.mono; pixelSize: 14 } color: Theme.text } Text { text: "❯ ls --all the things"; color: /^#[0-9a-f]{6}$/i.test(w.s.termFg) ? w.s.termFg : Theme.text; font { family: Theme.mono; pixelSize: 14 } } Text { text: "map.txt   lantern/   letters/"; color: Theme.dim; font { family: Theme.mono; pixelSize: 14 } } } }
        Row { spacing: 6; Label { width: 224; text: "My background"; anchors.verticalCenter: parent.verticalCenter } Repeater { model: ["#101820", "#1a1026", "#0c1c14", "#24140c", "#1c1c1c", "#0a1a2e"]; Rectangle { required property string modelData; width: 30; height: 30; radius: Theme.r; color: modelData; border { width: w.s.termBg === modelData ? 3 : 1; color: w.s.termBg === modelData ? Theme.accent : Theme.edge } MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { w.s.termBg = modelData; w.s.termBgMode = "custom" } } } } Field { width: 100; text: w.s.termBg; hint: "#101820"; input.maximumLength: 7; onAccepted: if (/^#[0-9a-f]{6}$/i.test(text)) { w.s.termBg = text.toLowerCase(); w.s.termBgMode = "custom" } } }
        Row { spacing: 6; Label { width: 224; text: "Text colour"; anchors.verticalCenter: parent.verticalCenter } Btn { text: "Match"; on: w.s.termFg === ""; onClicked: w.s.termFg = "" } Repeater { model: ["#f2f2f2", "#e8d7ad", "#9fe8a0", "#ffc46a", "#a8d8ff"]; Rectangle { required property string modelData; width: 30; height: 30; radius: Theme.r; color: modelData; border { width: w.s.termFg === modelData ? 3 : 1; color: w.s.termFg === modelData ? Theme.accent : Theme.edge } MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: w.s.termFg = modelData } } } }
        Btn { text: "Open a terminal to look"; onClicked: App.terminal() } } }

    Component { id: kb; Column { id: kc; spacing: 8; property var all: []
        function nm(id) { var f = all.find(x => x[0] === id); return f ? f[1] : id }
        Process { running: true; command: [App.bin + "mosslight-apply", "--layouts"]; stdout: StdioCollector { onStreamFinished: kc.all = JSON.parse(text) } }
        Label { text: "Your layouts"; strong: true } Hint { text: "The first one is used at login. Click one to remove it." }
        Flow { width: parent.width; spacing: 6; Repeater { model: w.s.layouts; Btn { required property string modelData; text: kc.nm(modelData) + (w.s.layouts.length > 1 ? "   x" : ""); on: true; onClicked: if (w.s.layouts.length > 1) w.s.layouts = w.s.layouts.filter(x => x !== modelData) } } }
        Field { id: kf; width: 320; hint: w.s.layouts.length < 4 ? "Add a layout: type a language" : "Four layouts is the most allowed"; enabled: w.s.layouts.length < 4 }
        ListView { id: kl; visible: kf.text !== "" && w.s.layouts.length < 4; width: 420; height: 150; clip: true; model: kf.text ? kc.all.filter(x => (x[1] + " " + x[0]).toLowerCase().includes(kf.text.toLowerCase()) && !w.s.layouts.includes(x[0])) : []
            delegate: Rectangle { required property var modelData; width: kl.width; height: 28; color: ka.containsMouse ? Theme.raised : Theme.panel; Label { x: 10; anchors.verticalCenter: parent.verticalCenter; text: modelData[1] } MouseArea { id: ka; anchors.fill: parent; hoverEnabled: true; onClicked: { w.s.layouts = w.s.layouts.concat([modelData[0]]); kf.text = "" } } } }
        Field { width: 320; hint: "Try your typing here" } } }

    Component { id: cuts; Column { id: sc; spacing: 3; property string rec: ""; property string msg: "Click a shortcut, then press the new keys. Esc cancels."
        function begin(id) { rec = id; msg = "Press the new keys now..."; App.run([App.bin + "mosslight-apply", "--capture"]); limit.restart(); grab.forceActiveFocus() }
        function done(m) { if (!rec) return; rec = ""; limit.stop(); if (m) msg = m; Config.apply() }
        function set(id, key) { var o = Object.assign({}, w.s.shortcuts), note = ""
            Config.actions.forEach(a => { if (key && a[0] !== id && Config.keyFor(a[0]) === key) { o[a[0]] = ""; note = " It was taken from \"" + a[1] + "\"." } })
            if (key === Config.actions.find(a => a[0] === id)[2]) delete o[id]; else o[id] = key; w.s.shortcuts = o; return note }
        function name(e) { var k = e.key, c = e.nativeScanCode
            if (k >= Qt.Key_0 && k <= Qt.Key_9) return String.fromCharCode(k); if (k >= Qt.Key_A && k <= Qt.Key_Z) return String.fromCharCode(k + 32); if (k >= Qt.Key_F1 && k <= Qt.Key_F12) return "F" + (k - Qt.Key_F1 + 1)
            var t = {}; t[Qt.Key_Return] = "Return"; t[Qt.Key_Enter] = "KP_Enter"; t[Qt.Key_Escape] = "Escape"; t[Qt.Key_Tab] = t[Qt.Key_Backtab] = "Tab"; t[Qt.Key_Space] = "space"; t[Qt.Key_Backspace] = "BackSpace"; t[Qt.Key_Delete] = "Delete"; t[Qt.Key_Insert] = "Insert"; t[Qt.Key_Home] = "Home"; t[Qt.Key_End] = "End"; t[Qt.Key_PageUp] = "Prior"; t[Qt.Key_PageDown] = "Next"; t[Qt.Key_Left] = "Left"; t[Qt.Key_Right] = "Right"; t[Qt.Key_Up] = "Up"; t[Qt.Key_Down] = "Down"; t[Qt.Key_Print] = "Print"; t[Qt.Key_VolumeUp] = "XF86AudioRaiseVolume"; t[Qt.Key_VolumeDown] = "XF86AudioLowerVolume"; t[Qt.Key_VolumeMute] = "XF86AudioMute"
            if (t[k]) return t[k]
            return c >= 10 && c <= 19 ? String((c - 9) % 10) : "" } // Shift + 2 arrives as a symbol; the key position gives the digit
        Component.onDestruction: if (rec) Config.apply()
        Timer { id: limit; interval: 8000; onTriggered: sc.done("No key pressed, so nothing changed.") }
        Item { id: grab; property bool alone: false
            onActiveFocusChanged: if (!activeFocus) sc.done("Cancelled.")
            Keys.onReleased: e => { if (sc.rec && alone && (e.key === Qt.Key_Meta || e.key === Qt.Key_Super_L)) { var n = sc.set(sc.rec, "Super_L"); sc.done("Saved." + n) } }
            Keys.onShortcutOverride: e => e.accepted = true
            Keys.onPressed: e => { e.accepted = true; if (!sc.rec) return
                if ([Qt.Key_Meta, Qt.Key_Super_L, Qt.Key_Super_R, Qt.Key_Shift, Qt.Key_Control, Qt.Key_Alt, Qt.Key_AltGr].includes(e.key)) { alone = e.key === Qt.Key_Meta || e.key === Qt.Key_Super_L; return }
                alone = false; var m = e.modifiers
                if (e.key === Qt.Key_Escape && !(m & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) { sc.done("Cancelled."); return }
                var k = sc.name(e); if (!k) { sc.msg = "That key cannot be used. Try a letter, number, arrow or F-key."; return }
                if (!(m & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) && !/^(F\d+|Print|XF86.*)$/.test(k)) { sc.msg = "Add Super, Ctrl or Alt, or that key would stop typing normally."; return }
                var full = (m & Qt.MetaModifier ? "W-" : "") + (m & Qt.ControlModifier ? "C-" : "") + (m & Qt.AltModifier ? "A-" : "") + (m & Qt.ShiftModifier || e.key === Qt.Key_Backtab ? "S-" : "") + k
                var n = sc.set(sc.rec, full); sc.done("Saved." + n) } }
        Hint { text: sc.msg; color: sc.rec ? Theme.accent : Theme.dim; font.pixelSize: Theme.fs } Item { width: 1; height: 4 }
        Field { id: kq; width: 320; icon: "lens"; hint: "Find a shortcut" } Item { width: 1; height: 6 }
        Repeater { model: Config.actions.filter(a => (!kq.text || (a[1] + " " + Config.pretty(Config.keyFor(a[0]))).toLowerCase().includes(kq.text.toLowerCase())) && ( !/^(ws|send)\d/.test(a[0]) || +a[0].slice(-1) <= w.s.workspaces))
            Row { id: sr; required property var modelData; spacing: 8; readonly property string key: { w.s.shortcuts; return Config.keyFor(modelData[0]) }
                Label { width: 250; elide: Text.ElideRight; text: sr.modelData[1]; anchors.verticalCenter: parent.verticalCenter }
                Btn { width: 220; height: 32; on: sc.rec === sr.modelData[0]; text: on ? "Press keys..." : Config.pretty(sr.key); onClicked: sc.begin(sr.modelData[0]) }
                Btn { height: 32; text: "Clear"; enabled: sr.key !== ""; onClicked: sc.set(sr.modelData[0], "") }
                Btn { height: 32; text: "Default"; visible: sr.key !== sr.modelData[2]; onClicked: { var n = sc.set(sr.modelData[0], sr.modelData[2]); sc.msg = "Restored." + n } } } } } }

    Component { id: disp; Column { id: dc; spacing: 10; property var outs: []; property var prev: null; property int secs: 0; property string err: ""
        function apply(o, ch) { if (secs) return; var cur = o.modes.find(m => m.current); prev = { name: o.name, cfg: Object.assign({ transform: o.transform, scale: o.scale }, cur ? { mode: ms(cur) } : {}), saved: w.s.displays }
            run(o.name, ch); var d = Object.assign({}, w.s.displays); d[o.name] = Object.assign({}, d[o.name] || {}, ch); pending = d; secs = 15 }
        property var pending: null
        // makers often leave these empty, and then the system says "(null)"
        function real(s) { return s && !/null|unknown/i.test(s) ? String(s).trim() : "" }
        function title(o, i) { var who = [real(o.make), real(o.model)].filter(x => x).join(" "); return who || (/^virtual/i.test(o.name) ? "Virtual screen" : /^eDP|^LVDS/i.test(o.name) ? "Built-in screen" : "Screen " + (i + 1)) }
        function ms(m) { return m.width + "x" + m.height + (m.refresh ? "@" + m.refresh.toFixed(6) + "Hz" : "") }
        function run(n, c) { rr.command = ["wlr-randr", "--output", n].concat(c.mode ? ["--mode", c.mode] : [], c.scale ? ["--scale", String(c.scale)] : [], c.transform ? ["--transform", c.transform] : []); rr.running = true }
        function revert() { if (prev) run(prev.name, prev.cfg); secs = 0; pending = null; prev = null }
        Component.onDestruction: if (secs && prev) App.run(["wlr-randr", "--output", prev.name].concat(prev.cfg.mode ? ["--mode", prev.cfg.mode] : [], ["--scale", String(prev.cfg.scale), "--transform", prev.cfg.transform]))
        Process { id: rl; running: true; command: ["wlr-randr", "--json"]; stdout: StdioCollector { onStreamFinished: { try { dc.outs = JSON.parse(text); dc.outs.forEach(o => { if (!dc.real(o.make) && !dc.real(o.model)) App.note("Display", "info", "The screen " + o.name + " gave no name: " + o.description) }) } catch (e) { dc.err = "Could not read the displays" } } } }
        Process { id: rr; onExited: c => { if (c) { dc.err = "The screen refused that setting"; dc.secs = 0; dc.pending = null } else dc.err = ""; rl.running = true } }
        Timer { running: dc.secs > 0; interval: 1000; repeat: true; onTriggered: if (--dc.secs === 0) dc.revert() }
        Row { visible: dc.secs > 0; spacing: 10; Label { text: "Keep this? Going back in " + dc.secs + " s"; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter } Btn { text: "Keep"; on: true; onClicked: { w.s.displays = dc.pending; dc.secs = 0; dc.prev = null } } Btn { text: "Go back"; onClicked: dc.revert() } }
        Hint { visible: dc.err !== ""; text: dc.err; color: Theme.danger }
        Repeater { model: dc.outs
            Column { id: oc; required property var modelData; spacing: 8; width: dc.width; enabled: dc.secs === 0; opacity: enabled ? 1 : 0.5
                required property int index; Label { text: dc.title(oc.modelData, oc.index); strong: true; add: 1; width: parent.width; elide: Text.ElideRight } Hint { text: "Connected as " + oc.modelData.name }
                Label { text: "Resolution" } Hint { visible: !oc.modelData.modes.length; text: "This screen does not offer a list of resolutions." }
                Flow { width: parent.width; spacing: 6; Repeater { model: oc.modelData.modes.slice(0, 24); Btn { required property var modelData; height: 32; on: modelData.current; text: modelData.width + " x " + modelData.height + (modelData.refresh ? "  " + Math.round(modelData.refresh) + " Hz" : ""); onClicked: if (!on) dc.apply(oc.modelData, { mode: dc.ms(modelData) }) } } }
                Label { text: "Scale" } Flow { width: parent.width; spacing: 6; Repeater { model: [1, 1.25, 1.5, 1.75, 2]; Btn { required property real modelData; height: 32; on: Math.abs(oc.modelData.scale - modelData) < 0.01; text: modelData * 100 + "%"; onClicked: if (!on) dc.apply(oc.modelData, { scale: modelData }) } } }
                Label { text: "Rotation" } Flow { width: parent.width; spacing: 6; Repeater { model: [["normal", "Upright"], ["90", "90"], ["180", "180"], ["270", "270"]]; Btn { required property var modelData; height: 32; on: oc.modelData.transform === modelData[0]; text: modelData[1]; onClicked: if (!on) dc.apply(oc.modelData, { transform: modelData[0] }) } } } } }
        Hint { width: parent.width; text: "In VirtualBox the screen also follows the size of the VM window until you pick a resolution here. Resetting forgets your choice at the next login." } } }

    Component { id: snd; Column { spacing: 8
        PwObjectTracker { objects: Pipewire.nodes.values.filter(n => n.audio && !n.isStream) }
        Hint { visible: !Pipewire.ready; text: "The sound service is not running." }
        Repeater { model: [[true, "Speakers"], [false, "Microphone"]]
            Column { id: dv; required property var modelData; readonly property var cur: modelData[0] ? Pipewire.defaultAudioSink : Pipewire.defaultAudioSource; spacing: 6
                Label { text: dv.modelData[1]; strong: true }
                Hint { visible: !dr.count; text: "None found" }
                Flow { width: body.width; spacing: 6; Repeater { id: dr; model: Pipewire.nodes.values.filter(n => n.audio && !n.isStream && n.isSink === dv.modelData[0]); Btn { required property var modelData; on: dv.cur === modelData; text: modelData.description || modelData.name; onClicked: dv.modelData[0] ? Pipewire.preferredDefaultAudioSink = modelData : Pipewire.preferredDefaultAudioSource = modelData } } }
                Row { visible: !!dv.cur && !!dv.cur.audio; spacing: 12; Slide { width: 260; to: dv.modelData[0] && w.s.volumeBoost ? 1.5 : 1; value: dv.cur && dv.cur.audio ? dv.cur.audio.volume : 0; onMoved: v => dv.cur.audio.volume = v }
                    Label { width: 44; anchors.verticalCenter: parent.verticalCenter; text: dv.cur && dv.cur.audio ? Math.round(dv.cur.audio.volume * 100) + "%" : "" } Btn { text: "Mute"; on: !!dv.cur && !!dv.cur.audio && dv.cur.audio.muted; onClicked: dv.cur.audio.muted = !dv.cur.audio.muted } } } } } }

    Component { id: net; Column { id: nc; spacing: 8; property var conns: []; property var aps: []; property string wifi: ""; property bool hw: false; property var join: null; property string msg: ""
        function split(l) { return l.replace(/\\:/g, "\u0001").split(":").map(x => x.replace(/\u0001/g, ":").replace(/\\\\/g, "\\")) }
        function rows(t) { return t.split("\n").filter(x => x).map(split) }
        function act(a, m) { if (na.running) return; msg = m; na.command = ["nmcli"].concat(a); na.running = true }
        function refresh() { n1.running = true; n2.running = true }
        Component.onCompleted: refresh()
        Timer { interval: 10000; running: true; repeat: true; onTriggered: nc.refresh() }
        Process { id: n1; command: ["nmcli", "-t", "-f", "UUID,NAME,TYPE,ACTIVE,AUTOCONNECT", "connection", "show"]; stdout: StdioCollector { onStreamFinished: nc.conns = nc.rows(text).filter(c => c[2] !== "loopback") } }
        Process { id: n2; command: ["nmcli", "-t", "-f", "WIFI-HW,WIFI", "radio"]; stdout: StdioCollector { onStreamFinished: { var r = nc.rows(text)[0] || []; nc.hw = r[0] === "enabled"; nc.wifi = r[1] || ""; if (nc.hw && nc.wifi === "enabled") n3.running = true; else nc.aps = [] } } }
        Process { id: n3; command: ["nmcli", "-t", "-f", "SSID,SIGNAL,SECURITY,IN-USE", "device", "wifi", "list"]; stdout: StdioCollector { onStreamFinished: { var seen = {}; nc.aps = nc.rows(text).filter(a => a[0] && !seen[a[0]] && (seen[a[0]] = 1)) } } }
        Process { id: na; stderr: StdioCollector { id: ne } onExited: c => { nc.msg = c ? (ne.text.trim().split("\n").pop() || "That did not work") : "Done"; nc.refresh() } }
        Process { id: nj; stdinEnabled: true; stdout: StdioCollector { onStreamFinished: { nc.msg = text.trim(); nc.refresh() } } }
        Hint { visible: nc.msg !== ""; text: nc.msg; color: Theme.accent; width: parent.width }
        Label { text: "Connections"; strong: true }
        Repeater { model: nc.conns; Row { id: cr; required property var modelData; spacing: 8; readonly property bool up: modelData[3] === "yes"
            Icon { name: cr.up ? "net" : "nonet"; size: 22; anchors.verticalCenter: parent.verticalCenter } Label { width: 210; elide: Text.ElideRight; text: cr.modelData[1]; anchors.verticalCenter: parent.verticalCenter }
            Btn { text: cr.up ? "Disconnect" : "Connect"; onClicked: nc.act(["connection", cr.up ? "down" : "up", "uuid", cr.modelData[0]], cr.up ? "Disconnecting..." : "Connecting...") }
            Btn { text: "Automatic"; on: cr.modelData[4] === "yes"; onClicked: nc.act(["connection", "modify", "uuid", cr.modelData[0], "connection.autoconnect", on ? "no" : "yes"], "Saving...") }
            Btn { text: "Address and DNS"; onClicked: App.terminal(["nmtui-edit", cr.modelData[1]]) } } }
        Label { text: "Wi-Fi"; strong: true } Hint { visible: !nc.hw; text: "This computer has no Wi-Fi adapter. A virtual machine normally uses its host's connection." }
        Check { visible: nc.hw; text: "Wi-Fi"; on: nc.wifi === "enabled"; onToggled: v => nc.act(["radio", "wifi", v ? "on" : "off"], "Switching...") }
        Repeater { model: nc.aps; Row { id: ap; required property var modelData; spacing: 8; readonly property bool sec: !!modelData[2] && modelData[2] !== "--"
            Label { width: 240; elide: Text.ElideRight; text: ap.modelData[0] + "   " + ap.modelData[1] + "%"; anchors.verticalCenter: parent.verticalCenter }
            Btn { text: ap.modelData[3] === "*" ? "Connected" : ap.sec ? "Join..." : "Join (open)"; on: ap.modelData[3] === "*"; enabled: !nj.running; onClicked: { var known = nc.conns.find(c => c[1] === ap.modelData[0]); if (on) return; if (known) nc.act(["connection", "up", "uuid", known[0]], "Connecting..."); else { nc.join = ap.modelData; if (!ap.sec) go.clicked() } } } } }
        Row { visible: !!nc.join; spacing: 8; Field { id: pw; width: 260; hint: "Password for " + (nc.join ? nc.join[0] : ""); input.echoMode: TextInput.Password; onAccepted: go.clicked() }
            Btn { id: go; text: "Connect"; onClicked: { nc.msg = "Connecting..."; nj.command = [App.bin + "mosslight-wifi", nc.join[0], nc.join[2] === "--" ? "" : nc.join[2]]; nj.running = true; nj.write(pw.text + "\n"); pw.text = ""; nc.join = null } } } } }

    Component { id: start; Column { id: st; spacing: 8
        function add(n, c) { w.s.startup = w.s.startup.concat([{ name: n, cmd: c, on: true }]) }
        Hint { text: "These start each time you log in. Click a switch to pause one."; font.pixelSize: Theme.fs } Label { visible: !w.s.startup.length; text: "Nothing yet"; color: Theme.dim }
        Repeater { model: w.s.startup; Row { id: se; required property var modelData; required property int index; spacing: 10
            Check { width: 420; text: se.modelData.name; hint: se.modelData.cmd; on: !!se.modelData.on; onToggled: v => { var a = JSON.parse(JSON.stringify(w.s.startup)); a[se.index].on = v; w.s.startup = a } }
            Btn { text: "Remove"; anchors.verticalCenter: parent.verticalCenter; onClicked: w.s.startup = w.s.startup.filter((x, i) => i !== se.index) } } }
        Row { spacing: 8; Field { id: sf; width: 330; hint: "Type a command, or pick an app below"; onAccepted: sa.clicked() } Btn { id: sa; text: "Add"; enabled: sf.text.trim() !== ""; onClicked: { var c = sf.text.trim(); if (c) st.add(c.split(/\s+/)[0].split("/").pop(), c); sf.text = "" } } }
        Flow { width: parent.width; spacing: 6
            Repeater { model: Registry.ofKind("app").filter(m => !m.hidden).slice(0, 6); Btn { required property var modelData; icon: modelData.icon; text: modelData.name; onClicked: st.add(modelData.name, "'" + App.bin + "mosslight-ipc' launch " + modelData.id) } }
            Repeater { model: DesktopEntries.applications.values.filter(e => !e.noDisplay && !/quickshell|foot|Xwayland/i.test(e.id)); Btn { required property var modelData; text: modelData.name; onClicked: st.add(modelData.name, modelData.command.map(a => "'" + a.replace(/'/g, "'\\''") + "'").join(" ")) } } } } }
}
