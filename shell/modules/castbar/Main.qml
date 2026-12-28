import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.core
import qs.kit

PanelWindow { id: c
    property string name; property string img; property string state_: ""   // "", casting, done, failed
    property real got: 0; property int before: 0
    readonly property color tint: state_ === "failed" ? Theme.danger : state_ === "done" ? Theme.accent2 : Theme.spell
    Connections { target: App; function onCasting(name, icon) { if (!Config.s.castBar) return; c.name = name; c.img = icon; c.before = ToplevelManager.toplevels.values.length; c.state_ = "casting"; c.got = 0; hide.stop(); limit.restart(); fill.restart() } }
    readonly property int count: ToplevelManager.toplevels.values.length
    onCountChanged: if (state_ === "casting" && count > before) { fill.stop(); got = 1; state_ = "done"; limit.stop(); hide.restart() } else before = Math.min(before, count)
    // we cannot know how long it takes, so it runs quickly at first and then ever slower
    NumberAnimation { id: fill; target: c; property: "got"; from: 0; to: .94; duration: 9000; easing.type: Easing.OutExpo }
    Timer { id: limit; interval: 14000; onTriggered: { c.state_ = "failed"; hide.restart() } } Timer { id: hide; interval: 650; onTriggered: c.state_ = "" }
    anchors.bottom: true; margins.bottom: 130; implicitWidth: 420; implicitHeight: 84; visible: box.opacity > 0; color: "transparent"; exclusionMode: ExclusionMode.Ignore; WlrLayershell.layer: WlrLayer.Overlay; WlrLayershell.namespace: "mosslight-castbar"; mask: Region {}
    Item { id: box; anchors { fill: parent; margins: 14 } opacity: c.state_ ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Theme.ms * 1.5 } }
        Slot { size: 54; name: "staff"; img: c.img; glow: c.state_ === "casting" }
        Surface { role: "field"; x: 60; y: 14; width: parent.width - 60; height: 28 }
        Item { x: 64; y: 18; width: (parent.width - 68) * c.got; height: 20; clip: true; Rectangle { width: box.width - 68; height: 20; gradient: Gradient { GradientStop { position: 0; color: Qt.lighter(c.tint, 1.2) } GradientStop { position: .5; color: c.tint } GradientStop { position: 1; color: Qt.darker(c.tint, 1.7) } } } Rectangle { visible: c.state_ === "casting"; anchors.right: parent.right; width: 3; height: 20; color: "#ffffff"; opacity: .85 } }
        Label { x: 60; y: 14; width: parent.width - 60; height: 28; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight; color: "#ffffff"; style: Text.Outline; styleColor: "#101018"; strong: true; add: -1; text: c.state_ === "failed" ? "No window appeared" : Theme.school.verb + " " + c.name } }
}
