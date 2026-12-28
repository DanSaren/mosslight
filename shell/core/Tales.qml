pragma Singleton
import Quickshell
import QtQuick
import "tales.js" as T

// What goes on beside the work: expeditions and what they bring home, the garden, the bounties of the day.
// The words are in tales.js. Everything is kept in the journal.
Singleton {
    id: s
    readonly property bool awake: true
    readonly property var places: T.PLACES; readonly property var trinkets: T.TRINKETS; readonly property var rare: T.RARE; readonly property var tint: T.TINT; readonly property var plants: T.PLANTS
    function pick(a) { return a[Math.floor(Math.random() * a.length)] }
    function trinket(id) { return trinkets.find(t => t.id === id) || null }

    // ---- expeditions: one at a time, in real time, also while the computer is off
    property real now: Date.now()
    readonly property var trip: Journal.d.trip                 // { who, place, from, to }
    readonly property bool out: !!trip.who
    readonly property bool back: out && now >= trip.to
    readonly property real gone: out ? Math.max(0, Math.min(1, (now - trip.from) / Math.max(1, trip.to - trip.from))) : 0
    readonly property var goal: places.find(p => p.id === trip.place) || places[0]
    Timer { interval: 5000; repeat: true; triggeredOnStart: true; running: s.out && !s.back; onTriggered: s.now = Date.now() }
    onBackChanged: if (back) { App.blip("done"); App.notify(nameOf(trip.who) + " is back", "From " + goal.name.replace(/^The/, "the") + ", with something to show. Look under Expeditions.") }
    function nameOf(id) { var c = Registry.find(Registry.companions, id); return c ? Friends.name(c) : "Somebody" }
    function leave(who, place) { if (out) return; var p = places.find(q => q.id === place); now = Date.now(); Journal.d.trip = { who: who, place: place, from: now, to: now + p.minutes * 60000 }; App.blip("open") }
    function callBack() { Journal.d.trip = ({}) }
    // unpack: glints, perhaps a trinket, and the story
    function welcome() {
        if (!back) return null
        var p = goal, w = nameOf(trip.who), n = p.glints[0] + Math.floor(Math.random() * (p.glints[1] - p.glints[0] + 1)), found = null
        if (Math.random() < p.find) { var top = places.indexOf(p), r = Math.random() * (1 + top * .35), want = r > 2.1 ? 3 : r > 1.35 ? 2 : r > .62 ? 1 : 0, l = trinkets.filter(t => t.rare === want), fresh = l.filter(t => !Journal.d.trinkets[t.id]); found = pick(fresh.length && Math.random() < .75 ? fresh : l) }
        var story = [pick(T.ON_THE_WAY), pick(T.THERE[p.id])]; if (p.minutes > 60) story.splice(1, 0, pick(T.ON_THE_WAY.filter(x => x !== story[0]))); story.push(pick(T.HOME))
        var tale = { who: trip.who, place: p.id, at: Date.now(), glints: n, trinket: found ? found.id : "", story: story.map(x => x.replace(/%w/g, w)).join(" ") }
        if (found) { var o = Object.assign({}, Journal.d.trinkets); tale.first = !o[found.id]; o[found.id] = (o[found.id] || 0) + 1; Journal.d.trinkets = o }
        Journal.d.tales = [tale].concat(Journal.d.tales).slice(0, 30); Journal.d.trip = ({}); Journal.d.trips++; Journal.earn(n); Journal.gain(Math.round(p.minutes / 6)); App.blip("glint"); App.pip("back"); return tale
    }

    // ---- a chest a day, opened in the terminal
    function chest() {
        if (Journal.d.chest === today) return { open: false }
        Journal.d.chest = today; count("chests"); var n = 1 + Math.floor(Math.random() * 3) + (Math.random() < .1 ? 4 : 0), found = null, r = Math.random()
        if (r < .5) { var want = r < .02 ? 3 : r < .09 ? 2 : r < .24 ? 1 : 0, l = trinkets.filter(t => t.rare === want), fresh = l.filter(t => !Journal.d.trinkets[t.id]); found = pick(fresh.length && Math.random() < .75 ? fresh : l); var o = Object.assign({}, Journal.d.trinkets); o[found.id] = (o[found.id] || 0) + 1; Journal.d.trinkets = o }
        Journal.earn(n); App.blip("glint"); return { open: true, glints: n, name: found ? found.name : "", about: found ? found.about : "", rare: found ? found.rare : 0 }
    }

    // ---- the garden: grows with what gets done, and a little when it is watered
    readonly property var garden: Object.assign({ kind: 0, grow: 8, wet: "", blooms: 0 }, Journal.d.garden)
    readonly property var plant: plants[garden.kind % plants.length]
    readonly property bool blooming: garden.grow >= 100
    readonly property bool thirsty: garden.wet !== today
    readonly property string today: { clk.date; return new Date().toDateString() }
    SystemClock { id: clk; precision: SystemClock.Hours }
    function tend(o) { Journal.d.garden = Object.assign({}, garden, o) }
    function nourish(n) { if (blooming) return; var g = Math.min(100, garden.grow + n); tend({ grow: g }); if (g >= 100) App.pip("grow") }
    function water() { if (!thirsty) return false; tend({ wet: today, grow: Math.min(100, garden.grow + 14) }); count("waterings"); App.blip("pip"); return true }
    function harvest() { if (!blooming) return; var k = garden.kind; while (k === garden.kind) k = Math.floor(Math.random() * plants.length); tend({ kind: k, grow: 6, blooms: garden.blooms + 1 }); Journal.earn(3); Journal.gain(20); App.blip("glint") }
    Connections { target: Journal.d; property int q: -1; property int f: -1; function onQuestsDoneChanged() { if (q >= 0 && Journal.d.questsDone > q) s.nourish(12); q = Journal.d.questsDone } function onFocusDoneChanged() { if (f >= 0 && Journal.d.focusDone > f) s.nourish(22); f = Journal.d.focusDone } Component.onCompleted: { q = Journal.d.questsDone; f = Journal.d.focusDone } }

    // ---- three bounties a day, the same all day; progress is counted from the first look at the board
    readonly property var board: Journal.d.bounty              // { day, base, paid, more, full }
    function has(of) { return of === "opened" ? Object.values(Journal.d.uses).reduce((a, b) => a + b, 0) : Journal.d[of] !== undefined ? Journal.d[of] : (board.more || {})[of] || 0 }
    function count(what) { var m = Object.assign({}, board.more); m[what] = (m[what] || 0) + 1; Journal.d.bounty = Object.assign({}, board, { more: m }) }
    // drawn once and written down, so that they stay the same when an update brings new ones
    readonly property var bounties: { var l = board.day === today ? (board.ids || []).map(id => T.BOUNTIES.find(b => b.id === id)).filter(b => b) : []; return l.length === 3 ? l : draw() }
    function draw() { var seed = 7; for (var i = 0; i < today.length; i++) seed = (seed * 31 + today.charCodeAt(i)) % 99991
        var l = T.BOUNTIES.slice(), out = []; while (out.length < 3) { seed = (seed * 7919 + 13) % 99991; var b = l.splice(seed % l.length, 1)[0]; if (!out.some(x => x.of === b.of)) out.push(b) } return out }
    function done(b) { if (board.day !== today) return 0; return Math.max(0, Math.min(b.n, has(b.of) - ((board.base || {})[b.of] || 0))) }
    onTodayChanged: morning(); Component.onCompleted: morning()
    function morning() { if (board.day === today) return; var base = {}; T.BOUNTIES.forEach(b => base[b.of] = has(b.of)); Journal.d.bounty = Object.assign({}, board, { day: today, base: base, paid: [], ids: draw().map(b => b.id) }) }
    Timer { interval: 2500; repeat: true; running: true; onTriggered: if (s.board.day === s.today) s.bounties.forEach(b => { if (!(s.board.paid || []).includes(b.id) && s.done(b) >= b.n) s.pay(b) }) }
    function pay(b) { var paid = (board.paid || []).concat([b.id]), all = paid.length === 3; Journal.d.bounty = Object.assign({}, board, { paid: paid, full: (board.full || 0) + (all ? 1 : 0) }); Journal.earn(all ? 5 : 2); App.blip("done"); App.notify("Bounty paid: " + b.t, all ? "That was the last one for today. Five glints!" : "Two glints for you.") }
}
