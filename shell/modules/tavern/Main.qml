import Quickshell
import QtQuick
import qs.core
import qs.kit
// Three small games. The first time you win each one on a day pays two glints.
FloatingWindow {
    id: w
    property var ctx
    title: "The Tavern"; implicitWidth: 720; implicitHeight: 740; minimumSize: Qt.size(640, 660); color: Theme.bg
    onVisibleChanged: if (!visible) App.closed(ctx)
    property string game: "sweep"; property string say: ""; property int moves: 0; property bool over: false
    readonly property var games: [["sweep", "Dungeon sweep", "fireball", "Open every safe tile. The numbers count the traps around it; right-click marks one."], ["pairs", "Runes in pairs", "runes", "Turn two at a time and find what belongs together."], ["lamps", "Light the lanterns", "lantern", "A lantern takes its neighbours along. Light them all."]]
    readonly property var now: games.find(g => g[0] === game)
    readonly property string day: new Date().toDateString()
    function won(score) { if (over) return; over = true; Journal.d.gamesWon++; var b = Object.assign({}, Journal.d.best), first = b[game + "Day"] !== day, record = !b[game] || score < b[game]; if (record) b[game] = score; b[game + "Day"] = day; Journal.d.best = b; if (first) Journal.earn(2); else Journal.gain(5); App.blip("done"); App.pip("quest"); sp.go(26); say = (first ? "Well played! Two glints. " : "Well played! ") + (record ? "Your best yet." : "Your best is " + b[game] + ".") }
    function lost(t) { over = true; App.blip("close"); say = t }
    function fresh() { moves = 0; over = false; say = ""; board.item.deal() }
    onGameChanged: { moves = 0; over = false; say = "" }
    Item { anchors { fill: parent; margins: 20 }
        Slot { size: 52; name: w.now[2]; glow: true } Title { x: 68; y: 3; px: 3; text: w.now[1] } Label { x: 68; y: 32; width: parent.width - 220; faint: true; add: -1; wrapMode: Text.Wrap; text: w.now[3] }
        Btn { anchors.right: parent.right; y: 8; height: 38; icon: "dice"; text: "Deal again"; on: w.over; onClicked: w.fresh() }
        Row { y: 74; spacing: 6; Repeater { model: w.games; Btn { required property var modelData; icon: modelData[2]; text: modelData[1]; on: w.game === modelData[0]; onClicked: w.game = modelData[0] } } }
        Loader { id: board; y: 122; width: parent.width; height: parent.height - 122 - 34; sourceComponent: ({ sweep: sweep, pairs: pairs, lamps: lamps })[w.game]; onLoaded: item.deal() }
        Burst { id: sp; anchors.fill: board; reach: 220 }
        Label { anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter } strong: w.over; color: w.over ? Theme.accent : Theme.dim; text: w.say || w.moves + (w.moves === 1 ? " move" : " moves") + (Journal.d.best[w.game] ? "   ·   best " + Journal.d.best[w.game] : "") } }

    Component { id: sweep; Item { id: sw; readonly property int nx: 11; readonly property int ny: 9; readonly property int traps: 15; property var cells: []; property bool laid: false; readonly property int sz: Math.floor(Math.min(width / nx, height / ny))
        function deal() { laid = false; var c = []; for (var i = 0; i < nx * ny; i++) c.push({ trap: false, open: false, mark: false, n: 0 }); cells = c }
        function near(i) { var x = i % nx, y = Math.floor(i / nx), o = []; for (var b = -1; b < 2; b++) for (var a = -1; a < 2; a++) if ((a || b) && x + a >= 0 && x + a < nx && y + b >= 0 && y + b < ny) o.push((y + b) * nx + x + a); return o }
        // the first tile is always safe, and so is everything around it
        function lay(c, at) { var no = near(at).concat([at]), k = 0; while (k < traps) { var i = Math.floor(Math.random() * c.length); if (c[i].trap || no.includes(i)) continue; c[i].trap = true; k++ } c.forEach((q, i) => q.n = near(i).filter(j => c[j].trap).length); laid = true }
        function open(i) { if (w.over) return; var c = cells.map(q => Object.assign({}, q)); if (c[i].mark) return; if (!laid) lay(c, i); if (c[i].open) { if (near(i).filter(j => c[j].mark).length !== c[i].n) return; var hit = near(i).filter(j => !c[j].open && !c[j].mark); hit.forEach(j => flood(c, j)) } else flood(c, i); w.moves++; cells = c
            if (c.some(q => q.open && q.trap)) { cells = c.map(q => q.trap ? Object.assign({}, q, { open: true }) : q); w.lost("A trap! The dungeon wins this round.") } else if (c.every(q => q.open || q.trap)) w.won(w.moves) }
        function flood(c, i) { var l = [i]; while (l.length) { var j = l.pop(); if (c[j].open || c[j].mark) continue; c[j].open = true; if (!c[j].n && !c[j].trap) l = l.concat(near(j)) } }
        function mark(i) { if (w.over || cells[i].open) return; var c = cells.slice(); c[i] = Object.assign({}, c[i], { mark: !c[i].mark }); cells = c }
        Grid { anchors.centerIn: parent; columns: sw.nx; Repeater { model: sw.nx * sw.ny; Item { id: tl; required property int index; readonly property var c: sw.cells[index] || ({}); width: sw.sz; height: sw.sz
            Surface { visible: !tl.c.open; anchors { fill: parent; margins: 1 } role: "btn"; shadow: false; look: tm.containsMouse && !w.over ? "hover" : "" } Rectangle { visible: !!tl.c.open; anchors { fill: parent; margins: 1 } color: tl.c.trap ? Qt.alpha(Theme.danger, .35) : Qt.alpha(Theme.panel, .7); border { width: 1; color: Qt.alpha(Theme.edge, .25) } }
            Icon { visible: tl.c.mark && !tl.c.open || tl.c.open && tl.c.trap; anchors.centerIn: parent; size: Math.round(sw.sz * .66); name: tl.c.open ? "fireball" : "banner" } Label { visible: tl.c.open && !tl.c.trap && tl.c.n > 0; anchors.centerIn: parent; strong: true; add: 5; text: tl.c.n || ""; color: ["", "#6fb4ff", "#7fd68a", "#ff8f7a", "#c79bff", "#ffb35c", "#6fe0d8", "#ff7fbf", "#ffffff"][tl.c.n || 0] }
            MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; cursorShape: Qt.PointingHandCursor; onClicked: m => m.button === Qt.RightButton ? sw.mark(tl.index) : sw.open(tl.index) } } } } } }

    Component { id: pairs; Item { id: pa; readonly property int nx: 6; readonly property int ny: 4; property var cards: []; property var up: []; property var found: []; readonly property int sz: Math.floor(Math.min(width / nx, height / ny)) - 6
        function deal() { back.stop(); var l = ["sword", "potion", "crown", "moon", "leaf", "crystal", "key", "dragon", "mushroom", "book", "bell", "heart", "compass", "lantern", "star", "rose", "wave", "dice"].filter(n => Registry.hasIcon(Theme.icons, n)).sort(() => Math.random() - .5).slice(0, nx * ny / 2); cards = l.concat(l).map(n => [Math.random(), n]).sort((a, b) => a[0] - b[0]).map(x => x[1]); up = []; found = [] }
        function turn(i) { if (w.over || back.running || up.includes(i) || found.includes(i)) return; up = up.concat([i]); if (up.length < 2) return; w.moves++; if (cards[up[0]] === cards[up[1]]) { found = found.concat(up); up = []; App.blip("glint"); if (found.length === cards.length) w.won(w.moves) } else back.restart() }
        Timer { id: back; interval: 850; onTriggered: pa.up = [] }
        Grid { anchors.centerIn: parent; columns: pa.nx; spacing: 6; Repeater { model: pa.cards; Item { id: cd; required property string modelData; required property int index; readonly property bool face: pa.up.includes(index) || pa.found.includes(index); property real turn: face ? 1 : 0; Behavior on turn { NumberAnimation { duration: Theme.ms * 1.3 } } width: pa.sz; height: pa.sz
            Item { anchors.centerIn: parent; height: parent.height; width: parent.width * Math.abs(cd.turn * 2 - 1); clip: true; Surface { anchors.fill: parent; role: cd.turn > .5 ? "slot" : "btn"; shadow: false; look: cd.turn <= .5 && cm.containsMouse ? "hover" : "" } Icon { anchors.centerIn: parent; size: Math.round(pa.sz * .62); name: cd.turn > .5 ? cd.modelData : "runes"; opacity: cd.turn > .5 ? 1 : .28 } } Rectangle { visible: pa.found.includes(cd.index); anchors.fill: parent; radius: Theme.r; color: Qt.alpha(Theme.accent2, .16); border { width: 2; color: Theme.accent2 } }
            MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pa.turn(cd.index) } } } } } }

    Component { id: lamps; Item { id: la; readonly property int n: 5; property var lit: []; readonly property int sz: Math.floor(Math.min(width, height) / n) - 8
        function flip(l, i) { var x = i % n, y = Math.floor(i / n); [[0, 0], [1, 0], [-1, 0], [0, 1], [0, -1]].forEach(d => { var a = x + d[0], b = y + d[1]; if (a >= 0 && a < n && b >= 0 && b < n) l[b * n + a] = !l[b * n + a] }); return l }
        // made by going backwards from the solution, so there always is one
        function deal() { var l = Array(n * n).fill(true); for (var k = 0; k < 9; k++) l = flip(l, Math.floor(Math.random() * n * n)); if (l.every(x => x)) l = flip(l, 12); lit = l }
        function press(i) { if (w.over) return; lit = flip(lit.slice(), i); w.moves++; App.blip("pip"); if (lit.every(x => x)) w.won(w.moves) }
        Grid { anchors.centerIn: parent; columns: la.n; spacing: 8; Repeater { model: la.n * la.n; Item { id: lp; required property int index; readonly property bool on: !!la.lit[index]; width: la.sz; height: la.sz; Image { visible: lp.on; anchors.centerIn: parent; width: la.sz * 1.7; height: width; source: "file://" + Quickshell.shellDir + "/scene/sprites/warm.png"; opacity: .7 } Surface { anchors.fill: parent; role: "slot"; shadow: false; line: lm.containsMouse ? Theme.accent : Theme.edge } Icon { anchors.centerIn: parent; size: Math.round(la.sz * .74); name: "lantern"; opacity: lp.on ? 1 : .22; scale: lm.pressed ? .9 : 1; Behavior on opacity { NumberAnimation { duration: Theme.ms } } } MouseArea { id: lm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: la.press(lp.index) } } } } } }
}
