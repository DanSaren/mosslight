import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.core
// Warm light for the evening: a breath of amber and dusk over everything. It works on any screen, virtual ones too.
Scope { id: c
    SystemClock { id: clk; precision: SystemClock.Minutes }
    readonly property real hour: clk.date.getHours() + clk.date.getMinutes() / 60
    readonly property bool dark: { var f = Config.s.candleFrom, t = Config.s.candleTo; return f === t ? false : f > t ? hour >= f || hour < t : hour >= f && hour < t }
    readonly property bool on: Config.s.candle === "on" || (Config.s.candle === "auto" && dark)
    property real t: on ? 1 : 0
    Behavior on t { NumberAnimation { duration: Theme.ms ? 1400 : 0; easing.type: Easing.InOutQuad } }
    Variants { model: Quickshell.screens
        LazyLoader { required property var modelData; active: c.t > 0
            PanelWindow { screen: modelData; anchors { top: true; bottom: true; left: true; right: true } color: "transparent"; exclusionMode: ExclusionMode.Ignore; WlrLayershell.layer: WlrLayer.Overlay; WlrLayershell.namespace: "mosslight-candle"; mask: Region {}
                Rectangle { anchors.fill: parent; color: "#ff7a10"; opacity: c.t * Config.s.candleWarmth / 100 * .34 }
                Rectangle { anchors.fill: parent; color: "#140800"; opacity: c.t * Config.s.candleDim / 100 * .7 } } } }
}
