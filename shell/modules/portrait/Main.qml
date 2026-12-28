import Quickshell
import Quickshell.Io
import QtQuick
import qs.core
import qs.kit
// A picture in a frame: one of yours, or a different one now and then from a folder.
Item { id: f; property string inst: ""; property var host; property var all: []; property int at: 0; readonly property string one: Config.s.portraitFile.replace(/^~/, App.home); readonly property string dir: Config.s.portraitDir.replace(/^~/, App.home)
    readonly property string shown: one || (all.length ? all[at % all.length] : "")
    Process { id: ls; running: true; command: ["find", f.dir, "-maxdepth", "2", "-type", "f", "-size", "-24M", "-iregex", ".*\\.\\(png\\|jpe?g\\|webp\\|gif\\)"]; stdout: StdioCollector { onStreamFinished: { f.all = text.split("\n").filter(x => x).sort(); f.at = Math.floor(Math.random() * Math.max(1, f.all.length)) } } } onDirChanged: ls.running = true
    Timer { interval: Config.s.portraitMinutes * 60000; repeat: true; running: !f.one && f.all.length > 1; onTriggered: f.at++ }
    Rectangle { anchors { fill: parent; topMargin: 6; leftMargin: 4; bottomMargin: -6; rightMargin: -2 } color: "#000000"; opacity: .3; radius: 4 }
    Rectangle { anchors { fill: parent; margins: 12 } color: "#1a1612" } Image { id: im; anchors { fill: parent; margins: 14 } source: f.shown ? App.fileUrl(f.shown) : ""; asynchronous: true; autoTransform: true; fillMode: Image.PreserveAspectCrop; clip: true; sourceSize: Qt.size(900, 900); retainWhileLoading: true }
    Column { visible: im.status !== Image.Ready; anchors.centerIn: parent; spacing: 6; Icon { anchors.horizontalCenter: parent.horizontalCenter; size: 54; name: "image" } Label { anchors.horizontalCenter: parent.horizontalCenter; color: "#cbbd9f"; text: "Click to choose" } }
    // the frame itself
    Repeater { model: 4; Rectangle { required property int index; anchors { fill: parent; margins: [0, 4, 9, 13][index] } color: "transparent"; radius: Theme.block ? 0 : [6, 4, 3, 1][index]; border { width: [5, 6, 5, 2][index]; color: [Qt.darker(Theme.edge, 1.7), Theme.ring[0], Theme.edge, Qt.darker(Theme.edge, 2.4)][index] } } }
    MouseArea { id: m; anchors { fill: parent; topMargin: 34 } hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; cursorShape: Qt.PointingHandCursor
        onClicked: e => { if (e.button === Qt.RightButton) { var q = mapToItem(null, e.x, e.y); App.menu(q.x, q.y, [{ t: "Next picture", icon: "image", off: !!f.one || f.all.length < 2, f: () => f.at++ }, { t: "Look at it closely", icon: "lens", off: !f.shown, f: () => App.openPath(f.shown) }, { t: "Use as wallpaper", icon: "image", off: !f.shown, f: () => Config.s.wallpaper = f.shown }, App.line, { t: "Choose pictures", icon: "gear", f: () => App.settings("Portrait") }]) } else if (!f.shown) App.settings("Portrait"); else if (f.one) App.openPath(f.one); else f.at++ } } }
