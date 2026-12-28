import Quickshell
import Quickshell.Io
import QtQuick
import qs.core
import qs.kit

FocusScope {
    id: l
    implicitWidth: 700; implicitHeight: 690
    readonly property string q: box.text.trim().toLowerCase()
    property int sel: 0
    property string tab: "fav"
    onQChanged: { sel = 0; if (q.length > 2 && Config.s.menuFiles) look.restart(); else found = [] }
    onTabChanged: sel = 0
    readonly property var tabs: [["fav", "Favourites", "heart", null], ["all", "Everything", "app", null], ["tool", "Tools", "hammer", /Utility|TextEditor|Accessories/], ["net", "Internet", "net", /Network|Email|WebBrowser/], ["play", "Games", "sword", /Game/], ["art", "Media", "note", /Audio|Video|Graphics/], ["work", "Office", "book", /Office|Education|Science/], ["dev", "Making", "runes", /Development/], ["sys", "System", "gear", /System|Settings/]]
    readonly property var own: Registry.modules.filter(m => (m.kind === "app" || m.kind === "overlay") && !m.hidden).map(m => Object.assign(App.program(m.id), { group: m.group || "tool" }))
    readonly property var apps: DesktopEntries.applications.values.filter(e => !e.noDisplay && !/quickshell|^(org\.codeberg\.dnkl\.)?foot|Xwayland/i.test(e.id)).map(e => ({ id: "app:" + e.id, name: e.name, hint: e.comment || e.genericName, img: e.icon, entry: e, words: (e.keywords || []).join(" "), cats: (e.categories || []).join(" ") }))
    readonly property var all: own.concat(apps).sort((a, b) => a.name.localeCompare(b.name))
    readonly property var shown: tab === "all" ? all : tab === "fav" ? favs() : all.filter(p => p.group === tab || (p.cats && tabs.find(t => t[0] === tab)[3].test(p.cats)))
    function favs() { var pins = Config.s.menuPins.map(id => all.find(p => p.id === id)).filter(p => p), n = p => Journal.d.uses[p.entry ? p.name : p.id] || 0; return pins.concat(all.filter(p => n(p) > 0 && !pins.includes(p)).sort((a, b) => n(b) - n(a)).slice(0, 8)) }

    // ---- searching: programs, settings, files, and sums
    readonly property var sum: { var t = box.text.replace(/^=/, ""); if (!/\d\s*[-+*\/%^]/.test(t) || !/^[\d\s.+\-*\/%()^]+$/.test(t)) return null; try { var v = Function("return (" + t.replace(/\^/g, "**") + ")")(); return isFinite(v) ? +v.toFixed(10) : null } catch (e) { return null } }
    property var found: []
    Timer { id: look; interval: 220; onTriggered: { ff.running = false; ff.command = ["timeout", "3", "find", App.home, "-maxdepth", "6", "-name", ".*", "-prune", "-o", "-iname", "*" + l.q.replace(/[\[\]*?\\]/g, "?") + "*", "-printf", "%y %p\n"]; ff.running = true } }
    Process { id: ff; stdout: StdioCollector { onStreamFinished: l.found = text.split("\n").filter(x => x).slice(0, 12) } }
    readonly property var hits: { if (!q) return []; var out = []
        if (sum !== null) out.push({ name: "= " + sum, hint: "Enter copies it", icon: "coin", go: () => { Quickshell.clipboardText = String(sum); App.overlay = "" } })
        var s = p => { var n = p.name.toLowerCase(); return n.startsWith(q) ? 0 : n.includes(" " + q) ? 1 : n.includes(q) ? 2 : 3 }
        all.filter(p => (p.name + " " + p.hint + " " + (p.words || "")).toLowerCase().includes(q)).sort((a, b) => s(a) - s(b)).slice(0, 12).forEach(p => out.push(Object.assign({ go: () => App.start(p), kind: "Program", prog: p }, p)))
        Pages.search(q).slice(0, 6).forEach(r => out.push({ name: r.title, hint: r.hint, icon: r.icon, kind: "Setting", go: () => App.settings(r.page) }))
        found.forEach(f => { var p = f.slice(2), d = f[0] === "d"; out.push({ name: p.split("/").pop(), hint: p.replace(App.home, "~").replace(/\/[^/]*$/, ""), icon: Files.icon(p, d), kind: d ? "Folder" : "File", go: () => { App.overlay = ""; d ? App.openFiles(p) : App.openPath(p) } }) })
        if (/^>/.test(box.text)) out = [{ name: "Run: " + box.text.slice(1).trim(), hint: "In a terminal", icon: "tablet", go: () => { App.overlay = ""; App.terminal(["sh", "-c", box.text.slice(1) + "; echo; read -p 'Press Enter to close'"]) } }]
        return out }
    readonly property int per: 5
    function go() { if (q) { if (hits[sel]) hits[sel].go() } else if (shown[sel]) App.start(shown[sel]) }
    function move(n) { sel = Math.max(0, Math.min((q ? hits : shown).length - 1, sel + n)); lv.positionViewAtIndex(sel, ListView.Contain); gv.positionViewAtIndex(sel, GridView.Contain) }
    function turn(d) { var i = tabs.findIndex(t => t[0] === tab); tab = tabs[(i + d + tabs.length) % tabs.length][0] }

    Frame { anchors.fill: parent
        Item { visible: Theme.scene !== "pixel"; anchors { fill: parent; margins: 14 } clip: true; Image { source: "file://" + Quickshell.shellDir + "/scene/sprites/runes.png"; width: 230; height: 230; x: parent.width - 176; y: -118; opacity: .4; sourceSize: Qt.size(230, 230) } }
        Icon { name: Registry.hasIcon(Theme.icons, Config.s.startIcon) ? Config.s.startIcon : "start"; size: 50; x: parent.width - 86; y: 22 }
        Title { x: 28; y: 22; text: Config.s.heroName ? "Hail, " + Config.s.heroName : "Where to?"; px: 3 }
        Label { x: 28; y: 54; faint: true; add: -1; text: Theme.worldNow.name + (App.weather === "clear" ? "" : ", " + ({ rain: "raining", snow: "snowing", mist: "misty" })[App.weather]) }
        Field { id: box; x: 26; y: 88; width: parent.width - 52; height: 42; icon: "lens"; hint: "Search programs, settings and files, or type a sum"; focus: true; input.focus: true; onAccepted: l.go()
            input.Keys.onDownPressed: l.move(l.q ? 1 : l.per)
            input.Keys.onUpPressed: l.move(l.q ? -1 : -l.per)
            input.Keys.onRightPressed: e => { if (l.q) e.accepted = false; else l.move(1) }
            input.Keys.onLeftPressed: e => { if (l.q) e.accepted = false; else l.move(-1) }
            input.Keys.onTabPressed: l.turn(1)
            input.Keys.onBacktabPressed: l.turn(-1) }
        // chapters
        Column { visible: !l.q; x: 24; y: 148; width: 146; spacing: 4
            Repeater { model: l.tabs.filter(t => !t[3] || l.all.some(p => p.group === t[0] || (p.cats && t[3].test(p.cats))))
                Btn { required property var modelData; flat: true; width: 146; height: 38; on: l.tab === modelData[0]; onClicked: l.tab = modelData[0]
                    Icon { x: 8; size: 24; name: parent.modelData[2]; anchors.verticalCenter: parent.verticalCenter } Label { x: 40; text: parent.modelData[1]; anchors.verticalCenter: parent.verticalCenter } } } }
        GridView { id: gv; visible: !l.q; x: 186; y: 146; width: parent.width - 218; height: parent.height - 236; clip: true; cellWidth: Math.floor(width / l.per); cellHeight: 110; boundsBehavior: Flickable.StopAtBounds; model: l.shown
            delegate: Item { id: tl; required property var modelData; required property int index; width: gv.cellWidth; height: gv.cellHeight; readonly property bool on: index === l.sel
                Rectangle { anchors { fill: parent; margins: 2 } radius: Theme.r; color: Qt.alpha(Theme.spell, tl.on ? .16 : 0); Behavior on color { ColorAnimation { duration: Theme.ms * .6 } } }
                Slot { size: 52; anchors.horizontalCenter: parent.horizontalCenter; y: 8; name: tl.modelData.icon || "app"; img: tl.modelData.img || ""; glow: tl.on; pressed: ga.pressed }
                Label { y: 63; width: parent.width - 6; x: 3; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; maximumLineCount: 2; wrapMode: Text.Wrap; lineHeight: .82; text: tl.modelData.name; add: -2; strong: true }
                MouseArea { id: ga; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton; onEntered: l.sel = tl.index
                    onClicked: m => { if (m.button === Qt.LeftButton) App.start(tl.modelData); else { var q = mapToItem(null, m.x, m.y); App.programMenu(tl.modelData, q.x, q.y + (Config.s.panelTop ? Theme.bar.height + Theme.bar.margin : 0)) } } } } }
        Label { visible: !l.q && !l.shown.length; anchors.centerIn: gv; text: "Nothing here yet"; faint: true }
        ListView { id: lv; visible: !!l.q; x: 26; y: 146; width: parent.width - 66; height: parent.height - 236; clip: true; model: l.hits; boundsBehavior: Flickable.StopAtBounds
            delegate: Item { id: hr; required property var modelData; required property int index; width: lv.width; height: 50
                Rectangle { anchors { fill: parent; margins: 1 } radius: Theme.r * .7; color: Qt.alpha(Theme.spell, hr.index === l.sel ? .2 : 0); Rectangle { width: 3; height: parent.height; color: Theme.spell; visible: hr.index === l.sel } }
                Icon { x: 14; anchors.verticalCenter: parent.verticalCenter; name: hr.modelData.icon || "app"; img: hr.modelData.img || ""; size: 32 }
                Column { x: 58; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 150; Label { text: hr.modelData.name; width: parent.width; elide: Text.ElideRight; strong: true } Label { text: hr.modelData.hint || ""; visible: text !== ""; width: parent.width; elide: Text.ElideMiddle; faint: true; add: -2 } }
                Label { anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } text: hr.modelData.kind || ""; faint: true; add: -3 }
                MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton; onPositionChanged: l.sel = hr.index; onClicked: m => { if (m.button === Qt.RightButton && hr.modelData.prog) { var q = mapToItem(null, m.x, m.y); App.programMenu(hr.modelData.prog, q.x, q.y) } else hr.modelData.go() } } } }
        Scroll { target: l.q ? lv : gv }
        Label { anchors.centerIn: lv; visible: !!l.q && !l.hits.length; text: "Nothing by that name"; faint: true }
        // the hero, and the way out
        Rectangle { x: 26; width: parent.width - 52; height: 1; y: parent.height - 80; color: Qt.alpha(Theme.edge, .35) }
        Icon { x: 28; y: parent.height - 57; size: 36; name: "hat" }
        Label { x: 74; y: parent.height - 60; text: Config.s.levels ? "Level " + Journal.level + "  ·  " + Journal.rank : Config.s.heroName || "Traveller"; strong: true }
        Item { visible: Config.s.levels; x: 74; y: parent.height - 34; width: 190; height: 12; Surface { role: "field"; anchors.fill: parent } Rectangle { x: 3; y: 3; height: 6; width: (parent.width - 6) * Journal.progress; color: Theme.spell } HoverHandler { id: xh } HoverTip { over: xh.hovered; title: "Level " + Journal.level; text: Math.round(Journal.progress * 100) + "% of the way to the next" } }
        Row { anchors { right: parent.right; rightMargin: 24; bottom: parent.bottom; bottomMargin: 20 } spacing: 6
            Btn { icon: "satchel"; iconSize: 24; width: 42; height: 38; tip: "Files"; onClicked: App.launch("files") } Btn { icon: "gear"; iconSize: 24; width: 42; height: 38; tip: "Settings"; onClicked: App.settings() } Btn { icon: "lock"; iconSize: 24; width: 42; height: 38; tip: "Lock"; onClicked: { App.overlay = ""; App.lock() } } Btn { icon: "power"; iconSize: 24; width: 42; height: 38; tip: "Power"; onClicked: App.overlay = "power" } } }
}
