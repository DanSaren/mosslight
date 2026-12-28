import Quickshell
import Quickshell.Io
import QtQuick
import qs.core
import qs.kit
// Looks at pictures: wheel to zoom, drag to move, arrows for the next one in the folder.
FloatingWindow {
    id: w
    property var ctx; property string path: ctx.arg || ""
    property var all: []; property real zoom: 1; property int turn: 0
    readonly property string dir: path.replace(/\/[^/]*$/, "")
    title: "Image: " + path.split("/").pop(); implicitWidth: 900; implicitHeight: 640; minimumSize: Qt.size(420, 300); color: Theme.bg
    onVisibleChanged: if (!visible) App.closed(ctx)
    function next(d) { if (all.length < 2) return; path = all[(all.indexOf(path) + d + all.length) % all.length]; zoom = 1; turn = 0 }
    function scaleTo(z) { zoom = Math.max(.2, Math.min(12, z)) }
    Process { running: true; command: ["find", w.dir, "-maxdepth", "1", "-type", "f"]; stdout: StdioCollector { onStreamFinished: w.all = text.split("\n").filter(p => /\.(png|jpe?g|gif|webp|bmp|svg)$/i.test(p)).sort((a, b) => a.localeCompare(b)) } }
    FocusScope { anchors.fill: parent; focus: true
        Keys.onPressed: e => { if (e.key === Qt.Key_Right || e.key === Qt.Key_Space) w.next(1); else if (e.key === Qt.Key_Left) w.next(-1); else if (e.key === Qt.Key_Plus || e.key === Qt.Key_Equal) w.scaleTo(w.zoom * 1.25); else if (e.key === Qt.Key_Minus) w.scaleTo(w.zoom / 1.25); else if (e.key === Qt.Key_0) w.zoom = 1; else if (e.key === Qt.Key_R) w.turn += 90; else if (e.key === Qt.Key_Escape) w.visible = false; else return; e.accepted = true }
        Flickable { id: fl; anchors { fill: parent; bottomMargin: 58 } clip: true; contentWidth: Math.max(width, im.width); contentHeight: Math.max(height, im.height); boundsBehavior: Flickable.StopAtBounds
            Image { id: im; anchors.centerIn: parent; rotation: w.turn; source: w.path ? App.fileUrl(w.path) : ""; asynchronous: true; autoTransform: true; sourceSize: Qt.size(4096, 4096); smooth: w.zoom < 3
                readonly property real fit: Math.min(1, fl.width / Math.max(1, implicitWidth), fl.height / Math.max(1, implicitHeight)); width: implicitWidth * fit * w.zoom; height: implicitHeight * fit * w.zoom }
            MouseArea { width: fl.contentWidth; height: fl.contentHeight; acceptedButtons: Qt.LeftButton | Qt.RightButton; onWheel: e => w.scaleTo(w.zoom * (e.angleDelta.y > 0 ? 1.2 : 1 / 1.2)); onDoubleClicked: w.zoom = w.zoom === 1 ? 2.5 : 1; onClicked: m => { if (m.button === Qt.RightButton) { var q = mapToItem(pop, m.x, m.y); pop.show(q.x, q.y) } } } }
        Label { anchors.centerIn: parent; visible: im.status === Image.Error; text: "This image could not be opened"; faint: true }
        Row { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 12 } spacing: 6
            Btn { text: "\u2039"; tip: "Previous"; enabled: w.all.length > 1; onClicked: w.next(-1) } Btn { text: "\u2212"; tip: "Smaller"; onClicked: w.scaleTo(w.zoom / 1.25) } Btn { text: Math.round(w.zoom * 100) + "%"; width: 72; tip: "Fit"; onClicked: w.zoom = 1 } Btn { text: "+"; tip: "Larger"; onClicked: w.scaleTo(w.zoom * 1.25) } Btn { icon: "hourglass"; tip: "Turn"; onClicked: w.turn += 90 } Btn { text: "\u203a"; tip: "Next"; enabled: w.all.length > 1; onClicked: w.next(1) } Btn { icon: "image"; text: "Use as wallpaper"; onClicked: Config.s.wallpaper = w.path } }
        MenuPopup { id: pop; items: [{ t: "Copy the picture", icon: "scroll", f: () => App.run(["sh", "-c", "wl-copy --type \"$(file -b --mime-type \"$1\")\" < \"$1\"", "sh", w.path]) }, { t: "Copy path", f: () => Quickshell.clipboardText = w.path }, { t: "Show in Files", icon: "satchel", f: () => App.openFiles(w.dir) }, { line: true }, { t: "Use as wallpaper", icon: "image", f: () => Config.s.wallpaper = w.path }] } }
}
