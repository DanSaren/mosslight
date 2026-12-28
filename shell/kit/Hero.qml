import QtQuick
import qs.core
// What is chosen now, large: a picture with its name on it, arrows to the neighbours, and what can be done with it.
Item { id: h
    property string title; property string hint; property string over: ""   // over: the small words above the name
    property Component picture; property bool arrows: true; property color ink: "#fff6e2"
    default property alias kids: acts.data
    signal step(int d)
    implicitHeight: 232; implicitWidth: 600
    Surface { anchors.fill: parent; role: "tip"; shadow: false; line: Theme.edge }
    Item { anchors { fill: parent; margins: Theme.art ? 5 : 3 } clip: true
        Loader { anchors.fill: parent; sourceComponent: h.picture }
        // a shade, so that the words can be read on any picture
        Rectangle { width: parent.width; height: 150; anchors.bottom: parent.bottom; gradient: Gradient { GradientStop { position: 0; color: "#00000000" } GradientStop { position: .55; color: "#8c0a0806" } GradientStop { position: 1; color: "#e00a0806" } } }
        Column { anchors { left: parent.left; leftMargin: 22; bottom: parent.bottom; bottomMargin: 18; right: acts.left; rightMargin: 16 } spacing: 1
            Text { visible: h.over !== ""; text: h.over; color: Qt.alpha(h.ink, .75); textFormat: Text.PlainText; font { family: Theme.font; pixelSize: Theme.fs - 2; weight: Font.DemiBold } }
            Text { width: parent.width; elide: Text.ElideRight; text: h.title; color: h.ink; style: Text.Outline; styleColor: "#50000000"; textFormat: Text.PlainText; font { family: Theme.titleFont; pixelSize: Theme.fs + 13; weight: Font.Bold } }
            Text { width: parent.width; elide: Text.ElideRight; text: h.hint; color: Qt.alpha(h.ink, .85); textFormat: Text.PlainText; font { family: Theme.font; pixelSize: Theme.fs } } }
        Row { id: acts; anchors { right: parent.right; rightMargin: 18; bottom: parent.bottom; bottomMargin: 18 } spacing: 8 }
        Row { visible: h.arrows; anchors { right: parent.right; rightMargin: 16; top: parent.top; topMargin: 14 } spacing: 6
            Repeater { model: [[-1, "‹", "The one before"], [1, "›", "The next one"]]; Rectangle { id: ar; required property var modelData; width: 34; height: 34; radius: Theme.block ? 0 : 17; color: aa.containsMouse ? "#d0201a14" : "#90100d0a"; border { width: 1; color: Qt.alpha(h.ink, aa.containsMouse ? .8 : .35) } Text { anchors { centerIn: parent; verticalCenterOffset: -2 } text: ar.modelData[1]; color: h.ink; font.pixelSize: 22 } MouseArea { id: aa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: h.step(ar.modelData[0]) } HoverTip { over: aa.containsMouse; text: ar.modelData[2] } } } } }
}
