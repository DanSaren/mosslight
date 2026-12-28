import Quickshell
import Quickshell.Io
import Qt.labs.folderlistmodel
import QtQuick
import qs.core
import qs.kit

FloatingWindow {
    id: w
    property var ctx
    // opened to show one thing: { show: its path }
    property string show: ctx.arg && ctx.arg.show ? ctx.arg.show : ""
    property string path: ctx.arg && ctx.arg.show ? ctx.arg.show.replace(/\/[^\/]*$/, "") || "/" : ctx.arg || App.home
    property var hist: []; property var ahead: []
    property var sel: ({})
    property int last: -1
    property string dialog: ""
    property string note: ""
    readonly property string sort: Config.s.fileSort; readonly property bool rev: Config.s.fileSortBack
    property string dropOn: ""
    readonly property string trash: App.home + "/.local/share/Trash/files"
    readonly property bool inTrash: path === trash || path.startsWith(trash + "/")
    readonly property var picked: Object.keys(sel)
    title: (path === App.home ? "Home" : path.split("/").pop() || "/") + " - Files"
    implicitWidth: 980; implicitHeight: 640; minimumSize: Qt.size(620, 380); color: Theme.bg
    onVisibleChanged: if (!visible) App.closed(ctx)

    // ---- going places
    function go(p, how) { p = p.replace(/(.)\/+$/, "$1"); if (p === path) return; if (how === "back") ahead = ahead.concat([path]); else { hist = hist.concat([path]); if (how !== "ahead") ahead = [] } path = p; sel = ({}); last = -1; search.text = ""; note = ""; gv.positionViewAtBeginning() }
    function back() { if (hist.length) { var h = hist.slice(), p = h.pop(); hist = h; go(p, "back") } }
    function forth() { if (ahead.length) { var h = ahead.slice(), p = h.pop(); ahead = h; go(p, "ahead") } }
    function up() { if (path !== "/") go(path.replace(/\/[^/]*$/, "") || "/") }
    function open(p, dir) { dir ? go(p) : App.openPath(p) }
    function by(k) { if (sort === k) Config.s.fileSortBack = !rev; else { Config.s.fileSort = k; Config.s.fileSortBack = false } }
    function refresh() { var p = path; path = "/"; path = p; space.running = true }

    // ---- doing things
    function op(args) { if (fs.running) { note = "Still working on the last request"; return } note = "Working..."; fs.command = [App.bin + "mosslight-fs"].concat(args); fs.running = true; sel = ({}) }
    function hold(cut) { if (picked.length) { Files.hold(picked, cut); note = picked.length + (cut ? " ready to move" : " copied") } }
    function paste() { Files.paste(path, op, () => note = "There are no files to paste") }
    function about(p) { App.properties(p) }
    Process { id: fs; stdout: StdioCollector { onStreamFinished: { try { var r = JSON.parse(text); w.note = r.ok ? r.say || "Done" : r.error } catch (e) { w.note = "That did not work" } space.running = true; Files.look() } } }
    // the one it was opened for, as soon as the list is there
    Timer { interval: 120; repeat: true; running: w.show !== "" && w.visible; property int tries: 0; onTriggered: { var i = fm.indexOf(App.fileUrl(w.show)); if (i >= 0) { w.click(i, fm.get(i, "filePath"), 0); gv.positionViewAtIndex(i, GridView.Center) } if (i >= 0 || ++tries > 25) w.show = "" } }
    property var disk: ({ size: 0, free: 0 })
    Process { id: space; running: true; command: ["df", "-B1", "--output=size,avail", w.path]; stdout: StdioCollector { onStreamFinished: { var n = (text.split("\n")[1] || "").trim().split(/\s+/); if (n.length > 1) w.disk = { size: +n[0], free: +n[1] } } } }
    function click(i, p, m) {
        var s = Object.assign({}, sel)
        if (m & Qt.ShiftModifier && last >= 0) { for (var k = Math.min(i, last); k <= Math.max(i, last); k++) s[fm.get(k, "filePath")] = true }
        else if (m & Qt.ControlModifier) { if (s[p]) delete s[p]; else s[p] = true; last = i } else { s = {}; s[p] = true; last = i }
        sel = s; keys.forceActiveFocus()
    }
    function ask(d) { if (d === "trash" && !Config.s.confirmTrash) { op(["trash"].concat(picked)); return } dialog = d; name.text = d === "rename" ? picked[0].split("/").pop() : ""; if (d === "trash" || d === "empty") dlg.forceActiveFocus(); else { name.input.forceActiveFocus(); var dot = name.text.lastIndexOf("."); name.input.select(0, dot > 0 ? dot : name.text.length) } }
    function confirm() { var d = dialog, n = name.text.trim(); if (!dlg.yes && !n) return; dialog = ""; keys.forceActiveFocus(); if (d === "mkdir" || d === "touch") op([d, path, n]); else if (d === "rename") op(["rename", picked[0], n]); else if (d === "trash") op(["trash"].concat(picked)); else if (d === "empty") op(["empty"]) }
    function receiveDrop(g, into) { var src = g.hasUrls ? g.urls.map(App.pathOf).filter(p => p !== into && p.replace(/\/[^/]*$/, "") !== into) : []; if (!src.length) return; if (into === trash) op(["trash"].concat(src)); else op([g.modifiers & Qt.ControlModifier ? "copy" : "move", into].concat(src)); g.accept(Qt.CopyAction); App.blip("close") }

    FolderListModel { id: fm; folder: App.fileUrl(w.path); showDirsFirst: true; showHidden: Config.s.showHidden; caseSensitive: false; nameFilters: search.text ? ["*" + search.text.replace(/[\[\]*?]/g, "?") + "*"] : ["*"]; sortField: ({ size: FolderListModel.Size, time: FolderListModel.Time, type: FolderListModel.Type })[w.sort] || FolderListModel.Name; sortReversed: w.rev }

    // ---- menus
    function itemMenu(p, dir) { var many = picked.length > 1, n = p.split("/").pop(), pinned = Config.s.places.includes(p)
        if (inTrash) return trashMenu()
        return [ { t: many ? "Open " + picked.length + " items" : "Open", icon: "door", key: "Enter", f: () => many ? picked.slice(0, 12).forEach(q => { var i = fm.indexOf(App.fileUrl(q)); if (i >= 0 && !fm.get(i, "fileIsDir")) App.openPath(q) }) : w.open(p, dir) },
            dir && !many ? { t: "Open in a new window", icon: "satchel", f: () => App.openFiles(p) } : null, dir && !many ? { t: "Open a terminal here", icon: "tablet", f: () => App.terminal(["-D", p]) } : null, dir && !many ? { t: pinned ? "Remove from Places" : "Add to Places", icon: "heart", f: () => Config.flip("places", p) } : null,
            !dir && !many ? { t: "Open with the usual program", icon: "app", f: () => App.run(["xdg-open", p]) } : null, !dir && !many ? { t: "Edit in Scribe", icon: "quill", f: () => App.openText(p) } : null, !many && Files.icon(n, dir) === "image" ? { t: "Use as wallpaper", icon: "image", f: () => Config.s.wallpaper = p } : null, { line: true },
            { t: "Cut", icon: "scissors", key: "Ctrl + X", f: () => w.hold(true) }, { t: "Copy", icon: "copy", key: "Ctrl + C", f: () => w.hold(false) }, { t: "Duplicate", icon: "plus", key: "Ctrl + D", f: () => w.op(["copy", w.path].concat(w.picked)) }, { t: "Rename", icon: "rename", key: "F2", off: many, f: () => w.ask("rename") }, { t: "Copy as path", icon: "link", f: () => { App.copyText(w.picked.join("\n")); w.note = "Path copied" } }, { line: true },
            { t: "Compress", icon: "archive", f: () => w.op(["pack", w.path].concat(w.picked)) }, !many && /\.(zip|tar|tgz|tar\.\w+)$/i.test(n) ? { t: "Extract here", icon: "archive", f: () => w.op(["unpack", w.path, p]) } : null, { line: true },
            { t: "Move to Trash", icon: "trash", danger: true, key: "Delete", f: () => w.ask("trash") }, { line: true }, { t: "Properties", icon: "info", key: "Alt + Enter", off: many, f: () => w.about(p) } ].filter(i => i) }
    function trashMenu() { return [{ t: "Put back", icon: "undo", off: !picked.length || path !== trash, f: () => op(["restore"].concat(picked)) }, { t: "Empty Trash", icon: "trash", danger: true, off: !fm.count, f: () => ask("empty") }] }
    // for the folder itself: a right click where no file is
    function spaceMenu() { if (inTrash) return trashMenu()
        var z = Config.s.zoomFiles, g = Config.s.fileGrid, n = Files.clip.paths.length, pinned = Config.s.places.includes(path)
        var look = (t, grid, size) => ({ t: t, on: grid === g && (!grid || Math.abs(z - size) < .16), f: () => { Config.s.fileGrid = grid; if (grid) Config.s.zoomFiles = size } })
        return [ { t: "View", icon: g ? "grid" : "list", row: [look("List", false), look("S", true, .7), look("M", true, 1), look("L", true, 1.6)] },
            { t: "Sort by", icon: "sort", row: [["name", "Name"], ["time", "Date"], ["size", "Size"], ["type", "Kind"]].map(q => ({ t: q[1] + (sort === q[0] ? rev ? " ▾" : " ▴" : ""), on: sort === q[0], f: () => w.by(q[0]) })) },
            { t: "Hidden files", icon: "eye", key: "Ctrl + H", on: Config.s.showHidden, f: () => Config.s.showHidden = !Config.s.showHidden }, { t: "Refresh", icon: "refresh", key: "F5", f: () => w.refresh() }, App.line,
            { t: n > 1 ? "Paste " + n + " items" : "Paste", icon: "paste", key: "Ctrl + V", f: () => w.paste() }, { t: "Undo", icon: "undo", key: "Ctrl + Z", off: !Files.canUndo, f: () => w.op(["undo"]) }, { t: "Select all", icon: "tick", key: "Ctrl + A", off: !fm.count, f: () => w.all() }, App.line,
            { t: "New folder", icon: "folder", key: "Ctrl + Shift + N", f: () => w.ask("mkdir") }, { t: "New file", icon: "file", f: () => w.ask("touch") }, App.line,
            { t: "Open a terminal here", icon: "tablet", f: () => App.terminal(["-D", w.path]) }, { t: "Open in a new window", icon: "satchel", key: "Ctrl + N", f: () => App.openFiles(w.path) }, { t: pinned ? "Remove from Places" : "Add to Places", icon: "heart", off: path === App.home, f: () => Config.flip("places", w.path) }, { t: "Copy as path", icon: "link", f: () => { App.copyText(w.path); w.note = "Path copied" } }, App.line,
            { t: "Properties", icon: "info", f: () => w.about(w.path) } ] }
    function all() { var s = {}; for (var i = 0; i < fm.count; i++) s[fm.get(i, "filePath")] = true; sel = s }

    // ---- places
    Rectangle { id: side; width: 188; height: parent.height; color: Theme.panel; Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Qt.alpha(Theme.edge, .4) }
        Glide { view: pf }
        Flickable { id: pf; anchors { fill: parent; bottomMargin: 62 } contentHeight: pc.height + 20; clip: true; boundsBehavior: Flickable.StopAtBounds
            Column { id: pc; x: 10; y: 14; width: parent.width - 20; spacing: 2
                Title { text: "Places"; x: 4 } Item { width: 1; height: 6 }
                Repeater { model: [["Home", App.home, "home"], ["Desktop", App.home + "/Desktop", "monitor"], ["Documents", App.home + "/Documents", "file"], ["Downloads", App.home + "/Downloads", "download"], ["Music", App.home + "/Music", "note"], ["Pictures", App.home + "/Pictures", "image"], ["Videos", App.home + "/Videos", "film"]].concat(Config.s.places.map(p => [p.split("/").pop(), p, "heart"]), [["Computer", "/", "chest"], ["Trash", w.trash, "trash"]])
                    Item { id: pl; required property var modelData; width: parent.width; height: 34; readonly property bool here: w.path === modelData[1]
                        Rectangle { anchors.fill: parent; radius: Theme.r * .6; color: Qt.alpha(Theme.spell, da.containsDrag ? .4 : pl.here ? .24 : pa.containsMouse ? .1 : 0); Rectangle { visible: pl.here; width: 3; height: parent.height; color: Theme.spell } }
                        Icon { x: 9; anchors.verticalCenter: parent.verticalCenter; size: 24; name: pl.modelData[2] } Label { x: 42; width: parent.width - 46; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter; text: pl.modelData[0]; strong: pl.here }
                        MouseArea { id: pa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                            onClicked: m => { var p = pl.modelData[1]; if (m.button === Qt.LeftButton) w.go(p); else if (m.button === Qt.MiddleButton) App.openFiles(p); else pm.pop(pa, m, [{ t: "Open in a new window", icon: "satchel", f: () => App.openFiles(p) }, { t: "Open a terminal here", icon: "tablet", f: () => App.terminal(["-D", p]) }].concat(p === w.trash ? [{ t: "Empty Trash", icon: "trash", danger: true, f: () => w.ask("empty") }] : Config.s.places.includes(p) ? [{ t: "Remove from Places", icon: "heart", f: () => Config.flip("places", p) }] : [])) } }
                        DropArea { id: da; anchors.fill: parent; onDropped: g => w.receiveDrop(g, pl.modelData[1]) } } } } }
        Column { x: 14; width: parent.width - 28; anchors { bottom: parent.bottom; bottomMargin: 12 } spacing: 5; visible: w.disk.size > 0
            Label { text: Files.size(w.disk.free) + " free"; faint: true; add: -2 } Item { width: parent.width; height: 12; Surface { role: "field"; anchors.fill: parent } Rectangle { x: 3; y: 3; height: 6; width: (parent.width - 6) * (1 - w.disk.free / Math.max(1, w.disk.size)); color: w.disk.free / w.disk.size < .1 ? Theme.danger : Theme.accent } } } }

    Item { id: main; anchors { left: side.right; right: parent.right; top: parent.top; bottom: parent.bottom; margins: 16 }
        MouseArea { id: rim; anchors { fill: parent; margins: -16 } acceptedButtons: Qt.RightButton; onPressed: m => { keys.forceActiveFocus(); w.sel = ({}); pm.pop(rim, m, w.spaceMenu()) } }
        Item { id: bar; width: parent.width; height: 36
            Row { id: nav; spacing: 4; Btn { width: 36; height: 36; text: "‹"; tip: "Back  (Alt + Left)"; enabled: w.hist.length > 0; onClicked: w.back() } Btn { width: 36; height: 36; text: "›"; tip: "Forward  (Alt + Right)"; enabled: w.ahead.length > 0; onClicked: w.forth() } Btn { width: 36; height: 36; text: "↑"; tip: "Up  (Backspace)"; enabled: w.path !== "/"; onClicked: w.up() } }
            // the path: click a part to go there, click beside it to type
            Item { id: crumbs; anchors { left: nav.right; leftMargin: 8; right: tools.left; rightMargin: 8 } height: 36; property bool typing: false
                Surface { role: "field"; anchors.fill: parent; visible: !crumbs.typing } MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: { crumbs.typing = true; loc.text = w.path; loc.input.forceActiveFocus(); loc.input.selectAll() } }
                Flickable { visible: !crumbs.typing; anchors { fill: parent; margins: 3 } contentWidth: cr.width; contentX: Math.max(0, cr.width - width); clip: true; interactive: false
                    Row { id: cr; height: parent.height; Repeater { model: { var home = w.path === App.home || w.path.startsWith(App.home + "/"), base = home ? App.home : "", out = [[home ? "Home" : "Computer", home ? App.home : "/"]]; w.path.slice(base.length).split("/").filter(x => x).forEach(x => { base += "/" + x; out.push([x, base]) }); return out }
                        Row { id: cb; required property var modelData; required property int index; height: 30; Label { visible: cb.index > 0; text: "›"; faint: true; anchors.verticalCenter: parent.verticalCenter } Item { width: cl.width + 16; height: 30; Rectangle { anchors.fill: parent; radius: Theme.r * .5; color: Qt.alpha(Theme.spell, cd.containsDrag ? .4 : ch.containsMouse ? .18 : 0) } Label { id: cl; anchors.centerIn: parent; text: cb.modelData[0]; strong: cb.modelData[1] === w.path } MouseArea { id: ch; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: w.go(cb.modelData[1]) } DropArea { id: cd; anchors.fill: parent; onDropped: g => w.receiveDrop(g, cb.modelData[1]) } } } } } }
                Field { id: loc; visible: crumbs.typing; anchors.fill: parent; input.onActiveFocusChanged: if (!input.activeFocus) crumbs.typing = false; onAccepted: { w.go(text.replace(/^~/, App.home)); keys.forceActiveFocus() } Keys.onEscapePressed: keys.forceActiveFocus() } }
            Row { id: tools; anchors.right: parent.right; spacing: 4; Field { id: search; width: 170; height: 36; icon: "lens"; hint: "Find here" } Btn { width: 38; height: 36; icon: Config.s.fileGrid ? "list" : "grid"; tip: Config.s.fileGrid ? "Show as a list" : "Show as a grid"; onClicked: Config.s.fileGrid = !Config.s.fileGrid }
                Btn { width: 38; height: 36; icon: "eye"; on: Config.s.showHidden; tip: "Hidden files  (Ctrl + H)"; onClicked: Config.s.showHidden = !Config.s.showHidden } Btn { visible: !w.inTrash; width: 38; height: 36; icon: "plus"; tip: "New folder"; onClicked: w.ask("mkdir") } Btn { visible: w.inTrash; height: 36; text: "Empty"; icon: "trash"; danger: true; enabled: fm.count > 0; onClicked: w.ask("empty") } } }
        Row { id: heads; visible: !Config.s.fileGrid; y: 42; height: visible ? 28 : 0; Repeater { model: [["name", "Name", 0], ["size", "Size", 100], ["time", "Changed", 170]]; Item { id: hd; required property var modelData; width: modelData[2] || gv.width - 270; height: 28; Label { x: hd.modelData[2] ? 0 : 40; anchors.verticalCenter: parent.verticalCenter; text: hd.modelData[1] + (w.sort === hd.modelData[0] ? (w.rev ? "  ▾" : "  ▴") : ""); faint: w.sort !== hd.modelData[0]; color: w.sort === hd.modelData[0] ? Theme.accent : Theme.dim; add: -2 } MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: w.by(hd.modelData[0]) } } } }
        FocusScope { id: keys; focus: true; anchors { top: bar.bottom; topMargin: 8 + heads.height; bottom: foot.top; bottomMargin: 6; left: parent.left; right: parent.right }
            property string typed: ""; Timer { id: tt; interval: 900; onTriggered: keys.typed = "" }
            Keys.onPressed: e => { var c = e.modifiers & Qt.ControlModifier, alt = e.modifiers & Qt.AltModifier; e.accepted = true
                if (c && e.key === Qt.Key_Z) w.op(["undo"]); else if (c && e.key === Qt.Key_D && w.picked.length) w.op(["copy", w.path].concat(w.picked)); else if (c && e.key === Qt.Key_C) w.hold(false); else if (c && e.key === Qt.Key_X) w.hold(true); else if (c && e.key === Qt.Key_V) w.paste()
                else if (c && e.key === Qt.Key_A) w.all(); else if (c && (e.key === Qt.Key_F)) search.input.forceActiveFocus(); else if (c && e.key === Qt.Key_L) { crumbs.typing = true; loc.text = w.path; loc.input.forceActiveFocus(); loc.input.selectAll() } else if (c && e.key === Qt.Key_N) { if (e.modifiers & Qt.ShiftModifier) w.ask("mkdir"); else App.openFiles(w.path) } else if (c && e.key === Qt.Key_W) w.visible = false
                else if (alt && e.key === Qt.Key_Left) w.back(); else if (alt && e.key === Qt.Key_Right) w.forth(); else if (alt && e.key === Qt.Key_Up) w.up(); else if (alt && e.key === Qt.Key_Return && w.picked.length === 1) w.about(w.picked[0])
                else if (c && e.key === Qt.Key_H) Config.s.showHidden = !Config.s.showHidden; else if (e.key === Qt.Key_Backspace) w.up(); else if (e.key === Qt.Key_F5) w.refresh()
                else if (e.key === Qt.Key_F2 && w.picked.length === 1) w.ask("rename"); else if (e.key === Qt.Key_Delete && w.picked.length && !w.inTrash) w.ask("trash")
                else if (e.key === Qt.Key_Return && w.last >= 0) w.open(fm.get(w.last, "filePath"), fm.get(w.last, "fileIsDir"))
                else if ([Qt.Key_Down, Qt.Key_Up, Qt.Key_Left, Qt.Key_Right, Qt.Key_Home, Qt.Key_End].includes(e.key) && fm.count) { var n = Config.s.fileGrid ? Math.floor(gv.width / gv.cellWidth) : 1, d = e.key === Qt.Key_Down ? n : e.key === Qt.Key_Up ? -n : e.key === Qt.Key_Right ? 1 : -1, j = e.key === Qt.Key_Home ? 0 : e.key === Qt.Key_End ? fm.count - 1 : Math.max(0, Math.min(fm.count - 1, w.last < 0 ? 0 : w.last + d)); w.click(j, fm.get(j, "filePath"), e.modifiers & Qt.ShiftModifier); w.last = e.modifiers & Qt.ShiftModifier ? w.last : j; gv.positionViewAtIndex(j, GridView.Contain) }
                else if (e.key === Qt.Key_Escape) { w.sel = ({}) }
                else if (e.text && !c && !alt && /[^\x00-\x1f]/.test(e.text)) { typed += e.text.toLowerCase(); tt.restart(); for (var k = 0; k < fm.count; k++) if (fm.get(k, "fileName").toLowerCase().startsWith(typed)) { w.click(k, fm.get(k, "filePath"), 0); gv.positionViewAtIndex(k, GridView.Contain); break } } else e.accepted = false }
            MouseArea { id: space_; anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.BackButton | Qt.ForwardButton; property point from; property bool band: false; preventStealing: true
                onPressed: m => { keys.forceActiveFocus(); from = Qt.point(m.x, m.y); band = false; if (m.button === Qt.BackButton) w.back(); else if (m.button === Qt.ForwardButton) w.forth(); else { if (!(m.modifiers & Qt.ControlModifier)) w.sel = ({}); if (m.button === Qt.RightButton) pm.pop(space_, m, w.spaceMenu()) } }
                onPositionChanged: m => { if (!(pressedButtons & Qt.LeftButton)) return; if (!band && Math.abs(m.x - from.x) + Math.abs(m.y - from.y) < 8) return; band = true; rub.x = Math.min(m.x, from.x); rub.y = Math.min(m.y, from.y); rub.width = Math.abs(m.x - from.x); rub.height = Math.abs(m.y - from.y)
                    var s = {}, cols = Math.max(1, Math.floor(gv.width / gv.cellWidth)); for (var i = 0; i < fm.count; i++) { var x = i % cols * gv.cellWidth, y = Math.floor(i / cols) * gv.cellHeight - (gv.contentY - gv.originY); if (y > height) break; if (x + gv.cellWidth - 8 > rub.x && x + 8 < rub.x + rub.width && y + gv.cellHeight - 6 > rub.y && y + 6 < rub.y + rub.height) s[fm.get(i, "filePath")] = true } if (!Config.same(s, w.sel)) w.sel = s }
                onReleased: band = false; onCanceled: band = false; onWheel: q => { if (q.modifiers & Qt.ControlModifier) Config.s.zoomFiles = Math.max(.7, Math.min(2, Config.s.zoomFiles + (q.angleDelta.y > 0 ? .1 : -.1))); else q.accepted = false } }
            DropArea { anchors.fill: parent; onPositionChanged: g => { var q = mapToItem(gv, g.x, g.y), i = gv.indexAt(q.x, q.y + gv.contentY); w.dropOn = i >= 0 && fm.get(i, "fileIsDir") && !w.sel[fm.get(i, "filePath")] ? fm.get(i, "filePath") : "" } onExited: w.dropOn = ""; onDropped: g => { var t = w.dropOn || w.path; w.dropOn = ""; w.receiveDrop(g, t) } Rectangle { visible: parent.containsDrag && !w.dropOn; anchors.fill: parent; color: Qt.alpha(Theme.spell, .08); radius: Theme.r; border { width: 2; color: Theme.spell } } }
            GridView { id: gv; readonly property bool g: Config.s.fileGrid; readonly property int px: Math.round(56 * Config.s.zoomFiles); anchors { fill: parent; rightMargin: 16 } clip: true; model: fm; interactive: false; boundsBehavior: Flickable.StopAtBounds; cellWidth: g ? Math.floor(width / Math.max(1, Math.floor(width / (px + 64)))) : width; cellHeight: g ? px + 54 : 34
                add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.ms } }
                footer: Item { width: 1; height: 40 }   // room to click below the last one, however many there are
                delegate: Item { id: it; required property string fileName; required property string filePath; required property bool fileIsDir; required property var fileSize; required property var fileModified; required property int index
                    readonly property bool g: gv.g; readonly property bool on: !!w.sel[filePath]
                    width: gv.cellWidth; height: gv.cellHeight; opacity: dr.active || (Files.clip.cut && Files.clip.paths.includes(filePath)) ? 0.45 : 1
                    Rectangle { anchors { fill: parent; margins: 2 } radius: Theme.r * .7; color: Qt.alpha(Theme.spell, w.dropOn === it.filePath ? .4 : it.on ? .26 : ia.containsMouse ? .1 : 0); border { width: it.on || w.dropOn === it.filePath ? 1 : 0; color: Theme.spell } }
                    Item { id: pic; x: it.g ? (it.width - gv.px) / 2 : 10; y: it.g ? 8 : 5; width: it.g ? gv.px : 24; height: width
                        Icon { visible: !th.visible; name: Files.icon(it.fileName, it.fileIsDir); size: parent.width; scale: ia.containsMouse && it.g ? 1.08 : 1; Behavior on scale { NumberAnimation { duration: Theme.ms; easing.type: Easing.OutBack } } }
                        Image { id: th; visible: status === Image.Ready; asynchronous: true; source: !it.fileIsDir && Files.icon(it.fileName, false) === "image" && it.fileSize < 2e7 ? App.fileUrl(it.filePath) : ""; sourceSize: Qt.size(gv.px * 1.3, gv.px); fillMode: Image.PreserveAspectFit; anchors.centerIn: parent; width: parent.width * 1.2; height: parent.height } }
                    function blank(x) { if (g) return false; var on = l => l.text !== "" && x > l.x - 8 && x < l.x + l.contentWidth + 8; return x > pic.x + pic.width + 4 && !on(nm) && !on(sz) && !on(tm) }
                    Label { id: nm; x: it.g ? 6 : 44; y: it.g ? gv.px + 12 : 0; width: it.g ? it.width - 12 : it.width - 320; height: it.g ? undefined : it.height; verticalAlignment: Text.AlignVCenter; horizontalAlignment: it.g ? Text.AlignHCenter : Text.AlignLeft; wrapMode: it.g ? Text.Wrap : Text.NoWrap; maximumLineCount: it.g ? 2 : 1; elide: Text.ElideRight; text: it.fileName; add: -1; lineHeight: .88 }
                    Label { id: sz; visible: !it.g; x: it.width - 268; height: parent.height; verticalAlignment: Text.AlignVCenter; text: it.fileIsDir ? "" : Files.size(it.fileSize); faint: true; add: -1 }
                    Label { id: tm; visible: !it.g; x: it.width - 168; height: parent.height; verticalAlignment: Text.AlignVCenter; text: Qt.formatDateTime(it.fileModified, "d MMM yyyy HH:mm"); faint: true; add: -1 }
                    HoverTip { over: ia.containsMouse && it.g; title: it.fileName; text: (it.fileIsDir ? "Folder" : Files.size(it.fileSize)) + "  ·  " + Qt.formatDateTime(it.fileModified, "d MMM yyyy HH:mm") }
                    DragOut { id: dr; paths: w.picked }
                    MouseArea { id: ia; anchors.fill: parent; hoverEnabled: true; preventStealing: true; acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton; property point from; property bool was
                        onPressed: m => { from = Qt.point(m.x, m.y); was = it.on; if (m.button === Qt.RightButton && !it.on && it.blank(m.x)) { w.sel = ({}); keys.forceActiveFocus(); pm.pop(ia, m, w.spaceMenu()); return } if (!it.on || m.modifiers) w.click(it.index, it.filePath, m.modifiers); else { w.last = it.index; keys.forceActiveFocus() } if (m.button === Qt.RightButton) pm.pop(ia, m, w.itemMenu(it.filePath, it.fileIsDir)) }
                        onClicked: m => { if (m.button === Qt.MiddleButton && it.fileIsDir) App.openFiles(it.filePath); else if (m.button === Qt.LeftButton && was && !m.modifiers) w.click(it.index, it.filePath, 0) }
                        onPositionChanged: m => { if (pressedButtons & Qt.LeftButton && !dr.active && Math.abs(m.x - from.x) + Math.abs(m.y - from.y) > 9) dr.begin(pic, pic.width / 2, pic.height / 2) }
                        onDoubleClicked: m => { if (m.button === Qt.LeftButton) w.open(it.filePath, it.fileIsDir) }
                        onWheel: q => { q.accepted = false } } } }
            Scroll { target: gv }
            Rectangle { id: rub; visible: space_.band; color: Qt.alpha(Theme.spell, .14); border { width: 1; color: Theme.spell } }
            Column { anchors.centerIn: parent; spacing: 10; visible: fm.status === FolderListModel.Ready && fm.count === 0; Icon { anchors.horizontalCenter: parent.horizontalCenter; name: search.text ? "lens" : w.inTrash ? "trash" : "folder"; size: 72; opacity: .5 } Label { anchors.horizontalCenter: parent.horizontalCenter; text: search.text ? "Nothing matches" : w.inTrash ? "The Trash is empty" : "This folder is empty"; faint: true } }
            MenuPopup { id: pm; function pop(from, m, list) { items = list; var q = from.mapToItem(keys, m.x, m.y); show(q.x, q.y) } } }
        Label { id: foot; anchors { bottom: parent.bottom; left: parent.left } width: parent.width; elide: Text.ElideRight; text: fm.count + (fm.count === 1 ? " item" : " items") + (w.picked.length ? ", " + w.picked.length + " selected" : "") + (w.note ? "   ·   " + w.note : ""); faint: true; add: -1 } }

    // ---- questions
    Rectangle { anchors.fill: parent; visible: opacity > 0; opacity: w.dialog !== "" ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Theme.ms } } color: Qt.alpha(Theme.bg, 0.72); MouseArea { anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.AllButtons; onWheel: e => e.accepted = true; onClicked: { w.dialog = ""; keys.forceActiveFocus() } }
        Frame { id: dlg; anchors.centerIn: parent; width: 460; height: 206; Keys.onEscapePressed: { w.dialog = ""; keys.forceActiveFocus() } Keys.onReturnPressed: w.confirm()
            readonly property bool yes: w.dialog === "trash" || w.dialog === "empty"
            Icon { x: 26; y: 26; size: 48; name: dlg.yes ? "trash" : w.dialog === "mkdir" ? "folder" : w.dialog === "touch" ? "file" : "rename" }
            Title { x: 90; y: 28; text: ({ mkdir: "New folder", touch: "New file", rename: "Rename", trash: "Move to Trash", empty: "Empty Trash" })[w.dialog] || "" }
            Label { visible: dlg.yes; x: 90; y: 62; width: 340; wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight; text: w.dialog === "empty" ? "Everything in the Trash will be gone for good." : "Move " + (w.picked.length === 1 ? "\"" + w.picked[0].split("/").pop() + "\"" : w.picked.length + " items") + " to the Trash? You can put them back later." }
            Field { id: name; visible: !dlg.yes; x: 90; y: 68; width: 340; hint: "Name"; onAccepted: w.confirm() }
            Row { anchors { right: parent.right; rightMargin: 28; bottom: parent.bottom; bottomMargin: 26 } spacing: 8; Btn { text: "Cancel"; onClicked: { w.dialog = ""; keys.forceActiveFocus() } } Btn { text: w.dialog === "trash" ? "Move" : w.dialog === "empty" ? "Empty" : "Save"; on: !dlg.yes; danger: dlg.yes; enabled: dlg.yes || name.text.trim() !== ""; onClicked: w.confirm() } } } }
}
