pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Every preference, as Config.s.<name>. The names and defaults come from core/defaults.json and from
// the "settings" of each module, so nothing has to be listed here. Saved to ~/.config/mosslight/settings.json;
// edits made to that file by hand are picked up live.
Singleton {
    id: root
    property var s: null
    property bool ready: false
    property var defaults: ({})
    property var actions: []       // [id, label, default key]
    readonly property string path: Quickshell.env("HOME") + "/.config/mosslight/settings.json"
    property string written: ""
    property bool taking: false    // copying values in, not a change by the user
    signal changed(string key)

    FileView { id: defs; path: Quickshell.shellDir + "/core/defaults.json"; blockLoading: true }
    FileView { id: fv; path: root.path; watchChanges: true; blockLoading: true; printErrors: false; atomicWrites: true
        onFileChanged: reload()
        onLoaded: if (root.ready && !save.running && text() !== root.written) root.take(text())
        onSaved: root.apply() }
    Timer { id: save; interval: 300; onTriggered: root.write() }

    Component.onCompleted: {
        var d = JSON.parse(defs.text()), all = Object.assign({}, d.settings), src = "import QtQuick; QtObject {\n"
        Registry.modules.forEach(m => { Object.assign(all, m.defaults || {}); (m.settings || []).forEach(r => { if (r.d !== undefined) all[r.k] = r.d }) })
        root.defaults = all
        root.actions = d.actions.concat(Registry.modules.filter(m => m.shortcut !== undefined).map(m => [m.id, m.shortcutName || m.name, m.shortcut]))
        var every = Object.assign({}, all, d.progress)
        for (var k in every) if (/^[a-z]\w*$/.test(k)) src += "property " + ({ boolean: "bool", number: "real", string: "string" }[typeof every[k]] || "var") + " " + k + "\n"
        var o = Qt.createQmlObject(src + "}", root, "settings")
        for (k in every) o[k] = copy(every[k])
        s = o
        take(fv.text())
        for (k in every) { const key = k; o[key + "Changed"].connect(() => { if (!root.taking) { save.restart(); root.changed(key) } }) }
        ready = true; if (!fv.text()) save.restart(); else apply()
    }
    function copy(v) { return typeof v === "object" ? JSON.parse(JSON.stringify(v)) : v }
    function same(a, b) { return JSON.stringify(a) === JSON.stringify(b) }
    function take(text) {
        var j; try { j = JSON.parse(text) } catch (e) { return }
        j.style = ({ forged: "realms", painted: "paint" })[j.style] || j.style   // names from before styles were folders
        taking = true
        for (var k in j) if (s[k] !== undefined && typeof j[k] === typeof s[k] && Array.isArray(j[k]) === Array.isArray(s[k]) && !same(s[k], j[k])) s[k] = j[k]
        taking = false
    }
    function write() { var o = {}; Object.keys(defaults).concat(["glints"]).sort().forEach(k => o[k] = s[k]); written = JSON.stringify(o, null, 2) + "\n"; fv.setText(written) }
    readonly property bool greeter: Quickshell.env("MOSSLIGHT_GREETER") === "1"   // we are the login screen, not a desktop
    function apply() { if (!greeter) Quickshell.execDetached([Quickshell.shellDir + "/../bin/mosslight-apply"]) }
    function isDefault(k) { return same(s[k], defaults[k]) }
    function reset(keys) { (keys || Object.keys(defaults)).forEach(k => { if (defaults[k] !== undefined && !isDefault(k)) s[k] = copy(defaults[k]) }) }
    // lists and maps have to be replaced as a whole for anyone to notice
    function flip(list, item) { s[list] = s[list].includes(item) ? s[list].filter(x => x !== item) : s[list].concat([item]) }

    function keyFor(id) { var o = s.shortcuts[id]; return o !== undefined ? o : (actions.find(a => a[0] === id) || [0, 0, ""])[2] }
    function pretty(k) { return !k ? "Not set" : k === "Super_L" ? "Super" : k.replace(/^XF86(Audio|Mon)/, "").replace(/([a-z])([A-Z])/, "$1 $2").replace(/period$/, ".").replace(/slash$/, "/").replace(/W-/, "Super + ").replace(/C-/, "Ctrl + ").replace(/A-/, "Alt + ").replace(/S-/, "Shift + ").replace(/Return$/, "Enter").replace(/ ([a-z])$/, (m, c) => " " + c.toUpperCase()) }
}
