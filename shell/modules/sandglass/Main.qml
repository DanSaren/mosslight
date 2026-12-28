import QtQuick
import qs.core
import qs.kit
// The timer that ends next, or a few to start.
Item { id: g; implicitWidth: 260; implicitHeight: 104; readonly property var t: Hours.next || Hours.timers[0] || null
    Surface { role: "tip"; anchors.fill: parent; shadow: true } Item { x: 14; y: 14; width: 76; height: 76; Icon { size: 76; name: "hourglass"; rotation: Hours.next ? (Hours.now / 1000 % 6 < .5 ? Hours.now / 500 % 1 * 180 : 0) : 0 } TapHandler { onTapped: App.launch("hours") } HoverHandler { cursorShape: Qt.PointingHandCursor } }
    Column { visible: !!g.t; x: 102; y: 16; width: 150; Text { text: g.t ? Hours.text(Hours.left(g.t)) : ""; color: Theme.accent; font { family: Theme.titleFont; pixelSize: 32; weight: Font.Bold; features: ({ tnum: 1 }) } } Label { width: 150; elide: Text.ElideRight; faint: true; add: -1; text: g.t ? g.t.name || "until the sand runs out" : "" } }
    Column { visible: !g.t; x: 102; y: 16; spacing: 8; Label { text: "Turn the glass"; strong: true } Row { z: 1; spacing: 5; Repeater { model: [3, 10, 25]; Btn { required property int modelData; width: 44; text: modelData + "m"; onClicked: Hours.start(modelData) } } } } }
