import Quickshell
import QtQuick
import qs.core
import qs.kit

Item { id: k; property var bar; width: ck.width; height: ck.height
    SystemClock { id: clk; precision: Config.s.showSeconds ? SystemClock.Seconds : SystemClock.Minutes }
    readonly property string time: (Config.s.clock24 ? "HH:mm" : "h:mm") + (Config.s.showSeconds ? ":ss" : "") + (Config.s.clock24 ? "" : " AP")
    Column { id: ck
        Label { anchors.right: parent.right; text: Qt.formatDateTime(clk.date, k.time); strong: true; add: 1; font.features: ({ tnum: 1 }) }
        Label { visible: Config.s.showDate; anchors.right: parent.right; text: Qt.formatDateTime(clk.date, "ddd d MMM"); font.pixelSize: 13; opacity: .9 } }
    MouseArea { id: a; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: m => { if (m.button === Qt.LeftButton) App.toggle("hearth"); else { var q = k.bar.onScreen(k, m.x, 0); App.menu(q.x, q.y, [{ t: "Copy the date", icon: "scroll", f: () => Quickshell.clipboardText = Qt.formatDateTime(new Date(), "yyyy-MM-dd HH:mm") }, App.line, { t: "24-hour clock", on: Config.s.clock24, f: () => Config.s.clock24 = !Config.s.clock24 }, { t: "Show seconds", on: Config.s.showSeconds, f: () => Config.s.showSeconds = !Config.s.showSeconds }, { t: "Show the date", on: Config.s.showDate, f: () => Config.s.showDate = !Config.s.showDate }, App.line, { t: "Date and time settings", icon: "gear", f: () => App.settings("Date and time") }]) } } }
    HoverTip { over: a.containsMouse; title: Qt.formatDateTime(clk.date, "dddd"); text: Qt.formatDateTime(clk.date, "d MMMM yyyy") }
}
