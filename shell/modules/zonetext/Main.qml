import Quickshell
import Quickshell.Wayland
import Quickshell.WindowManager
import QtQuick
import qs.core
import qs.kit

PanelWindow { id: z
    property string big; property string small; property bool show: false; property bool warm: false
    function say(a, b, ms) { if (!Config.s.zoneText || !Config.s.motion) return; big = a; small = b || ""; show = true; off.interval = ms; off.restart() }
    Timer { id: off; onTriggered: z.show = false } Timer { running: true; interval: 1500; onTriggered: { z.warm = true; z.say(Theme.worldNow.name, Theme.worldNow.blurb, 2600) } }
    Connections { target: App; function onZone(a, b) { z.say(a, b, 3200); App.blip("done") } }
    Connections { target: Theme; function onWorldChanged() { if (z.warm) z.say(Theme.worldNow.name, Theme.worldNow.blurb, 2600) } }
    readonly property var ws: { var l = WindowManager.windowsets, a = l.find(s => s.active); return a ? a.name : "" }
    onWsChanged: if (warm && ws) say(ws, "", 900)
    anchors.top: true; margins.top: Math.round((screen ? screen.height : 1000) * .15); implicitWidth: 900; implicitHeight: 170; visible: box.opacity > 0; color: "transparent"; exclusionMode: ExclusionMode.Ignore; WlrLayershell.layer: WlrLayer.Overlay; WlrLayershell.namespace: "mosslight-zone"; mask: Region {}
    Column { id: box; width: parent.width; spacing: 0; opacity: z.show ? 1 : 0; Behavior on opacity { NumberAnimation { duration: z.show ? 260 : 700; easing.type: Easing.InOutQuad } }
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: z.big; color: Theme.accent; style: Text.Outline; styleColor: "#0a0810"; font { family: Theme.titleFont; pixelSize: 54; weight: Font.Bold; letterSpacing: 2 } textFormat: Text.PlainText }
        Rule { visible: z.small !== ""; width: 420; anchors.horizontalCenter: parent.horizontalCenter }
        Text { visible: z.small !== ""; anchors.horizontalCenter: parent.horizontalCenter; text: z.small; color: "#ffffff"; style: Text.Outline; styleColor: "#0a0810"; font { family: Theme.font; pixelSize: 24; weight: Font.DemiBold } textFormat: Text.PlainText } }
}
