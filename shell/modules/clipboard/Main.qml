import Quickshell.Io
import QtQuick
import qs.core
import qs.kit

FocusScope { id: c; implicitWidth: 540; implicitHeight: 560
    property var all: []; property int sel: 0
    readonly property var hits: all.filter(x => x.text.toLowerCase().includes(cf.text.toLowerCase()))
    function use(x) { App.run(["sh", "-c", "cliphist decode \"$1\" | wl-copy", "sh", x.id]); App.overlay = ""; App.pip("copy") }
    function drop(x) { App.run(["sh", "-c", "printf '%s\\t%s' \"$1\" \"$2\" | cliphist delete", "sh", x.id, x.text]); all = all.filter(y => y !== x) }
    Process { running: true; command: ["cliphist", "list"]; stdout: StdioCollector { onStreamFinished: c.all = text.split("\n").filter(x => x).slice(0, Config.s.clipMax).map(x => { var i = x.indexOf("\t"); return { id: x.slice(0, i), text: x.slice(i + 1) } }) } }
    Frame { anchors.fill: parent
        Title { x: 26; y: 22; text: "Clipboard" }
        Btn { text: "Clear all"; icon: "cauldron"; danger: true; enabled: c.all.length > 0; anchors { right: parent.right; rightMargin: 24 } y: 16; onClicked: { App.run(["cliphist", "wipe"]); c.all = [] } }
        Field { id: cf; x: 24; y: 62; width: parent.width - 48; icon: "lens"; hint: "Search what you copied"; focus: true; input.focus: true; input.onTextChanged: c.sel = 0; onAccepted: if (c.hits[c.sel]) c.use(c.hits[c.sel])
            input.Keys.onDownPressed: { c.sel = Math.min(c.hits.length - 1, c.sel + 1); cl.positionViewAtIndex(c.sel, ListView.Contain) } input.Keys.onUpPressed: { c.sel = Math.max(0, c.sel - 1); cl.positionViewAtIndex(c.sel, ListView.Contain) } }
        ListView { id: cl; x: 24; y: 108; width: parent.width - 60; height: parent.height - 134; clip: true; spacing: 3; boundsBehavior: Flickable.StopAtBounds; model: c.hits
            delegate: Item { id: ci; required property var modelData; required property int index; width: cl.width; height: 44; readonly property bool pic: modelData.text.startsWith("[[ binary data"); readonly property string hex: (modelData.text.trim().match(/^#[0-9a-fA-F]{6}$/) || [""])[0]
                Rectangle { anchors.fill: parent; radius: Theme.r * .7; color: ci.index === c.sel ? Qt.alpha(Theme.spell, .2) : Qt.alpha(Theme.bg, .5) }
                Icon { visible: !ci.hex; x: 10; anchors.verticalCenter: parent.verticalCenter; size: 24; name: ci.pic ? "image" : /^https?:/.test(ci.modelData.text) ? "compass" : "scroll" } Rectangle { visible: !!ci.hex; x: 10; width: 24; height: 24; anchors.verticalCenter: parent.verticalCenter; color: ci.hex || "black"; border { width: 1; color: Theme.edge } }
                Label { x: 44; width: parent.width - 84; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; text: ci.pic ? "Image" + ci.modelData.text.slice(14, -3) : ci.modelData.text }
                MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onPositionChanged: c.sel = ci.index; onClicked: c.use(ci.modelData) }
                Btn { visible: ci.index === c.sel; flat: true; width: 30; height: 30; text: "✕"; tip: "Forget this"; anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter } onClicked: c.drop(ci.modelData) } } }
        Scroll { target: cl }
        Label { anchors.centerIn: cl; visible: !cl.count; text: c.all.length ? "No matches" : "Copy something and it will appear here"; faint: true } } }
