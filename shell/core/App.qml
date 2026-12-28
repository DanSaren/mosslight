pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Mpris
import QtQuick

// Shared state and the one way to open things: App.launch(<module id>, <optional argument>).
Singleton {
    id: a
    readonly property string bin: Quickshell.shellDir + "/../bin/"
    readonly property string home: Quickshell.env("HOME")
    readonly property bool ctl: Quickshell.env("MOSSLIGHT_CTL") === "1"   // our own compositor is running

    property string magicState: ""   // without it: "ready" after the next login, or "broken"

    // ---- how hard this machine may work; everything that animates asks here
    property real cpu: 0
    property int cores: 4; property real memGB: 8
    property var stat: ({ cpu: 0, memUsed: 0, memTotal: 1, cores: [] })
    readonly property bool drawn: Quickshell.env("QT_QUICK_BACKEND") === "software"   // by the processor: no graphics card helps
    // more cores do not paint faster, so without a graphics card "automatic" never goes above balanced
    readonly property int tier: ({ low: 0, balanced: 1, high: 2 })[Config.s.perf] ?? (cores <= 2 || memGB < 3.2 ? 0 : cores <= 6 || drawn ? 1 : 2)
    property bool away: false        // nobody at the keyboard
    property bool working: false     // a window has the focus
    readonly property int fps: { var f = Math.min(Config.s.fps, [12, 24, 60][tier], Theme.skin.maxFps || 60); if (Config.s.easeOff && working) f = Math.min(f, 12); return Math.max(4, f) }
    readonly property real density: Config.s.density * [.45, .8, 1][tier]
    property string weather: "clear"
    property bool locked: false

    signal pip(string kind)                    // tell the companion something happened
    signal zone(string title, string sub)      // big words across the screen: a new place, a new level
    signal casting(string name, string icon)   // something slow is starting

    // ---- module windows
    property var windows: ({})
    property int seq: 0
    function open(id, arg) {
        var m = Registry.module(id); if (!m) { notify("Nothing called \"" + id + "\"", "It may have been removed."); return }
        if (!m.multi) for (var k in windows) if (windows[k].mod === id) { if (arg !== undefined && windows[k].obj.receive) windows[k].obj.receive(arg); front(windows[k].obj.title); return }
        var c = Qt.createComponent(Registry.url(m))
        if (c.status !== Component.Ready) { console.warn(c.errorString()); note(m.name, "error", c.errorString()); notify(m.name + " could not open", "The Chronicle has the details."); return }
        var n = ++seq, w = Object.assign({}, windows); w[n] = { mod: id, obj: c.createObject(a, { ctx: { id: n, arg: arg } }) }; windows = w
    }
    function closed(ctx) { var w = Object.assign({}, windows), e = w[ctx.id]; if (!e) return; delete w[ctx.id]; windows = w; e.obj.destroy(1000) }
    function isOpen(id) { return Object.values(windows).some(w => w.mod === id) }
    function front(title) { var t = ToplevelManager.toplevels.values.find(t => t.appId === "org.quickshell" && t.title === title); if (t) raise(t) }
    function raise(t) { t.minimized = false; t.activate() }

    // ---- the order of things on the taskbar, once somebody has moved them: windows, and ids of pinned programs
    property var taskOrder: []
    function keepPins() {   // the pinned ones are remembered in the settings
        var p = Config.s.panelPins, r = id => { var i = taskOrder.indexOf(id); return i < 0 ? 1e6 : i }
        var l = p.map((id, i) => [r(id), i, id]).sort((a, b) => a[0] - b[0] || a[1] - b[1]).map(x => x[2])
        if (!Config.same(l, p)) Config.s.panelPins = l
    }
    // changed elsewhere, such as in Settings: that order counts from now on
    Connections { target: Config; function onChanged(key) { if (key !== "panelPins") return; var l = a.taskOrder.filter(x => typeof x === "string" && Config.s.panelPins.includes(x)); if (!Config.same(l, Config.s.panelPins.filter(x => l.includes(x)))) a.taskOrder = [] } }

    // ---- overlays: one at a time (start menu, power, hearth...)
    property string overlay: ""
    function toggle(id) { id = alias[id] || id; overlay = overlay === id ? "" : id; blip(overlay ? "open" : "close") }

    readonly property var alias: ({ calculator: "abacus", timer: "hours", hub: "hearth", pip: "burrow", notes: "scribe" })   // older names
    function launch(id, arg) {
        id = alias[id] || id
        if (id === "style") { nextStyle(); return }
        var m = Registry.module(id); if (!m) { open(id); return }
        if (m.kind === "overlay") { toggle(id); return }
        overlay = ""; Journal.used(id)
        if (m.run) { late.cmd = [bin + m.run[0]].concat(m.run.slice(1)); late.interval = m.delay || 1; late.restart() } else open(id, arg)
    }
    Timer { id: late; property var cmd; onTriggered: a.run(cmd) }
    function launchApp(e) { overlay = ""; Journal.used(e.name); casting(e.name, e.icon); if (e.runInTerminal) terminal(e.command); else begin(e) }
    // programs run one step behind the desktop, so that it answers while they load. e: a program, or one of its actions
    function begin(e) { if (!e.command || !e.command.length) { e.execute(); return } Quickshell.execDetached({ command: ["nice", "-n", "4"].concat(e.command), workingDirectory: e.workingDirectory || home }) }
    function nextStyle() { var l = Registry.styles, i = l.findIndex(s => s.id === Theme.skin.id); Config.s.style = l[(i + 1) % l.length].id }
    function nextWorld() { Config.s.wallpaper = ""; Config.s.journey = false; var w = Registry.worlds, i = w.findIndex(q => q.id === Theme.world); Config.s.world = w[(i + 1) % w.length].id }

    function openFiles(path) { launch("files", path) }
    function openText(path) { launch("scribe", path) }
    function openPath(p) {
        if (/\.(png|jpe?g|gif|bmp|webp|svg)$/i.test(p)) launch("viewer", p)
        else if (/\.desktop$/i.test(p)) run(["gio", "launch", p])
        else if (/\.(txt|md|json|ini|conf|cfg|log|py|sh|js|qml|c|h|css|html|xml|yml|yaml|toml|csv)$/i.test(p) || !/\./.test(p.split("/").pop())) openText(p)
        else run([bin + "mosslight-open", p])
    }
    property string page: ""
    function settings(p) { page = p || ""; launch("settings", p) }
    function lock() { run([bin + "mosslight-lock"]) }

    // write something down for the Chronicle: level is "error", "warning" or "info"
    function note(where, level, text) { run([bin + "mosslight-chronicle", "note", where, level, text]) }
    function run(cmd) { Quickshell.execDetached(cmd) }
    function terminal(args) { run([bin + "mosslight-term"].concat(args || [])) }
    function notify(title, body) { run(["notify-send", "-a", "Mosslight", title, body || ""]) }
    // the player that is on, or was last; without one, our own music
    function playPause() { var p = Mpris.players.values.find(p => p.isPlaying) || Mpris.players.values[0]; if (p) p.togglePlaying(); else Config.s.melody = !Config.s.melody }
    // for what must be heard even when the small sounds are off: alarms
    function ring() { run(["pw-play", "--volume", String(Math.max(.4, Config.s.soundVolume / 100)), Quickshell.shellDir + "/../sounds/bell.wav"]) }
    function blip(n) { if (Config.s.sounds) run(["pw-play", "--volume", String(Config.s.soundVolume / 100), Quickshell.shellDir + "/../sounds/" + (Theme.skin.sounds || "") + n + ".wav"]) }
    function fileUrl(p) { return "file://" + p.split("/").map(encodeURIComponent).join("/") }
    function pathOf(url) { return decodeURIComponent(String(url).replace(/^file:\/\//, "")) }

    // ---- which program a window belongs to: { id, name, icon | img, entry, mod }
    function identify(t) {
        if (/^foot/.test(t.appId)) return { id: "terminal", name: "Terminal", icon: "tablet", mod: Registry.module("terminal") }
        if (t.appId === "org.quickshell") { var m = Registry.modules.find(m => m.titles && new RegExp(m.titles).test(t.title)); if (m) return { id: m.id, name: m.name, icon: m.icon, mod: m } }
        var e = DesktopEntries.heuristicLookup(t.appId)
        return e ? { id: "app:" + e.id, name: e.name, img: e.icon, entry: e } : { id: "win:" + t.appId, name: t.appId || "Window", icon: "app" }
    }
    // the reverse, for pins: "files" is a module, "app:firefox" an installed program
    function program(id) {
        if (id.startsWith("app:")) { var e = DesktopEntries.byId(id.slice(4)); return e ? { id: id, name: e.name, hint: e.comment || e.genericName, img: e.icon, entry: e } : null }
        var m = Registry.module(id); return m ? { id: id, name: m.name, hint: m.hint, icon: m.icon, mod: m } : null
    }
    function start(pr) { if (pr.entry) launchApp(pr.entry); else if (pr.mod) launch(pr.mod.id) }

    // whether it lies on a page that scrolls: there the wheel turns the page, and does not change a setting by accident
    function paged(item) { for (var p = item.parent; p; p = p.parent) if (p instanceof Flickable && p.contentHeight > p.height + 1) return true; return false }

    // ---- things only our compositor can do to the window in front
    function act(t, action) { if (!ctl) { notify("That needs Mosslight's own compositor", "Log out and in again to start it."); return } raise(t); doer.action = action; doer.restart() }
    Timer { id: doer; property string action; interval: 60; onTriggered: a.run([a.bin + "mosslight-ctl", action]) }

    // ---- keeping the computer awake: 0 no, -1 until it is switched off, or the time it ends
    property real vigil: 0
    Timer { running: a.vigil > 0; interval: Math.max(1000, Math.min(2000000000, a.vigil - Date.now())); onTriggered: a.vigil = 0 }
    function vigilMenu() { return [["For half an hour", 30], ["For an hour", 60], ["For three hours", 180]].map(q => ({ t: q[0], icon: "hourglass", f: () => a.vigil = Date.now() + q[1] * 60000 })).concat([{ t: "Until I say so", icon: "candle", on: vigil < 0, f: () => a.vigil = -1 }, line, { t: "Put the candle out", icon: "moon", off: !vigil, f: () => a.vigil = 0 }]) }

    // ---- menus inside windows (kit/MenuPopup.qml). The system closes them for a click in another program; the desktop,
    // the taskbar and all our windows are one program, so for those it is done here
    property var popup: null
    onOverlayChanged: closePopup()
    onMenuAtChanged: if (menuAt) closePopup()
    function closePopup() { if (popup) popup.open = false }
    Connections { target: ToplevelManager; function onActiveToplevelChanged() { a.closePopup() } }

    // ---- context menus: App.menu(x, y, [{ t, icon, f, off, danger, on, line, key }]) in screen coordinates
    property var menuAt: null
    function menu(x, y, items) { menuAt = { x: x, y: y, items: items.filter(i => i) } }
    readonly property var line: ({ line: true })

    function windowMenu(t, x, y) {
        var pr = identify(t), all = ToplevelManager.toplevels.values, kin = all.filter(q => identify(q).id === pr.id), pinned = Config.s.panelPins.includes(pr.id), n = Config.s.workspaces, real = pr.entry || pr.mod && !pr.mod.hidden   // not for helpers such as this Properties window
        menu(x, y, [
            { t: t.minimized ? "Bring back" : t.activated ? "Minimise" : "Switch to", icon: t.minimized || !t.activated ? "windows" : "winmin", f: () => t.minimized || !t.activated ? raise(t) : t.minimized = true },
            { t: t.maximized ? "Restore size" : "Maximise", icon: t.maximized ? "windows" : "winmax", f: () => { raise(t); t.maximized = !t.maximized } },
            { t: "Fullscreen", icon: "winfull", on: t.fullscreen, f: () => { raise(t); t.fullscreen = !t.fullscreen } },
            line,
            { t: "Snap left", icon: "winleft", f: () => act(t, "snap left") }, { t: "Snap right", icon: "winright", f: () => act(t, "snap right") },
            { t: "Keep on top", icon: "ontop", f: () => act(t, "top") }, { t: "Show on every workspace", icon: "banner", f: () => act(t, "sticky") }
        ].concat(n > 1 ? [{ t: "Send to workspace", icon: "door", row: Array.from({ length: n }, (x, i) => ({ t: String(i + 1), f: () => act(t, "send " + (i + 1)) })) }] : [], [
            line,
            real ? { t: "New window", icon: "plus", f: () => pr.mod && !pr.mod.multi && !pr.mod.run ? raise(t) : start(pr) } : null,
            real ? { t: pinned ? "Unpin from the taskbar" : "Pin to the taskbar", icon: pinned ? "unpin" : "pin", f: () => Config.flip("panelPins", pr.id) } : null,
            real ? { t: "Properties", icon: "info", f: () => properties(pr.id) } : null,
            line,
            { t: "Close", icon: "cross", danger: true, key: "Middle click", f: () => t.close() },
            kin.length > 1 ? { t: "Close all " + kin.length + " " + pr.name + " windows", danger: true, f: () => kin.forEach(q => q.close()) } : null,
            all.length > 1 ? { t: "Close everything else", danger: true, f: () => all.filter(q => q !== t).forEach(q => q.close()) } : null ]))
    }
    // ---- programs and files, looked at from outside: "app:firefox", the id of a module, or a path
    function properties(what) { overlay = ""; for (var k in windows) if (windows[k].mod === "properties" && windows[k].obj.what === what) { front(windows[k].obj.title); return } open("properties", what) }
    function copyText(t) { run(["wl-copy", "--", String(t)]) }
    function reveal(path) { launch("files", { show: path }) }        // a Files window with it selected
    function uninstall(id) { overlay = ""; terminal([bin + "mosslight-props", "uninstall", id]) }
    function locate(what, then) { finder.then = then; finder.command = [bin + "mosslight-props", "path", what]; finder.running = true }
    Process { id: finder; property var then; stdout: StdioCollector { onStreamFinished: { var p = text.trim(); if (p && finder.then) finder.then(p); else if (!p) a.notify("Nothing found", "It may have been removed.") } } }
    // what every menu of a program ends with. more: entries that belong in between
    function aboutMenu(id, more) { return [line, { t: "Open file location", icon: "folder", f: () => locate(id, reveal) }, { t: "Copy as path", icon: "link", f: () => locate(id, copyText) }].concat(more || [], [line, { t: "Properties", icon: "info", f: () => properties(id) }]) }
    function pinMenu(id) { var pin = Config.s.panelPins.includes(id), fav = Config.s.menuPins.includes(id); return [line, { t: fav ? "Remove from favourites" : "Add to favourites", icon: "heart", f: () => Config.flip("menuPins", id) }, { t: pin ? "Unpin from the taskbar" : "Pin to the taskbar", icon: pin ? "unpin" : "pin", f: () => Config.flip("panelPins", id) }] }

    function programMenu(pr, x, y, extra) {
        var key = pr.mod ? Config.keyFor(pr.id) : "", desk = Config.s.desktopPins.includes(pr.id)
        menu(x, y, [{ t: "Open", icon: "door", key: key ? Config.pretty(key) : "", f: () => start(pr) }].concat(
            pr.entry ? (pr.entry.actions || []).slice(0, 5).map(q => ({ t: q.name, icon: "bolt", f: () => { overlay = ""; begin(q) } })) : [],
            pinMenu(pr.id), [{ t: desk ? "Remove from the desktop" : "Put on the desktop", icon: desk ? "undesktop" : "desktop", f: () => Config.flip("desktopPins", pr.id) }], extra || [],
            aboutMenu(pr.id, pr.entry ? [line, { t: "Uninstall...", icon: "trash", danger: true, f: () => uninstall(pr.id) }] : [])))
    }
}
