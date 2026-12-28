import QtQuick
import qs.core
import qs.kit
// Three small bounties a day.
Item { id: b; implicitWidth: 310; implicitHeight: 208
    Rectangle { anchors { fill: parent; topMargin: 6; bottomMargin: -5; leftMargin: 4; rightMargin: -3 } color: "#000"; opacity: .28; radius: 5 }
    Rectangle { anchors.fill: parent; radius: Theme.block ? 0 : 5; gradient: Gradient { GradientStop { position: 0; color: "#8a5c36" } GradientStop { position: 1; color: "#5a3820" } } border { width: 4; color: "#3a2314" } Repeater { model: 3; Rectangle { required property int index; x: 6; y: 50 * (index + 1); width: parent.width - 12; height: 2; color: "#40200f"; opacity: .5 } } }
    Text { anchors.horizontalCenter: parent.horizontalCenter; y: 9; text: "Bounties"; color: "#ffdf9a"; style: Text.Outline; styleColor: "#2a160a"; font { family: Theme.titleFont; pixelSize: 21; weight: Font.Bold } }
    Repeater { model: Tales.bounties; Item { id: r; required property var modelData; required property int index; readonly property int n: { Journal.d.pets; Journal.d.uses; return Tales.done(modelData) } readonly property bool paid: (Tales.board.paid || []).includes(modelData.id); x: 14; y: 42 + index * 53; width: parent.width - 28; height: 47; rotation: [-.7, .6, -.3][index]
        Rectangle { anchors.fill: parent; color: r.paid ? "#c9c29a" : "#f0dfb4"; border { width: 1; color: "#a5834c" } } Rectangle { x: parent.width / 2 - 4; y: 2; width: 7; height: 7; radius: 4; color: "#b8322a" }
        Icon { x: 9; anchors.verticalCenter: parent.verticalCenter; size: 28; name: r.paid ? "tick" : r.modelData.icon } Text { x: 46; y: 7; width: parent.width - 54; elide: Text.ElideRight; text: r.modelData.t; color: "#4a3218"; font { family: Theme.font; pixelSize: Theme.fs; weight: Font.Bold; strikeout: r.paid } }
        Rectangle { x: 46; y: 31; width: parent.width - 116; height: 7; radius: 3; color: "#cdb684"; Rectangle { height: 7; radius: 3; width: parent.width * r.n / r.modelData.n; color: "#7a9a3c" } } Text { anchors { right: parent.right; rightMargin: 8 } y: 26; text: r.paid ? "Paid" : r.n + " of " + r.modelData.n; color: "#7a5a30"; font { family: Theme.font; pixelSize: Theme.fs - 2; weight: Font.DemiBold } } } } }
