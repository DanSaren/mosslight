import Quickshell
import Quickshell.Io
import QtQuick
import qs.core
import qs.kit

Column { property var w; id: kc; spacing: 8; property var all: []
    function nm(id) { var f = all.find(x => x[0] === id); return f ? f[1] : id }
    Process { running: true; command: [App.bin + "mosslight-apply", "--layouts"]; stdout: StdioCollector { onStreamFinished: kc.all = JSON.parse(text) } }
    Heading { width: parent.width; text: "Your layouts"; note: "The first one is used at login" }
Plate { width: parent.width
    Flow { width: parent.width; spacing: 6; Repeater { model: w.s.layouts; Btn { required property string modelData; text: kc.nm(modelData) + (w.s.layouts.length > 1 ? "   ✕" : ""); tip: w.s.layouts.length > 1 ? "Click to remove" : ""; on: true; onClicked: if (w.s.layouts.length > 1) w.s.layouts = w.s.layouts.filter(x => x !== modelData) } } }
    Field { id: kf; width: 320; height: 36; icon: "lens"; hint: w.s.layouts.length < 4 ? "Add a layout: type a language" : "Four layouts is the most allowed"; enabled: w.s.layouts.length < 4 }
    Item { visible: kf.text !== "" && w.s.layouts.length < 4; width: 420; height: 150; Scroll { target: kl }
    ListView { id: kl; width: 405; height: 150; boundsBehavior: Flickable.StopAtBounds; clip: true; model: kf.text ? kc.all.filter(x => (x[1] + " " + x[0]).toLowerCase().includes(kf.text.toLowerCase()) && !w.s.layouts.includes(x[0])) : []
        delegate: Rectangle { required property var modelData; width: kl.width; height: 28; color: ka.containsMouse ? Theme.raised : Theme.panel; Label { x: 10; anchors.verticalCenter: parent.verticalCenter; text: modelData[1] } MouseArea { id: ka; anchors.fill: parent; hoverEnabled: true; onClicked: { w.s.layouts = w.s.layouts.concat([modelData[0]]); kf.text = "" } } } } }
    Field { width: 320; height: 36; hint: "Try your typing here" } } }
