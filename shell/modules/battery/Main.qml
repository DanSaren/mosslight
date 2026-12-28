import Quickshell.Io
import Quickshell.Services.UPower
import QtQuick
import qs.core
import qs.kit
// Charge and brightness, on computers that have them; elsewhere it stays out of sight.
Item { id: b; property var bar; readonly property var d: UPower.displayDevice; property bool shown: !!d && d.isPresent && d.isLaptopBattery; width: r.width; height: 26
    readonly property int pct: d ? Math.round(d.percentage * 100) : 0; readonly property bool filling: !!d && (d.state === UPowerDeviceState.Charging || d.state === UPowerDeviceState.FullyCharged)
    function span(s) { var h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60; return s > 0 ? (h ? h + " h " : "") + m + " min" : "" }
    // a word in time, once for each step down
    property int warned: 100
    onPctChanged: { if (filling || !shown) { warned = 100; return } var at = pct <= 7 ? 7 : pct <= 15 ? 15 : 100; if (at < warned) { App.run(["notify-send", "-a", "Battery", "-u", at === 7 ? "critical" : "normal", pct + "% left", at === 7 ? "Find a socket now, or save your work." : "Time to look for a socket."]); App.pip("battery") } warned = Math.min(warned, at) }
    onFillingChanged: warned = 100
    Row { id: r; spacing: 4; anchors.verticalCenter: parent.verticalCenter
        Item { width: 24; height: 24; Icon { size: 24; name: "battery"; opacity: b.pct <= 15 && !b.filling ? .5 : 1 } Icon { visible: b.filling; x: 10; y: 8; size: 16; name: "bolt" } }
        Label { anchors.verticalCenter: parent.verticalCenter; strong: true; color: b.pct <= 15 && !b.filling ? Theme.alarm : Theme.text; text: b.pct + "%" } }
    property int light: -1
    Process { id: bl; running: b.shown; command: ["brightnessctl", "-m"]; stdout: StdioCollector { onStreamFinished: { var m = text.match(/,(\d+)%/); if (m) b.light = +m[1] } } }
    function shine(v) { light = Math.max(3, Math.min(100, v)); App.run(["brightnessctl", "-q", "set", light + "%"]) }
    MouseArea { id: a; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onEntered: bl.running = true; onWheel: w => { if (b.light >= 0) b.shine(b.light + (w.angleDelta.y > 0 ? 5 : -5)) }
        onClicked: { var q = b.bar.onScreen(b, 0, 0); App.menu(q.x, q.y, [b.light >= 0 ? { t: "Brightness", icon: "sun", row: [10, 30, 50, 75, 100].map(p => ({ t: String(p), f: () => b.shine(p) })) } : null, { t: "Performance settings", icon: "gear", f: () => App.settings("Performance") }, { t: "Lock and power settings", icon: "lock", f: () => App.settings("Lock and power") }]) } }
    HoverTip { over: a.containsMouse; title: b.pct + "%" + (b.filling ? ", charging" : ""); text: (b.d ? b.filling ? (b.d.timeToFull > 0 ? "Full in " + b.span(b.d.timeToFull) : "Plugged in") : b.d.timeToEmpty > 0 ? b.span(b.d.timeToEmpty) + " left" : "" : "") + (b.light >= 0 ? "\nBrightness " + b.light + "%. Scroll to change" : "") } }
