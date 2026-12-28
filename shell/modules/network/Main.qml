import Quickshell.Io
import QtQuick
import qs.core
import qs.kit

Item { id: n; property var bar; width: 26; height: 26; property string name: ""; property string kind: ""
    Icon { anchors.centerIn: parent; size: 26; name: n.name ? "net" : "nonet" }
    Process { id: nm; running: true; command: ["nmcli", "-t", "-f", "NAME,TYPE", "connection", "show", "--active"]; stdout: StdioCollector { onStreamFinished: { var l = text.split("\n").filter(x => x && !/:loopback$/.test(x)); n.name = l.length ? l[0].replace(/:[^:]*$/, "") : ""; n.kind = l.length ? l[0].split(":").pop() : "" } } }
    // told about changes instead of asking again and again
    Process { running: true; command: ["setpriv", "--pdeathsig", "TERM", "--", "nmcli", "monitor"]; stdout: SplitParser { onRead: soon.restart() } }
    Timer { id: soon; interval: 600; onTriggered: nm.running = true }
    MouseArea { id: a; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: App.settings("Network") }
    HoverTip { over: a.containsMouse; title: n.name ? n.name : "Not connected"; text: /wireless/.test(n.kind) ? "Wi-Fi" : /ethernet/.test(n.kind) ? "Cable" : n.kind }
}
