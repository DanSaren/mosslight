import QtQuick
import qs.core
import qs.kit

Item { implicitWidth: 260; implicitHeight: 230
    Rectangle { anchors { fill: parent; topMargin: 6 } color: "#e8d4a4"; radius: 2; border { width: 2; color: "#9c7a43" } gradient: Gradient { GradientStop { position: 0; color: "#f0dfb6" } GradientStop { position: 1; color: "#d9bf87" } } }
    Icon { name: "key"; size: 26; anchors.horizontalCenter: parent.horizontalCenter; y: -4 }
    Flickable { x: 16; y: 34; width: 228; height: 184; clip: true; contentHeight: tx.height; TextEdit { id: tx; width: 228; height: Math.max(184, implicitHeight); wrapMode: TextEdit.Wrap; textFormat: TextEdit.PlainText; color: "#4a3218"; selectByMouse: true; selectionColor: "#9c7a43"; font { family: Theme.font; pixelSize: Theme.fs + 1; weight: Font.DemiBold } text: Config.s.parchment; onTextChanged: late.restart(); onActiveFocusChanged: if (!activeFocus) save()
        function save() { if (Config.s.parchment !== text) Config.s.parchment = text } Timer { id: late; interval: 1200; onTriggered: tx.save() } Label { visible: !tx.text && !tx.activeFocus; text: "Click to write..."; color: "#8a6a3c" } } } }
