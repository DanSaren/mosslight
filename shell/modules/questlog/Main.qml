import QtQuick
import qs.core
import qs.kit

Item { id: q; implicitWidth: 300; implicitHeight: col.height
    readonly property var open: Journal.d.quests.map((x, i) => Object.assign({ i: i }, x)).filter(x => !x.done)
    component Lit: Label { style: Text.Outline; styleColor: "#0a0810"; color: "#ffffff" }
    Column { id: col; width: parent.width; spacing: 2
        Item { width: parent.width; height: 34; Text { x: 4; anchors.verticalCenter: parent.verticalCenter; text: "Quests"; color: Theme.accent; style: Text.Outline; styleColor: "#0a0810"; font { family: Theme.titleFont; pixelSize: 21; weight: Font.Bold } } Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 2; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: Theme.accent } GradientStop { position: 1; color: "transparent" } } } }
        Repeater { model: q.open.slice(0, 7); Item { id: r; required property var modelData; width: col.width; height: Math.max(30, tx.height + 8)
            Icon { x: 2; y: 4; size: 22; name: ma.containsMouse ? "glint" : "quest" } Lit { id: tx; x: 30; y: 4; width: parent.width - 34; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; text: r.modelData.t }
            MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Journal.toggleQuest(r.modelData.i) } HoverTip { over: ma.containsMouse; text: "Click when it is done" } } }
        Lit { visible: !q.open.length; text: "Nothing to do. Enjoy it."; opacity: .8; x: 4 }
        Item { width: parent.width; height: 30; Lit { x: 30; anchors.verticalCenter: parent.verticalCenter; text: "Add a quest"; opacity: am.containsMouse ? 1 : .6 } Icon { x: 3; anchors.verticalCenter: parent.verticalCenter; size: 20; name: "plus"; opacity: am.containsMouse ? 1 : .6 } MouseArea { id: am; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: App.toggle("hearth") } } }
}
