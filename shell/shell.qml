//@ pragma UseQApplication
//@ pragma Env MALLOC_CONF=
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import qs.core
import qs.scene
import qs.panel
import qs.overlay

// Mosslight. This file only puts the parts together:
//   core/     shared state: App, Config, Theme, Registry, Pages, Files, Alerts, Journal, Friends, Hours, Tales
//   kit/      buttons, frames, icons... Surface.qml draws them in the current style
//   scene/    the living background       desktop/  icons and widgets on top of it
//   panel/    the taskbar                 overlay/  start menu and context menu hosts
//   modules/  every feature, one folder each; styles/ and worlds/ likewise. See MODULES.md
ShellRoot {
    id: root
    Variants { model: Quickshell.screens; World {} }
    Variants { model: Quickshell.screens; Panel {} }
    Overlay {}
    MenuHost {}
    // things that are simply always there
    Component.onCompleted: Registry.ofKind("service").concat(Registry.ofKind("hud")).forEach(m => { var c = Qt.createComponent(Registry.url(m)); if (c.status === Component.Ready) c.createObject(root); else { console.warn("Module", m.id, "did not load:", c.errorString()); App.note(m.name, "error", "Did not load: " + c.errorString()) } })
    // these keep time from the start, not only once somebody looks
    readonly property bool awake: Hours.awake && Tales.awake
    Timer { interval: 1500; running: !Config.s.welcomed; onTriggered: App.overlay = "welcome" }
    IpcHandler {
        target: "shell"
        function toggle(id: string): void { App.toggle(id) }
        function launch(id: string): void { App.launch(id) }
        function settings(page: string): void { App.settings(page) }
        function files(path: string): void { App.openFiles(path) }
        function edit(path: string): void { App.openText(path) }
        function properties(what: string): void { App.properties(what) }
        function style(id: string): void { Config.s.style = id }
        function world(id: string): void { Config.s.wallpaper = ""; Config.s.journey = false; Config.s.world = id }
        function quest(text: string): string { Journal.addQuest(text); return "Added to your quests." }
        function quests(): string { return Journal.d.quests.map(q => (q.done ? "[x] " : "[ ] ") + q.t).join("\n") || "No quests yet." }
        // for the spells of the terminal; they answer with words for it to show
        function questDone(n: int): string { var q = Journal.d.quests[n - 1]; if (!q) return ""; Journal.toggleQuest(n - 1); return (q.done ? "-" : "") + q.t }
        function questDrop(n: int): string { var q = Journal.d.quests[n - 1]; if (!q) return ""; Journal.dropQuest(n - 1); return q.t }
        function chest(): string { return JSON.stringify(Tales.chest()) }
        function reward(xp: int, glints: int, why: string): void { Journal.reward(xp, glints, why) }
        function delved(floor: int, won: int, xp: int, glints: int): void { Journal.delved(floor, won > 0, xp, glints) }
        function caught(id: string, cm: int, rare: int): void { Journal.caught(id, cm, rare) }
        function pet(): void { Journal.d.pets++; App.pip("pet") }
        function notice(title: string, body: string): void { App.notify(title, body) }
        function play(): void { App.playPause() }
        function rank(): string { return "Level " + Journal.level + " " + Journal.rank }
        function get(key: string): string { return JSON.stringify(Config.s[key]) }
    }
}
