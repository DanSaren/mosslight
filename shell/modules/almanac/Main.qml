import Quickshell
import QtQuick
import qs.core
import qs.kit
// The month at a glance.
Item { id: al; property int off: 0; SystemClock { id: c; precision: SystemClock.Hours; onDateChanged: al.now = new Date() }
    property var now: new Date(); readonly property var first: new Date(now.getFullYear(), now.getMonth() + off, 1); readonly property int lead: (first.getDay() + 6) % 7; readonly property int days: new Date(first.getFullYear(), first.getMonth() + 1, 0).getDate(); readonly property real cw: (width - 36) / 7; readonly property real ch: Math.max(16, (height - 84) / 6)
    Surface { role: "tip"; anchors.fill: parent; shadow: true }
    Text { x: 18; y: 12; text: Qt.formatDate(al.first, al.off ? "MMMM yyyy" : "MMMM"); color: Theme.accent; font { family: Theme.titleFont; pixelSize: Theme.fs + 5; weight: Font.Bold } }
    Row { anchors { right: parent.right; rightMargin: 12 } y: 9; z: 1; Btn { visible: al.off !== 0; flat: true; width: 28; height: 28; text: "•"; tip: "Today"; onClicked: al.off = 0 } Btn { flat: true; width: 28; height: 28; text: "‹"; onClicked: al.off-- } Btn { flat: true; width: 28; height: 28; text: "›"; onClicked: al.off++ } }
    Grid { x: 18; y: 46; columns: 7; Repeater { model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]; Label { required property string modelData; width: al.cw; horizontalAlignment: Text.AlignHCenter; faint: true; add: -3; text: modelData } }
        Repeater { model: 42; Item { id: d; required property int index; readonly property int n: index - al.lead + 1; readonly property bool on: n > 0 && n <= al.days; readonly property bool today: on && !al.off && n === al.now.getDate(); width: al.cw; height: al.ch; Rectangle { visible: d.today; anchors.centerIn: parent; width: Math.min(parent.width, parent.height) + 4; height: width; radius: Theme.block ? 0 : width / 2; color: Theme.accent } Label { anchors.centerIn: parent; text: d.on ? d.n : ""; strong: d.today; add: -1; color: d.today ? Theme.bg : d.index % 7 > 4 ? Theme.dim : Theme.text } } } } }
