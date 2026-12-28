import Quickshell
import Quickshell.Io
import QtQuick
import qs.core
import qs.kit

Column { property var w; id: dt; spacing: 10; property string zone: ""; property bool ntp: false; property var zones: []; property string msg: ""
    Process { id: td; running: true; command: ["timedatectl", "show"]; stdout: StdioCollector { onStreamFinished: { dt.zone = (text.match(/Timezone=(.*)/) || ["", ""])[1]; dt.ntp = /NTP=yes/.test(text) } } } Process { running: true; command: ["timedatectl", "list-timezones"]; stdout: StdioCollector { onStreamFinished: dt.zones = text.split("\n").filter(x => x) } }
    Process { id: ts; stderr: StdioCollector { id: te } onExited: c => { dt.msg = c ? te.text.trim() || "That was not allowed" : ""; td.running = true } } SystemClock { id: tc; precision: SystemClock.Seconds }
    Plate { width: parent.width; pad: 24; spacing: 2
    Text { text: Qt.formatDateTime(tc.date, "HH:mm:ss"); color: Theme.accent; font { family: Theme.titleFont; pixelSize: 52; weight: Font.Bold } }
    Label { text: Qt.formatDateTime(tc.date, "dddd d MMMM yyyy") + "   ·   " + dt.zone.replace(/_/g, " "); faint: true } }
Item { width: 1; height: 4 }
Heading { width: parent.width; text: "Where the time comes from" }
Plate { width: parent.width; Hint { visible: dt.msg !== ""; text: dt.msg; color: Theme.alarm; width: parent.width }
    Check { width: parent.width; text: "Set the time from the internet"; on: dt.ntp; onToggled: v => { ts.command = ["timedatectl", "set-ntp", v ? "true" : "false"]; ts.running = true } }
    Field { id: zq; width: Math.min(340, parent.width); height: 36; icon: "lens"; hint: "Change time zone: type a city" }
    Flow { width: parent.width; spacing: 6; visible: zq.text.length > 1; Repeater { model: zq.text.length > 1 ? dt.zones.filter(z => z.toLowerCase().replace(/_/g, " ").includes(zq.text.toLowerCase())).slice(0, 12) : []; Btn { required property string modelData; text: modelData.replace(/_/g, " "); on: dt.zone === modelData; onClicked: { ts.command = ["timedatectl", "set-timezone", modelData]; ts.running = true; zq.text = "" } } } } }
}
