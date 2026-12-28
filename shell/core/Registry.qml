pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Everything that can be added by dropping in a folder: styles, worlds, modules, companions, icons.
// bin/mosslight-index finds them and writes the list this reads.
Singleton {
    id: root
    // each is replaced only when it changed, so that a new style does not make every module start over
    property var styles: []; property var worlds: []; property var modules: []; property var companions: []; property var prompts: []
    property var icons: ({}); property var music: []; property var problems: []
    property bool settled: false

    function find(list, id) { return list.find(x => x.id === id) || null }
    function module(id) { return find(modules, id) }
    function ofKind(k) { return modules.filter(m => m.kind === k) }
    function url(m, file) { return "file://" + m.dir + "/" + (file || m.main) }
    function hasIcon(set, name) { return (icons[set] || []).includes(name) }
    // a world of some kind ("cave", "meadow"...: its "tags"), always the same one; null if there is none
    function scenery(tag) { var l = worlds.filter(w => (w.tags || []).includes(tag)), n = 0; for (var i = 0; i < tag.length; i++) n += tag.charCodeAt(i); return l.length ? l[n % l.length] : null }
    function rescan() { scan.running = true }
    // for the small edits made while the desktop runs, such as those of the style workshop
    signal refreshed

    FileView {
        id: f; path: Quickshell.env("HOME") + "/.cache/mosslight/index.json"
        blockLoading: true; watchChanges: true; printErrors: false
        onFileChanged: reload()
        onLoaded: root.read()
    }
    function same(a, b) { return JSON.stringify(a) === JSON.stringify(b) }
    function read() {
        var n; try { n = JSON.parse(f.text()) } catch (e) { console.warn("No index yet:", e); return }
        // a module was added, changed or removed: start the shell afresh with it. Everything else is taken over live
        if (settled && !same(n.modules, modules)) { Quickshell.reload(true); return }
        ;["styles", "worlds", "modules", "companions", "prompts", "icons", "music", "problems"].forEach(k => { if (n[k] !== undefined && !same(n[k], root[k])) root[k] = n[k] })
        refreshed()
    }
    Component.onCompleted: { read(); settled = styles.length > 0; scan.running = true }
    Process { id: scan; command: [Quickshell.shellDir + "/../bin/mosslight-index"]; onExited: root.settled = true }
}
