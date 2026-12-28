import Quickshell
import Quickshell.Io
import QtQuick
import qs.core
import qs.kit

// Properties of a program, a file or a folder: App.properties("app:firefox" | "files" | "/a/path").
// bin/mosslight-props finds the facts, as pages with groups of rows; this only shows them.
FloatingWindow {
    id: w
    property var ctx
    readonly property string what: ctx.arg || App.home
    property var d: null; property string error: ""; property int tab: 0; property string note: ""; property int mode: 0; property string hash: ""
    readonly property bool file: what[0] === "/"
    readonly property string key: file || what.startsWith("app:") ? "" : Config.keyFor(what)
    title: "Properties: " + (d ? d.name : what.split("/").pop().replace(/^app:/, "")); implicitWidth: 560; implicitHeight: 680; minimumSize: Qt.size(460, 420); color: Theme.bg
    onVisibleChanged: if (!visible) App.closed(ctx)
    function say(t) { note = t; quiet.restart() }
    function copy(t, n) { App.copyText(t); say(n || "Copied") }
    Timer { id: quiet; interval: 2600; onTriggered: w.note = "" }
    Process { id: ask; running: true; command: [App.bin + "mosslight-props", "show", w.what]; stdout: StdioCollector { onStreamFinished: { try { var o = JSON.parse(text); if (o.ok) { w.d = o; w.mode = o.mode || 0 } else w.error = o.error } catch (e) { w.error = "Could not read that" } } } }
    Process { id: ch; property int want; command: [App.bin + "mosslight-props", "chmod", w.what, String(want)]; stdout: StdioCollector { onStreamFinished: { try { var o = JSON.parse(text); if (o.ok) { w.mode = ch.want; w.say("Changed"); ask.running = true } else w.say(o.error) } catch (e) { w.say("That did not work") } } } }
    Process { id: sum; command: [App.bin + "mosslight-props", "sum", w.what]; stdout: StdioCollector { onStreamFinished: w.hash = text.trim() } onExited: c => { if (c) w.say("Could not read the file") } }
    Shortcut { sequences: ["Escape", "Ctrl+W"]; onActivated: w.visible = false }
    readonly property var extra: {   // what only the desktop itself knows
        if (!d || file) return []
        var id = what, n = Journal.d.uses[what.startsWith("app:") ? d.name : what] || 0, l = [["On the taskbar", Config.s.panelPins.includes(id)], ["On the desktop", Config.s.desktopPins.includes(id)], ["In favourites", Config.s.menuPins.includes(id)]].filter(x => x[1]).map(x => x[0].toLowerCase())
        return [{ k: "Opened", v: n ? n + (n === 1 ? " time" : " times") + " from Mosslight" : "Not yet from Mosslight" }].concat(l.length ? [{ k: "Pinned", v: l.join(", ") }] : [], key ? [{ k: "Shortcut key", v: Config.pretty(key) }] : []) }

    Item { anchors { fill: parent; margins: 24; bottomMargin: 18 }
        Row { id: top; width: parent.width; height: 72; spacing: 18
            Slot { size: 72; name: w.d ? w.d.icon || Files.icon(w.d.name, w.d.dir) : "app"; img: w.d && w.d.img ? w.d.img : ""
                Image { visible: status === Image.Ready; anchors { fill: parent; margins: 6 } asynchronous: true; fillMode: Image.PreserveAspectCrop; clip: true; sourceSize: Qt.size(128, 128); source: w.d && w.d.picture ? App.fileUrl(w.what) : "" } }
            Column { anchors.verticalCenter: parent.verticalCenter; width: parent.width - 90; spacing: 3
                Text { width: parent.width; elide: Text.ElideMiddle; text: w.d ? w.d.name : w.error ? "Nothing found" : "Looking..."; color: Theme.accent; textFormat: Text.PlainText; font { family: Theme.titleFont; pixelSize: Theme.fs + 8; weight: Font.Bold } }
                Label { width: parent.width; elide: Text.ElideRight; faint: true; text: w.error || (w.d ? w.d.kind : "") } } }
        Choice { id: tabs; y: 90; visible: !!w.d && w.d.tabs.length > 1; value: w.tab; options: w.d ? w.d.tabs.map((t, i) => [i, t.name]) : []; onChosen: v => { w.tab = v; fl.contentY = 0 } }
        Scroll { target: fl }
        Flickable { id: fl; anchors { top: tabs.visible ? tabs.bottom : top.bottom; topMargin: 16; bottom: foot.top; bottomMargin: 14; left: parent.left; right: parent.right; rightMargin: 16 } clip: true; contentHeight: body.height; boundsBehavior: Flickable.StopAtBounds
            Column { id: body; width: fl.width; spacing: 12
                // who may do what: only your own files can be changed
                Plate { visible: !!w.d && w.file && w.d.tabs[w.tab].name === "Access"; width: parent.width
                    Grid { columns: 4; rowSpacing: 12; columnSpacing: 0; Repeater { model: [["", "Read", "Change", w.d && w.d.dir ? "Enter" : "Run"], ["Owner", 256, 128, 64], ["Group", 32, 16, 8], ["Everybody else", 4, 2, 1]].reduce((a, b) => a.concat(b), [])
                        Item { id: ce; required property var modelData; required property int index; width: index % 4 ? (body.width - 180) / 3 : 144; height: 28
                            Label { visible: typeof ce.modelData === "string"; anchors.verticalCenter: parent.verticalCenter; text: visible ? ce.modelData : ""; faint: ce.index < 4 }
                            Switch { visible: typeof ce.modelData === "number"; anchors.verticalCenter: parent.verticalCenter; on: visible && (w.mode & ce.modelData) !== 0; opacity: w.d && w.d.mine ? 1 : .5; hot: ca.containsMouse
                                MouseArea { id: ca; anchors.fill: parent; enabled: !!w.d && !!w.d.mine && !ch.running; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { ch.want = w.mode ^ ce.modelData; ch.running = true } } } } } }
                    Hint { visible: !!w.d && !w.d.mine; width: parent.width; text: "It is not yours, so this can only be looked at." } }
                Repeater { model: w.d ? w.d.tabs[w.tab].groups.map(g => g.rows).concat(w.tab === 0 && w.extra.length ? [w.extra] : []).filter(r => r.length) : []; Plate { id: gp; required property var modelData; width: body.width; pad: 0; spacing: 0
                    Repeater { model: gp.modelData; Item { id: r; required property var modelData; required property int index; width: gp.width; height: vl.height + 20
                        Rectangle { visible: r.index > 0; x: 16; width: parent.width - 32; height: 1; color: Qt.alpha(Theme.edge, .16) } HoverHandler { id: rh }
                        Label { x: 16; y: 10; width: 112; elide: Text.ElideRight; faint: true; text: r.modelData.k }
                        // text that can be marked, as one expects of facts
                        TextEdit { id: vl; x: 132; y: 10; width: parent.width - 172; readOnly: true; selectByMouse: true; wrapMode: TextEdit.Wrap; textFormat: TextEdit.PlainText; text: r.modelData.v; color: Theme.text; selectionColor: Theme.accent; selectedTextColor: Theme.bg; font { family: Theme.font; pixelSize: Theme.fs; weight: Font.Medium } }
                        Icon { visible: rh.hovered; anchors { right: parent.right; rightMargin: 12 } y: 9; size: 18; name: "copy"; opacity: cp.containsMouse ? 1 : .55; MouseArea { id: cp; anchors { fill: parent; margins: -5 } hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: w.copy(r.modelData.v) } HoverTip { over: cp.containsMouse; text: "Copy" } } } } } }
                Plate { visible: !!w.d && !!w.d.summable && w.d.tabs[w.tab].name === "Details"; width: parent.width
                    Item { width: parent.width; height: 34; Label { anchors.verticalCenter: parent.verticalCenter; text: "Checksum" } Btn { anchors.right: parent.right; text: sum.running ? "Reading..." : w.hash ? "Copy" : "Work it out"; enabled: !sum.running; onClicked: w.hash ? w.copy(w.hash) : sum.running = true } }
                    Hint { width: parent.width; wrapMode: Text.WrapAnywhere; text: w.hash ? "SHA-256: " + w.hash : "To see whether a download is exactly what its maker published (SHA-256)." } } } }
        Item { id: foot; width: parent.width; height: 38; anchors.bottom: parent.bottom
            Row { spacing: 8; Btn { height: 38; icon: "folder"; text: "Open location"; enabled: !!w.d; onClicked: App.reveal(w.d.path) } Btn { height: 38; icon: "link"; text: "Copy as path"; enabled: !!w.d; onClicked: w.copy(w.d.path, "Path copied") } }
            Btn { visible: !!w.d && !!w.d.removable && !w.note; anchors.right: parent.right; height: 38; icon: "trash"; text: "Uninstall..."; danger: true; onClicked: App.uninstall(w.what) }
            Label { visible: w.note !== ""; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: w.note; color: Theme.accent } } }
}
