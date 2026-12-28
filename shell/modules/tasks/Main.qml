import Quickshell
import Quickshell.Io
import QtQuick
import qs.core
import qs.kit

FloatingWindow {
    id: w
    property var ctx
    title: "Task Manager"; implicitWidth: 860; implicitHeight: 660; minimumSize: Qt.size(600, 420); color: Theme.bg
    onVisibleChanged: if (!visible) App.closed(ctx)
    property var d: null
    property var hc: []
    property var hm: []
    property string sort: "cpu"
    property bool desc: true
    property var pick: null
    property bool armed: false
    property string note: ""
    readonly property var rows: { if (!d) return []; var q = f.text.toLowerCase(), s = sort, k = desc ? -1 : 1
        return d.procs.filter(p => !q || p.name.toLowerCase().includes(q) || String(p.pid) === q).sort((a, b) => (a[s] < b[s] ? -1 : a[s] > b[s] ? 1 : a.pid - b.pid) * k) }
    function size(b) { var u = ["B", "KB", "MB", "GB", "TB"], i = 0; while (b >= 1024 && i < 4) { b /= 1024; i++ } return b.toFixed(i > 1 ? 1 : 0) + " " + u[i] }
    function up(s) { var h = Math.floor(s / 3600); return (h >= 24 ? Math.floor(h / 24) + "d " : "") + h % 24 + "h " + Math.floor(s % 3600 / 60) + "m" }
    function end(force) { if (!pick) return; k.command = [App.bin + "mosslight-stat", "kill", pick.pid, pick.start].map(String).concat(force ? ["--force"] : []); k.who = pick.name; k.running = true; armed = false }
    Process { running: true; command: [App.bin + "mosslight-monitor", "--procs"]; stdout: SplitParser { onRead: l => { try { var o = JSON.parse(l); w.hc = w.hc.concat([o.cpu / 100]).slice(-60); w.hm = w.hm.concat([o.memUsed / o.memTotal]).slice(-60); w.d = o } catch (e) {} } } }
    Process { id: k; property string who; stdout: StdioCollector { onStreamFinished: w.note = text.trim() === "ok" ? "Asked " + k.who + " to end" : text.trim() } }
    component Graph: Surface { role: "tip"; shadow: false; id: g; property string label; property string val; property string sub; property var h: []; property color c; height: 124
        onHChanged: cv.requestPaint(); onCChanged: cv.requestPaint()
        Canvas { id: cv; x: 6; y: 50; width: parent.width - 12; height: 66; onWidthChanged: requestPaint()
            onPaint: { var q = getContext("2d"), n = Math.floor(width / 60); q.clearRect(0, 0, width, height); q.fillStyle = Qt.alpha(Theme.edge, 0.25); for (var y = 0; y < 66; y += 16) q.fillRect(0, y, width, 1); q.fillStyle = g.c; if (!Theme.block) { var L = g.h.length; if (L > 1) { var X = i => width - (L - 1 - i) * width / 59, Y = i => 64 - g.h[i] * 60; q.beginPath(); q.moveTo(X(0), 66); q.lineTo(X(0), Y(0)); for (var i = 1; i < L; i++) { var m = (X(i - 1) + X(i)) / 2; q.bezierCurveTo(m, Y(i - 1), m, Y(i), X(i), Y(i)) } q.lineTo(width, 66); q.closePath(); var gr = q.createLinearGradient(0, 0, 0, 66); gr.addColorStop(0, Qt.alpha(g.c, .55)); gr.addColorStop(1, Qt.alpha(g.c, .06)); q.fillStyle = gr; q.fill(); q.strokeStyle = g.c; q.lineWidth = 2; q.beginPath(); q.moveTo(X(0), Y(0)); for (i = 1; i < L; i++) { m = (X(i - 1) + X(i)) / 2; q.bezierCurveTo(m, Y(i - 1), m, Y(i), X(i), Y(i)) } q.stroke() } } else for (var i = 0; i < g.h.length; i++) { var v = Math.max(1, Math.round(g.h[i] * 16)) * 4; q.fillRect(width - (g.h.length - i) * n, height - v, Math.max(1, n - 1), v) } } }
        Title { x: 14; y: 8; text: g.label; color: g.c }
        Text { anchors { right: parent.right; rightMargin: 14 } y: 9; text: g.val; color: Theme.text; font { family: Theme.font; pixelSize: Theme.fs + 4; bold: true } }
        Text { x: 14; y: 31; text: g.sub; color: Theme.dim; font { family: Theme.font; pixelSize: Theme.fs - 2 } } }
    Item { anchors { fill: parent; margins: 20 }
        MenuPopup { id: pop; z: 9; items: w.pick ? [{ t: "End " + w.pick.name, icon: "sword", off: !w.pick.mine, f: () => w.end(false) }, { t: "Force it to end", icon: "fireball", danger: true, off: !w.pick.mine, f: () => w.end(true) }, { line: true }, { t: "Copy name", icon: "copy", f: () => Quickshell.clipboardText = w.pick.name }, { t: "Copy process number", f: () => Quickshell.clipboardText = String(w.pick.pid) }] : [] }
        Row { id: top; spacing: 12
            Graph { width: (w.width - 52) / 2; label: "Processor"; val: w.d ? Math.round(w.d.cpu) + "%" : "-"; sub: w.d ? w.d.cores.length + " cores: " + w.d.cores.map(c => Math.round(c) + "%").join("  ") : "Reading..."; h: w.hc; c: Theme.accent }
            Graph { width: (w.width - 52) / 2; label: "Memory"; val: w.d ? w.size(w.d.memUsed) : "-"; sub: w.d ? "of " + w.size(w.d.memTotal) + ", swap " + w.size(w.d.swapUsed) : ""; h: w.hm; c: Theme.accent2 } }
        Text { id: info; y: 138; text: w.d ? "Disk " + w.size(w.d.diskUsed) + " of " + w.size(w.d.diskTotal) + "     Network down " + w.size(w.d.rx) + "/s, up " + w.size(w.d.tx) + "/s     Up " + w.up(w.d.uptime) : ""; color: Theme.dim; font { family: Theme.font; pixelSize: Theme.fs } }
        Field { id: f; y: 172; width: 260; height: 36; icon: "lens"; hint: "Find a process" }
        Row { y: 173; anchors.right: parent.right; spacing: 8
            Text { anchors.verticalCenter: parent.verticalCenter; text: w.note || (w.pick ? w.pick.name + " (" + w.pick.pid + ")" : "Select a process to end it"); color: Theme.dim; font { family: Theme.font; pixelSize: Theme.fs } textFormat: Text.PlainText }
            Btn { text: w.armed ? "Confirm end" : "End task"; danger: w.armed; enabled: !!w.pick && w.pick.mine; onClicked: w.armed ? w.end(false) : w.armed = true }
            Btn { visible: w.armed; text: "Force"; danger: true; onClicked: w.end(true) } }
        Row { id: head; y: 220; Repeater { model: [["name", "Name", 0], ["pid", "PID", 80], ["user", "User", 110], ["cpu", "CPU", 80], ["mem", "Memory", 100]]
            Rectangle { required property var modelData; width: modelData[2] || lv.width - 370; height: 30; color: "transparent"
                Text { x: 10; anchors.verticalCenter: parent.verticalCenter; text: modelData[1] + (w.sort === modelData[0] ? (w.desc ? " ↓" : " ↑") : ""); color: w.sort === modelData[0] ? Theme.accent : Theme.dim; font { family: Theme.font; pixelSize: Theme.fs } }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (w.sort === modelData[0]) w.desc = !w.desc; else { w.sort = modelData[0]; w.desc = modelData[0] === "cpu" || modelData[0] === "mem" } } } } } }
        Scroll { target: lv }
        ListView { id: lv; y: 254; width: parent.width - 16; height: parent.height - y; clip: true; boundsBehavior: Flickable.StopAtBounds; model: w.rows.length
            delegate: Rectangle { id: r; required property int index; readonly property var modelData: w.rows[index] || { pid: 0, name: "", user: "", cpu: 0, mem: 0, mine: false, start: 0 }; readonly property bool on: !!w.pick && w.pick.pid === modelData.pid; radius: Theme.r * .5; width: lv.width; height: 32; color: on ? Qt.alpha(Theme.accent, 0.25) : ra.containsMouse ? Theme.raised : index % 2 ? "transparent" : Qt.alpha(Theme.panel, .6)
                Row { anchors.verticalCenter: parent.verticalCenter; Repeater { model: [[r.modelData.name, lv.width - 370], [r.modelData.pid, 80], [r.modelData.user, 110], [r.modelData.cpu.toFixed(1) + "%", 80], [w.size(r.modelData.mem), 100]]
                    Text { required property var modelData; width: modelData[1]; leftPadding: 10; elide: Text.ElideRight; text: modelData[0]; color: r.modelData.mine ? Theme.text : Theme.dim; font { family: Theme.font; pixelSize: Theme.fs } textFormat: Text.PlainText } } }
                MouseArea { id: ra; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: m => { w.pick = r.modelData; w.armed = false; w.note = ""; if (m.button === Qt.RightButton) { var q = mapToItem(pop, m.x, m.y); pop.show(q.x, q.y) } } } } } }
}
