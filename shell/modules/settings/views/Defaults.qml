import Quickshell
import Quickshell.Io
import QtQuick
import qs.core
import qs.kit

Column { property var w; id: df; spacing: 12; property var kinds: [["Web pages", "x-scheme-handler/https", "compass"], ["Email", "x-scheme-handler/mailto", "scroll"], ["Text", "text/plain", "quill"], ["Pictures", "image/png", "image"], ["Music", "audio/mpeg", "note"], ["Video", "video/mp4", "film"], ["PDF", "application/pdf", "book"], ["Folders", "inode/directory", "folder"]]
    Hint { width: parent.width; text: "What other programs, and \"Open with the usual program\" in Files, will use." }
Plate { width: parent.width; pad: 0; spacing: 0
    Repeater { model: df.kinds; Item { id: dk; required property var modelData; required property int index; property var choices: []; property string now: ""; width: parent.width; height: Math.max(58, fl.height + 24)
        Process { running: true; command: ["gio", "mime", dk.modelData[1]]; stdout: StdioCollector { onStreamFinished: { var l = text.split("\n"); dk.now = (l[0].match(/: (\S+\.desktop)/) || ["", ""])[1]; var s = {}; l.slice(1).forEach(x => { var m = x.match(/^\s+(\S+)\.desktop/); if (m) s[m[1]] = 1 }); dk.choices = Object.keys(s) } } }
        Rectangle { visible: dk.index > 0; x: 18; width: parent.width - 36; height: 1; color: Qt.alpha(Theme.edge, .2) }
        Icon { x: 18; y: 15; size: 28; name: dk.modelData[2] } Label { x: 60; y: 19; text: dk.modelData[0] }
        Label { visible: !dk.choices.length; anchors { right: parent.right; rightMargin: 18 } y: 19; text: "Nothing installed offers this"; faint: true; add: -1 }
        Flow { id: fl; x: 170; y: 12; width: parent.width - 188; spacing: 6; layoutDirection: Qt.RightToLeft; Repeater { model: dk.choices; Btn { required property string modelData; readonly property var e: DesktopEntries.byId(modelData); icon: ""; text: e ? e.name : modelData; on: dk.now === modelData + ".desktop"; onClicked: { App.run(["xdg-mime", "default", modelData + ".desktop", dk.modelData[1]]); dk.now = modelData + ".desktop" } } } } } } }
}
