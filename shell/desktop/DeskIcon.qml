import QtQuick
import Quickshell
import qs.core
import qs.kit
Item {
    id: r
    property var item; property var desk
    readonly property bool on: !!desk.sel[item.key]; readonly property bool target: desk.hoverDrop === item.key
    readonly property var place: desk.places[item.key] || [0, 0]
    width: desk.cw; height: desk.ch; z: 3
    x: desk.padL + place[0] * desk.cw; y: desk.padT + place[1] * desk.ch
    Behavior on x { enabled: r.settled; NumberAnimation { duration: Theme.ms * 1.4; easing.type: Easing.OutBack } }
    Behavior on y { enabled: r.settled; NumberAnimation { duration: Theme.ms * 1.4; easing.type: Easing.OutBack } }
    property bool settled: false
    Component.onCompleted: Qt.callLater(() => settled = true)
    opacity: drag.active || (Files.clip.cut && Files.clip.paths.includes(item.path)) ? .45 : 1
    Accessible.role: Accessible.Button; Accessible.name: item.name
    Rectangle { anchors { fill: parent; margins: 2 } radius: Theme.r; color: Qt.alpha(Theme.spell, r.target ? .4 : r.on ? .24 : 0); border { width: r.on || r.target ? 1 : 0; color: Theme.spell } }
    Item { id: ring; property real t: 1; visible: t < 1; anchors.centerIn: slot; width: r.desk.size * (1.15 + t * 1.15); height: width; opacity: Math.min(1, t * 6) * (1 - t * t)
        NumberAnimation { id: cast; target: ring; property: "t"; from: 0; to: 1; duration: 760; easing.type: Easing.OutCubic }
        Image { anchors.centerIn: parent; width: parent.width * 1.5; height: width; sourceSize: Qt.size(160, 160); source: ring.visible ? Quickshell.shellDir + "/scene/sprites/" + Theme.school.glow + ".png" : "" }
        Repeater { model: ring.visible ? 3 : 0; Image { anchors.fill: parent; sourceSize: Qt.size(160, 160); source: Quickshell.shellDir + "/scene/sprites/runes.png"; rotation: ring.t * 80 } } }   // thrice: the lines are thin
    Burst { id: sparks; anchors.fill: slot; reach: r.desk.size * .95 }
    Slot { id: slot; size: r.desk.size; anchors.horizontalCenter: parent.horizontalCenter; y: 6; name: r.item.icon || "app"; img: r.item.img || ""; glow: h.containsMouse || r.on; pressed: h.pressed }
    Image { visible: status === Image.Ready; anchors { fill: slot; margins: 5 } asynchronous: true; fillMode: Image.PreserveAspectCrop; clip: true; sourceSize: Qt.size(96, 96); source: r.item.icon === "image" && r.item.size < 2e7 ? App.fileUrl(r.item.path) : "" }
    Text { visible: r.desk.renaming !== r.item.key; text: r.item.name; width: parent.width - 6; anchors.horizontalCenter: parent.horizontalCenter; y: r.desk.size + 9; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; lineHeight: .86; color: "#ffffff"; style: Text.Outline; styleColor: "#101018"; font { family: Theme.font; pixelSize: Theme.fs - 1; weight: Font.DemiBold } textFormat: Text.PlainText }
    MouseArea { id: h; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton
        property point from; property bool was
        onPressed: m => { App.closePopup(); r.desk.forceActiveFocus(); r.desk.renaming = ""; from = Qt.point(m.x, m.y); was = r.on; r.desk.pick(r.item.key, m.modifiers); if (m.button === Qt.RightButton) { var q = mapToItem(null, m.x, m.y); r.desk.iconMenu(r.item, q.x, q.y) } }
        onClicked: m => { if (m.button === Qt.LeftButton && was && r.desk.picked.length > 1 && !(m.modifiers & (Qt.ControlModifier | Qt.ShiftModifier))) { r.desk.sel = ({}); r.desk.pick(r.item.key, 0) } }
        onPositionChanged: m => { if (pressedButtons & Qt.LeftButton && !drag.active && Math.abs(m.x - from.x) + Math.abs(m.y - from.y) > 8) lift.start(from) }
        onDoubleClicked: m => { if (m.button !== Qt.LeftButton) return; if (Theme.ms) cast.restart(); sparks.go(14); r.desk.open(r.item) } }
    DragOut { id: drag; paths: r.desk.pickedFiles; tag: r.item.key; count: r.desk.picked.length; QtObject { id: lift; function start(p) { drag.begin(slot, p.x - slot.x, p.y - slot.y) } } }
    Loader { active: r.desk.renaming === r.item.key; y: r.desk.size + 10; x: -10; width: parent.width + 20; sourceComponent: Field { height: 30; text: r.item.key.slice(1); Component.onCompleted: { input.forceActiveFocus(); var dot = text.lastIndexOf("."); input.select(0, dot > 0 && !r.item.isDir ? dot : text.length) } onAccepted: r.desk.rename(r.item.key, text.trim()); Keys.onEscapePressed: { r.desk.renaming = ""; r.desk.forceActiveFocus() } } }
}
