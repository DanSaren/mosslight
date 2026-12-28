pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
// The settings, as data: modules/settings/pages.json plus whatever each module declares. Used by Settings and by search.
Singleton {
    id: g
    property var pages: ({})          // name: { icon, hint, view, keys, words, rows }
    property var categories: []       // [{ name, pages: [names] }]
    FileView { id: f; path: Quickshell.shellDir + "/modules/settings/pages.json"; blockLoading: true }
    Component.onCompleted: {
        var d = JSON.parse(f.text()), p = d.pages, extra = []
        Registry.modules.forEach(m => { if (!m.settings || !m.settings.length) return; var n = m.settingsPage || m.name
            if (!p[n]) { p[n] = { icon: m.icon, hint: m.hint, rows: [] }; extra.push(n) } p[n].rows = (p[n].rows || []).concat(m.settings.map((r, i) => i || r.g || m.name === n ? r : Object.assign({ g: m.name }, r))) })
        if (extra.length) d.categories.push({ name: "Modules' own", pages: extra })
        pages = p; categories = d.categories
    }
    function keys(name) { var p = pages[name]; return !p ? [] : (p.keys || []).concat((p.rows || []).map(r => r.k)) }
    // every word typed has to appear in the label, hint, choices, page name or page keywords
    function search(q) {
        var w = q.toLowerCase().split(/\s+/).filter(x => x), out = []; if (!w.length) return out
        categories.forEach(c => c.pages.forEach(n => { var p = pages[n]; if (!p) return
            var about = (n + " " + (p.hint || "") + " " + (p.words || "")).toLowerCase()
            if (w.every(x => about.includes(x))) out.push({ page: n, icon: p.icon, title: n, hint: p.hint || "", rank: n.toLowerCase().startsWith(w[0]) ? 0 : 2 });
            (p.rows || []).forEach(r => { if (r.if && !Config.s[r.if]) return; var t = (r.t + " " + (r.h || "") + " " + (r.words || "") + " " + (r.c ? r.c.map(x => x[1]).join(" ") : "") + " " + n).toLowerCase(); if (w.every(x => t.includes(x))) out.push({ page: n, icon: p.icon, title: r.t, hint: n + (r.h ? "  ·  " + r.h : ""), row: r, rank: r.t.toLowerCase().includes(w[0]) ? 1 : 3 }) }) }))
        return out.sort((a, b) => a.rank - b.rank)
    }
}
