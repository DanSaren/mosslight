pragma Singleton
import Quickshell
import QtQuick

// Timers, alarms and a stopwatch, for the Hourglass program, its place on the taskbar and the sandglass widget.
// They are kept in the journal, so a restart does not lose them.
Singleton {
    id: h
    readonly property bool awake: true
    property real now: Date.now()
    readonly property var timers: Journal.d.timers       // { id, name, len, end } in milliseconds; "left" instead of "end" while paused
    readonly property var alarms: Journal.d.alarms       // { id, name, h, m, days: [0..6, Sunday first], on }; no days: once
    readonly property var running: timers.filter(t => t.end)
    readonly property var next: running.slice().sort((a, b) => a.end - b.end)[0] || null
    function left(t) { return Math.max(0, t.end ? t.end - now : t.left) }
    function text(ms) { var s = Math.ceil(ms / 1000), hh = Math.floor(s / 3600), p = v => String(v).padStart(2, "0"); return (hh ? hh + ":" + p(Math.floor(s / 60) % 60) : Math.floor(s / 60)) + ":" + p(s % 60) }
    function start(minutes, name) { now = Date.now(); Journal.d.timers = timers.concat([{ id: String(now) + Math.floor(Math.random() * 99), name: name || "", len: minutes * 60000, end: now + minutes * 60000 }]); App.blip("open") }
    function edit(id, f) { now = Date.now(); Journal.d.timers = timers.map(t => t.id === id ? f(Object.assign({}, t)) : t) }
    function pause(id) { edit(id, t => { if (t.end) { t.left = t.end - now; delete t.end } else { t.end = now + t.left; delete t.left } return t }) }
    function longer(id, minutes) { edit(id, t => { if (t.end) t.end += minutes * 60000; else t.left += minutes * 60000; t.len += minutes * 60000; return t }) }
    function drop(id) { Journal.d.timers = timers.filter(t => t.id !== id) }
    Timer { interval: 250; repeat: true; running: h.running.length > 0 || h.watch.on; triggeredOnStart: true
        onTriggered: { h.now = Date.now(); var over = h.running.filter(t => t.end <= h.now); if (!over.length) return; Journal.d.timers = h.timers.filter(t => !over.includes(t)); over.forEach(t => h.call(t.name || "The sand has run out", h.now - t.end > 60000 ? "It ended while you were away." : "A timer of " + h.text(t.len) + " is done.")) } }

    // ---- alarms look at the clock once a minute
    SystemClock { id: clk; precision: SystemClock.Minutes; onDateChanged: h.look() }
    property string looked: ""
    function look() { var d = new Date(), key = d.toDateString() + d.getHours() + ":" + d.getMinutes(); if (key === looked) return; looked = key
        var due = alarms.filter(a => a.on && a.h === d.getHours() && a.m === d.getMinutes() && (!a.days.length || a.days.includes(d.getDay()))); if (!due.length) return
        due.forEach(a => call(a.name || "Good morning" + (Config.s.heroName ? ", " + Config.s.heroName : ""), "It is " + Qt.formatTime(d, Config.s.clock24 ? "HH:mm" : "h:mm AP") + "."))
        if (due.some(a => !a.days.length)) Journal.d.alarms = alarms.map(a => due.includes(a) && !a.days.length ? Object.assign({}, a, { on: false }) : a) }
    function setAlarm(a) { Journal.d.alarms = alarms.some(x => x.id === a.id) ? alarms.map(x => x.id === a.id ? a : x) : alarms.concat([a]) }
    function dropAlarm(id) { Journal.d.alarms = alarms.filter(a => a.id !== id) }
    readonly property var nextAlarm: { now; var best = null, d = clk.date; alarms.filter(a => a.on).forEach(a => { for (var i = 0; i < 8; i++) { var t = new Date(d.getFullYear(), d.getMonth(), d.getDate() + i, a.h, a.m); if (t <= d || (a.days.length && !a.days.includes(t.getDay()))) continue; if (!best || t < best.at) best = { at: t, alarm: a }; break } }); return best }

    // urgent, so that it stays on the screen and gets through "do not disturb"
    function call(title, body) { App.run(["notify-send", "-a", "Hourglass", "-u", "critical", title, body]); again.left = 3; again.restart(); App.pip("timer") }
    Timer { id: again; property int left: 0; interval: 1700; repeat: true; triggeredOnStart: true; onTriggered: { App.ring(); if (--left <= 0) stop() } }

    // ---- a stopwatch, until logout
    property var watch: ({ on: false, from: 0, sum: 0, laps: [] })
    readonly property real passed: watch.sum + (watch.on ? now - watch.from : 0)
    function toggleWatch() { now = Date.now(); watch = watch.on ? { on: false, from: 0, sum: watch.sum + now - watch.from, laps: watch.laps } : { on: true, from: now, sum: watch.sum, laps: watch.laps } }
    function lap() { now = Date.now(); watch = Object.assign({}, watch, { laps: [passed].concat(watch.laps) }) }
    function clearWatch() { watch = { on: false, from: 0, sum: 0, laps: [] } }
}
