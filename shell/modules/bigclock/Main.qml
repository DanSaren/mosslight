import Quickshell
import QtQuick
import qs.core
import qs.kit

Item { implicitWidth: Math.max(t.width, 260); implicitHeight: t.height + 66
    SystemClock { id: c; precision: SystemClock.Minutes }
    Text { id: t; anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(c.date, Config.s.clock24 ? "HH:mm" : "h:mm"); color: "#ffffff"; style: Text.Outline; styleColor: "#0a0810"; font { family: Theme.titleFont; pixelSize: 92; weight: Font.Bold } }
    Rule { y: t.height - 4; width: parent.width }
    Text { y: t.height + 12; anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(c.date, "dddd d MMMM"); color: Theme.accent; style: Text.Outline; styleColor: "#0a0810"; font { family: Theme.font; pixelSize: 24; weight: Font.DemiBold } } }
