import Quickshell
import Quickshell.Io
import Qt.labs.folderlistmodel
import QtQuick
import qs.core
import qs.kit

// Icons and widgets. Icons sit on a grid; their places are kept in Config.s.desktopLayout as { key: [column, row] }.
// Keys: a program id ("files", "app:firefox") for pinned programs, "/name" for things in ~/Desktop.
FocusScope {
    id: d
    property var screenWindow
    signal pressed(var m); signal called(real x)
    readonly property string dir: App.home + "/Desktop"
    readonly property int size: Config.s.iconSize
    readonly property int cw: size + 44
    readonly property int ch: size + 46
    readonly property int padL: 14
    readonly property int padT: Config.s.panelTop ? Theme.bar.height + 2 * Theme.bar.margin + 8 : 14
    readonly property int cols: Math.max(1, Math.floor((width - 2 * padL) / cw))
    readonly property int rows: Math.max(1, Math.floor((height - padT - (Config.s.panelTop ? 14 : Theme.bar.height + 2 * Theme.bar.margin + 8)) / ch))
    property var sel: ({})
    readonly property var picked: Object.keys(sel)
    readonly property var pickedFiles: picked.filter(k => k[0] === "/").map(k => dir + k)
    property string hoverDrop: ""
    property string renaming: ""
    property string topWidget: ""      // the widget that was touched last lies on top

    // ---- what there is
    FolderListModel { id: fm; folder: App.fileUrl(d.dir); showDirs: true; showDirsFirst: true; showHidden: false; caseSensitive: false; nameFilters: ["*"]; onCountChanged: fresh.restart(); onStatusChanged: fresh.restart(); onDataChanged: fresh.restart(); onModelReset: fresh.restart() }
    Timer { id: fresh; interval: 60; onTriggered: d.files = d.list() }
    property var files: []
    function list() { var a = []; if (fm.status === FolderListModel.Ready && App.pathOf(fm.folder) === dir) for (var i = 0; i < fm.count; i++) a.push({ key: "/" + fm.get(i, "fileName"), name: fm.get(i, "fileName"), path: fm.get(i, "filePath"), isDir: fm.get(i, "fileIsDir"), time: +fm.get(i, "fileModified"), size: fm.get(i, "fileSize") }); return a }
    readonly property int known: DesktopEntries.applications.values.length   // read a moment after the start: names and icons of programs
    readonly property var items: Config.s.desktopPins.map(id => App.program(id)).filter(p => p).map(p => ({ key: p.id, name: p.name, icon: p.icon, img: p.img, program: p })).concat(known ? files.map(f => Object.assign({}, f, look(f))) : files)
    function look(f) {
        if (f.isDir) return { icon: "folder" }
        if (/\.desktop$/.test(f.name)) { var e = DesktopEntries.byId(f.name.replace(/\.desktop$/, "")); return e ? { icon: "app", img: e.icon, name: e.name, id: "app:" + e.id } : { icon: "app" } }
        return { icon: Files.icon(f.name, false) }
    }

    // ---- where it goes: saved places first, everything else into the first free cell, column by column
    readonly property var places: { var used = {}, out = {}, lay = Config.s.desktopLayout
        items.forEach(i => { var p = lay[i.key]; if (!p) return; var c = Math.min(p[0], cols - 1), r = Math.min(p[1], rows - 1); if (used[c + "," + r]) return; used[c + "," + r] = 1; out[i.key] = [c, r] })
        var n = 0; items.forEach(i => { if (out[i.key]) return; while (n < cols * rows && used[Math.floor(n / rows) + "," + n % rows]) n++; out[i.key] = [Math.floor(n / rows), n % rows]; used[Math.floor(n / rows) + "," + n % rows] = 1 })
        return out }
    function cell(x, y) { return [Math.max(0, Math.min(cols - 1, Math.floor((x - padL) / cw))), Math.max(0, Math.min(rows - 1, Math.floor((y - padT) / ch)))] }
    function at(c) { return items.find(i => places[i.key] && places[i.key][0] === c[0] && places[i.key][1] === c[1]) }
    // move the chosen icons so that "key" lands in this cell; whoever is in the way takes the nearest free one
    function moveTo(key, c) {
        var from = places[key]; if (!from) return
        var lay = {}, used = {}, keys = picked.includes(key) ? picked : [key]
        items.forEach(i => { if (!keys.includes(i.key)) { lay[i.key] = places[i.key]; used[places[i.key].join()] = i.key } })
        keys.sort((a, b) => (a === key ? -1 : b === key ? 1 : 0)).forEach(k => { var p = places[k]; if (!p) return; var want = [Math.max(0, Math.min(cols - 1, p[0] + c[0] - from[0])), Math.max(0, Math.min(rows - 1, p[1] + c[1] - from[1]))]
            if (used[want.join()]) want = near(want, used); lay[k] = want; used[want.join()] = k })
        Config.s.desktopLayout = lay
    }
    function near(c, used) { for (var r = 1; r < Math.max(cols, rows); r++) for (var y = -r; y <= r; y++) for (var x = -r; x <= r; x++) { if (Math.max(Math.abs(x), Math.abs(y)) !== r) continue; var q = [c[0] + x, c[1] + y]; if (q[0] >= 0 && q[1] >= 0 && q[0] < cols && q[1] < rows && !used[q.join()]) return q } return c }
    function arrange(by) { var a = items.slice(), prog = a.filter(i => i.program), rest = a.filter(i => !i.program)
        var kind = i => i.isDir ? "" : (i.name.match(/\.(\w+)$/) || ["", "~"])[1].toLowerCase()
        rest.sort((x, y) => by === "time" ? y.time - x.time : by === "size" ? y.size - x.size : by === "kind" ? kind(x).localeCompare(kind(y)) || x.name.localeCompare(y.name) : x.name.localeCompare(y.name))
        var lay = {}; prog.concat(rest).forEach((i, n) => lay[i.key] = [Math.floor(n / rows), n % rows]); Config.s.desktopLayout = lay }

    // ---- what can be done
    function open(i) { if (i.program) App.start(i.program); else if (i.isDir) App.openFiles(i.path); else App.openPath(i.path) }
    function openAll() { picked.slice(0, 12).forEach(k => { var i = items.find(x => x.key === k); if (i) open(i) }) }
    function pick(key, m) { if (m & (Qt.ControlModifier | Qt.ShiftModifier)) { var s = Object.assign({}, sel); if (s[key]) delete s[key]; else s[key] = true; sel = s } else if (!sel[key]) { var q = {}; q[key] = true; sel = q } }
    Process { id: fs; stdout: StdioCollector { onStreamFinished: { try { var r = JSON.parse(text); if (!r.ok) App.notify("That did not work", r.error) } catch (e) {} } } }
    function op(args) { if (!fs.running) { fs.command = [App.bin + "mosslight-fs"].concat(args); fs.running = true } }
    function trash() { if (pickedFiles.length) { op(["trash"].concat(pickedFiles)); App.blip("close") } picked.filter(k => k[0] !== "/").forEach(k => Config.s.desktopPins = Config.s.desktopPins.filter(x => x !== k)); sel = ({}) }
    function paste() { Files.paste(dir, op) }
    function make(what) { var base = what === "mkdir" ? "New folder" : "New note.txt", n = base, k = 2; while (files.some(f => f.name === n)) n = what === "mkdir" ? base + " " + k++ : "New note " + k++ + ".txt"; fresh.stop(); op([what, dir, n]); after.name = n; after.restart() }
    Timer { id: after; property string name; interval: 350; onTriggered: { var q = {}; q["/" + name] = true; d.sel = q; d.renaming = "/" + name } }
    function rename(key, name) { renaming = ""; d.forceActiveFocus(); if (!name || "/" + name === key) return; var lay = Config.copy(Config.s.desktopLayout); if (places[key]) lay["/" + name] = places[key]; delete lay[key]; Config.s.desktopLayout = lay; op(["rename", dir + key, name]) }

    function iconMenu(i, x, y) {
        if (i.program) { App.programMenu(i.program, x, y); return }
        var many = picked.length > 1, link = !many && i.id ? App.program(i.id) : null
        if (link) { App.menu(x, y, [{ t: "Open", icon: "door", key: "Enter", f: () => openAll() }].concat((link.entry.actions || []).slice(0, 5).map(q => ({ t: q.name, icon: "bolt", f: () => App.begin(q) })), App.pinMenu(i.id),
            [App.line, { t: "Cut", icon: "scissors", key: "Ctrl + X", f: () => Files.hold(pickedFiles, true) }, { t: "Copy", icon: "copy", key: "Ctrl + C", f: () => Files.hold(pickedFiles, false) }, { t: "Remove from the desktop", icon: "undesktop", key: "Delete", f: () => trash() }], App.aboutMenu(i.id, [App.line, { t: "Uninstall...", icon: "trash", danger: true, f: () => App.uninstall(i.id) }]))); return }
        App.menu(x, y, [ { t: many ? "Open " + picked.length + " items" : "Open", icon: "door", key: "Enter", f: () => openAll() },
            i.isDir && !many ? { t: "Open a terminal here", icon: "tablet", f: () => App.terminal(["-D", i.path]) } : null,
            !i.isDir && !many && i.icon !== "image" ? { t: "Edit in Scribe", icon: "quill", f: () => App.openText(i.path) } : null,
            i.icon === "image" && !many ? { t: "Use as wallpaper", icon: "image", f: () => Config.s.wallpaper = i.path } : null, App.line,
            { t: "Cut", icon: "scissors", key: "Ctrl + X", f: () => Files.hold(pickedFiles, true) }, { t: "Copy", icon: "copy", key: "Ctrl + C", f: () => Files.hold(pickedFiles, false) },
            { t: "Rename", icon: "rename", key: "F2", off: many, f: () => d.renaming = i.key }, { t: "Copy as path", icon: "link", f: () => App.copyText(pickedFiles.join("\n")) }, { t: "Compress", icon: "archive", f: () => op(["pack", dir].concat(pickedFiles)) },
            !many && /\.(zip|tar|tgz|tar\.\w+)$/i.test(i.name) ? { t: "Extract here", icon: "archive", f: () => op(["unpack", dir, i.path]) } : null, App.line,
            { t: "Move to Trash", icon: "trash", danger: true, key: "Delete", f: () => trash() }, App.line,
            { t: "Properties", icon: "info", key: "Alt + Enter", off: many, f: () => App.properties(i.path) } ])
    }
    function deskMenu(x, y) {
        App.menu(x, y, [ { t: "New folder", icon: "folder", f: () => make("mkdir") }, { t: "New note", icon: "file", f: () => make("touch") },
            { t: "Paste", icon: "paste", key: "Ctrl + V", f: () => paste() }, App.line,
            { t: "Sort icons", icon: "list", row: [["name", "A–Z"], ["kind", "Kind"], ["time", "New"]].map(q => ({ t: q[1], f: () => arrange(q[0]) })) },
            { t: "Icon size", icon: "grid", row: [[48, "S"], [64, "M"], [84, "L"]].map(q => ({ t: q[1], on: Config.s.iconSize === q[0], f: () => Config.s.iconSize = q[0] })) },
            { t: "Widgets", icon: "puzzle", f: () => App.settings("Widgets") }, App.line,
            { t: "Next world", icon: "globe", f: () => App.nextWorld() }, { t: "Next style", icon: "palette", key: Config.pretty(Config.keyFor("style")), f: () => App.nextStyle() },
            { t: Config.s.animate ? "Pause the scenery" : "Wake the scenery", icon: "crystal", f: () => Config.s.animate = !Config.s.animate }, App.line,
            { t: "Open the Desktop folder", icon: "satchel", f: () => App.openFiles(dir) }, { t: "Terminal", icon: "tablet", f: () => App.terminal(["-D", dir]) },
            { t: "Desktop settings", icon: "gear", f: () => App.settings("Desktop") } ])
    }

    focus: true
    Keys.onPressed: e => { var c = e.modifiers & Qt.ControlModifier; e.accepted = true
        if (c && e.key === Qt.Key_A) { var s = {}; items.forEach(i => s[i.key] = true); sel = s } else if (c && e.key === Qt.Key_C) Files.hold(pickedFiles, false); else if (c && e.key === Qt.Key_X) Files.hold(pickedFiles, true); else if (c && e.key === Qt.Key_V) paste(); else if (c && e.key === Qt.Key_Z) op(["undo"])
        else if (e.key === Qt.Key_Delete) trash(); else if (e.key === Qt.Key_Return && e.modifiers & Qt.AltModifier) { var o = items.find(q => q.key === picked[0]); if (o) App.properties(o.program ? o.key : o.id || o.path) } else if (e.key === Qt.Key_Return) openAll(); else if (e.key === Qt.Key_F2 && picked.length === 1 && picked[0][0] === "/") renaming = picked[0]; else if (e.key === Qt.Key_Escape) sel = ({})
        else if ([Qt.Key_Left, Qt.Key_Right, Qt.Key_Up, Qt.Key_Down].includes(e.key)) { var p = places[picked[picked.length - 1]] || [0, -1], dx = e.key === Qt.Key_Left ? -1 : e.key === Qt.Key_Right ? 1 : 0, dy = e.key === Qt.Key_Up ? -1 : e.key === Qt.Key_Down ? 1 : 0
            for (var x = p[0] + dx, y = p[1] + dy; x >= 0 && y >= 0 && x < cols && y < rows; x += dx, y += dy) { var i = at([x, y]); if (i) { var q = {}; q[i.key] = true; sel = q; break } } }
        else if (e.text && /\w/.test(e.text) && !c) { var i = items.find(i => i.name.toLowerCase().startsWith(e.text.toLowerCase())); if (i) { var q = {}; q[i.key] = true; sel = q } } else e.accepted = false }

    // ---- empty space: click, menu, and a rubber band
    MouseArea { id: back; anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; property point from; property bool band: false
        onPressed: m => { App.closePopup(); d.forceActiveFocus(); d.renaming = ""; from = Qt.point(m.x, m.y); band = false; if (!(m.modifiers & Qt.ControlModifier)) d.sel = ({}); if (m.button === Qt.RightButton) d.deskMenu(m.x, m.y); else d.pressed(m) }
        onPositionChanged: m => { if (!(pressedButtons & Qt.LeftButton) || !Config.s.desktopIcons) return; if (!band && Math.abs(m.x - from.x) + Math.abs(m.y - from.y) < 10) return; band = true
            rub.x = Math.min(m.x, from.x); rub.y = Math.min(m.y, from.y); rub.width = Math.abs(m.x - from.x); rub.height = Math.abs(m.y - from.y)
            var s = {}; d.items.forEach(i => { var p = d.places[i.key]; if (!p) return; var x = d.padL + p[0] * d.cw, y = d.padT + p[1] * d.ch; if (x + d.cw - 20 > rub.x && x + 20 < rub.x + rub.width && y + d.ch - 14 > rub.y && y + 6 < rub.y + rub.height) s[i.key] = true }); if (!Config.same(s, d.sel)) d.sel = s }
        onReleased: band = false; onCanceled: band = false
        onDoubleClicked: m => { if (m.button === Qt.LeftButton) d.called(m.x) } }

    // ---- things dropped here: icons being moved, or files from a window
    DropArea { anchors.fill: parent
        onPositionChanged: g => { var i = d.at(d.cell(g.x, g.y)); d.hoverDrop = i && i.isDir && !d.sel[i.key] ? i.key : ""; ghost.at = d.cell(g.x, g.y) }
        onEntered: ghost.on = true; onExited: { d.hoverDrop = ""; ghost.on = false }
        onDropped: g => { ghost.on = false; var c = d.cell(g.x, g.y), into = d.hoverDrop; d.hoverDrop = ""
            var key = g.formats.includes("application/x-mosslight-icon") ? g.getDataAsString("application/x-mosslight-icon") : ""
            if (key && !into) { d.moveTo(key, c); g.accept(Qt.CopyAction); App.blip("close"); return }
            var src = g.hasUrls ? g.urls.map(App.pathOf) : []; if (!src.length) return
            var there = into ? d.dir + into : d.dir; src = src.filter(p => p.replace(/\/[^/]*$/, "") !== there && p !== there); if (!src.length) return
            var lay = Config.copy(Config.s.desktopLayout); if (!into) { lay["/" + src[0].split("/").pop()] = c; Config.s.desktopLayout = lay }
            d.op([g.proposedAction === Qt.CopyAction && !key && (g.modifiers & Qt.ControlModifier) ? "copy" : "move", there].concat(src)); g.accept(Qt.CopyAction) } }
    Rectangle { id: ghost; property bool on: false; property var at: [0, 0]; visible: on && !d.hoverDrop; x: d.padL + at[0] * d.cw; y: d.padT + at[1] * d.ch; width: d.cw; height: d.ch; radius: Theme.r; color: Qt.alpha(Theme.spell, .12); border { width: 1; color: Qt.alpha(Theme.spell, .6) } Behavior on x { NumberAnimation { duration: Theme.ms * .5 } } Behavior on y { NumberAnimation { duration: Theme.ms * .5 } } }

    // ScriptModel: when one is added or removed, the others stay as they are
    Repeater { model: ScriptModel { values: Config.s.widgets.filter(i => { var m = Registry.module(i.replace(/#.*/, "")); return m && m.kind === "widget" }) } Widget { desk: d } }
    Repeater { model: Config.s.desktopIcons ? d.items : []; DeskIcon { required property var modelData; item: modelData; desk: d } }
    Rectangle { id: rub; visible: back.band; color: Qt.alpha(Theme.spell, .14); radius: Theme.r * .5; border { width: 1; color: Theme.spell } }
}
