import Quickshell
import Quickshell.Io
import QtQuick
import qs.core
import qs.kit

Column { property var w; id: nc; spacing: 8; property var conns: []; property var aps: []; property string wifi: ""; property bool hw: false; property var join: null; property string msg: ""
    function split(l) { return l.replace(/\\:/g, "\u0001").split(":").map(x => x.replace(/\u0001/g, ":").replace(/\\\\/g, "\\")) }
    function rows(t) { return t.split("\n").filter(x => x).map(split) }
    function act(a, m) { if (na.running) return; msg = m; na.command = ["nmcli"].concat(a); na.running = true }
    function refresh() { n1.running = true; n2.running = true }
    Component.onCompleted: refresh()
    Timer { interval: 10000; running: true; repeat: true; onTriggered: nc.refresh() }
    Process { id: n1; command: ["nmcli", "-t", "-f", "UUID,NAME,TYPE,ACTIVE,AUTOCONNECT", "connection", "show"]; stdout: StdioCollector { onStreamFinished: nc.conns = nc.rows(text).filter(c => c[2] !== "loopback") } }
    Process { id: n2; command: ["nmcli", "-t", "-f", "WIFI-HW,WIFI", "radio"]; stdout: StdioCollector { onStreamFinished: { var r = nc.rows(text)[0] || []; nc.hw = r[0] === "enabled"; nc.wifi = r[1] || ""; if (nc.hw && nc.wifi === "enabled") n3.running = true; else nc.aps = [] } } }
    Process { id: n3; command: ["nmcli", "-t", "-f", "SSID,SIGNAL,SECURITY,IN-USE", "device", "wifi", "list"]; stdout: StdioCollector { onStreamFinished: { var seen = {}; nc.aps = nc.rows(text).filter(a => a[0] && !seen[a[0]] && (seen[a[0]] = 1)) } } }
    Process { id: na; stderr: StdioCollector { id: ne } onExited: c => { nc.msg = c ? (ne.text.trim().split("\n").pop() || "That did not work") : "Done"; nc.refresh() } }
    Process { id: nj; stdinEnabled: true; stdout: StdioCollector { onStreamFinished: { nc.msg = text.trim(); nc.refresh() } } }
    Hint { visible: nc.msg !== ""; text: nc.msg; color: Theme.accent; width: parent.width }
    Heading { width: parent.width; text: "Connections" }
Plate { width: parent.width
    Repeater { model: nc.conns; Row { id: cr; required property var modelData; spacing: 8; readonly property bool up: modelData[3] === "yes"
        Icon { name: cr.up ? "net" : "nonet"; size: 22; anchors.verticalCenter: parent.verticalCenter } Label { width: Math.max(90, w.wide - 440); elide: Text.ElideRight; text: cr.modelData[1]; anchors.verticalCenter: parent.verticalCenter }
        Btn { text: cr.up ? "Disconnect" : "Connect"; onClicked: nc.act(["connection", cr.up ? "down" : "up", "uuid", cr.modelData[0]], cr.up ? "Disconnecting..." : "Connecting...") }
        Btn { text: "Automatic"; on: cr.modelData[4] === "yes"; onClicked: nc.act(["connection", "modify", "uuid", cr.modelData[0], "connection.autoconnect", on ? "no" : "yes"], "Saving...") }
        Btn { text: "Address and DNS"; onClicked: App.terminal(["nmtui-edit", cr.modelData[1]]) } } }
    }
Item { width: 1; height: 6 }
Heading { width: parent.width; text: "Wi-Fi" }
Plate { width: parent.width; Hint { width: parent.width; visible: !nc.hw; text: "This computer has no Wi-Fi adapter. A virtual machine normally uses its host's connection." }
    Check { visible: nc.hw; text: "Wi-Fi"; on: nc.wifi === "enabled"; onToggled: v => nc.act(["radio", "wifi", v ? "on" : "off"], "Switching...") }
    Repeater { model: nc.aps; Row { id: ap; required property var modelData; spacing: 8; readonly property bool sec: !!modelData[2] && modelData[2] !== "--"
        Label { width: 240; elide: Text.ElideRight; text: ap.modelData[0] + "   " + ap.modelData[1] + "%"; anchors.verticalCenter: parent.verticalCenter }
        Btn { text: ap.modelData[3] === "*" ? "Connected" : ap.sec ? "Join..." : "Join (open)"; on: ap.modelData[3] === "*"; enabled: !nj.running; onClicked: { var known = nc.conns.find(c => c[1] === ap.modelData[0]); if (on) return; if (known) nc.act(["connection", "up", "uuid", known[0]], "Connecting..."); else { nc.join = ap.modelData; if (!ap.sec) go.clicked() } } } } }
    Row { visible: !!nc.join; spacing: 8; Field { id: pw; width: 260; hint: "Password for " + (nc.join ? nc.join[0] : ""); input.echoMode: TextInput.Password; onAccepted: go.clicked() }
        Btn { id: go; text: "Connect"; onClicked: { nc.msg = "Connecting..."; nj.command = [App.bin + "mosslight-wifi", nc.join[0], nc.join[2] === "--" ? "" : nc.join[2]]; nj.running = true; nj.write(pw.text + "\n"); pw.text = ""; nc.join = null } } } }
}
