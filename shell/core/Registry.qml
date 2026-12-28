pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Everything that can be added by dropping in a folder: styles, worlds, modules, icons.
// bin/mosslight-index finds them and writes the list this reads.
Singleton {
    id: root
    property var index: ({ styles: [], worlds: [], modules: [], icons: {}, problems: [] })
    readonly property var styles: index.styles
    readonly property var worlds: index.worlds
    readonly property var modules: index.modules
    readonly property var problems: index.problems
    property bool settled: false

    function find(list, id) { return list.find(x => x.id === id) || null }
    function module(id) { return find(modules, id) }
    function ofKind(k) { return modules.filter(m => m.kind === k) }
    function url(m, file) { return "file://" + m.dir + "/" + (file || m.main) }
    function hasIcon(set, name) { return (index.icons[set] || []).includes(name) }
    function rescan() { scan.running = true }

    FileView {
        id: f; path: Quickshell.env("HOME") + "/.cache/mosslight/index.json"
        blockLoading: true; watchChanges: true; printErrors: false
        onFileChanged: reload()
        // something was added or removed: start the shell afresh with it
        onLoaded: { if (root.settled) Quickshell.reload(true); else root.read() }
    }
    function read() { try { index = JSON.parse(f.text()) } catch (e) { console.warn("No index yet:", e) } }
    Component.onCompleted: { read(); settled = index.styles.length > 0; scan.running = true }
    Process { id: scan; command: [Quickshell.shellDir + "/../bin/mosslight-index"]; onExited: root.settled = true }
}
