import QtQuick
import qs.core
// Real drag and drop, so things can be carried between windows, the desktop and other programs.
// begin(picture, hotX, hotY) photographs an item, then hands over to the compositor, which moves it smoothly.
Item { id: g; property var paths: []; property string tag: ""; property int count: 1
    property bool active: false
    default property alias kids: g.data
    Drag.dragType: Drag.Automatic; Drag.supportedActions: Qt.CopyAction | Qt.MoveAction; Drag.proposedAction: Qt.MoveAction
    Drag.mimeData: { var m = {}; if (paths.length) { m["text/uri-list"] = paths.map(App.fileUrl).join("\r\n") + "\r\n"; m["text/plain"] = paths.join("\n") } if (tag) m["application/x-mosslight-icon"] = tag; return m }
    Drag.onDragFinished: { g.active = false; g.Drag.active = false }
    function begin(pic, hx, hy) { if (active) return; active = true
        if (!pic.grabToImage(r => { g.Drag.imageSource = r.url; g.Drag.hotSpot = Qt.point(hx, hy); g.Drag.active = true })) g.Drag.active = true }
}
