pragma Singleton
import Quickshell
import QtQuick
import "../scene/talk.js" as Talk

// The companions: who there is (shell/companions/*.json), who walks around, and what they are called.
Singleton {
    id: f
    readonly property var all: Registry.companions
    // who is away on an expedition is not on the desktop
    readonly property var here: chosen.filter(c => c.id !== away)
    readonly property string away: Journal.d.trip.who || ""
    readonly property var chosen: { var l = Config.s.companions.map(id => Registry.find(all, id)).filter(c => c); return l.length ? l.slice(0, 4) : all.slice(0, 1) }
    readonly property var main: chosen[0] || ({ id: "fox", name: "Pip", icon: "fox", kind: "fox" })
    readonly property string mainName: name(main)
    function name(c) { return Config.s.friendNames[c.id] || (c.id === "fox" ? Config.s.pipName : c.name) || c.name }
    function rename(id, n) { var o = Config.copy(Config.s.friendNames); if (n.trim()) o[id] = n.trim(); else delete o[id]; Config.s.friendNames = o; if (id === "fox") Config.s.pipName = n.trim() || "Pip" }
    function isHere(id) { return chosen.some(c => c.id === id) }
    function toggle(id) { var l = chosen.map(c => c.id); if (l.includes(id)) { if (l.length > 1) l = l.filter(x => x !== id) } else l = l.concat([id]).slice(-4); Config.s.companions = l }
    function lead(id) { Config.s.companions = [id].concat(chosen.map(c => c.id).filter(x => x !== id)).slice(0, 4) }
    // something to say about this; a companion's own words come first. "%n" becomes the user's name
    function words(c, about) { var own = (c.lines || {})[about], a = own && (own.length > 2 || Math.random() < .7) ? own : Talk.lines[about] || own; if (!a) return ""; return a[Math.floor(Math.random() * a.length)].replace(/,? ?%n/, m => Config.s.heroName ? m.replace("%n", Config.s.heroName) : "") }
}
