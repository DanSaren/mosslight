import Quickshell
import QtQuick
import qs.core
import qs.kit

FocusScope { id: pw; focus: true
    property string ask: ""; property int sel: 0
    readonly property var acts: [["Lock", "lock", null], ["Log out", "door", ["labwc", "--exit"]], ["Sleep", "moon", ["systemctl", "suspend"]], ["Restart", "hourglass", ["systemctl", "reboot"]], ["Shut down", "power", ["systemctl", "poweroff"]]]
    function go(i) { var a = acts[i]; sel = i; if (Config.s.confirmPower && i !== 0 && i !== 2 && ask !== a[0]) { ask = a[0]; return } App.overlay = ""; if (a[2]) App.run(a[2]); else App.lock() }
    Keys.onRightPressed: sel = (sel + 1) % 5
    Keys.onLeftPressed: sel = (sel + 4) % 5
    Keys.onReturnPressed: go(sel)
    MouseArea { anchors.fill: parent; onClicked: App.overlay = "" }
    Image { visible: Theme.scene !== "pixel"; anchors.centerIn: parent; anchors.verticalCenterOffset: -10; width: 560; height: 560; sourceSize: Qt.size(560, 560); source: "file://" + Quickshell.shellDir + "/scene/sprites/runes.png"; opacity: .32 }
    Column { anchors.centerIn: parent; spacing: 26
        Title { anchors.horizontalCenter: parent.horizontalCenter; px: 4; text: pw.ask ? pw.ask + "?" : "Rest a while?" }
        Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: 26
            Repeater { model: pw.acts; Item { id: pb; required property var modelData; required property int index; width: 104; height: 128; readonly property bool on: pw.sel === index; focus: on
                Slot { size: 84; anchors.horizontalCenter: parent.horizontalCenter; name: pb.modelData[1]; glow: pb.on; pressed: pa.pressed }
                Label { y: 98; anchors.horizontalCenter: parent.horizontalCenter; text: pb.modelData[0]; strong: true; color: pw.ask === pb.modelData[0] ? Qt.lighter(Theme.danger, 1.3) : pb.on ? Theme.accent : Theme.text }
                MouseArea { id: pa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onEntered: pw.sel = pb.index; onClicked: pw.go(pb.index) } } } }
        Label { anchors.horizontalCenter: parent.horizontalCenter; faint: true; text: pw.ask ? "Unsaved work will be lost. Choose it again to confirm." : "Esc to keep exploring" } } }
